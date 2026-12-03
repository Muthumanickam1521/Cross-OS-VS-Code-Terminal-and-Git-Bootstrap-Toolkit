[CmdletBinding()]
param(
    [ValidateSet('Global', 'Local')]
    [string]$Scope = 'Global',

    [string]$UserName = '',
    [string]$UserEmail = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_git-common.ps1')
$gitBin = Initialize-GitEnvironment

$isWin = ($PSVersionTable.PSVersion.Major -lt 6) -or $IsWindows
$autoCrlf = if ($isWin) { 'true' } else { 'input' }
$scopeFlag = if ($Scope -eq 'Global') { '--global' } else { '--local' }

if ($Scope -eq 'Local' -and -not (Test-InsideGitRepo)) {
    throw 'Cannot apply -Scope Local outside a Git repository.'
}

$settings = [ordered]@{
    'init.defaultBranch' = 'main'
    'core.autocrlf'      = $autoCrlf
    'core.quotepath'     = 'false'
    'fetch.prune'        = 'true'
    'pull.rebase'        = 'false'
    'rerere.enabled'     = 'true'
    'color.ui'           = 'auto'
    'alias.st'           = 'status -sb'
    'alias.lg'           = 'log --oneline --graph --decorate -n 20'
    'alias.last'         = 'log -1 HEAD --stat'
    'alias.unstage'      = 'restore --staged'
    'alias.branches'     = 'branch -vv'
}

if ($UserName)  { $settings['user.name']  = $UserName }
if ($UserEmail) { $settings['user.email'] = $UserEmail }

Write-Host ("=== Git Baseline Setup ({0}) ===" -f $Scope) -ForegroundColor Cyan
Write-Host ("Git Binary : {0}" -f $gitBin)

foreach ($key in $settings.Keys) {
    $val = $settings[$key]
    if ($DryRun) {
        Write-Host ("  [DRY RUN] git config {0} {1} ""{2}""" -f $scopeFlag, $key, $val) -ForegroundColor Yellow
    } else {
        & git config $scopeFlag $key $val
        Write-Host ("  Set {0,-20} = {1}" -f $key, $val)
    }
}

if (-not $DryRun) {
    Write-Host 'Git baseline configuration complete.' -ForegroundColor Green
}
