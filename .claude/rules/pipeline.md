---
paths:
  - "src/readback/pipeline/**"
  - "tests/test_batch_synth.py"
  - "tests/test_chunk_text.py"
  - "tests/test_extract_clean.py"
  - "tests/test_speak.py"
  - "tests/test_summarize_batches.py"
  - "tests/test_summary_trim.py"
  - "tests/test_tidy_silence.py"
  - "tests/test_tones.py"
---

### Pipeline (`pipeline/`)

- **Extract** (`extract.py`): trafilatura first, browser-UA urllib fallback on
  empty/403. `_clean_for_tts` strips `https?://…`, `[12]` citation markers, and
  collapses whitespace. Missing title → slug from the URL tail. Local images →
  `_ocr_via_mlx` (mlx-vlm, model = `cfg.llm.model` — the summary model does OCR
  too). sips converts HEIC/TIFF/BMP/WebP → JPEG, and **also any image with an
  alpha channel** (`_has_alpha`): ⚠ mlx-vlm flattens alpha onto BLACK, so a
  transparent PNG of black text arrives as a solid black rectangle and OCR
  returns confident garbage (`$$\frac{1}{2}$$`) instead of erroring — sips
  flattens onto white. `_image_to_jpeg` returns the temp file's **path** (mlx-vlm
  takes paths); don't reintroduce a bytes round-trip. **Multi-page** (`_is_multi_page` → folder or
  glob): `_collect_images` natural-sorts by filename, `fetch_multi_page` OCRs each
  page (the vision model is loaded once and cached across calls) and joins
  the pages with a single space at each seam (a book sentence runs across page
  breaks; within-page paragraphs survive). Returns one continuous Article — the
  server then summarizes/reads it through the **same** step 2 as a URL article (no
  special-casing; long scans are map-reduced by `summarize_article`, not truncated).
  Progress fires `reading page N / M` via the existing `phase` WS channel.
- **Tones** (`tones.py`): a `Tone` bundles a summary framing prompt + a CSM
  *base* delivery `temperature` (per-chunk `_expressive_temperature` in
  `speak.py` nudges it around this base — see Chunk + synth below).
  `classify_source(src)` (⚠ defined in `extract.py`, not `tones.py`) → `"book"`
  (image / folder / glob)
  or `"article"` (URL); `tone_for(kind)` → `BOOK` (measured, **0.6**, opens by
  naming the chapter/topic) or `ARTICLE` (livelier explainer, **0.8**). Auto,
  server-side, invisible to the CLI — **no `/tone` override or config yet** (room
  for a 3rd tone). Both `summary_system` prompts carry a **hard 250-word
  (10–15 sentence) length ceiling** so the spoken summary stays a briefing, not a
  retelling (paired with `oneshot`'s `max_tokens` bound). ⚠ The ceiling alone let
  the model pad short sources with generic, ungrounded wrap-up sentences to
  approach 250 words regardless of how little the source actually said —
  `_summarize_once` (`summarize.py`) now spells out the source's **word count**
  in the user prompt, and both prompts explicitly frame 250 as a ceiling to
  reserve for long sources, targeting roughly half the source's word count
  otherwise; forbids wrap-up sentences not grounded in a specific source fact,
  tells the model to skip the source's own housekeeping (acknowledgements,
  thanks, calls to action — faithful but zero-information for a listener),
  and asks for natural spoken rhythm (varied sentence length, emphasis on a
  genuinely notable point) instead of a flat, even-register list of facts.
  The shared length policy lives ONCE, in `_LENGTH_RULES` (+ `_PLAIN_PROSE_RULE`),
  `.format`-ed into both prompts — edit it there, not in the prompt bodies.
  ⚠ `_PLAIN_PROSE_RULE` asks for **2-4 short paragraphs** — that is a DELIVERY
  setting, not cosmetics: `speak.py` takes each pause's length from the
  paragraph breaks (`chunk_spans` → `_gap_for`). The old "plain flowing
  sentences" wording returned ONE unbroken block every time (measured 220 words,
  zero newlines), so a Summary read had no structural pauses at all. The
  ceiling itself is `SUMMARY_WORD_CEILING` (250), exported because the prompt is
  only advisory: `summarize_article` **hard-enforces it post-hoc** with a
  sentence-boundary trim (`_trim_to_word_ceiling` — the model measured 313 words
  from a 3,446-word source on prompt alone).
  Tone shifts *delivery temperature*, NOT the voice — the user's
  `/voice` is untouched. Book sources also take their **title from the first ~3 OCR
  lines** (`_book_title_from_text`), which the BOOK prompt then leads with.
