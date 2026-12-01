---
status: draft
severity: minor
---

# The v2.4.3 feature surface for an autonomous orchestrator

## Summary

OpenCode v2.4.3 has every piece for an orchestrator that runs one frontier
agent over a fleet of mixed-model subagents. The native `/goal` loop supplies
the review and decide step. The `subagent` tool supplies the fleet, with a
per-call model override that reaches across providers.

A code action cannot drive a fleet. It runs in a confined Code Mode runtime
without the agents extension, so it cannot start a child. A prompt action that
targets an existing session can. The harness delivers the prompt to that
session, and the session keeps its own tools, including `subagent`.

A live run on 2026-11-30 proved the whole chain. A timer automation woke an
orchestrator session. The session started two workers on two different models
in one turn. Both worker reports arrived. The orchestrator read both reports
and returned one verdict. The same session then created its own next-round
automation, and that automation fired on schedule.

Two gaps remain. A subagent cannot write memory, so the orchestrator writes
it. A model has no notification tool, so the branch that notifies the user
and waits uses the `question` tool.

The findings for the `/automation` command itself are in
`2026-11-30-opencode-automation-command.md`.

## The use case

One orchestrator agent runs on a frontier model. It starts subagents on models
from flash to frontier. Each subagent owns one slice of the work, such as
identifying, verifying, experimenting, or brute-force. The orchestrator reads
the report from each subagent, verifies it, and then chooses one of three
branches:

1. Start another subagent for a follow-up.
2. Update memory, because the subagent cannot.
3. Notify the user, then stop the agent loop until the user answers.

## Capability map

| Need | v2.4.3 mechanism | Source | State |
|---|---|---|---|
| Review and decide after each step | Native `/goal` loop with a reviewer verdict | `packages/core/src/plugin/goal.ts` | Ready |
| Start a worker on a chosen model | `subagent` tool with a `model` parameter | `packages/core/src/tool/plugin/subagent.ts` | Ready, verified live |
| Pin a model per role | `model:` in the agent markdown | `~/.config/opencode/agents/*.md` | Ready, in use |
| Fan-out inside one tool call | Code Mode `agent()` and `llm()` | `packages/core/src/codemode/agents.ts` | Behind a flag |
| Read the report from a worker | `<background-result kind="subagent">` message | `packages/core/src/tool/plugin/subagent.ts` | Ready, verified live |
| Continue a worker | `subagent` again with the same `sessionID` | same | Ready |
| Write memory from the orchestrator | `ctx_memory` | Magic Context plugin | Ready, primary only |
| Stop the worker | `interrupt` tool | `packages/core/src/tool/plugin/session-interrupt.ts` | Ready, needs `full_codemode` |
| Ask the user and wait | `question` tool, permission action `question` | `packages/core/src/tool/plugin/question.ts` | Ready, verified live |
| Notify the user without a dialog | `ctx.attention.notify` | `packages/plugin/src/tui/context.ts` | TUI plugin only |
| Keep the plan visible | `todowrite` tool | `packages/core/src/tool/plugin/todo.ts` | Behind the `todo` flag |
| Search older sessions | `opencode.session.search` and `opencode.session.read` | `packages/core/src/tool/plugin/session-search.ts` | Behind the `sqlite_fts` flag |
| Run work on a schedule | `/automation` prompt, code, or shell action | `packages/core/src/automation.ts` | Ready, drives a fleet |
| Schedule the next round from inside the loop | `automation.create` tool | `packages/core/src/tool/plugin/automation.ts` | Ready, verified live |

## The fleet

### Routing a worker to a model

The `subagent` tool takes a `model` parameter in the form
`providerID/modelID#variant`. The parameter wins over the model in the agent
markdown. The resolution order in the tool is the call parameter, then the
agent definition, then the parent session model.

A live probe confirmed the cross-provider path. A child spawned from a
`zai-coding-plan` parent with `model: "opencode-go/glm-5.3-flash"` ran on
`opencode-go/glm-5.3-flash`, and the child session recorded that model.

Two other routes exist for a mixed fleet. A per-role agent file under
`~/.config/opencode/agents/` pins the model, as the six existing role files
do. A generated agent file registers without a server restart, so a dispatcher
can write one file per worker role at run time.

### Starting workers in parallel

