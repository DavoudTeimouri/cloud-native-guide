#!/usr/bin/env bash
set -euo pipefail
LB_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Deploying external load balancers..."
if command -v docker &>/dev/null; then
    cd "$LB_DIR"
    docker compose up -d
    echo "Load balancers started via Docker Compose"
elif command -v ansible-playbook &>/dev/null; then
    echo "Use Ansible to install HAProxy/Nginx/Keepalived on LB nodes"
else
    echo "Neither docker nor ansible-playbook found"
    echo "Configuration files are ready at manifests/external-lb/"
fi
echo "Load balancer deployment complete"
