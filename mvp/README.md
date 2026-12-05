# Phase 1: Local MVP (RTX 3060 12 GB)

## What This Runs
1. **`llm-engine` (`llama.cpp` CUDA server):** Serves `/home/rahul/models/gemma-4-E2B-it-Q4_K_M.gguf` on your RTX 3060 (`:8080`).
2. **`agentgateway` (`:4000` API, `:15000` Admin UI):**
   - Strict API key auth (`sk-dev-alice-gemma`, `sk-dev-bob-gemma`) with user/tier metadata.
   - Local rate limiting (`30 req/min`).
   - Prompt Guardrails (`promptGuard` regex blocking prompt injections, credit cards, SSNs).
   - OpenTelemetry trace export to Arize Phoenix.
3. **`phoenix` (Arize Phoenix `:6006`):** AI Observability UI showing every request, prompt, completion, token count, latency, and trace.

## Quick Start

```bash
cd mvp
docker compose up -d
```

Wait ~15–20 seconds for `gemma-4-e2b` to load into VRAM, then run the end-to-end verification script:

```bash
./scripts/test_mvp.sh
```

## Dashboards
- **AI Observability (Prompts, Tokens, Latency):** http://localhost:6006
- **Agent Gateway Admin UI & Playground:** http://localhost:15000/ui

## Deep-Dive Guide
See [Phase 1 MVP — Complete Walkthrough & Lab Guide](../docs/phase-1-mvp-guide.md) for the architecture diagram, step-by-step breakdown, hands-on tests, and what you can modify.
