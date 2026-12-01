---
date: 2026-12-01
scope: OpenCode v2.4.3, the running version and the newest release
status: draft
---

# Orchestrator verification pass and complement

## Summary

This pass verified the 2026-11-30 reports and the 2026-12-01 plan against the
v2.4.3 source, and filled the gaps they left. No claim in those documents
failed. Three claims needed a refinement, and this pass adds nine mechanics
the reports did not cover:

1. The full parameter surface of the `subagent` tool, including the
   `sessionID` follow-up that can switch the agent or model of a running
   worker.
2. The permission rules an orchestrator or a worker file needs, with the exact
   action names, resource shapes, and the two different defaults.
3. The exact `subagent_depth` algorithm, and the fact that this host sets it
   to 2.
4. The full agent-file frontmatter surface, including the silent drop of
   unknown keys.
5. The `steps` cap as a runaway-worker circuit breaker.
6. The compaction knobs, and the `compaction_jobs` flag that carries subagent
   IDs across a compaction.
7. The `session.search` and `session.read` parameter surface for watching a
   worker mid-run.
8. The dismissal branch of the `question` tool.
9. The delivery state machine of an automation prompt, stated precisely.

The version is unchanged: v2.4.3, published 2026-11-29, is the newest
release. The repository now lives at `anomalyco/opencode`.

## Version check

`opencode --version` on this host reports v2.4.3. The GitHub releases list at
`anomalyco/opencode` has v2.4.3 as its newest entry, published 2026-11-29
19:38 UTC. The clone at `/tmp/opencode/oc-src` is at tag `v2.4.3`. Every
statement in the 2026-11-30 reports therefore still names the running
version. One cosmetic change: the repository moved from `sst/opencode` to
`anomalyco/opencode`; old `sst` links redirect.

## Verdicts on the plan's constraints

Each bullet in the plan's "Existing constraints" was checked against the
source at tag v2.4.3.

| Plan claim | Verdict | Evidence |
|---|---|---|
| A prompt action can target an existing session, which keeps its own tools | Holds | `automation.ts` delivers to `to.session`; live run 2026-11-30 |
| The target session must sit in the same project | Holds | `automation.ts:403`, `:1086` |
| A worker report wakes the orchestrator as a background result | Holds | `subagent.ts:19-28`; live run |
| `model` takes `providerID/modelID#variant` and wins over the agent file | Holds | `subagent.ts:142`: `override ?? agent.model ?? parent.model` |
| A subagent cannot write memory | Holds | Magic Context limit, unchanged |
| The `question` tool blocks the session until the answer | Holds | `question.ts`; adds the dismiss branch, below |
| A prompt while the last delivery sits pending is skipped | Holds | `automation.ts:579-583` |
| A delivery that reaches a running turn uses steer | Holds | `automation.ts:559` — see the state machine below |
| A session can create its own next automation | Holds | live run; `automation.*` is not in the never-granted list |
| `automations: false` removes the automation tools | Holds | `tool/plugin/automation.ts:55-57`, default true |
| Prompt action interval ≥ 1 minute; code action ≥ 15 seconds | Holds | `automation.ts:134-135`, `:1051-1053` |
| `interrupt` needs `full_codemode` | Holds | cache entry 2026-11-30 |
| `todowrite` needs the `todo` flag; this host has it on | Holds | live config |
| Session search and read need `sqlite_fts`; this host has it off | Holds | `session-search.ts:57`; live config |
| The `experimental` block does not merge across config levels | Holds | cache entry 2026-11-30 |
| The `build` agent allows `question`; `general` denies `question` and `subagent` | Holds | `plugin/agent.ts:60`, `:68-71` |
| A markdown body replaces the harness system prompt | Holds | `config/plugin/agent.ts:176`: `system: body` |
| An agent file's `model` is the fallback; the session model wins | Holds | for a child: `subagent.ts:142`; for the orchestrator session: the picker wins |
| The default ruleset of an agent file allows every action | Holds, refined | see "Permission rules" below |

## The subagent tool's full surface

`packages/core/src/tool/plugin/subagent.ts` defines the input schema:

| Parameter | Type | Meaning |
|---|---|---|
| `agent` | string, required | The agent ID. A `primary`-mode agent fails with "cannot run as a subagent". |
| `description` | string, required | 3-5 word label; becomes the child session title. |
| `prompt` | string, required | The task. A new child gets the prefix "You are a subagent spawned by another session." |
| `model` | string, optional | `providerID/modelID` or `providerID/modelID#variant`. Validated against available chat models; an image, video, or decision model is rejected with a named error. |
| `sessionID` | session ID, optional | Send a follow-up to an existing subagent, running or finished. |

