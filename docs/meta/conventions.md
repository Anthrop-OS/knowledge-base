---
title: Documentation conventions
owner: human
tags: [meta, conventions]
status: current
last_reviewed: 2026-04-06
---

# Documentation Conventions

## File Format

- All docs are plain Markdown with YAML front matter
- UTF-8 encoding, LF line endings
- No trailing whitespace

## Front Matter (Required)

Every .md file under docs/ (except _template.md and _index.md) must have:

```yaml
---
title: "Human-readable title"
owner: human | agent-a | agent-b | agent-c
tags: [tag1, tag2]
status: current | draft | deprecated
last_reviewed: YYYY-MM-DD
---
```

## Linking

- Internal links: `[[target-filename]]` (no .md extension)
- With alias: `[[target|display text]]`
- With heading: `[[target#heading]]`
- All paths are relative — never use absolute paths

## Portability Rules

Do NOT use these Obsidian-specific syntaxes:

| Syntax | Why |
|--------|-----|
| ` ```dataview ``` ` | Not portable to any other platform |
| `<% ... %>` | Templater plugin syntax |
| `%% comment %%` | Obsidian-only comments |
| `> [!note]` | Callouts — partially portable, avoid for now |

## Structure

- Each directory has an `_index.md` as its navigation page
- Templates are named `_template.md` and excluded from CI checks
- Heading hierarchy: H1 = document title (one per file), H2+ for sections
- Tables: max 4 columns (fits Obsidian panel width)

## Code Examples

Always use fenced code blocks with language annotation:

    ```typescript
    const user = await getUser(id);
    ```

## Images

Store in `docs/assets/` and reference with relative paths:

```markdown
![diagram](../assets/auth-flow.png)
```
