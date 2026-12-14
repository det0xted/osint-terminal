# ============================================================
#  tools.ps1  -  инструменты, которые вызывает модель
# ============================================================
function Strip-Think {
    param([string]$t)
    $t = [regex]::Replace($t, '(?s)^.*?</think>', '')
    $t = [regex]::Replace($t, '(?s)<think>.*?</think>', '')
    $t = $t -replace '</?think>', ''
    return $t.Trim()
}

function Tool-Search {
    param([string]$Query)
    $u = "https://html.duckduckgo.com/html/?q=" + [uri]::EscapeDataString($Query)
    try {
        $html = (Invoke-WebRequest -Uri $u -Headers @{ "User-Agent" = $UA } -UseBasicParsing -TimeoutSec 20).Content
    } catch { return "search error: $($_.Exception.Message)" }
    $aPat = '(?s)<a[^>]+class="result__a"[^>]+href="([^"]+)"[^>]*>(.*?)</a>'
    $sPat = '(?s)<a[^>]+class="result__snippet"[^>]*>(.*?)</a>'
    $links = [regex]::Matches($html, $aPat)
    $snips = [regex]::Matches($html, $sPat)
    if ($links.Count -eq 0) { return "no results (DuckDuckGo may be rate-limiting)." }
    $out = ""
    for ($i = 0; $i -lt $links.Count -and $i -lt $SearchMax; $i++) {
        $href = $links[$i].Groups[1].Value
        if ($href -match 'uddg=([^&]+)') { $href = [uri]::UnescapeDataString($Matches[1]) }
        $title = [System.Net.WebUtility]::HtmlDecode(($links[$i].Groups[2].Value -replace '<[^>]+>','')).Trim()
        $snip = ""
        if ($i -lt $snips.Count) { $snip = [System.Net.WebUtility]::HtmlDecode(($snips[$i].Groups[1].Value -replace '<[^>]+>','')).Trim() }
        $out += ("{0}. {1}`n   {2}`n   {3}`n" -f ($i+1), $title, $href, $snip)
    }
    return $out
}

function Tool-Open {
    param([string]$Url)
    if ($Url -notmatch '^https?://') { $Url = "https://$Url" }
    try {
        $html = (Invoke-WebRequest -Uri $Url -Headers @{ "User-Agent" = $UA } -UseBasicParsing -TimeoutSec 25).Content
    } catch { return "could not open page: $($_.Exception.Message)" }
    $t = $html -replace '(?s)<script.*?</script>','' -replace '(?s)<style.*?</style>',''
    $t = $t -replace '(?s)<[^>]+>',' '
    $t = [System.Net.WebUtility]::HtmlDecode($t)
    $t = ($t -replace '\s+',' ').Trim()
    if ($t.Length -gt $OpenMax) { $t = $t.Substring(0, $OpenMax) + " ..." }
    if ($t.Length -eq 0) { return "page is empty or has no text." }
    return $t
}

function Tool-Dns {
    param([string]$Domain)
    $out = ""
    foreach ($type in @("A","AAAA","MX","NS","TXT")) {
        try {
            $r = Resolve-DnsName -Name $Domain -Type $type -ErrorAction Stop
            $vals = $r | ForEach-Object {
                if ($_.IPAddress) { $_.IPAddress }
                elseif ($_.NameExchange) { $_.NameExchange }
                elseif ($_.NameHost) { $_.NameHost }
                elseif ($_.Strings) { $_.Strings -join ' ' }
            } | Where-Object { $_ }
            if ($vals) { $out += ("{0}: {1}`n" -f $type, ($vals -join ', ')) }
        } catch { }
    }
    if (-not $out) { $out = "no DNS records found." }
    return $out
}

function Tool-Whois {
    param([string]$Domain)
    try {
        $r = Invoke-RestMethod -Uri "https://rdap.org/domain/$Domain" -TimeoutSec 20 -ErrorAction Stop
    } catch { return "RDAP unavailable: $($_.Exception.Message)" }
    $out = ""
    try {
        $reg = $r.entities | Where-Object { $_.roles -contains "registrar" } | Select-Object -First 1
        if ($reg) {
            $fn = $reg.vcardArray[1] | Where-Object { $_[0] -eq "fn" } | ForEach-Object { $_[3] }
            if ($fn) { $out += "Registrar: $fn`n" }
        }
    } catch {}
    try { foreach ($e in $r.events) { $out += ("{0}: {1}`n" -f $e.eventAction, $e.eventDate) } } catch {}
    try { if ($r.status) { $out += "Status: " + ($r.status -join ', ') + "`n" } } catch {}
    try { if ($r.nameservers) { $out += "NS: " + (($r.nameservers | ForEach-Object { $_.ldhName }) -join ', ') + "`n" } } catch {}
    if (-not $out) { $out = "no registration data returned." }
    return $out
}

function Tool-Geo {
    param([string]$Ip)
    try {
        $r = Invoke-RestMethod -Uri "http://ip-api.com/json/$Ip" -TimeoutSec 15 -ErrorAction Stop
    } catch { return "geo unavailable: $($_.Exception.Message)" }
    if ($r.status -ne "success") { return "geo: $($r.message)" }
    return ("Country: {0} ({1})`nRegion: {2}`nCity: {3}`nISP: {4}`nOrg: {5}`nAS: {6}`nCoords: {7}, {8}" -f `
        $r.country, $r.countryCode, $r.regionName, $r.city, $r.isp, $r.org, $r.as, $r.lat, $r.lon)
}

function Run-Tool {
    param([string]$Tool, [string]$Arg)
    switch ($Tool) {
        "search" { return (Tool-Search $Arg) }
        "open"   { return (Tool-Open $Arg) }
        "dns"    { return (Tool-Dns $Arg) }
        "whois"  { return (Tool-Whois $Arg) }
        "geo"    { return (Tool-Geo $Arg) }
        default  { return "unknown tool: $Tool (available: search, open, dns, whois, geo)" }
    }
}
