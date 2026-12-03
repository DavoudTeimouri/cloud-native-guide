#!/usr/bin/env bash
set -euo pipefail
LB_VIP="${1:-10.60.0.10}"
echo "Verifying load balancers..."
if command -v docker &>/dev/null; then
    docker ps --filter name=haproxy --format "table {{.Names}}\t{{.Status}}" 2>/dev/null || echo "HAProxy container not found"
    docker ps --filter name=keepalived --format "table {{.Names}}\t{{.Status}}" 2>/dev/null || echo "Keepalived container not found"
else
    echo "docker not found — check HAProxy/Keepalived service status manually"
fi
echo "=== VIP Check ==="
if command -v ip &>/dev/null; then
    ip addr show | grep "$LB_VIP" && echo "VIP $LB_VIP is active" || echo "VIP $LB_VIP not found on this host"
else
    echo "ip command not found — check VIP manually"
fi
echo "=== Port Check ==="
for port in 6443 80 443 8404; do
    if command -v ss &>/dev/null; then
        ss -tlnp | grep ":$port " && echo "Port $port is listening" || echo "Port $port is not listening"
    else
        echo "ss not found — check port $port manually"
    fi
done
echo "Load balancer verification complete"
