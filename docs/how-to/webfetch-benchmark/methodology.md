# Web fetch benchmark methodology

A repeatable procedure to benchmark any tool that fetches a URL and returns
text (markdown or plain text). The baseline is the native OpenCode `webfetch`
tool. The same procedure tests a CLI fetch tool later, so the scores compare.

Scope: single-URL fetch quality. Not crawling, not search.

## Targets

Six URLs, each a different fetch difficulty. The excerpt checks for each URL
live in [ground-truth.md](ground-truth.md).

| # | URL | Class | Difficulty |
|---|-----|-------|------------|
| 1 | `https://openwrt.org/docs/guide-user/network/traffic-shaping/sqm-details` | Wiki (DokuWiki), server-rendered | Long page, dense prose |
| 2 | `https://wiki.archlinux.org/title/Dm-crypt/System_configuration` | Wiki (MediaWiki), server-rendered | Code blocks and tables must survive |
| 3 | `https://learn.sparkfun.com/tutorials/how-to-build-a-diy-gnss-reference-station/all` | Tutorial site, JS-heavy | Scripts, image alt text, very long |
| 4 | `https://strandsagents.com/docs/user-guide/sdk/memory/managing-memory/` | Docs site (Astro/Starlight), JS-hybrid | Sidebar boilerplate vs main content |
| 5 | `https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS` | Docs SPA, heavy JS | React shell; content may need rendering |
| 6 | `https://www.bufferbloat.net/projects/codel/wiki/Cake/` | Wiki (Trac), static | Simple control page |

Add a new URL by giving it a class and five excerpts in ground-truth.md.

## Protocol

1. Set every tool to its default settings. One session, one run per URL. No
   retries unless the tool fails. Record a failure as the result.
2. Fetch each of the six URLs. Record:
   - tool name and version or config,
   - date,
   - wall-clock latency in seconds (CLI tools only). A harness tool that hides
     its interface reports `n/a`,
   - output size in bytes,
   - the fetch status: `full`, `partial`, `blocked` (challenge or paywall),
     `empty`, or `error`.
3. Check the five excerpts of each URL against the output. Match = the excerpt
   appears as a substring after four normalizations: collapse runs of
   whitespace, replace each markdown link `[text](url)` with `text`, drop
   backslash escapes, and drop `*` bold or italic markers. Case and
   punctuation matter. Record `n/5`.
4. Junk scan on the output. Count occurrences of each junk signal:
   navigation crumbs, cookie or newsletter banners, script or style residue,
   repeated sidebar text, bare image links, and truncated sections. Count a
   conversion artifact such as a leaked `jsCopy` label as a junk signal
   too.
5. Structure check. For each URL answer three questions: are the headings
   hierarchical, are code blocks fenced, are tables intact.
6. Fill one row of the scoring table below, then write the results file.

## Scoring

Per URL, one score from 0 to 5:

| Points | Condition |
|--------|-----------|
| 0 | `blocked`, `empty`, or `error` |
| 1 | `partial` or `full`, coverage ≤ 2/5 |
| 2 | coverage 3/5 |
| 3 | coverage 4/5, or coverage 5/5 with > 2 junk signals or a structure failure |
| 4 | coverage 5/5, ≤ 2 junk signals, structure intact |
| 5 | coverage 5/5, no junk signals, structure intact |

A structure failure means code blocks lost their fences or newlines, or a
table lost its rows. Coverage outweighs cleanliness: a tool that returns the
full text with some boilerplate beats a clean tool that lost half the
content.

Tool summary score = mean of the six per-URL scores. Report also the mean
coverage (`n/5` sum over 30), total size, and total latency when measurable.

## Results file

One file per tool: `results/<YYYY-MM-DD>-<tool-slug>.md`. It holds:

1. The scoring table, one row per URL, columns: URL class, status, coverage,
   junk signals, structure, latency, size, score.
2. Per URL: one short paragraph of observations, with a quoted sample line
   that shows the cleanliness level.
3. A verdict paragraph: where the tool wins, where it fails, one-line
   recommendation.

Do not keep raw output in the repo. The 2026-12-01 raw corpus was pruned on
2026-12-04. The harness `webfetch` tool retains raw output in its own storage.
The results file quotes only samples.

## Fairness rules

- Fetch all tools for one comparison in the same week. Sites change.
- Record the cache and cost state of each tool. A latency from a cache is
  not a network latency, and a credit cost is part of the result. The
  Firecrawl CLI run of 2026-12-01 is the example. Its `--max-age` option can
  return cached content, and each scrape cost one credit.
- Same output format for every tool: markdown.
- Do not tune per-URL options (readability flags, selectors) unless the tool
  runs one "tuned" pass in addition to the default pass.
- A tool that pays an API cost per fetch gets that cost recorded in the row.
- Sources for the excerpt strings: search-index excerpts of the live pages,
  checked the week of the run. Re-verify excerpts when a run finds 0/5 on a page
  that other tools read fine. The page can change between checks.
