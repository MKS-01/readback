# Setup Guide

End-to-end setup for `readback` on Apple Silicon. Follow once; model weights cache
afterwards.

## Fastest path — one command

First-time on a Mac (Apple Silicon)? The setup script does everything below for
you — prerequisite checks, venv + install, CLI + dashboard build, and optional
model/weight downloads. Safe to re-run.

```bash
git clone https://github.com/MKS-01/readback.git && cd readback
bash scripts/setup.sh
```

The rest of this guide is the manual, step-by-step version (and the reference for
flags, verification, and troubleshooting).

## 1. Prerequisites

- macOS on Apple Silicon (M1–M5).
- Python 3.10 to 3.12.
- [Bun](https://bun.sh) 1.0+ (to build/run the terminal CLI).
- For the menu bar app: macOS 26 and Swift 6.2.

No Hugging Face login is required — CSM weights come from the ungated
`senstella/csm-1b-mlx` re-host, and MLX-LM models from `mlx-community`.

## 2. Clone and install

```bash
git clone https://github.com/MKS-01/readback.git
cd readback

python3.12 -m venv .venv && source .venv/bin/activate
pip install -e .          # csm-mlx + mlx-lm + mlx-vlm pulled automatically
```

## 3. Install the CLI (one-time)

```bash
cd src/cli && bun install && ./install.sh && cd ../..          # → ~/.local/bin/readback-cli
cd src/dashboard && bun install && bun run build && cd ../..   # optional: web dashboard
```

Or run it from source without installing: `cd src/cli && bun run start`.
Re-run `./install.sh` after pulling changes (the standalone binary is compiled).

The menu bar app is built separately; `setup.sh` does not build it:

```bash
src/mac/build.sh && open src/mac/build/Readback.app
```

It plays saved reads with the server off, and starts one from `.venv` for new reads
([more](../src/mac/README.md)).

## 4. Run

```bash
readback-cli             # auto-spawns the Python server if none is running
# or start the server alone:
readback                 # http://127.0.0.1:8000 (API, plus the dashboard if it is built)
```

On the **first read**, CSM-1B downloads (~6 GB) from Hugging Face and the MLX graph
warms up — the first synthesis takes noticeably longer; subsequent runs are fast.
Weights cache in `~/.cache/huggingface/hub/`.

### Flags

```bash
readback --model mlx-community/Qwen3.5-4B-4bit  # override the LLM for this run
readback --port 9000                   # different port
readback --host 0.0.0.0                # reachable from your network
readback --config /path/to/config.yaml # custom config
readback-cli --host 192.168.1.x --port 8000 --no-spawn   # CLI → remote server
```

## 5. Verify

1. Run `readback-cli` — the home screen renders; with no server running it
   spawns one (first boot waits on model load).
2. Paste an article URL in **Full** mode — phases stream (*fetching →
   synthesizing N/M*), then the player appears and audio plays via `afplay`.
3. Switch to **Summary** (`/mode`) and read again —
   `t` toggles the word-synced transcript.
4. `q` exits; a server the CLI spawned dies with it.

Voice-only smoke test from a REPL:

```bash
.venv/bin/python -c "from readback.config import Config; from readback.tts.synthesizer import Synthesizer; \
import soundfile as sf, numpy as np; c=Config.load(); s=Synthesizer(c.tts); s.load(); \
sf.write('/tmp/test.wav', np.asarray(s.synthesize('Hello from readback.'),dtype=np.float32), s.sample_rate); print('wrote /tmp/test.wav')"
```

## Configuration

Your settings live in **`config.yaml`**. `scripts/setup.sh` copies it from
**`config.example.yaml`** on the first run and never overwrites it; by hand it's
`cp config.example.yaml config.yaml`. It is gitignored, so your feeds, voices and
paths stay on your machine. Without one, readback reads the example.

"Default" is the value in `config.example.yaml`, or the built-in one where the
example leaves a key out.

| Key | What | Default |
|---|---|---|
| `llm.model` | MLX model for summaries, titles and OCR (Hugging Face ID). Must be a vision model for image reads | `mlx-community/Qwen3.5-9B-4bit` |
| `tts.csm.speaker` | Active voice: `conversational_a`, `conversational_b` or a clone's `name` | `codeword` |
| `tts.csm.voices` | Clone voices, see [Add a voice](#add-a-voice) | sample `codeword` |
| `tts.csm.temperature` | Delivery: lower is composed, higher is livelier. Reads use a preset per source (0.8 for links, 0.6 for scans) instead | `0.7` |
| `tts.csm.top_k` | Sampler top-k | `50` |
| `tts.csm.precision` | `bf16`, `fp16` or `fp32` (slowest, cleanest) | `bf16` |
| `tts.csm.batch_size` | Chunks voiced at once; the main speed setting. `1` is sequential; much above 8 is unreliable | `8` |
| `tts.csm.ref_max_sec` | Trim the reference clip and its transcript to this length | full clip |
| `tts.csm.lora_path` | LoRA adapter folder from a fine-tune | none |
| `tts.csm.max_audio_length_ms` | Safety cap per chunk. Too low clips speech mid-sentence | `30000` |
| `reader.default_mode` | `full` or `summary` | `full` |
| `reader.output_dir` | Where WAVs are saved | `../readback-audio-db/audio` |
| `reader.library_db` | SQLite library of past reads | `../readback-audio-db/library.db` |
| `reader.gap_sec` | Base pause between chunks (2× at a paragraph end, 0.6× inside one) | `0.18` |
| `reader.summary_max_chars` | Longest text summarised in one pass; longer input is summarised in sections | `60000` |
| `reader.feeds` | Blogs whose newest posts become picks: an index or feed URL, or `{url, name}` | none |
| `reader.feed_picks` | How many picks to show, 1 to 9 | `5` |
| `reader.feed_ttl_sec` | How long a crawl is cached; `/feed` refreshes now | `900` |

Relative paths resolve from the folder `config.yaml` is in; `~` and absolute
paths work too.

### Add a voice

Use a clean 5 to 8 second mono clip and its exact transcript:

```yaml
tts:
  csm:
    speaker: "alpha"
    voices:
      - name: "alpha"
        label: "Alpha"
        wav: "src/voice/voice_alpha.wav"
        speaker: 0
        ref_text: "Exact transcript of the clip."   # must match the audio
```

For higher fidelity from more audio, see [`src/finetune/README.md`](../src/finetune/README.md).

### Add a model

Download any MLX chat model, then choose it with `/model`. It applies from the
next read.

```bash
.venv/bin/hf download mlx-community/gemma-2-27b-it-4bit
```

That one is text-only, so image and scan reads stop working while it is selected.

## Raspberry Pi

The Mac makes the audio; a Pi can host the dashboard and the saved reads for any
browser on your network. It needs SSH key access, Python and PM2
([PiZoW](https://github.com/MKS-01/pizow) sets up a Pi with these).

```bash
cp .env.example .env             # fill in PI_USER, PI_HOST and the paths
bash scripts/deploy-pi.sh        # build, copy, install and start
bash scripts/sync-pi.sh          # copy new reads; run after reading on the Mac
bash scripts/sync-pi.sh --full   # full copy; also removes deleted reads from the Pi
```

Open `http://<PI_HOST>:8080` (change the port with `PI_PORT`). To start it after a
reboot, run `pm2 startup` on the Pi once, follow what it prints, then `pm2 save`.

## Tests

A `pytest` suite covers the pure logic — chunking, batching, silence-tidy, TTS text
scrub, summary trimming, feed parsing, the SQLite library, and the `<think>` stripper. It needs no MLX/CSM or GPU, so it
runs anywhere (and in CI on Linux). The menu bar app has its own tests
(`cd src/mac && swift test`):

```bash
pip install -e '.[test]'   # or: pip install -r requirements-pi.txt pytest
pytest                     # config (testpaths, src on path) is in pyproject.toml
```

CI (`.github/workflows/ci.yml`) runs the same suite on Python 3.10+ on every
push and PR, installing the `requirements-pi.txt` subset + pytest.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Summary mode errors / "error running the LLM" | The MLX model isn't downloaded. Run `python -c "from huggingface_hub import snapshot_download; snapshot_download('mlx-community/Qwen3.5-9B-4bit')"` or use a model you've already downloaded. Check `llm.model` in `config.yaml`. |
| First synthesis hangs for a while | One-time ~6 GB CSM download + MLX graph warm-up. Subsequent synth is fast. |
| `ReadTimeout` mid-download | `export HF_HUB_DOWNLOAD_TIMEOUT=120` and re-run; partial files resume. |
| CLI can't find/spawn the server | Spawn prefers `.venv/bin/readback` at the repo root — make sure `pip install -e .` ran in `.venv`, or start `readback` yourself and use `--no-spawn`. |
| "no readable article text found" | The page isn't a standard article (paywall, JS-rendered, or login wall). Try a different URL. |
| Voice sounds garbled on a clone | `ref_text` must exactly match the clip; use a clean 5–8 s reference; raise `tts.csm.temperature` toward 0.6–0.8. See `.claude/skills/csm-voice`. |

## Disk usage

- `.venv/` — ~2–3 GB.
- `~/.cache/huggingface/hub/` — ~6 GB (CSM weights) + ~5.6 GB per MLX model
  (default `Qwen3.5-9B-4bit`). That one model covers summaries AND image/book
  OCR, so there is no separate vision download.
- Generated audio + the library DB — a `readback-audio-db/` folder beside the
  repo (`reader.output_dir` / `reader.library_db`; grows with use). Deleting a
  read in the menu bar app, CLI or dashboard removes its WAV; clearing the folder wipes the library.
