#!/usr/bin/env bash
# Cross-OS VS Code terminal auto-configuration entrypoint for Bash / Zsh / Git Bash / WSL.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SCOPE="user"
WORKSPACE_PATH=""
DEFAULT_PROFILE=""
DRY_RUN=0
WITH_GIT=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scope)
      SCOPE="${2:-user}"
      shift 2
      ;;
    --workspace)
      SCOPE="workspace"
      if [[ $# -ge 2 && "${2:-}" != --* ]]; then
        WORKSPACE_PATH="$2"
        shift 2
      else
        shift 1
      fi
      ;;
    --default-profile)
      DEFAULT_PROFILE="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift 1
      ;;
    --with-git)
      WITH_GIT=1
      shift 1
      ;;
    -h|--help)
      echo "Usage: $(basename "$0") [--scope user|workspace] [--workspace [dir]] [--default-profile NAME] [--dry-run] [--with-git]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

UNAME_S="$(uname -s 2>/dev/null || echo Unknown)"

# On Windows (Git Bash / MSYS / MINGW / Cygwin), use native PowerShell if Python is absent
case "${UNAME_S}" in
  MINGW*|MSYS*|CYGWIN*)
    if command -v powershell.exe >/dev/null 2>&1; then
      PS_SCOPE="User"
      [[ "${SCOPE,,}" == "workspace" ]] && PS_SCOPE="Workspace"
      PS_SCRIPT="$(cygpath -w "${SCRIPT_DIR}/setup-vscode-terminals.ps1" 2>/dev/null || echo "${SCRIPT_DIR}/setup-vscode-terminals.ps1")"
      PS_ARGS=(-NoProfile -ExecutionPolicy Bypass -File "${PS_SCRIPT}" -Scope "${PS_SCOPE}")
      if [[ -n "${WORKSPACE_PATH}" ]]; then
        PS_WS="$(cygpath -w "${WORKSPACE_PATH}" 2>/dev/null || echo "${WORKSPACE_PATH}")"
        PS_ARGS+=(-WorkspacePath "${PS_WS}")
      fi
      [[ -n "${DEFAULT_PROFILE}" ]] && PS_ARGS+=(-DefaultProfile "${DEFAULT_PROFILE}")
      [[ "${DRY_RUN}" -eq 1 ]] && PS_ARGS+=(-DryRun)
      [[ "${WITH_GIT}" -eq 1 ]] && PS_ARGS+=(-WithGit)
      powershell.exe "${PS_ARGS[@]}"
      exit $?
    fi
    ;;
esac

# On Linux / macOS / WSL (or if Python 3 is available), run the cross-OS Python configurator
PY_BIN=""
for candidate in python3 python; do
  if command -v "${candidate}" >/dev/null 2>&1; then
    PY_BIN="${candidate}"
    break
  fi
done

if [[ -n "${PY_BIN}" ]]; then
  PY_ARGS=("${SCRIPT_DIR}/setup_vscode_terminals.py" --scope "${SCOPE,,}")
  [[ -n "${WORKSPACE_PATH}" ]] && PY_ARGS+=(--workspace-dir "${WORKSPACE_PATH}")
  [[ -n "${DEFAULT_PROFILE}" ]] && PY_ARGS+=(--default-profile "${DEFAULT_PROFILE}")
  [[ "${DRY_RUN}" -eq 1 ]] && PY_ARGS+=(--dry-run)
  "${PY_BIN}" "${PY_ARGS[@]}"
elif command -v pwsh >/dev/null 2>&1; then
  PS_SCOPE="User"
  [[ "${SCOPE,,}" == "workspace" ]] && PS_SCOPE="Workspace"
  PWSH_ARGS=(-NoProfile -File "${SCRIPT_DIR}/setup-vscode-terminals.ps1" -Scope "${PS_SCOPE}")
  [[ -n "${WORKSPACE_PATH}" ]] && PWSH_ARGS+=(-WorkspacePath "${WORKSPACE_PATH}")
  [[ -n "${DEFAULT_PROFILE}" ]] && PWSH_ARGS+=(-DefaultProfile "${DEFAULT_PROFILE}")
  [[ "${DRY_RUN}" -eq 1 ]] && PWSH_ARGS+=(-DryRun)
  pwsh "${PWSH_ARGS[@]}"
elif command -v jq >/dev/null 2>&1; then
  if [[ "${SCOPE,,}" == "workspace" ]]; then
    TARGET_ROOT="${WORKSPACE_PATH:-${REPO_ROOT}}"
    TARGET="${TARGET_ROOT}/.vscode/settings.json"
  elif [[ "${UNAME_S}" == "Darwin" ]]; then
    TARGET="${HOME}/Library/Application Support/Code/User/settings.json"
  else
    TARGET="${XDG_CONFIG_HOME:-${HOME}/.config}/Code/User/settings.json"
  fi
  TEMPLATE="${REPO_ROOT}/configs/vscode-terminals.cross-os.json"
  EXISTING="{}"
  [[ -f "${TARGET}" ]] && EXISTING="$(cat "${TARGET}")"
  MERGED="$(jq -s '.[0] * .[1]' <(printf '%s\n' "${EXISTING}") "${TEMPLATE}")"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    printf '[DRY RUN] Target: %s\n%s\n' "${TARGET}" "${MERGED}"
    exit 0
  fi
  mkdir -p "$(dirname "${TARGET}")"
  [[ -f "${TARGET}" ]] && cp "${TARGET}" "${TARGET}.bak"
  printf '%s\n' "${MERGED}" > "${TARGET}"
  echo "Updated OK: ${TARGET}"
else
  echo "Error: One of python3, pwsh, jq, or powershell.exe is required to merge JSON safely." >&2
  exit 1
fi

if [[ "${WITH_GIT}" -eq 1 && -f "${REPO_ROOT}/scripts/git/git-setup.sh" ]]; then
  bash "${REPO_ROOT}/scripts/git/git-setup.sh"
fi
