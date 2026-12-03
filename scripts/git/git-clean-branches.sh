#!/usr/bin/env bash
# Prune stale remote refs and delete local branches already merged into main/master.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_git-common.sh
source "${SCRIPT_DIR}/_git-common.sh"
ensure_git >/dev/null

if ! is_git_repo; then
  echo "Error: Not inside a Git repository." >&2
  exit 1
fi

DRY_RUN=0
BASE_BRANCH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --base)    BASE_BRANCH="${2:-}"; shift 2 ;;
    *) echo "Usage: $(basename "$0") [--base BRANCH] [--dry-run]" >&2; exit 1 ;;
  esac
done

[[ -n "$(git remote)" ]] && git fetch --prune >/dev/null 2>&1 || true

CURRENT="$(git branch --show-current)"
if [[ -z "${BASE_BRANCH}" ]]; then
  if git show-ref --verify --quiet refs/heads/main; then
    BASE_BRANCH="main"
  elif git show-ref --verify --quiet refs/heads/master; then
    BASE_BRANCH="master"
  else
    BASE_BRANCH="${CURRENT}"
  fi
fi

if [[ -z "${BASE_BRANCH}" ]]; then
  echo "No commits/branches found yet; nothing to clean."
  exit 0
fi

FOUND=0
while IFS= read -r branch; do
  [[ -z "${branch}" ]] && continue
  case "${branch}" in
    main|master|develop|dev|staging|"${CURRENT}"|"${BASE_BRANCH}") continue ;;
  esac
  FOUND=1
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "  [DRY RUN] Would delete merged branch: ${branch}"
  else
    git branch -d "${branch}"
  fi
done < <(git branch --merged "${BASE_BRANCH}" --format='%(refname:short)' 2>/dev/null || true)

[[ "${FOUND}" -eq 0 ]] && echo "No merged local branches to clean relative to '${BASE_BRANCH}'."
