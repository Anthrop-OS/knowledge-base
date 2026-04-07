#!/usr/bin/env python3
"""scripts/migrate/convert-links.py
Convert Obsidian [[wikilink]] to standard Markdown [link](path) format.

Usage:
    python convert-links.py <vault_root> [--dry-run]
"""

import re
import sys
from pathlib import Path
from os.path import relpath


def convert_wikilinks(content: str, current_file: Path, vault_root: Path) -> str:
    def resolve_link(match):
        full_match = match.group(0)
        is_embed = full_match.startswith("!")
        inner = match.group(1)

        # Separate alias
        if "|" in inner:
            target, alias = inner.split("|", 1)
        else:
            target, alias = inner, None

        # Separate heading anchor
        heading = None
        if "#" in target:
            target, heading = target.split("#", 1)

        target = target.strip()
        if not target:
            return full_match

        # Find target file
        target_file = None
        for f in vault_root.rglob(f"{target}.md"):
            if ".obsidian" not in str(f):
                target_file = f
                break
        if not target_file:
            for f in vault_root.rglob(target):
                if ".obsidian" not in str(f):
                    target_file = f
                    break

        if not target_file:
            return full_match  # Cannot resolve — keep original

        # Compute relative path
        current_dir = current_file.parent
        try:
            relative = relpath(target_file, current_dir)
        except ValueError:
            relative = str(target_file.relative_to(vault_root))

        display = alias or target
        anchor = f"#{heading}" if heading else ""

        if is_embed:
            return f"![{display}]({relative}{anchor})"
        else:
            return f"[{display}]({relative}{anchor})"

    pattern = r"!?\[\[([^\]]+)\]\]"
    return re.sub(pattern, resolve_link, content)


def main():
    if len(sys.argv) < 2:
        print("Usage: convert-links.py <vault_root> [--dry-run]")
        sys.exit(1)

    vault = Path(sys.argv[1])
    dry_run = "--dry-run" in sys.argv
    converted_count = 0

    if not vault.exists():
        print(f"Error: {vault} does not exist")
        sys.exit(1)

    for md_file in sorted(vault.rglob("*.md")):
        if ".obsidian" in str(md_file):
            continue

        original = md_file.read_text(encoding="utf-8")
        converted = convert_wikilinks(original, md_file, vault)

        if original != converted:
            converted_count += 1
            if dry_run:
                print(f"  Would convert: {md_file}")
            else:
                md_file.write_text(converted, encoding="utf-8")
                print(f"  Converted: {md_file}")

    action = "would convert" if dry_run else "converted"
    print(f"\nDone. {converted_count} file(s) {action}.")


if __name__ == "__main__":
    main()
