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

1. Check the CLI first: run `tinyfish fetch content get --format markdown
   <url>` (recipe at the bottom). It is $0 on the Hobby plan and beat the
   native fetch on 4 of 5 benchmark pages.
2. No fetch CLI installed, or tinyfish is down: use the native `webfetch`.
3. Result matches a signal below: run the one CLI the signal names, through
   the shell tool, with the recipes at the bottom.
4. Result is still wrong in a different way: run one different CLI. Do not
   loop. Two different extractors failing means the page class is the
   problem, not the tool. Say so to the user.
5. Every CLI failed, or the result is a challenge page again: report a
   bot-protected page. Stop.

## Signal → command

| Signal in the result | Run |
|---|---|
| Challenge page, 1 KB or less, "Making sure you're not a bot" | `firecrawl scrape` (or `tvly extract`). Both pass Anubis. |
| A section of the article is missing | `firecrawl scrape`. It keeps full page length. |
| Code tabs collapsed into one line (Strands-style docs) | `tinyfish fetch content get`. It is the only extractor that keeps tab fences. |
| Nav shell or empty browser table (MDN-style SPA) | `tinyfish fetch content get`. It fully renders the MDN SPA. |
| Need a ~1 KB answer, not the page | `parallel-cli fetch --full-content`. Digest only, never for full text. |

## Raw CLI recipes (this machine)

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
- Do not retry the same CLI on a challenge page. Change the CLI or stop.
- Do not trust a clean-looking short page. A tiny result can be a challenge page that passed the size check.
- Do not tune per-URL flags before the default command fails once. The benchmark scores came from defaults.

## Sources

Benchmark kit and scores: `docs/how-to/webfetch-benchmark/` in the dotfiles
repo. Decision history: `docs/reports/2026-12-01-webfetch-cli-upgrade.md`.
Planned: a unified bridge CLI will replace the per-CLI recipes in this
skill. Until it exists, the commands above are the interface.
