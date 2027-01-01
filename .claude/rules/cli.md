---
paths:
  - "src/cli/**"
---

### CLI (`src/cli/`)

- **The `/ws` client** — Bun + Ink, same protocol as the server, zero
  Python changes. `ws.ts` and `player.ts` are module singletons outside the
  React tree (so re-renders never tear down the socket/player). Flags:
  `--host` (127.0.0.1), `--port` (8000), `--no-spawn`.
- **Auto-spawn lifecycle** (`server.ts`): health-check `GET /api/config`; if no
  server, spawn `readback` (prefers `.venv/bin/readback`, cwd = repo root so
  `config.yaml` resolves), wait up to 60 s; on exit kill it **only if we spawned
  it** — `stopServer` **SIGKILLs outright** (no busy-wait). ⚠ uvicorn's graceful
  SIGTERM hangs on the open `/ws`, and the old SIGTERM-then-busy-wait-1.5 s-then-
  SIGKILL was self-defeating: the synchronous `Bun.sleepSync` busy-wait blocks the
  very event loop Bun needs to reap the child, so `exitCode` never updated and the
  loop always ran its full deadline — that wait was the entire quit delay. SIGKILL
  (uncatchable, ~instant, no orphan) is right for our ephemeral, stateless server.
  `shutdown` (`index.tsx`) calls `closeActiveSocket()` (a `ws.ts` module singleton)
  first so the client `/ws` tears down cleanly on every exit path, including signal
  handlers where ink's unmount doesn't run. A SIGKILL of the CLI itself orphans
  the spawned server. `readbackBin()` prefers `.venv/bin/python3 -m readback`
  (works without venv activation), falls back to `.venv/bin/readback`, then
  `which readback`. Stderr is captured — startup crashes show the last 5 lines.
- **Ink screen model** (`app.tsx`): `useReducer` switches one mounted screen
  (`input` | `busy` | `player` | `library` | `quitting`), so key handlers only
  land on the active screen. Slash commands: `/voice`, `/mode`, `/model` (lists
  downloaded MLX models via `GET /api/models` with a RAM-fit verdict +
  recommendation, switches the LLM per-read — it serves Summary mode AND
  image/book OCR, so there is no second picker; `/vision` was removed along with
  the separate OCR model), `/speed [x]` (playback rate 0.5–2,
  persisted; no server involvement — see Playback speed below), `/feed`
  (re-crawls the picks via `/api/feed?refresh=1`; the arriving list clears the
  "refreshing…" notice), `/library` (alias `/lib` —
  `GET /api/library?sort=newest&limit=20&offset=N`, arrow-key nav, `space` to
  preview inline (plays audio without leaving the library; shows `♫` + elapsed;
  space again stops), Enter to open the full player, `d` twice to delete),
  `/help`, `/quit`; esc cancels a read. Every library row shows
  `mode · duration · words · date` inline (active row in accent blue).
  `q` when the URL input field is empty triggers quit — intercepted in
  `UrlInput.onChange` before the controlled value updates. **Digits `1`–`9` are
  intercepted the same way** (empty field only, bounded by `pickCount`) and read
  that numbered pick; a digit inside a URL or path types normally because the
  field isn't empty by then. Quit path:
  `dispatch("quitting")` → braille spinner renders for 300 ms → `shutdown()` +
  `exit()` (the delay lets Ink paint one frame before tearing down).
  **Input guard** (`handleSubmit`): an input is a command iff its FIRST token is
  a known command word (`KNOWN_COMMANDS`, kept in sync with `handleCommand`'s
  switch). ⚠ Match on the first token only — the arg may contain a `/` (e.g.
  `/model mlx-community/Qwen…`), so the old "no second `/`" heuristic wrongly
  routed `/model <hf-id>` to the read pipeline. Absolute paths (`/Users/…`),
  globs (`*`/`?`), and tilde paths (`~/…`) have a non-command first token and
  route to the server as local sources.
