# Cloud-Native Stack Implementation Guide (English)

Welcome to the Cloud-Native Stack Implementation Guide — a practical, production-oriented, bilingual guide for deploying and operating a cloud-native platform on-premises and in air-gapped environments.

## Quick Start

| Role | Start Here |
|---|---|
| Platform Architect | [Reference Architecture](../01-overview-and-architecture/1.2-reference-architectures.md) |
| DevOps Engineer | [Implementation Roadmap](../requirements/implementation-roadmap.md) |
| Security Engineer | [Security Standards](../requirements/platform-standards.md) |
| Storage Engineer | [Ceph Deployment](../07-software-defined-storage/7.4-independent-ceph.md) |
| Kubernetes Engineer | [Kubespray Deployment](../06-kubernetes-infrastructure/6.2-deployment-methods.md) |

## Numbered Sections

Work through sections 01–11 in order. Do not start section N+1 until section N validation passes. All versions are pinned from the [shared version & compatibility matrix](../shared/matrices/version-matrix/index.md).

| Section | What it covers | Start here |
|---|---|---|
| **[Overview](../01-overview-and-architecture/index.md)** | Orientation: architecture, sizing, network matrix, air-gapped models, repositories/registries, components, technologies, standards, design principles | [01-overview-and-architecture/index.md](../01-overview-and-architecture/index.md) |
| **[Platform Preparation](../02-components/index.md)** | Physical vs virtual, physical infrastructure prep (NIC teaming, RAID, BMC/IPMI), virtualization platform prep (vSphere, KVM/Proxmox, oVirt, OpenStack), OS by role | [02-components/index.md](../02-components/index.md) |
| **[Server Preparation](../02-components/2.5-os-prep-by-role.md)** | Operating systems, OS preparation by role, operation server architecture, required tools, network access matrix, operational workflows | [02-components/2.5-os-prep-by-role.md](../02-components/2.5-os-prep-by-role.md) |
| **[Installation & Configuration](../03-repository-registry/index.md)** | Repository & registry management, software-defined storage (SDS), Kubernetes, external load balancers | [03-repository-registry/index.md](../03-repository-registry/index.md) |
| **[Troubleshooting & Diagnostics](../08-troubleshooting-and-diagnostics/index.md)** | Symptom-driven runbooks by component and failure category, incident response runbook | [08-troubleshooting-and-diagnostics/index.md](../08-troubleshooting-and-diagnostics/index.md) |
| **[Scaling & Expansion](../09-scaling-and-expansion/index.md)** | Adding physical servers & VMs, expanding K8s clusters, adding app clusters, expanding worker/GPU pools, expanding Ceph & storage | [09-scaling-and-expansion/index.md](../09-scaling-and-expansion/index.md) |
| **[Upgrade & Lifecycle Management](../10-upgrade-and-lifecycle-management/index.md)** | OS/firmware/hypervisor, K8s & Kubespray, CNI/CSI/add-ons/Argo CD, Ceph/Rook/storage, LB/GitLab/Nexus/Harbor, monitoring | [10-upgrade-and-lifecycle-management/index.md](../10-upgrade-and-lifecycle-management/index.md) |
| **[Maintenance & Operations](../11-maintenance-and-operations/index.md)** | Daily/weekly/monthly ops, quarterly capacity review, security patching, backup verification, storage health, monitoring review, DR exercise | [11-maintenance-and-operations/index.md](../11-maintenance-and-operations/index.md) |

## Shared Catalogs (referenced by all sections)

- [Shared network matrix](../shared/network-matrix/index.md) — authoritative communication matrix and port requirements
- [Shared version & compatibility matrix](../shared/matrices/version-matrix/index.md) — pinned versions with source URLs and check dates
- [Shared templates](../shared/templates/index.md) — reusable deployment, validation, troubleshooting, upgrade, maintenance templates
- [Shared diagrams](../shared/diagrams/index.md) — Mermaid architecture diagrams

## Bilingual Documentation

| Language | Location |
|---|---|
| English | `docs/en/` (this directory) |

## Quick Links

- [Component Guide Template](../requirements/component-guide-template.md)
- [Implementation Roadmap](../requirements/implementation-roadmap.md)
- [Version & Compatibility Matrix](../shared/matrices/version-matrix/index.md)
- [Platform Standards](../requirements/platform-standards.md)
- [Acceptance Criteria](../requirements/acceptance-criteria.md)
- [Validation Strategy](../requirements/validation-strategy.md)

## Status Legend

| Mark | Meaning |
|---|---|
| **VERIFIED** | Checked against official source on recorded date |
| **UNVERIFIED** | Not yet confirmed; verification procedure recorded |
| **PROVISIONAL** | Chosen default pending review; safe to change before build |

## Contributing

See [USER.md](../USER.md) for communication and work style conventions.
See [MEMORY.md](../MEMORY.md) for fact-store conventions.

## License

This guide is documentation-as-code. See repository LICENSE for terms.
