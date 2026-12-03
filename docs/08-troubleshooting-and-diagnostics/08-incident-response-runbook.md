# Incident Response Runbook

Standard operating procedures for common production incidents.

## P0: Control Plane Unavailable

**Symptoms:** `kubectl` commands fail, API server unreachable, pods not scheduling

### Immediate actions
1. Check API server endpoints:
   ```bash
   kubectl get endpoints kubernetes -n default -o wide
   ```
2. Check control plane node status:
   ```bash
   kubectl get nodes -l node-role.kubernetes.io/control-plane=
   ```
3. Check etcd health:
   ```bash
   ETCDCTL_API=3 etcdctl endpoint health --cluster \
     --cacert=/etc/kubernetes/pki/etcd/ca.crt \
     --cert=/etc/kubernetes/pki/etcd/peer.crt \
     --key=/etc/kubernetes/pki/etcd/peer.key
   ```

### Escalation
- If etcd is unhealthy: restore from snapshot (see DR procedure)
- If API server pod is crashing: check kubelet logs on control plane nodes
- If network is unreachable: verify security groups allow 6443/TCP

**MTTR target: <30 minutes**

---

## P1: Node Not Ready

**Symptoms:** `kubectl get nodes` shows `NotReady` or `SchedulingDisabled`

### Immediate actions
1. Check node condition:
   ```bash
   kubectl describe node <node-name>
   ```
2. Check kubelet status:
   ```bash
   ssh <node-name> "systemctl status kubelet"
   ```
3. Check disk pressure:
   ```bash
   ssh <node-name> "df -h"
   ```

### Remediation
- Disk pressure: evict pods, expand disk, or add node
- Kubelet not running: restart service, check journal logs
- Network plugin down: check CNI daemon set, restart if needed

**MTTR target: <2 hours**

---

## P1: Pod CrashLoopBackOff

**Symptoms:** Application pods repeatedly crashing and restarting

### Immediate actions
1. Get pod logs:
   ```bash
   kubectl logs <pod-name> -n <namespace> --previous
   ```
2. Describe pod for events:
   ```bash
   kubectl describe pod <pod-name> -n <namespace>
   ```
3. Check resource limits:
   ```bash
   kubectl get pod <pod-name> -n <namespace> -o jsonpath='{.spec.containers[*].resources}'
   ```

### Common causes
- OOMKilled: increase memory limits
- Image pull error: verify image reference and registry credentials
- ConfigMap/Secret missing: verify references exist in namespace
- Crash loop on startup: check application startup script

**MTTR target: <2 hours**

---

## P1: Certificate Expiring

**Symptoms:** TLS errors, webhook failures, kubelet rotation failures

### Immediate actions
1. Check certificate expiry:
   ```bash
   kubectl get certificates -A
   kubectl get secrets -A | grep -i tls
   ```
2. Check cert-manager status:
   ```bash
   kubectl get certificaterequests -A
   ```

### Remediation
- Trigger manual renewal: annotate certificate with `cert-manager.io/issue-temporary-certificate: "true"`
- Or delete CertificateRequest to force re-issuance
- Verify CA chain is valid

**MTTR target: <4 hours**

---

## P2: High CPU/Memory Usage

**Symptoms:** Node pressure, pod evictions, slow response times

### Immediate actions
1. Identify top consumers:
   ```bash
   kubectl top pods -A --sort-by=memory
   kubectl top nodes
   ```
2. Check for runaway containers:
   ```bash
   kubectl describe pod <pod-name> -n <namespace>
   ```

### Remediation
- Add resource requests/limits to deployments
- Scale out deployment replicas
- Add worker nodes if cluster capacity is exhausted

**MTTR target: <4 hours**

---

## P2: etcd Snapshot Failure

**Symptoms:** Scheduled etcd snapshot cronjob fails

### Immediate actions
1. Check cronjob status:
   ```bash
   kubectl get cronjob etcd-snapshot-cronjob -n kube-system
   kubectl get jobs -n kube-system -l job-name=etcd-snapshot-cronjob
   ```
2. Check job pod logs:
   ```bash
   kubectl logs <job-pod-name> -n kube-system
   ```

### Remediation
- Verify S3 credentials and bucket access
- Check disk space on control plane nodes
- Verify etcd certificates are valid
- Manually trigger snapshot if automated fails

**MTTR target: <4 hours**

---

## P2: ArgoCD Application Out of Sync

**Symptoms:** Application shows OutOfSync or Degraded in ArgoCD UI

### Immediate actions
1. Check application status:
   ```bash
   argocd app get <app-name>
   ```
2. Check resource diff:
   ```bash
   argocd app diff <app-name>
   ```
3. Check recent commits to the application's source repo

### Remediation
- Sync application: `argocd app sync <app-name>`
- If drift is intentional: update application source to match desired state
- If configuration drift: investigate manual changes outside GitOps

**MTTR target: <4 hours**

---

## Communication

| Severity | Notify | Channel | Update cadence |
|----------|--------|---------|----------------|
| P0 | Platform on-call, infra lead | Slack #incidents, phone | Every 15 min |
| P1 | Platform on-call | Slack #incidents | Every 30 min |
| P2 | Platform team | Slack #platform-alerts | Hourly |

## Post-Incident

Within 48 hours of P0/P1 resolution:
1. Write postmortem (blameless, timeline, root cause, action items)
2. Create follow-up tickets for action items
3. Update this runbook if procedure gaps identified
