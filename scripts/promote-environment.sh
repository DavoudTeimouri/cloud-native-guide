#!/usr/bin/env bash
# Environment promotion pipeline: staging -> production with approval gates.
# Validates that staging is healthy before promoting to prod.
set -euo pipefail

SOURCE_ENV="${SOURCE_ENV:-staging}"
TARGET_ENV="${TARGET_ENV:-production}"
COMPONENT="${COMPONENT:-}"
APPROVAL_GATE="${APPROVAL_GATE:-true}"

log() { echo "[promote] $(date -u +'%Y-%m-%dT%H:%M:%SZ') $*"; }
fail() { echo "[promote] ERROR: $*" >&2; exit 1; }

# Validate prerequisites
command -v argocd >/dev/null 2>&1 || fail "argocd CLI not found"
command -v kubectl >/dev/null 2>&1 || fail "kubectl CLI not found"

[ -z "$COMPONENT" ] && fail "COMPONENT is required. Example: COMPONENT=vault $0"

log "Promoting component '$COMPONENT' from $SOURCE_ENV to $TARGET_ENV"

# Approval gate
if [ "$APPROVAL_GATE" = "true" ]; then
  read -rp "Approve promotion of $COMPONENT from $SOURCE_ENV to $TARGET_ENV? (yes/no): " CONFIRM
  [ "$CONFIRM" = "yes" ] || fail "Promotion not approved"
fi

# 1. Verify staging is healthy
log "Verifying $COMPONENT is healthy in $SOURCE_ENV"
STAGING_HEALTH=$(argocd app get "${SOURCE_ENV}-${COMPONENT}" --out json | jq -r '.status.health.status' 2>/dev/null || echo "Unknown")
[ "$STAGING_HEALTH" = "Healthy" ] || fail "$COMPONENT in $SOURCE_ENV is not Healthy (got: $STAGING_HEALTH)"
log "$COMPONENT is Healthy in $SOURCE_ENV"

# 2. Verify no out-of-sync resources in staging
SYNC_STATUS=$(argocd app get "${SOURCE_ENV}-${COMPONENT}" --out json | jq -r '.status.sync.status' 2>/dev/null || echo "Unknown")
[ "$SYNC_STATUS" = "Synced" ] || fail "$COMPONENT in $SOURCE_ENV is not Synced (got: $SYNC_STATUS)"
log "$COMPONENT is Synced in $SOURCE_ENV"

# 3. Run acceptance tests against staging
log "Running acceptance tests against $SOURCE_ENV"
COMPONENT="$COMPONENT" ENVIRONMENT="$SOURCE_ENV" tests/acceptance/run.sh || fail "Acceptance tests failed for $COMPONENT in $SOURCE_ENV"
log "Acceptance tests passed"

# 4. Sync production application
log "Syncing $COMPONENT in $TARGET_ENV"
argocd app sync "${TARGET_ENV}-${COMPONENT}" || fail "Failed to sync $COMPONENT in $TARGET_ENV"

# 5. Wait for production to be healthy
log "Waiting for $COMPONENT to become Healthy in $TARGET_ENV"
for i in $(seq 1 60); do
  PROD_HEALTH=$(argocd app get "${TARGET_ENV}-${COMPONENT}" --out json | jq -r '.status.health.status' 2>/dev/null || echo "Unknown")
  if [ "$PROD_HEALTH" = "Healthy" ]; then
    log "$COMPONENT is Healthy in $TARGET_ENV"
    exit 0
  fi
  sleep 10
done

fail "$COMPONENT did not become Healthy in $TARGET_ENV within 10 minutes"
