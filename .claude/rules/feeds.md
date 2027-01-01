---
paths:
  - "src/readback/pipeline/feeds.py"
  - "src/cli/src/components/PickList.tsx"
  - "tests/test_feeds.py"
---

### Feed picks (`pipeline/feeds.py`, `GET /api/feed`, `cli/.../PickList.tsx`)

- **What it is**: the sites in `reader.feeds` are crawled for their newest posts
  and listed as numbered picks on the CLI's input screen; `1`–`N` reads one
  immediately. Stdlib only (`urllib` + `xml.etree` + regex) — no new dependency.
- **Two-tier discovery** (`fetch_source`): ⚠ half of modern blogs ship no RSS.
  1. the source URL is fetched once; if it IS a feed (`<?xml` / `<rss`) it's
     parsed directly; 2. otherwise autodiscovery on the HTML
     (`discover_feed_url`) then the conventional paths (`_FEED_PATHS`);
  3. else `scrape_index_links` on the index HTML.
  ⚠ `discover_feed_url` matches on `type=application/(rss|atom)+xml`, **not on
  `rel="alternate"` alone** — `rel=alternate` is also how sites declare
  translations (claude.com lists a dozen hreflang alternates), and following one
  fetches a localized HTML page that parses to zero items.
- **`scrape_index_links`** keeps only links one level below the index's own path
  (`/blog/` → `/blog/post`, not `/blog/tag/x`, not `/pricing`), deduped, in
  document order — a blog index lists newest first, so document order IS recency
  and these items carry **no `published`**. ⚠ Anchor text is usually a "Read
  more" button (`_GENERIC_ANCHOR`), so titles come from the slug
  (`title_from_slug`).
- **`interleave` is round-robin, not a global date sort** — a site that posts
  daily would otherwise own every slot, and the point of the list is what's new
  *across* the sites. Round 1 = each source's newest (dated newest-first among
  themselves, undated last), round 2 = each source's second-newest, …
- **Already-read posts retire from the list.** `/api/feed` filters the pool
  against `library.read_urls()` and backfills from the rest of the crawl, so
  finishing a pick promotes the next post instead of leaving a stale suggestion
  (or a shorter list). The CLI re-asks for picks on every `done` — no `refresh`
  flag, since the crawl is cached and only the filter changed. ⚠ Matching is on
  `feeds.pick_key` (scheme+host+path, **query stripped**): a Medium feed hands
  out `?source=rss----…` while the library stores whatever was read, so a raw
  string compare would mark that post unread forever.
- **`FeedCache`** (held by `create_app`) caches for `reader.feed_ttl_sec` (900)
  so CLI launch is instant after the first crawl (~7 s over three sites). It
  keeps the WHOLE crawl (`pool()`, `POOL` = 30), not just the displayed N — the
  read-filter above needs spares to backfill from. `/api/feed?refresh=1` (the
  CLI's `/feed`) always re-crawls. A source that
  fails contributes nothing — picks degrade, they never error.
- **Reads are forced to Summary mode** (`handlePick` in `app.tsx`) regardless of
  the current `/mode`: the user picked a headline off a briefing list, not a
  document they asked to hear in full. `BusyView` takes the pick's `title` so the
  spinner isn't anonymous (there's no URL on screen to read).
