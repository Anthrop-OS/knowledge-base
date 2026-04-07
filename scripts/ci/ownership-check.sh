#!/bin/bash
# scripts/ci/ownership-check.sh
# Checks if PR file changes are within the author's ownership scope.
# Non-blocking — outputs warnings only.

set -uo pipefail

AUTHOR="${PR_AUTHOR:-unknown}"
OWNERSHIP_FILE="docs/meta/OWNERSHIP.md"

echo "▶ Ownership check for author: ${AUTHOR}"

if [ ! -f "$OWNERSHIP_FILE" ]; then
  echo "  △ OWNERSHIP.md not found — skipping"
  exit 0
fi

# Get changed doc files
CHANGED_DOCS=$(git diff --name-only origin/main...HEAD 2>/dev/null | \
               grep '^docs/' || true)

if [ -z "$CHANGED_DOCS" ]; then
  echo "  No doc changes detected."
  exit 0
fi

WARNINGS=0

while IFS= read -r changed_file; do
  [ -z "$changed_file" ] && continue

  # Extract the directory (e.g., docs/architecture)
  dir=$(dirname "$changed_file")

  # Look up owner in OWNERSHIP.md table
  # Match the directory path in the table rows
  dir_short=$(echo "$dir" | sed 's|^docs/||')
  owner_line=$(grep -i "$dir_short" "$OWNERSHIP_FILE" | head -1 || true)

  if [ -z "$owner_line" ]; then
    continue  # Not in ownership table
  fi

  # Parse owner from markdown table (3rd column)
  owner=$(echo "$owner_line" | awk -F'|' '{print $3}' | xargs)

  # Skip if owner is "Initiator" (anyone can write) or "Human" (not an agent)
  [[ "$owner" == "Initiator" ]] && continue
  [[ "$owner" == "Human" && "$AUTHOR" != agent-* ]] && continue

  # Check mismatch
  if [ -n "$owner" ] && [ "$owner" != "$AUTHOR" ]; then
    echo "  ⚠ OWNERSHIP WARNING: ${changed_file}"
    echo "    Expected owner: ${owner}, Actual author: ${AUTHOR}"
    WARNINGS=$((WARNINGS + 1))
  fi
done <<< "$CHANGED_DOCS"

echo ""
if [ "$WARNINGS" -gt 0 ]; then
  echo "  ${WARNINGS} ownership warning(s) — review recommended"
else
  echo "  ✓ All changes within ownership scope"
fi

# Non-blocking — always exit 0
exit 0
