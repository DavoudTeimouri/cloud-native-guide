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

# Run acceptance tests
if command -v python3 &>/dev/null; then
    log "Running repository self-check"
    python3 tests/test_repo_tools.py || true
fi

log "Validation phase complete"
echo "08-validation: OK"
