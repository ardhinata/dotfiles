# Results: Firecrawl CLI

- Date: 2026-12-01
- Tool: `firecrawl` CLI v1.30.0, `firecrawl scrape <url>`, default settings
  (markdown output, `--only-main-content` API default), one run per URL
- Method: [../methodology.md](../methodology.md), excerpts from
  [../ground-truth.md](../ground-truth.md)
- Auth: stored credentials, credits 1,001/1,000 before the run. Six scrapes
  cost 6 credits.
- Raw output: `raw/<url-slug>.md` in this directory.

## Scoring table

| # | URL class | Status | Coverage | Junk signals | Structure | Latency | Size | Score |
|---|-----------|--------|----------|--------------|-----------|---------|------|-------|
| 1 | Wiki, DokuWiki | `full` | 5/5 | skip link, modified line (1) | intact | 1.8 s | 65 KB | 4 |
| 2 | Wiki, MediaWiki | `full` | 5/5 | small nav list, footer (2) | intact | 1.7 s | 40 KB | 4 |
| 3 | Tutorial, JS-heavy | `full` | 5/5 | breadcrumb, footer (2) | intact | 2.7 s | 46 KB | 4 |
| 4 | Docs, Astro/Starlight | `full` | 5/5 | cookie dialog, AWS footer (2) | failed | 3.0 s | 47 KB | 3 |
| 5 | Docs SPA, heavy JS | `full` | 4/5 | skip links ×2, ad banner (2) | intact | 1.6 s | 41 KB | 4 |
| 6 | Wiki, Trac | `full` | 5/5 | footer partner lists (1) | intact | 1.4 s | 20 KB | 4 |

Mean score **3.8 / 5**. Mean coverage **29/30**. Mean latency **2.0 s**.

## Observations

1. **OpenWrt (score 4, was 0 for webfetch).** Firecrawl passed the Anubis
   proof-of-work challenge and returned the full 65 KB article. The excerpt
   check finds all five strings. Content starts at the page title. Junk is
   one `[skip to content]` link and a "Last modified" line.
2. **Arch Wiki (score 4).** All five excerpts, the `HOOKS=()` lines sit in
   proper fenced code blocks, 100 fences in total. A short nav list (Home,
   Packages, Forums) and a footer "Add topic" line remain around the
   article.
3. **SparkFun (score 4).** All five excerpts, 21 images with alt text, no
   code fences because the page has almost no code. A three-line breadcrumb
   and a license footer remain.
4. **Strands docs (score 3).** All five excerpts, and single-language code
   blocks keep their newlines. But the Python/TypeScript/Rust tab snippets
   collapse into one line exactly like webfetch:
   `add_tool_config=True\`\`addToolConfig: true\`\`add_tool_config(true.into())`.
   The output also opens with the full AWS cookie-consent dialog and closes
   with AWS footer links. 793 of 1,746 lines are blank.
5. **MDN (score 4).** One excerpt misses: the lead sentence renders as
   `**Cross-Origin Resource Sharing** ( [CORS](...)) is an ...`, so the
   bold markers and the space inside `( [CORS] )` break the match even
   after normalization. The content is present. Firecrawl renders the
   JavaScript browser-compatibility table, which webfetch left empty. Code
   fences keep their language, with a `jsCopy` label leaked as text before
   some fences.
6. **Bufferbloat (score 4).** All five excerpts, code blocks intact,
   content starts at the page title. The footer "Find us elsewhere" link
   lists remain.

## Verdict

Firecrawl beats the webfetch baseline on every URL: 3.8 vs 2.5 mean, 29 vs
25 coverage. The wins are access and cleanliness. It passes the Anubis
challenge that blocked webfetch, its main-content extraction removes most
navigation chrome, and it renders JavaScript where webfetch cannot. The
shared defect is the docs-site tab-collapse: both tools merge
multi-language tab snippets into one line, and it is the only structure
failure in this run. Cost note: one credit per scrape.

Kept as-is: the verbatim output fragments, because the match rule depends
on their exact wording.
