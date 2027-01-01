# ReadBack — Project Context

An **offline article reader** for the Mac menu bar and the terminal. Paste a URL → fetch + extract the
article → optionally summarize it with a local LLM → synthesize the whole thing
with **CSM-1B** (Sesame, via `csm-mlx`) → play it in the terminal via `afplay`.
All on-device on Apple Silicon. No cloud, no API keys.

**Name:** written `ReadBack` where people read it; commands, paths, the package,
bundle ID and Swift targets stay `readback` / `Readback`.

**History:** this began as a real-time voice assistant (`local-tts`) and was
**pivoted to an article reader in v0.8.0**, then **renamed to `readback`**. The
entire live cascade — Parakeet STT, Smart-Turn, webrtcvad, mic capture, echo
gate, wake-word, personas, tools, Obsidian export — was removed. If you see those
referenced anywhere, it's stale: the current package is just
`llm/ pipeline/ tts/ server/`, and the server wires none of the
tools/persona/obsidian machinery (the `tools/` module and the streaming/
tool-calling LLM plumbing were removed in the v0.8.0 cleanup).

**See [ARCHITECTURE.md](docs/ARCHITECTURE.md)** for the system-level view (pipeline,
concurrency model, extension points). This file holds implementation notes,
gotchas, and exact knobs.

## Hardware

- Apple M5 Pro, 48 GB unified memory (primary target). No CUDA.
- **MLX/Metal (20-core GPU)** runs CSM-1B TTS + the LLM — text via mlx-lm, OCR via
  mlx-vlm on the SAME weights — all in-process.
- **MLX is not multi-thread safe** — its default GPU stream binds to the thread
  that first touches the device, so `CsmEngine` owns a single-thread executor and
  runs all model work on it (see TTS section).

## Stack

- **Extraction**: `trafilatura` (URL → clean article text) + a browser-UA urllib
  fallback for sites that 403 the default agent. Local images (`.png/.jpg/.heic/…`)
  → mlx-vlm OCR on `cfg.llm.model`. Folder or glob → multi-page
  mode: pages OCR'd in natural-filename order and stitched into one continuous
  Article (a scanned page is a page, not a chapter — no synthetic headers), then
  summarized/read like any article.
 - **LLM**: **mlx-lm** (in-process on MLX/Metal), default
  **`mlx-community/Qwen3.5-9B-4bit`** (chain-of-thought disabled via
  `enable_thinking=False`; `<think>` stripping as backup — see LLM section). Used
  by Summary mode (`LLMClient.oneshot`), title generation, **and image/book OCR**
  (via mlx-vlm — same HF id, separate loader). ⚠ There is **no separate OCR
  model**: Qwen3.5 is a VLM (`model_type: qwen3_5` + a `vision_config`, and
  mlx-vlm ships a `qwen3_5` handler), so the old `ocr:` block was a redundant
  ~5.6 GB download. A text-only `/model` pick disables image/book reads.
  `/model` can switch per-read; any downloaded MLX chat model works.
- **TTS**: **CSM-1B** (`senstella/csm-1b-mlx`, Sesame Conversational Speech Model)
  via **`csm-mlx`** on Metal, bf16, 24 kHz native. 2 built-in
  reading voices + clone-condition voices + optional LoRA fine-tuning. English-best.
- **Server**: FastAPI + WebSocket (`/ws`) for live reads, plus a small REST
  surface (config / models / read-library / feed). Server clients: the terminal
  CLI and the Mac menu bar app (both `/ws`). The Mac app reads the library from disk.
- **Terminal CLI**: Bun + TypeScript + Ink (React for CLIs) in `src/cli/`, a `/ws`
  client; `afplay` playback, macOS-only.

## Project Structure

