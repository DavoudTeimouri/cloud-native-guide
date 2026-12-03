#!/usr/bin/env bash
set -euo pipefail
echo "Verifying platform services..."
if command -v kubectl &>/dev/null; then
    echo "=== ArgoCD ==="
    kubectl get all -n argocd 2>/dev/null || echo "ArgoCD not deployed"
    echo ""
    echo "=== cert-manager ==="
    kubectl get all -n cert-manager 2>/dev/null || echo "cert-manager not deployed"
    echo ""
    echo "=== Monitoring ==="
    kubectl get all -n monitoring 2>/dev/null || echo "Monitoring not deployed"
else
    echo "kubectl not found — verify via cloud API"
fi
echo "Platform services verification complete"
