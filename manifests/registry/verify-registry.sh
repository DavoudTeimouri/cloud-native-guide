#!/usr/bin/env bash
set -euo pipefail
REGISTRY_URL="${1:-https://localhost}"
echo "Verifying registry at $REGISTRY_URL..."
if command -v curl &>/dev/null; then
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" -k "$REGISTRY_URL" 2>/dev/null || echo "000")
    if [[ "$HTTP_CODE" =~ ^[23] ]]; then
        echo "Registry reachable (HTTP $HTTP_CODE)"
    else
        echo "Registry not reachable (HTTP $HTTP_CODE)"
    fi
else
    echo "curl not found — skipping HTTP check"
fi
echo "Registry verification complete"
