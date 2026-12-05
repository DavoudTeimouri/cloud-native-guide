# Reference architecture diagram

```mermaid
graph TD
    subgraph External["External / DMZ"]
        EXT_LB[(External LB VIP)]
        DNS[DNS Resolution]
    end

    subgraph Edge["Edge / Ingress Layer"]
        VIP[Keepalived/MetalLB VIP]
        ING[Ingress Controller<br/>NGINX / Traefik]
        TLS[TLS Termination]
    end

    subgraph Mgmt["Management Cluster"]
        subgraph CP["Control Plane (3, stacked etcd)"]
            CP1[etcd + API]
            CP2[etcd + API]
            CP3[etcd + API]
        end
        subgraph MW["Infra Workers"]
            RAN[Rancher]
            ARGO[Argo CD]
            KC[Keycloak]
            VAULT[Vault Agent Injector<br/>(via K8s API)]
            PROM[Prometheus/Grafana]
        end
    end

    subgraph App["Application Cluster(s)"]
        subgraph ACP["Control Plane (3, stacked etcd)"]
            ACP1[etcd + API]
            ACP2[etcd + API]
            ACP3[etcd + API]
        end
        subgraph AW["Workers"]
            GEN[General workers]
            GPU[GPU workers]
            STO[Storage-facing workers]
        end
        subgraph CSI["Storage Access Layer"]
            CSI_RBD[CSI RBD Driver]
            CSI_RGW[CSI RGW/S3 Driver]
        end
    end

    subgraph Storage["Ceph Storage Cluster"]
        MON[Ceph MON x3]
        MGR[Ceph MGR]
        OSD[OSD Pool]
        RGW[RGW S3 Gateway]
    end

    subgraph Repos["Repositories / Registries"]
        HAR[Harbor]
        NEX[Nexus]
        GIT[GitLab]
    end

    %% External → Edge
    EXT_LB -->|L4| VIP
    DNS --> EXT_LB
    VIP -->|L7| ING
    ING --> TLS

    %% Edge → Management Cluster
    TLS -->|HTTPS| CP1
    TLS -->|HTTPS| RAN
    TLS -->|HTTPS| ARGO

    %% Management Cluster Internal
    CP1 --> CP2
    CP2 --> CP3
    CP3 --> CP1
    RAN --> ARGO
    ARGO -->|GitOps| AW
    VAULT -.->|K8s Auth / CSI| AW
    PROM -.->|Scrapes| MW
    PROM -.->|Scrapes| AW

    %% Application Cluster Internal
    ACP1 --> ACP2
    ACP2 --> ACP3
    ACP3 --> ACP1
    AW --> CSI_RBD
    AW --> CSI_RGW
    STO --> CSI_RBD
    STO --> CSI_RGW

    %% CSI → Ceph
    CSI_RBD -->|RBD| MON
    CSI_RGW -->|S3| RGW
    MON --> MGR
    MGR --> OSD
    RGW --> OSD

    %% Repositories
    HAR -->|Images| AW
    NEX -->|Packages| AW
    GIT -->|Source/Charts| ARGO
```

## Purpose
Reference architecture showing layers: external LB, DNS, VIP/Keepalived/MetalLB, Ingress, TLS termination, management cluster (control plane + infra workers), application clusters (control plane + workers + CSI), Ceph storage (MON/MGR/OSD/RGW), and repositories/registries.

## Related
- [Overview (Architecture)](../../01-overview-and-architecture/1.1-project-introduction-and-goals.md)
- [Shared ADRs (ADR-0002, ADR-0006, ADR-0007, ADR-0010)](../../shared/decision-records/index.md)
