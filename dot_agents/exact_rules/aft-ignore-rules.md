# AFT Ignore Rules

AFT never indexes a file that the ignore rules exclude. A `.aftignore` file in the repository root is the only way to include an excluded file. No configuration key changes this.

## When

- A file that exists on disk does not appear in `aft_search`, `aft_outline`, `aft_zoom`, `aft_callgraph`, or `aft_inspect` results.
- A caller needs a file that the repository ignores, and the caller needs it in the index.

## What AFT excludes

AFT applies these rules to every walk it makes. The list covers the search index, the semantic index, the call graph, `aft_inspect`, and the grep and glob fallback.

- `.gitignore` files at the walk root, below it, and in its ancestors
- `.aftignore` files, layered on top of `.gitignore`
- `.git/info/exclude`
- The global excludes file from the git `core.excludesFile` setting

The rules also apply to a directory that is not a git repository.

## The only way to include a file

Write a `.aftignore` file in the repository root. The file uses gitignore syntax. A `!` prefix negates a rule. AFT reads the file as an extra ignore file with higher precedence than `.gitignore`.

A negation alone does not work when the ignore rules exclude the parent directory. The walker prunes that directory and never descends into it, so no rule for a file inside it can apply.

## Recipes

The results come from AFT 0.67.1. The last column lists the files that AFT holds.

| `.gitignore` | `.aftignore` | Indexed |
|---|---|---|
| `hidden/` | `!hidden/kept.py` | Nothing from `hidden/` |
| `hidden/` | `!hidden/` | `hidden/kept.py` and `hidden/dropped.py` |
| `hidden/` | `!hidden/`, `hidden/*`, `!hidden/kept.py` | `hidden/kept.py` only |
| `hidden/*` | `!hidden/kept.py` | `hidden/kept.py` only |

Rows three and four include one file each. Row three keeps the `.gitignore` unchanged. Row four changes the `.gitignore` pattern from `hidden/` to `hidden/*`.

WARNING: row two includes every file in the directory. A large tree can then reach the index and the embedding backend. Use row three or row four when you need one file.

## What does not work

- A `git add -f` on an ignored file has no effect. AFT reads the ignore files. It does not read the git index.
- A negation in `.gitignore` does not include a file under an excluded directory. The walker prunes the directory first.

## How to check

Give the excluded file path to the search tool. A search of the folder skips the file. A search of the file path reads it. The search tool names the excluded paths in its last line, and it names them even when the search found no match.

## References

- Upstream source: `crates/aft-base/src/project_walk.rs`, function `apply_project_ignore_rules`
- Upstream source: `crates/aft-store/src/scan.rs`, struct `ScanPolicy`
- Upstream release note: `.alfonso/release-notes/v0.34.0.md`, the `.aftignore` section
- Configuration schema: `https://raw.githubusercontent.com/cortexkit/aft/main/assets/aft.schema.json`
- Local configuration: `~/.config/cortexkit/aft.jsonc`
