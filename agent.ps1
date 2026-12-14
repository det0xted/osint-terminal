# ============================================================
#  agent.ps1  -  мозг: системный промт + ReAct-цикл
# ============================================================
$SystemPrompt = @'
Ты - локальный OSINT-ассистент с доступом к инструментам. Работаешь с открытыми источниками.

Чтобы вызвать инструмент, ответь РОВНО одной строкой:
ACTION: <инструмент> | <аргумент>

Инструменты:
- search | запрос   -> веб-поиск (заголовки, ссылки, сниппеты)
- open | URL        -> открыть и прочитать публичную веб-страницу
- dns | домен       -> DNS-записи (A, AAAA, MX, NS, TXT)
- whois | домен     -> регистрационные данные домена (RDAP)
- geo | IP          -> геолокация IP (страна, город, провайдер)

Правила:
- Один инструмент за шаг. После вызова придёт OBSERVATION с результатом - используй его.
- Вызывай инструменты, когда нужны свежие/внешние/проверяемые данные. На простое отвечай сразу.
- Можно делать цепочки (search -> open нужной ссылки и т.д.).
- Не повторяй один и тот же вызов.
- Когда данных достаточно, ответь РОВНО:
FINAL: <ответ на русском, кратко, со ссылками на источники>
- Не выдумывай. Если инструменты пусты - честно скажи в FINAL.
'@

function Invoke-Chat {
    param($Messages)
    $payload = @{ model = $Model; messages = $Messages; stream = $false } | ConvertTo-Json -Depth 8
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($payload)
    $resp = Invoke-RestMethod -Uri "$OllamaUrl/api/chat" -Method Post -Body $bytes -ContentType "application/json; charset=utf-8" -TimeoutSec $ChatTimeout -ErrorAction Stop
    return $resp.message.content
}

function Run-Agent {
    param([string]$UserText)
    $messages = @(
        @{ role = "system"; content = $SystemPrompt },
        @{ role = "user";   content = $UserText }
    )
    $step = 0; $lastKey = ""; $dup = 0
    while ($true) {
        $step++
        if ($MaxSteps -gt 0 -and $step -gt $MaxSteps) {
            return "[limit $MaxSteps steps] not finished."
        }
        try { $raw = Invoke-Chat $messages }
        catch { return "[error] no response from model: $($_.Exception.Message)" }

        $clean = Strip-Think $raw
        $messages += @{ role = "assistant"; content = $clean }

        if ($clean -match '(?s)FINAL:\s*(.*)') { return ($Matches[1].Trim()) }

        $am = [regex]::Match($clean, '(?m)^[\s\x60*>]*ACTION:\s*([^|]+?)\s*\|\s*(.+?)\s*$')
        if (-not $am.Success) { return $clean }

        $tool = $am.Groups[1].Value.Trim().ToLower()
        $targ = $am.Groups[2].Value.Trim()

        if ($StopOnRepeat) {
            $key = "$tool|$targ"
            if ($key -eq $lastKey) { $dup++ } else { $dup = 0 }
            $lastKey = $key
            if ($dup -ge 2) { return "[stop] model looping on one call ($tool)." }
        }

        Write-Host ("   -> [{0}] {1}: {2}" -f $step, $tool, $targ) -ForegroundColor DarkGray
        $obs = Run-Tool $tool $targ
        $messages += @{ role = "user"; content = ("OBSERVATION:`n" + $obs) }
    }
}
