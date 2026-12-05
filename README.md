# AI-Datacenter

An end-to-end, Terraform-first AI inference platform and engineering lab for hosting and serving open-weights models across **local GPU hardware**, **Kubernetes**, and **AWS cloud**.

Designed with a **model-agnostic, multi-tenant** architecture: whether an enterprise application needs a frontier-scale LLM (e.g., Qwen 4, DeepSeek), a fast edge/small LLM (e.g., Gemma 4 E2B), a speech model (Whisper), or lightweight task/embedding models, the platform handles **API key scoping, token quotas, dynamic model loading, routing, AI security guardrails, and prompt-level observability**.

---

## Core Architecture (5-Layer Stack)

1. **AI & Agent Gateway (`agentgateway`)**
   - Single entry point for users and applications.
   - Issues/enforces **scoped API keys** (per-user model allowlists, RPM/TPM token limits).
   - Routes traffic to **local/self-hosted models** or **external hosted APIs** (hybrid & failover).
   - Enforces request/response policies and emits OpenTelemetry traces.
2. **AI Security & Observability**
   - **AI Observability (Langfuse / Arize Phoenix + OpenTelemetry):** Tracks every API call, user/key, prompt, completion, input/output tokens, TTFT, ITL, and cost.
   - **Guardrails (LLM Guard / Gateway policies):** Prompt injection detection, PII redaction, and policy enforcement before requests reach inference engines.
   - **Infra Metrics (Prometheus + Grafana + NVIDIA DCGM):** GPU VRAM, utilization, temperature, KV-cache usage, and queue depth.
3. **Distributed Inference Control Plane (`llm-d`)**
   - Kubernetes Gateway API Inference Extension (`InferencePool`, Endpoint Picker).
   - **Prefix-cache-aware routing**, **Prefill/Decode (P/D) disaggregation**, and **KV-cache/queue-depth autoscaling**.
4. **Model-Agnostic Inference Engines**
   - **vLLM:** High-throughput LLM serving (PagedAttention, continuous batching, tensor parallelism).
   - **llama.cpp / specialized runtimes:** Lightweight GGUF serving, Whisper (ASR), embeddings, and small MB-scale task models.
   - **Cold-start / Lazy Loading:** Pulls weights from artifact storage on demand, loads & warms up the model, serves traffic, and scales to zero when idle.
5. **Compute, Storage & IaC (Terraform + Kubernetes)**
   - **Local Lab:** Docker / `k3s` / `kind` on local GPU + `/home/rahul/models`.
   - **AWS Production:** Terraform-provisioned VPC, **EKS + Karpenter** (dynamic GPU nodepools per model size), **ECR**, **S3 / FSx** model artifact storage, and IAM/IRSA.

---

## Repository Structure

```text
AI-Datacenter/
├── README.md                     # Project overview and roadmap
├── .gitignore
├── docs/
│   ├── architecture.md           # End-to-end request flow, lazy loading & AWS scaling
│   └── observability-security.md # Prompt tracing, token metering & injection guardrails
├── mvp/                          # Phase 1: Fast local MVP (Gemma 4 E2B + Gateway + AI Obs)
│   └── README.md
├── k8s/                          # Phase 2 & 3: Kubernetes manifests (vLLM, llm-d, gateway)
│   └── README.md
└── terraform/                    # Phase 4: Structured AWS IaC
    ├── README.md
    ├── environments/
    │   └── dev/
    │       └── main.tf
    └── modules/
        ├── network/
        ├── eks/
        ├── registry-storage/
        ├── ai-platform/
        └── ai-observability/
```

---

## Phased Roadmap

- **Phase 1 — Local MVP (RTX 3060 12 GB):** Serve a fast local model (`gemma-4-E2B-it-Q4_K_M.gguf`), put `agentgateway` in front with scoped API keys & token limits, and capture prompts/tokens/injection checks in AI observability.
- **Phase 2 — Local Kubernetes (`k3s`/`kind` + GPU):** Move the MVP to Kubernetes with GPU scheduling, Prometheus/Grafana/DCGM, and scale-to-zero / on-demand model loading.
- **Phase 3 — `llm-d` + Multi-Model Serving:** Add `llm-d` (`InferencePool`, prefix-cache routing) and support heterogeneous workloads (LLMs + Whisper + small models).
- **Phase 4 — AWS Cloud IaC (Terraform):** Provision VPC, EKS, Karpenter GPU nodepools, ECR, S3 model store, and full observability/guardrails so large models (Qwen 4, DeepSeek) spin up GPU nodes on demand.
