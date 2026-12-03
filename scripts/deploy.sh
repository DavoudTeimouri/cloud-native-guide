#!/usr/bin/env bash
# deploy.sh — Master orchestrator for enterprise cloud-native deployment
set -euo pipefail

CONFIG=""
DRY_RUN="no"
YES="no"
VERIFY="no"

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
    bash scripts/01-platform-prep.sh --config "$CONFIG" || { echo "Phase 1 failed"; exit 1; }
fi

# Phase 2: OS baseline
if [[ -z "${PHASE:-}" || "$PHASE" -le 2 ]]; then
    echo "--- Phase 2: OS baseline ---"
    bash scripts/02-os-baseline.sh --config "$CONFIG" || { echo "Phase 2 failed"; exit 1; }
fi

echo "Deployment complete"