- **Summarize** (`summarize.py`): short body (≤ `reader.summary_max_chars`, default
  **60000** — Qwen3.5-9B's 262K-token context comfortably single-passes articles
  up to this size; the old 16000 default forced most long-form articles through
  map-reduce for no reason) → one `oneshot` with the spoken-explanation prompt
  (`_summarize_once`). The framing prompt is the tone's `system` (passed by the
  server; defaults to the article tone).
  Longer input (book scans) → **map-reduce** (`_map_reduce`): `_batches` packs the
  text into ≤`max_chars` batches (paragraph → sentence → hard-cut; ⚠ `_PARA_SPLIT`
  is `\n+`, NOT `\n{2,}` — trafilatura emits each paragraph as a SINGLE line, so
  a blank-line split matched nothing and every source silently fell through to
  sentence-level packing), each condensed
  with `_MAP_SYSTEM`, the digests joined and reduced via `_summarize_once`;
  recurses (depth ≤ 3) if the joined digests still overflow. ⚠ This **replaced** the
  old hard truncation that silently dropped everything past ~10-12 pages. Optional
  `progress(done, total)` fires per batch in the map phase (server → `summarizing
  section N / M`). Returns the article text unchanged if the LLM produced nothing.
  ⚠ The **original source's word count rides through map-reduce** as
  `source_words` — the reduce step's `body` is the compressed digests, and
  anchoring the prompt's length target to *their* count mis-calibrates exactly
  the long inputs map-reduce exists for. Non-empty summaries are then clipped by
  `_trim_to_word_ceiling` (sentence-boundary cut at `SUMMARY_WORD_CEILING`,
  always keeps ≥1 sentence, ⚠ **and preserves paragraph breaks** — it used to
  `" ".join()` the sentences, silently reflowing every summary into one line and
  destroying the very breaks the pauses are derived from) — the code-level backstop for the prompt's HARD
  LIMIT, which also caps synthesis time (every overshoot word is paid for again
  in TTS).
