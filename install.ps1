param(
    [switch]$NoLaunch
)

# Установщик MemeAlerts Overlay.
# Проверяет Node.js и зависимости, ставит их при необходимости,
# создаёт ярлык на рабочем столе и запускает приложение.

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$desktop = [Environment]::GetFolderPath("Desktop")
$shortcutPath = Join-Path $desktop "MemeAlerts.lnk"
$launchBat = Join-Path $root "launch.bat"

function Write-Step([string]$Text) { Write-Host ""; Write-Host "== $Text ==" -ForegroundColor Cyan }
function Write-Ok([string]$Text) { Write-Host "OK: $Text" -ForegroundColor Green }
function Write-Warn([string]$Text) { Write-Host "!! $Text" -ForegroundColor Yellow }
function Write-Fail([string]$Text) { Write-Host "ERROR: $Text" -ForegroundColor Red }

Write-Host "MemeAlerts Overlay — установка" -ForegroundColor Cyan
Write-Host "Папка: $root"

# 1. Node.js
Write-Step "1. Проверка Node.js"
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    Write-Warn "Node.js не найден."
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        Write-Host "Установка Node.js LTS через winget..."
        & winget install --id OpenJS.NodeJS.LTS -e --accept-source-agreements --accept-package-agreements
        $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
        $node = Get-Command node -ErrorAction SilentlyContinue
    }
    if (-not $node) {
        Write-Fail "Node.js не установлен. Установи Node.js 18+ с https://nodejs.org/ и запусти install.ps1 снова."
        Read-Host "Нажми Enter для выхода"
        exit 1
    }
}
$nodeVersion = (& node --version) -replace '^v', ''
$major = [int]($nodeVersion.Split('.')[0])
if ($major -lt 18) {
    Write-Fail "Нужен Node.js 18 или новее. Сейчас: $nodeVersion. Скачай новую версию с https://nodejs.org/"
    Read-Host "Нажми Enter для выхода"
    exit 1
}
Write-Ok "Node.js $nodeVersion"

# 2. Зависимости
Write-Step "2. Проверка зависимостей"
if (-not (Test-Path -LiteralPath (Join-Path $root "node_modules\electron\dist\electron.exe"))) {
    Write-Host "Установка зависимостей (npm install)..."
    Push-Location $root
    try {
        & npm install --no-audit --no-fund
        if ($LASTEXITCODE -ne 0) {
            Write-Fail "npm install завершился с ошибкой."
            Read-Host "Нажми Enter для выхода"
            exit 1
        }

        # Надежный поиск electron.exe: основной путь или кэш @electron/get.
        $electronExe = Join-Path $root "node_modules\electron\dist\electron.exe"
        if (-not (Test-Path -LiteralPath $electronExe)) {
            Write-Warn "Electron не распаковался автоматически. Пробую восстановить..."
            $cacheRoot = Join-Path $env:LOCALAPPDATA "electron\Cache"
            $zip = $null
            if (Test-Path -LiteralPath $cacheRoot) {
                $zip = Get-ChildItem -LiteralPath $cacheRoot -Recurse -Filter "electron-v*.zip" -ErrorAction SilentlyContinue |
                    Sort-Object LastWriteTime -Descending | Select-Object -First 1
            }
            if ($null -eq $zip) {
                # Скачаем electron по версии из package.json.
                $ver = (Get-Content -Raw -LiteralPath (Join-Path $root "node_modules\electron\package.json") | ConvertFrom-Json).version
                $url = "https://github.com/electron/electron/releases/download/v$ver/electron-v$ver-win32-x64.zip"
                $zipPath = Join-Path $env:TEMP "electron-v$ver-win32-x64.zip"
                Write-Host "Скачивание $url ..."
                Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing
                $zip = Get-Item -LiteralPath $zipPath
            }
            $dist = Join-Path $root "node_modules\electron\dist"
            New-Item -ItemType Directory -Force -Path $dist | Out-Null
            Expand-Archive -LiteralPath $zip.FullName -DestinationPath $dist -Force
            Set-Content -LiteralPath (Join-Path $root "node_modules\electron\path.txt") -Value "electron.exe" -NoNewline
        }
        if (-not (Test-Path -LiteralPath (Join-Path $root "node_modules\electron\dist\electron.exe"))) {
            Write-Fail "Не удалось установить Electron. Удали папку node_modules и запусти install.ps1 снова."
            Read-Host "Нажми Enter для выхода"
            exit 1
        }
    }
    finally {
        Pop-Location
    }
}
Write-Ok "Зависимости установлены"

# 3. Файл .env
Write-Step "3. Настройка ссылки виджета"
$envFile = Join-Path $root ".env"
if (-not (Test-Path -LiteralPath $envFile)) {
    if (Test-Path -LiteralPath (Join-Path $root ".env.example")) {
        Copy-Item -LiteralPath (Join-Path $root ".env.example") -Destination $envFile
        Write-Ok "Создан .env из .env.example. Вставь в него свою ссылку виджета MemeAlerts."
    }
    else {
        Set-Content -LiteralPath $envFile -Value "MEMEALERTS_URL=" -Encoding UTF8
    }
}

# 4. Ярлык на рабочем столе
Write-Step "4. Ярлык на рабочем столе"
if (-not (Test-Path -LiteralPath $launchBat)) {
    Write-Fail "Не найден launch.bat в папке проекта."
    Read-Host "Нажми Enter для выхода"
    exit 1
}
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $launchBat
$shortcut.WorkingDirectory = $root
$shortcut.IconLocation = (Join-Path $root "tray.png")
$shortcut.Description = "MemeAlerts Overlay"
$shortcut.Save()
Write-Ok "Ярлык: $shortcutPath"

# 5. Запуск
if (-not $NoLaunch) {
    Write-Step "5. Запуск"
    Start-Process -FilePath $launchBat -WorkingDirectory $root
    Write-Ok "MemeAlerts запущен"
}
else {
    Write-Host ""
    Write-Host "Запуск: дважды щёлкни ярлык MemeAlerts на рабочем столе." -ForegroundColor Green
}

Write-Host ""
Write-Host "Готово." -ForegroundColor Green
Write-Host "Настройка: открой ярлык MemeAlerts, вставь ссылку виджета в поле OVERLAY URL и нажми START."
