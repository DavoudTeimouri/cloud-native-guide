#!/usr/bin/env bash
# 00-preflight.sh — Read-only pre-deployment validation
# Exits non-zero if any check fails. Nothing is modified.
set -euo pipefail

CONFIG="${1:-config/cluster.yaml}"
ERRORS=0

log()  { echo "[preflight] $*"; }
fail() { echo "[preflight] FAIL: $*" >&2; ERRORS=$((ERRORS + 1)); }

echo "=============================================="
echo "  Pre-flight validation"
echo "  Config: $CONFIG"
echo "=============================================="

# 1. Config file exists
if [[ ! -f "$CONFIG" ]]; then
    fail "Config file not found: $CONFIG"
fi

# 2. Required tools
for tool in python3 jq ssh ssh-keygen; do
    if ! command -v "$tool" &>/dev/null; then
        fail "Missing tool: $tool"
    fi
done

# 3. Python YAML availability
if ! python3 -c "import yaml" 2>/dev/null; then
    fail "Python module 'yaml' not installed (pip install pyyaml)"
fi

# 4. SSH key
SSH_KEY=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['cluster']['ssh_key'])" 2>/dev/null || echo "")
SSH_KEY="${SSH_KEY/#\~/$HOME}"
if [[ -z "$SSH_KEY" || ! -f "$SSH_KEY" ]]; then
    fail "SSH private key not found: $SSH_KEY"
fi

# 5. SSH key passphrase-less (can be used without interactive prompt)
if ! ssh-keygen -y -f "$SSH_KEY" &>/dev/null; then
    fail "SSH key is not readable or requires passphrase: $SSH_KEY"
fi

# 6. Ansible availability (optional but recommended)
if command -v ansible-playbook &>/dev/null; then
    log "Ansible found: $(ansible-playbook --version | head -1)"
else
    log "WARNING: ansible-playbook not found — Ansible phases will be skipped"
fi

# 7. Terraform availability (optional but recommended)
if command -v terraform &>/dev/null; then
    log "Terraform found: $(terraform version -json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["terraform_version"])' 2>/dev/null || echo 'unknown')"
else
    log "WARNING: terraform not found — Terraform phases will be skipped"
fi

echo "=============================================="
if [[ "$ERRORS" -gt 0 ]]; then
    echo "  Pre-flight FAILED with $ERRORS error(s)"
    echo "  Fix the errors above before deploying."
    echo "=============================================="
    exit 1
else
    echo "  Pre-flight PASSED — ready to deploy"
    echo "=============================================="
    exit 0
fi
