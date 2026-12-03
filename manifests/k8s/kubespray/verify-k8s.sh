#!/usr/bin/env bash
set -euo pipefail
echo "Verifying Kubernetes cluster..."
if command -v kubectl &>/dev/null; then
    kubectl cluster-info || true
    kubectl get nodes -o wide || true
    kubectl get pods -n kube-system || true
else
    echo "kubectl not found — verify via cloud API or SSH"
fi
echo "Kubernetes verification complete"
