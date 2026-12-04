# Results: Anubis re-verification

- Date: 2026-12-04
- Scope: URL 1 only, `https://openwrt.org/docs/guide-user/network/traffic-shaping/sqm-details`. This page serves the Anubis proof-of-work wall.
- Method: [../methodology.md](../methodology.md), excerpts from [../ground-truth.md](../ground-truth.md). One run per tool at default settings. No retries.
- Host: macOS work laptop. `curl` to openwrt.org failed twice at the TLS handshake and then returned 200 in 7.3 s, so the site is reachable but flaky here.
- Raw output: `raw/openwrt-sqm-details.*-2026-12-04.*` in this directory.

## Tool versions and auth

| Tool | Version | Auth state |
|---|---|---|
| tinyfish | 0.59.0 | Key in `~/.tinyfish/config.json` |
| firecrawl | 1.30.0 | Stored credentials, 990 of 1,000 credits, concurrency 0/2 |
| tvly | 1.0.2 | Key in `~/.tavily/config.json` |
| jina | 0.1.0 | Key from the shellx store. The API rejected it. |
| parallel-cli | 1.1.0 | OAuth in `~/.config/parallel-web-tools/auth.json` |

## Re-verification

| Tool | 2026-12-01 | 2026-12-04 | Status | Coverage | Latency | Size |
|---|---|---|---|---|---|---|
| tinyfish | blocked | blocked | `blocked` | 0/5 | 8.25 s | 1,091 B |
| parallel-cli | deny page | passes with `--json` | `full` | 5/5 | not timed | 136,239 B |
| `jina read` | blocked | blocked | `blocked` | 0/5 | not timed | 902 B |
| Jina reader curl | not run | passes | `full` | 5/5 | 24.12 s | 74,750 B |
| firecrawl | passed | not re-run | — | — | — | — |
| tvly | passed | not re-run | — | — | — | — |
| native webfetch | challenge page | transport error | `error` | — | — | — |

The native `webfetch` returned a transport error twice, so its row is not a
verdict on Anubis. TinyFish returned the Anubis challenge page, and the exact
title is in the raw file. Parallel returned "Oh noes! Sad Anubis" with
`Access Denied` on its first run, then the real page on every later run.

## Header isolation on the Jina reader

No run below sent an API key.

| Headers sent to `r.jina.ai` | Result | Size |
|---|---|---|
| none | challenge page | 1,090 B |
| `X-Timeout: 60` | challenge page | 1,090 B |
| `X-No-Cache: true` | challenge page | 909 B |
| `X-Return-Format: markdown`, `X-Timeout: 60` | challenge page | 1,481 B |
| `X-No-Cache: true`, `X-Timeout: 60` | real page | 56,166 B |
| all three | real page, 5/5 excerpts | 74,750 B |

The pair `X-No-Cache` and `X-Timeout` passes the wall. `X-Return-Format` changes
the output shape only. Jina prints a warning on the blocked runs. It says the
page may not load fully, and it asks for an explicit timeout.

## Why the Jina CLI cannot pass

`jina read` accepts only `--links`, `--images`, `--json`, and `--api-key`. Its
source builds a fixed header set: `Accept`, `Content-Type`, `X-Md-Link-Style`,
plus link or image headers. It never sends `X-No-Cache` or `X-Timeout`. The
only environment variable it reads is `JINA_API_KEY`. A keyless run returned
the challenge page.

## Parallel CLI on the same wall

The first Parallel run of the day returned the Anubis deny page. Every later
run returned the real page. `fetch` and `extract` behave the same.

| Command | Bytes | Excerpts |
|---|---|---|
| `extract --json` | 68,449 | 5/5 |
| `extract --objective ... --timeout-seconds 120 --max-age-seconds 600 --json` | 11,622 | 1/5 |
| `extract --objective ... --full-content --json` | 79,412 | 5/5 |
| `extract --full-content --json` | 136,239 | 5/5 |
| `extract --full-content --max-age-seconds 600 --timeout-seconds 120 --disable-cache-fallback --json` | 136,239 | 5/5 |
| `extract --full-content` (plain text) | 1,502 | — |
| `fetch --full-content` (plain text) | 1,502 | — |
| `fetch --full-content --json` | 136,239 | 5/5 |

