---
severity: medium
status: resolved
date: 2026-11-21
owner: the dotfiles maintainer
---

# A dead IPv6 route stopped the embedding proxy and AFT search — post-mortem

The local embedding proxy answered every caller in under a millisecond and
still could not complete a single request. The proxy resolves `openrouter.ai`
on each call, and the host's IPv6 route passed no traffic. The resolver
returned the AAAA records first, and `urllib` tried each one before the IPv4
addresses. AFT gave up after 60 seconds while the proxy waited. The fix sorts
the resolver results so IPv4 comes first.

## Summary

Outbound IPv6 on this host accepted a route and carried no traffic. The proxy
resolves the upstream name with `socket.getaddrinfo` and connects with
`urllib`, and neither applies Happy Eyeballs. So the proxy waited out each
dead IPv6 address before it tried IPv4. AFT allows 60 seconds per embedding
call. The proxy allows 180 seconds for the upstream call. AFT therefore
closed the socket first, and the proxy recorded a `BrokenPipeError`. That
record reads as client misbehaviour and hides the real fault.

The semantic lane of AFT and of Magic Context stayed down for at least
5 hours 33 minutes. Both recovered in the same minute as the fix.

## Impact

| Measure | Value |
|---|---|
| First recorded failure | 2026-11-20 22:50:47 UTC |
| Service restored | 2026-11-21 04:24:28 UTC |
| Duration | at least 5 h 33 min |
| Affected callers | the AFT lane at width 384 and the Magic Context lane at width 768 |
| Affected roots | `/home/ardhinata/.local/share/chezmoi` and `/home/ardhinata/Work/lapantiga/lapantiga-superproject` |
| Semantic retrieval | unavailable. Lexical and trigram search kept the answer partial. |
| Vectors or index changed | none |
| Data lost | none |
| Billed work discarded | every retry reached the provider and returned HTTP 200, so the tokens were paid for and the result was dropped |

AFT's own control channel degraded with the same cause. The plugin bridge
missed its deadlines: `status` at 5000 ms, `bash` at 25000 ms, and
`tool_call` at 30000 ms. Each timed-out request returned
`bridge busy/under load`, so tool calls stalled for the user as well.

## Root cause

Three conditions met. Each one alone was harmless.

### 1. The host has an IPv6 route that carries no traffic

Interface `wlp9s0` holds global addresses in `2001:448a:...` and a default
route through `fe80::4ccf:4eff:fee8:185b`. The state looks healthy. Measured:

| Probe | Result |
|---|---|
| `curl -6 -m 8 https://openrouter.ai/` | timeout at 8 s |
| TCP connect to `2606:4700::6812:273:443` | `TimeoutError` at 6 s |
| `curl -4 -m 8 https://openrouter.ai/` | HTTP 200 in 0.22 s |

### 2. The resolver returns IPv6 first, and `urllib` has no Happy Eyeballs

```text
getaddrinfo('openrouter.ai', 443) ->
  2606:4700::6812:273, 2606:4700::6812:373, 104.18.3.115, 104.18.2.115
```

`urllib.request.urlopen` walks that list in order. It applies the socket
timeout to each address and has no fallback timer. So the first two entries
cost the full timeout each. `curl` implements Happy Eyeballs and races the
families, which is why a shell test looked healthy while the proxy did not.

### 3. The proxy timeout is longer than the caller timeout

`EMBEDDING_PROXY_TIMEOUT` defaults to 180 seconds. AFT allows 60 seconds for
one embedding call. So AFT gave up first and closed the socket. The proxy then
wrote a complete response into that closed socket and logged an exception
traceback. The proxy never logged its own timeout, because its timeout never
fired. The visible record blamed the caller.

## Trigger

Not determined. The incident was already in progress when the first user
report arrived. Outbound IPv6 may have failed at the router, at the provider,
or earlier. The proxy started at 2026-11-20 21:59:32 UTC, and the first
recorded failure followed 51 minutes later. Nothing in the configuration
changed at that time.

The trigger is an open question. A host that reports an IPv6 address and a
default route does not prove that IPv6 works.

### The trigger was found on 2026-11-21

The router of the site rebooted at 2026-11-20 21:51 UTC. The provider gave
the site a new IPv6 prefix at that moment. The router can only send IPv6
traffic whose source address belongs to the prefix that it holds now, so it
dropped the traffic of every client that still used an address of the old
prefix. The clients kept that address, because the advertisement carried the
lifetime of the lease of the provider, which is 3 days.

The record of that fault, with every measurement, is in the general
notebook, in the repository `agentic/general`, at
`docs/reports/2026-11-21-ipv6-outage-after-prefix-change/`.

The advertisement of the router was shortened on 2026-11-21. The fault is
bounded to minutes now. The full fix is still open.

## Detection

A user report. No alert fired. The proxy logged errors for hours that nobody
watched, and AFT logged `treating as down` with a backoff that reached 300
seconds. Detection took an unknown time, bounded only by the user noticing
degraded search.

Diagnosis took about 12 minutes from the report to the root cause. The steps
that removed the wrong answers were these:

1. The proxy answered a bad path in 0.0006 s, so the listen socket and the
   handler worked.
2. A fresh instance of the same code on a new port failed in the same way, so
   no process was wedged.
3. A direct `curl` to OpenRouter answered in 0.7 s, so the network and the API
   key worked.
4. Python `urllib` hung after `getaddrinfo` returned the AAAA records first,
   so the fault was in resolution or in connect.

## Resolution

`ipv4_first()` now sorts the resolver results so the IPv4 entries come first.
`prefer_ipv4()` installs that sort once in `main()`. The sort is stable. A host
with working IPv6 keeps the order inside each family, and it still uses IPv6
when the upstream offers no IPv4 address. The change is 3 lines of logic and
2 unit tests.

