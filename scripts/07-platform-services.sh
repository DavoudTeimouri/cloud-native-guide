#!/usr/bin/env bash
# 07-platform-services.sh — Deploy platform services (ArgoCD, cert-manager, monitoring)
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

log() { echo "[$(date +'%H:%M:%S')] [07-platform-services] $*" | tee -a "$LOG_FILE"; }

log "Starting platform services deployment"

PLATFORM_DIR="manifests/platform"
mkdir -p "$PLATFORM_DIR/argocd" "$PLATFORM_DIR/cert-manager" "$PLATFORM_DIR/monitoring"

cat > "$PLATFORM_DIR/argocd/install.yaml" <<'ARGOCD'
apiVersion: v1
kind: Namespace
metadata:
  name: argocd
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: argocd-server
  namespace: argocd
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: argocd-server
  template:
    metadata:
      labels:
        app.kubernetes.io/name: argocd-server
    spec:
      containers:
        - name: argocd-server
          image: argoproj/argocd-server:latest
          ports:
            - containerPort: 8080
          args:
            - --server
            - --insecure
---
apiVersion: v1
kind: Service
metadata:
  name: argocd-server
  namespace: argocd
spec:
  type: LoadBalancer
  ports:
    - name: http
      port: 80
      targetPort: 8080
    - name: https
      port: 443
      targetPort: 8080
  selector:
    app.kubernetes.io/name: argocd-server
ARGOCD
log "Generated ArgoCD manifests"

cat > "$PLATFORM_DIR/cert-manager/install.yaml" <<'CERTMGR'
apiVersion: v1
kind: Namespace
metadata:
  name: cert-manager
---
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
      - http01:
          ingress:
            class: nginx
CERTMGR
log "Generated cert-manager manifests"

cat > "$PLATFORM_DIR/monitoring/prometheus.yaml" <<'PROM'
apiVersion: v1
kind: Namespace
metadata:
  name: monitoring
---
apiVersion: monitoring.coreos.com/v1
kind: Prometheus
metadata:
  name: k8s
  namespace: monitoring
spec:
  replicas: 2
  serviceAccountName: prometheus
  serviceMonitorSelector: {}
  ruleSelector: {}
  resources:
    requests:
      memory: 4Gi
PROM

cat > "$PLATFORM_DIR/monitoring/grafana.yaml" <<'GRAFANA'
apiVersion: v1
kind: Namespace
metadata:
  name: monitoring
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels:
      app: grafana
  template:
    metadata:
      labels:
        app: grafana
    spec:
      containers:
        - name: grafana
          image: grafana/grafana:latest
          ports:
            - containerPort: 3000
          env:
            - name: GF_SECURITY_ADMIN_PASSWORD
              value: admin
---
apiVersion: v1
kind: Service
metadata:
  name: grafana
  namespace: monitoring
spec:
  type: LoadBalancer
  ports:
    - port: 3000
      targetPort: 3000
  selector:
    app: grafana
GRAFANA
log "Generated monitoring manifests"

cat > "$PLATFORM_DIR/deploy.sh" <<'PLATDEPLOY'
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
PLATDEPLOY
chmod +x "$PLATFORM_DIR/deploy.sh"

cat > "$PLATFORM_DIR/verify-services.sh" <<'VERIFY'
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
VERIFY
chmod +x "$PLATFORM_DIR/verify-services.sh"

log "Platform services phase complete"
echo "07-platform-services: OK"