No run held an Anubis marker. Plain output prints about 1.5 KB. The JSON
payload holds the full page, so the 2026-12-01 "digest only" result came from
the renderer, not the server.

### CLI equivalent of the raw API call

| API field | CLI |
|---|---|
| `x-api-key` | Not needed. The CLI uses its stored OAuth credential. |
| `objective` | `--objective` |
| `full_content: false` | Default. Omit `--full-content`. |
| `links: false` | Default. Extract has no links flag. |
| `disable_cache_fallback: false` | Default. Omit the flag. |
| `max_age_seconds: 0` | `--max-age-seconds 600`. The API enforces a minimum of 600. |
| `timeout_seconds: 120` | `--timeout-seconds 120` |

### Cache behaviour

| Check | Result |
|---|---|
| `--max-age-seconds 0` | Server warning: `fetch_policy.max_age_seconds` moved from 0 to the minimum 600. |
| `full_content` in three runs with different flags | Byte-identical, 66,357 characters each |
| Liveness probe on `httpbin.org/get?probe=kq73vx` | The token came back, so the fetcher reaches an uncached origin. |
| Same probe on postman-echo | The token came back. |
| `--disable-cache-fallback` on the Anubis page | No error, same payload |
| `acquired_at` in CLI output | Absent. The CLI returns only `excerpts`, `full_content`, `publish_date`, `title`, and `url`. |

The API has no "always live" switch, and the smallest cache window is 600
seconds. With `disable_cache_fallback: false`, a live fetch that fails returns
stale content from the cache. That rule explains the deny page on the first
run. Set `--disable-cache-fallback`. Then a blocked live fetch fails.

## TinyFish cache and timeout

The CLI exposes `--per-url-timeout-ms` and no `ttl` flag. The API accepts
`ttl: 0` for a live fetch.

| Run | Bytes | Excerpts | Latency |
|---|---|---|---|
| CLI, `--per-url-timeout-ms 110000` | 1,091 | 0/5 | 2.9 s |
| API, `ttl: 0` | 1,090 | 0/5 | 0.8 s |
| API, `ttl: 0` and `per_url_timeout_ms: 110000` | 1,090 | 0/5 | 5.3 s |

Every run returned the Anubis page as a normal result with an empty `errors`
array. The reference lists `bot_blocked` for Cloudflare and Incapsula, and
Anubis is not in that list. The cache was not the cause, because a live fetch
fails the same way.

## The key in the shellx store

The 401 in `raw/openwrt-sqm-details.jina-reader-badkey-2026-12-04.json` came
from a test that captured `shellx env JINA_API_KEY` with `$(...)`. The loader
`dot_shell/env/shellx-env.sh` runs `eval "$_sx_out"`, so the command prints a
statement, not a bare value. The capture kept the prefix. The key remains
unverified, and this fetch needs no key.

## Verdict

Anubis still blocks tinyfish. Jina passes through the reader endpoint with two
headers, and `jina read` cannot. Parallel passes with `--json`, and its plain
output hides the page. The Jina recipe changes from `jina read` to a `curl`
call. The Parallel recipe gains `--json` and `--disable-cache-fallback`.
Firecrawl and Tavily were not re-run.

## Rank order after this run

| Rank | Tool | Anubis | Note |
|---|---|---|---|
| 1 | `tvly extract` | passes | Highest benchmark mean, 4.2 of 5. No JavaScript rendering. |
| 2 | `firecrawl scrape` | passes | Renders JavaScript. One credit per scrape. |
| 3 | `tinyfish fetch content get` | blocked | Best structure, free. Returns the challenge page as a normal result. |
| 4 | Jina reader curl | passes | Keyless, about 24 s, strips code fences. |
| 5 | `parallel-cli extract --json` | passes | Cached, minimum window 600 seconds. |
| 6 | native `webfetch` | no | Baseline 2.5 of 5. |

Ranks 1 and 2 come from the 2026-12-01 suite, because this run did not re-score
Firecrawl or Tavily. The skill now starts with Tavily.
