#!/usr/bin/env bash
# Configure cross-OS Git defaults, line-ending safety, and essential aliases.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_git-common.sh
source "${SCRIPT_DIR}/_git-common.sh"
GIT_BIN="$(ensure_git)"

SCOPE="--global"
USER_NAME=""
USER_EMAIL=""
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scope)
      [[ "${2:-global}" == "local" ]] && SCOPE="--local" || SCOPE="--global"
      shift 2
      ;;
    --name)
      USER_NAME="${2:-}"
      shift 2
      ;;
    --email)
      USER_EMAIL="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift 1
      ;;
    *)
      echo "Usage: $(basename "$0") [--scope global|local] [--name NAME] [--email EMAIL] [--dry-run]" >&2
      exit 1
      ;;
  esac
done

if [[ "${SCOPE}" == "--local" ]] && ! is_git_repo; then
  echo "Error: --scope local requires running inside a Git repository." >&2
  exit 1
fi

UNAME_S="$(uname -s 2>/dev/null || echo Unknown)"
AUTOCRLF="input"
case "${UNAME_S}" in
  MINGW*|MSYS*|CYGWIN*) AUTOCRLF="true" ;;
esac

apply_cfg() {
  local k="$1" v="$2"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    printf '  [DRY RUN] git config %s %s "%s"\n' "${SCOPE}" "${k}" "${v}"
  else
    git config "${SCOPE}" "${k}" "${v}"
    printf '  Set %-20s = %s\n' "${k}" "${v}"
  fi
}

echo "=== Git Baseline Setup (${SCOPE#--}) ==="
echo "Git Binary : ${GIT_BIN}"

apply_cfg "init.defaultBranch" "main"
apply_cfg "core.autocrlf"      "${AUTOCRLF}"
apply_cfg "core.quotepath"     "false"
apply_cfg "fetch.prune"        "true"
apply_cfg "pull.rebase"        "false"
apply_cfg "rerere.enabled"     "true"
apply_cfg "color.ui"           "auto"
apply_cfg "alias.st"           "status -sb"
apply_cfg "alias.lg"           "log --oneline --graph --decorate -n 20"
apply_cfg "alias.last"         "log -1 HEAD --stat"
apply_cfg "alias.unstage"      "restore --staged"
apply_cfg "alias.branches"     "branch -vv"

[[ -n "${USER_NAME}" ]]  && apply_cfg "user.name"  "${USER_NAME}"
[[ -n "${USER_EMAIL}" ]] && apply_cfg "user.email" "${USER_EMAIL}"

[[ "${DRY_RUN}" -eq 0 ]] && echo "Git baseline configuration complete."
