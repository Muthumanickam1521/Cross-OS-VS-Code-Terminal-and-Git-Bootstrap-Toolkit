#!/usr/bin/env bash
# Stage all changes, create a clean commit (custom message or timestamped WIP), and optionally push.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_git-common.sh
source "${SCRIPT_DIR}/_git-common.sh"
ensure_git >/dev/null

if ! is_git_repo; then
  echo "Error: Not inside a Git repository." >&2
  exit 1
fi

MESSAGE=""
PUSH=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --push|-p) PUSH=1; shift ;;
    -m|--message) MESSAGE="${2:-}"; shift 2 ;;
    *)
      if [[ -z "${MESSAGE}" ]]; then
        MESSAGE="$1"
        shift
      else
        echo "Usage: $(basename "$0") [MESSAGE] [--push]" >&2
        exit 1
      fi
      ;;
  esac
done

git add -A
if git diff --cached --quiet; then
  echo "Working tree clean; nothing to commit."
  exit 0
fi

[[ -z "${MESSAGE}" ]] && MESSAGE="wip: checkpoint $(date '+%Y-%m-%d %H:%M:%S')"

git status -sb
git commit -m "${MESSAGE}"

if [[ "${PUSH}" -eq 1 ]]; then
  BRANCH="$(git branch --show-current)"
  git push -u origin "${BRANCH}"
fi
echo "Checkpoint saved."
