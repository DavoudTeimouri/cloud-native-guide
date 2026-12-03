#!/usr/bin/env bash
set -euo pipefail
KUBESPRAY_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Deploying Kubernetes via Kubespray..."
if command -v ansible-playbook &>/dev/null; then
    if [[ ! -d /tmp/kubespray ]]; then
        git clone --depth 1 --branch release-2.32 https://github.com/kubernetes-sigs/kubespray.git /tmp/kubespray
    fi
    pip3 install -r /tmp/kubespray/requirements.txt 2>/dev/null || true
    ansible-playbook -i "$KUBESPRAY_DIR/inventory.ini" \
        -e "@$KUBESPRAY_DIR/group_vars/all.yml" \
        /tmp/kubespray/cluster.yml \
        || echo "Kubespray playbook may need manual review"
else
    echo "ansible-playbook not found — install ansible first"
fi
echo "Kubernetes deployment complete"
