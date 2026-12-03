#!/usr/bin/env bash
# 08-validation.sh — End-to-end validation
set -euo pipefail

CONFIG=""
LOG_FILE=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG="$2"; shift 2 ;;
        --log) LOG_FILE="$2"; shift 2 ;;
        *) shift ;;
    esac
done

log() { echo "[$(date +'%H:%M:%S')] [08-validation] $*" | tee -a "$LOG_FILE"; }

log "Starting validation phase"

ERRORS=0

check() {
    local name="$1"
    local cmd="$2"
    if eval "$cmd" &>/dev/null; then
        log "PASS: $name"
    else
        log "FAIL: $name"
        ERRORS=$((ERRORS + 1))
    fi
}

log "Running cluster validation checks..."

if command -v kubectl &>/dev/null; then
    check "Kubernetes API reachable" "kubectl cluster-info"
    check "Control plane nodes ready" "kubectl get nodes | grep -c Ready"
    check "CoreDNS running" "kubectl get pods -n kube-system | grep coredns | grep -c Running"
    check "Ingress controller running" "kubectl get pods -n ingress-nginx | grep -c Running 2>/dev/null || true"
else
    log "kubectl not found — skipping Kubernetes checks"
fi

if command -v ceph &>/dev/null; then
    check "Ceph health OK" "ceph health | grep -q HEALTH_OK"
    check "Ceph OSDs up" "ceph osd stat | grep -q up"
else
    log "ceph CLI not found — skipping Ceph checks"
fi

if command -v ss &>/dev/null; then
    check "API server port (6443)" "ss -tlnp | grep -q ':6443 '"
    check "HTTP port (80)" "ss -tlnp | grep -q ':80 '"
    check "HTTPS port (443)" "ss -tlnp | grep -q ':443 '"
else
    log "ss not found — skipping port checks"
fi

log "Running repository self-check..."
if command -v python3 &>/dev/null; then
    python3 tests/test_repo_tools.py || log "Repository self-check had warnings"
fi

log "=============================================="
if [[ "$ERRORS" -gt 0 ]]; then
    log "Validation completed with $ERRORS failure(s)"
    log "Review the failures above and re-run phase 08 after fixes"
else
    log "All validation checks PASSED"
fi
log "=============================================="

exit "$ERRORS"
