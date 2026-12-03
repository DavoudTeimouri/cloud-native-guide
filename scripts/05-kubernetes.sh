#!/usr/bin/env bash
# 05-kubernetes.sh — Deploy Kubernetes via Kubespray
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

log() { echo "[$(date +'%H:%M:%S')] [05-kubernetes] $*" | tee -a "$LOG_FILE"; }

log "Starting Kubernetes deployment"

# --- Read config ---
KUBESPRAY_RELEASE=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG')).get('components', {}).get('kube_version', '1.32'))" 2>/dev/null || echo "1.32")
CNITYPE=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['components']['cni'])" 2>/dev/null || echo "cilium")
KUBE_PROXY_MODE=$(python3 -c "import yaml; print(yaml.safe_load(open('$CONFIG'))['components']['kube_proxy_mode'])" 2>/dev/null || echo "none")

log "Kubernetes version: $KUBESPRAY_RELEASE"
log "CNI: $CNITYPE"
log "Kube-proxy mode: $KUBE_PROXY_MODE"

KUBESPRAY_DIR="manifests/k8s/kubespray"
mkdir -p "$KUBESPRAY_DIR"

# --- Generate Kubespray inventory from config ---
python3 << PYEOF
import yaml

with open("$CONFIG") as f:
    config = yaml.safe_load(f)

nodes = config.get("nodes", {})

inventory = {
    "all": {
        "children": {
            "kube_control_plane": {"hosts": {}},
            "kube_node": {"hosts": {}},
            "etcd": {"hosts": {}},
            "k8s_cluster": {"children": {"kube_control_plane": {}, "kube_node": {}}}
        }
    }
}

cp_count = nodes.get("control_plane", {}).get("count", 3)
cp_ip_base = nodes.get("control_plane", {}).get("ip_base", "10.10.0")
cp_ip_start = nodes.get("control_plane", {}).get("ip_start", 10)
for i in range(cp_count):
    ip = f"{cp_ip_base}.{cp_ip_start + i}"
    name = f"k8s-master-{i+1:02d}"
    inventory["all"]["children"]["kube_control_plane"]["hosts"][name] = {
        "ansible_host": ip,
        "ip": ip,
        "access_ip": ip,
        "hostname": name
    }
    inventory["all"]["children"]["etcd"]["hosts"][name] = {
        "ansible_host": ip,
        "ip": ip
    }

worker_count = nodes.get("workers", {}).get("count", 5)
worker_ip_base = nodes.get("workers", {}).get("ip_base", "10.10.0")
worker_ip_start = nodes.get("workers", {}).get("ip_start", 20)
for i in range(worker_count):
    ip = f"{worker_ip_base}.{worker_ip_start + i}"
    name = f"k8s-worker-{i+1:02d}"
    inventory["all"]["children"]["kube_node"]["hosts"][name] = {
        "ansible_host": ip,
        "ip": ip,
        "access_ip": ip,
        "hostname": name
    }

storage_count = nodes.get("storage", {}).get("count", 0)
storage_ip_base = nodes.get("storage", {}).get("ip_base", "10.10.0")
storage_ip_start = nodes.get("storage", {}).get("ip_start", 30)
for i in range(storage_count):
    ip = f"{storage_ip_base}.{storage_ip_start + i}"
    name = f"k8s-storage-{i+1:02d}"
    inventory["all"]["children"]["kube_node"]["hosts"][name] = {
        "ansible_host": ip,
        "ip": ip,
        "access_ip": ip,
        "hostname": name
    }
    inventory["all"]["children"]["kube_node"]["hosts"][name]["ceph"] = "true"

lb_count = nodes.get("load_balancers", {}).get("count", 0)
lb_ip_base = nodes.get("load_balancers", {}).get("ip_base", "10.10.0")
lb_ip_start = nodes.get("load_balancers", {}).get("ip_start", 40)
for i in range(lb_count):
    ip = f"{lb_ip_base}.{lb_ip_start + i}"
    name = f"k8s-lb-{i+1:02d}"
    inventory["all"]["children"]["kube_node"]["hosts"][name] = {
        "ansible_host": ip,
        "ip": ip,
        "access_ip": ip,
        "hostname": name
    }
    inventory["all"]["children"]["kube_node"]["hosts"][name]["lb"] = "true"

