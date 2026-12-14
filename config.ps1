# ============================================================
#  config.ps1  -  все настройки в одном месте
# ============================================================
$OllamaUrl    = "http://localhost:11434"
$Model        = "qwen-osint"   # имя модели как в 'ollama list'
$UA           = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36"
$MaxSteps     = 0       # 0 = без лимита шагов агента
$StopOnRepeat = $true   # стоп при зацикливании на одном вызове; $false = выключить
$SearchMax    = 10      # сколько результатов поиска отдавать модели
$OpenMax      = 8000    # сколько символов страницы отдавать модели
$ChatTimeout  = 600     # сек на ответ модели
$ConsoleW     = [Console]::WindowWidth
$script:ShowThinking = $false
