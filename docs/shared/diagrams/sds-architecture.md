# SDS Architecture Diagram

## Purpose and scope
Software-Defined Storage architecture showing the complete storage stack: clients (Kubernetes CSI, applications), access protocols (RBD/CephFS/RGW), storage daemons (MON/MGR/OSD/MDS/RGW), failure domains (rack/host/node/OSD/PG), CRUSH rules, and network separation (cluster vs public networks).

**Figure 11:** SDS architecture — clients access storage via CSI/RBD/CephFS/RGW; Ceph daemons (MON/MGR/OSD/MDS/RGW) replicate across failure domains using CRUSH rules; cluster and public networks are separated.

```mermaid
graph TD
    subgraph Clients["Clients & Access"]
        K8s[Kubernetes CSI / RBD / CephFS]
        APP[Applications]
        S3[S3 / Swift Clients]
    end

    subgraph Access["Access Layer"]
        CSI[CSI Provisioner / Attacher]
        RGW[RGW S3 Gateway]
    end

    subgraph MON["Monitor Layer (Quorum)"]
        MON1[MON 1]
        MON2[MON 2]
        MON3[MON 3]
    end

    subgraph MGR["Manager Layer"]
        MGR1[MGR]
        MGR2[Standby MGR]
    end

    subgraph OSD["OSD Layer (Data)"]
        OSD1[OSD 1]
        OSD2[OSD 2]
        OSD3[OSD 3]
    end

    subgraph MDS["Metadata Server (CephFS)"]
        MDS1[MDS]
        MDS2[Standby MDS]
    end

    subgraph Network["Network Separation"]
        PUB[Public Network 10GbE+]
        CLU[Cluster Network 10GbE+]
    end

    subgraph Failure["Failure Domains (CRUSH)"]
        RACK[Rack 1]
        HOST[Host]
        NODE[Node]
        PG[Placement Group]
    end

    Clients --> CSI
    Clients --> RGW
    CSI --> RBD[RBD Block]
    CSI --> CFS[CephFS]
    RGW --> OBJ[Object Storage]
    CSI --> MON
    RGW --> MON
    MON --> MGR
    MGR --> OSD
    MGR --> MDS
    OSD --> PG
    PG --> NODE
    NODE --> HOST
    HOST --> RACK
    MON --> PUB
    OSD --> CLU
    MGR --> PUB
    MDS --> CLU

    style Clients fill:#4E79A7,stroke:#333,stroke-width:2px
    style Access fill:#F28E2B,stroke:#333,stroke-width:2px
    style MON fill:#59A14F,stroke:#333,stroke-width:2px
    style MGR fill:#B07AA1,stroke:#333,stroke-width:2px
    style OSD fill:#E15759,stroke:#333,stroke-width:2px
    style MDS fill:#76B7B2,stroke:#333,stroke-width:2px
    style Network fill:#EDC948,stroke:#333,stroke-width:2px
    style Failure fill:#A0A0A0,stroke:#333,stroke-width:1px
```

## Purpose
SDS architecture showing the complete storage stack from clients through access protocols, storage daemons, CRUSH rules, failure domains, and network separation.

## Related
- [SDS (Storage Platform Selection)](../../07-software-defined-storage/7.3-storage-platform-selection.md)
- [SDS (Independent Ceph Deployment)](../../07-software-defined-storage/7.4-independent-ceph.md)
- [Kubernetes (CSI and Storage Integration)](../../06-kubernetes-infrastructure/6.9-csi-and-storage-integration.md)
- [Shared network matrix](../../shared/network-matrix/index.md)
