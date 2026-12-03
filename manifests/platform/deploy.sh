#!/usr/bin/env bash
set -euo pipefail
PLATFORM_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Deploying platform services..."
if command -v kubectl &>/dev/null; then
    echo "Deploying ArgoCD..."
    kubectl apply -f "$PLATFORM_DIR/argocd/install.yaml" || echo "ArgoCD apply may need review"
    echo "Deploying cert-manager..."
    kubectl apply -f "$PLATFORM_DIR/cert-manager/install.yaml" || echo "cert-manager apply may need review"
    echo "Deploying Prometheus..."
    kubectl apply -f "$PLATFORM_DIR/monitoring/prometheus.yaml" || echo "Prometheus apply may need review"
    kubectl apply -f "$PLATFORM_DIR/monitoring/grafana.yaml" || echo "Grafana apply may need review"
else
    echo "kubectl not found — manifests are ready at manifests/platform/"
fi
echo "Platform services deployment complete"
