[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_git-common.ps1')
$gitBin = Initialize-GitEnvironment

Write-Host '=== Git Doctor: Environment & Repository Health ===' -ForegroundColor Cyan
Write-Host ("Git Binary     : {0}" -f $gitBin)
Write-Host ("Git Version    : {0}" -f (& git --version))

$userName  = Invoke-GitSilent config user.name
$userEmail = Invoke-GitSilent config user.email
$autoCrlf  = Invoke-GitSilent config core.autocrlf
$defBranch = Invoke-GitSilent config init.defaultBranch

Write-Host ("user.name      : {0}" -f ($(if ($userName) { $userName } else { 'NOT SET' })))
Write-Host ("user.email     : {0}" -f ($(if ($userEmail) { $userEmail } else { 'NOT SET' })))
Write-Host ("core.autocrlf  : {0}" -f ($(if ($autoCrlf) { $autoCrlf } else { 'NOT SET' })))
Write-Host ("defaultBranch  : {0}" -f ($(if ($defBranch) { $defBranch } else { 'NOT SET' })))

$sshDir = Join-Path $HOME '.ssh'
$sshSummary = 'None found in ~/.ssh'
try {
    if (Test-Path -LiteralPath $sshDir -ErrorAction Stop) {
        $sshKeys = @(Get-ChildItem -LiteralPath $sshDir -Filter '*.pub' -ErrorAction Stop | Select-Object -ExpandProperty Name)
        if ($sshKeys.Count -gt 0) {
            $sshSummary = ($sshKeys -join ', ')
        }
    }
} catch {
    $sshSummary = 'Restricted / inaccessible (~/.ssh)'
}
Write-Host ("SSH Pub Keys   : {0}" -f $sshSummary)

if (Test-InsideGitRepo) {
    $topLevel    = Invoke-GitSilent rev-parse --show-toplevel
    $branch      = Invoke-GitSilent branch --show-current
    $statusLines = @(Invoke-GitSilent status --porcelain)
    $remotes     = @(Invoke-GitSilent remote -v)

    Write-Host "`n--- Current Repository ---" -ForegroundColor Cyan
    Write-Host ("Repo Root      : {0}" -f $topLevel)
    Write-Host ("Current Branch : {0}" -f ($(if ($branch) { $branch } else { '(detached / unborn HEAD)' })))
    Write-Host ("Working Tree   : {0}" -f ($(if ($statusLines.Count -eq 0) { 'Clean' } else { "$($statusLines.Count) changed/untracked path(s)" })))
    if ($remotes.Count -gt 0) {
        Write-Host 'Remotes        :'
        foreach ($r in $remotes) { Write-Host "  $r" }
    } else {
        Write-Host 'Remotes        : None configured'
    }
} else {
    Write-Host "`nCurrent directory is not yet a Git repository (run 'git init' to initialize)." -ForegroundColor Yellow
}
