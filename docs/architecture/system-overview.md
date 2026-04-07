---
title: System overview
owner: human
tags: [architecture, overview]
status: current
last_reviewed: 2026-04-06
---

# System Overview

## Architecture Layers

```
Protocol Layer     CLAUDE.md, OWNERSHIP.md, DRIFT_LOG.md, ADR/*
                   Single source of truth for all agents and humans
                   ↕
Operation Layer    Agent A (feature) | Agent B (docs/test) | Agent C (review)
                   Each on independent Git branch
                   ↕
Storage Layer      docs/ (Obsidian Vault) + Git (merge + history)
                   ↕
Validation Layer   CI: orphan links, ownership, doc accompaniment
                   ↕
Backup Layer       GitHub → Backblaze B2 → local clones
```

## Data Flow

### Normal Write Path

1. Human issues directive
2. Agent reads CLAUDE.md (protocol — at project root)
3. Agent reads [[OWNERSHIP]] (permissions)
4. Agent reads relevant docs in architecture/
5. Agent works on independent branch
6. Agent commits with intent declaration
7. Agent opens PR
8. CI runs validation checks
9. Human reviews and merges

### Drift Handling Path

1. CI or human detects deviation
2. Warning attached to PR
3. Human records in [[DRIFT_LOG]]
4. Root cause analysis
5. Protocol update (CLAUDE.md / OWNERSHIP.md)
6. Next agent session picks up updated protocol

## Design Principles

- **Protocol-first**: behavior defined in versioned Markdown, not code
- **Falsifiable trust**: detect deviations through external audit, not AI self-explanation
- **Failure as data**: every violation drives protocol improvement
- **Partitioned ownership**: reduce conflicts by clear boundary assignment
- **Zero custom backend**: all logic via filesystem + Git + CI

## Related Documents

- [[module-boundaries]]
- [[tech-stack]]
- [[ADR-001-knowledge-base-architecture]]
