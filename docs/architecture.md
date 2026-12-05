# Platform Architecture

## 1. End-to-End Request Lifecycle

```text
User / App (with scoped API Key)
   │
   ▼
[ Agent Gateway ]
   ├── 1. AuthN / AuthZ: Validate API key -> resolve allowed models & TPM/RPM quota
   ├── 2. Guardrails: Prompt injection / PII / policy check
   ├── 3. Telemetry: Emit OpenTelemetry trace (user, key, model, prompt, tokens, latency)
   │
   ├──► (If external model) ──► Hosted API Provider (OpenAI / Anthropic / etc.)
   │
   └──► (If self-hosted model)
           │
           ▼
     [ Model Lifecycle / llm-d Control Plane ]
           ├── Is model loaded & warm?
           │     ├── YES ──► Prefix-cache-aware route to warm pod (vLLM / llama.cpp / Whisper)
           │     └── NO  ──► Scale 0 -> 1 (KEDA/KServe)
           │                   ├── AWS: Karpenter provisions right-sized GPU node
           │                   ├── Pull weights from Artifact Store (S3 / ECR / local PVC)
           │                   └── Load into VRAM, pass readiness probe, serve request
           ▼
     Response streamed back ──► Token usage metered & logged to AI Observability
```

## 2. Model-Agnostic Serving Strategy

Enterprise workloads need different model classes, not just large LLMs:
- **Large LLMs (Qwen 4 35B+, DeepSeek):** `vLLM` on multi-GPU or high-VRAM cloud nodes (`g5`/`g6`/`p4d`/`p5`), orchestrated by `llm-d`.
- **Small / Fast LLMs (Gemma 4 E2B / 12B):** `vLLM` or `llama.cpp` server on single consumer/edge GPUs (e.g., RTX 3060 12 GB).
- **Audio / Speech (Whisper) & Small Task Models (Embeddings, Rerankers, Classifiers):** Lightweight dedicated containers behind the same **Agent Gateway** so consumers use one unified API surface, auth model, and observability pipeline.

## 3. On-Demand Model Loading (Local vs. AWS)

- **Local Lab (12 GB VRAM):** VRAM is constrained, so idle model runners scale to zero or swap models cleanly via a single model-router/lifecycle hook.
- **AWS EKS:**
  - `KEDA` (or Gateway queue metrics) watches pending inference requests per model.
  - Scaling a Deployment from `0 -> 1` creates a Pending pod with `nodeSelector` / `resources.limits["nvidia.com/gpu"]`.
  - `Karpenter` provisions the matching GPU EC2 instance, pulls the container from **ECR** and model weights from **S3 / Mountpoint for S3**, warms up the engine, and **llm-d** starts routing traffic.