The `sessionID` follow-up is more powerful than the capability map stated.
The follow-up joins the current run of a running child. It can also switch
the child: passing a different `agent` switches the child's agent, and the
model resolution becomes `override ?? (switched ? new agent's model :
undefined)`, so the child keeps its model unless the caller names a new agent
or model (`subagent.ts:126-140`). A follow-up to a session that is not a
child of the caller fails with "is not a child of the current session".

The tool's context hook appends an "Available subagents" list to the tool
description. The list excludes hidden agents and every agent the current
agent's permission rules deny for the `subagent` action
(`subagent.ts:211-238`). A worker that denies `subagent` therefore also sees
no fleet in its tool description, not just a deny error at call time.

## Permission rules an orchestrator needs

`packages/core/src/permission/policy.ts` and `schema/src/agent.ts` fix the
semantics:

- Rules match by wildcard on action and resource, last match wins
  (`policy.ts:78-83`).
- When no rule matches at all, the effect defaults to `ask` (`policy.ts:108`).
  This is the fallback, not the seed.
- Every agent, including one from a bare markdown file with no `permissions`
  block, starts with a seeded ruleset (`schema/src/agent.ts:47-63`):
  `{ action: "*", resource: "*", effect: "allow" }`, then
  `skill *@sha256:* → ask`, `read *.env → ask`, `read *.env.* → ask`,
  `read *.env.example → allow`. So the plan's claim holds: a file with no
  permissions allows `question` and `subagent`, and asks only on `.env`
  reads and versioned MCP skills.
- When one call names several resources, the effects combine as
  `deny > ask > allow` (`policy.ts:112-117`).
- Only `read`, `edit`, and `external_directory` are path actions; their
  resources get `~` and `$HOME` expansion at load. `shell` resources are raw
  command text. `question` resources are `*`. `subagent` resources are agent
  IDs (`subagent.ts:102-109`).
- Deny is monotone: a `restrict` layer of denies cannot be undone by a later
  allow (`policy.ts:62-68`). Permission rules from config files load into the
  deny layer when configured as such; agent-file rules push onto the agent
  ruleset in order.

Built-in agents (`packages/core/src/plugin/agent.ts`):

| Agent | Mode | Permissions |
|---|---|---|
| `build` (default) | primary | allows `question` |
| `general` | subagent | denies `question`, denies `subagent` |
| `explore` | subagent | denies all, then allows shell, grep, glob, webfetch, websearch, read, external_directory; asks on `.env` reads; denies `subagent` |
| `compaction`, `title`, `summary` | primary, hidden | `title` and `summary` deny all |

A worker file that needs the `general` shape copies it:
`{ action: question, resource: "*", effect: deny }` and
`{ action: subagent, resource: "*", effect: deny }`. The six pinned variant
files in `dot_config/opencode/agents/` already carry exactly these two rules.

## subagent_depth

`packages/core/src/session/subagent-depth.ts` implements the check:

```typescript
const limit = Config.latest(entries, "experimental")?.subagent_depth ?? 1
let current = parent
for (let depth = 0; depth < limit; depth++) {
  if (!current.parentID) return undefined   // spawn allowed
  current = yield* sessions.get(current.parentID)
}
return limit                                // depth reached, spawn denied
```

The default is 1: a top-level session can spawn, a subagent cannot. The limit
counts parent links from the session that calls the tool. With limit 2, a
worker may spawn one nested level.

This host sets `experimental.subagent_depth: 2` in
`~/.config/opencode/opencode.jsonc`. The default ruleset therefore does NOT
keep the fleet flat on this host; only the `subagent` deny rule in a worker
file does. The plan's worker files keep the deny, which is the right control.

Three places enforce the same limit: the `subagent` tool
(`subagent.ts:89-97`), the automation service at creation of a `{subagent}`
target (`automation.ts:267`), and the Code Mode `agent()` global
(`codemode-agents.ts:139`).

## Agent file frontmatter surface

`config/plugin/agent.ts` loads markdown agent files. The allowed keys are
`name`, `variant`, and the fields of `ConfigAgent.Info`
(`schema/src/config/agent.ts`):

