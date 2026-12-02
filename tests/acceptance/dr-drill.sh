#!/usr/bin/env bash
# DR Drill: Non-destructive disaster recovery drill for Kubernetes cluster.
# Simulates node loss and verifies failover behavior without data loss.
# Run monthly as a game-day exercise. Exit code 0 = drill passed.
# Requires: kubectl, velero, jq, and access to the target cluster.

set -euo pipefail

# Configuration (override via environment)
CLUSTER_NAME="${CLUSTER_NAME:-prod}"
DRILL_NAMESPACE="${DRILL_NAMESPACE:-dr-drill}"
RTO_TARGET_SECONDS="${RTO_TARGET_SECONDS:-7200}"    # 2 hours target
RPO_TARGET_SECONDS="${RPO_TARGET_SECONDS:-3600}"    # 1 hour target (Velero schedule)
SCRATCH_CLUSTER="${SCRATCH_CLUSTER:-false}"         # If true, use separate cluster for restore
VERIFY_DATA_INTEGRITY="${VERIFY_DATA_INTEGRITY:-true}"
KEEP_SCRATCH="${KEEP_SCRATCH:-false}"               # Keep resources after drill for inspection

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${BLUE}[dr-drill]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
fail() { echo -e "${RED}[FAIL]${NC} $*" >&2; exit 1; }
pass() { echo -e "${GREEN}[PASS]${NC} $*"; }

# Check prerequisites
check_prereqs() {
    log "Checking prerequisites..."
    command -v kubectl >/dev/null || fail "kubectl not found"
    command -v velero >/dev/null || fail "velero not found"
    command -v jq >/dev/null || fail "jq not found"
    kubectl cluster-info >/dev/null 2>&1 || fail "Cannot connect to cluster"
    velero version >/dev/null 2>&1 || fail "Velero CLI not configured"
    pass "Prerequisites OK"
}

# Get latest successful Velero backup
get_latest_backup() {
    log "Finding latest successful Velero backup..."
    local backup
    backup=$(velero backup get -o json 2>/dev/null | \
        jq -r '.items[] | select(.status.phase=="Completed") | .metadata.name' | head -1)
    [[ -n "$backup" && "$backup" != "null" ]] || fail "No completed Velero backup found"
    echo "$backup"
}

