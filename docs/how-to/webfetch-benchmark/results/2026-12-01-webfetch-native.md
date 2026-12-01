# Results: native OpenCode webfetch

- Date: 2026-12-01
- Tool: the `webfetch` tool of this OpenCode session, default settings,
  `format: markdown`
- Method: [../methodology.md](../methodology.md), excerpts from
  [../ground-truth.md](../ground-truth.md)
- Latency and size: `n/a` for every row. The harness tool interface hides
  both. A CLI tool run records them.

## Scoring table

| # | URL class | Status | Coverage | Junk signals | Structure | Score |
|---|-----------|--------|----------|--------------|-----------|-------|
| 1 | Wiki, DokuWiki | `blocked` | 0/5 | challenge page | — | 0 |
| 2 | Wiki, MediaWiki | `full` | 5/5 | nav menus, TOC, wiki chrome (3) | intact | 3 |
| 3 | Tutorial, JS-heavy | `full` | 5/5 | nav menus ×2, share bar, related cards (3) | intact | 3 |
| 4 | Docs, Astro/Starlight | `full` | 5/5 | sidebar ×2, theme switcher (3) | failed | 2 |
| 5 | Docs SPA, heavy JS | `full` | 5/5 | nav menus, TOC, footer (3) | intact | 3 |
| 6 | Wiki, Trac | `full` | 5/5 | sidebar + footer lists (2) | intact | 4 |

Mean score **2.5 / 5**. Mean coverage **25/30**.

## Observations

1. **OpenWrt (score 0).** The page returns an Anubis v1.28.3 challenge
   instead of content. The output starts with the challenge title and the
   line `Anubis could not load its JavaScript. The server may be
   overloaded.` webfetch renders no JavaScript, so it cannot pass the
   proof-of-work check. Any non-browser fetch tool scores 0 here unless it
   solves Anubis or uses a rendering proxy.
2. **Arch Wiki (score 3).** Full article text, all five excerpts, fenced
   code blocks intact. The cost is chrome. The nav menu, the table of
   contents, and the wiki footer come before and after the article. The
   mkinitcpio hook table survives only as inline `|` rows.
3. **SparkFun (score 3).** Full tutorial text, all five excerpts, image alt
   text kept. Two nav menus, the share bar, and the related-tutorial cards
   appear twice. One code-path line (`.../examples -> ZED-F9P ->
   Example14_NTRIPServer`) got mangled into bold bullet fragments.
4. **Strands docs (score 2).** Full prose and all five excerpts, but the
   structure fails where it matters for a docs site: the Python,
   TypeScript, and Rust tab snippets collapse into single lines with the
   language switchers inline, as in `add_tool_config=True\`\`addToolConfig:
   true\`\`add_tool_config(true.into())`. The sidebar renders twice.
5. **MDN (score 3).** Full article, all five excerpts, js and http code
   fences intact. The nav and footer junk is the largest of the six. The
   browser-compatibility table is empty because JavaScript fills it.
6. **Bufferbloat (score 4).** The cleanest result. Full text, all five
   excerpts, code blocks intact, junk limited to one sidebar and one footer
   link list.

## Verdict

Native webfetch never loses article text on a server-rendered page, and it
never renders JavaScript. It does no main-content extraction, so every page
arrives wrapped in navigation and sidebar junk, and tabbed or JS-assembled
code blocks arrive broken. Against a challenge-protected site it returns the
challenge page with no signal that the content is missing beyond the title.

A CLI fetch tool wins over this baseline when it strips the chrome, keeps
tabbed code intact, and passes or renders the Anubis challenge. It loses
when it truncates long tutorials or rewrites the text.

Kept as-is: the verbatim junk and excerpt quotes, because the match rule
depends on their exact wording.
