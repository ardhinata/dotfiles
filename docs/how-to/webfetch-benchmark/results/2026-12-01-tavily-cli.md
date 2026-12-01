# Results: Tavily CLI

- Date: 2026-12-01
- Tool: `tvly` 1.0.2 (Tavily, npm `@tavily/cli`, installed with `bun add -g`),
  command `tvly extract --format markdown <url>`, one run per URL.
- Method: [../methodology.md](../methodology.md), excerpts from
  [../ground-truth.md](../ground-truth.md)
- Auth: API key from the stored config at `~/.tavily/config.json`. The CLI
  shows no usage or credit readout, so the per-URL cost is unknown.
- Raw output: `raw/<url-slug>.tvly.md` in this directory.

## Scoring table

| # | URL class | Status | Coverage | Junk signals | Structure | Latency | Size | Score |
|---|-----------|--------|----------|--------------|-----------|---------|------|-------|
| 1 | Wiki, DokuWiki | `full` | 5/5 | 1 | intact, 2 fences | 0.75 s | 74.7 KB | 4 |
| 2 | Wiki, MediaWiki | `full` | 5/5 | 0 | intact, 100 fences, tables | 0.85 s | 40.4 KB | 5 |
| 3 | Tutorial, JS-heavy | `full` | 5/5 | 0 | intact, 45 images with alt | 0.74 s | 48.9 KB | 5 |
| 4 | Docs, Astro/Starlight | `full` | 5/5 | 0 | failed | 0.53 s | 24.9 KB | 3 |
| 5 | Docs SPA, heavy JS | `full` | 4/5 | 2 | n/a | 0.48 s | 3.2 KB | 3 |
| 6 | Wiki, Trac | `full` | 5/5 | 0 | intact, 20 fences | 0.50 s | 19.2 KB | 5 |

Mean score **4.2 / 5**. Mean coverage **29/30**. Mean latency **0.64 s**.

## Observations

1. **OpenWrt (score 4).** Tavily passed the Anubis proof-of-work challenge
   and returned the full article, all five excerpts, the heading tree, and
   the option and UCI-config content. Two caveats. The output holds only 2
   code fences for a page that carries config examples. And I could not
   verify against the live original whether those examples were fenced
   there. The structure score treats the page as intact.
2. **Fastest tool so far.** Mean latency 0.64 s against Firecrawl's 2.0 s,
   with full-size output on five of six pages.
3. **Clean extraction.** No cookie banners, no script or style residue, no
   leaked labels, no repeated sidebar text on any page. The only junk is
   navigation chrome: a `Skip to search` link on OpenWrt and the MDN
   sidebar block.
4. **Strands (score 3).** Same defect as webfetch and Firecrawl: the
   multi-language tab snippets collapse. The code arrives as single-line
   inline code with no fences (`from strands import Agent from
   strands.memory import MemoryManager ...` on one line). Tavily cannot
   render the Starlight tab structure either, but it loses nothing else.
5. **MDN (score 3).** The SPA is not rendered: 3.2 KB of nav and lead
   prose only, and the JS-rendered example with the
   `Access-Control-Allow-Origin` header is missing. One excerpt miss.
6. **Whitespace.** Output has a high blank-line share (about 30 to 45
   percent of lines), which pads the size but reads as clean markdown.

## Verdict

Tavily CLI is the best fetch tool benchmarked so far and the first one
with no main-content or chrome problem: fast, full pages, clean markdown,
zero junk on four of six pages, and it passes Anubis. It shares with
webfetch and Firecrawl the same two limits: no JavaScript rendering (MDN)
and collapsed multi-language tab snippets (Strands).

Kept as-is: the verbatim output fragments, because the match rule depends
on their exact wording.
