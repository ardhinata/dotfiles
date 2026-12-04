---
name: subagent-routing
description: Use before every `subagent` call that does not name a model. Sends low and medium complexity work to one of three flash models at random, and high complexity work to the built-in agent. Needs the OpenCode Go and MiniMax Token Plan subscriptions.
---

# Subagent Routing

Route each `subagent` call through this skill. Pick the agent from the task,
not from habit.

## When to use

Use this skill before each `subagent` call. Skip it only in these cases:

- The user names the agent, model, or variant for the subagent.
- The machine has no OpenCode Go or MiniMax Token Plan subscription. Use the
  built-in `explore` or `general` agents then.

High complexity is not a skip. It routes to the built-in agents below.

## Prerequisites

- The six flash agents must exist in `~/.config/opencode/agents/`:
  `explore-glm`, `general-glm`, `explore-ds`, `general-ds`,
  `explore-minimax`, and `general-minimax`.
- The GLM and DeepSeek variants need the OpenCode Go subscription.
- The MiniMax variant needs the MiniMax Token Plan.
- A machine that runs another provider, such as Kiro, keeps the built-in
  `explore` and `general` agents.

## Procedure

1. Read the complexity of the task.
   - Low or medium complexity: editing a file, web research, debugging, or
     checking a claim against stated facts or external sources.
   - High complexity: a load-bearing decision, the orchestrator role, or a
     spawn that the user explicitly asks for.
2. Use the built-in `explore` or `general` for high complexity, unless the
   user names another model for it. A built-in agent has no model pin, so it
   inherits the parent session's model and effort.
3. For low or medium complexity, run `echo $((RANDOM % 3))` in the shell to
   spread the fleet across the three providers.
4. Read the result. The result is 0, 1, or 2.
5. Choose the flash subagent from the table.
6. Start the subagent.

| Tier | Roll | Search and read work | Multi-step work |
| --- | --- | --- | --- |
| flash | 0 | `explore-glm` | `general-glm` |
| flash | 1 | `explore-ds` | `general-ds` |
| flash | 2 | `explore-minimax` | `general-minimax` |
| inherit | none | `explore` | `general` |

## Notes

- The roll spreads the load. A swarm of subagents then draws on three models
  instead of one.
- The GLM row uses `opencode-go/glm-5.3-flash` with variant `high`.
- The DeepSeek row uses `opencode-go/deepseek-v4.1-flash` with variant `high`.
  The alias resolves to snapshot 1017 or newer.
- The MiniMax row uses `minimax-coding-plan/MiniMax-M3.1-Flash`. That model
  has no variants.
- The high tier uses the inherit row or the model the user names for it, not
  a flash row.
- Keep the variant in the agent file. A model passed at spawn time replaces
  the agent pin, so pass the variant with it, or omit the model.
- The shell is bash. Each command reads a new value from `$RANDOM`.
- Roll once for each subagent call. Do not reuse a roll.
- The task decides the column.
