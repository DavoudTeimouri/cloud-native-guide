# Cloud-Native Guide

Production-oriented deployment and operations guide for on-premises and air-gapped cloud-native infrastructure. Follow the numbered sections in order — each section lists purpose, prerequisites, implementation, validation, and cross-references.

## The 5-second test

**What**: A pinned, ordered playbook for designing, deploying, operating, troubleshooting, scaling, upgrading, and maintaining a cloud-native stack on premises or air-gapped — Kubernetes via Kubespray, Ceph storage, HAProxy/Nginx external load balancers with Keepalived, Rancher/Argo CD management, Vault/Keycloak identity and secrets, Velero backup.

**Why**: Production on-prem stacks fail at the edges — day-2 restore, upgrades, ingress retirement, Helm EOL. This guide pins versions, orders the work, and validates each phase before the next starts.

**How**: Work through sections 01–11 in order. Do not start section N+1 until section N validation passes. All versions are pinned from the [shared version & compatibility matrix](docs/shared/matrices/version-matrix/index.md).

## Numbered sections

| Section | What it covers | Start here |
|---|---|---|
| **[Overview](docs/01-overview-and-architecture/index.md)** | Orientation: architecture, sizing, network matrix, air-gapped models, repositories/registries, components, technologies, standards, design principles | [docs/01-overview-and-architecture/index.md](docs/01-overview-and-architecture/index.md) |
| **[Platform Preparation](docs/02-components/index.md)** | Physical vs virtual, physical infrastructure prep (NIC teaming, RAID, BMC/IPMI), virtualization platform prep (vSphere, KVM/Proxmox, oVirt, OpenStack), OS by role | [docs/02-components/index.md](docs/02-components/index.md) |
| **[Server Preparation](docs/02-components/2.5-os-prep-by-role.md)** | Operating systems, OS preparation by role, operation server architecture, required tools, network access matrix, operational workflows | [docs/02-components/2.5-os-prep-by-role.md](docs/02-components/2.5-os-prep-by-role.md) |
| **[Installation & Configuration](docs/03-repository-registry/index.md)** | Repository & registry management, software-defined storage (SDS), Kubernetes, external load balancers | [docs/03-repository-registry/index.md](docs/03-repository-registry/index.md) |
| **[Troubleshooting & Diagnostics](docs/08-troubleshooting-and-diagnostics/index.md)** | Symptom-driven runbooks by component and failure category, incident response runbook | [docs/08-troubleshooting-and-diagnostics/index.md](docs/08-troubleshooting-and-diagnostics/index.md) |
| **[Scaling & Expansion](docs/09-scaling-and-expansion/index.md)** | Adding physical servers & VMs, expanding K8s clusters, adding app clusters, expanding worker/GPU pools, expanding Ceph & storage | [docs/09-scaling-and-expansion/index.md](docs/09-scaling-and-expansion/index.md) |
| **[Upgrade & Lifecycle Management](docs/10-upgrade-and-lifecycle-management/index.md)** | OS/firmware/hypervisor, K8s & Kubespray, CNI/CSI/add-ons/Argo CD, Ceph/Rook/storage, LB/GitLab/Nexus/Harbor, monitoring | [docs/10-upgrade-and-lifecycle-management/index.md](docs/10-upgrade-and-lifecycle-management/index.md) |
| **[Maintenance & Operations](docs/11-maintenance-and-operations/index.md)** | Daily/weekly/monthly ops, quarterly capacity review, security patching, backup verification, storage health, monitoring review, DR exercise | [docs/11-maintenance-and-operations/index.md](docs/11-maintenance-and-operations/index.md) |
| **[Shared](docs/shared/index.md)** | Network matrix, version & compatibility matrix, templates, diagrams — referenced by all sections | [docs/shared/index.md](docs/shared/index.md) |

## Scope

| Domain | Stack |
|---|---|
| OS | Oracle Linux 9, Ubuntu Server 24.04 LTS |
| Orchestration | Kubernetes via Kubespray (Ansible) |
| Storage | Ceph (cephadm on dedicated hosts, Rook-Ceph in-cluster) |
| Management | Rancher Management Cluster + independent Application Clusters |
| Traffic | MetalLB (L4, in-cluster) + external active/active edge (HAProxy/Nginx + Keepalived on Docker Compose) + F5 NGINX Ingress Controller / NGINX Gateway Fabric / Envoy Gateway (L7) + Gateway API + Cilium |
| GitOps | Argo CD, GitLab CI |
| Identity | Keycloak as broker, OIDC/LDAP federation for Rancher, Harbor, GitLab, Argo CD, Vault, Kubernetes API. **No host-level AD join** |
| Secrets | **HashiCorp Vault** (Community, BSL 1.1), cert-manager, External Secrets. OpenBao is the documented fallback |
| Observability | Prometheus/Grafana/Alertmanager/Thanos, Loki/Fluent Bit |
| Security | Pod Security Standards, OPA Gatekeeper, Kyverno, Falco, Trivy, Cosign, Syft |
| AI | NVIDIA H100/H200 workers, MIG, vLLM, DCGM |

## Current state

| Item | Value |
|---|---|
| Markdown files | 554 (`docs/`) + 5 (root: README.md, USER.md, MEMORY.md, PLAN-future.md, CONTRIBUTING.md) |
| ADRs | 31 (`docs/decisions/ADR-0001` .. `ADR-0031`) |
| Repository self-check | `tests/test_repo_tools.py` — all checks passing |
| Acceptance tests | `tests/acceptance/run.sh` — 9 repo validation tests (86 canonical test IDs documented in requirements/, none pre-marked as passed) |

## Key platform decisions

The decisions that shape everything else. Full reasoning in the ADR, referenced by number.

