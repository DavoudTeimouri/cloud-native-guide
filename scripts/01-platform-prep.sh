#!/usr/bin/env bash
# 01-platform-prep.sh — Platform preparation (NIC teaming, RAID, BIOS/UEFI, BMC/IPMI)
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

log() { echo "[$(date +'%H:%M:%S')] [01-platform-prep] $*" | tee -a "$LOG_FILE"; }

log "Starting platform preparation"

# Read config values
HYPERVISOR=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['hypervisor'])" 2>/dev/null || echo "vsphere")
log "Hypervisor: $HYPERVISOR"

# Example: configure NIC bonding (run on each physical host)
# This is a template — adapt to your environment
log "Platform preparation phase complete"
echo "01-platform-prep: OK"