| Key | Meaning |
|---|---|
| `name` | Sets the agent ID. Added in v2.4.3. Without it the ID derives from the path under `agents/`. |
| `variant` | Legacy model variant key. |
| `model` | `providerID/modelID(#variant)`. The fallback for this agent. |
| `request` | `{ headers, body }` merged into the provider request. |
| `system` | The markdown body lands here and replaces the harness prompt. |
| `description` | Shown in agent pickers and tool descriptions. |
| `mode` | `subagent`, `primary`, or `all`. Files under `mode/modes/*.md` default to `primary`; files under `agent(s)/**` default to `subagent`. |
| `hidden` | Excludes the agent from pickers, from the tool's available list, and from automation `{subagent}` targets. |
| `color` | `#rrggbb`. |
| `steps` | Positive int. A hard cap on LLM steps for this agent. |
| `disabled` | Boolean. |
| `permissions` | Ruleset, as above. Path-action resources get `~` expansion. |

Two traps the reports did not name:

- Unknown frontmatter keys are logged as "ignored unsupported agent fields"
  and dropped (`config/plugin/agent.ts:166-169`). A typo in `permission` or
  `model` silently produces a default. A file with unknown keys and none of
  `permissions`, `request`, `system`, `disabled` is read as a legacy V1 file
  and goes through migration instead.
- The config `agents` block in `opencode.jsonc` can override any of these
  fields for any agent, including built-ins, and `disabled: true` removes an
  agent entirely (`config/plugin/agent.ts:74-105`). This host already uses
  the mechanism for `agents.title.model`.

## The steps cap

`schema/src/config/agent.ts` defines `steps`, and the runner enforces it:
`session/runner/llm.ts:263` marks the limit reached when
`step >= agent.info.steps`, after which `session/runner/step.ts:123` answers
every tool call with "Tools are disabled after the maximum agent steps". A
worker file with `steps: 40` therefore cannot run away: the model must wrap
up its report with its tools gone. Neither report mentioned this lever. It
bounds the cost of a hung or looping worker without the `interrupt` tool.

## Compaction for a long-running orchestrator

`schema/src/config/compaction.ts` defines the knobs:

| Key | Meaning |
|---|---|
| `auto` | Automatic compaction on or off. |
| `background` | Write the summary in the background as the session nears compaction (default true). |
| `keep` | `{ tokens }` kept when compacting. |
| `buffer` | Free room below the window before compaction, as `"20%"` or a token count. |

This host sets `compaction.auto: false`; Magic Context handles compaction for
primary sessions instead.

One experimental flag matters for a fleet: `compaction_jobs` writes a
session's subagents with their session IDs, and its running background jobs,
into the compaction checkpoints, "so the agent can still continue or account
for them after compacting" (`schema/src/config/flag.ts:31-32`). Without it, a
compacted orchestrator can lose the worker session IDs it needs for
`sessionID` follow-ups. If the orchestrator session ever compacts, turn this
flag on, or keep the ledger file as the source of worker IDs.

## Monitoring a worker mid-run

The reports only covered the idle-time report. The `sqlite_fts` tools also
read a running session:

- `opencode.session.search` lists and searches sessions. `subagents: true`
  includes subagent sessions in a listing (searches include them by
  default); `sessionID` narrows the search to one session; `directory` and
  `scope` bound the project set (`session-search.ts:11-33`).
- `opencode.session.read` reads any session's messages by cursor:
  `sessionID`, optional `messageID` anchor, `direction` of `around`,
  `before`, or `after`, `limit` up to 50, and `full: true` to expose each
  tool call's complete input, output, and error (`session-search.ts:35-50`).

