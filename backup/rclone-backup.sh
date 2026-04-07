#!/bin/bash
# backup/rclone-backup.sh
# Daily incremental backup of knowledge base to Backblaze B2.
# Run via cron: 0 3 * * * cd /path/to/project && bash backup/rclone-backup.sh
#
# Prerequisites:
#   rclone configured with remote "b2" pointing to Backblaze B2 bucket
#   Bucket name: kb-backup (adjust REMOTE below)

set -euo pipefail

BACKUP_DATE=$(date +%Y%m%d)
REMOTE="b2:kb-backup"
SOURCE="./docs"
LOG_FILE="backup/backup-${BACKUP_DATE}.log"

echo "[$(date)] Starting knowledge base backup..." | tee "$LOG_FILE"

# Sync current state, preserve overwritten files in versioned directory
rclone sync "$SOURCE" "${REMOTE}/current" \
  --backup-dir "${REMOTE}/versions/${BACKUP_DATE}" \
  --exclude '.obsidian/cache/**' \
  --exclude '.obsidian/workspace*.json' \
  --log-level INFO \
  --log-file "$LOG_FILE" \
  2>&1

# Clean up snapshots older than 90 days
rclone delete "${REMOTE}/versions" \
  --min-age 90d \
  --log-level INFO \
  2>> "$LOG_FILE"

echo "[$(date)] Backup completed. Log: $LOG_FILE" | tee -a "$LOG_FILE"
