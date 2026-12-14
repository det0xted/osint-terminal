# ============================================================
#  minimal.ps1  -  минимальный ReAct-агент (для понимания сути)
#  Один инструмент (поиск) + цикл. ~50 строк, без UI.
#  Запуск: powershell -ExecutionPolicy Bypass -File .\minimal.ps1
# ============================================================
[Console]::OutputEncoding = [Text.Encoding]::UTF8
[Console]::InputEncoding  = [Text.Encoding]::UTF8
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

$Model = "qwen-osint"
$Url   = "http://localhost:11434"

# --- единственный инструмент: веб-поиск ---
function Search($q) {
    $u = "https://html.duckduckgo.com/html/?q=" + [uri]::EscapeDataString($q)
    try { $h = (Invoke-WebRequest $u -UseBasicParsing -Headers @{ "User-Agent" = "Mozilla/5.0" }).Content }
    catch { return "search error" }
    $m = [regex]::Matches($h, '(?s)class="result__a"[^>]+href="([^"]+)"[^>]*>(.*?)</a>')
    $o = ""; $i = 0
    foreach ($x in $m) {
        if ($i -ge 5) { break }
        $t = [System.Net.WebUtility]::HtmlDecode(($x.Groups[2].Value -replace '<[^>]+>',''))
        $o += ("{0}. {1}`n" -f ($i+1), $t.Trim()); $i++
    }
    if (-not $o) { $o = "no results" }
    return $o
}

# --- системный промт: учим модель формату вызова ---
$sys = @'
Ты OSINT-ассистент. Нужен поиск - ответь ОДНОЙ строкой: ACTION: search | запрос
Тебе придёт OBSERVATION с результатом. Когда готов - ответь: FINAL: <ответ>
'@

# --- цикл агента: думает -> зовёт инструмент -> получает результат -> отвечает ---
function Ask($text) {
    $msgs = @(@{role="system";content=$sys}, @{role="user";content=$text})
    while ($true) {
        $body = @{ model=$Model; messages=$msgs; stream=$false } | ConvertTo-Json -Depth 6
        $b = [Text.Encoding]::UTF8.GetBytes($body)
        $r = (Invoke-RestMethod "$Url/api/chat" -Method Post -Body $b -ContentType "application/json; charset=utf-8").message.content
        $r = [regex]::Replace($r, '(?s)^.*?</think>', '').Trim()    # срезать размышления
        $msgs += @{ role="assistant"; content=$r }
        if ($r -match '(?s)FINAL:\s*(.*)') { return $Matches[1].Trim() }
        $a = [regex]::Match($r, '(?m)ACTION:\s*search\s*\|\s*(.+)$')
        if (-not $a.Success) { return $r }                          # ответила напрямую
        $q = $a.Groups[1].Value.Trim()
        Write-Host "  -> search: $q" -ForegroundColor DarkGray
        $msgs += @{ role="user"; content=("OBSERVATION:`n" + (Search $q)) }
    }
}

while ($true) {
    Write-Host "`n> " -NoNewline -ForegroundColor Green
    $q = Read-Host
    if ($q -eq "/exit") { break }
    Write-Host (Ask $q) -ForegroundColor White
}
