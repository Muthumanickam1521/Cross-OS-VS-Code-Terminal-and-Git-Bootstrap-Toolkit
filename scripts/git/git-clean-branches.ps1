[CmdletBinding()]
param(
    [string]$BaseBranch = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_git-common.ps1')
Initialize-GitEnvironment | Out-Null

if (-not (Test-InsideGitRepo)) {
    throw 'Not inside a Git repository.'
}

$remotes = @(& git remote)
if ($remotes.Count -gt 0) {
    Invoke-GitSilent fetch --prune | Out-Null
}

$current = "$(Invoke-GitSilent branch --show-current)".Trim()
if (-not $BaseBranch) {
    $allLocal = @(Invoke-GitSilent for-each-ref '--format=%(refname:short)' refs/heads/)
    if ($allLocal -contains 'main') { $BaseBranch = 'main' }
    elseif ($allLocal -contains 'master') { $BaseBranch = 'master' }
    else { $BaseBranch = $current }
}

if (-not $BaseBranch) {
    Write-Host 'No commits/branches found yet; nothing to clean.' -ForegroundColor Yellow
    exit 0
}

$protected = @('main', 'master', 'develop', 'dev', 'staging', $current, $BaseBranch)
$merged = @(Invoke-GitSilent branch --merged $BaseBranch '--format=%(refname:short)')
$toDelete = @($merged | Where-Object { $_ -and ($protected -notcontains $_) })

if ($toDelete.Count -eq 0) {
    Write-Host ("No merged local branches to clean relative to '{0}'." -f $BaseBranch) -ForegroundColor Green
    exit 0
}

foreach ($b in $toDelete) {
    if ($DryRun) {
        Write-Host ("  [DRY RUN] Would delete merged branch: {0}" -f $b) -ForegroundColor Yellow
    } else {
        & git branch -d $b
    }
}
