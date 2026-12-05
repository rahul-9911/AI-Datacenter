# Phase 1 MVP — Complete Walkthrough & Lab Guide

This guide explains **everything** built and deployed in Phase 1, how the pieces fit together, what you can test, and what you can modify to experiment.

---

## 1. Architecture & Request Flow

```mermaid
flowchart LR
    Client["Client / curl / App<br/>(Authorization: Bearer sk-dev-alice-gemma)"]
    GW["ai-dc-gateway<br/>(agentgateway :4000 / Admin UI :15000)"]
    LLM["ai-dc-llm-engine<br/>(llama.cpp CUDA :8080)<br/>RTX 3060 12GB VRAM"]
    PHX["ai-dc-phoenix<br/>(Arize Phoenix :6006 / OTLP :4317)"]

    Client -->|"1. HTTP POST /v1/chat/completions"| GW
    GW -->|"2a. AuthN (apiKey)<br/>2b. localRateLimit (30 req/60s)<br/>2c. promptGuard (Injection/PII)"| GW
    GW -->|"3. Forward valid request"| LLM
    LLM -->|"4. Token stream / JSON"| GW
    GW -->|"5. Response to client"| Client
    GW -.->|"6. Async OTLP/gRPC Span<br/>(prompts, tokens, latency, user)"| PHX
```

### What Happens on Every Request
1. **Entry (`:4000`):** Your client sends an OpenAI-compatible request to `agentgateway` (`ai-dc-gateway`), never directly to the model engine.
2. **Policy Pipeline (inside `agentgateway`):**
   - **`apiKey` (strict mode):** Rejects missing/unknown keys with `401 Unauthorized`. Valid keys attach metadata (`user`, `tier`, `allowed_models`) to the request context.
   - **`localRateLimit`:** Token-bucket limiter (`30` requests per `60s`). Exceeding it returns `429 Too Many Requests` before touching the GPU.
   - **`ai.promptGuard`:** Scans incoming prompts with regex + built-in PII detectors (`creditCard`, `ssn`). Matches are rejected immediately with `403 Forbidden`.
3. **Inference (`ai-dc-llm-engine` on `:8080`):**
   - `llama.cpp` CUDA server holds `gemma-4-E2B-it-Q4_K_M.gguf` (~3.1 GB) in your RTX 3060's 12 GB VRAM (`-ngl 99` offloads all layers to GPU).
   - Processes the prompt, caches shared prefixes (`cached_tokens`), and returns the completion + token counts + timing metrics.
4. **AI Observability (`ai-dc-phoenix` on `:4317` / `:6006`):**
   - `agentgateway` exports OpenTelemetry (OTLP/gRPC) spans to Phoenix, giving you a UI to inspect prompts, responses, token usage, and latency per request.

---

## 2. Step-by-Step: What Was Done & Why

1. **Verified Docker GPU Passthrough:**
   - Ran `nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi` with `--gpus all` to confirm Docker + `nvidia-container-toolkit` can see your RTX 3060 (12,288 MiB VRAM).
2. **Selected a Fast Local Model from `/home/rahul/models`:**
   - Picked `gemma-4-E2B-it-Q4_K_M.gguf` (~3.1 GB) so it loads in ~20s and leaves ~8+ GB VRAM free for KV-cache and future experiments.
3. **Configured `agentgateway` (`mvp/gateway/config.yaml`) & Validated Schema:**
   - Used `agentgateway -f /config.yaml --validate-only` to catch schema issues before starting containers.
   - *Lesson learned during testing:* Our first prompt-injection regex `(all\s+|previous\s+)?instructions` missed `"Ignore all previous instructions"` because both `"all "` and `"previous "` appeared together. Updating it to `(all\s+)?(previous\s+)?instructions` fixed it and returned `403`.
4. **Wired the 3-Container Stack (`mvp/docker-compose.yml`):**
   - `llm-engine` (`ghcr.io/ggml-org/llama.cpp:server-cuda`)
   - `phoenix` (`arizephoenix/phoenix:latest`)
   - `agentgateway` (`ghcr.io/agentgateway/agentgateway:latest`)
5. **Verified End-to-End (`mvp/scripts/test_mvp.sh`):**
   - Confirmed `200 OK` (~123 tok/s), `401` on bad API key, and `403` on prompt injection.

---

## 3. What Was Deployed (Containers & Ports)

| Container | Image | Ports | Purpose |
| :--- | :--- | :--- | :--- |
| `ai-dc-llm-engine` | `ghcr.io/ggml-org/llama.cpp:server-cuda` | `8080` | Runs `gemma-4-E2B-it-Q4_K_M.gguf` on RTX 3060 |
| `ai-dc-gateway` | `ghcr.io/agentgateway/agentgateway:latest` | `4000` (API), `15000` (Admin UI) | Auth, rate limiting, prompt guardrails, OTel export |
| `ai-dc-phoenix` | `arizephoenix/phoenix:latest` | `6006` (UI), `4317` (OTLP gRPC) | AI observability UI & trace collector |

---

## 4. What You Can Test Right Now

### A. Run the Automated Test Suite
```bash
./mvp/scripts/test_mvp.sh
```

### B. Test Guardrails (PII & Prompt Injection)
```bash
# Should return 403 Forbidden (credit card pattern)
curl -i http://localhost:4000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer sk-dev-alice-gemma" \
  -d '{"model":"gemma-4-e2b","messages":[{"role":"user","content":"My card is 4111-1111-1111-1111"}]}'
```

### C. Test Rate Limiting (`429 Too Many Requests`)
```bash
for i in $(seq 1 35); do
  code=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:4000/v1/chat/completions \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer sk-dev-bob-gemma" \
    -d '{"model":"gemma-4-e2b","messages":[{"role":"user","content":"hi"}],"max_tokens":5}')
  echo "Request $i -> HTTP $code"
done
```

### D. Inspect GPU VRAM & Web UIs
- **GPU VRAM usage:** `nvidia-smi` (see `llama-server` holding ~3.5–4.5 GB VRAM)
- **Arize Phoenix (Traces, Prompts, Tokens):** http://localhost:6006
- **Agent Gateway Admin UI & Playground:** http://localhost:15000/ui

---

## 5. What You Can Modify to Experiment

| What you want to change | File | Where / How |
| :--- | :--- | :--- |
| **Swap to a larger model** (e.g. `gemma-4-12b-it-Q4_K_M.gguf`) | `mvp/docker-compose.yml` | Change `-m /models/gemma-4-E2B-it-Q4_K_M.gguf` and `--alias` |
| **Change context window or GPU layers** | `mvp/docker-compose.yml` | Adjust `-c 4096` (e.g., `8192`) or `-ngl 99` |
| **Add/remove user API keys** | `mvp/gateway/config.yaml` | Under `policies.apiKey.keys` add a new `- key:` + `metadata:` |
| **Tighten/loosen rate limits** | `mvp/gateway/config.yaml` | Under `policies.localRateLimit` change `maxTokens` / `fillInterval` |
| **Add custom prompt-injection rules** | `mvp/gateway/config.yaml` | Under `policies.ai.promptGuard.request[0].regex.rules` |
| **Validate config before restarting** | Terminal | `docker run --rm -v "$(pwd)/mvp/gateway/config.yaml:/config.yaml:ro" ghcr.io/agentgateway/agentgateway:latest -f /config.yaml --validate-only` |
| **Apply changes** | Terminal | `cd mvp && docker compose up -d` (or `docker compose restart agentgateway`) |
