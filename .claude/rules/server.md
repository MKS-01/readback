---
paths:
  - "src/readback/server/**"
  - "src/readback/library.py"
  - "tests/test_library.py"
---

### Server pipeline (`server/server.py`)

- **Read jobs run as background tasks.** The `/ws` loop launches `_run_read_job`
  via `asyncio.create_task` and keeps receiving, so a `cancel` is handled
  mid-job. Cancel/disconnect flips `state["alive"] = False`, which silences sends
  and (via `should_stop`) aborts synthesis. One job per socket; a second `read`
  while busy returns an error.
- **Read cache** (step 0, before fetch): `library.find_cached(url, mode, voice,
  llm_model, recipe)` checks for an existing WAV matching the exact cache key. On hit the
  entire pipeline is skipped — `done` fires immediately with the cached record.
  The cache key includes the LLM model so a `/model` switch doesn't replay stale
  audio, **and `pipeline.RECIPE_VERSION`** so a change to the summary prompt,
  chunking/pausing, or synthesis re-renders instead of replaying audio the OLD
  code produced. ⚠ **Bump `RECIPE_VERSION` with any such change** — otherwise
  you re-read an article to check a quality fix and hear the very output you
  just fixed. Pre-migration rows carry `recipe = ''` and never match. The lookup is backed by a composite index (`idx_reads_cache`). A hit
  requires the WAV file to still exist on disk (deleted WAVs are misses).
- **Phases** stream as `phase` messages (`loading` → `fetching` → `summarizing` →
  `synthesizing`), then per-chunk `progress {done, total}`, then `done`.
- **`done` payload**: `{title, audio_url, duration_sec, word_count, mode, text,
  timings}`. `text` is the spoken summary **only in Summary mode** (None in Full)
  — it feeds the client transcript panel; the full article isn't shipped back (it's
  on the source page). `timings` = `{fetch, summarize, synthesize, write, total}`
  (seconds, rounded to 1 dp) — server-side instrumentation for profiling reads.
- Models (`Synthesizer` + `LLMClient`) load via `ReaderModels.ensure_loaded`
  (downloads the CSM checkpoint the first time). The **lifespan hook kicks off
  `ensure_loaded()` as a background task at server boot** so weights are warm
  before the first read (the CLI spawns the server seconds ahead of the first
  URL); the first read still awaits the same guarded `ensure_loaded` if it lands
  early. The `LLMClient` instance is reused across the pipeline (passed into
  `fetch_article`/`fetch_multi_page` for title generation, avoiding per-call
  reinstantiation). `set_temperature` and `swap_voice` are plain attribute
  mutations (no `asyncio.to_thread` needed — they don't touch MLX).
- **Read library persist.** Step 4b (after `write_wav`) records the read in the
  SQLite library via `library.add(...)` (best-effort — wrapped in try/except +
  logged; a DB failure must never break playback). Full mode stores `excerpt`
  (article text[:300], summary=None); Summary mode stores both. `id` = the WAV's
  uuid stem. `llm_model` stores the summary LLM used, `recipe` the
  `RECIPE_VERSION` that produced the audio (both part of the cache key).
- **Library REST** (read-only + delete, all `asyncio.to_thread` over blocking
  sqlite): `GET /api/library?q=&sort=newest|oldest&limit=&offset=` →
  **paged** `{items, total, limit, offset}` (limit capped 1–100, default 20;
  `total` is the full match count, independent of the page),
  `GET /api/library/{id}`, `DELETE /api/library/{id}` (row, then unlinks the WAV).

### Read library (`library.py`)

- **`Library`** (`library.py`): stdlib `sqlite3`, no ORM, no new dependency. One
  `reads` table keyed by the WAV's uuid stem (`id`); columns: `title, summary,
  excerpt, source_url, mode, voice, duration_sec, word_count, audio_filename,
  audio_path, created_at, llm_model`. **Connections are opened per call** (`_connect`) so
  it's safe across asyncio's threadpool — every call site wraps it in
  `asyncio.to_thread`. `CREATE TABLE IF NOT EXISTS` on init (idempotent);
  `llm_model` and `recipe` are auto-migrated on existing DBs via `ALTER TABLE ADD
  COLUMN`.
  `delete()` returns the `audio_path` so the server can unlink the WAV.
  `find_cached(source_url, mode, voice, llm_model, recipe)` → the most recent matching
  read (or None if no match / WAV deleted). Backed by composite index
  `idx_reads_cache`.
- `add()` is `INSERT OR REPLACE` (re-reads with the same id overwrite). `list()`
  search is `LIKE %q%` over title/summary/excerpt/source_url; sort is
  `created_at ASC|DESC`.
