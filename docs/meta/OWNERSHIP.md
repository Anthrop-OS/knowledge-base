---
title: Document ownership mapping
owner: human
tags: [meta, governance]
status: current
last_reviewed: 2026-04-06
---

# Document Ownership Mapping

> This file defines the primary maintainer for each documentation directory.
> Only humans may modify this file.
> Out-of-scope modifications trigger CI warnings and are recorded in DRIFT_LOG.

## Ownership Table

| Directory | Primary Maintainer | Reviewer | Notes |
|-----------|--------------------|----------|-------|
| docs/architecture/ | Human | — | Architecture decisions require direct human involvement |
| docs/api/ | Agent B | Human | Agent generates from code, human reviews |
| docs/adr/ | Initiator | Human | Anyone can initiate, human approves |
| docs/runbooks/ | Agent B | Human | Agent drafts, human verifies operability |
| docs/meta/ | Human | — | Meta-documents are human-only |
| CLAUDE.md | Human | — | Agent protocol is human-only |

## Out-of-Scope Handling

1. CI detects that an agent modified files outside its ownership scope
2. PR is automatically labeled `[OWNERSHIP WARNING]`
3. Human decides during review: accept (update OWNERSHIP) or reject
4. Event is recorded in [[DRIFT_LOG]]

## Updating This File

When ownership needs to change:

1. Human creates a PR modifying this file
2. Team discusses the change
3. Update takes effect after merge
4. All agents read the updated mapping on next session start
