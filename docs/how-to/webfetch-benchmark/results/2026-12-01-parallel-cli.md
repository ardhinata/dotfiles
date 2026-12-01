# Results: Parallel CLI

- Date: 2026-12-01
- Tool: `parallel-cli` (Parallel AI), command `parallel-cli fetch --full-content
  <url>`, one run per URL. `fetch` and `extract` are the same command. The CLI
  version flag is `--version`, which I did not record before the run.
- Method: [../methodology.md](../methodology.md), excerpts from
  [../ground-truth.md](../ground-truth.md)
- Auth: stored OAuth credentials. Balance before the run: $90.00 (9000
  cents). The CLI shows no per-fetch price and printed no cost line, so the
  per-URL cost is unknown.
- Default mode note: plain `parallel-cli fetch <url>` returns a teaser only
  (title, URL, and about 400 characters of excerpt). `--full-content` is the
  mode that matches what the webfetch and Firecrawl defaults return, so the
  scored pass uses it.
- Raw output: `raw/<url-slug>.parallel.md` in this directory.

## Scoring table

| # | URL class | Status | Coverage | Junk signals | Structure | Latency | Size | Score |
|---|-----------|--------|----------|--------------|-----------|---------|------|-------|
| 1 | Wiki, DokuWiki | `blocked` | 0/5 | Anubis deny page | — | 0.7 s | 0.9 KB | 0 |
| 2 | Wiki, MediaWiki | `partial` | 0/5 | CLI banner | failed | 1.8 s | 1.5 KB | 1 |
| 3 | Tutorial, JS-heavy | `partial` | 0/5 | CLI banner | failed | 0.9 s | 1.5 KB | 1 |
| 4 | Docs, Astro/Starlight | `partial` | 3/5 | CLI banner | failed | 0.8 s | 1.5 KB | 2 |
| 5 | Docs SPA, heavy JS | `partial` | 0/5 | CLI banner | failed | 0.9 s | 1.5 KB | 1 |
| 6 | Wiki, Trac | `partial` | 2/5 | CLI banner | failed | 0.8 s | 1.5 KB | 1 |

Mean score **1.0 / 5**. Mean coverage **5/30**. Mean latency **1.0 s**.

## Observations

1. **OpenWrt (score 0).** Parallel received the Anubis error page
   ("Oh noes! Access Denied: error code 8d404b6f750adefd") instead of the
   loading challenge that webfetch saw. Its fetcher cannot pass Anubis.
2. **Every page is condensed to about 1.2 KB.** The five non-blocked pages
   all return roughly the first 1,000 to 1,400 characters of the page and
   then stop mid-sentence with an ellipsis. The `--full-content-max-chars
   300000` probe on the Cake page returned the same 1.3 KB, so the cap is
   server-side, not a CLI default. This is the whole story of the coverage
   score: the excerpts sit deeper in these long pages.
3. **The extraction rewrites content.** Link text is replaced by the bare
   URL in parentheses: the Strands lead became `Once a
   (https://strandsagents.com/...overview/) , the manager decides...`.
   Code blocks keep their fences but lose their newlines (`from strands
   import Agent from strands.memory import...` on one line).
4. **CLI banner.** Each output opens with `Extracting content from 1
   URL(s)...`, `Extracted 1 page(s)`, the title, and the URL, and repeats
   the first ~400 characters as an excerpt section before the full
   content. This is CLI chrome, not page junk.
5. **Strands (score 2) and Cake (score 1)** are the only pages whose
   excerpts fall inside the returned 1.2 KB window, so their coverage
   comes from position, not quality.

## Verdict

Parallel CLI is a research-and-summarize tool, not a page fetcher. It
returns a condensed, link-rewritten digest of each page and cannot pass
the Anubis challenge. Against the webfetch baseline (2.5) and Firecrawl
(3.8) it scores 1.0. Use it when a short answer distilled from the page is
the goal. Do not use it when the full document matters.

Kept as-is: the verbatim output fragments, because the match rule depends
on their exact wording.
