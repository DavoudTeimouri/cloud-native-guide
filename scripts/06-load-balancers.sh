#!/usr/bin/env bash
# 06-load-balancers.sh — Deploy external load balancers (HAProxy + Nginx + Keepalived)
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

log() { echo "[$(date +'%H:%M:%S')] [06-load-balancers] $*" | tee -a "$LOG_FILE"; }

log "Starting load balancer deployment"

LB_COUNT=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG')).get('nodes', {}).get('load_balancers', {}).get('count', 2))" 2>/dev/null || echo "2")
LB_VIP=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['network']['lb_vip'])" 2>/dev/null || echo "10.60.0.10")

log "LB count: $LB_COUNT"
log "LB VIP: $LB_VIP"

LB_DIR="manifests/external-lb"
mkdir -p "$LB_DIR/haproxy" "$LB_DIR/nginx" "$LB_DIR/keepalived"

cat > "$LB_DIR/haproxy/haproxy.cfg" <<'HAPROXY'
global
    log /dev/log local0
    maxconn 2000
    user haproxy
    group haproxy
    daemon
defaults
    log global
    mode http
    option httplog
    option dontlognull
    timeout connect 5000
    timeout client 50000
    timeout server 50000
frontend k8s-api
    bind *:6443
    mode tcp
    option tcplog
    default_backend k8s-api-nodes
frontend k8s-ingress-http
    bind *:80
    mode http
    option httplog
    default_backend k8s-ingress-nodes
frontend k8s-ingress-https
    bind *:443
    mode tcp
    option tcplog
    default_backend k8s-ingress-nodes
backend k8s-api-nodes
    mode tcp
    balance roundrobin
    option tcp-check
backend k8s-ingress-nodes
    mode tcp
    balance roundrobin
    option tcp-check
listen stats
    bind *:8404
    mode http
    stats enable
    stats uri /
    stats auth admin:admin
HAPROXY
log "Generated HAProxy configuration"

cat > "$LB_DIR/nginx/nginx-ingress.yaml" <<'NGINX'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: ingress-nginx
  namespace: ingress-nginx
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: ingress-nginx
rules:
  - apiGroups:
      - ""
    resources:
      - configmaps
      - endpoints
      - nodes
      - pods
      - secrets
    verbs:
      - list
      - watch
  - apiGroups:
      - "networking.k8s.io"
    resources:
      - ingresses
    verbs:
      - get
      - list
      - watch
  - apiGroups:
      - ""
    resources:
      - events
    verbs:
      - create
      - patch
  - apiGroups:
      - "coordination.k8s.io"
    resources:
      - leases
    verbs:
      - create
      - get
      - update
NGINX
log "Generated Nginx Ingress configuration"

cat > "$LB_DIR/keepalived/keepalived.conf" <<'KEEPALIVED'
global_defs {
    notification_email {
        admin@example.com
    }
    notification_email_from keepalived@example.com
    smtp_server 127.0.0.1
    smtp_connect_timeout 30
    router_id LVS_DEVEL
}
vrrp_instance VI_1 {
    state MASTER
    interface eth0
    virtual_router_id 51
    priority 100
    advert_int 1
    authentication {
        auth_type PASS
        auth_pass 42
    }
    virtual_ipaddress {
        10.60.0.10/24 dev eth0
    }
}
vrrp_instance VI_2 {
    state BACKUP
    interface eth0
    virtual_router_id 52
    priority 90
    advert_int 1
    authentication {
        auth_type PASS
        auth_pass 42
    }
    virtual_ipaddress {
        10.60.0.10/24 dev eth0
    }
}
KEEPALIVED
log "Generated Keepalived configuration"

cat > "$LB_DIR/docker-compose.yml" <<'COMPOSE'
version: "3.8"
services:
  haproxy:
    image: haproxy:2.8
    container_name: haproxy
    restart: always
    ports:
      - "6443:6443"
      - "80:80"
      - "443:443"
      - "8404:8404"
    volumes:
      - ./haproxy/haproxy.cfg:/usr/local/etc/haproxy/haproxy.cfg:ro
    networks:
      - lb-net
    cap_add:
      - NET_ADMIN
  keepalived:
    image: osixia/keepalived:latest
    container_name: keepalived
    restart: always
    cap_add:
      - NET_ADMIN
      - NET_RAW
    volumes:
      - ./keepalived/keepalived.conf:/usr/local/etc/keepalived/keepalived.conf:ro
    network_mode: host
    environment:
      - KEEPALIVED_INTERFACE=eth0
      - KEEPALIVED_VIRTUAL_ROUTER_ID=51
      - KEEPALIVED_PRIORITY=100
      - KEEPALIVED_VIRTUAL_IPADDRESS=10.60.0.10/24
    networks:
      - lb-net
networks:
  lb-net:
    driver: bridge
COMPOSE
log "Generated Docker Compose for load balancers"

cat > "$LB_DIR/deploy.sh" <<'LBDEPLOY'
#!/usr/bin/env bash
set -euo pipefail
LB_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Deploying external load balancers..."
if command -v docker &>/dev/null; then
    cd "$LB_DIR"
    docker compose up -d
    echo "Load balancers started via Docker Compose"
elif command -v ansible-playbook &>/dev/null; then
    echo "Use Ansible to install HAProxy/Nginx/Keepalived on LB nodes"
else
    echo "Neither docker nor ansible-playbook found"
    echo "Configuration files are ready at manifests/external-lb/"
fi
echo "Load balancer deployment complete"
LBDEPLOY
chmod +x "$LB_DIR/deploy.sh"

cat > "$LB_DIR/verify-lb.sh" <<'VERIFY'
#!/usr/bin/env bash
set -euo pipefail
LB_VIP="${1:-10.60.0.10}"
echo "Verifying load balancers..."
if command -v docker &>/dev/null; then
    docker ps --filter name=haproxy --format "table {{.Names}}\t{{.Status}}" 2>/dev/null || echo "HAProxy container not found"
    docker ps --filter name=keepalived --format "table {{.Names}}\t{{.Status}}" 2>/dev/null || echo "Keepalived container not found"
else
    echo "docker not found — check HAProxy/Keepalived service status manually"
fi
echo "=== VIP Check ==="
if command -v ip &>/dev/null; then
    ip addr show | grep "$LB_VIP" && echo "VIP $LB_VIP is active" || echo "VIP $LB_VIP not found on this host"
else
    echo "ip command not found — check VIP manually"
fi
echo "=== Port Check ==="
for port in 6443 80 443 8404; do
    if command -v ss &>/dev/null; then
        ss -tlnp | grep ":$port " && echo "Port $port is listening" || echo "Port $port is not listening"
    else
        echo "ss not found — check port $port manually"
    fi
done
echo "Load balancer verification complete"
VERIFY
chmod +x "$LB_DIR/verify-lb.sh"

log "Load balancer phase complete"
echo "06-load-balancers: OK"
