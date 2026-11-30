# Cross-Reference Conventions

How to link between docs, when to use which link form, and how to cite
files and lines.

## Link forms

Three link forms are valid. Each has a place.

### Relative path — between docs in the same repo

```markdown
See [the README](../../README.md) for an overview.
See [the project-context skill](../../project-context/SKILL.md).
See [decision matrix](decision-matrix.md) for the quick view.
```

**Use when:** linking to another file in the same repository.

**Rules:**

- Always start with `./` or `../` (or a sibling path). Never use bare
  filenames for cross-folder links.
- Paths use forward slashes, even on Windows
  (agentskills.io runtime requirement).
- Include the file extension (`README.md`, not `README`).
- Anchor links within the same file use just the fragment
  (`[Background](#background)`).

### Absolute URL — for external sources

```markdown
[agentskills.io specification](https://agentskills.io/specification)
[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/)
[Gloaguen et al., arXiv:2602.11988](https://arxiv.org/abs/2602.11988)
```

**Use when:** linking to a webpage, paper, RFC, or external spec.

**Rules:**

- Use the canonical URL (not a tracking redirect or short link).
- If citing a paper or RFC, include the identifier in the link text
  (so the reader knows the source even if the link breaks).
- For web sources, cite the **capture date** in the surrounding text
  if the content may change (see "Stale-link policy" below).

### File path with line number — for code citations

```markdown
The fix is in `dot_shell/helper/executable_shellx:506` (as of `4f2c1d0`).
```

Or, when the path needs to be a clickable link:

```markdown
[`executable_shellx:506`](../../../../dot_shell/helper/executable_shellx.tmpl#L506) (as of `4f2c1d0`)
```

**Rules:**

- Use the **chezmoi source path** (the file the agent edits), not the
  rendered target. `dot_shell/helper/executable_shellx.tmpl` not
  `~/.shellx`.
- Cite the line number as `:N` after the path. Surround the citation
  in backticks.
- For a range, use `:N-M` or list both lines (`executable_shellx:506
  and :510`).
- **Do not paste the code** into the doc unless the snippet is itself
   the answer. Cite. Do not reproduce.

### Pin a citation to a commit

A line number moves. A rebase, a squash merge, or an insertion above the
line shifts it, and the reader lands on unrelated code. Any fact that can
change — a line number, a code path, a config value, a quoted output —
needs an anchor, so the reader can see the tree it came from:

```markdown
The fix is in `dot_shell/helper/executable_shellx:506` (as of `4f2c1d0`).
```

**Rules:**

- Cite a short SHA from a branch that will not be rewritten — the merged
  base branch or a tag. A feature-branch SHA can become unreachable after
  a rebase.
- A fact that cannot change — a released CHANGELOG entry, a frozen spec,
  a date — needs no anchor.
- When you update the cited line, update the SHA in the same edit. A stale
  anchor is worse than none: it claims the line was verified.

## When to use which form

