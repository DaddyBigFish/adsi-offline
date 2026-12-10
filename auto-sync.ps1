# Auto-sync for adsi-offline
# Watches the project folder and commits + pushes to GitHub on every save.
# Run:  powershell -ExecutionPolicy Bypass -File auto-sync.ps1
# Stop: Ctrl+C
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path
$git = "$env:LOCALAPPDATA\Programs\MinGit\cmd\git.exe"
if (-not (Test-Path $git)) { $git = 'git' }   # fall back to git on PATH
Set-Location $repo

function Sync-Now {
    & $git add -A
    $changes = & $git status --porcelain
    if (-not $changes) { return }
    $msg = "Update $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    & $git commit -m $msg | Out-Null
    & $git push origin main 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[$(Get-Date -Format HH:mm:ss)] pushed: $msg" -ForegroundColor Green
    } else {
        Write-Host "[$(Get-Date -Format HH:mm:ss)] push failed - will retry on next change" -ForegroundColor Red
    }
}

Write-Host "Watching $repo"
Write-Host "Every save will be committed and pushed to github.com/DaddyBigFish/adsi-offline (Ctrl+C to stop)"
Sync-Now   # sync anything already pending

$watcher = New-Object System.IO.FileSystemWatcher
$watcher.Path = $repo
$watcher.IncludeSubdirectories = $false   # ignore .git internals
$watcher.NotifyFilter = [System.IO.NotifyFilters]::LastWrite -bor [System.IO.NotifyFilters]::FileName
$watcher.EnableRaisingEvents = $true

while ($true) {
    $result = $watcher.WaitForChanged([System.IO.WatcherChangeTypes]::All, 1000)
    if (-not $result.TimedOut) {
        Start-Sleep -Milliseconds 800   # debounce: let the editor finish writing
        Sync-Now
    }
}
