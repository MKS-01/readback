---
paths:
  - "src/readback/tts/**"
  - "src/readback/pipeline/speak.py"
  - "src/finetune/**"
  - "src/voice/**"
  - "tests/test_batch_synth.py"
  - "tests/test_voice_sample.py"
---

### TTS — CSM-1B (`tts/csm_engine.py`, `tts/synthesizer.py`)

- **Engine: `csm-mlx`** (`senstella/csm-1b-mlx`, `ckpt.safetensors`). float32 @
  24 kHz, cast to **bf16** by default (`cfg.precision`: `bf16`/`fp16`/`fp32`).
  bf16 is ~6% faster than fp32 with no audible quality loss at normal
  listening; switch to `fp32` for max fidelity if bf16 ever sounds off on a
  clone voice. `_make_sampler` caches per
  `(temperature, top_k)` to avoid recreation per chunk.
- **MLX single-thread:** `ThreadPoolExecutor(max_workers=1)` owns load + all
  synth. `_impl` methods run ON that thread and must never re-submit. Never call
  `mx` ops or the engine's `_impl` from another thread.
- **`_ref_for(voice)` — the voice selector**, cached per voice:
  1. `cfg.lora_path` set → returns **`[]`** (empty context); the fine-tuned voice
     lives in the adapter (per the csm-mlx FINETUNING preset).
  2. voice is a `cfg.voices` clone → builds the `Segment` from the **local clip +
     its `ref_text`**.
  3. otherwise → built-in reading prompt downloaded from `sesame/csm-1b`
     (`read_speech_a/b.wav` + hardcoded transcripts).
  `ref_max_sec` (None = full clip) trims the reference audio AND its transcript
  together — a mismatched (audio, text) pair garbles the voice.
- **LoRA** (`_load_impl`): when `cfg.lora_path` is set, `csm_mlx.load_adapters`
  is applied over the base weights after the dtype cast.
- **Voices**: `SUPPORTED_VOICES` = 2 built-ins (`conversational_a` ★ female,
  `conversational_b` male). `voices_for(cfg)` = built-ins + `cfg.voices` clones;
  used by both the engine and the server's picker.
  `swap_voice` validates against `voices_for`. `temperature` tunes **delivery**
  (lower = composed/measured, higher = livelier); **below ~0.55 with a short
  (<5 s) reference the clone destabilizes** (rambles/repeats). `set_temperature`
  (engine + Synthesizer) sets it per-read — `_make_sampler` reads `cfg.temperature`
  fresh each synth, so it takes effect on the next call with no reload (the server
  uses it to apply the reading tone; see Tones).
- **`synthesize_batch(items)` is the throughput path** — ⚠ the single biggest
  speed knob in the project. CSM emits one frame per 80 ms of audio and each frame
  is 1 backbone step + 31 *sequential* decoder steps on a 1B model (~400 tiny
  matmuls per audio-second), so it is **launch-latency bound, not compute bound**
  and the GPU idles at batch 1. Measured (ms/frame → audio per wall-second):
  1 → 51.6/1.55 · 2 → 80.5/1.99 · 4 → 82.1/3.90 · 8 → 84.8/**7.55** — 8x the work
  for 1.64x the time. `_synthesize_batch_impl` mirrors `csm_mlx.generation.generate`
  over the batch dim `generate_frame` already supports: prompts are
  `ref ++ text` tokens **left-padded** to the batch max, one
  `make_prompt_cache`, per-row EOS tracking, then `decode_audio` per
  row. ⚠ It therefore leans on csm-mlx internals — `speak.py` falls back to the
  sequential path if it raises. `_ref_tokens_for` caches the tokenized reference
  per voice (csm-mlx re-runs that Mimi encode, ~0.03 s, on every `generate`).
- ⚠ **The pads MUST be masked out of attention (`_pad_key_mask` /
  `_prefill_mask`) — this is what fixed the muffled voice.** `token_mask` only
  zeroes the pad *embeddings*; it does not stop real tokens from *attending* to
  those positions. A zero embedding stays exactly zero through every layer
  (RMSNorm(0)=0, no biases), so each pad is a key of 0 scoring q·0 = 0 — weight
  exp(0)=1 in every softmax denominator against a value of 0. The pads act as a
  bank of neutral sinks that dilute attention and flatten the output
  distribution; measured on a 236-frame prompt, codebook-0 top-1 probability fell
  0.193 → 0.049 at 8 pads (KL 0.72) and → 0.023 at 32 (KL 1.49). Flatter
  distribution → noisier acoustic tokens → the soft, MUFFLED read that parked
  this branch. With the mask, KL vs the unpadded prompt is ~0.0002 (bf16 noise),
  i.e. batching is again a pure throughput change. Because
  `LlamaModel.__call__` builds its own causal mask and accepts no mask argument,
  `_frame_impl` drives the backbone layer by layer — a masked twin of
  `generate_frame` (the decoder needs no mask: its per-frame inputs are 1-2
  positions and never padded). ⚠ `_prefill_mask` force-enables the **diagonal**:
  a pad query has no valid key at or before it, and a fully-masked softmax row
  returns NaN that would poison the batch through the next layer's K/V. A
  same-length batch skips the mask entirely and runs the original path.
  ⚠ **Don't raise `batch_size` much past 8**: the loop runs until EVERY row hits
  EOS, so one runaway row stalls the batch (16 measured RTF 0.17 and 0.37 on
  consecutive runs; 8 measured 0.23 twice).
- `_make_batch_sampler(temps)` — per-ROW sampling temperature, shape `(B, 1)`.
  Mirrors mlx_lm's chain (`apply_top_k` then `categorical_sampling`, both
  last-axis ops) so each chunk keeps its own `_expressive_temperature` inside a
  shared batch. Without it, batching would flatten delivery across the batch.
- One-chunk `synthesize` remains as the fallback path; offline reads get no
  benefit from token streaming, so the csm-mlx `stream_generate` path was removed.
- ⚠ **One engine per process.** `csm_mlx.generation` creates its `default_stream`
  at import time, bound to whichever thread imported it — the executor thread of
  the FIRST engine. A second `Synthesizer` in the same process gets a second
  executor and dies with "no Stream(gpu, 0) in current thread". Benchmarks that
  A/B two configs must fork a process per config.

### Voice cloning & fine-tuning

- **Clone-condition** (`tts.csm.voices`, `CsmVoicePrompt`): a local clip's timbre +
  tone are reproduced. Fields: `name`, `label`, `wav` (resolved relative to
  `config.yaml`), `ref_text` (the clip's **exact** transcript), `speaker`. The
  bundled config ships a sample `codeword` voice (default; `temperature` 0.7). Its
  active reference is `src/voice/voice_codeword.wav` — a 12 s clip CSM-bootstrapped
  (2026-06-16) from a one-off clone, so **no source audio is retained** and the
  `ref_text` exactly matches what's spoken (reliable conditioning). Committed past
  the gitignore.
- **The reusable procedure lives in `.claude/skills/csm-voice`** — clone, tune
  delivery, or LoRA fine-tune. Read it before any voice work.
- **LoRA fine-tune** pipeline in `src/finetune/` (`README.md`): `transcribe.py` →
  `csm-mlx finetune convert` → `csm-mlx finetune lora sft` → set `tts.csm.lora_path`.
  Tuned for M5/48 GB (batch 1 + grad-accum + checkpointing; full fine-tune is
  Mac-Studio-class RAM).
