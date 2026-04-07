#!/bin/bash
# scripts/ci/portability-check.sh
# Detects non-portable Obsidian-specific syntax.
# Non-blocking — outputs warnings only.

set -uo pipefail

DOCS_DIR="${DOCS_DIR:-docs}"
WARNINGS=0

echo "▶ Portability check..."

# Helper: strip fenced code blocks and inline code from a file
strip_code() {
  awk '/^```/{skip=!skip; next} !skip{print}' "$1" | sed 's/`[^`]*`//g'
}

# Dataview queries
while IFS= read -r -d '' f; do
  if strip_code "$f" | grep -q 'dataview' 2>/dev/null; then
    echo "  ⚠ Dataview query: $f"
    WARNINGS=$((WARNINGS + 1))
  fi
done < <(find "$DOCS_DIR" -name '*.md' -not -path '*/.obsidian/*' -print0)

# Templater syntax
while IFS= read -r -d '' f; do
  if strip_code "$f" | grep -q '<%.*%>' 2>/dev/null; then
    echo "  ⚠ Templater syntax: $f"
    WARNINGS=$((WARNINGS + 1))
  fi
done < <(find "$DOCS_DIR" -name '*.md' -not -path '*/.obsidian/*' -print0)

# Obsidian comments %%...%%
while IFS= read -r -d '' f; do
  if strip_code "$f" | grep -q '%%' 2>/dev/null; then
    echo "  ⚠ Obsidian comment: $f"
    WARNINGS=$((WARNINGS + 1))
  fi
done < <(find "$DOCS_DIR" -name '*.md' -not -path '*/.obsidian/*' -print0)

# Callouts (partially portable — lower severity)
while IFS= read -r -d '' f; do
  if strip_code "$f" | grep -q '> \[!' 2>/dev/null; then
    echo "  △ Callout (partial): $f"
    WARNINGS=$((WARNINGS + 1))
  fi
done < <(find "$DOCS_DIR" -name '*.md' -not -path '*/.obsidian/*' -print0)

echo ""
if [ "$WARNINGS" -eq 0 ]; then
  echo "✓ All docs are portable"
else
  echo "  ${WARNINGS} portability warning(s)"
fi

exit 0