| Link target | Form |
|---|---|
| Same file, other heading | ``[Background](#background)`` |
| Sibling file in same folder | ``[plan.md](plan.md)`` |
| Doc in adjacent folder | ``[CHANGELOG.md](../CHANGELOG.md)`` |
| Doc deep in repo | `[the project-context skill](../../project-context/SKILL.md)` |
| Skill reference in same skill | ``[references/X.md](references/X.md)`` |
| Web spec / paper / blog | absolute URL |
| Code citation (chezmoi source) | `path:line` (as of `SHA`), not a clickable link |
| Code citation (rendered target) | `~/.path:line` (as of `SHA`) only when the agent cannot use the source path |
| Sibling cache entry | `./YYYY-MM-DD-<other>.md` (relative within the cache topic dir) |

## Anchors

GitHub-style anchors:

- Lowercase the heading
- Replace spaces with hyphens
- Drop punctuation except hyphens
- Drop leading/trailing hyphens

Examples:

| Heading | Anchor |
|---|---|
| `## When to load` | `#when-to-load` |
| `## Filename rules` | `#filename-rules` |
| `## Quick start` | `#quick-start` |
| `## How to use this matrix` | `#how-to-use-this-matrix` |

GitHub adds `-N` for duplicates (`#when-to-load-1`, `#when-to-load-2`).
Most other renderers match. Use a different heading if you want a
stable anchor.

## Stale-link policy

The web rots. Different sources rot at different rates (see the
`web-verification.md` staleness table). When citing a web source:

1. **Capture date** — note when you wrote the link.
2. **Link text** — include enough identifier that the link text
   remains useful if the URL breaks (`[Keep a Changelog 1.1.0]`,
   not just `[Keep a Changelog]`).
3. **Freshness note** — for knowledge-cache entries, mark
   `freshness: volatile` or `freshness: check-2027-01` in the
   frontmatter.
4. **Re-verify** — when the user asks you to refresh a doc, scan for
   `<https://...>` and check each.

For the project, the rule is `.agents/docs/cache/<topic>/` entries
must declare capture date and freshness. This skill follows the same
convention in its `## Captured sources` section.

## Link text

Link text should describe the target, not "click here".

| Bad | Good |
|---|---|
| `click [here](https://keepachangelog.com/)` | `[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/)` |
| ``see [this](by-doc-type.md)`` | `[per-type tables](by-doc-type.md)` |
| ``[docs](docs/README.md)`` | `[docs README](docs/README.md)` |

Link text should make sense out of context (a screen-reader user
tabbing through links hears only the link text).

## File-path mentions

When a path appears inline (not as a link), wrap it in backticks:

```markdown
The rule lives at `~/.agents/rules/web-verification.md`.
```

Avoid bare paths in prose. Backticks tell the renderer "this is a
literal" and prevent accidental linkification.

## Disambiguating "the same doc"

If two docs in the repo have the same basename (for example `README.md` in
many folders), qualify the link text:

```markdown
[docs README](docs/README.md)
[knowledge-cache README](.agents/docs/cache/README.md)
```

If two skills exist with the same `SKILL.md` filename (which they all
do), reference the **directory** as the identifier:

```markdown
See [the project-context skill](../../project-context/SKILL.md).
See [the chezmoi skill](../../../../.agents/skills/chezmoi/SKILL.md).
```

Never use a bare `[SKILL.md]()` link.

## Linking within one doc tree

Docs that live in the same tree use relative links, so the link keeps
working across clones and in editors:

```markdown
See [the related plan](../plans/2026-08-10-other-plan.md).
See [a sibling entry](2026-08-10-other-slug.md).
```

When the target lives in another tree, prefer phrasing like "see the
related doc titled …". Link the **commit hash** rather than the file
path. Path stability across trees is not guaranteed.

## Anti-patterns in linking

1. **Absolute URLs to internal files.**
   `https://github.com/me/repo/blob/main/docs/foo.md` — this breaks
   the moment the repo moves (or you are reading the chezmoi source).
   Use a relative path.
2. **Anchoring to auto-generated headings.** If a heading is the
   result of a plugin (`<!-- GENERATED -->`) the anchor may not be
   stable. Write the heading yourself.
3. **Linking to a 404 page.** Validate every link at least once.
4. **Three-deep relative paths.** If you find yourself writing
   `../../../foo.md`, the doc is in the wrong place. Move it.
5. **Linking from one scratchpad to another ephemeral note.** Scratch
   is per-worktree. Cross-references break on destroy. Reference durable
   content (the knowledge cache, project-tracked docs) instead.
6. **A line citation with no commit anchor.** `file:506` is a promise
   about today's tree. Add the anchor (`` as of `4f2c1d0` ``) or the
   promise breaks at the next rebase.

## Tooling

| Tool | Purpose |
|---|---|
| `markdown-link-check` | Lint links in Markdown files |
| `markdownlint` | Catch malformed links (missing brackets, missing target) |
| GitHub / GitLab | Render Markdown and resolve anchors automatically; preview before commit |
| `grep` / `ripgrep` | Find every place a doc is referenced when renaming or moving |