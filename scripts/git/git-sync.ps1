[CmdletBinding()]
param(
    [string]$Remote = 'origin',
    [string]$Branch = ''
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_git-common.ps1')
Initialize-GitEnvironment | Out-Null

if (-not (Test-InsideGitRepo)) {
    throw 'Not inside a Git repository.'
}

if (-not $Branch) {
    $Branch = (& git branch --show-current).Trim()
}
if (-not $Branch) {
    throw 'Detached HEAD detected; pass -Branch explicitly.'
}

$dirty = @(& git status --porcelain)
$stashed = $false
if ($dirty.Count -gt 0) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    Write-Host 'Stashing uncommitted changes...' -ForegroundColor Yellow
    & git stash push -u -m "auto-sync-$stamp"
    if ($LASTEXITCODE -ne 0) { throw 'git stash failed.' }
    $stashed = $true
}

Write-Host 'Fetching and pruning remotes...' -ForegroundColor Cyan
& git fetch --all --prune
if ($LASTEXITCODE -ne 0) { throw 'git fetch failed.' }

$remotes = @(& git remote)
if ($remotes -contains $Remote) {
    Write-Host ("Rebasing '{0}' onto {1}/{0}..." -f $Branch, $Remote) -ForegroundColor Cyan
    & git pull --rebase $Remote $Branch
    if ($LASTEXITCODE -ne 0) {
        if ($stashed) {
            Write-Host 'Pull failed; your local changes remain safely stored in git stash list.' -ForegroundColor Red
        }
        throw 'git pull --rebase failed.'
    }
} else {
    Write-Host ("Remote '{0}' not configured; skipped pull." -f $Remote) -ForegroundColor Yellow
}

if ($stashed) {
    Write-Host 'Restoring stashed changes...' -ForegroundColor Cyan
    & git stash pop
    if ($LASTEXITCODE -ne 0) {
        throw 'Stash pop encountered conflicts; resolve them and run git status.'
    }
}

& git status -sb
Write-Host 'Branch sync complete.' -ForegroundColor Green
