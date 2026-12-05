# Deployment topology diagram

```mermaid
graph TD
    subgraph CP["Control Plane (3 nodes, stacked etcd)"]
        direction TB
        c1[k8s-cp-1<br/>API + etcd]
        c2[k8s-cp-2<br/>API + etcd]
        c3[k8s-cp-3<br/>API + etcd]
    end

    subgraph ETCD["etcd Raft Quorum (stacked on CP)"]
        direction TB
        e1[etcd member 1]
        e2[etcd member 2]
        e3[etcd member 3]
    end

    subgraph WK["Workers (3+) - Scheduler places pods across ALL"]
        direction TB
        w1[k8s-w-1]
        w2[k8s-w-2]
        w3[k8s-w-3]
    end

    subgraph GPU["GPU Workers"]
        direction TB
        g1[k8s-gpu-1]
    end

    %% Stacked etcd: each CP node runs etcd member
    c1 -.->|hosts| e1
    c2 -.->|hosts| e2
    c3 -.->|hosts| e3

    %% etcd Raft quorum (bidirectional)
    e1 <--->|Raft| e2
    e2 <--->|Raft| e3
    e3 <--->|Raft| e1

    %% Control plane API serves ALL workers (no 1:1 mapping)
    c1 -->|API| w1
    c1 -->|API| w2
    c1 -->|API| w3
    c2 -->|API| w1
    c2 -->|API| w2
    c2 -->|API| w3
    c3 -->|API| w1
    c3 -->|API| w2
    c3 -->|API| w3

    %% GPU workers also served by all CP nodes
    c1 -->|API| g1
    c2 -->|API| g1
    c3 -->|API| g1

    %% Worker-to-worker (pod networking, CNI)
    w1 <--->|CNI| w2
    w2 <--->|CNI| w3
    w3 <--->|CNI| w1
    g1 <--->|CNI| w1
```

## Purpose
Deployment topology showing 3-node control plane with stacked etcd (Raft quorum), workers (scheduler places pods across all), and optional GPU workers. Corrects: etcd as Raft not chain, CP→workers as full mesh not 1:1, stacked etcd hosting shown.

## Related
- [Overview (Architecture)](../../01-overview-and-architecture/1.1-project-introduction-and-goals.md)
- [Kubernetes (Architecture)](../../06-kubernetes-infrastructure/6.1-kubernetes-architecture.md)
