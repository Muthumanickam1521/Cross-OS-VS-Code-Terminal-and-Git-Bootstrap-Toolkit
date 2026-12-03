#!/usr/bin/env bash
# Safely sync current branch: auto-stash dirty changes -> fetch/prune -> pull --rebase -> pop stash.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_git-common.sh
source "${SCRIPT_DIR}/_git-common.sh"
ensure_git >/dev/null

if ! is_git_repo; then
  echo "Error: Not inside a Git repository." >&2
  exit 1
fi

REMOTE="${1:-origin}"
BRANCH="${2:-$(git branch --show-current)}"
if [[ -z "${BRANCH}" ]]; then
  echo "Error: Detached HEAD; specify branch explicitly." >&2
  exit 1
fi

STASHED=0
if [[ -n "$(git status --porcelain)" ]]; then
  STAMP="$(date +%Y%m%d-%H%M%S)"
  echo "Stashing uncommitted changes..."
  git stash push -u -m "auto-sync-${STAMP}"
  STASHED=1
fi

echo "Fetching and pruning remotes..."
git fetch --all --prune

if git remote | grep -qx "${REMOTE}"; then
  echo "Rebasing '${BRANCH}' onto ${REMOTE}/${BRANCH}..."
  if ! git pull --rebase "${REMOTE}" "${BRANCH}"; then
    [[ "${STASHED}" -eq 1 ]] && echo "Pull failed; your changes remain safely stored in 'git stash list'." >&2
    exit 1
  fi
else
  echo "Remote '${REMOTE}' not configured; skipped pull."
fi

if [[ "${STASHED}" -eq 1 ]]; then
  echo "Restoring stashed changes..."
  git stash pop
fi

git status -sb
echo "Branch sync complete."
