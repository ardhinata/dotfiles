---
date: 2026-11-30
scope: OpenCode v2.4.3 (the running version on this host)
status: draft
---

# The `/automation` command

## Summary

- `/automation` is a native OpenCode command. It creates, lists, pauses, resumes, and deletes automations. The harness also exposes the same functions as tools under the `automation` namespace.
- An automation pairs a trigger with an action. The trigger is a time, a cron rule, a repeated interval, or an event from an MCP server. The action is a prompt, a Code Mode program, or a shell command.
- The command exists so that recurring and deferred work runs without a session in the foreground. The command is the interactive face of the `automation` service in the core.
- The command does not run a model on its own. A prompt action hands text to a session or starts a subagent. A code action runs a program that may call tools and may return a prompt for delivery.
- The delivery of a prompt action does not ask for approval by itself. A tool call inside the delivered prompt asks for approval when the permission rules of the target session say `ask`.
- The creation of a code action asks for approval. The harness authorizes the tool actions of the program against the creating session before it stores the automation.
- A code action cannot call `agent()` or `llm()`. The automation runner always leaves the agents extension off.
- The current verdict: `/automation` can drive a fleet. A prompt action that targets an existing session wakes that session, and the session keeps its own tools, including `subagent`. The code action cannot do this, because the automation runner leaves the agents extension off.

## What it is

The command and the tools sit in the core of the harness, not in a plugin.

| Surface | Location |
|---|---|
| Command | `packages/core/src/plugin/command/automation.txt` |
| Service | `packages/core/src/automation.ts` |
| Tool | `packages/core/src/tool/plugin/automation.ts` |
| Code action | `packages/core/src/automation/code.ts` |
| Shell action | `packages/core/src/automation/shell.ts` |
| HTTP API | `/api/experimental/automation` |

The live host confirms the command. `GET /api/command` returns `automation` with the description "create an automation, or list, pause, resume and delete this project's automations".

The tools are `automation.create`, `automation.list`, `automation.pause`, `automation.resume`, and `automation.delete`. Each tool declares `codemode: true`, so a model can call them from a Code Mode program.

The HTTP API covers the same ground. `GET` and `POST /api/experimental/automation` list and create. `POST /api/experimental/automation/{id}/pause` and `.../resume` change the state. `DELETE /api/experimental/automation/{id}` removes one.

## Why the command exists

The harness needs a way to run work when no session is active. A session ends when the model stops. An automation outlives the session that made it.

The service stores a row per automation with the trigger, the action, the owner session, the directory, and a state blob. A timer or a cron rule reads the rows and admits the runs. The command exists so that a person can see and change those rows without knowing the storage.

The command also serves the model. The tool functions let a model create an automation when the user asks for a reminder or a repeated check.

## How to use it

### The verbs

| Verb | Effect |
|---|---|
| `/automation` | List the automations of the project, and show the time, the state, and the next run of each. |
| `/automation <name>` | Create an automation from the described trigger and action. |
| `/automation pause <id>` | Keep the settings, stop the runs. |
| `/automation resume <id>` | Resume the runs. A missed `at` run happens once. |
| `/automation delete <id>` | Remove the automation. |

### The trigger

| Type | Fields | Meaning |
|---|---|---|
| `at` | `at`, optional `tz` | Run once. The value is a relative phrase such as "in 20 minutes", or an ISO timestamp. |
| `every` | `every`, optional `tz` | Run again after each interval. |
| `cron` | `cron`, optional `tz` | Run again at each matching minute. |
| `event` | `server`, `event`, optional `args` | Run when a connected MCP server pushes that event. |

The event trigger needs a server that advertises push delivery. The harness accepts the creation only from a local session tool call. A session ID over HTTP does not authorize a watch.

### The action

| Type | Fields | Meaning |
|---|---|---|
| `prompt` | `prompt`, optional `to` | Deliver text to a session, or start a subagent and deliver text to it. Without `to`, the target is the creating session. |
| `code` | `code`, optional `args` | Run a Code Mode program on a schedule. |
| `shell` | `command` | Run one fixed shell command on a schedule. |

### The two prompt targets

The `to` field of a prompt action has two forms, and they behave differently.

| Form | Effect | Reports back to the target session |
|---|---|---|
| `{ session: "ses_..." }` | Deliver the prompt to an existing session. The session runs with its own tools. | Yes. A worker that session starts reports to it. |
| `{ subagent: "<agent>" }` | Start a new child of the creating session on every run. | No. The child finishes quietly. |

The session form is the one a fleet needs. The harness delivers the prompt to
the named session and the session runs. That session can then call the
`subagent` tool, and the worker report arrives at that session as a normal
background result.

The subagent form starts a child under the creating session. The child id
derives from the automation id and the run number, so a retry adopts the child
it already started. The child inherits the creating session's location and
permissions. It reports to nobody.

### The code action program

The program returns nothing, or an object with these keys.

| Key | Effect |
|---|---|
| `state` | Store this value. The next run receives it. The value is JSON. |
| `done` | End the automation. The harness stops the schedule. |
| `send` | Deliver a prompt to a session or a subagent. The target follows the same rules as a prompt action. |

The program runs in the confined Code Mode runtime. The harness scans the source before it stores the automation. The scan finds the tool paths, so the harness knows which permissions the program needs.

## Verified behavior on this host

