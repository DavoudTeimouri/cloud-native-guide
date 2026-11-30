# External Load Balancers

Highly available external load balancing architectures: Active/Active preferred, HAProxy/NGINX/other enterprise solutions, Keepalived VIP management, native and container-based deployment.

## Purpose

Document external load balancing for the Cloud-Native stack, including deployment methods (native and Docker Compose), HA, health checks, TLS, and failover testing. Management-cluster and application-cluster load balancers are covered under Kubernetes.

## Subsections

| Subsection | Covers |
|---|---|
| [Architecture](5.1-architecture.md) | HA load balancing; Active/Active vs Active/Standby VIP; HAProxy, NGINX, Keepalived VIP management/failover |
| [Deployment Methods](5.4-deployment-methods.md) | Native and container-based deployment; Docker Compose preferred for container examples |
| [Configuration & Operations](5.5-configuration-operations.md) | HA config, health checks, TLS, backend config, timeouts, connection limits, observability, failover testing, backup, troubleshooting, upgrades |

## Cross-references

- LB nodes prepared in [OS Preparation by Role](../02-components/2.5-os-prep-by-role.md).
- Port/firewall requirements from [shared network matrix](../shared/network-matrix/).
- Management-cluster and application-cluster LBs under [Kubernetes](../06-kubernetes-infrastructure/).
