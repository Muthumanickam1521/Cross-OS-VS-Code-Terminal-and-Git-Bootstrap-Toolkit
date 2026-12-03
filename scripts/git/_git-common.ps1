# Shared Git discovery helper for Windows PowerShell 5.1+ and cross-platform pwsh.

function Initialize-GitEnvironment {
    $existing = Get-Command git -ErrorAction SilentlyContinue
    if ($existing) {
        return $existing.Source
    }

    $candidates = @(
        "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe",
        "$env:ProgramFiles\Git\cmd\git.exe",
        "${env:ProgramFiles(x86)}\Git\cmd\git.exe",
        '/opt/homebrew/bin/git',
        '/usr/local/bin/git',
        '/usr/bin/git'
    )

    foreach ($cand in $candidates) {
        if ($cand -and (Test-Path -LiteralPath $cand)) {
            $dir = Split-Path -Parent $cand
            $sep = [System.IO.Path]::PathSeparator
            $env:PATH = "$dir$sep$env:PATH"
            return $cand
        }
    }

    throw 'Git executable not found. Install Git or add it to PATH.'
}

function Test-InsideGitRepo {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & git rev-parse --is-inside-work-tree 2>$null
        return ($LASTEXITCODE -eq 0 -and "$out".Trim() -eq 'true')
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Invoke-GitSilent {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$GitArgs)
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        return (& git @GitArgs 2>$null)
    } finally {
        $ErrorActionPreference = $prevEap
    }
}
