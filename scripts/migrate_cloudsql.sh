#!/bin/bash
set -uo pipefail

# ====== INPUTS ======
ENVIRONMENT=${1:-prod}
MIGRATION_TYPE=${2:-full}     # full | schema-only

if [[ "$ENVIRONMENT" != "dev" && "$ENVIRONMENT" != "prod" ]]; then
  echo "Usage: $0 <dev|prod> [full|schema-only]"
  exit 1
fi

# ====== CONFIG ======
SOURCE_PROJECT="arcadia-2-450608"
TARGET_PROJECT="radiant-moon-470512-m9"
LOCATION="us-central1"

if [[ "$ENVIRONMENT" == "dev" ]]; then
  SOURCE_INSTANCE="arcadia-2-public"
else
  SOURCE_INSTANCE="ruh-ai-prod"
fi

# credentials/env must already be exported before running:
#   export SOURCE_PASSWORD="..."
#   export TARGET_PASSWORD="..."
SOURCE_USER="postgres"     # or postgres if you chose that
TARGET_USER="postgres"

USE_CLOUD_PROXY=false
PGSSLMODE=require
export PGSSLMODE

# direct IPs
SOURCE_HOST=$(gcloud sql instances describe "$SOURCE_INSTANCE" --project="$SOURCE_PROJECT" --format="value(ipAddresses[0].ipAddress)")
TARGET_INSTANCE=$(gcloud sql instances list --project="$TARGET_PROJECT" --format="value(name)" | grep -i "$ENVIRONMENT" | head -n 1)
TARGET_HOST=$(gcloud sql instances describe "$TARGET_INSTANCE" --project="$TARGET_PROJECT" --format="value(ipAddresses[0].ipAddress)")

SOURCE_PORT=5432
TARGET_PORT=5432

# job count = 1 (serial), but keep directory format for reliability
JOBS=1

TEMP_DIR="/tmp/pg_migrations"
LOG_DIR="$TEMP_DIR/logs"
mkdir -p "$LOG_DIR" "$TEMP_DIR/dumps"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$TEMP_DIR/migration_${ENVIRONMENT}_${TIMESTAMP}.log"

log(){ echo "$(date '+%Y-%m-%d %H:%M:%S') - $*" | tee -a "$LOG_FILE"; }

echo "=========================================="
echo "Optimized Cloud SQL Migration Script (Serial)"
echo "=========================================="
echo "Environment: $ENVIRONMENT"
echo "Type: $MIGRATION_TYPE"
echo "Source: $SOURCE_INSTANCE ($SOURCE_PROJECT)"
echo "Target Project: $TARGET_PROJECT"
echo "Parallel Jobs: $JOBS (serial)"
echo

log "Finding target instance..."
if [[ -z "$TARGET_INSTANCE" ]]; then
  log "ERROR: No target instance found in $TARGET_PROJECT"
  exit 1
fi
log "Target instance: $TARGET_INSTANCE"

echo
echo "Step 2: Setting up database connections..."
log "Optimizing database settings for migration..."
gcloud sql instances patch "$SOURCE_INSTANCE" --project="$SOURCE_PROJECT" \
  --database-flags maintenance_work_mem=2048MB,max_wal_size=4GB,max_connections=100 \
  --quiet 2>/dev/null || log "Warning: Could not update source instance flags"

gcloud sql instances patch "$TARGET_INSTANCE" --project="$TARGET_PROJECT" \
  --database-flags maintenance_work_mem=2048MB,max_wal_size=4GB,max_connections=100 \
  --quiet 2>/dev/null || log "Warning: Could not update target instance flags"

