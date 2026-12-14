# ============================================================
#  ui.ps1  -  глаз, баннер, шапка
# ============================================================
function Write-Center {
    param([string]$Text, [string]$Color = "Green")
    $pad = [Math]::Max(0, [int](($ConsoleW - $Text.Length) / 2))
    Write-Host ((" " * $pad) + $Text) -ForegroundColor $Color
}

$Eye = @(
"                        ...''',;;:cccccccc::;,..",
"                     ..,,,;;:cccc:::::ccccclloooolc;'.",
"                 .',,;;::::::::loodxk0kkxxkxxdocccc;;'..",
"             ..,:;;;;,,;;coxldKNWWWMMMMWNNWWNNKkdolcccc:,.",
"          .',,;;;,,';lxo:...dXWMMMMMMMMMWNkloOXNNNX0koc:coo;..",
"       ..,,,;;,,,,:ldl'   .kWMMMWXXNWMMMMXd..':d0XWWN0d:;lkd,",
"    ..,,,,;;,,,''':loc.   lKMMMNl. .c0KNWNK:   ..';lx00X0l,cxo,.",
"  ..''..''''''cooc.    cONMMX;    .lOXWNO;       ,ddx00occl:.",
"..''..   .':odc.       .x0KKKkolcld000xc.        .cxxxkkdl:,..",
"..''..  ;dxolc;'        .lxx000kkxx00kc.         ..;looolllol:'..",
"..''..  ..':lloolc:,..    'lxkkkkk0kd,   ..':clc::::;,;::;,''..",
".....  ....'',,;;;;:ccc::;;,''',:lodddol:,;;:clllolc:;;,'.........",
"   ....    ''''',,,;;::cccccclllloooollllccc:c::::;,'..",
"     ........  '''''',,,,;;;;;;;;:ccccc::::::::;;;,,''...",
"           ......      ''''',,,,;;;;,''''''",
"                   ..................."
)

$Banner = @(
" ██████╗ ███████╗██╗███╗   ██╗████████╗",
"██╔═══██╗██╔════╝██║████╗  ██║╚══██╔══╝",
"██║   ██║███████╗██║██╔██╗ ██║   ██║   ",
"██║   ██║╚════██║██║██║╚██╗██║   ██║   ",
"╚██████╔╝███████║██║██║ ╚████║   ██║   ",
" ╚═════╝ ╚══════╝╚═╝╚═╝  ╚═══╝   ╚═╝   "
)

function Show-Header {
    $Host.UI.RawUI.BackgroundColor = "Black"
    $Host.UI.RawUI.ForegroundColor = "Green"
    Clear-Host
    $eyeMax = ($Eye | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
    $eyePad = [Math]::Max(0, [int](($ConsoleW - $eyeMax) / 2))
    Write-Host ""
    foreach ($l in $Eye) { Write-Host ((" " * $eyePad) + $l) -ForegroundColor DarkGreen }
    Write-Host ""
    foreach ($l in $Banner) { Write-Center $l "Green" }
    Write-Host ""
    Write-Center "I N T E L L I G E N C E   T E R M I N A L" "DarkGray"
    Write-Host ""
    $status = "OFFLINE"; $col = "Red"
    try { Invoke-RestMethod -Uri "$OllamaUrl/api/tags" -TimeoutSec 4 -ErrorAction Stop | Out-Null; $status = "ONLINE"; $col = "Green" } catch {}
    Write-Center "--------------------------------------------" "DarkGray"
    Write-Center ("LOCAL AI ENGINE : " + $status) $col
    Write-Center ("MODEL           : " + $Model.ToUpper()) "Gray"
    Write-Center  "TOOLS           : search / open / dns / whois / geo" "Green"
    Write-Center  "STEP LIMIT      : UNLIMITED" "Green"
    Write-Center "--------------------------------------------" "DarkGray"
    Write-Host ""
    Write-Center "Just type your request - the model picks tools on its own." "Gray"
    Write-Center "utility: /think on|off   /clear   /exit" "DarkGray"
    Write-Host ""
    if ($status -eq "OFFLINE") { Write-Center "!! Ollama offline. Run 'ollama serve' and restart." "Red"; Write-Host "" }
}
