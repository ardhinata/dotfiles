---
status: draft
goal: Rebuild OpenRouter-style per-step metrics for OpenCode locally, with a container stack that runs only during deep debugging
owner: ardhinata
last-updated: 2026-11-21
---

# Add on-demand local observability for OpenCode sessions

## Goal

Give an OpenCode session the metrics that OpenRouter reports per request, without
a hosted router and without an always-on service. The default state costs
nothing. A debugging session starts a local container stack, captures traces,
and stops it again.

## Scope

- In: per-step tokens, notional cost, model, provider, latency, tool calls,
  retries, sessions, and prompt or response content when wanted.
- In: one light backend for routine debugging, one full backend for deep work.
- In: a plugin path that is inert until an environment variable enables it.
- Out: alerting, long-term retention, multi-user access, and remote collection.
- Out: changing the current model routing. The internal MiniMax decision stays
  separate.

## Existing constraints

- The container runtime is `podman` 6.2.0. `/usr/bin/docker` is a Podman shim,
  so use `podman` directly. Compose provider is `podman-compose` 1.6.0.
- The host has 30 GiB RAM and 155 GB free on `/`.
- The repo is the chezmoi source. Config edits land in `dot_config/` and reach
  `$HOME` only through `chezmoi apply`, which needs separate approval.
- OpenCode is 2.1.4. The plugin API is V2.
- The `minimax-coding-plan` model entry reports cost `0`. OpenCode therefore
  reports `$0` for plan traffic. A real cost column must be computed from
  tokens and a price table.
- Prompt text is sensitive. Any backend that stores prompts must bind to
  loopback and keep its volume local.

## Research findings

### What OpenRouter reports, and the local source

| OpenRouter field | Local source |
|---|---|
| prompt, completion, reasoning, cached tokens | `session.step.ended` event, or `tokens` in `opencode.db` |
| cost | OpenCode's estimate, which is `0` for the plan |
| latency | step start and end timestamps |
| model, provider | step event fields |
| tool call, arguments, result | `session.tool.*` events |
| retries | `session.retry.scheduled` |
| session totals | `session.usage.updated`, `session.idle` |
| fallback attempts | None. A direct route has one provider |

A third-party measurement of `~/.local/share/opencode/opencode.db` reports
assistant messages with `modelID`, `cost`, and `tokens.input` (uncached),
`tokens.output` (without reasoning), `tokens.reasoning`, and
`tokens.cache.read/write`. Verify these fields before a script depends on them.

### Backend options

| Backend | Containers | Memory | Signals | LLM view | Notes |
|---|---|---|---|---|---|
| Arize Phoenix | 1 | Light | Traces | Native, OpenInference `llm.*` | SQLite default, OTLP HTTP on 6006 and gRPC on 4317, no auth |
| OpenObserve | 1 | 200-600 MB | Traces, metrics, logs | Generic span view, SQL and dashboards | Default retention is 10 years, so set a limit; ingestion needs basic auth |
| Langfuse v4 | 6 | 16 GiB recommended | Traces | Native, generation-level | Needs Postgres 15+, ClickHouse 25.12+, Redis 7 and MinIO; closest to OpenRouter |

### Plugin options

| Plugin | Signals | Content by default | Can be gated off? |
|---|---|---|---|
| `@devtheops/opencode-plugin-otel` | Traces, metrics, logs | Prompt in span `input.value`; model context opt-in | Yes. Inert until `OPENCODE_ENABLE_TELEMETRY` is set |
| `@langfuse/opencode-observability-plugin` | Traces to Langfuse | Prompts, tool input and output, reasoning | No. It loads whenever it is in the config |
| OpenCode native OTEL | AI SDK spans and logs | Full prompt in `ai.prompt.messages`, no switch | Yes, by environment variable |

The gating column decides the design. Only the DEVtheOPS plugin and native OTEL
stay silent when nothing is running. The Langfuse plugin would try to export on
every session unless the config is edited.

## Refined approach

Three tiers, and only the first runs by default.

**Tier 0, always available, no container.** Query `opencode.db` for token and
cost history. Keep the Quota plugin for plan windows. This answers "what did
this task burn", not "where did the latency go".

**Tier 1, routine deep debugging, one container.** Phoenix plus
`@devtheops/opencode-plugin-otel`. The plugin is installed but inert. A
debugging session runs:

