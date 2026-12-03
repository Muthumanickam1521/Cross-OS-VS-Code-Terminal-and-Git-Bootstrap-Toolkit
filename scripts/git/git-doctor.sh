#!/usr/bin/env bash
# Check Git installation, identity, SSH keys, line-ending settings, and repository status.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_git-common.sh
source "${SCRIPT_DIR}/_git-common.sh"
GIT_BIN="$(ensure_git)"

echo "=== Git Doctor: Environment & Repository Health ==="
echo "Git Binary     : ${GIT_BIN}"
echo "Git Version    : $(git --version)"
echo "user.name      : $(git config user.name 2>/dev/null || echo 'NOT SET')"
echo "user.email     : $(git config user.email 2>/dev/null || echo 'NOT SET')"
echo "core.autocrlf  : $(git config core.autocrlf 2>/dev/null || echo 'NOT SET')"
echo "defaultBranch  : $(git config init.defaultBranch 2>/dev/null || echo 'NOT SET')"

SSH_KEYS=""
if [[ -d "${HOME}/.ssh" ]]; then
  SSH_KEYS="$(find "${HOME}/.ssh" -maxdepth 1 -name '*.pub' -exec basename {} \; 2>/dev/null | paste -sd ', ' - || true)"
fi
echo "SSH Pub Keys   : ${SSH_KEYS:-None found in ~/.ssh}"

if is_git_repo; then
  echo ""
  echo "--- Current Repository ---"
  echo "Repo Root      : $(git rev-parse --show-toplevel)"
  BRANCH="$(git branch --show-current 2>/dev/null || true)"
  echo "Current Branch : ${BRANCH:-(detached / unborn HEAD)}"
  CHANGED_COUNT="$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  if [[ "${CHANGED_COUNT}" -eq 0 ]]; then
    echo "Working Tree   : Clean"
  else
    echo "Working Tree   : ${CHANGED_COUNT} changed/untracked path(s)"
  fi
  REMOTES="$(git remote -v 2>/dev/null || true)"
  if [[ -n "${REMOTES}" ]]; then
    echo "Remotes        :"
    printf '%s\n' "${REMOTES}" | sed 's/^/  /'
  else
    echo "Remotes        : None configured"
  fi
else
  echo ""
  echo "Current directory is not yet a Git repository (run 'git init' to initialize)."
fi
