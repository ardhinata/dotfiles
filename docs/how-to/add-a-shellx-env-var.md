---
title: Add a shellx environment variable to the shells
date: 2026-12-02
last-updated: 2026-12-02
status: active
os:
  - linux
  - darwin
---

# Add a shellx environment variable to the shells

This guide adds one API key from the shellx store to two shells:

- The user shell. This is the interactive zsh or bash on the terminal.
- The OpenCode shell. This is the `bash -c` process that the harness starts for every shell command.

You make one edit. It serves both shells. The loader runs from
`~/.shell/env/path.sh`, and every shell on the machine reads that file.

## The loader

The loader lives at `dot_shell/env/shellx-env.sh` in the source tree. Chezmoi
deploys it to `~/.shell/env/shellx-env.sh`. The file holds one list of names:

```sh
for _sx_name in JINA_API_KEY; do
```

Add the new name to that list. Keep one name per `shellx env` call. The
helper stops at the first name that the store lacks. It prints no output for
the names that follow. A single call with two names therefore loses the
second name on a machine that lacks the first.

## Step 1: store the value

The store belongs to one machine. Its path comes from the master key, and the
master key comes from the nonce in the chezmoi config. Each machine therefore
has its own store with its own names.

Run `shellx init` once on a machine that has no store yet. The command fails
with a clear message until the store exists.

Store the value on the machine that needs it:

```bash
# Read the value from stdin. The value never reaches the shell history.
printf '%s' "$THE_API_KEY" | shellx store THE_API_KEY

# Or let the helper prompt. The helper hides the input.
shellx store THE_API_KEY
```

Make sure the store holds the name:

```bash
shellx list
```

The `shellx` helper sits at `~/.shell/helper/shellx`. `PATH` lists that
directory first, so the command name works in every shell.

## Step 2: add the name to the list

Edit `dot_shell/env/shellx-env.sh` in the source tree:

```sh
for _sx_name in JINA_API_KEY THE_API_KEY; do
```

Do not edit `~/.shell/env/shellx-env.sh` directly. A later `chezmoi apply`
overwrites that file.

## Step 3: deploy the loader

Preview the change first:

```bash
chezmoi diff
```

Then write the target. Do not run `chezmoi apply` in this repository. Write
the rendered file into a temporary file in the same directory, then rename it
over the target. The rename replaces a symlink. A copy would follow the
symlink and write to its destination instead:

```bash
target=~/.shell/env/shellx-env.sh
chezmoi cat "$target" > "$target.new" && mv "$target.new" "$target"
```

Check that the live file matches the target state:

```bash
chezmoi diff
```

## Step 4: verify

Run the test for the loader:

```bash
bash .shell_helper/test_shellx_env.sh
```

Then check a new shell. The non-interactive bash form also stands in for the
OpenCode shell on Linux:

```bash
bash -c 'echo "${THE_API_KEY:+set}"'
zsh -c 'echo "${THE_API_KEY:+set}"'
```

Both must print `set`.

## The OpenCode shell

The OpenCode server starts one `bash -c` per shell command. That process
reads `~/.shell/env/path.sh` as its `$BASH_ENV`, and the loader runs from
there. The value therefore reaches the OpenCode shell with no change to the
OpenCode config.

| Operating system | Path to the OpenCode shell | Server restart |
| --- | --- | --- |
| Linux | The spawned `bash -c` reads `$BASH_ENV`, so it loads the value itself. | Not needed. A server that started before the change still loads the value. |
| macOS | The spawned `bash -c` has no `$BASH_ENV`, so it loads nothing. The value arrives through the environment of the server process, which the server inherited from the shell that started it. | Required. Start OpenCode from a shell that holds the value. |

The macOS row follows from the `environment.d` directory. It feeds the
systemd user manager, and macOS has no systemd manager. The `.chezmoiignore`
rule keeps the directory out of the target state on macOS.

## A machine without the entry

The loader must not break a machine that lacks the name. It does not.
`shellx env NAME` exits with code 2 when the store lacks the name. The loader
skips the export when it sees that code. The shell starts without the value
and prints no output.

The exit codes are:

| Code | Meaning | Loader behavior |
| --- | --- | --- |
| 0 | The store holds the name. | Export the value. |
| 2 | The store lacks the name. | Skip the export. Stay silent. |
| 3 | The decryption failed. | Warn. Only an interactive shell reports it. |
| 4 | The master key is missing. | Warn. Only an interactive shell reports it. |

An interactive shell reports a broken store on stderr. A script stays silent,
so a broken store does not add noise to every command.

To give another machine the same name, store the value there with Step 1.
The `shellx export` and `shellx import` commands move a store between
machines. See [`dot_shell/helper/.help/EXPORT_IMPORT.md`](../../dot_shell/helper/.help/EXPORT_IMPORT.md).

## The cost of one more name

The helper decrypts the value on every cold shell. Every name adds 50
milliseconds. A shell that already holds the value pays no cost. The loader
leaves a value that is already there alone.

The OpenCode server decrypts the value on every shell command as long as its
own environment lacks the value. Restart the server from a shell that holds
the value. The server then passes the value down to each command instead.

## When not to export the value

Export a value when many commands need it. Keep it out of the environment when
only one program needs it. The helper injects the value into that program
alone:

```bash
shellx --tag=the-tag the-program --flag
```

The value then exists in the environment of that one process. It never reaches
the shell.

## Other loaders

The repository holds two more loaders. Both stay out of the way.

| File | Scope | Use it for |
| --- | --- | --- |
| `dot_shell/zsh/20-secret-env-load.zsh` | Interactive zsh only. One fixed name. | A name that only an interactive zsh needs. |
| `dot_shell/.dot_zshenv.resources/shellx-secrets.<host>` | zsh only. One host. | A name that only one machine has, such as a work laptop token. |

The generic loader in `dot_shell/env/shellx-env.sh` covers both shells and
every machine. Use it unless one of these two cases applies.

## Files

| Path | Holds |
|---|---|
| `dot_shell/env/shellx-env.sh` | The loader and the list of names. |
| `dot_shell/env/path.sh` | The single hook. It sources the loader. |
| `dot_config/environment.d/10-shell-env.conf` | Sets `$BASH_ENV` on Linux. |
| `.shell_helper/test_shellx_env.sh` | The test for the loader. |
| `dot_shell/helper/.help/EXPORT_IMPORT.md` | Moves a store between machines. |
