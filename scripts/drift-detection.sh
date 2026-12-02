#!/usr/bin/env bash
# Cluster Drift Detection Script
# Compares actual cluster state against expected state defined in GitOps
# Exits non-zero if drift is detected
set -euo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPORT_FILE="${BASE}/drift-detection-report-$(date +%Y%m%d-%H%M%S).json"

log() { echo "[drift-detect] $(date -u +'%Y-%m-%dT%H:%M:%SZ') $*"; }
fail() { echo "[drift-detect] ERROR: $*" >&2; exit 1; }

# Check prerequisites
command -v argocd >/dev/null 2>&1 || fail "argocd CLI not found"
command -v kubectl >/dev/null 2>&1 || fail "kubectl CLI not found"
command -v jq >/dev/null 2>&1 || fail "jq not found"

log "Starting drift detection"

DRIFT_FOUND=0

# Get all ArgoCD applications
APPS=$(argocd app list -o json | jq -r '.[].metadata.name')

if [ -z "$APPS" ]; then
    log "No ArgoCD applications found"
    exit 0
fi

# Check each application for drift
for APP in $APPS; do
    log "Checking application: $APP"

    SYNC_STATUS=$(argocd app get "$APP" -o json | jq -r '.status.sync.status')
    HEALTH_STATUS=$(argocd app get "$APP" -o json | jq -r '.status.health.status')

    if [ "$SYNC_STATUS" != "Synced" ]; then
        log "DRIFT: $APP is not synced (status: $SYNC_STATUS)"
        DRIFT_FOUND=1
    fi

    if [ "$HEALTH_STATUS" != "Healthy" ]; then
        log "DRIFT: $APP is not healthy (status: $HEALTH_STATUS)"
        DRIFT_FOUND=1
    fi
done

# Check for Kubernetes resource drift (resources not managed by GitOps)
log "Checking for unmanaged resources"

UNMANAGED=$(kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.metadata.namespace}{"\t"}{.metadata.ownerReferences}{"\n"}{end}' 2>/dev/null | grep -v "kube-system\|argocd\|monitoring\|cert-manager\|ingress-nginx\|velero" | head -20 || true)

if [ -n "$UNMANAGED" ]; then
    log "WARNING: Found potentially unmanaged pods:"
    echo "$UNMANAGED"
fi

# Check for configuration drift in ConfigMaps vs Git
log "Checking ConfigMap drift"

CONFIGMAPS=$(kubectl get configmaps -A -o json | jq -r '.items[] | select(.metadata.labels."app.kubernetes.io/managed-by" != "argocd") | .metadata.name + "/" + .metadata.namespace' 2>/dev/null || true)

if [ -n "$CONFIGMAPS" ]; then
    log "WARNING: Found ConfigMaps not managed by ArgoCD:"
    echo "$CONFIGMAPS"
fi

# Generate report
cat > "$REPORT_FILE" <<EOF
{
  "timestamp": "$(date -u +'%Y-%m-%dT%H:%M:%SZ')",
  "drift_found": $DRIFT_FOUND,
  "applications_checked": $(echo "$APPS" | wc -l),
  "drift_details": "See stdout for details"
}
EOF

log "Drift detection report written to $REPORT_FILE"

if [ "$DRIFT_FOUND" -eq 1 ]; then
    log "DRIFT DETECTED - see details above"
    exit 1
fi

log "No drift detected - all applications are synced and healthy"
exit 0
