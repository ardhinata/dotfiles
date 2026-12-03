---
title: Change or remove a key in the gpg-agent SSH list
date: 2026-12-03
last-updated: 2026-12-03
status: active
os:
  - linux
  - darwin
---

# Change or remove a key in the gpg-agent SSH list

On this host the SSH agent is `gpg-agent`. The variable `SSH_AUTH_SOCK` points at the agent socket. A key lives in three separate places inside the agent. This guide changes the key that the agent offers, and it removes a key from the agent.

## The three places a key lives

| Place | What it holds | How to read it |
|---|---|---|
| The SSH identity list | The keys the agent offers over the SSH protocol | `ssh-add -l` |
| The agent key store | The secret key copy, unlocked by the passphrase | `~/.gnupg/private-keys-v1.d/<keygrip>.key` |
| The GnuPG keyring | The key itself, for an OpenPGP key | `gpg --list-keys --with-keygrip` |

The identity list has two sources. `ssh-add` writes a keygrip line into `~/.gnupg/sshcontrol`. An OpenPGP key carries the `Use-for-ssh` attribute instead.

Removing a key from the identity list does not remove it from the key store. The agent can still sign with it.

## Find the registered key

List the identities. The first line is the key that the agent tries first.

```bash
ssh-add -l
```

Map an identity to its agent keygrip.

```bash
gpg-connect-agent 'keyinfo --ssh-list --ssh-fpr' /bye
```

The keygrip is in column 3. The SSH fingerprint is in the `P` field.

An OpenPGP key that carries the `Use-for-ssh` attribute does not appear in that output. Map it with the public keyring instead.

```bash
gpg --export-ssh-key <fingerprint> | ssh-keygen -lf -
gpg --list-keys --with-keygrip <fingerprint>
```

The first command prints the SSH fingerprint. The second prints the keygrip of the auth subkey.

## Replace the registered key

1. Add the new key. The agent asks for the passphrase.

   ```bash
   ssh-add ~/.ssh/agent-keys/<new-name>
   ```

2. Remove the old key. Use the next section.

3. Check the result.

   ```bash
   ssh-add -l
   ```

The new key must be the first line. The old key must be gone.

## Remove a key from the agent

### 1. Drop the secret from the key store

```bash
gpg-connect-agent 'delete_key <keygrip> --force' /bye
```

The agent asks for a confirmation through the pinentry program. Run the command in a terminal. A shell without a terminal gets `Operation cancelled`, and the key stays.

The interactive shell on this host points the agent at the current terminal before each command. The file `dot_shell/zsh/12-gpg.zsh` owns that wiring.

### 2. Take the key out of the identity list

A key that `ssh-add` added has a keygrip line in `~/.gnupg/sshcontrol`. Delete the line. A keygrip prefixed with `!` disables the line instead.

An OpenPGP key needs the attribute cleared.

```bash
gpg-connect-agent 'keyattr <keygrip> Use-for-ssh: false' /bye
```

A key with both a `sshcontrol` line and the attribute needs both steps.

### 3. Check the result

```bash
ssh-add -l
gpg-connect-agent 'keyinfo --ssh-list --ssh-fpr' /bye
```

The key must be absent from both outputs.

## Commands that report success and change nothing

Measured on 2026-12-03 with gnupg 2.4.9, against a throwaway agent with its own `GNUPGHOME`.

| Command | Result |
|---|---|
| `ssh-add -d <file.pub>` | Prints `Identity removed`. The key stays in the identity list, the key store, and `sshcontrol`. |
| `ssh-add -D` | Prints `All identities removed`. Nothing is removed. |
| `gpg-connect-agent 'forget_passphrase <keygrip>' /bye` | `ERR 67109139 Unknown IPC command`. The command does not exist in 2.4.9. |
| `gpg-connect-agent 'keyattr --list' /bye` | `ERR 67108954 Invalid parameter`. |

The passphrase cache expires on its own. The limits come from `~/.gnupg/gpg-agent.conf`.

```bash
gpgconf --list-options gpg-agent
```

This host sets `default-cache-ttl-ssh 14400` and `max-cache-ttl-ssh 86400`.

To flush every cached passphrase, end the agent. The next use starts a fresh agent.

```bash
gpgconf --kill gpg-agent
```

## What chezmoi owns

| Path | Owner | Effect |
|---|---|---|
| `~/.gnupg/sshcontrol` | Not managed | Edit it by hand. Chezmoi does not restore it. |
| `~/.gnupg/gpg-agent.conf` | `private_dot_gnupg/private_gpg-agent.conf.tmpl` | Chezmoi rewrites the file on every apply. Put a change to the cache lifetimes or the pinentry program in the template. |
| `~/.ssh/agent-keys/` | `dot_ssh/` | Put new key files here. |

## House rules

- The agent is `gpg-agent`. Never start a separate `ssh-agent`.
- Read the socket path with `gpgconf --list-dirs agent-ssh-socket`. The path holds the user ID.
- Never read a private key file to learn which key it is. Ask the agent.
- The steps above never touch the GnuPG keyring. Ask the user before you delete a key from it.

## See also

- `dot_agents/skills/ssh/SKILL.md` — the agent rules and the key layout.
- `.agents/docs/cache/ssh/2026-11-15-gpg-agent-ssh-key-remove-and-passphrase.md` — the measured agent commands.
- `man gpg-agent` — the key order and the `sshcontrol` file format.
