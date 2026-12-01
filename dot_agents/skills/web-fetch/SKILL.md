---
name: web-fetch
description: Escalate a web fetch that returned incomplete content — challenge pages, missing sections, collapsed code tabs, or JavaScript-only pages. Covers the OpenCode fetch tool's backend parameter and the tinyfish, firecrawl, tavily, jina, and parallel CLI recipes, with per-site strengths from the 2026-12-01 benchmark.
---

# Web fetch escalation

The default fetch path (OpenCode `fetch` tool, else native `webfetch`) covers
most pages. Load this skill when a fetch result is not good enough and you
must pick a different extractor on purpose.

## When to load

- The result holds a bot-challenge page (Anubis, Cloudflare) or nothing.
- A section of the article is missing, or code snippets collapsed into one line.
- The page needs JavaScript rendering and the result is a nav shell.
- You need a short digest and do not need the full text.

## The OpenCode fetch tool path

The `fetch` tool walks TinyFish → Firecrawl → Tavily on its own. The first
content line names the backend that answered, for example `backend: tinyfish`.
Read that line before you judge the content.

1. Suspect a bad extractor, not a bad page: call `fetch` again with `backend`
   set to one of `tinyfish`, `firecrawl`, `tavily`. A forced backend does not
   fall through. Its failure tells you the cause instead of hiding it.
2. Still not enough: run the raw CLI recipes below through the shell tool.
3. The tool threw "every fetch backend failed": the page is bot-protected.
   Say so to the user. Do not retry the chain.

## Signal → action

| Signal in the result | Action |
|---|---|
| Challenge page, 1 KB or less, "Making sure you're not a bot" | The chain already passed it to Firecrawl/Tavily. If it reached you, fetch with `backend: "firecrawl"`. |
| First line says `backend: tinyfish` and a section is missing | Fetch again with `backend: "firecrawl"`. TinyFish lost one SparkFun section in the benchmark; Firecrawl keeps full length. |
| Code tabs collapsed into one line (Strands-style docs) | Fetch again with `backend: "tinyfish"`. It is the only extractor that keeps tab fences. |
| Nav shell or empty browser table (MDN-style SPA) | Fetch again with `backend: "tinyfish"`. It fully renders the MDN SPA. |
| Need a ~1 KB answer, not the page | `summarize_url` (Parallel). Never for full text. |
| Every backend failed | Report a bot-protected page. Stop. |

## Raw CLI recipes (any harness, this machine)

```sh
# TinyFish: free on the Hobby plan, renders JS, best structure keeper.
# Output is JSON; take results[0].text.
tinyfish fetch content get --format markdown <url> > /tmp/page.json
python3 -c "import json;print(json.load(open('/tmp/page.json'))['results'][0]['text'])"

# Firecrawl: passes Anubis, renders JS. One credit per scrape.
firecrawl scrape <url>

# Tavily: passes Anubis, fastest, cleanest markdown.
tvly extract --format markdown <url>

# Jina: clean prose only. Strips code fences. Needs the key per run.
eval "$(shellx env JINA_API_KEY)" && jina read <url>
```

`tinyfish` and `jina` cannot pass Anubis. A retry with the same command on an
Anubis page returns the same challenge page. Proven twice in the benchmark.

## Costs

| CLI | Cost |
|---|---|
| tinyfish | $0 on this account (Hobby plan) |
| firecrawl | 1 credit per scrape; about 995 credits left (2026-12-01) |
| tavily | no usage readout |
| parallel | credit per call; digest only |
| jina | no usage readout |

## Anti-patterns

- Do not use jina for code pages. It strips code fences on 3 of 6 benchmark pages.
- Do not use parallel when the full document matters. It condenses every page to about 1.2 KB server-side.
- Do not retry the same backend on a challenge page. Change the backend or stop.
- Do not trust a clean-looking short page. A tiny result can be a challenge page that passed the size check.

## Sources

Benchmark kit and scores: `docs/how-to/webfetch-benchmark/` in the dotfiles
repo. Decision and live verification:
`docs/reports/2026-12-01-webfetch-cli-upgrade.md`.
