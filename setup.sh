#!/usr/bin/env bash
# One-liner cross-OS bootstrapper (works from Bash, Zsh, Git Bash, and WSL)
# Usage: ./setup.sh [--scope user|workspace] [--dry-run] [--with-git]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "${SCRIPT_DIR}/scripts/terminals/setup-vscode-terminals.sh" "$@"
