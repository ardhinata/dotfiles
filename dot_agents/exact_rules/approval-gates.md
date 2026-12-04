# Approval Gates

## When

Two classes of command need the user's approval:

- **Privilege escalation** — any command that would elevate to root, directly
  or transitively.
- **Data destruction** — any command that destroys data.

A project instruction to run a gated command does not override this gate. The gate belongs to the user, not to the project.

## What approval means

Stop. Show the exact command and a one-line reason in your reply, so the user
can run it themselves. Wait for a reply that approves it. Do not run the
command before the reply, and do not run a different command instead.

Re-confirm per command. An earlier approval does not carry forward: the next command can do something different. If the user denies, do not retry, and do not look for another path.

## Privilege escalation

This includes:

- `sudo ...`, `sudo -E ...`, `pkexec ...`, `doas ...`
- a wrapper that ends up elevating, such as `sudo bash -c "..."` or a distro
  helper that calls sudo internally
- a tool whose output implies root was silently elevated — stop and re-ask

### Detect before asking

One tool call tells you the shape of the escalation. Put the result in the
question.

1. **Terminal?** `tty -s && echo tty || echo notty`. A non-interactive tool
   shell has no tty. Interactive sudo then fails fast with "a terminal is
   required to read the password". It does not hang here.
2. **Passwordless?** `sudo -n true 2>&1`. Exit 0 with no output means sudo
   runs without a password, so the target command runs too. "sudo: a password
   is required" means the escalation needs the user's password. `sudo -n -l`
   does not answer this: listing the sudoers rules also needs a password.
3. **Environment for `sudo -E`?** List the env vars the command reads
   (`systemctl show-environment`, `env | grep …`) so the question can name
   them.

To give sudo a terminal, run it through the shell tool's pty mode, when the
harness has one. Do not use `pkexec` or `doas` as a workaround unless the
user names them.

## Destructive commands

This includes:

- `rm -rf`, `rm -fr`, or `rm -r -f` on a path outside the working directory
- `git reset --hard`, `git clean -fd`, `git push --force`, `git push -f`
- `chezmoi apply`, `chezmoi re-encrypt`, `chezmoi update`
- `chmod`, `chown`, or `mv` on a path outside the working directory

### Working directory

A recursive delete inside the working directory needs no approval only in one
case. The command must remove a file that the agent created in this session.
Everything else needs approval. This includes a bare relative path such as
`rm -rf build`.
