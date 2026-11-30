# docs/reports/

Findings to hand to the team. Each report describes a problem, a finding, or
a completed change. A report has no owner and no tracking issue. A postmortem
in `../post-mortem/` covers an incident that is already closed.

## Reports

| File | Covers |
|---|---|
| [2026-10-31-aft-fused-lane-demotes-semantic-lane.md](2026-10-31-aft-fused-lane-demotes-semantic-lane.md) | The AFT fused search lane ranks the lexical lane above the semantic lane for natural-language queries. The lane weights sit in a plan table that the AFT binary pins, so no config key corrects them. |
| [2026-11-01-agent-permission-and-safety-net-issues.md](2026-11-01-agent-permission-and-safety-net-issues.md) | Fixed on 2026-11-02. The OpenCode shell rules denied a recursive delete of any path, cc-safety-net had every secret file class rule turned off, and the shellx helper was world-readable with the master secret inside it. |
| [2026-11-03-macos-host-portability.md](2026-11-03-macos-host-portability.md) | The source state assumed one Linux host. The report names the faults on a macOS host, the change of 2026-11-03, and the items that still assume Linux. |
| [2026-11-03-macos-apply-audit/](2026-11-03-macos-apply-audit/) | The macOS work laptop could not run `chezmoi apply`. The report names the six blockers, the decisions taken on each, and the tooling written to make the apply reversible. |
| [2026-11-13-identity-section-includes.md](2026-11-13-identity-section-includes.md) | The templates moved their machine-specific sections into resource files behind the common `section.tmpl` helper. The host map is retired. The report holds the verification and the cross-system handoff. |
| [2026-11-30-opencode-automation-command.md](2026-11-30-opencode-automation-command.md) | The native `/automation` command pairs a trigger with a prompt, a Code Mode program, or a shell command. The report covers the verbs, the two prompt targets, the permission gates, and the limits. |
| [2026-11-30-opencode-orchestrator-capability-map.md](2026-11-30-opencode-orchestrator-capability-map.md) | The v2.4.3 feature surface for an orchestrator that runs one frontier agent over a mixed-model subagent fleet. The report maps each need to a mechanism and names the gaps. |

## Related source

| Path | Holds |
|---|---|
| `.agents/docs/cache/aft-embedding/` | The measurements behind the AFT reports, with the harness and the query sets. |
| `.agents/docs/macos-host-handoff.md` | The brief for an agent that works on the macOS host. |
| `dot_config/private_cortexkit/aft.jsonc` | The live AFT config. Its comments carry the measurements behind each value. |