Every row below comes from a live run on 2026-11-30.

| Case | Result |
|---|---|
| Code action that calls `tools.aft.code.search` and `tools.aft.code.grep` | The action fired. The tools returned real results. No approval step appeared. |
| Code action that calls `agent()` | The action fired. The program failed with "ReferenceError: Unknown identifier 'agent'". |
| Code action that returns `{ state: { ok: true } }` | The action fired. The state came back through `automation.list`. |
| Prompt action to a subagent, created over HTTP | The action fired. The run creates a child session under the creating session. The child id derives from the automation id and the run number, so a retry adopts the same child. |
| Prompt action to a session in the same project, created over HTTP on an isolated server | The action fired. The target session ran the shell command in the delivered prompt and answered with the command output. The pending-request list stayed empty. |
| Prompt action to a session outside the automation project | The run fails with an InvalidError that names the project move. The source checks the target project before delivery. |
| Code action created over HTTP without a session ID | The creation failed with "A code action needs a session". |
| Delivered prompt that calls a shell tool, with the rule `{"action":"shell","resource":"*","effect":"ask"}` | The run stopped. The pending request held `action: "shell"`, `resources: ["echo hello"]`, and `save: ["echo *"]`. |
| Prompt action to a session, where the prompt tells the session to call `subagent` | The action fired. The target session started a worker. The worker report arrived at the target session as a background result. |
| Prompt action to a session, where the prompt tells the session to call `subagent` twice in one turn | The action fired. Two child sessions started, each on its own model. Two background results arrived. |
| Prompt action created by one session, targeting another session in the same project | The action fired. The target session received the prompt. |
| Timer prompt that arrives while the previous delivery is still pending | The run recorded the outcome `skipped`. The session inbox held one row. The prompt was delivered once, after the session became free. |
| Delivered prompt that calls `automation.create` for the next round | The action fired. The new automation was active. It fired on schedule and delivered its prompt to the same session. |
| Delivered prompt that calls the `question` tool | The action fired. The tool created a form and stayed pending. The session made no further progress until an answer arrived. |

## Permission gates

The harness asks for approval in two places.

1. At creation. `AutomationCode.authorize` asserts the `execute` action and the action of every tool in the program against the creating session. A tool whose rule says `ask` therefore asks at creation time.
2. During a run. The target session of a prompt action keeps its own permission rules. A tool call in the delivered prompt asks for approval in that session, and the run waits for the answer.

After the creation, the run itself proceeds without a person. The harness records an unattended grant for the actions of the program. The grant covers the tool actions of the program and the `execute` action. A deny rule that appears later still wins, because the harness checks each action for a deny before every run.

Five tools never receive an unattended grant. The harness blocks `automation.create`, `automation.pause`, `automation.resume`, `automation.delete`, and `opencode.session.move`. A code action therefore cannot rewrite its own schedule.

A prompt action is different. The delivered prompt runs in the target session, and the target session keeps its own rules. A live run had a woken session call `automation.create`, and the new automation fired on schedule. A session can therefore rewrite its own schedule.

## Limits and open items

- The first exploration produced a "Permission needs input" notification for an automation. The current evidence does not reproduce it. The leading candidate is a tool call inside a delivered prompt, because the isolated run produced exactly that shape. The other candidate is the creation-time authorization for a code action. The case stays open.
- A code action cannot use `agent()` or `llm()`. The automation runner calls the Code Mode check path with the agents extension off, in `packages/core/src/codemode/tool.ts`. The extension is always off there, whatever the flags say.
- The run children of the `{ subagent }` target report to nobody. The harness states this in `packages/core/src/session/execution/subagent-report.ts`. The `{ session }` target does not have this limit. A worker that the target session starts reports to that session.
- The output of a run is bounded. The harness keeps a tail of the logs and a summary of the delivery.
- A timer prompt does not queue while the target session is busy. The harness skips the run and wakes the session again. A slow loop therefore runs at the speed of the work.

## How to reproduce

The commands below use an isolated HOME, so the run cannot touch the real configuration.

1. Start a server with a scratch HOME and a scratch project.
2. Read the password from the server log.
3. Create a prompt action with `POST /api/experimental/automation` and a `sessionID` that belongs to the scratch project.
4. Read the run with `GET /api/experimental/automation`.
5. Read the pending requests with `GET /api/permission/request`.
6. Read the target session with `GET /api/session/:sessionID/message`.

The isolated HOME matters for one reason. The release build of the harness keeps the experimental flags off, so the same script on the real HOME needs `experimental` entries in the configuration. The `interrupt` tool needs `experimental.full_codemode`. The session search tools need `experimental.sqlite_fts`.

## Environment

| Item | Value |
|---|---|
| Harness | OpenCode v2.4.3, release build |
| Host | Linux, `chezmoi` dotfiles repository |
| Isolation | `HOME`, `XDG_DATA_HOME`, and `XDG_CONFIG_HOME` under `/tmp/opencode/fh4` and `/tmp/opencode/fh5` |
| Date | 2026-11-30 |

## References

- Core source: `/tmp/opencode/oc-src`, tag `v2.4.3`
- Command list on the live host: `GET /api/command`
- [The verification pass and complement](2026-12-01-opencode-orchestrator-complement.md)
- Related report: `docs/reports/2026-11-07-subagent-memory-orchestrator-handback.md`