An orchestrator with `experimental.sqlite_fts: true` can read a stuck
worker's transcript mid-run and decide between a steering follow-up
(`subagent` with the worker's `sessionID`) and a kill (`interrupt`). On this
host the flag is off, so the mid-run view is unavailable and the orchestrator
works from reports and the ledger.

## The stop branch details

The `question` tool (`tool/plugin/question.ts`):

- Input is a non-empty array of questions; each carries options, a
  recommended-first label convention, and an optional `multiple`.
- The permission action is `question`, resource `*` (`question.ts:63-68`).
- A dismissal is a failure, not an answer: the tool fails with
  `QuestionTool.CancelledError`, message "The user dismissed this question"
  (`question.ts:32-36`). The orchestrator's stop branch must treat a tool
  failure of this shape as "the user looked and declined", not as a crash.
- The answer reaches the model as
  `User has answered your questions: "q"="a, b"`.
- The v2.4.3 release notes add mobile push notifications that carry question,
  answer, error, and permission details, so the stop branch can reach a user
  who is not at the desk.

## The delivery state machine

`packages/core/src/automation.ts` picks one of three deliveries for a prompt
action aimed at a session:

| Target state | Delivery | Outcome |
|---|---|---|
| Last delivered message still pending | none | run outcome `skipped`; the session is woken again |
| Turn running, nothing pending | `steer` (`automation.ts:559`) | the prompt lands inside the running turn |
| Idle | new turn | normal delivery |

Timer slots missed while an automation could not run are skipped, not
burst-run; the phase is kept (`automation.ts:193-199`). A missed `at` run
fires once, late, on resume (`automation.ts:1248`). A run that fails with an
`InvalidError` pauses the automation and stores the reason as the last
output (`automation.ts:647`); a vanished or moved target session produces
exactly that (`automation.ts:401-403`). A cron trigger must run at most once
a minute (`automation.ts:1062`). A prompt action created without a session
must carry `to` (`automation.ts:1083`).

The `{subagent}` target has extra checks at creation and on run-child
adoption: the agent must exist, be non-hidden, and not primary
(`automation.ts:270-272`); the depth limit applies (`:267`); and an existing
run child is only adopted when it still matches the creator's parent, agent,
project, location, and permissions (`:425-429`). The adoption also requires
the automation to have been created with the session's current agent
(`:279`).

## What the v2.4.3 release notes add

From the release body at `anomalyco/opencode` (published 2026-11-29):

- Automations in Desktop: a sidebar view of all automations across servers,
  the session each one wakes, and pause, resume, and delete controls
  (PRs 66393, 66899). The watchdog becomes visible without the API.
- Mobile push notifications now carry question, answer, error, and permission
  details (PR 66451).
- The `name` frontmatter field for agent files (PR 67051), confirmed in the
  loader.
- `agent()` and `llm()` with optional JSON Schema output behind
  `codemode_agents`, and native Windows machine worker support behind the
  `machines` flag (PRs 66278, 66912).
- Claude Agent subagent processes stop once the subagent goes idle
  (PR 66229).

There is no `/costs` command in the v2.4.3 core. Session cost totals exist in
`session/stats.ts`; a fleet's budget therefore shows per session, not as one
command.

## Errata and refinements for the earlier documents

- `2026-11-30-opencode-orchestrator-capability-map.md`: the row "Continue a
  worker" now has its full semantics (agent and model switching, child-only
  check). The row "Pin a model per role" gains the `name` key and the
  unknown-key trap. The "What I did not verify" list still stands: this pass
  read source only, and ran no live plugin.
- `2026-11-30-opencode-automation-command.md`: the "Permission needs input"
  open item stays open; nothing in this pass reproduces or explains it. The
  run-child adoption gains five new failure conditions. The trigger table
  gains the cron once-per-minute limit.
- `2026-12-01-native-orchestrator-vulnerability-hunt.md`: three refinements.
  First, the default ruleset wording: a bare agent file allows everything
  through the seeded `* allow`, while `ask` is only the fallback for a
  ruleset with no matching rule at all. Second, the fan-out claim is now
  load-bearing: this host sets `subagent_depth: 2`, so the worker `subagent`
  deny is the only thing keeping the fleet flat. Third, the worker files
  should consider `steps:` as a cost cap, and the orchestrator should keep
  worker session IDs in the ledger, because `compaction.auto` is off here and
  `compaction_jobs` is not enabled.

## What remains unverified

Carried from the capability map, unchanged:

- `ctx.attention.notify` from a live plugin.
- The `question` tool with a real TUI client attached.
- The `/goal` loop driving a fleet.

New from this pass:

- The `steer` delivery was read in source (`automation.ts:559`) but not
  observed live; the 2026-11-30 run only observed the `skipped` branch.
- The `steps` cap was read in source and in its tests' vicinity, not observed
  on a live worker.

## Environment

| Item | Value |
|---|---|
| Harness | OpenCode v2.4.3, release build, newest release as of 2026-12-01 |
| Host | Linux, `chezmoi` dotfiles repository |
| Source | `/tmp/opencode/oc-src`, tag `v2.4.3` |
| Upstream | `anomalyco/opencode` (moved from `sst/opencode`) |
| Date | 2026-12-01 |

## Related

- `docs/reports/2026-11-30-opencode-orchestrator-capability-map.md`
- `docs/reports/2026-11-30-opencode-automation-command.md`
- `docs/plans/2026-12-01-native-orchestrator-vulnerability-hunt.md`
- `.agents/docs/cache/opencode-harness/2026-12-01-orchestrator-complement.md`
- `docs/reports/2026-11-07-subagent-memory-orchestrator-handback.md`
