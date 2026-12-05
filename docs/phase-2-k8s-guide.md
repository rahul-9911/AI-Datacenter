# Phase 2 — Local Kubernetes (`k3s` + GPU + DCGM + Prometheus/Grafana)

This phase moves our AI-Datacenter stack from Docker Compose into a single-node **Kubernetes (`k3s`)** cluster with **NVIDIA GPU scheduling**, **DCGM hardware telemetry**, and **Prometheus + Grafana**.

---

## 1. Architecture on `k3s`

```mermaid
flowchart LR
    Client["Client / curl"] -->|"HTTP :4000"| GW["agentgateway Pod<br/>(ns: ai-datacenter)<br/>API Keys · Rate Limit · Guardrails"]
    GW -->|"/v1/chat/completions"| LLM["llm-engine Pod<br/>(runtimeClassName: nvidia)<br/>nvidia.com/gpu: 1 (RTX 3060)"]
    GW -.->|"OTLP/gRPC :4317"| PHX["phoenix Pod<br/>(ns: ai-datacenter)<br/>Prompt & Token Traces (:6006)"]

    DCGM["dcgm-exporter DaemonSet<br/>(GPU VRAM, Util, Temp :9400)"] -.->|"scrape"| PROM["Prometheus + Grafana<br/>(ns: monitoring :3000)"]
    LLM -.->|"/metrics :8080"| PROM
    GW -.->|"/metrics :15020"| PROM
```

---

## 2. What Was Installed & Deployed

### Cluster & GPU Plumbing
1. **`k3s` (`--disable traefik`)**: Lightweight Kubernetes (`v1.37.3+k3s1`) with built-in Traefik disabled so **Agent Gateway** owns edge routing.
2. **NVIDIA Device Plugin (`nvdp/nvidia-device-plugin`)**: Installed via Helm in `nvidia-device-plugin` namespace with `runtimeClassName=nvidia`. Node `threetowers` is labeled `nvidia.com/gpu.present=true` and advertises `nvidia.com/gpu: 1`.
3. **Kubernetes Manifests (`k8s/base/` & `k8s/observability/`):**
   - [namespace.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/base/namespace.yaml) — `ai-datacenter` namespace
   - [llm-engine.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/base/llm-engine.yaml) — `Deployment` (`nvidia.com/gpu: 1`, `Recreate` strategy so single-GPU swaps never deadlock) + `Service`
   - [phoenix.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/base/phoenix.yaml) — `PersistentVolumeClaim` (`5Gi` `local-path`) + `Deployment` + `LoadBalancer` `Service`
   - [agentgateway.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/base/agentgateway.yaml) — `ConfigMap` + `Deployment` + `LoadBalancer` `Service` (`:4000`, `:15000`)
   - [dcgm-exporter.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/observability/dcgm-exporter.yaml) — GPU hardware metrics DaemonSet (`:9400/metrics`)
   - [prometheus-values.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/observability/prometheus-values.yaml) — `kube-prometheus-stack` values (Prometheus scraping `ai-datacenter` pods + Grafana on `:3000`)

---

## 3. Useful Commands & Dashboards

Add this once to `~/.bashrc` so `kubectl` and `helm` always use your user kubeconfig:
```bash
export KUBECONFIG=~/.kube/config
```

### Check Cluster & Pods
```bash
kubectl get nodes -o custom-columns=NAME:.metadata.name,GPU:.status.allocatable."nvidia\.com/gpu"
kubectl get pods,svc -n ai-datacenter
kubectl get pods,svc -n monitoring
```

### Dashboards
- **Agent Gateway API:** `http://localhost:4000/v1/chat/completions`
- **Agent Gateway Admin UI:** `http://localhost:15000/ui`
- **Arize Phoenix (Prompts & Tokens):** `http://localhost:6006`
- **Grafana (GPU & Infra Metrics):** `http://localhost:3000` (user: `admin`, password: `admin`)

### Inspect DCGM GPU Metrics Directly
```bash
kubectl port-forward -n ai-datacenter svc/dcgm-exporter 9400:9400 &
curl -s http://localhost:9400/metrics | grep -E "DCGM_FI_DEV_GPU_UTIL|DCGM_FI_DEV_FB_USED|DCGM_FI_DEV_GPU_TEMP"
```

---

## 4. Real-World Troubleshooting Lessons (Solved in Phase 2)

1. **`PHOENIX_PORT` Collision in Kubernetes:**
   - Because our Service is named `phoenix`, Kubernetes injects `PHOENIX_PORT=tcp://<IP>:6006`, which crashes Phoenix (expects an integer).
   - **Fix:** Explicitly set `PHOENIX_PORT: "6006"` in [phoenix.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/base/phoenix.yaml).
2. **Ubuntu `ufw` Blocking `k3s` `Pod → ClusterIP` Traffic:**
   - With `ufw` active on Ubuntu 24.04, `Pod → Pod` worked but `Pod → ClusterIP` (`10.42.0.0/16 → 10.43.0.0/16`) was blocked.
   - **Fix:**
     ```bash
     sudo ufw allow in on cni0 from 10.42.0.0/16
     sudo ufw route allow in on cni0
     sudo ufw route allow out on cni0
     ```
3. **Kubernetes `ndots:5` + ISP Wildcard DNS:**
   - `llm-engine.ai-datacenter.svc.cluster.local` has 4 dots (`< ndots:5`) and no trailing dot, causing pods to append the host's ISP search domain first—which hit an ISP wildcard DNS (`185.38.109.x`).
   - **Fix:** Use same-namespace short names (`llm-engine:8080`, `phoenix:4317`) in [agentgateway.yaml](file:///home/rahul/projects/AI%20Datacenter/k8s/base/agentgateway.yaml).

---

## 5. Pause & Resume Overnight (Keep Cluster & Data Intact)

- **Pause (free GPU VRAM & CPU):**
  ```bash
  export KUBECONFIG=~/.kube/config
  kubectl scale deployment --all --replicas=0 -n ai-datacenter
  ```
- **Resume tomorrow:**
  ```bash
  export KUBECONFIG=~/.kube/config
  kubectl scale deployment --all --replicas=1 -n ai-datacenter
  kubectl wait --for=condition=ready pod -l app=llm-engine -n ai-datacenter --timeout=120s
  ./mvp/scripts/test_mvp.sh
  ```

