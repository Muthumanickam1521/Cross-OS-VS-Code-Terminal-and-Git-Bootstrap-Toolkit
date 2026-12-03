# Cross-OS VS Code Terminal & Git Bootstrap Toolkit

## What Is This (One-Liner)
> **A zero-dependency, cross-OS automation kit that auto-detects and integrates Git Bash, Bash, PowerShell, CMD, and Zsh in VS Code—while standardizing `PATH`, line endings, and daily Git workflows across Windows, macOS, and Linux in a single command.**

---

## How It Solved Process Improvement
- **Zero manual terminal setup across OSes:** Replaces hardcoded per-user paths (e.g., `C:\Users\<name>\...`) with `${env:...}` auto-detect fallback arrays that work identically on Windows (per-user & system installs), macOS (Intel & Apple Silicon Homebrew), and Linux/WSL.
- **Fixes missing `git` in PowerShell & CMD:** Automatically appends user/system `Git\cmd` and local `bin` paths into `terminal.integrated.env.<os>.PATH`—and auto-discovers `git` inside every helper script even when Git is missing from the global OS `PATH`.
- **Non-destructive config updates:** Safely strips JSONC comments, preserves all existing VS Code settings, and creates an automatic `settings.json.bak` backup before writing.
- **Eliminates CRLF/LF script breakage:** `.gitattributes` and `.editorconfig` keep `.sh` scripts in `LF` and `.cmd`/`.ps1` scripts in `CRLF` across mixed-OS teams.
- **Standardizes repetitive Git tasks:** Reduces multi-step stash/fetch/rebase syncs, merged-branch cleanup, checkpoint commits, and environment diagnostics to single safe commands.

---

## Project Layout
```text
foundation_model_example/
├── README.md                                  # Quickstart, process impact & execution guide
├── AI_USAGE.md                                # AI usage disclosure, verification & safety guardrails
├── setup.cmd                                  # One-liner launcher (CMD / PowerShell)
├── setup.sh                                   # One-liner launcher (Git Bash / macOS / Linux / WSL)
├── .vscode/
│   ├── settings.json                          # Ready-to-use workspace terminal & Git config
│   ├── tasks.json                             # One-click VS Code Tasks (Auto-Config & Git)
│   └── extensions.json                        # Recommended VS Code extensions
├── configs/
│   ├── vscode-terminals.cross-os.json         # Portable cross-OS VS Code settings template
│   └── gitconfig.template                     # Baseline .gitconfig reference
└── scripts/
    ├── terminals/
    │   ├── setup-vscode-terminals.ps1         # PowerShell auto-detector & JSONC merger (PS 5.1+ / pwsh)
    │   ├── setup-vscode-terminals.sh          # Bash/Zsh/Git Bash/WSL auto-detector & merger
    │   └── setup_vscode_terminals.py          # Portable Python 3 cross-OS configurator
    └── git/
        ├── git-setup.{ps1,sh}                 # Set OS-aware autocrlf, defaultBranch, prune & aliases
        ├── git-doctor.{ps1,sh}                # Diagnose Git binary, identity, SSH keys & repo state
        ├── git-sync.{ps1,sh}                  # Auto-stash -> fetch/prune -> pull --rebase -> pop stash
        ├── git-save.{ps1,sh}                  # Stage all + quick checkpoint commit (+ optional push)
        └── git-clean-branches.{ps1,sh}        # Prune remote refs & delete merged local branches
```

---

## How to Execute

### 1. One-Liner Auto-Configuration (All Terminals + Optional Git Baseline)

**Windows (CMD or PowerShell):**
```powershell
.\setup.cmd -WithGit
```
*(Preview without writing files: `.\setup.cmd -DryRun` | Configure workspace `.vscode/settings.json` only: `.\setup.cmd -Scope Workspace`)*

**Git Bash / Linux / macOS / WSL:**
```bash
./setup.sh --with-git
```
*(Preview without writing files: `./setup.sh --dry-run` | Configure workspace only: `./setup.sh --workspace`)*

**Python 3 (any OS, if installed):**
```bash
python3 scripts/terminals/setup_vscode_terminals.py --scope user
```

**Inside VS Code (No CLI needed):**
Press `Ctrl+Shift+P` (`Cmd+Shift+P` on macOS) → **`Tasks: Run Task`** → select **`Terminals: Auto-Configure VS Code (User Settings)`** or **`Git: Doctor (Health & Environment Check)`**.

---

### 2. Essential Git Scripts

| Task | PowerShell (Windows / `pwsh`) | Bash (Git Bash / macOS / Linux) |
| --- | --- | --- |
| **Check Git & Repo Health** | `.\scripts\git\git-doctor.ps1` | `./scripts/git/git-doctor.sh` |
| **Apply Git Baseline & Aliases** | `.\scripts\git\git-setup.ps1 -UserName "Name" -UserEmail "you@org.com"` | `./scripts/git/git-setup.sh --name "Name" --email "you@org.com"` |
| **Safe Sync (Stash + Rebase)** | `.\scripts\git\git-sync.ps1` | `./scripts/git/git-sync.sh` |
| **Quick Checkpoint Commit** | `.\scripts\git\git-save.ps1 "feat: update config" -Push` | `./scripts/git/git-save.sh "feat: update config" --push` |
| **Clean Merged Branches** | `.\scripts\git\git-clean-branches.ps1 -DryRun` | `./scripts/git/git-clean-branches.sh --dry-run` |

---

## AI Usage Disclosure
See [AI_USAGE.md](./AI_USAGE.md) for details on AI contribution scope, local verification checks, and security/privacy guardrails.
