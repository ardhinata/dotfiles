// URL fetching with a CLI fallback chain, standing in for the native webfetch.
// Per-tool scores behind the chain order: docs/how-to/webfetch-benchmark/ in the dotfiles repo.
//   TinyFish  — free on the Hobby plan, renders JS (only tool that fully reads the MDN SPA), keeps code fences.
//   Firecrawl — passes the Anubis proof-of-work wall, renders JS; 1 credit per scrape.
//   Tavily    — passes Anubis, fastest and cleanest of the suite.
// Jina is left out: it ties the native baseline (2.5/5) and strips code fences.
// Parallel is a separate digest tool: it condenses every page server-side (~1 KB), so it cannot fetch full text.
import { Plugin } from "@opencode/plugin"
import { Schema } from "effect"
import { execFile } from "node:child_process"

const TIMEOUT_MS = 30_000
const MAX_BUFFER = 64 * 1024 * 1024

// Bot-wall pages are tiny; a small response carrying one of these markers is a
// block, not content. Markers cover Anubis (OpenWrt), Cloudflare, and the
// Parallel deny page seen in the 2026-12-01 benchmark run.
const BOT_WALL = /anubis|making sure you'?re not a bot|just a moment|jschallenge|oh noes! access denied/i

function run(cmd: string, args: string[]): Promise<string> {
  return new Promise((resolve) => {
    execFile(cmd, args, { timeout: TIMEOUT_MS, maxBuffer: MAX_BUFFER }, (_err, stdout) => resolve(String(stdout ?? "")))
  })
}

function blocked(text: string): boolean {
  const t = text.trim()
  return t.length === 0 || (t.length < 2048 && BOT_WALL.test(t))
}

function tinyfishText(stdout: string): string {
  try {
    const first = JSON.parse(stdout)?.results?.[0]
    return typeof first?.text === "string" ? first.text : ""
  } catch {
    return ""
  }
}

const CHAIN = [
  { name: "tinyfish", argv: (url: string) => ["fetch", "content", "get", "--format", "markdown", url], text: tinyfishText },
  { name: "firecrawl", argv: (url: string) => ["scrape", url], text: (stdout: string) => stdout },
  { name: "tavily", argv: (url: string) => ["extract", "--format", "markdown", url], text: (stdout: string) => stdout },
]

export default Plugin.define({
  id: "webfetch-chain",
  setup: async (ctx) => {
    await ctx.tool.transform((tools) => {
      tools.add({
        name: "fetch",
        options: { codemode: false },
        description:
          "Fetch a URL and return the page as markdown with navigation chrome stripped. " +
          "Preferred over webfetch: it renders JavaScript, passes anti-bot challenges such as Anubis, " +
          "and keeps code fences and tables intact. It walks TinyFish → Firecrawl → Tavily and the " +
          "first content line names the backend that answered. When a result is incomplete " +
          "(missing section, collapsed code tabs), call again with backend set to force a different extractor.",
        input: Schema.Struct({
          url: Schema.String,
          backend: Schema.optional(Schema.Literals(["tinyfish", "firecrawl", "tavily"])),
        }),
        output: Schema.Struct({ backend: Schema.String, url: Schema.String, bytes: Schema.Number }),
        execute: async ({ url, backend: forced }) => {
          const hops = forced ? CHAIN.filter((hop) => hop.name === forced) : CHAIN
          let backend = ""
          let text = ""
          let reason = forced ? "it returned nothing" : "every backend returned nothing"
          for (const hop of hops) {
            text = hop.text(await run(hop.name, hop.argv(url)))
            backend = hop.name
            if (!blocked(text)) break
            if (text.trim().length > 0) reason = `${hop.name} hit a bot wall`
          }
          if (blocked(text)) {
            throw new Error(
              forced
                ? `${url}: backend ${forced} failed (${reason}). Pass a different backend, or omit it for the full chain.`
                : `${url}: every fetch backend failed (last: ${backend}, ${reason}). The page is likely bot-protected.`,
            )
          }
          // The model reads content only, and large outputs get truncated from
          // the tail, so the backend marker rides at the top: it tells the agent
          // which hop answered and whether a Firecrawl credit was spent.
          return { output: { backend, url, bytes: text.length }, content: `backend: ${backend}\n\n${text}` }
        },
      })

      tools.add({
        name: "summarize_url",
        options: { codemode: false },
        description:
          "Fetch a URL through Parallel AI and return a condensed digest (~1 KB) distilled from the page. " +
          "Use it only when a short answer distilled from the page is enough: Parallel condenses server-side, " +
          "rewrites link text, and loses structure, so it is wrong for full text, code, or tables. " +
          "Costs Parallel credit per call.",
        input: Schema.Struct({ url: Schema.String }),
        output: Schema.Struct({ url: Schema.String, bytes: Schema.Number }),
        execute: async ({ url }) => {
          const digest = await run("parallel-cli", ["fetch", "--full-content", url])
          if (!digest.trim()) throw new Error(`${url}: parallel-cli returned nothing.`)
          return { output: { url, bytes: digest.length }, content: digest }
        },
      })
    })
  },
})
