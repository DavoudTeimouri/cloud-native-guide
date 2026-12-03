# Deployment Guide — Step-by-Step from Scratch

This guide walks through deploying an enterprise-grade cloud-native infrastructure from scratch,
using fully customizable scripts and Ansible playbooks. Every phase is parameterized from a single
`config/cluster.yaml` file and executed via `scripts/deploy.sh`.

## Overview

The deployment is split into 8 phases. Each phase is idempotent and can be run independently:

| Phase | Script | Ansible Playbook | What it does |
|-------|--------|------------------|--------------|
| 01 | `scripts/01-platform-prep.sh` | `automation/ansible/playbooks/01-physical-prep.yml` | NIC teaming, RAID, BIOS/UEFI, BMC/IPMI, multipathing |
| 02 | `scripts/02-os-baseline.sh` | `automation/ansible/playbooks/02-os-baseline.yml` | Packages, users, SSH, kernel params, chrony, swap |
| 03 | `scripts/03-registry.sh` | — | Harbor / Nexus / GitLab deployment |
| 04 | `scripts/04-sds.sh` | — | Ceph / Rook-Ceph storage |
| 05 | `scripts/05-kubernetes.sh` | — | Kubespray Kubernetes deployment |
| 06 | `scripts/06-load-balancers.sh` | — | HAProxy + Nginx + Keepalived edge LB |
| 07 | `scripts/07-platform-services.sh` | — | ArgoCD, cert-manager, monitoring |
| 08 | `scripts/08-validation.sh` | — | End-to-end validation |

## Prerequisites

Before running the deployer:

1. **Python 3** with `pyyaml` and `jinja2`
2. **Ansible** (for phases that use playbooks)
3. **Terraform** (for VM-based hypervisors)
4. **SSH key** (Ed25519, no passphrase) for node access
5. **Network access** to all target nodes (SSH port 22)

Check everything with:

```bash
python3 scripts/00-preflight.sh config/cluster.yaml
```

## Step 1: Create your cluster config

Copy the example config and edit for your environment:

```bash
cp config/cluster.yaml config/my-cluster.yaml
# Edit config/my-cluster.yaml — set hypervisor, node counts, IPs, etc.
```

### Key config values

| Key | Description | Example |
|-----|-------------|---------|
| `cluster.name` | Cluster name | `prod` |
| `cluster.domain` | Internal DNS domain | `internal` |
| `cluster.ssh_user` | SSH user for nodes | `ansible` |
| `cluster.ssh_key` | Path to SSH private key | `~/.ssh/id_ed25519` |
| `cluster.vault_addr` | HashiCorp Vault address | `https://vault.internal:8200` |
| `hypervisor` | Target platform | `vsphere`, `libvirt`, `proxmox`, `openstack` |
| `nodes.control_plane.count` | Number of control-plane nodes | `3` |
| `nodes.workers.count` | Number of worker nodes | `5` |
| `components.sds` | Storage platform | `ceph` |
| `components.ingress` | Ingress controller | `nginx-gateway-fabric` |
| `air_gapped` | Air-gapped deployment | `false` |

## Step 2: Generate Terraform vars and Ansible inventory (optional, for VM-based hypervisors)

If you are provisioning VMs via Terraform, use the CSV input method:

```bash
# Edit automation/terraform/vms.csv with your VM list
python3 scripts/terraform/csv-to-tfvars.py automation/terraform/vms.csv

# This generates:
#   automation/terraform/terraform.tfvars
#   automation/ansible/inventories/production/hosts.ini
```

Then provision VMs:

```bash
cd automation/terraform
terraform init
terraform apply -auto-approve
```

## Step 3: Run the deployment

### Full deployment (all phases)

```bash
./deploy.sh --config config/my-cluster.yaml --yes
```

### Run specific phases

```bash
# Run only phases 1-2 (platform prep + OS baseline)
./deploy.sh --config config/my-cluster.yaml --phase 1-2 --yes

# Run only validation
./deploy.sh --config config/my-cluster.yaml --verify
```

### Dry-run (see what would happen without executing)

```bash
./deploy.sh --config config/my-cluster.yaml --dry-run
```

## Step 4: Validate

After deployment, run validation:

```bash
./deploy.sh --config config/my-cluster.yaml --verify
```

Or run acceptance tests directly:

```bash
python3 tests/test_repo_tools.py
bash tests/acceptance/run.sh
```

## Customization

### Add a new phase

1. Create `scripts/NN-phase-name.sh` following the pattern of existing phase scripts
2. Add the phase to `scripts/deploy.sh` in the `PHASE_NAMES` array and the phase loop
3. Add documentation to this guide

### Customize an existing phase

Edit the phase script directly. Each script reads `config/cluster.yaml` via Python/YAML and
can be adapted to your environment.

### Add Ansible playbooks

Create `automation/ansible/playbooks/NN-name.yml` and call them from the corresponding phase script
using `ansible-playbook -i <inventory> <playbook>`.

## Files

| File | Purpose |
|------|---------|
| `config/cluster.yaml` | Single source of truth configuration |
| `scripts/deploy.sh` | Master orchestrator (8 phases) |
| `scripts/00-preflight.sh` | Pre-deployment validation |
| `scripts/01-platform-prep.sh` ... `08-validation.sh` | Phase scripts |
| `automation/ansible/playbooks/01-physical-prep.yml` | Ansible: physical host prep |
| `automation/ansible/playbooks/02-os-baseline.yml` | Ansible: OS baseline |
| `scripts/terraform/csv-to-tfvars.py` | CSV → Terraform vars + Ansible inventory |
| `automation/terraform/vms.csv` | Bulk VM input (CSV format) |

## Example: Minimal lab deployment

```yaml
# config/cluster.yaml
cluster:
  name: lab
  domain: local
  ssh_user: ansible
  ssh_key: ~/.ssh/id_ed25519
hypervisor: libvirt
nodes:
  control_plane:
    count: 1
    cpus: 4
    memory: 8192
    disk: 100
    ip_base: "192.168.122"
    ip_start: 10
  workers:
    count: 2
    cpus: 4
    memory: 8192
    disk: 100
    ip_base: "192.168.122"
    ip_start: 20
components:
  sds: none
  ingress: nginx-gateway-fabric
  gitops: argocd
  secrets: vault
air_gapped: false
```

Then:

```bash
./deploy.sh --config config/cluster.yaml --yes
```

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Pre-flight fails | Check SSH key, Python packages, tool availability |
| Phase fails | Check `.deploy/deploy-*.log` for full output |
| Re-run a phase | Delete `.deploy/.<phase-name>.done` marker |
| Ansible errors | Verify inventory file and SSH connectivity |
