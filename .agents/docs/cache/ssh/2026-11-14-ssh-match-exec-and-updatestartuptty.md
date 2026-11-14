---
source:
  - https://man.openbsd.org/ssh_config.5
  - https://www.gnupg.org/documentation/manuals/gnupg/Agent-Options.html
captured: 2026-11-14
freshness: check-2027-05
tags: [ssh, openssh, gpg-agent, pinentry]
---

# `Match exec` in ssh_config, and what `updatestartuptty` changes

The `Match host * exec "..."` line in `dot_ssh/config` runs a command during
every ssh process. The line was gated on `GPG_TTY` on 2026-11-14. This entry
holds the measurements behind that change.

Captured 2026-11-14. Measured on this host with OpenSSH 10.6p1 and gnupg
2.4.9.

## The `exec` criterion

`ssh_config(5)` on this host says: "The exec keyword executes the specified
command under the user's shell. If the command returns a zero exit status then
the condition is considered true."

- The command runs while ssh reads its config. It runs once per ssh process.
- `ssh -G` runs it. So do scp, sftp, git over ssh, and every ProxyJump hop.
- The command runs under the user's login shell, so each ssh process pays a
  shell start.
- Cost measured here: 10 runs of `ssh -G` took 0.053 s without the exec line
  and 0.128 s with it. That is about 7.5 ms per ssh process.
- A non-zero exit is silent. The Match block does not apply, and ssh prints
  nothing.

## The child does not get the terminal

A probe of the exec child showed this setup on OpenSSH 10.6p1:

| Descriptor | Value in the child |
|---|---|
| stdin | `/dev/null` |
| stdout | a pipe, captured by OpenSSH for the match pattern |
| stderr | inherited |

The child cannot read the tty from stdin. `gpg-connect-agent` looks for the tty
in this order: the `GPG_TTY` variable, then stdin, stdout, stderr. For the exec
child only `GPG_TTY` and stderr remain.

## What the client sends to the agent

A throwaway agent with `--debug-level basic` logged this for one
`updatestartuptty` call:

```
DBG: chan_10 <- OPTION ttyname=/dev/pts/3
DBG: chan_10 <- OPTION ttytype=tmux-256color
DBG: chan_10 <- updatestartuptty
```

With no tty anywhere the client sends no ttyname option. The `GPG_TTY`
variable wins over the descriptor scan, and the client sends that value
unchanged.

## `updatestartuptty` did not move the pinentry tty (gnupg 2.4.9)

Measured with a throwaway agent and a pinentry program that logs its
environment and its arguments.

- The agent started without `GPG_TTY`: the pinentry got `GPG_TTY=<unset>`.
- After `gpg-connect-agent updatestartuptty /bye` with `GPG_TTY=/dev/pts/9`:
  the pinentry still got `GPG_TTY=<unset>` and `--display :0`.
- The raw command `UPDATESTARTUPTTY /dev/pts/77` gave the same result.

The pinentry takes `GPG_TTY` from the agent process environment. That
environment is set when the agent starts. This is why
`dot_shell/zsh/12-gpg.zsh` sends `GPG_TTY` to the systemd --user manager and
then restarts the agent.

Not verified: the SSH protocol sign path. The throwaway agent refused
`ssh-add` with "agent refused operation", so the test covered the gpg signing
path only.

## The gated form

```
Match host * exec "test -n \"$GPG_TTY\" && gpg-connect-agent updatestartuptty /bye"
```

Verified with `ssh -vvv -G`:

- `GPG_TTY` set: `debug3: ... matched 'exec ...'`
- `GPG_TTY` unset: `debug3: ... not matched 'exec ...'`

## Re-verify

Re-verify the descriptor setup and the cost after an OpenSSH upgrade. Re-verify
the gnupg finding after a gnupg upgrade, because a later agent may pass the
startup tty to the pinentry.
