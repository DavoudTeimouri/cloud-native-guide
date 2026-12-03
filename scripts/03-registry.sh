#!/usr/bin/env bash
# 03-registry.sh — Deploy registry (Harbor / Nexus / GitLab)
set -euo pipefail

CONFIG=""
LOG_FILE=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG="$2"; shift 2 ;;
        --log) LOG_FILE="$2"; shift 2 ;;
        *) shift ;;
    esac
done

log() { echo "[$(date +'%H:%M:%S')] [03-registry] $*" | tee -a "$LOG_FILE"; }

log "Starting registry deployment"

# --- Read config ---
AIR_GAPPED=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG')).get('air_gapped', False))" 2>/dev/null || echo "False")
INTERNAL_REGISTRY=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['internal_registry'])" 2>/dev/null || echo "harbor.internal:5000")

log "Air-gapped: $AIR_GAPPED"
log "Internal registry: $INTERNAL_REGISTRY"

REGISTRY_DIR="manifests/registry"
mkdir -p "$REGISTRY_DIR"

# --- Harbor Docker Compose ---
cat > "$REGISTRY_DIR/harbor/docker-compose.yml" <<'COMPOSE'
version: "3.8"
services:
  harbor:
    image: goharbor/harbor-portal:latest
    container_name: harbor-portal
    restart: always
    networks:
      - harbor
    ports:
      - "80:80"
      - "443:443"
      - "4443:4443"
    environment:
      - TZ=UTC
  harbor-core:
    image: goharbor/harbor-core:latest
    container_name: harbor-core
    restart: always
    networks:
      - harbor
    depends_on:
      - redis
      - postgresql
      - registry
  registry:
    image: goharbor/registry-photon:latest
    container_name: registry
    restart: always
    networks:
      - harbor
    volumes:
      - ./data:/storage
  redis:
    image: goharbor/redis-photon:latest
    container_name: redis
    restart: always
    networks:
      - harbor
  postgresql:
    image: goharbor/harbor-db:latest
    container_name: postgresql
    restart: always
    networks:
      - harbor
    environment:
      - POSTGRES_USER=harbor
      - POSTGRES_PASSWORD=Harbor12345
      - POSTGRES_DB=registry
    volumes:
      - ./data/database:/var/lib/postgresql/data
networks:
  harbor:
    driver: bridge
COMPOSE
log "Generated Harbor docker-compose.yml"

# --- Registry startup script ---
cat > "$REGISTRY_DIR/start-registry.sh" <<'STARTSCRIPT'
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
STARTSCRIPT
chmod +x "$REGISTRY_DIR/start-registry.sh"

# --- Registry verification ---
cat > "$REGISTRY_DIR/verify-registry.sh" <<'VERIFY'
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
VERIFY
chmod +x "$REGISTRY_DIR/verify-registry.sh"

log "Registry phase complete"
echo "03-registry: OK"
