#!/usr/bin/env bash
# deploy.sh — Master orchestrator for enterprise cloud-native deployment
set -euo pipefail

CONFIG=""
DRY_RUN="no"
YES="no"
VERIFY="no"
LOG_DIR=".deploy"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
LOG_FILE="$LOG_DIR/deploy-$TIMESTAMP.log"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG="$2"; shift 2 ;;
        --dry-run) DRY_RUN="yes"; shift ;;
        --yes) YES="yes"; shift ;;
        --verify) VERIFY="yes"; shift ;;
        --phase) PHASE="$2"; shift 2 ;;
        -h|--help) echo "Usage: $0 --config <file> [--dry-run] [--yes] [--verify] [--phase N]"; exit 1 ;;
        *) echo "Unknown: $1"; exit 1 ;;
    esac
done

[[ -z "$CONFIG" ]] && { echo "ERROR: --config required"; exit 1; }
[[ -f "$CONFIG" ]] || { echo "ERROR: $CONFIG not found"; exit 1; }

mkdir -p "$LOG_DIR"

echo "=============================================="
echo "  Enterprise Cloud-Native Deployment"
echo "  Config: $CONFIG"
echo "=============================================="

# Pre-flight
if [[ "$VERIFY" != "yes" ]]; then
    echo "Running pre-flight validation..."
    bash scripts/00-preflight.sh "$CONFIG" || { echo "Pre-flight failed"; exit 1; }
fi

# Phase 1: Platform prep
if [[ -z "${PHASE:-}" || "$PHASE" -le 1 ]]; then
    echo "--- Phase 1: Platform preparation ---"
    bash scripts/01-platform-prep.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 1 failed"; exit 1; }
fi

# Phase 2: OS baseline
if [[ -z "${PHASE:-}" || "$PHASE" -le 2 ]]; then
    echo "--- Phase 2: OS baseline ---"
    bash scripts/02-os-baseline.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 2 failed"; exit 1; }
fi

# Phase 3: Registry
if [[ -z "${PHASE:-}" || "$PHASE" -le 3 ]]; then
    echo "--- Phase 3: Registry ---"
    bash scripts/03-registry.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 3 failed"; exit 1; }
fi

# Phase 4: SDS
if [[ -z "${PHASE:-}" || "$PHASE" -le 4 ]]; then
    echo "--- Phase 4: SDS ---"
    bash scripts/04-sds.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 4 failed"; exit 1; }
fi

# Phase 5: Kubernetes
if [[ -z "${PHASE:-}" || "$PHASE" -le 5 ]]; then
    echo "--- Phase 5: Kubernetes ---"
    bash scripts/05-kubernetes.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 5 failed"; exit 1; }
fi

# Phase 6: Load balancers
if [[ -z "${PHASE:-}" || "$PHASE" -le 6 ]]; then
    echo "--- Phase 6: Load balancers ---"
    bash scripts/06-load-balancers.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 6 failed"; exit 1; }
fi

# Phase 7: Platform services
if [[ -z "${PHASE:-}" || "$PHASE" -le 7 ]]; then
    echo "--- Phase 7: Platform services ---"
    bash scripts/07-platform-services.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 7 failed"; exit 1; }
fi

# Phase 8: Validation
if [[ -z "${PHASE:-}" || "$PHASE" -le 8 ]]; then
    echo "--- Phase 8: Validation ---"
    bash scripts/08-validation.sh --config "$CONFIG" --log "$LOG_FILE" || { echo "Phase 8 failed"; exit 1; }
fi

echo "Deployment complete"
