@echo off
setlocal
REM One-liner Windows bootstrapper (works from CMD, PowerShell, or Explorer)
REM Usage: setup.cmd [-Scope User|Workspace] [-DryRun] [-WithGit]

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\terminals\setup-vscode-terminals.ps1" %*
exit /b %ERRORLEVEL%
