---
source:
  - OpenCode v2.4.3 source, tag v2.4.3, packages/core/src and packages/schema/src
  - Release notes at anomalyco/opencode, v2.4.3, published 2026-11-29
captured: 2026-12-01
freshness: check-2027-05
tags: [opencode, subagent, permissions, agents, automation, compaction, question]
---

# OpenCode v2.4.3 subagent, permission, agent-file, and delivery mechanics

Mechanics a mixed-model fleet depends on that the 2026-11-30 entry does not
carry. All read in the v2.4.3 source.

## The `subagent` tool takes a `sessionID` follow-up that can switch the worker

Input: `agent`, `description`, `prompt`, optional `model`
(`providerID/modelID#variant`), optional `sessionID`. A follow-up to a
running child joins its run; a different `agent` switches the child, and the
model becomes `override ?? (switched ? new agent's model : undefined)`. A
follow-up to a non-child session fails. Model resolution for a new child is
`override ?? agent.model ?? parent.model`. A `primary`-mode or `hidden`
agent cannot be a target. Image, video, and decision models are rejected.
The tool description lists the agents the caller is allowed to spawn,
excluding hidden and permission-denied ones.

## Permission rules: two different defaults

Rules match by wildcard, last match wins. When no rule matches, the effect is
`ask`. Every agent additionally starts seeded with `* allow`, plus
`read *.env → ask`, `read *.env.* → ask`, `read *.env.example → allow`, and
`skill *@sha256:* → ask`. So a bare agent file allows everything except those
asks. Several resources in one call combine as `deny > ask > allow`. Resource
shapes: `question` → `*`; `subagent` → agent ID; `shell` → raw command text;
`read`, `edit`, `external_directory` → paths with `~` expansion. Deny layers
are monotone. Built-ins: `build` (primary, default) allows `question`;
`general` denies `question` and `subagent`; `explore` is deny-all plus an
allowlist.

## `subagent_depth` counts parent links

```typescript
const limit = Config.latest(entries, "experimental")?.subagent_depth ?? 1
```

The check walks `parentID` links from the calling session. Default 1: only
top-level sessions spawn. Enforced in the tool, at automation creation of a
`{subagent}` target, and in Code Mode `agent()`.

## Agent markdown frontmatter: unknown keys are dropped

Allowed keys: `name` (sets the ID), `variant`, `model`, `request`
(`{headers, body}`), `system` (the body replaces the harness prompt),
`description`, `mode` (`subagent`/`primary`/`all`; `mode(s)/*.md` default
primary), `hidden`, `color`, `steps`, `disabled`, `permissions`. Unknown keys
are logged and dropped; a file with unknown keys and none of `permissions`,
`request`, `system`, `disabled` is read as legacy V1. The config `agents`
block overrides any field for any agent and `disabled: true` removes one.

## `steps` caps an agent's LLM steps

`steps: N` in the agent file makes every tool call fail with "Tools are
disabled after the maximum agent steps" once step N is reached
(`session/runner/llm.ts:263`, `session/runner/step.ts:123`). A runaway-worker
circuit breaker without the `interrupt` tool.

## Automation prompt delivery: skip, steer, or deliver

Last delivered message still pending → outcome `skipped`, session woken
again. Turn running, nothing pending → `steer` into the running turn. Idle →
normal delivery. Missed timer slots are skipped with the phase kept; a missed
`at` fires once on resume. An `InvalidError` (vanished target, moved
project, dead creator) pauses the automation with the reason. Minimums:
prompt `every` ≥ 1 minute, code ≥ 15 seconds, cron ≤ once per minute.
`automations: false` in config removes the automation tools (default true).
Run-child adoption of a `{subagent}` target requires the same parent, agent,
project, location, and permissions.

## Compaction knobs and `compaction_jobs`

Config `compaction`: `auto`, `background` (default true), `keep.tokens`,
`buffer` (`"20%"` or tokens). The experimental `compaction_jobs` flag writes
a session's subagent session IDs and running background jobs into compaction
checkpoints, so the agent can still continue them after compacting.

## The `question` tool: dismissal is a failure

A user dismiss fails the tool with `CancelledError`, "The user dismissed this
question". Input is a non-empty question array; answers return as
`"question"="answer"` pairs. Permission action `question`, resource `*`.
v2.4.3 mobile push notifications carry question and answer details.

## Scope

OpenCode v2.4.3, newest release as of 2026-12-01 (repo moved to
`anomalyco/opencode`). v2.4.3 release notes add: Desktop Automations view
with per-session wake targets and pause/resume/delete, mobile push details,
the agent `name` frontmatter, the `machines` flag, and gzip request bodies.

## Sources

- `/tmp/opencode/oc-src`, tag `v2.4.3`:
  `packages/core/src/tool/plugin/subagent.ts`,
  `packages/core/src/session/subagent-depth.ts`,
  `packages/core/src/permission/policy.ts`,
  `packages/schema/src/agent.ts`,
  `packages/schema/src/config/agent.ts`,
  `packages/core/src/config/plugin/agent.ts`,
  `packages/core/src/plugin/agent.ts`,
  `packages/schema/src/config/compaction.ts`,
  `packages/schema/src/config/flag.ts`,
  `packages/core/src/tool/plugin/session-search.ts`,
  `packages/core/src/tool/plugin/question.ts`,
  `packages/core/src/automation.ts`,
  `packages/core/src/session/runner/llm.ts`,
  `packages/core/src/session/runner/step.ts`.

## See also

- `2026-11-30-orchestrator-capability-map.md` — flags, unattended grants,
  goal loop
- `docs/reports/2026-12-01-opencode-orchestrator-complement.md` — the full
  verification report
