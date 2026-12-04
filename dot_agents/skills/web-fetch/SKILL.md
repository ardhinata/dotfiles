---
name: web-fetch
description: Fetch web pages with the installed fetch CLIs — check a CLI first before falling back to the native webfetch. Covers the tinyfish, firecrawl, tavily, jina, and parallel CLI recipes and a signal table for failing results.
---

# Web fetch routing

The native `webfetch` (or the harness equivalent) is the weak fallback:
benchmark 2.5/5 — no main-content extraction, no JavaScript rendering, no
Anubis support. Run a fetch CLI first. This skill routes the choice.

## When to load

- The result holds a bot-challenge page (Anubis, Cloudflare) or nothing.
- A section of the article is missing, or code snippets collapsed into one line.
- The page needs JavaScript rendering and the result is a nav shell.
- You need a short digest and do not need the full text.

## Routing procedure

1. Run the rank-1 tool first: `tvly extract --format markdown <url>`. It
   scored highest in the benchmark, it passes Anubis, and it is the fastest.
2. The result is wrong, short, or a challenge page: run the next tool in the
   rank order, or the one the signal table names.
3. No fetch CLI installed: use the native `webfetch`.
4. Do not loop. Two different extractors failing means the page class is the
   problem, not the tool. Say so to the user.
5. Every CLI failed, or the result is a challenge page again: report a
   bot-protected page. Stop.

## Signal → command

| Signal in the result | Run |
|---|---|
| Challenge page, 1 KB or less, "Making sure you're not a bot" | `firecrawl scrape`, `tvly extract`, the Jina reader curl, or `parallel-cli extract --json`. All four pass Anubis. |
| A section of the article is missing | `firecrawl scrape`. It keeps full page length. |
| Code tabs collapsed into one line (Strands-style docs) | `tinyfish fetch content get`. It is the only extractor that keeps tab fences. |
| Nav shell or empty browser table (MDN-style SPA) | `tinyfish fetch content get`. It fully renders the MDN SPA. |
| Need a ~1 KB answer, not the page | `parallel-cli extract` without `--json`. The plain renderer prints about 1.5 KB. |

## Recipes in rank order

```sh
# 1. Tavily: passes Anubis, fastest, cleanest markdown.
tvly extract --format markdown <url>

# 2. Firecrawl: passes Anubis, renders JS. One credit per scrape.
firecrawl scrape <url>

# 3. TinyFish: free on the Hobby plan, renders JS, keeps tab fences.
# Output is JSON; take results[0].text. Anubis blocks it.
tinyfish fetch content get --format markdown <url> > /tmp/page.json
python3 -c "import json;print(json.load(open('/tmp/page.json'))['results'][0]['text'])"

# 4. Jina reader: passes Anubis. Needs no API key. Keyless requests are rate-limited.
curl "https://r.jina.ai/<url>" -H "X-No-Cache: true" -H "X-Timeout: 60"

# Jina CLI: clean prose only, strips code fences. It cannot pass Anubis.
jina read <url>

# 5. Parallel: full page text. Plain output prints about 1.5 KB, so ask for JSON.
# --disable-cache-fallback makes a blocked live fetch fail instead of
# returning a cached challenge page.
parallel-cli extract <url> --full-content --max-age-seconds 600 --timeout-seconds 120 --disable-cache-fallback --json
```

`tinyfish` cannot pass Anubis, and a live fetch does not help. On 2026-12-04
`ttl: 0` and the maximum timeout both returned the challenge page, and the CLI
has no `ttl` flag. `jina read` cannot pass Anubis either, because the CLI sends
a fixed header set with no `X-No-Cache` and no `X-Timeout`. A retry with the
same command on an Anubis page returns the same challenge page.

`parallel-cli` passes Anubis, and it serves cached content. The API raises
`max_age_seconds` to a minimum of 600, so no request forces a live fetch. Keep
`--disable-cache-fallback`. Then a blocked live fetch fails, and no cached
challenge page comes back.

## Rank order

| Rank | Tool | Use it for | Cost |
|---|---|---|---|
| 1 | `tvly extract` | Default. Cleanest markdown, fastest, passes Anubis. | No usage readout |
| 2 | `firecrawl scrape` | JavaScript pages, a missing section, a challenge page. | 1 credit per scrape, 990 of 1,000 left (2026-12-04) |
| 3 | `tinyfish fetch content get` | Tab fences and JS-heavy docs. Anubis blocks it. | $0 on the Hobby plan |
| 4 | Jina reader curl | Prose only, after the first three. Passes Anubis keyless. | Keyless, rate-limited |
| 5 | `parallel-cli extract --json` | Full page text from a cached or live source. | Credit per call |
| 6 | native `webfetch` | Last resort. No Anubis support, no JavaScript. | Free |

## Anti-patterns

- Do not use jina for code pages. It strips code fences on 3 of 6 benchmark pages.
- Do not read `parallel-cli` plain output as the page. It prints about 1.5 KB. Use `--json` for the full payload.
- Do not trust a `parallel-cli` result without `--disable-cache-fallback`. A page from the cache can look like a successful fetch.
- Do not retry the same CLI on a challenge page. Change the CLI or stop.
- Do not trust a clean-looking short page. A tiny result can be a challenge page that passed the size check.
- Do not tune per-URL flags before the default command fails once. The benchmark scores came from defaults.

## Sources

Benchmark kit and scores: `docs/how-to/webfetch-benchmark/` in the dotfiles
repo. Decision history: `docs/reports/2026-12-01-webfetch-cli-upgrade.md`.
Anubis re-verification: `docs/how-to/webfetch-benchmark/results/2026-12-04-anubis-reverify.md`.
Planned: a unified bridge CLI will replace the per-CLI recipes in this
skill. Until it exists, the commands above are the interface.