echo
echo "Step 3: Getting database list..."
export PGPASSWORD="$SOURCE_PASSWORD"
DBS=$(psql -h "$SOURCE_HOST" -p "$SOURCE_PORT" -U "$SOURCE_USER" -d postgres -tA \
  -c "SELECT datname FROM pg_database
      WHERE datname NOT IN ('postgres','template0','template1','cloudsqladmin','rdsadmin')
      ORDER BY 1;" 2>/dev/null)

if [[ -z "$DBS" ]]; then
  log "ERROR: No databases found on source"
  exit 1
fi

COUNT=$(echo "$DBS" | wc -l)
echo "Found $COUNT databases:"
echo "$DBS" | sed 's/^/  - /'

# dump flags
DUMP_FLAGS=(--format=directory --jobs="$JOBS" --no-owner --no-acl --no-privileges --verbose --compress=0)
[[ "$MIGRATION_TYPE" == "schema-only" ]] && DUMP_FLAGS+=(--schema-only)

# restore flags (connect to maintenance DB, ask pg_restore to --create the target DB)
RESTORE_FLAGS=(--format=directory --jobs="$JOBS" --no-owner --no-acl --no-privileges --clean --if-exists --create --verbose)

echo
echo "Step 4: Migrating databases (serial)..."
echo "=========================================="
SUCCESS=0
FAILED=()

i=0
for DB in $DBS; do
  i=$((i+1))
  log "[$i/$COUNT] Starting migration for: $DB"

  DUMP_DIR="$TEMP_DIR/dumps/${DB}_${TIMESTAMP}"
  mkdir -p "$DUMP_DIR"

  # 1) DUMP from SOURCE
  log "  Dumping from source (jobs=$JOBS)..."
  export PGPASSWORD="$SOURCE_PASSWORD"
  if ! pg_dump \
      -h "$SOURCE_HOST" -p "$SOURCE_PORT" -U "$SOURCE_USER" \
      -d "$DB" "${DUMP_FLAGS[@]}" -f "$DUMP_DIR" \
      >"$LOG_DIR/${DB}_${TIMESTAMP}.dump.log" 2>&1 ; then
    log "  ✗ Dump failed (see $LOG_DIR/${DB}_${TIMESTAMP}.dump.log)"
    FAILED+=("$DB")
    rm -rf "$DUMP_DIR"
    continue
  fi

  # optional cleaning of dump SQL files (only matters for text format; directory may include .toc/partitions)
  # Keeping as-is since directory format is robust.

  # 2) RESTORE into TARGET (drop/create handled by pg_restore --create)
  log "  Restoring into target (jobs=$JOBS)..."
  export PGPASSWORD="$TARGET_PASSWORD"

  # Ensure all connections to the target DB are closed before restore (in case it exists)
  # Connect to maintenance DB to terminate any open sessions, then restore.
  psql -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" -d postgres -v ON_ERROR_STOP=1 -q <<SQL >/dev/null 2>&1 || true
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE datname = '$DB' AND pid <> pg_backend_pid();
SQL

  if ! pg_restore \
      -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" \
      -d postgres "${RESTORE_FLAGS[@]}" "$DUMP_DIR" \
      >"$LOG_DIR/${DB}_${TIMESTAMP}.restore.log" 2>&1 ; then
    log "  ✗ Restore failed (see $LOG_DIR/${DB}_${TIMESTAMP}.restore.log)"
    FAILED+=("$DB")
    rm -rf "$DUMP_DIR"
    continue
  fi

  # 3) ANALYZE for better perf
  psql -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" -d "$DB" -q -c "ANALYZE;" >/dev/null 2>&1 || true

  # 4) Cleanup dump dir
  rm -rf "$DUMP_DIR"
  log "  ✓ $DB migrated"
  SUCCESS=$((SUCCESS+1))
done

echo
echo "=========================================="
echo "MIGRATION COMPLETE (Serial)"
echo "=========================================="
echo "Total databases: $COUNT"
echo "Successful: $SUCCESS"
echo "Failed: ${#FAILED[@]}"
if (( ${#FAILED[@]} )); then
  printf '%s\n' "${FAILED[@]}" | sed 's/^/ - /'
fi
echo
echo "Per-DB logs: $LOG_DIR/"
echo "Master log:  $LOG_FILE"

# Optional: restore original flags
log "Restoring original database flags..."
gcloud sql instances patch "$TARGET_INSTANCE" --project="$TARGET_PROJECT" --clear-database-flags --quiet >/dev/null 2>&1 || true
log "Migration script completed"

