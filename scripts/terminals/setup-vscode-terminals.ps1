[CmdletBinding()]
param(
    [ValidateSet('User', 'Workspace')]
    [string]$Scope = 'User',

    [string]$WorkspacePath = '',

    [string]$DefaultProfile = '',

    [switch]$DryRun,

    [switch]$WithGit
)

$ErrorActionPreference = 'Stop'

function Get-VSCodeOsKey {
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        return 'windows'
    }
    if ($IsWindows) { return 'windows' }
    if ($IsMacOS)   { return 'osx' }
    return 'linux'
}

function Get-SettingsTargetPath {
    param([string]$OsKey, [string]$TargetScope, [string]$RepoRoot)
    if ($TargetScope -eq 'Workspace') {
        return Join-Path (Join-Path $RepoRoot '.vscode') 'settings.json'
    }
    if ($OsKey -eq 'windows') {
        $appData = $env:APPDATA
        if (-not $appData) { $appData = Join-Path $HOME 'AppData\Roaming' }
        return Join-Path $appData 'Code\User\settings.json'
    }
    if ($OsKey -eq 'osx') {
        return Join-Path $HOME 'Library/Application Support/Code/User/settings.json'
    }
    $xdg = $env:XDG_CONFIG_HOME
    if (-not $xdg) { $xdg = Join-Path $HOME '.config' }
    return Join-Path $xdg 'Code/User/settings.json'
}

function Remove-JsoncCommentsAndTrailingCommas {
    param([string]$Text)
    $cleaned = [regex]::Replace($Text, '("(?:\\.|[^"\\])*")|//[^\r\n]*|/\*[\s\S]*?\*/', {
        param($m)
        if ($m.Groups[1].Success) { return $m.Groups[1].Value }
        return ''
    })
    return [regex]::Replace($cleaned, ',(\s*[}\]])', '$1')
}

function Expand-VSCodeEnvPath {
    param([string]$RawPath)
    return [regex]::Replace($RawPath, '\$\{env:([^}]+)\}', {
        param($m)
        $val = [Environment]::GetEnvironmentVariable($m.Groups[1].Value)
        if ($val) { return $val }
        return ''
    })
}

$repoRoot = $WorkspacePath
if (-not $repoRoot) {
    $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
}

$osKey = Get-VSCodeOsKey
$targetPath = Get-SettingsTargetPath -OsKey $osKey -TargetScope $Scope -RepoRoot $repoRoot
$templatePath = Join-Path $repoRoot 'configs\vscode-terminals.cross-os.json'

if (-not (Test-Path -LiteralPath $templatePath)) {
    throw "Cross-OS template not found at: $templatePath"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$templateRaw = [System.IO.File]::ReadAllText($templatePath, [System.Text.Encoding]::UTF8)
$patchObj = (Remove-JsoncCommentsAndTrailingCommas -Text $templateRaw) | ConvertFrom-Json

$existingObj = New-Object PSCustomObject
if (Test-Path -LiteralPath $targetPath) {
    $existingRaw = [System.IO.File]::ReadAllText($targetPath, [System.Text.Encoding]::UTF8).Trim()
    if ($existingRaw) {
        $existingObj = (Remove-JsoncCommentsAndTrailingCommas -Text $existingRaw) | ConvertFrom-Json
    }
}

$defaultKey = "terminal.integrated.defaultProfile.$osKey"
$existingDefault = $null
if ($existingObj.PSObject.Properties[$defaultKey]) {
    $existingDefault = $existingObj.PSObject.Properties[$defaultKey].Value
}

foreach ($prop in $patchObj.PSObject.Properties) {
    $existingObj | Add-Member -Force -MemberType NoteProperty -Name $prop.Name -Value $prop.Value
}

if ($DefaultProfile) {
    $existingObj | Add-Member -Force -MemberType NoteProperty -Name $defaultKey -Value $DefaultProfile
} elseif ($existingDefault) {
    $existingObj | Add-Member -Force -MemberType NoteProperty -Name $defaultKey -Value $existingDefault
}

# Report which profiles actually resolve on this machine
$activeProfilesProp = $existingObj.PSObject.Properties["terminal.integrated.profiles.$osKey"]
Write-Host "=== Cross-OS VS Code Terminal Auto-Config ===" -ForegroundColor Cyan
Write-Host ("OS Key       : {0}" -f $osKey)
Write-Host ("Target Scope : {0} ({1})" -f $Scope, $targetPath)

if ($activeProfilesProp) {
    foreach ($prof in $activeProfilesProp.Value.PSObject.Properties) {
        $resolved = 'NOT INSTALLED'
        $candidates = @($prof.Value.path)
        foreach ($cand in $candidates) {
            $expanded = Expand-VSCodeEnvPath -RawPath $cand
            if ($expanded -and (Test-Path -LiteralPath $expanded)) {
                $resolved = $expanded
                break
            }
        }
        Write-Host ("  [{0,-14}] -> {1}" -f $prof.Name, $resolved)
    }
}

$finalDefault = $existingObj.PSObject.Properties[$defaultKey].Value
Write-Host ("Default      : {0}" -f $finalDefault)

$renderedJson = $existingObj | ConvertTo-Json -Depth 10

if ($DryRun) {
    Write-Host "`n[DRY RUN] No files written. Preview of merged settings:" -ForegroundColor Yellow
    Write-Output $renderedJson
    exit 0
}

$parentDir = Split-Path -Parent $targetPath
if (-not (Test-Path -LiteralPath $parentDir)) {
    New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
}

if (Test-Path -LiteralPath $targetPath) {
    $backupPath = "$targetPath.bak"
    Copy-Item -LiteralPath $targetPath -Destination $backupPath -Force
    Write-Host ("Backup saved : {0}" -f $backupPath) -ForegroundColor DarkGray
}

[System.IO.File]::WriteAllText($targetPath, ($renderedJson + [Environment]::NewLine), $utf8NoBom)
Write-Host ("Updated OK   : {0}" -f $targetPath) -ForegroundColor Green

if ($WithGit) {
    $gitSetup = Join-Path $repoRoot 'scripts\git\git-setup.ps1'
    if (Test-Path -LiteralPath $gitSetup) {
        & $gitSetup
    }
}