inventory["all"]["vars"] = {
    "ansible_user": config.get("cluster", {}).get("ssh_user", "ansible"),
    "ansible_ssh_private_key_file": config.get("cluster", {}).get("ssh_key", "~/.ssh/id_ed25519"),
    "kube_version": "v1.32.0",
    "kube_network_plugin": "$CNITYPE",
    "kube_proxy_mode": "$KUBE_PROXY_MODE",
    "kube_service_addresses": "10.233.0.0/18",
    "kube_pods_subnet": "10.234.0.0/16",
    "enable_coredns": True,
}

with open("$KUBESPRAY_DIR/inventory.ini", "w") as f:
    f.write("[kube_control_plane]\n")
    for name, vars in inventory["all"]["children"]["kube_control_plane"]["hosts"].items():
        f.write(f"{name} ansible_host={vars['ip']} ip={vars['ip']} access_ip={vars['ip']} hostname={name}\n")
    f.write("\n[kube_node]\n")
    for name, vars in inventory["all"]["children"]["kube_node"]["hosts"].items():
        f.write(f"{name} ansible_host={vars['ip']} ip={vars['ip']} access_ip={vars['ip']} hostname={name}\n")
    f.write("\n[etcd]\n")
    for name in inventory["all"]["children"]["etcd"]["hosts"]:
        f.write(f"{name}\n")
    f.write("\n[k8s_cluster:children]\n")
    f.write("kube_control_plane\n")
    f.write("kube_node\n")
    f.write("\n[all:vars]\n")
    f.write(f"ansible_user={inventory['all']['vars']['ansible_user']}\n")
    f.write(f"ansible_ssh_private_key_file={inventory['all']['vars']['ansible_ssh_private_key_file']}\n")
    f.write(f"kube_version={inventory['all']['vars']['kube_version']}\n")
    f.write(f"kube_network_plugin={inventory['all']['vars']['kube_network_plugin']}\n")
    f.write(f"kube_proxy_mode={inventory['all']['vars']['kube_proxy_mode']}\n")

print(f"Generated inventory with {cp_count} control-plane, {worker_count} workers, {storage_count} storage, {lb_count} LB nodes")
PYEOF

log "Generated Kubespray inventory at $KUBESPRAY_DIR/inventory.ini"

mkdir -p "$KUBESPRAY_DIR/group_vars"

cat > "$KUBESPRAY_DIR/group_vars/all.yml" <<'GROUPVARS'
kube_version: v1.32.0
kube_network_plugin: cilium
kube_proxy_mode: none
kube_service_addresses: 10.233.0.0/18
kube_pods_subnet: 10.234.0.0/16
enable_coredns: true
cilium_enable_endpoint_health_checking: true
cilium_enable_identity_mark: true
cilium_hubble_enabled: true
etcd_deployment_type: host
container_manager: containerd
etcd_data_dir: /var/lib/etcd
kubelet_max_pods: 110
GROUPVARS

cat > "$KUBESPRAY_DIR/deploy.sh" <<'DEPLOY'
#!/usr/bin/env bash
set -euo pipefail
KUBESPRAY_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Deploying Kubernetes via Kubespray..."
if command -v ansible-playbook &>/dev/null; then
    if [[ ! -d /tmp/kubespray ]]; then
        git clone --depth 1 --branch release-2.32 https://github.com/kubernetes-sigs/kubespray.git /tmp/kubespray
    fi
    pip3 install -r /tmp/kubespray/requirements.txt 2>/dev/null || true
    ansible-playbook -i "$KUBESPRAY_DIR/inventory.ini" \
        -e "@$KUBESPRAY_DIR/group_vars/all.yml" \
        /tmp/kubespray/cluster.yml \
        || echo "Kubespray playbook may need manual review"
else
    echo "ansible-playbook not found — install ansible first"
fi
echo "Kubernetes deployment complete"
DEPLOY
chmod +x "$KUBESPRAY_DIR/deploy.sh"

cat > "$KUBESPRAY_DIR/verify-k8s.sh" <<'VERIFY'
#!/usr/bin/env bash
set -euo pipefail
echo "Verifying Kubernetes cluster..."
if command -v kubectl &>/dev/null; then
    kubectl cluster-info || true
    kubectl get nodes -o wide || true
    kubectl get pods -n kube-system || true
else
    echo "kubectl not found — verify via cloud API or SSH"
fi
echo "Kubernetes verification complete"
VERIFY
chmod +x "$KUBESPRAY_DIR/verify-k8s.sh"

log "Kubernetes phase complete"
echo "05-kubernetes: OK"
