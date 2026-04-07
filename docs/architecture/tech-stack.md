---
title: Tech stack
owner: human
tags: [architecture, tech-stack]
status: current
last_reviewed: 2026-04-06
---

# Tech Stack

## Knowledge Base Infrastructure

| Layer | Choice | Rationale |
|-------|--------|-----------|
| Storage | Markdown + Git | Universal format, zero lock-in, direct agent access |
| Human editing | Obsidian | Backlinks, Graph View, local-first |
| Agent access | Filesystem | Zero API dependency, zero rate limits |
| Version control | Git (GitHub) | Mature branch/merge, natural backup |
| CI | GitHub Actions | Doc consistency checks |
| Search (early) | Obsidian built-in | Sufficient for < 200 docs |
| Search (scale) | ChromaDB / SQLite-vec | Optional embedding search at > 200 docs |
| Backup | Rclone → Backblaze B2 | $0.005/GB/month cold storage |

## Rejected Alternatives

| Option | Reason |
|--------|--------|
| Notion | API rate limits (~3 req/s), proprietary format lock-in |
| Rclone + NAS (primary) | Conflict handling far weaker than Git |
| Self-built RAG (early) | Maintenance cost too high for team size |
| Google Docs | Requires API for agent access, adds integration complexity |

## Application Stack

_To be defined when application development begins._

## Related

- [[system-overview]]
- [[ADR-001-knowledge-base-architecture]]
