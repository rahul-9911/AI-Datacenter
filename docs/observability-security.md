# AI Observability & Security

Traditional infrastructure monitoring (CPU, RAM, HTTP 200/500) is not enough for an AI datacenter. Every inference call must be observable and governed at the **prompt, token, and user** level.

## 1. What We Track

### Per-Request & Per-User Metering (AI Observability)
- **Identity:** User ID, Team/Tenant, API Key ID.
- **Model & Route:** Requested model alias, actual backend (`local-gemma-4-e2b`, `aws-qwen4-35b`, or external API fallback).
- **Prompts & Completions:** Full trace (with optional PII masking/redaction), system prompt hash, parameters (`temperature`, `max_tokens`).
- **Token Accounting:** `prompt_tokens`, `completion_tokens`, `total_tokens`, cached prefix tokens, and estimated cost (`$/1M tokens`).
- **Inference Latency:** Time to First Token (**TTFT**), Inter-Token Latency (**ITL**), total duration, and cold-start/warm-up time.

### AI Security & Guardrails
- **Scoped API Keys:** A key issued for `model-a` with `10,000 TPM` cannot access `model-b` or exceed its budget.
- **Prompt Injection Detection:** Scan incoming prompts (e.g., via **LLM Guard** or Gateway callout) for jailbreaks, system-prompt extraction, and role-hijack patterns before reaching the GPU.
- **PII & Data Loss Prevention:** Detect/redact secrets, emails, or sensitive enterprise identifiers in prompts and responses.
- **Audit Trail:** Immutable log of blocked/flagged requests tied to user/API key.

### GPU & Engine Telemetry (Infra Layer)
- **NVIDIA DCGM Exporter:** GPU utilization, VRAM allocated vs. free, temperature, power draw, ECC errors.
- **vLLM / Engine Metrics:** KV-cache utilization %, running vs. waiting requests, prefix cache hit rate, prefill/decode queue depth.
