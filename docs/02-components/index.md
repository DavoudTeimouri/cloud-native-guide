# Installation & Configuration — Platform Preparation

Preparation and configuration of every infrastructure component before deploying the Cloud-Native stack. This section is about readying the hardware, OS, and per-role node configuration — it does not deploy Kubernetes itself (see [Kubernetes](../06-kubernetes-infrastructure/)).

## Purpose

Document how to prepare each type of infrastructure node (OS, physical/virtual, storage, load balancer, registry, GitLab, operation servers) so they are ready to receive the Cloud-Native stack.

## Subsections

| Subsection | Covers |
| --- | --- |
| [Operating Systems](2.1-operating-systems.md) | Oracle Linux, RHEL, Rocky, Alma, Ubuntu, Debian, SLES, Windows Server; support status, install, offline, hardening, network, DNS/NTP, storage, firewall, packages, kernel, updates, automation |
| [Physical vs Virtual Machines](2.2-physical-vs-vm.md) | Bare-metal vs VM vs hybrid; advantages, disadvantages, operational implications, performance, failure-domain implications |
| [Physical Infrastructure Preparation](2.3-physical-infra-prep.md) | Server hardware, CPU/memory, BIOS/UEFI, firmware, RAID/HBA, disk controller, NIC, multipathing, BMC/remote mgmt, compatibility, Secure Boot, NUMA, power, monitoring |
| [Virtualization Platform Preparation](2.4-virtualization-prep.md) | VMware vSphere/ESXi, KVM/Proxmox VE, oVirt/RHEV, OpenStack; install, networking, storage integration, HA, VM sizing, passthrough, backup, CSV bulk VM creation |
| [OS Preparation by Role](2.5-os-prep-by-role.md) | Common baseline for all Linux roles plus role-specific additions: control plane, worker, storage, load balancer, registry manager, GitLab, automation, monitoring nodes |

## Cross-references

- Installation & Configuration consumes the [shared network matrix](../shared/network-matrix/) for port/firewall requirements.
- See [Repository and Registry Management](../03-repository-registry/) for the software-distribution architecture these components consume.
- See [Load Balancers](../05-load-balancers/) for LB node preparation detail.
