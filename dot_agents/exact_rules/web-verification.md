# Web Verification Policy

This file owns **when** to look something up, **which local source to read first**, and **what to do with the result**.

## Eager lookup policy

Use web tools proactively whenever the answer depends on current, external, or
specialized information. Do not rely on memory because a lookup feels
optional, and do not stop at a search snippet when the source can be opened.
Discover sources, read the relevant page, verify important claims, and cache
findings that are reusable on this machine.

Bias toward the search. A search is cheap; a wrong assumption costs a turn.
Search in the first pass for these:

- a software configuration bug, such as a service that ignores its config
- a network, device, or driver problem on this host
- a package, port, or distro-specific default
- how a system component fits together, or why it behaves as it does
- an upstream issue, a known regression, or a bug fixed in a newer release

## Startup rule

For a question about this project, read the project's local docs before any
external research, then read the project knowledge-cache `README.md` index.
The canonical cache path is
`.agents/docs/cache/`. **If the cache directory or index is missing, create
it** as described by
`~/.agents/skills/project-context/references/knowledge-cache.md`. The index
is a precondition for writing the first entry, not something to ask about
first. Do not create it when project rules prohibit writes. Write a cache
entry only in a repository that already has `.agents/docs/cache/`. Otherwise
skip the cache and note the gap in your reply. `.tmp/` is for transient
scratchpads only — date-tagged web-learned facts go in `.agents/docs/cache/`,
not `.tmp/`.

A question about the host, the operating system, or a third-party tool is not
a project question. Start it with a web search (see **Non-code problems**).

## Local-first priority

When a question is about a project, read that project's own sources before
you search the web or ask the user. Read what exists and skip what does not,
in this order:

1. **`README.md`** — setup, intent, structure, and conventions in one pass.
2. **Agent-instruction file** — `AGENTS.md`. Ignore vendor files such as
   `CLAUDE.md` or `.cursorrules`. They may point at `AGENTS.md`, but they
   are not a second source of truth.
3. **Executable manifests** — `package.json` (its `scripts` block),
   `Cargo.toml`, `go.mod`, `pyproject.toml`, `composer.json`. The `scripts`
   block cannot drift like prose.
4. **Task runners** — `Makefile`, `Taskfile.yml`, `justfile`.
5. **`CONTRIBUTING.md`** — workflow, branch and PR rules, style, and test
   requirements.
6. **`CHANGELOG.md` / `RELEASES.md`** — recent change, deprecations, and
   breaking changes.
7. **`.env.example` / `.env.template`** — required env vars, no secrets.
8. **`docs/` index** — look at filenames and titles only.
9. **Code itself** — when the sources above do not answer the question.

A dependency is a local source. When the question is about an installed
package, plugin, or CLI, read its own docs first: the package README, the
`--help` text, or the config schema. For the harness, search the tool
catalog before you read harness source. To answer from a specific revision,
`git show <tag>:<path>` is the correct read.

For a project-scoped question, go to the web when the local copy is a
snapshot of an older version, when the question is about a release newer than
the local copy, or when the local sources do not answer it. This order ranks
the project's own sources. It does not limit a host or tooling problem.

These are anti-patterns:

- Assuming project structure from filenames alone.
- Jumping to a web search for a question that the project docs resolve.
- Asking the user something that `README.md` or `AGENTS.md` states.
- Trusting a README's "how to build" over the actual manifest scripts.
- Digging through man pages and recalled defaults for a host or tooling
  problem that one search answers.

## Non-code problems

Not every question is about the project's code. A host, a service, a desktop,
or a tool has its own behavior, and the project docs do not describe it.
Examples: a software configuration bug, a failing network manager, a package
that will not start, a distro-specific default, or the architecture of a
system component.

Search the web in the first pass for these. Release notes, the official wiki,
the upstream issue tracker, and the distro forum hold the answer. One search
that names the symptom and the version often finds it. Verify the fix on this
machine before you apply it.

The local-first order ranks the project's own docs and files. It does not rank
the help pages of this host's operating system or of a third-party program.
When the local docs and the web disagree on installed-version behavior, the
source for that version wins.

## Escalation and verification

- If the first tool returns nothing useful, try the next form of the same
  lookup: a different query, a different tool, or the source URL directly.
- Verify consequential claims with a second tool.
- Prefer official documentation, primary sources, release notes, and source
  repos over blogs.
- Have a specific URL? Fetch it directly rather than searching for it.
- Have only a claim? Search for it. For multi-source synthesis across many
  pages, fan out to a subagent research role if the harness provides one.
- CLI tool or framework API released less than 6 months ago? Always
  re-verify with a fresh external lookup, even when the cache has an entry.

## Knowledge Staleness

Your training has a cutoff. When the gap to now is large relative to the
domain's volatility, prefer web tools even when you think you know the answer.

| Domain | Volatility | Verify when |
|---|---|---|
| CLI tool / package APIs | High (weeks–months) | Tool released less than 6 months ago |
| Framework / library APIs | Medium (months) | Cutoff → current is more than 3 months |
| Language specs / stable protocols | Low (years) | Cached knowledge is likely fine |
| Config formats / standards | Very low (decades) | Rarely needs verification |

For fast-moving domains, verify with a web tool before relying on cached
knowledge. When unsure, fetch rather than guess.

## Knowledge Caching

After any lookup that produces information reusable on this machine or likely
to go stale, write a date-tagged cache entry and update the index. Placement
and authoring rules are per the referenced skills. The cache is tracked in git, so
a fresh clone inherits the entries.