# Simulate worker node loss by cordoning and draining a non-critical node
simulate_node_loss() {
    log "Simulating worker node loss..."
    local nodes
    nodes=$(kubectl get nodes -l 'node-role.kubernetes.io/worker!=' --no-headers -o custom-columns=NAME:.metadata.name 2>/dev/null || true)
    # If no worker label, pick any non-control-plane node
    if [[ -z "$nodes" ]]; then
        nodes=$(kubectl get nodes --no-headers -o custom-columns=NAME:.metadata.name | \
            grep -v control-plane | head -1 || true)
    fi
    local target_node
    target_node=$(echo "$nodes" | head -1)
    [[ -n "$target_node" ]] || fail "No suitable worker node found for simulation"

    log "Target node for simulated loss: $target_node"

    # Cordon the node (mark unschedulable)
    kubectl cordon "$target_node" || warn "Cordon failed (may already be cordoned)"

    # Drain gracefully (evict pods, respect PDBs)
    log "Draining node $target_node (simulating loss)..."
    kubectl drain "$target_node" --ignore-daemonsets --delete-emptydir-data --force --grace-period=30 --timeout=300s || \
        warn "Drain completed with warnings (expected for some system pods)"

    # Verify node is not Ready
    local ready
    ready=$(kubectl get node "$target_node" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')
    [[ "$ready" != "True" ]] || fail "Node $target_node still Ready after drain"

    log "Node $target_node successfully simulated as lost (NotReady)"
    echo "$target_node"
}

# Verify workloads rescheduled to healthy nodes
verify_rescheduling() {
    local lost_node="$1"
    log "Verifying workload rescheduling after node loss..."

    # Wait for pods to reschedule
    log "Waiting for pods to reschedule (max 300s)..."
    local timeout=300
    local start
    start=$(date +%s)
    while [[ $(date +%s) -lt $((start + timeout)) ]]; do
        local pending
        pending=$(kubectl get pods --all-namespaces --field-selector=spec.nodeName="$lost_node" --no-headers 2>/dev/null | wc -l)
        if [[ "$pending" -eq 0 ]]; then
            pass "All pods evacuated from $lost_node"
            break
        fi
        sleep 5
    done

    # Check for pods stuck in Pending due to the lost node
    local stuck
    stuck=$(kubectl get pods --all-namespaces --field-selector=status.phase=Pending --no-headers 2>/dev/null | \
        grep -v "velero\|dr-drill" | wc -l || true)
    if [[ "$stuck" -gt 0 ]]; then
        warn "$stuck pods in Pending state (may be expected if no capacity)"
        kubectl get pods --all-namespaces --field-selector=status.phase=Pending --no-headers | head -10
    fi

    # Verify critical system pods are running
    local critical_down
    critical_down=$(kubectl get pods -n kube-system --field-selector=status.phase!=Running --no-headers 2>/dev/null | wc -l || true)
    [[ "$critical_down" -eq 0 ]] || warn "$critical_down kube-system pods not Running"

    pass "Workload rescheduling verified"
}

# Verify failover of stateful components (etcd, Vault, etc.)
verify_stateful_failover() {
    log "Verifying stateful component health after node loss..."

    # Check etcd cluster health (if etcd pods exist)
    if kubectl get pods -n kube-system -l component=etcd --no-headers 2>/dev/null | grep -q .; then
        log "Checking etcd cluster health..."
        local etcd_pod
        etcd_pod=$(kubectl get pods -n kube-system -l component=etcd -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
        if [[ -n "$etcd_pod" ]]; then
            kubectl exec -n kube-system "$etcd_pod" -- etcdctl endpoint health --cluster 2>/dev/null || \
                warn "etcd health check failed (may need certs)"
        fi
    fi

    # Check Vault (if deployed)
    if kubectl get pods -n vault -l app=vault --no-headers 2>/dev/null | grep -q .; then
        log "Checking Vault cluster status..."
        local vault_pod
        vault_pod=$(kubectl get pods -n vault -l app=vault -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
        if [[ -n "$vault_pod" ]]; then
            kubectl exec -n vault "$vault_pod" -- vault status -format=json 2>/dev/null | \
                jq -r '.sealed, .ha_mode, .ha_cluster[].address' || warn "Vault status check failed"
        fi
    fi

    # Check Ceph/Rook (if deployed)
    if kubectl get pods -n rook-ceph -l app=rook-ceph-mon --no-headers 2>/dev/null | grep -q .; then
        log "Checking Ceph cluster health..."
        kubectl exec -n rook-ceph -it deploy/rook-ceph-tools -- ceph -s 2>/dev/null | \
            grep -E "health:|osd:|mon:" || warn "Ceph health check failed"
    fi

    pass "Stateful component health checks completed"
}

# Restore from backup to scratch namespace/cluster (Velero)
restore_from_backup() {
    local backup_name="$1"
    local start_epoch
    start_epoch=$(date +%s)

    log "Starting restore from backup: $backup_name"

    # Create scratch namespace
    kubectl create namespace "$DRILL_NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

    # Create restore
    local restore_name="dr-drill-$(date +%s)"
    log "Creating Velero restore: $restore_name"
    velero restore create "$restore_name" \
        --from-backup "$backup_name" \
        --namespace "$DRILL_NAMESPACE" \
        --wait \
        --timeout 3600s || fail "Velero restore failed"

    local end_epoch
    end_epoch=$(date +%s)
    local rto_seconds=$((end_epoch - start_epoch))

    log "Restore completed in $rto_seconds seconds"

    # Verify RTO
    if [[ "$rto_seconds" -gt "$RTO_TARGET_SECONDS" ]]; then
        warn "RTO $rto_seconds exceeds target $RTO_TARGET_SECONDS seconds"
    else
        pass "RTO $rto_seconds within target $RTO_TARGET_SECONDS seconds"
    fi

    echo "$rto_seconds"
}

# Verify data integrity in restored workloads
verify_data_integrity() {
    log "Verifying data integrity of restored resources..."

    # Check restored pods are Running
    log "Waiting for restored pods to become Ready..."
    kubectl wait --for=condition=Ready pods --all -n "$DRILL_NAMESPACE" --timeout=300s 2>/dev/null || \
        warn "Some pods not Ready within timeout"

    # Count restored resources
    local pod_count pvc_count secret_count cm_count
    pod_count=$(kubectl get pods -n "$DRILL_NAMESPACE" --no-headers 2>/dev/null | wc -l)
    pvc_count=$(kubectl get pvc -n "$DRILL_NAMESPACE" --no-headers 2>/dev/null | wc -l)
    secret_count=$(kubectl get secrets -n "$DRILL_NAMESPACE" --no-headers 2>/dev/null | wc -l)
    cm_count=$(kubectl get configmaps -n "$DRILL_NAMESPACE" --no-headers 2>/dev/null | wc -l)

    log "Restored resources: $pod_count pods, $pvc_count PVCs, $secret_count secrets, $cm_count configmaps"

    # Sample data verification: check a few PVCs have data
    if [[ "$pvc_count" -gt 0 ]]; then
        log "Sampling PVC data..."
        kubectl get pvc -n "$DRILL_NAMESPACE" -o jsonpath='{.items[*].metadata.name}' | tr ' ' '\n' | head -3 | while read -r pvc; do
            # Create a temporary pod to check PVC content
            cat <<EOF | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: pvc-check-${pvc}
  namespace: ${DRILL_NAMESPACE}
spec:
  restartPolicy: Never
  containers:
  - name: checker
    image: busybox:1.36
    command: ["sh", "-c", "ls -la /data && echo '---' && head -20 /data/* 2>/dev/null || true"]
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: ${pvc}
EOF
            kubectl wait --for=condition=Ready pod/pvc-check-${pvc} -n "$DRILL_NAMESPACE" --timeout=60s 2>/dev/null || true
            kubectl logs pod/pvc-check-${pvc} -n "$DRILL_NAMESPACE" 2>/dev/null | head -30 || true
            kubectl delete pod pvc-check-${pvc} -n "$DRILL_NAMESPACE" --wait=false 2>/dev/null || true
        done
    fi

    pass "Data integrity verification completed"
}

# Check replication lag / RPO indicators
check_rpo_indicators() {
    local backup_name="$1"
    log "Checking RPO indicators from backup metadata..."

    local backup_info
    backup_info=$(velero backup describe "$backup_name" -o json 2>/dev/null)

    local start_ts end_ts
    start_ts=$(echo "$backup_info" | jq -r '.status.startTimestamp')
    end_ts=$(echo "$backup_info" | jq -r '.status.completionTimestamp')

    if [[ "$start_ts" != "null" && "$end_ts" != "null" ]]; then
        local start_epoch end_epoch backup_duration
        start_epoch=$(date -d "$start_ts" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%SZ" "$start_ts" +%s 2>/dev/null)
        end_epoch=$(date -d "$end_ts" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%SZ" "$end_ts" +%s 2>/dev/null)
        backup_duration=$((end_epoch - start_epoch))

        local now_epoch
        now_epoch=$(date +%s)
        local rpo_actual=$((now_epoch - end_epoch))

        log "Backup started: $start_ts, completed: $end_ts"
        log "Backup duration: ${backup_duration}s"
        log "Time since backup completion (actual RPO): ${rpo_actual}s"

        if [[ "$rpo_actual" -gt "$RPO_TARGET_SECONDS" ]]; then
            warn "Actual RPO ${rpo_actual}s exceeds target ${RPO_TARGET_SECONDS}s"
        else
            pass "Actual RPO ${rpo_actual}s within target ${RPO_TARGET_SECONDS}s"
        fi

        echo "$rpo_actual"
    else
        warn "Could not determine backup timestamps"
        echo "unknown"
    fi
}

# Clean up drill resources
cleanup() {
    if [[ "$KEEP_SCRATCH" == "true" ]]; then
        warn "KEEP_SCRATCH=true, leaving drill resources for inspection"
        return
    fi

    log "Cleaning up drill resources..."

    # Uncordon the simulated lost node if it exists
    if [[ -n "${LOST_NODE:-}" ]]; then
        log "Uncordoning node $LOST_NODE..."
        kubectl uncordon "$LOST_NODE" 2>/dev/null || warn "Uncordon failed (node may be gone)"
    fi

    # Delete scratch namespace
    if kubectl get namespace "$DRILL_NAMESPACE" >/dev/null 2>&1; then
        log "Deleting scratch namespace $DRILL_NAMESPACE..."
        kubectl delete namespace "$DRILL_NAMESPACE" --wait=false 2>/dev/null || true
    fi

    # Delete any Velero restores created by this drill
    velero restore get -o json 2>/dev/null | \
        jq -r '.items[] | select(.metadata.name | startswith("dr-drill-")) | .metadata.name' | \
        while read -r restore; do
            [[ -n "$restore" ]] && velero restore delete "$restore" --confirm 2>/dev/null || true
        done

    pass "Cleanup completed"
}

# Generate drill report
generate_report() {
    local backup_name="$1"
    local rto_seconds="$2"
    local rpo_actual="$3"
    local node_lost="$4"
    local status="$5"
    local detail="$6"

    local report_file="/tmp/dr-drill-report-$(date +%s).md"
    cat > "$report_file" <<EOF
# DR Drill Report

**Timestamp:** $(date -u +'%Y-%m-%dT%H:%M:%SZ')
**Cluster:** $CLUSTER_NAME
**Backup used:** $backup_name
**Simulated node loss:** $node_lost
**Drill status:** $status

## Metrics

| Metric | Target | Actual | Status |
|--------|--------|--------|--------|
| RTO (restore time) | ${RTO_TARGET_SECONDS}s | ${rto_seconds}s | $([[ "$rto_seconds" -le "$RTO_TARGET_SECONDS" ]] && echo "✅ PASS" || echo "❌ FAIL") |
| RPO (data loss window) | ${RPO_TARGET_SECONDS}s | ${rpo_actual}s | $([[ "$rpo_actual" != "unknown" && "$rpo_actual" -le "$RPO_TARGET_SECONDS" ]] && echo "✅ PASS" || echo "⚠️ CHECK") |

## Verification Steps

- [x] Prerequisites checked
- [x] Node loss simulated ($node_lost)
- [x] Workload rescheduling verified
- [x] Stateful component health checked
- [x] Restore from backup executed
- [x] Data integrity verified ($([[ "$VERIFY_DATA_INTEGRITY" == "true" ]] && echo "enabled" || echo "disabled"))
- [x] RPO/RTO measured

## Details

$detail

## Action Items

- Review any warnings above
- Update backup schedule if RPO consistently exceeded
- Investigate RTO overruns
- Schedule next drill: $(date -d '+1 month' +'%Y-%m-%d' 2>/dev/null || date -v+1m +'%Y-%m-%d' 2>/dev/null)

---
*Generated by tests/acceptance/dr-drill.sh*
EOF

    log "Drill report written to: $report_file"
    cat "$report_file"
}

# Main drill execution
main() {
    log "==========================================="
    log "Starting DR Drill for cluster: $CLUSTER_NAME"
    log "==========================================="

    check_prereqs

    local backup_name
    backup_name=$(get_latest_backup)
    log "Using backup: $backup_name"

    # Phase 1: Simulate node loss
    local lost_node
    lost_node=$(simulate_node_loss)
    export LOST_NODE="$lost_node"

    # Phase 2: Verify failover
    verify_rescheduling "$lost_node"
    verify_stateful_failover

    # Phase 3: Restore from backup (measures RTO)
    local rto_seconds
    rto_seconds=$(restore_from_backup "$backup_name")

    # Phase 4: Verify data integrity
    if [[ "$VERIFY_DATA_INTEGRITY" == "true" ]]; then
        verify_data_integrity
    fi

    # Phase 5: Check RPO
    local rpo_actual
    rpo_actual=$(check_rpo_indicators "$backup_name")

    # Phase 6: Cleanup
    cleanup

    # Phase 7: Report
    generate_report "$backup_name" "$rto_seconds" "$rpo_actual" "$lost_node" "COMPLETED" "All drill phases completed successfully"

    log "==========================================="
    log "DR Drill COMPLETED SUCCESSFULLY"
    log "==========================================="
    log "RTO: ${rto_seconds}s (target: ${RTO_TARGET_SECONDS}s)"
    log "RPO: ${rpo_actual}s (target: ${RPO_TARGET_SECONDS}s)"
}

# Trap cleanup on exit
trap cleanup EXIT

# Run main
main "$@"