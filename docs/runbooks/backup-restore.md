---
title: Backup and restore
owner: human
tags: [runbooks, backup, disaster-recovery]
status: current
last_reviewed: 2026-04-06
---

# Backup and Restore

## Overview

Knowledge base backup follows the 3-2-1 rule: 3 copies, 2 storage types, 1 offsite. This runbook covers verification and restore procedures.

## Backup Architecture

| Copy | Location | Type | Automation |
|------|----------|------|-----------|
| 1 | GitHub remote | Online | Every push |
| 2 | Backblaze B2 | Cloud cold | Rclone cron daily 03:00 |
| 3 | Team local machines | Local | Git clone natural |

## Daily Backup (Automated)

Runs via cron. Script: `backup/rclone-backup.sh`

To verify the last backup ran:

```bash
ls -la backup/*.log | tail -1
```

## Quarterly Restore Drill

### Prerequisites

- [ ] Rclone configured with B2 remote
- [ ] Empty directory for restore target
- [ ] CI scripts available

### Steps

#### 1. Restore from B2

```bash
mkdir -p /tmp/kb-restore
rclone copy b2:kb-backup/current /tmp/kb-restore
```

#### 2. Verify file integrity

```bash
find /tmp/kb-restore -name '*.md' | wc -l
# Should match known doc count
```

#### 3. Run consistency checks

```bash
cd /opt/workspace/knowledge-base
DOCS_DIR=/tmp/kb-restore bash scripts/ci/doc-consistency.sh
```

#### 4. Verify in Obsidian

Open `/tmp/kb-restore` as a vault in Obsidian. Check:

- [ ] Graph View shows connected nodes
- [ ] Backlinks resolve correctly
- [ ] Front matter renders properly

### Verification

- [ ] File count matches production
- [ ] CI checks pass
- [ ] Backlinks are intact
- [ ] No encoding issues in restored files

### Rollback

If production docs are corrupted and need replacement:

```bash
cd /opt/workspace/knowledge-base
rm -rf docs
cp -r /tmp/kb-restore docs
git add docs && git commit -m "restore: recovered from B2 backup $(date +%Y%m%d)"
```

## Related

- [[system-overview]]
- [[ADR-001-knowledge-base-architecture]]
