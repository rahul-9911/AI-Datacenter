# Kubernetes Manifests (`k8s/`)

Target layout for **Phase 2 (Local K8s)** and **Phase 3 (`llm-d` + Multi-Model)**:
- `base/` — `vLLM` deployments, `llama.cpp` / Whisper runners, `llm-d` (`InferencePool`, `InferenceModel`, EPP), and `agentgateway` (`GatewayClass`, `Gateway`, `HTTPRoute`, `TrafficPolicy`).
- `observability/` — Langfuse / Arize Phoenix, OpenTelemetry Collector, Prometheus, Grafana, and NVIDIA DCGM Exporter.
- `guardrails/` — Prompt-injection and PII scanning service integrated with the gateway.
