---
paths:
  - "src/readback/llm/**"
  - "src/readback/pipeline/summarize.py"
  - "tests/test_think_stripper.py"
---

### LLM (`llm/client.py`)

- The reader uses only **`oneshot(system, user, max_tokens=1024)`** — one
  non-streaming mlx-lm `generate`, `temperature=0.4`, `<think>` stripped.
- ⚠ **`enable_thinking=False` is passed to `apply_chat_template`** — this is the
  single biggest summary/audio speed lever. Qwen3/3.5 default to chain-of-thought
  and otherwise spend the WHOLE token budget on a visible "Thinking Process:"
  preamble (UNTAGGED, so `_ThinkStripper` can't catch it → it gets read aloud) and
  get truncated before the real answer. With it off a 215-word article summarizes
  in **~4 s / ~190 words** instead of **~76 s / ~2760 words**. The `/no_think`
  token is ignored by the MLX builds — only the template kwarg works. Wrapped in
  try/except so a model whose template rejects the kwarg still runs (any
  user-picked `/model`).
- ⚠ **`max_tokens=1024`** (was 4096) caps runaway generation — a spoken summary is
  ~190–250 words ≈ <600 tokens, so it's a safety bound, not a target. Belt to the
  `enable_thinking=False` suspenders.
- `_ThinkStripper` removes `<think>…</think>` across chunk boundaries. The
  streaming/tool-calling methods and the `tools/` module were removed in the
  v0.8.0 cleanup.
- `llm/models.py` (`GET /api/models` + the `read` message's `model` field):
  scans downloaded MLX models in the HuggingFace cache with a RAM-fit
  verdict (need ≈ size×1.2+1 GiB; good ≤50% / tight ≤75% of total RAM via
  `sysctl hw.memsize`) and recommends the largest good-fit model. ⚠
  **Vision-ONLY** checkpoints (`_VISION_MARKERS` — `VL`/`vision`/`vlm`) are
  filtered OUT: the listed model must drive Summary mode through mlx-lm, which a
  VL-only checkpoint can't. A dual-capable model (Qwen3.5) isn't matched by those
  markers, so it stays listed. A per-read `model` mutates `cfg.llm.model` in
  place (process-wide, like `swap_voice`; **not** written back to `config.yaml`)
  — the LLM client and the vision loader each detect the change and reload on
  next use (`oneshot()` / `_ocr_via_mlx`).