- **Chunk + synth** (`speak.py`):
  - `chunk_text` — paragraph-respecting, sentence-aware merge; **each chunk's cap
    is randomized** (`_next_chunk_cap`) between `_MIN_CHUNK_CHARS` (**280**) and
    `_MAX_CHARS` (**400**) instead of always hitting the same fixed cap — a
    uniform cap gives every chunk the same length, which reads with a
    mechanical, same-every-time breath cadence; randomizing it per chunk (same
    input text produces a different chunk count/boundaries run to run — verified)
    varies pacing AND gives `_expressive_temperature` below more chances to land
    a short cap on a single sentence instead of merging it with a
    differently-toned neighbor. ⚠ **DON'T narrow this band for "finer
    expression".** It was tried — batching made small chunks cheap, so the band
    was moved to [120, 200] to give `_expressive_temperature` a per-sentence
    window. It sounded WORSE: delivery shifted tone every sentence or two instead
    of settling ("audio is not stable, tone keeps changing"), and it was
    reverted. Chunk size is a DELIVERY setting; speed comes from
    `tts.csm.batch_size`, which doesn't change how text is divided.
    ⚠ `chunk_text` splits on EVERY `\n`, so hard-wrapped test fixtures produce one
    chunk per LINE and silently defeat band changes — measure with real article
    prose (trafilatura emits paragraphs as single lines).
    ⚠ Measured drift metrics (per-chunk pitch sd, loudness sd) did NOT separate
    good reads from bad here — a reference-quality read scored 23.0 Hz sd vs 22.4
    for a read the user rejected. Judge delivery changes BY EAR.
    The over-long-sentence safety net (comma split, then a
    space-level `_hard_split` for comma-free runs) measures against the fixed
    `_MAX_CHARS`, not the random per-chunk cap. Sub-`_MIN_CHARS` (8) fragments
    are stitched onto a neighbor — mid-paragraph they're carried into the next
    piece (⚠ never silently dropped; a low random cap made drops reachable —
    "Wow!" was lost in ~21% of runs pre-fix, `test_short_fragment_is_never_dropped`
    guards it).
  - `_tidy_silence` — ⚠ **this is what removes the halting feel.** CSM, conditioned
    on the casual/disfluent Sesame prompt, emits long mid-utterance pauses;
    `_tidy_silence` trims leading/trailing silence (−40 dB threshold) and caps any
    internal silent run to `max_pause_ms` (300). Model-agnostic post-processing.
  - `_expressive_temperature` — ⚠ **the only expression-varies-with-content knob
    CSM exposes.** CSM has no direct emotion/prosody API; sampling temperature
    (more variation in pitch/pacing at higher values) is the one delivery lever
    it has, so this nudges the tone's *base* temperature per chunk from its
    punctuation: `!` → +0.08 (emphatic), `?` → +0.04 (questioning), ≥3 commas and
    no `!`/`?` → −0.03 (dense/measured), clamped to `[0.55, 0.95]` (below ~0.55 a
    short clone reference destabilizes). Granularity is **per chunk, not per
    sentence** — at the [280, 400] band a chunk spans a few sentences and gets
    whichever punctuation rule matches first. ⚠ That coarseness is DELIBERATE:
    making the window per-sentence (the [120, 200] band) shifted tone too often
    and sounded unstable. ⚠ In the batched path each row carries its own
    temperature via `_make_batch_sampler` — batching does NOT flatten delivery.
    See the speed/quality guide in `config.yaml`.
  - `synthesize_article` — **batched by default** (`_synthesize_batched`): chunks
    go to `synth.synthesize_batch` in groups of `tts.csm.batch_size` (8), each
    row carrying its OWN `_expressive_temperature`, then tidy → fade-out tail →
    join with `reader.gap_sec` (0.18 s) gaps. Measured **~2x** on synthesis
    at the shipped [280, 400] band (61.3 s → 28.6 s on the same summary), and it
    does NOT change how the text is divided. Falls back to the old
    sequential loop when the engine has no `synthesize_batch`, `batch_size` is 1,
    or the batch path raises — so a csm-mlx upgrade degrades to slow, not broken.
    `progress` still fires once per chunk; `should_stop` is checked **per batch**
    (measured cancel latency 8.0 s, better than the old per-chunk latency at the
    old band). **Degenerate-chunk guard:** rows whose tidied audio is empty are
    collected and retried once in a follow-up batch.
  - `_length_buckets` + `_batches` — group chunks for the batch path.
    `_length_buckets` sorts by text length so a batch's rows are near-equal
    (prompts are left-padded to the batch max, and the frame loop runs until
    EVERY row hits EOS, so a short row batched with a long one just idles). Since
    the pads are masked out of attention, this is now purely a work saving — it
    is no longer load-bearing for quality.
    ⚠ `_batches` **evens the groups out** — 11 chunks at size 8 is 6+5, never
    8+3: a batch's cost is nearly flat in batch size, so a 3-row tail batch costs
    about as much as a full one (measured RTF 0.33 for 8+3 vs 0.26 for 6+5).
    Grouping is by index, so document order is unaffected.
  - `_gap_for` + `chunk_spans` — ⚠ **the pause follows the TEXT, not a flat
    constant.** `chunk_spans` returns each chunk paired with *does it end a
    paragraph*, and the join takes its length from that: a paragraph end is real
    structure the author wrote (`_PARA_GAP_SCALE` **2.0**), while a mid-paragraph
    join is an ARTIFACT of the random chunk cap splitting a running sentence, so
    it carries on (`_MID_GAP_SCALE` **0.6**). Both are multiples of
    `reader.gap_sec` (0.18), which still moves the whole read's pacing. Impact is
    concentrated in Full mode / book reads: an 8-paragraph article goes 1.44 s →
    2.88 s of join silence, while a Summary (the LLM emits ONE paragraph) barely
    moves — 0.90 s → 0.79 s, i.e. slightly tighter. `chunk_text` is the
    plain-text view of `chunk_spans` for callers that only need the strings.
  - `_fade_out_tail` — 100 ms linear fade-out on each chunk's tail before the
    silence gap, smoothing the voiced→silence transition (no hard cut → click).
  - `_peak_normalize` — ⚠ **levels every voice to the same loudness.** CSM matches
    the energy of its reference clip, so clone voices (quiet refs) came out ~18 dB
    softer than the near-full-scale built-in prompts. The concatenated buffer is
    peak-normalized to **0.95** before return (no limiter — CSM output has no stray
    transients). Applied unconditionally; clean speech so it's safe.
