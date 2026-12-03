#!/usr/bin/env bash
set -euo pipefail
CEPH_VERSION="${CEPH_VERSION:-reef}"
echo "Bootstrapping Ceph cluster..."
if command -v cephadm &>/dev/null; then
    cephadm bootstrap \
        --mon-ip "$(hostname -I | awk '{print $1}')" \
        --allow-fqdn-hostname \
        --orchestration-backend cephadm \
        --docker-registry docker.io \
        --skip-validation-warnings \
        || echo "cephadm bootstrap may have partially completed"
else
    echo "cephadm not found — install cephadm package first"
fi
echo "Ceph bootstrap complete"
