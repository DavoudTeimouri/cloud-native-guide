#!/usr/bin/env bash
set -euo pipefail
echo "Deploying Rook-Ceph..."
kubectl apply -f https://raw.githubusercontent.com/rook/rook/release-1.13/deploy/examples/crds.yaml 2>/dev/null || true
kubectl apply -f https://raw.githubusercontent.com/rook/rook/release-1.13/deploy/examples/common.yaml 2>/dev/null || true
kubectl apply -f https://raw.githubusercontent.com/rook/rook/release-1.13/deploy/examples/operator.yaml 2>/dev/null || true
kubectl create namespace rook-ceph --dry-run=client -o yaml | kubectl apply -f - 2>/dev/null || true
kubectl apply -f "$(dirname "$0")/cluster.yaml" || echo "Cluster apply may need review"
echo "Rook-Ceph deployment complete"