```bash
podman compose -f ~/.config/observability/compose.phoenix.yaml up -d
OPENCODE_ENABLE_TELEMETRY=1 \
OPENCODE_OTLP_ENDPOINT=http://127.0.0.1:6006 \
OPENCODE_OTLP_PROTOCOL=http/protobuf \
OPENCODE_DISABLE_LOGS=1 \
opencode
podman compose -f ~/.config/observability/compose.phoenix.yaml down
```

Phoenix ingests traces only. The plugin also sends metrics. Expect failed
metric exports in the OpenCode log, or add the optional collector below. Keep
`OPENCODE_DISABLE_LOGS=1` so log events are not sent.

**Tier 2, full parity, on request.** Langfuse plus its plugin. Start the
Langfuse compose stack, add the Langfuse plugin to the OpenCode config, run the
session, then remove the plugin and stop the stack. This tier is the only one
that gives generation-level cost, reasoning and retry views, and it is the
closest match to OpenRouter's `/generation`.

**Optional collector.** One OTel Collector container can accept all three
signals, drop metrics and logs, and redact prompt attributes before storage.
Add it only if Tier 1 log noise or prompt redaction becomes a problem.

**Cost handling.** Do not trust the `$0` cost field. Compute a notional cost
from step tokens with a small price table, or read plan quota instead. State in
the README that the number is an estimate.

**Data lifecycle.** Use named volumes. `podman compose down` stops the stack
and keeps the data. `down -v` deletes it. Pin the Phoenix image to a published
`version-X.Y.Z` tag.

## Implementation steps

1. Create `dot_config/observability/compose.phoenix.yaml`. Bind both ports to
   `127.0.0.1`. Use a named volume for `PHOENIX_WORKING_DIR`. No secrets.
2. Create `dot_config/observability/README.md` with the start, stop, wipe and
   verify commands, and the cost caveat.
3. Add `@devtheops/opencode-plugin-otel` to the `plugins` list in
   `dot_config/opencode/private_opencode.jsonc`. Pass options for the endpoint
   and protocol. Keep prompt capture off.
4. Run one tool-use session with the stack up. Confirm the trace shows the
   model step, tokens, and tool spans. Confirm the plugin sends nothing when
   the environment variable is unset.
5. Record the actual event and attribute names in the plan, and adjust the
   README.
6. Write the Tier 2 compose file and the plugin toggle procedure only after
   Tier 1 proves useful. Do not pre-build it.
7. Apply the chezmoi change as a separate, approved step.

## Risks and mitigations

- Risk: the community plugin breaks on an OpenCode update. Mitigation: pin the
  plugin version, and keep native OTEL as the fallback.
- Risk: prompt text reaches a backend. Mitigation: loopback binding, no cloud
  endpoint, prompt capture off, and the optional collector for redaction.
- Risk: the Phoenix metric endpoint rejects the plugin's metrics. Mitigation:
  accept the log noise, or add the collector.
- Risk: Langfuse exhausts memory alongside Zed and a browser. Mitigation: keep
  it for short sessions, cap ClickHouse memory, and prefer Tier 1.
- Risk: the notional cost is mistaken for a bill. Mitigation: label it as an
  estimate and point to plan quota.
- Risk: trace data grows on disk. Mitigation: wipe the volume after a session,
  or set a retention limit on the backend.

## Open questions

- Does Phoenix accept the plugin's `/v1/traces` path with `http/protobuf`
  without a collector? Verify in step 4.
- Do the plugin's spans carry cache-read tokens on the Anthropic wire?
- Is a metrics dashboard needed at all, or is per-trace inspection enough?
- Should the stack live under `dot_config/observability/`, or stay in the repo
  docs without deployment?

## Decisions

- 2026-11-21: Use `podman` and `podman-compose`. Docker is a shim on this host.
- 2026-11-21: No always-on collector. Every backend starts on demand.
- 2026-11-21: Tier 1 uses Phoenix because it is one container and renders
  OpenInference `llm.*` spans. Langfuse is the escalation, not the default.
- 2026-11-21: Install the observability plugin but gate it with
  `OPENCODE_ENABLE_TELEMETRY`. A disabled plugin must cost nothing.

## Current status

Draft. Research is complete. No file outside this plan changed. The next
action is step 1, after the user approves the artifact location.
