# docs/how-to/webfetch-benchmark/

A benchmark kit for tools that fetch a URL and return text. It compares any
fetch tool against the native OpenCode `webfetch` baseline with one shared
methodology.

| File | Holds |
|---|---|
| [methodology.md](methodology.md) | The repeatable procedure: targets, protocol, scoring, fairness rules. |
| [ground-truth.md](ground-truth.md) | Five must-appear excerpts per target URL, plus structure probes. |
| [results/](results/) | One results file per tool, dated. |

## How to test a new tool

1. Read [methodology.md](methodology.md) and follow the protocol.
2. Check each output against [ground-truth.md](ground-truth.md).
3. Write `results/<YYYY-MM-DD>-<tool-slug>.md` with the scoring table.

## Results

| Date | Tool | Mean score (0–5) | Mean coverage (n/30) | Result file |
|------|------|------------------|----------------------|-------------|
| 2026-12-01 | native OpenCode webfetch | 2.5 | 25 | [results/2026-12-01-webfetch-native.md](results/2026-12-01-webfetch-native.md) |
| 2026-12-01 | firecrawl CLI v1.30.0 | 3.8 | 29 | [results/2026-12-01-firecrawl.md](results/2026-12-01-firecrawl.md) |
| 2026-12-01 | parallel-cli (Parallel AI) | 1.0 | 5 | [results/2026-12-01-parallel-cli.md](results/2026-12-01-parallel-cli.md) |
| 2026-12-01 | tavily CLI v1.0.2 | 4.2 | 29 | [results/2026-12-01-tavily-cli.md](results/2026-12-01-tavily-cli.md) |
| 2026-12-01 | tinyfish CLI v0.59.0 | 3.7 | 24 | [results/2026-12-01-tinyfish.md](results/2026-12-01-tinyfish.md) |
| 2026-12-01 | jina CLI v0.1.0 | 2.5 | 22 | [results/2026-12-01-jina.md](results/2026-12-01-jina.md) |

OpenWrt now runs the Anubis JS challenge, so no plain-HTTP fetch tool reads
it. See the results file.

## Re-verification

| Date | Scope | Result file |
|------|-------|-------------|
| 2026-12-04 | Anubis wall on URL 1, the tools that failed it | [results/2026-12-04-anubis-reverify.md](results/2026-12-04-anubis-reverify.md) |

## Command recipes (2026-12-01 suite)

The exact commands behind the six runs. Install and auth marked (user)
were already in place before the run.

| Tool | Install | Auth setup | Fetch command |
|------|---------|------------|---------------|
| webfetch | built into OpenCode | none | `webfetch <url>` (harness tool, not a CLI) |
| firecrawl | (user) | stored credentials, 1,001 credits | `firecrawl scrape <url>` |
| parallel-cli | (user) | stored OAuth credentials | `parallel-cli fetch --full-content <url>` — plain output prints about 1.5 KB, so the 2026-12-01 score reflects the renderer. `--json` returns the full page (2026-12-04). |
| tavily | `bun add -g @tavily/cli` | stored key in `~/.tavily/config.json` | `tvly extract --format markdown <url>` |
| tinyfish | (user, `~/.bun/bin/tinyfish`) | stored key, `tinyfish auth` shows it | `tinyfish fetch content get --format markdown <url>` — output is JSON; read the `text` field |
| jina | (user, `~/.local/bin/jina`) | `eval "$(shellx env JINA_API_KEY)"` per run | `jina read <url>`. On an Anubis page use the reader curl from [results/2026-12-04-anubis-reverify.md](results/2026-12-04-anubis-reverify.md). |

Every fetch ran one URL at a time, timed with `time`. The raw output went to
`results/raw/`, which was pruned on 2026-12-04. The results files keep the
quoted samples.

## Suite summary (2026-12-01)

Six tools, one methodology, six target pages. Ranked by mean score:

| Rank | Tool | Mean | Strong point | Weak point |
|------|------|------|--------------|------------|
| 1 | Tavily CLI | 4.2 | Full clean pages, 0.64 s mean, no junk | No JS rendering, shared tab-collapse defect |
| 2 | Firecrawl CLI | 3.8 | Passes Anubis, renders JS, strips chrome | Tab snippets collapse, banner junk on MDN |
| 3 | TinyFish CLI | 3.7 | Only tool that fully renders the MDN SPA | Blocked by Anubis, one SparkFun section lost |
| 4 | webfetch (OpenCode) | 2.5 | Never loses article text on static pages | No JS, no main-content extraction |
| 4 | Jina CLI | 2.5 | Clean prose, zero junk | Strips code fences, rewrites MDN text, blocked by Anubis with the CLI |
| 6 | parallel-cli | 1.0 | Fast answers from the page | Plain output prints about 1.5 KB. `--json` returns the full page (2026-12-04). |

Findings that hold across the suite:

1. **Anubis decides the OpenWrt row.** Only Firecrawl and Tavily passed
   the proof-of-work challenge. webfetch, Jina, and TinyFish received the
   loading challenge, Parallel received the deny page.
2. **MDN needs JS.** TinyFish rendered the SPA fully (5/5) and Firecrawl
   rendered it with chrome (4/5). The other tools read the SPA as nav
   chrome or a partial page.
3. **Multi-language tab snippets collapse everywhere.** webfetch,
   Firecrawl, Tavily, and Jina all run the Strands tab variants together
   into one line. TinyFish keeps the surrounding code fences.
4. **Junk is a solved problem in the paid tools.** Only Firecrawl (MDN
   banner, footer links) and webfetch (no extraction) show meaningful
   chrome.
5. **Cost recording stays uneven.** Firecrawl bills one credit per
   scrape, TinyFish lists $0.001 per URL ($0 on the Hobby plan). Tavily,
   Jina, and Parallel show no usage readout in their CLIs.

Next tool test: follow [methodology.md](methodology.md) and add one row to
the results table above.
