# Kubernetes Manifests (`k8s/`)

- `base/` — Phase 2 core stack on `k3s`: `llm-engine` (`nvidia.com/gpu: 1`), `agentgateway`, and `phoenix`.
- `observability/` — `dcgm-exporter` DaemonSet + `prometheus-values.yaml` for `kube-prometheus-stack` (Prometheus + Grafana).
- `guardrails/` — Phase 3 dedicated guardrail / policy services.

See [Phase 2 — Local Kubernetes Guide](../docs/phase-2-k8s-guide.md) for architecture, deployment steps, and dashboards.