| Decision | Outcome | ADR |
|---|---|---|
| Kubespray release support | Multiple releases supported in parallel, each with its own checkout, venv, inventory and mirrored artifacts | ADR-0026 |
| Ingress controllers | Bounded portfolio of at most three deployed, each with a five-stage lifecycle and dated deprecation schedule | ADR-0027 |
| L7 ingress | F5 NGINX Ingress Controller + NGINX Gateway Fabric + Envoy Gateway. Community `kubernetes/ingress-nginx` is **retired** | ADR-0007 |
| Secrets | **HashiCorp Vault**, Community edition, on dedicated hosts outside every cluster. OpenBao only if legal rejects the BSL | ADR-0016, ADR-0025 |
| Kubernetes topology | 3 control-plane nodes with stacked etcd | ADR-0002, ADR-0003 |
| CNI | Cilium, kube-proxy-free, with Hubble | ADR-0006 |
| Container runtime | containerd under Kubespray | ADR-0005 |
| Service mesh | **None at v1.** Adopt only when threshold in `docs/service-mesh/evaluation.md` is met | ADR-0009 |
| GPU sharing | MIG for production multi-tenancy, time-slicing for development only | ADR-0022 |
| LLM serving | vLLM primary, llama.cpp for small or quantized models | ADR-0023 |
| External load balancer | Tiered active/active edge: HAProxy (L4) and Nginx (L7, TLS) on host network via Docker Compose, Keepalived with unicast peers | ADR-0028, ADR-0004 |
| Artifact distribution | Harbor for images and OCI charts, Nexus for packages, GitLab for source, Ceph RGW for model weights | ADR-0024 |

## Cross-references kept inside the documents

- Ports / flows: [`docs/shared/network-matrix/index.md`](docs/shared/network-matrix/index.md)
- Versions: [`docs/shared/matrices/version-matrix/index.md`](docs/shared/matrices/version-matrix/index.md)
- No host AD join: [`docs/decisions/ADR-0015-identity-integration-layer.md`](docs/decisions/ADR-0015-identity-integration-layer.md)
- Secrets: Vault, never in Git — `[REDACTED]`

## Repository map

```
docs/                    MkDocs source (docs_dir in mkdocs.yml)
01-overview-and-architecture/  Orientation, architecture, sizing, network matrix
02-components/           Platform Preparation: physical/virtual, infra prep, virtualization, OS by role
03-repository-registry/  Repository & registry management
04-operation-servers/    Operation servers, tools, GitLab CI/CD
05-load-balancers/       External load balancers (HAProxy/Nginx + Keepalived)
06-kubernetes-infrastructure/ Kubernetes via Kubespray, Rancher, Argo CD
07-software-defined-storage/ SDS: Ceph, Rook-Ceph, alternatives
08-troubleshooting-and-diagnostics/ Symptom-driven runbooks, incident response
09-scaling-and-expansion/ Adding servers, expanding K8s, Ceph, storage
10-upgrade-and-lifecycle-management/ Upgrades for every component
11-maintenance-and-operations/ Daily/weekly/monthly ops, patching, DR
shared/                  Network matrix, version matrix, templates, diagrams
USER.md                   communication and work style contract
MEMORY.md                 fact-store contract: facts live in memory + skills, not here
docs/decisions/           ADR-0001 .. ADR-0031
automation/              ansible/ awx/ gitlab-ci/
kubespray/               deployment guide, multi-version support
kubernetes/              CNI, CSI, Ingress, Add-ons, Security
storage/                 Ceph, Rook-Ceph, alternatives
management-cluster/      rancher/ argocd/ keycloak/ platform-services/
identity/                application-level directory integration (no host join)
addons/                  cert-manager, metrics-server, VPA, descheduler, external-dns
secrets-management/      vault/ architecture, PKI, recovery
gpu-ai/                  GPU architecture, workers, drivers, sharing, inference
monitoring/ logging/ security/ service-mesh/
offline-artifacts/       artifact matrix, offline architecture, staging
lifecycle/               upgrades/ backup/ disaster-recovery/
troubleshooting/          symptom-driven runbooks
scripts/                 version-refresh helpers, Kubespray matrix extractors, ADR generator
tests/                   repository self-check, acceptance tests
manifests/               external-lb/ (Compose, Nginx, HAProxy, Keepalived)
```

## Status legend

| Mark | Meaning |
|---|---|
| VERIFIED | checked against the official source on the recorded date |
| UNVERIFIED | value not yet confirmed; the verification procedure is recorded |
| PROVISIONAL | chosen default pending review; safe to change before build |

## Working rules

1. No version, image tag, URL, port, or compatibility claim enters this repo without a source URL and a check date.
2. Facts that cannot be verified are labelled UNVERIFIED with the verification procedure. Never silently assumed.
3. Sensitive values never enter this repo. Sanitized examples and secret identifiers only.
4. Every command states its execution context.
5. Destructive or production-impacting actions require explicit authorization before execution.
6. A test is PASSED only when it has been executed and the evidence is stored. Nothing in this repo is pre-marked as passed.
7. One writer per object: Ansible owns OS and node state, Kubespray owns the cluster lifecycle, Argo CD owns declared Kubernetes state, Vault owns secret values.

## Build and validation

```bash
# Regenerate the guide site data
python3 scripts/build_site.py

# Validate catalog (missing docs, bad placeholders, stale data)
python3 scripts/validate_catalog.py

# Self-check the repository (offline)
python3 tests/test_repo_tools.py
python3 scripts/check_links.py

# Preview the site locally
python3 -m http.server 8080 --directory site   # http://localhost:8080
```

## Acceptance gate

```bash
python3 tests/acceptance/run.sh
```

## Implementation phases

Dependency-aware plan with acceptance criteria per phase: `docs/requirements/implementation-roadmap.md`.