- **Playback speed** (`player.ts` `setRate`, `/speed` + `+`/`-` in the player,
  0.5–2× step 0.1): `afplay -r RATE -q 1` (high-quality **pitch-preserving**
  rate scaling — CSM has no speed control, so pace is playback-side). ⚠ `elapsed`
  tracks **audio position**, advancing at `rate ×` wall time — seek slices and
  the synced transcript depend on this; don't revert the timer to plain wall
  clock. A mid-play rate change restarts afplay at the current position via the
  seek-slice mechanism (debounced like seek). Rate shows next to the progress
  bar when ≠ 1×; persists in prefs (`speed`).
- **Playback = `afplay`** (macOS-only): pause **SIGKILLs** the afplay process
  and records the elapsed position; resume restarts afplay from that position via
  the same WAV-slice mechanism seek uses (`restartAt`). ⚠ The old
  SIGSTOP/SIGCONT approach was removed — it caused CoreAudio buffer bleed (~0.5 s
  of repeated audio on resume) and audible pops during rapid toggling.
  Elapsed time is wall-clock-tracked.
  Plays the server-written WAV directly when the file is on this machine —
  `resolveWav` checks `<config.audio_dir>/<fname>` (the `audio_dir` the server
  reports in its config) and falls back to downloading from `/audio` into
  `~/.readback/cli-cache/` (a CLI-only cache, deliberately NOT the server's audio
  dir). ⚠ The old hardcoded `~/.readback/reader/` path is gone — never reintroduce
  it; the audio location is config-driven now.
- **Seek (←/→ ±5 s)** despite afplay having no transport: `player.ts` parses
  the WAV's RIFF chunks, slices the PCM data at the target byte offset into
  `$TMPDIR/readback-seek-<pid>.wav`, and relaunches afplay there. Rapid
  presses debounce (180 ms) into one jump; a generation counter invalidates
  superseded exits. Seeking from paused/finished resumes playback.
- **Synced transcript** (`PlayerView`): Summary-mode transcript highlights
  word by word in blue. No word timestamps exist — each word gets duration
  proportional to its char count. The metadata line shows "Xs to generate" for
  live reads (from `timings.total` in `DoneMsg`; hidden for library replays).
  ⚠ The component wraps text **itself** (one `<Text>` per line): ink's
  `wrap="wrap"` drops ANSI state when a color boundary crosses a line break.
- **Resize repaint** (`index.tsx`): a `prependListener("resize")` runs before
  ink's own resize handler — `ink.clear()` + screen wipe so ink repaints on a
  blank slate. Without it, re-wrapped old frames make ink erase the wrong
  number of lines and stale banners stack up. (Alt-screen was tried and is
  glitchier in Warp; don't reintroduce it.)
- **Standalone binary** (`install.sh`): `bun build --compile` →
  `~/.local/bin/readback-cli`. The repo root is baked in via
  `--define process.env.READBACK_ROOT` because `import.meta.dir` is virtual
  inside a compiled binary (`server.ts` falls back to it in dev).
  `react-devtools-core` is a bundled devDependency — ink imports it behind a
  runtime `DEV` check the bundler can't eliminate. The binary is named
  `readback-cli` (not `readback`) so the server-lookup fallback
  `Bun.which("readback")` can't spawn the CLI itself.
- **Prefs** (voice/mode/model/speed) persist to `~/.readback/cli.json`. Theme = the
  Ghost palette (#f0f0f0 primary, #808080 dim, #ff5d5d errors/cancel —
  inherited from the deleted web UI)
  plus CLI-only fit colors (#5dd17a green / #e6c35a yellow, `/model` list only)
  and an Xcode-blue accent (#4da3ff: wordmark "BACK", version, caret,
  progress fills, transcript highlight). Banner = half-block wordmark in
  `Header.tsx`; tagline + hints render on the input screen only.
