# Project: Knowledge Base System

## Identity

Protocol-driven knowledge base and documentation management for a 1-3 person startup team with multiple concurrent AI coding agents. All agents and humans share this single source of truth.

## Architecture

### Modules

| Module | Path | Responsibility | Owner |
|--------|------|----------------|-------|
| Core App | src/ | Application source code | Agent A |
| API Layer | src/api/ | REST endpoints | Agent A |
| Auth | src/auth/ | Authentication & authorization | Agent A |
| Docs | docs/ | Knowledge base maintenance | Agent B |
| Tests | tests/ | Test suite | Agent B |
| CI/Scripts | scripts/ | Automation and tooling | Human |

### Boundaries

- API modules contain no business logic — delegate to service layer
- Auth module is the sole gateway for all authentication concerns
- Documentation in docs/ mirrors code structure in src/

## Rules

### Operational

1. Before modifying any module, read the corresponding doc in `docs/architecture/`
2. Code changes MUST be accompanied by documentation updates (see Doc Mapping below)
3. Do NOT modify `CLAUDE.md` or `docs/meta/OWNERSHIP.md` — human-only files
4. Architecture-level decisions MUST be recorded as ADR and await human approval
5. Every PR description MUST include a structured intent declaration

### Naming Conventions

| Context | Convention | Example |
|---------|-----------|---------|
| Files | kebab-case | user-service.ts |
| Components | PascalCase | UserProfile |
| Variables | camelCase | userName |
| Database | snake_case | user_name |
| Docs | Match code module | auth.md ↔ src/auth/ |

### Documentation Standards

- All .md files under docs/ MUST have YAML front matter (title, owner, tags, status)
- Cross-references use `[[wikilink]]` syntax (Obsidian compatible)
- Do NOT use Obsidian-specific non-portable syntax (dataview, Templater, %% comments %%)
- Code examples use fenced code blocks with language annotation
- All paths are relative — no absolute paths

## Doc Mapping

| Code Path | Doc Path | Update Trigger |
|-----------|----------|---------------|
| src/api/users/ | docs/api/users.md | Endpoint signature or behavior change |
| src/api/orders/ | docs/api/orders.md | Endpoint signature or behavior change |
| src/auth/ | docs/architecture/auth.md | Auth flow change |
| Any module | docs/adr/ADR-xxx.md | Architecture-level design decision |
| scripts/ci/ | docs/runbooks/ci.md | CI process change |

## Intent Declaration Template

Every PR MUST include in its description:

```
## Intent
- **Goal**: [Purpose of this change]
- **Modules affected**: [Code and doc paths]
- **Protocol reference**: [Which CLAUDE.md rule applies]
- **Doc changes**: [Summary, or "No doc update needed" with reason]
- **Risk**: [Low/Medium/High] — [Brief explanation]
```

## Quick Start for New Agents

1. Read this entire file
2. Read `docs/meta/OWNERSHIP.md` to understand your permissions
3. Read `docs/architecture/system-overview.md` for system context
4. Check `docs/meta/DRIFT_LOG.md` for recent protocol issues to avoid
5. Begin work on your assigned branch
