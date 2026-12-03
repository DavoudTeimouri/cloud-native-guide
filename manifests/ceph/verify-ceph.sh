#!/usr/bin/env bash
set -euo pipefail
echo "Verifying Ceph cluster..."
if command -v ceph &>/dev/null; then
    ceph health detail || true
    ceph osd tree || true
    ceph status || true
else
    echo "ceph CLI not found"
    if command -v kubectl &>/dev/null; then
        kubectl get pods -n rook-ceph 2>/dev/null || echo "Rook-Ceph not deployed"
    fi
fi
echo "Ceph verification complete"
