#!/usr/bin/env python3
"""Cross-OS VS Code terminal auto-detector and settings.json configurator (stdlib only)."""

import argparse
import json
import os
import platform
import re
import shutil
from pathlib import Path
from typing import Dict, List, Optional


def vscode_os_key() -> str:
    sys_name = platform.system().lower()
    if sys_name == "windows":
        return "windows"
    if sys_name == "darwin":
        return "osx"
    return "linux"


def resolve_settings_path(os_key: str, scope: str, workspace_dir: Path) -> Path:
    if scope == "workspace":
        return workspace_dir / ".vscode" / "settings.json"
    home = Path.home()
    if os_key == "windows":
        appdata = Path(os.environ.get("APPDATA", home / "AppData" / "Roaming"))
        return appdata / "Code" / "User" / "settings.json"
    if os_key == "osx":
        return home / "Library" / "Application Support" / "Code" / "User" / "settings.json"
    xdg_cfg = Path(os.environ.get("XDG_CONFIG_HOME", home / ".config"))
    return xdg_cfg / "Code" / "User" / "settings.json"


def strip_jsonc(text: str) -> str:
    pattern = re.compile(r'("(?:\\.|[^"\\])*")|//[^\r\n]*|/\*[\s\S]*?\*/')
    cleaned = pattern.sub(lambda m: m.group(1) or "", text)
    return re.sub(r",(\s*[}\]])", r"\1", cleaned)


def expand_vscode_env(raw: str) -> str:
    return re.sub(r"\$\{env:([^}]+)\}", lambda m: os.environ.get(m.group(1), ""), raw)


def first_resolved(paths: List[str]) -> str:
    for candidate in paths:
        expanded = expand_vscode_env(candidate)
        if expanded and Path(expanded).is_file():
            return expanded
    return "NOT INSTALLED"


def main() -> None:
    repo_root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(description="Auto-detect and configure VS Code terminal profiles.")
    parser.add_argument("--scope", choices=["user", "workspace"], default="user")
    parser.add_argument("--workspace-dir", type=Path, default=repo_root)
    parser.add_argument("--default-profile", default="")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    os_key = vscode_os_key()
    target = resolve_settings_path(os_key, args.scope, args.workspace_dir)
    template_path = repo_root / "configs" / "vscode-terminals.cross-os.json"
    patch = json.loads(strip_jsonc(template_path.read_text(encoding="utf-8-sig")))

    existing: Dict = {}
    if target.is_file():
        raw = target.read_text(encoding="utf-8-sig").strip()
        if raw:
            existing = json.loads(strip_jsonc(raw))

    default_key = f"terminal.integrated.defaultProfile.{os_key}"
    prev_default: Optional[str] = existing.get(default_key)

    existing.update(patch)
    if args.default_profile:
        existing[default_key] = args.default_profile
    elif prev_default:
        existing[default_key] = prev_default

    print("=== Cross-OS VS Code Terminal Auto-Config ===")
    print(f"OS Key       : {os_key}")
    print(f"Target Scope : {args.scope} ({target})")

    profiles = existing.get(f"terminal.integrated.profiles.{os_key}", {})
    for name, cfg in profiles.items():
        raw_path = cfg.get("path", [])
        candidates = raw_path if isinstance(raw_path, list) else [raw_path]
        print(f"  [{name:<14}] -> {first_resolved(candidates)}")

    print(f"Default      : {existing.get(default_key)}")

    rendered = json.dumps(existing, indent=2) + "\n"
    if args.dry_run:
        print("\n[DRY RUN] No files written. Preview of merged settings:")
        print(rendered)
        return

    target.parent.mkdir(parents=True, exist_ok=True)
    if target.is_file():
        backup = target.with_name(target.name + ".bak")
        shutil.copy2(target, backup)
        print(f"Backup saved : {backup}")

    target.write_text(rendered, encoding="utf-8")
    print(f"Updated OK   : {target}")


if __name__ == "__main__":
    main()
