$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'
$installer = 'https://raw.githubusercontent.com/RandomKid24/claude-terminal-browser-edit/main/scripts/install-wsl.sh'

if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    throw 'winget is missing. Install "App Installer" from the Microsoft Store, then run this again.'
}

winget.exe list --id AmanThanvi.noctty -e --accept-source-agreements | Out-Null
if ($LASTEXITCODE -ne 0) {
    winget.exe install --id AmanThanvi.noctty -e --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { throw "winget could not install Noctty (exit $LASTEXITCODE)" }
}

# Older versions of wsl.exe ignore WSL_UTF8 and put a null character after every letter.
$ubuntu = wsl.exe --list --quiet |
    ForEach-Object { ($_ -replace "`0", '').Trim() } |
    Where-Object { $_ -like 'Ubuntu*' } |
    Select-Object -First 1

if (-not $ubuntu) {
    wsl.exe --install -d Ubuntu
    if ($LASTEXITCODE -ne 0) { throw "WSL could not install Ubuntu (exit $LASTEXITCODE). Run PowerShell as administrator and try again." }
    Write-Host ''
    Write-Host 'Ubuntu is installed. Restart Windows if it asked you to, open Ubuntu once to create your username, then run this command again.'
    return
}

$needsCurl = 'command -v curl >/dev/null || { sudo apt-get update && sudo apt-get install -y curl; }'
wsl.exe -d $ubuntu --exec bash -lc "set -o pipefail; { $needsCurl; } && curl -fsSL $installer | bash"
if ($LASTEXITCODE -ne 0) { throw "setup inside $ubuntu failed (exit $LASTEXITCODE)" }
