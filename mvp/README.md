# Phase 1: Local MVP (RTX 3060 12 GB)

## Goal
Run a fast, end-to-end local inference stack using existing local weights (`/home/rahul/models/gemma-4-E2B-it-Q4_K_M.gguf`) with:
1. **Inference Engine:** OpenAI-compatible server on the RTX 3060 (`llama.cpp` server / `vLLM`).
2. **Agent Gateway:** Scoped API keys (per-user model access + token/rate limits) + OpenTelemetry export.
3. **AI Observability & Guardrails:** Prompt/completion tracing, token usage per API key, latency (TTFT/ITL), and prompt-injection checks.

## Local Models Available (`/home/rahul/models`)
- `gemma-4-E2B-it-Q4_K_M.gguf` (~3.1 GB) — **MVP default** (fast load, low VRAM, plenty of KV-cache headroom)
- `gemma-4-12b-it-Q4_K_M.gguf` (~7.1 GB) — larger single-GPU test
- `Qwen3.8-27B-*`, `Qwen4-35B-A3B-*` — multi-GPU / AWS cloud targets (or CPU-offloaded experiments)

## Next Steps
- Verify `nvidia-container-toolkit` with Docker (`docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi`).
- Add `docker-compose.yml` + `gateway/` config + benchmark/test scripts.
