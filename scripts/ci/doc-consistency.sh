#!/bin/bash
# scripts/ci/doc-consistency.sh
# Knowledge base consistency check — runs in PR CI
# Exit 1 on errors, 0 on pass (warnings are non-blocking)

set -uo pipefail

DOCS_DIR="${DOCS_DIR:-docs}"
ERRORS=0
WARNINGS=0

echo "╔══════════════════════════════════════╗"
echo "║   Knowledge Base Consistency Check   ║"
echo "╚══════════════════════════════════════╝"

# ─── 1. Orphan backlink detection ───
echo ""
echo "▶ [1/4] Checking orphan backlinks..."

orphan_count=0

# Extract wikilinks only from non-template, non-code content
extract_wikilinks() {
  find "$DOCS_DIR" -name '*.md' \
    -not -path '*/.obsidian/*' \
    -not -name '_template.md' \
    -not -path '*/meta/conventions.md' \
    -not -path '*/meta/glossary.md' \
    -not -path '*/meta/EDD-*' \
    -not -path '*/meta/PRD-*' \
    -print0 | while IFS= read -r -d '' f; do
    # Strip fenced code blocks and inline code, then extract wikilinks
    awk '/^```/{skip=!skip; next} !skip{print}' "$f" | \
      sed 's/`[^`]*`//g' | \
      grep -oh '\[\[[^]]*\]\]' 2>/dev/null || true
  done | sed 's/\[\[//g; s/\]\]//g' | sort -u
}

while IFS= read -r link; do
  [ -z "$link" ] && continue
  # Strip alias (|...) and heading anchor (#...)
  target=$(echo "$link" | sed 's/|.*//; s/#.*//' | xargs)
  [ -z "$target" ] && continue

  # Skip placeholder/example links
  [[ "$target" == *'$'* ]] && continue
  [[ "$target" == *'{'* ]] && continue
  [[ "$target" == "..."* ]] && continue
  [[ "$target" == "^"* ]] && continue

  # Search for target file
  found=$(find "$DOCS_DIR" -name "${target}.md" -not -path '*/.obsidian/*' 2>/dev/null | head -1)
  if [ -z "$found" ]; then
    found=$(find "$DOCS_DIR" -name "${target}" -not -path '*/.obsidian/*' 2>/dev/null | head -1)
  fi

  if [ -z "$found" ]; then
    echo "  ✗ Orphan: [[${target}]]"
    orphan_count=$((orphan_count + 1))
  fi
done < <(extract_wikilinks)

ERRORS=$((ERRORS + orphan_count))

# ─── 2. Front matter completeness ───
echo ""
echo "▶ [2/4] Checking front matter..."

REQUIRED_FIELDS="title owner tags status"

while IFS= read -r -d '' file; do
  basename=$(basename "$file")
  # Skip templates and index files
  [[ "$basename" == _template.md ]] && continue
  [[ "$basename" == _index.md ]] && continue

  # Check for front matter opening
  first_line=$(head -1 "$file")
  if [ "$first_line" != "---" ]; then
    echo "  ✗ Missing front matter: $file"
    ERRORS=$((ERRORS + 1))
    continue
  fi

  # Extract front matter
  fm=$(sed -n '2,/^---$/p' "$file" | sed '$d')

  for field in $REQUIRED_FIELDS; do
    if ! echo "$fm" | grep -q "^${field}:"; then
      echo "  △ Missing field '${field}': $file"
      WARNINGS=$((WARNINGS + 1))
    fi
  done
done < <(find "$DOCS_DIR" -name '*.md' -not -path '*/.obsidian/*' -print0)

# ─── 3. Code-doc accompaniment check ───
echo ""
echo "▶ [3/4] Checking doc accompaniment..."

# Get changed files (works in PR CI or local)
CHANGED_FILES=$(git diff --name-only origin/main...HEAD 2>/dev/null || \
                git diff --name-only HEAD~1 2>/dev/null || echo "")

if [ -n "$CHANGED_FILES" ]; then
  # Check: if src/api/ changed, docs/api/ should too
  if echo "$CHANGED_FILES" | grep -q '^src/api/' ; then
    if ! echo "$CHANGED_FILES" | grep -q '^docs/api/' ; then
      echo "  ✗ API code changed but docs/api/ not updated"
      ERRORS=$((ERRORS + 1))
    fi
  fi

  # Check: if src/auth/ changed, docs/architecture/ should too
  if echo "$CHANGED_FILES" | grep -q '^src/auth/' ; then
    if ! echo "$CHANGED_FILES" | grep -q '^docs/architecture/' ; then
      echo "  △ Auth code changed — verify docs/architecture/ is up to date"
      WARNINGS=$((WARNINGS + 1))
    fi
  fi
else
  echo "  (no diff available — skipping accompaniment check)"
fi

# ─── 4. Absolute path detection ───
echo ""
echo "▶ [4/4] Checking for absolute paths..."

abs_count=0
while IFS= read -r match; do
  [ -z "$match" ] && continue
  echo "  △ Absolute path: $match"
  abs_count=$((abs_count + 1))
done < <(grep -rn '](/' "$DOCS_DIR" --include='*.md' 2>/dev/null | \
         grep -v '/.obsidian/' || true)

WARNINGS=$((WARNINGS + abs_count))

# ─── Summary ───
echo ""
echo "════════════════════════════════════════"
echo " Results: ${ERRORS} error(s), ${WARNINGS} warning(s)"
echo "════════════════════════════════════════"

if [ "$ERRORS" -gt 0 ]; then
  echo "❌ Check FAILED"
  exit 1
else
  echo "✓ Check passed"
  exit 0
fi
