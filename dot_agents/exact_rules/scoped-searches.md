# Scoped Searches

Search and inspection commands must stay within a **bounded path**. An unbounded
home scan (`grep -rn foo ~`, `rg foo $HOME`, `find ~`) crosses caches, browser
profiles, package databases, encrypted bundles, and secret files. It is slow,
noisy, and likely to trip secret-file rules.

## When

About to run `grep -r`, `rg`, `find`, `fd`, or any tree walk. Use the harness's
dedicated search and read tools first. They are token-aware and already scoped
to the workspace. This rule applies when those tools cannot answer the
question.

## Default scope

Search the current working directory. One call is enough. If the answer is
almost certainly in this project, do not widen.

## Stop

If the search finds nothing in the named scope, report "not found in <scope>"
and stop. Do not continue widening.