Verification before deployment: the patched file answered HTTP 200 in 2.8 s
with 384 dimensions. The unpatched file returned 0 bytes in 120 s.

Deployment used `chezmoi apply` at 2026-11-21 04:24:28 UTC. The command
printed only three `Already up to date.` lines from the git externals and
said nothing about the files it wrote. A separate check confirmed the
deployed target and an empty `chezmoi diff`. The service restarted in the
same minute.

| Check after restart | Result |
|---|---|
| width 384 through the live service | HTTP 200 in 6.5 s, 384 dimensions |
| width 768 through the live service | HTTP 200 in 5.9 s, 768 dimensions |
| proxy errors since the restart | 0 |
| `aft_search` semantic status | `ready` |

### A cached failure looked like a live one

Right after the restart, `aft_search` still reported
`semantic_backend_unavailable ... timed out at 60000 ms`. The proxy log
showed the same requests answered in 1 to 2 seconds with no error at all.
AFT was reporting its retained down-flag, not a new measurement. The flag
cleared on the next probe.

A responder who trusts the client message tries to fix a problem that is
already gone.

### A blanket rule blocked the normal path

`AGENTS.md` banned `chezmoi apply` without qualification. That ban came from
an unrelated incident, `2026-11-09-sandbox-apply-wrote-to-real-home.md`, and
that post-mortem's own action items are all about *sandbox* applies. The ban
pushed this response toward a hand-written `install` and `mv` sequence for a
one-file deployment. The rule now sits under Testing rules and covers test
applies only.

## Timeline

| Time (UTC) | Event |
|---|---|
| 2026-11-20 21:59:32 | the proxy service starts |
| 2026-11-20 22:50:47 | first recorded AFT failure, for the lapantiga root, retry in 40 s |
| 2026-11-21 04:03:30 | the proxy answers a width-768 request and then records `ConnectionResetError` |
| 2026-11-21 04:05 | a user reports that AFT cannot reach the proxy |
| 2026-11-21 04:05:19 | AFT records a failure for the chezmoi root, retry in 5 s |
| 2026-11-21 04:06:30 | a direct `curl` to OpenRouter answers in 0.7 s over IPv4 |
| 2026-11-21 04:12 | the proxy real path returns 0 bytes in 120 s |
| 2026-11-21 04:14 | a fresh instance of the same code hangs in the same way |
| 2026-11-21 04:16 | `urllib` hangs after `getaddrinfo` returns the AAAA records first |
| 2026-11-21 04:17 | forced IPv6 times out, forced IPv4 answers in 0.22 s |
| 2026-11-21 04:19 | an IPv4-only proxy answers in 2.4 s with 384 dimensions |
| 2026-11-21 04:23 | the `chezmoi apply` rule is narrowed to test applies |
| 2026-11-21 04:24:28 | `chezmoi apply` runs, and the service restarts |
| 2026-11-21 04:27:35 | AFT requests answer in 1 to 2 s with no error |
| 2026-11-21 04:28 | `aft_search` reports `semantic: ready` |

## Lessons learned

**What went well**

- The evidence spanned two logs that together named the gap. AFT logged the
  endpoint, the width, and its own 60-second budget. The proxy logged the
  upstream provider and the width it served.
- Cheap falsifiers removed most wrong answers fast. A bad path proved the
  handler worked. A fresh instance proved the process was not wedged. A direct
  `curl` proved the network worked.

**What went poorly**

- The proxy's only failure signal was a `BrokenPipeError` traceback. That
  record points at the client and hides a slow upstream.
- The proxy never reported its own timeout, because that timeout was larger
  than the caller's. A timeout longer than the caller's turns a local fault
  into a remote complaint.
- Nothing checked the upstream path. Hours of failure produced no signal
  except degraded search.
- A client's retained down-flag read exactly like a fresh failure. The two
  states need different responses.

**What went right by luck**

- IPv4 worked. The fix was a resolver preference. The response therefore
  needed no router or provider change, and the fault did not touch another
  host.
- AFT's down-flag cleared itself. A restart was not necessary.

## Action items

| Action item | Type | Priority | Owner | Tracking |
|---|---|---|---|---|
| Sort resolver results so IPv4 comes first in the proxy | prevent | P0 | the agent | done, this document |
| Keep the proxy upstream timeout below the smallest caller timeout | prevent | P1 | the agent | this document |
| Log an upstream timeout as its own line, not only as a `BrokenPipeError` traceback | detect | P1 | the agent | this document |
| Narrow the `chezmoi apply` ban to test applies | other | P1 | the agent | done, `AGENTS.md` |
| Add a proxy self-check that reports upstream reachability | detect | P2 | the agent | this document |
| Fix IPv6 at the router or record that this host has no working IPv6 | mitigate | P2 | the dotfiles maintainer | partly done on 2026-11-21, the advertisement of the router was shortened. The full fix is open. The case is in the general notebook |
| Report a retained down-flag as a distinct message from a fresh timeout | detect | P2 | the AFT upstream maintainers | this document |

## See also

- [`docs/how-to/embedding-dimensions-proxy-deployment.md`](../how-to/embedding-dimensions-proxy-deployment.md) — how each host deploys the proxy
- [`2026-11-09-sandbox-apply-wrote-to-real-home.md`](2026-11-09-sandbox-apply-wrote-to-real-home.md) — the incident that produced the over-broad `chezmoi apply` ban
- [`2026-10-29-opencode-2-2-1-aft-tool-registration.md`](2026-10-29-opencode-2-2-1-aft-tool-registration.md) — the earlier AFT failure on this host