```
readback/
├── pyproject.toml             # csm-mlx (git dep) + mlx-lm + mlx-vlm + trafilatura + fastapi
├── config.example.yaml        # the TEMPLATE that ships in git: llm / tts.csm / reader blocks
├── config.yaml                # ⚠ GITIGNORED — the user's own copy (setup.sh cp's the
│                              # example on first run and never overwrites it).
│                              # Config.load() falls back to config.example.yaml when
│                              # config.yaml is absent, so a fresh clone runs unchanged.
├── scripts/
│   └── setup.sh               # one-command first-time setup (the README "Getting started"
│   │                          # path): platform/Python check → .venv + pip install -e . →
│   │                          # CLI build (Bun) → optional MLX model download +
│   │                          # CSM-1B weight pre-warm. Idempotent; reads default model from
│   │                          # config.yaml. macOS/Apple-Silicon only.
├── README.md                  # user-facing (GitHub landing; stays at root)
├── tests/                     # pytest cases — PURE LOGIC only (no MLX/CSM/GPU): chunking,
│                              # silence-tidy, fade-out, extract scrub, library + cache, think-stripper,
│                              # tones, map-reduce batching, summary trim, batched-synth
│                              # drive loop (order/progress/cancel/retry/fallback),
│                              # feed parsing (RSS/Atom, autodiscovery, index scrape,
│                              # pick round-robin).
│                              # Config in pyproject.toml; runnable on Linux (requirements-ci.txt subset).
├── .github/workflows/
│   └── ci.yml                # runs the pytest suite on push + PR, Python 3.10 + 3.12 on Ubuntu;
│                              # installs requirements-ci.txt + pytest (NOT the package — csm-mlx/
│                              # mlx won't install on Linux). JUnit summary on PRs via test-summary/action.
├── docs/
│   ├── ARCHITECTURE.md        # system-level view
│   ├── SETUP.md               # end-to-end setup guide
│   ├── PLAN.md                # planning history (newest entry on top)
│   └── media/                 # poster.png + icon.png (README), CLI screenshots,
│                              # how-it-works.svg, wordmark.png (regen:
│                              # make_wordmark.py — keep in sync with Header.tsx)
│
└── src/
    ├── finetune/              # LoRA fine-tune pipeline (README + transcribe.py + data/)
    ├── voice/                 # reference clips for clone voices; *.wav gitignored
    │                          # (exception: committed voice_codeword.wav,
    │                          # the active codeword reference)
    ├── design-system/         # shared design system — canonical source for the Ghost palette.
    │   ├── tokens/            # colors.css, typography.css, spacing.css, motion.css, base.css
    │   │                      # The landing page (now in the
    │   │                      # mksbrew monorepo, deployed at mksbrew.dev/hacks/readback/ — no longer
    │   │                      # in this repo) inlines the same values. CLI mirrors via theme.ts
    │   │                      # (Ink, no CSS).
    │   ├── components/        # 9 React JSX specimen components (Badge, Button, PromptLine,
    │   │                      # SearchInput, SeekBar, WaveformPlayer, ReadCard, Wordmark,
    │   │                      # SectionHeader). Bundled into _ds_bundle.js.
    │   ├── ui_kits/           # 3 full-page recreations (terminal, dashboard, landing) that
    │   │                      # compose the components into interactive demos.
    │   ├── templates/         # dc-runtime template wrappers (for Claude Design Components).
    │   ├── index.html         # single-page design system viewer — tokens, components, kits.
    │   │                      # Serve with `python3 -m http.server` and open in browser.
    │   ├── styles.css         # base stylesheet importing all token layers.
    │   └── _ds_bundle.js      # pre-built bundle of all components (bun build).
    ├── mac/                   # SwiftUI menu bar app (macOS 26): library, player, delete, new reads, feeds;
    │                          # no server needed; quitting stops any server. ./build.sh → build/ReadBack.app; `swift test`.
    │                          # Sources/ReadbackKit/{Models,Library,Playback,Server} (no UI, tested),
    │                          # Sources/Readback/{App,State,Theme,Views/…}. ⚠ Reads library.db
    │                          # directly, so a schema change in library.py must be mirrored in
    │                          # LibraryStore.swift. A `/ws` message change must be mirrored in
    │                          # ServerMessage.swift. Colours are mks-brew, not Ghost (see the
    │                          # ghost-design-system skill). Debug: `--snapshot <dir>` renders screens.
    │                          # Sources/MakeIcon writes the app icon during build.sh.
    ├── cli/                   # terminal client (Bun + Ink); /ws client
    │   ├── package.json       # readback-cli (version-synced); ink + ink-text-input
    │   ├── install.sh         # one-command build: bun compile → ~/.local/bin/readback-cli
    │   └── src/               # index.tsx (boot + resize repaint), app.tsx (screen
    │                          # switch), theme.ts (Ghost + BLUE accent),
    │                          # server.ts (spawn), ws.ts, player.ts (afplay + seek),
    │                          # prefs.ts, components/{Header,UrlInput,StatusLine,
    │                          # BusyView,PlayerView,ModelList,LibraryView,HelpView}.tsx
    └── readback/              # python package (src layout; wheel packages src/readback)
        ├── __main__.py        # `readback` CLI: argparse --host/--port/--model/--config, uvicorn boot
        ├── config.py          # Pydantic config: LLMConfig / CsmTTSConfig
        │                      # (+ CsmVoicePrompt) / ReaderConfig; load() resolves clone wav +
        │                      # lora + library_db; stale llm.vision_model / ocr: keys are ignored
        ├── library.py         # SQLite read library (stdlib sqlite3): Library class
        │                      # (add/list/get/delete/find_cached over a `reads` table) — powers
        │                      # the library views + the read cache
        ├── llm/
        │   ├── client.py      # LLMClient.oneshot() for summary + the <think> stripper
        │   └── models.py      # MLX model listing (HF cache scan) + RAM-fit verdict (GET /api/models)
        ├── pipeline/
        │   ├── extract.py     # fetch_article (URL/image) + fetch_multi_page (folder/glob);
        │   │                  # trafilatura + UA fallback; mlx-vlm OCR on cfg.llm.model; TTS-prep scrub
        │   ├── tones.py       # reading tones: Tone(summary_system, temperature);
        │   │                  # ARTICLE (URL) / BOOK (image) + tone_for(kind)
        │   ├── summarize.py   # summarize_article: LLM oneshot/map-reduce → spoken
        │   │                  # explanation; tone `system` prompt selectable
        │   └── speak.py       # chunk_text + synthesize_article + _tidy_silence + _fade_out_tail + _peak_normalize + write_wav
        ├── tts/
        │   ├── csm_engine.py  # CsmEngine (csm-mlx); single-thread MLX executor; _ref_for
        │   │                  # (built-in prompt / clone clip / empty-for-LoRA); voices_for
        │   └── synthesizer.py # Synthesizer facade over CsmEngine
        └── server/
            └── server.py      # FastAPI app, /ws, read-job task + cancel, /audio serving
```