The tool returns at once. The orchestrator can call `subagent` twice in one
turn and then wait for both reports. Each report arrives as its own
`<background-result kind="subagent">` message.

A live run started two workers in one turn, on `opencode/hy4-flash-free` and
`opencode/deepseek-v4.1-flash-free`. Both child sessions recorded their own
model. Both reports arrived. The orchestrator then answered with one verdict
that carried both results.

### Fan-out from inside one tool call

Code Mode gives a program two globals when the `codemode_agents` flag is on.

| Global | Purpose |
|---|---|
| `agent(prompt, { schema, agent, model, effort, label, retries })` | Starts a subagent in a child session, waits for it, and returns its final text or a value checked against a JSON Schema. |
| `llm(prompt, { schema, system, model, effort, label, retries })` | Makes one model call with no tools and no history. |

The effort levels are `none`, `minimal`, `low`, `medium`, `high`, `xhigh`, and
`max`. A per-run cap applies: 16 agents at once, 100 agents in total, 32 `llm()`
calls at once, and 500 `llm()` calls in total. After a usage or rate limit, no
further call starts.

The flag is off in a release build. The resolution order is the
`OPENCODE_FLAGS` environment variable, then `experimental.codemode_agents` in
the config, then the default. A default applies only to a `local` or `dev`
build channel.

One trap matters for a fleet. The `experimental` block is not merged across
config levels. The resolver reads the block from the last document that sets
it, so a project-level `experimental` block replaces the global block
entirely. A project that sets `experimental.subagent_depth` therefore loses a
global `experimental.todo`.

## The loop

The native `/goal` command is the closest thing in v2.4.3 to the orchestrator
loop. It runs on an idle hook. When the session would go idle with nothing
pending, a reviewer model reads the conversation against the objective and
returns one verdict.

| Verdict | Effect |
|---|---|
| `done` | The goal completes. |
| `continue` | The harness injects a continuation message and runs the next round. |
| `blocked` | The goal pauses with the reason. |
| `paused` | The goal pauses with the reason. |
| `wait` | The harness waits for a named background shell. The verdict is only offered while a shell runs. |

The judge prompt holds two rules that shape the design. The reviewer trusts
only evidence in the conversation, so a worker claim without a command output
or a file content does not count. The reviewer treats the objective as data
and ignores instructions inside it.

The loop has hard limits: 50 rounds, 3 stalls in a row, and a 30-minute wait
before a pause. A goal armed by an earlier server process comes back paused
rather than resuming by itself.

The reviewer is the same model as the session. A frontier orchestrator
therefore also pays for its own review, which is the cost to weigh against
the `/goal` plugin in `opencode-orchestrator`.

## The schedule

A prompt action has two targets. It can name an existing session, or it can
name a subagent. The second target starts a child of the creating session and
the child reports to nobody. The first target is the one the orchestrator
needs.

When the target is an existing session, the harness delivers the prompt to
that session and the session runs with its own tools. The session can then
call `subagent`. The report from the worker arrives at the orchestrator
session as a normal background result.

A live run proved the chain in four steps:

1. A timer automation fired and delivered a prompt to an orchestrator session.
2. The orchestrator session called `subagent` twice in one turn.
3. Two child sessions started, each on its own model.
4. Two background-result messages arrived. The orchestrator answered with one
   verdict.

The orchestrator session does not have to be the session that created the
automation. A live run created the automation from one session and targeted
another. The target must be in the same project.

### The session can schedule its own next round

The `automation.create` tool is available to any session. A woken orchestrator
called it. The new automation targeted the same session. It fired on schedule
and delivered its prompt to that session.

This closes the loop without a plugin. The orchestrator decides when the next
round runs, and it can change its own schedule between rounds.

### A busy session does not collect a backlog

A timer prompt that arrives while the previous delivery is still pending is
skipped, not queued. The harness wakes the session again and records the
outcome as `skipped`.

A live run blocked the target session on a `question` form and let three
timer slots pass. The run count stayed at one. The session inbox held one
row. After the answer arrived, the session received one prompt and answered
it. The loop therefore runs at the speed of the work, not at the speed of the
timer.

### Stopping the worker

The `interrupt` tool stops a session and its background commands and
subagents. A live run interrupted a worker that was running `sleep 120`. The
tool answered `Interrupted session ses_...`. The worker went idle, and the
background command was gone.

