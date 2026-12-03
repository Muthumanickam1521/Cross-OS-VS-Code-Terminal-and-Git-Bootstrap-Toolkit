[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Message = '',
    [switch]$Push
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_git-common.ps1')
Initialize-GitEnvironment | Out-Null

if (-not (Test-InsideGitRepo)) {
    throw 'Not inside a Git repository.'
}

& git add -A
$staged = @(& git diff --cached --name-only)
if ($staged.Count -eq 0) {
    Write-Host 'Working tree clean; nothing to commit.' -ForegroundColor Yellow
    exit 0
}

if (-not $Message) {
    $Message = "wip: checkpoint $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
}

& git status -sb
& git commit -m $Message
if ($LASTEXITCODE -ne 0) { throw 'git commit failed.' }

if ($Push) {
    $branch = (& git branch --show-current).Trim()
    & git push -u origin $branch
    if ($LASTEXITCODE -ne 0) { throw 'git push failed.' }
}
Write-Host 'Checkpoint saved.' -ForegroundColor Green
