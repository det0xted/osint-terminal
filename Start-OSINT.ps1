# ============================================================
#  Start-OSINT.ps1  -  точка входа. Запускай именно этот файл:
#  powershell -ExecutionPolicy Bypass -File .\Start-OSINT.ps1
# ============================================================
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Console]::InputEncoding  = [System.Text.Encoding]::UTF8
} catch {}
$OutputEncoding = [System.Text.Encoding]::UTF8
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

$root = $PSScriptRoot
. (Join-Path $root 'config.ps1')
. (Join-Path $root 'ui.ps1')
. (Join-Path $root 'tools.ps1')
. (Join-Path $root 'agent.ps1')

Show-Header

while ($true) {
    Write-Host ""
    Write-Host "root@osint:~`$ " -ForegroundColor Green -NoNewline
    $userInput = Read-Host
    if ([string]::IsNullOrWhiteSpace($userInput)) { continue }
    $trim = $userInput.Trim()

    if ($trim -eq "/exit")  { Write-Host "`nbye" -ForegroundColor DarkGray; break }
    if ($trim -eq "/clear") { Show-Header; continue }
    if ($trim -like "/think*") {
        $a = ($trim -split '\s+',2)[-1]
        if ($a -eq "on")  { $script:ShowThinking = $true;  Write-Host "  reasoning: ON"  -ForegroundColor DarkYellow }
        elseif ($a -eq "off") { $script:ShowThinking = $false; Write-Host "  reasoning: OFF" -ForegroundColor DarkYellow }
        else { Write-Host "  Usage: /think on | /think off" -ForegroundColor DarkYellow }
        continue
    }

    Write-Host "`n...working..." -ForegroundColor DarkGray
    $answer = Run-Agent $trim
    Write-Host ""
    Write-Host $answer -ForegroundColor White
}
