---
paths:
  - "src/readback/config.py"
  - "config*.yaml"
---

### Config (`config.py`)

- `LLMConfig{model}` (`llm:`) — the ONE HuggingFace ID: mlx-lm for summary +
  title gen, mlx-vlm for image / book-scan OCR. ⚠ The separate `OcrConfig`
  (`ocr:` block) and the `vision_model` / `current_vision` wire fields were
  **removed** — one model does both. Old configs still load: `llm.vision_model`
  falls to pydantic's `extra="ignore"`, an `ocr:` block to `Config.load()`'s
  unknown-top-level-key drop. Neither is migrated; nothing reads them.
- `CsmTTSConfig{precision, speaker, temperature, top_k, max_audio_length_ms,
  ref_max_sec, batch_size, voices, lora_path}`. `batch_size` (**8**) is how many
  chunks ride one CSM frame loop — the main speed knob (see TTS section); 1
  restores the sequential path. The checkpoint (`senstella/csm-1b-mlx`) is
  fixed in the engine.
- `ReaderConfig{output_dir, default_mode, gap_sec, summary_max_chars,
  library_db, feeds, feed_picks, feed_ttl_sec}`. `feeds` is a list of
  `FeedSource{url, name?}`; a `field_validator(mode="before")` accepts bare URL
  strings too, so `feeds: ["https://…"]` is valid YAML. `feed_picks` (5) is how
  many picks the CLI shows and keys. `output_dir` + `library_db` default to a sibling
  `readback-audio-db/` folder next to the repo (`../readback-audio-db/audio` and
  `../readback-audio-db/library.db`) — audio + DB in one visible, back-up-able
  place, NOT a hidden `~/.readback` dir. ⚠ Defaults use **`../` relative
  notation** (no personal absolute path baked into the public repo).
- ⚠ **`config.yaml` is gitignored**; `config.example.yaml` is the checked-in
  template. `Config.load()` falls back to `config.example.yaml` when
  `config.yaml` is missing (a fresh clone, or a run before `scripts/setup.sh`) —
  bare defaults would silently drop the shipped clone voice, feeds, and reader
  paths. `setup.sh` step 3b copies example → `config.yaml` and NEVER overwrites
  an existing one. ⚠ Add a new key to BOTH files.
- `Config.load()` resolves clone `wav` paths + `lora_path` relative to the config
  dir, and resolves **`output_dir` + `library_db`** the same way then `.resolve()`s
  them to clean absolute paths (`~` expands; absolute paths as-is). The absolute
  `output_dir` is what the server stores in each row's `audio_path` and reports as
  `audio_dir` in `/api/config` + the WS `config` message (the CLI's same-machine
  playback shortcut — see CLI section).
