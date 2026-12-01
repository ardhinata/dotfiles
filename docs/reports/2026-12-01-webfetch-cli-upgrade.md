# Report: webfetch upgrade with the benchmark CLI suite

- Date: 2026-12-01
- Input: `docs/how-to/webfetch-benchmark/` (six tools, six targets, one methodology)
- Result: a new OpenCode plugin, `dot_config/opencode/plugins/webfetch-chain.ts`, deployed and verified live.

## Decision

The benchmark ranks native OpenCode `webfetch` at 2.5/5 — no main-content
extraction, no JavaScript rendering, no Anubis support. Four of the five CLIs
beat it. The plugin installs a `fetch` tool that walks the suite in cost and
quality order:

| Hop | CLI | Why it is in the chain |
|-----|-----|------------------------|
| 1 | `tinyfish fetch content get --format markdown <url>` | $0 on the Hobby plan, renders JS, best structure keeper (MDN SPA 5/5) |
| 2 | `firecrawl scrape <url>` | passes the Anubis proof-of-work wall, renders JS; 1 credit per scrape |
| 3 | `tvly extract --format markdown <url>` | passes Anubis, fastest and cleanest of the suite |

Jina stays out: it ties the native baseline (2.5/5) and strips code fences,
so it adds nothing behind the chain.

Parallel CLI is not a fetcher — the benchmark measured a server-side ~1.2 KB
condensation of every page (score 1.0/5, links rewritten). Per the user's
choice it became a separate opt-in `summarize_url` tool instead of a fetch
hop. Its ~$80 credit balance is preserved for digest work.

## Fall-through rule

A hop is rejected and the next one tried when its output is empty, or when the
output is under 2 KB and matches a bot-wall marker set (Anubis, "Making sure
you're not a bot", Cloudflare "Just a moment", the Parallel deny page). When
every hop fails, the tool raises with the last failure reason instead of
returning a challenge page as content.

Each CLI runs with a 30 s timeout and a 64 MB buffer. TinyFish JSON is parsed
and its `results[0].text` extracted; the other two CLIs return markdown on
stdout directly.

## Plugin mechanics (OpenCode v2.4.3)

- `~/.config/opencode/plugins/*.ts` is auto-discovered per config-directory;
  no `plugins:` config entry is needed. The file is watched; changes reload
  it (server log: `msg="loading plugin" id=.../webfetch-chain.ts`).
- The file uses the promise plugin API: `export default Plugin.define({ id,
  setup })` from `@opencode/plugin`, tools added in `ctx.tool.transform` with
  `tools.add({ name, description, input, output, execute, options })`.
- `@opencode/plugin` and `effect` resolve to the host runtime modules, so no
  `node_modules` is required next to the file.
- Evidence: `packages/plugin/src/promise/{plugin,tool}.ts`,
  `packages/core/src/plugin/source-directory.ts`,
  `packages/core/src/config/plugin/source.ts` at tag v2.4.3.

Two live lessons shaped the code:

1. The model reads only the tool's `content`; the structured `output` metadata
   never reaches it. The backend report had to ride in `content`.
2. Large tool outputs are truncated from the tail (a 750-line page showed
   lines 1–609), so the `backend: <hop>` marker is the first line of
   `content`, not the last.

## Verification (live, 2026-12-01)

| Check | Command | Result |
|-------|---------|--------|
| Plugin load | `opencode run` | log line 10655 loads the file, watcher attached, no errors |
| Hop 1, free | fetch `https://example.com` | `backend: tinyfish`, page body returned |
| Anubis chain | fetch OpenWrt `sqm-details` | tinyfish blocked → firecrawl passed, real article, first line `backend: firecrawl` |
| Parallel digest | `summarize_url https://example.com` | condensed digest returned |
| Deploy state | `chezmoi diff` | clean; file deployed by `chezmoi cat` + rename, no `apply` run |

## What was skipped

- No title metadata in `fetch` output: TinyFish carries a `title` JSON field
  that is dropped; markdown headings carried the title on all benchmark
  pages.
- No truncation guard of our own: the harness already truncates large tool
  outputs and stores the full text.
- No per-hop cost line for Tavily or Firecrawl balances: their CLIs expose no
  usage readout.
- Native `webfetch` stays installed; the new tool's description steers agents
  to `fetch` first. Removing webfetch would need a config edit for no gain.

## Addendum (same day): hybrid escalation design

A design review compared the plugin tool against skill + instruction routing
(teaching the agent to run the CLIs itself). The two fail in opposite places:

- The plugin automates the mechanical decisions (empty → next hop, bot-wall
  marker → next hop) but cannot judge content quality. When a result is
  incomplete but not blocked (TinyFish lost a SparkFun section, tab collapse
  on Strands), the agent could not force a different extractor — a re-call
  ran the same fixed chain.
- A skill gives the agent judgment on incomplete results and makes novel
  failures (auth expiry, credit exhaustion) visible, but the happy path
  stops being free: routing turns per fetch, raw CLI output in context, and
  the skill must load to matter.

Decision (user choice): hybrid. Kept the plugin as the default path and
added:

1. `backend` parameter on `fetch` (`tinyfish` / `firecrawl` / `tavily`). A
   forced backend does not fall through; its failure reports the cause. One
   live bug found and fixed: the host's multi-value enum is
   `Schema.Literals([...])`, not `Schema.Literal("a", "b")` — the latter
   validated only the first value. Verified live on MDN: forced tinyfish and
   forced firecrawl both returned content.
2. `dot_agents/skills/web-fetch/SKILL.md` (deployed to
   `~/.agents/skills/web-fetch/`): signal → action table for incomplete
   results, raw CLI recipes for all harnesses, costs, anti-patterns. It
   registered in OpenCode live, no restart.

### Final decision (same day, supersedes the hybrid)

The user will write a unified fetch CLI that bridges all providers behind
one command. The plugin tool therefore became dead weight with a short
future, and the chain logic belongs in that CLI, not in a plugin. The
plugin (`fetch` and `summarize_url` tools) was removed from the source tree
and from `~/.config/opencode/plugins/`; the server log confirms it no
longer loads. What remains is skill + router only:

`dot_agents/skills/web-fetch/SKILL.md` now routes fetches across the raw
CLIs (tinyfish / firecrawl / tavily / jina / parallel) with the
signal → command table, and its Sources section names the planned unified
CLI. When that CLI lands, the skill's recipe section is the only part to
update. The plugin-API findings (Schema.Literals enum form, content-only
model visibility, tail truncation) stay valid for future plugin work and
live in the project memory and this report.