## Critical Implementation Notes

The detail lives in `.claude/rules/`, one file per area. Claude Code loads a file
when it reads a matching source file; **with any other tool, or when planning,
read it yourself before changing that area.**

| Area | Notes |
|---|---|
| Server, `/ws` read jobs, read cache, library | `.claude/rules/server.md` |
| Extract, tones, summarize, chunk + synth | `.claude/rules/pipeline.md` |
| Feed picks | `.claude/rules/feeds.md` |
| CSM-1B engine, batching, voices, fine-tuning | `.claude/rules/tts.md` |
| Config keys and paths | `.claude/rules/config.md` |
| Summary LLM and model listing | `.claude/rules/llm.md` |
| Terminal CLI, playback, seek | `.claude/rules/cli.md` |

Traps that cross areas:

- ⚠ **Bump `pipeline.RECIPE_VERSION`** with any change to the summary prompt,
  chunking, pausing or synthesis, or the read cache replays the old audio.
- ⚠ **All MLX work for CSM stays on the engine's one thread**, one engine per process.
- ⚠ **Judge delivery changes by ear.** Chunk size is a delivery setting, not a
  speed knob; speed comes from `tts.csm.batch_size`.
- ⚠ A new config key goes in BOTH `config.yaml` and `config.example.yaml`.

## Things that look like bugs but aren't

- **First synth is slow.** One-time CSM graph warm-up + ~6 GB checkpoint download
  on first ever run; `load()` pre-warms but the first real synth still pays some
  compile cost.
- **Summary mode has no first-token streaming.** Summary is a single `oneshot`
  call — the whole summary is produced, then synthesized. (Full mode skips the
  LLM entirely.)
- **`tts.csm.speed` has no effect.** It's inert — CSM has no speed control.
  Pace is playback-side: the CLI's `/speed` (afplay `-r`, pitch-preserving).
- **Clone sounds garbled.** Almost always a `ref_text` that doesn't match the
  clip, or a too-short reference at low temperature. Fix the transcript / use a
  5–8 s clip / raise temperature toward 0.6–0.8.
- **Brief silence on resume.** Pause kills afplay and resume restarts it from a
  sliced WAV (~50 ms). This is intentional — the old SIGSTOP/SIGCONT was faster
  but caused audible buffer bleed (0.5 s of repeated audio).
- **Untagged reasoning IS emitted by Qwen3.5-9B-4bit** (corrects an earlier
  claim that it's "clean"). Left unchecked it writes a plain-text "Thinking
  Process:" preamble with no `<think>` tags, so `_ThinkStripper` can't catch it.
  The fix is `enable_thinking=False` on the chat template (see LLM section) — NOT
  the stripper, which only handles tagged `<think>…</think>`.

## Install & verification

```bash
python3.12 -m venv .venv && source .venv/bin/activate
pip install -e .                          # csm-mlx + mlx-lm + mlx-vlm pulled automatically
readback                                  # starts the server (or: python -m readback)
cd src/cli && bun run start                   # terminal CLI from source (auto-spawns the server)
cd src/cli && ./install.sh                    # or: standalone binary → ~/.local/bin/readback-cli
```

Smoke test: paste an article URL → Full mode → player appears, audio plays,
download works. Summary mode → transcript toggle shows the spoken summary. CLI:
`bun run start` with no server running → it spawns one, a pasted URL reads and
plays via afplay, q exits and the spawned server dies. Voice
work: `Synthesizer(Config.load().tts).synthesize("…")` from a Python REPL.

## Version

Current: **v5.0.0** — Mac menu bar app (library, player, new reads, feed picks)
and one wave mark for artwork and app icon; the web dashboard and Pi deployment
are removed. Earlier versions: the end of `docs/PLAN.md`.

Set in `pyproject.toml`, `src/readback/__init__.py`,
and `src/cli/package.json` — bump all three when
releasing. The standalone CLI binary needs `src/cli/install.sh` re-run to pick
up the new version in its banner.
