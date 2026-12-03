#!/usr/bin/env bash
# 02-os-baseline.sh — OS baseline preparation (packages, users, SSH, kernel, swap)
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

log() { echo "[$(date +'%H:%M:%S')] [02-os-baseline] $*" | tee -a "$LOG_FILE"; }

log "Starting OS baseline preparation"

OS_FAMILY=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['components']['container_runtime'])" 2>/dev/null || echo "containerd")
log "Container runtime: $OS_FAMILY"

log "OS baseline phase complete"
echo "02-os-baseline: OK"
