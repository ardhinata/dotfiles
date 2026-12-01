# Web Verification — OpenCode Tools

The web tools on this host, for the shared rule
`~/.agents/rules/web-verification.md`.

- `websearch` — web search. It takes no per-call parameters.
- `webfetch` — fetch a URL as text, markdown, or HTML.

This host has many model providers configured, so a search is practically
free. Do not skip a search to save cost. For a host or tooling problem, send
the search first, then verify the result on this machine.

## Web page fetches

Check the CLI first: `webfetch` is the weak default (no main-content
extraction, no JavaScript rendering, no Anubis support). For any web page
fetch, load the `web-fetch` skill (`~/.agents/skills/web-fetch/`) and run its
first recipe, `tinyfish fetch content get --format markdown <url>`, before
touching `webfetch`. Use `webfetch` only when no fetch CLI is installed.