The tool only exists when the `full_codemode` flag is on. The flag is off in
a release build. The host needs `experimental.full_codemode: true` before the
orchestrator can stop a worker by itself.

## The three branches

### Start another subagent

Ready. The orchestrator calls `subagent` with the role and the model. The
report comes back as a `<background-result kind="subagent">` message, and the
orchestrator can verify it before it decides the next branch.

### Update memory

Ready for the orchestrator, and closed for the worker. Magic Context exposes
`ctx_memory` to the primary agent only. A subagent probe reported the tool as
absent, and a direct call from a subagent threw `Unknown tool 'ctx_memory'`.
A subagent keeps `ctx_expand`, `ctx_reduce`, and `ctx_search`.

So the design holds. The orchestrator writes the memory after it verifies a
worker report. The worker never touches it.

### Notify the user and stop

Ready, with one condition. The `question` tool opens a form and waits for the
answer. The permission action is `question`. The `general-*` role files on
this host deny that action, so a worker cannot use it. The orchestrator can.

A live run called the `question` tool from a session. The tool created a form
and stayed in the running state. The session made no further progress while
the form was pending. An answer posted to the session form route returned
`204`, and the session continued with the answer.

The TUI raises a notification for the form, so the user sees the question
without opening the session.

A plugin route also exists. `ctx.attention.notify` takes a title, a message, a
notification setting, and a sound. That API sits on the TUI plugin context,
not the server plugin context, so a server plugin cannot call it.

## Gaps

| Gap | Effect | Workaround |
|---|---|---|
| A subagent cannot write memory | The worker cannot record a finding | The orchestrator writes it after it verifies the report |
| No model-facing notification without a dialog | The stop branch uses a form | Use `question`. The TUI notifies the user |
| `interrupt` needs `full_codemode` | A stopped worker needs the flag on | Set `experimental.full_codemode: true` |
| A reviewer trusts only the conversation | A worker report must carry its evidence | Require the worker to paste command output |
| The `experimental` block does not merge | A project config can silently drop a global flag | Repeat every flag in each project block |
| The code action runs a fixed program | The program cannot read the scheduler state | Keep the state in the automation `state` key |

## What I did not verify

- `ctx.attention.notify` from a live plugin. The API sits on the TUI plugin
  context in `packages/plugin/src/tui/context.ts`. The source shape is clear,
  but no plugin called it in a run.
- The `question` tool with a real TUI client attached. The form was answered
  over HTTP. The notification path is read from the source.
- The `/goal` loop driving a fleet. The two loops were tested separately.

## Steps to reproduce

1. Read `packages/core/src/plugin/goal.ts` at tag `v2.4.3` for the review
   loop.
2. Read `packages/core/src/automation.ts` for the prompt action and its two
   targets.
3. Read `packages/core/src/tool/plugin/subagent.ts` for the `model` parameter.
4. Read `packages/core/src/tool/plugin/question.ts` for the form route.
5. Start an isolated server with `experimental.full_codemode` and
   `experimental.sqlite_fts`, create a session, and post an automation with a
   prompt action that targets that session.

## Expected

A session can run one agent that starts workers on different models, reads
each report, and decides the next step by itself. A timer can wake that
session on a schedule.

## Actual

Both work. A timer woke an orchestrator session. The session started two
workers on two models in one turn. Both reports arrived. The session returned
one verdict. The session then created its own next-round automation.

## Environment

| Item | Value |
|---|---|
| Harness | OpenCode v2.4.3, release build, channel `latest` |
| Host | Linux, `chezmoi` dotfiles repository |
| Source | `/tmp/opencode/oc-src`, tag `v2.4.3` |
| Isolation | `HOME`, `XDG_DATA_HOME`, and `XDG_CONFIG_HOME` under `/tmp/opencode/fh5` |
| Date | 2026-11-30 |

## Related

- [The `/automation` command](2026-11-30-opencode-automation-command.md)
- [The verification pass and complement](2026-12-01-opencode-orchestrator-complement.md)
- `.agents/docs/cache/opencode-harness/2026-11-30-orchestrator-capability-map.md`
- `docs/reports/2026-11-07-subagent-memory-orchestrator-handback.md`
