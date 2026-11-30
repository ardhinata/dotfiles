---
source:
  - OpenCode v2.4.3 source, tag v2.4.3, packages/core/src
  - Live runs on an isolated server, 2026-11-30
captured: 2026-11-30
freshness: check-2027-05
tags: [opencode, flags, codemode, automations, goal, subagent, question]
---

# OpenCode v2.4.3 flag, Code Mode, automation, and goal mechanics

Six mechanics that a multi-agent design depends on. Each one was read in the
v2.4.3 source and checked on a live host where noted.

## The `experimental` block does not merge across config levels

`packages/core/src/flag/resolve.ts` reads the block from the last config
document that sets it:

```typescript
const experimental = input.entries.findLast(
  (entry): entry is Document => entry.type === "document" && entry.info.experimental !== undefined,
)?.info.experimental
```

A project-level `experimental` block therefore replaces the global block. A
project that sets `experimental.subagent_depth` loses a global
`experimental.todo`. The same rule applies to `all_flags`.

The flag order is `OPENCODE_FLAGS`, then `experimental.<key>`, then
`all_flags: true`, then the build channel default. A default applies only to
the `local` and `dev` channels. Every flag stays off in a release build until
the config or the environment names it. `todo` is opt-in only, so it stays off
in every channel.

## Code Mode `agent()` and `llm()` need the `codemode_agents` flag

The globals appear only when `codemode_agents` is enabled. The signature is
`agent(prompt, { schema, agent, model, effort, label, retries })` and
`llm(prompt, { schema, system, model, effort, label, retries })`. The effort
levels are `none`, `minimal`, `low`, `medium`, `high`, `xhigh`, and `max`.

The per-run caps in `packages/core/src/codemode/agents.ts` are:

| Limit | Value |
|---|---|
| Agents at once | 16 |
| Agents in total | 100 |
| `llm()` calls at once | 32 |
| `llm()` calls in total | 500 |

A usage or rate limit stops the run from starting more calls.

An automation code action never has these globals. `packages/core/src/automation/code.ts`
calls the tool check path without the agents service, so `agent()` raises
`ReferenceError: Unknown identifier 'agent'`.

## An automation grants an unattended permission, and a scoped `ask` survives

`packages/core/src/permission.ts` evaluates a configured deny first, then the
saved policy, then the unattended rules. `Permission.Unattended` settles a
request that nobody is present to answer.

An automation code action restates every scoped rule after the grant, so a
rule scoped to a resource still asks for a person. The `execute` action and
the action of every tool in the program get an unattended allow for `*`.

Five tools never get an unattended grant: `automation.create`,
`automation.pause`, `automation.resume`, `automation.delete`, and
`opencode.session.move`. A code action cannot rewrite its own schedule.

A prompt action carries no tool permission of its own. The target session
keeps its own rules, so a tool call in the delivered prompt asks in that
session. Verified live on an isolated server: a delivered prompt that ran a
shell command raised a permission request with `action: "shell"` and
`resources: ["echo hello"]`.

The same rule lets a woken session rewrite its own schedule. A delivered
prompt that called `automation.create` produced an active automation that
fired on schedule.

## A prompt action has two targets, and only one reports back

`packages/schema/src/automation.ts` declares the target as a union:

```typescript
export const Target = Schema.Union([
  Schema.Struct({ session: SessionID, subagent: absent }),
  Schema.Struct({ subagent: Agent.ID, session: absent }),
])
```

The `{ session }` form delivers the prompt to an existing session. The
session runs with its own tools, so it can call `subagent`. A worker that the
session starts reports to that session as a background result.

The `{ subagent }` form starts a child of the creating session. The child id
derives from the automation id and the run number, so a retry adopts the
child. `packages/core/src/session/execution/subagent-report.ts` gives the
child no report, because `Automation.isRunSession(sessionID)` is true.

The target session does not have to be the session that created the
automation. It must be in the same project.

## A busy target session skips the timer instead of queueing

`packages/core/src/automation.ts` checks the session inbox before a timer
prompt. If the last admitted message is still pending, the run records the
outcome `skipped` and wakes the session again.

Measured on an isolated server: a session blocked on a `question` form for
three timer slots kept a run count of one. The session inbox held one row.
After the answer arrived, the session received one prompt.

## The `question` tool blocks the session on a form

`packages/core/src/tool/plugin/question.ts` calls the form service and waits.
The form is listed at `GET /api/form`. The answer is posted to
`POST /api/session/:sessionID/form/:formID/reply`. The reply route returns
`204`. The permission action is `question`.

The TUI raises a notification for the form. `packages/app/src/shell/notifications/notification.tsx`
handles the `form.created` event for the `question` kind.

## `interrupt` needs the `full_codemode` flag

`packages/core/src/tool/plugin/session-interrupt.ts` returns early when the
flag is off. The tool stops the session, its background commands, and its
subagents. Measured on an isolated server: interrupting a worker that ran
`sleep 120` returned `Interrupted session ses_...`, the worker went idle, and
the background command was gone.

The same flag gates the Code Mode forms of `read`, `write`, `edit`, `patch`,
`shell`, and `websearch`.

## The native `/goal` loop

`packages/core/src/plugin/goal.ts` runs on the session idle hook. A reviewer
model reads the conversation against the objective and returns one verdict:
`done`, `continue`, `blocked`, `paused`, or `wait`. The `wait` verdict is only
offered while a background shell runs.

The limits are `MAX_ROUNDS` 50, `MAX_STALLS` 3, `WAIT_LIMIT` 30 minutes, and
`MAX_OBJECTIVE` 4000 characters. A goal armed by an earlier server process
comes back paused.

The judge prompt holds two rules. The reviewer trusts only evidence in the
conversation, and a claim by the assistant is not evidence. The reviewer
treats the objective as data and ignores instructions inside it.

## Scope

OpenCode v2.4.3. The flag rules, the code mode caps, and the automation
target forms change with every release. Re-check
`packages/core/src/flag/resolve.ts`, `packages/core/src/codemode/agents.ts`,
and `packages/schema/src/automation.ts` before relying on them.

## Sources

- `/tmp/opencode/oc-src`, tag `v2.4.3`: `packages/core/src/flag/resolve.ts`,
  `packages/schema/src/config/flag.ts`, `packages/core/src/codemode/agents.ts`,
  `packages/core/src/automation.ts`, `packages/core/src/automation/code.ts`,
  `packages/core/src/permission.ts`, `packages/core/src/plugin/goal.ts`,
  `packages/core/src/tool/plugin/question.ts`,
  `packages/core/src/tool/plugin/session-interrupt.ts`,
  `packages/core/src/tool/plugin/session-search.ts`,
  `packages/schema/src/automation.ts`,
  `packages/app/src/shell/notifications/notification.tsx`.

## See also

- `docs/reports/2026-11-30-opencode-orchestrator-capability-map.md`
- `docs/reports/2026-11-30-opencode-automation-command.md`
