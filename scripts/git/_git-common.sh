#!/usr/bin/env bash
# Shared Git discovery helper for Bash / Zsh / Git Bash / WSL.

ensure_git() {
  if command -v git >/dev/null 2>&1; then
    command -v git
    return 0
  fi

  local candidates=(
    "${LOCALAPPDATA:-}/Programs/Git/cmd"
    "/c/Program Files/Git/cmd"
    "/c/Users/${USERNAME:-${USER:-}}/AppData/Local/Programs/Git/cmd"
    "/opt/homebrew/bin"
    "/usr/local/bin"
    "/usr/bin"
  )

  for dir in "${candidates[@]}"; do
    if [[ -n "${dir}" && ( -x "${dir}/git" || -x "${dir}/git.exe" ) ]]; then
      export PATH="${dir}:${PATH}"
      command -v git
      return 0
    fi
  done

  echo "Error: Git executable not found. Install Git or add it to PATH." >&2
  return 1
}

is_git_repo() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1
}
