#!/usr/bin/env bash
# Cost Optimization Script
# Analyzes resource usage and recommends right-sizing
set -euo pipefail

log() { echo "[cost-opt] $(date -u +'%Y-%m-%dT%H:%M:%SZ') $*"; }

log "Starting cost optimization analysis"

# Check for over-provisioned nodes
log "Checking node resource utilization"
kubectl top nodes 2>/dev/null || log "kubectl top not available - install metrics-server"

# Check for idle PVCs
log "Checking for idle PersistentVolumeClaims"
kubectl get pvc -A -o jsonpath='{range .items[*]}{.metadata.namespace}{"/"}{.metadata.name}{"\t"}{.spec.storageClassName}{"\t"}{.status.phase}{"\n"}{end}' 2>/dev/null || log "Unable to list PVCs"

# Check for unused LoadBalancers
log "Checking for unused LoadBalancer services"
kubectl get svc -A --field-selector type=LoadBalancer -o jsonpath='{range .items[*]}{.metadata.namespace}{"/"}{.metadata.name}{"\t"}{.status.loadBalancer.ingress}{"\n"}{end}' 2>/dev/null || log "Unable to list LoadBalancer services"

# Generate cost report
cat > /tmp/cost-optimization-report-$(date +%Y%m%d).json <<EOF
{
  "timestamp": "$(date -u +'%Y-%m-%dT%H:%M:%SZ')",
  "analysis_type": "cost_optimization",
  "recommendations": [
    "Review node right-sizing based on CPU/memory utilization",
    "Identify and reclaim idle PVCs",
    "Audit unused LoadBalancer services",
    "Consider spot instances for non-critical workloads",
    "Implement resource requests/limits for all containers"
  ]
}
EOF

log "Cost optimization report written to /tmp/cost-optimization-report-$(date +%Y%m%d).json"
log "Cost optimization analysis complete"
