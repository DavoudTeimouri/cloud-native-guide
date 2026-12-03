#!/usr/bin/env bash
set -euo pipefail
REGISTRY_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Starting Harbor registry..."
cd "$REGISTRY_DIR/harbor"
if command -v docker &>/dev/null; then
    docker compose up -d
    echo "Harbor started at https://localhost"
    echo "  Admin: admin / Harbor12345"
elif command -v podman &>/dev/null; then
    podman-compose up -d
    echo "Harbor started at https://localhost"
else
    echo "ERROR: Neither docker nor podman found"
    exit 1
fi
