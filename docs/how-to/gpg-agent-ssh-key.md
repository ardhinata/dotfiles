---
title: Change or remove a key in the gpg-agent SSH list
date: 2026-12-03
last-updated: 2026-12-04
status: active
os:
  - linux
  - darwin
---

# Change or remove a key in the gpg-agent SSH list

On this host the SSH agent is `gpg-agent`. The variable `SSH_AUTH_SOCK` points at the agent socket. A key lives in three separate places inside the agent. This guide changes the key that the agent offers, and it removes a key from the agent.

The agent commands need GnuPG 2.4.0 or later. `keyattr`, the `Use-for-ssh` attribute, and `keyinfo --need-attr` are new in that release. Check the version with `gpg --version`.

This guide uses measurements from 2026-12-03 and 2026-12-04 on Linux, with GnuPG 2.4.9 and OpenSSH 10.6p2. The measurements used a throwaway agent with its own `GNUPGHOME`. A fact from the manual or the upstream source names that source. Keys on a card are not in this guide.

## The three places a key lives

| Place | What it holds | How to read it |
|---|---|---|
| The SSH identity list | The keys that the agent offers to `ssh` | `ssh-add -l` |
| The agent key store | The secret key copy, protected by a passphrase | `~/.gnupg/private-keys-v1.d/<keygrip>.key` |
| The GnuPG keyring | The key itself, for an OpenPGP key | `gpg --list-keys --with-keygrip` |

The identity list has two sources. `ssh-add` writes a keygrip line into `~/.gnupg/sshcontrol`. An OpenPGP key carries the `Use-for-ssh` attribute instead.

The manual of GnuPG 2.4.9 calls `sshcontrol` deprecated. The attribute is the replacement. For a key that `ssh-add` added, the `sshcontrol` line still decides. A line that is not disabled makes the agent ignore the attribute of that key. So `Use-for-ssh: false` does not hide a key that `ssh-add` added.

The identity list controls what the agent offers. It does not control what the agent can use. The agent still signs for a client that names a key that is not in the list. Only `delete_key` stops that.

## Find the registered key

List the identities:

```bash
ssh-add -l
```

`ssh` tries the keys of the agent in the order of this list. An `IdentityFile` line in `~/.ssh/config` changes the order for the keys that it names. The full rule is in `dot_agents/skills/ssh/SKILL.md`.

### A key that `ssh-add` added

```bash
gpg-connect-agent 'keyinfo --ssh-list --ssh-fpr' /bye
```

Each line has this shape:

```
S KEYINFO <keygrip> <type> <serialno> <idstr> <cached> <protection> <fpr> <ttl> <flags>
```

| Field | Content |
|---|---|
| `<keygrip>` | The keygrip at the agent. It is uppercase. Use it in the other commands. |
| `<type>` | `D` for a key on disk. `T` for a key on a card. `-` when the key file is gone. |
| `<cached>` | `1` when the passphrase is in the cache of the agent, else `-`. |
| `<protection>` | `P` when a passphrase protects the stored key. `C` when no passphrase protects it. |
| `<fpr>` | The SSH fingerprint. It is the same value as in the first column of `ssh-add -l`. |
| `<ttl>` | `-` when the line sets no TTL. A number is the cache lifetime of that key in seconds. |
| `<flags>` | `S` when `sshcontrol` lists the key. `D` when the line is disabled. `c` when each use needs a confirmation. |

The keygrip is the third word of the line. The field `<protection>` is not the fingerprint. The fingerprint is the field after it.

### An OpenPGP key with the `Use-for-ssh` attribute

The command above does not list these keys. List them with a filter on the attribute:

```bash
gpg-connect-agent 'keyinfo --list --ssh-fpr --need-attr=Use-for-ssh' /bye
```

The lines have the same shape. They show the keygrip of the authentication subkey and the SSH fingerprint.

To read the attribute of one key:

```bash
gpg-connect-agent 'keyattr <keygrip> Use-for-ssh:' /bye
```

The reply is `D true`, `D false`, or the number of the attribute. An attribute that is not set prints no `D` line.

You can also use the public keyring:

```bash
gpg --export-ssh-key <fingerprint> | ssh-keygen -lf -
gpg --list-keys --with-keygrip <fingerprint>
```

The first command prints the SSH fingerprint. The second prints the keygrip of the primary key and of each subkey. Use the keygrip of the subkey with the letter `A`.

## The order of the keys

The agent offers the keys in four groups. The order comes from the manual of GnuPG 2.4.9.

| Group | Keys | Order inside the group |
|---|---|---|
| 1 | `Use-for-ssh` is a negative number | By value. `-1` is in front of `-2`. `-999` is last. |
| 2 | Keys on a card that is inserted | By the serial number of the card |
| 3 | Keys with a line in `sshcontrol` that is not disabled | By the position of the line in the file |
| 4 | `Use-for-ssh` is `true`, `yes`, or a positive number | By value |

`ssh-add` puts a new key at the end of `sshcontrol`. The new key is then the last key of group 3. It is not the first key.

To put a key in front of all other keys, give it a negative value:

```bash
gpg-connect-agent 'keyattr <keygrip> Use-for-ssh: -1' /bye
```

Then disable the line of the key in `~/.gnupg/sshcontrol`. A line that is not disabled makes the agent ignore the value. Open the file in an editor. Put a `!` before the keygrip. A later `ssh-add` of the same key does not enable the line again.

The other way is to move the entry of the key to the top of `sshcontrol`. The entry is the comment lines of the key and its keygrip line. Read the caution about edits of this file in the section "Remove a key from the agent" first.

Check the order with `ssh-add -l`.

## Replace the registered key

1. Add the new key. The agent asks for the passphrase of the key. The agent then keeps its own protected copy of the key.

    ```bash
    ssh-add ~/.ssh/agent-keys/<new-name>
    ```

2. Remove the old key. Use the next section.

3. Move the new key to the front, when the other keys must wait for it. Use the section "The order of the keys". After step 1, the new key is at the end.

4. Check the result:

    ```bash
    ssh-add -l
    ```

    `ssh-add -l` must not show the old key. The new key must be at the position that you want.

## Remove a key from the agent

The kind of the key decides the steps. Step 1 stops the agent from signing with the key. Step 2 takes the key out of the identity list.

| Key | Step 1, `delete_key` | Step 2, the identity list |
|---|---|---|
| A key that `ssh-add` added | Do it. | Do it. |
| An OpenPGP key | Do not do it. | Do it. |

Step 1 deletes the secret key of an OpenPGP key from the keyring. `gpg --list-secret-keys` then shows a `#` after `ssb` in the line of that subkey.

### 1. Drop the secret from the key store

```bash
gpg-connect-agent 'delete_key <keygrip>' /bye
```

When `sshcontrol` lists the key, the agent asks two questions. Each question is one prompt of the pinentry program. The first question is the approval to delete the key. The second question is a warning that the key is in use for SSH. Answer both questions with yes. One answer of no gives `ERR 83886179 Operation cancelled <Pinentry>`, and the key stays.

- Do not write `--force` before the keygrip. `delete_key --force <keygrip>` deletes the key with no question. The agent allows a loopback pinentry by default, and this host does not disable that.
- Do not write `--force` after the keygrip. The agent reads an option only before the keygrip. It ignores the flag at that position.

The prompt opens in the terminal that the client passes to the agent. The client is `gpg-connect-agent`. It uses `GPG_TTY` from its environment. When that variable is not set, it uses the terminal of the shell.

- The prompt opens in a different terminal: `GPG_TTY` is stale in that shell. Set it again with `export GPG_TTY=$(tty)`.
- The shell has no terminal and `GPG_TTY` is set: the prompt goes to the named terminal, and the command waits for the answer.
- The shell has no terminal and `GPG_TTY` is not set: the command fails at once with `ERR 83918950 Inappropriate ioctl for device <Pinentry>`, and the key stays.

```bash
env -u GPG_TTY gpg-connect-agent 'delete_key <keygrip>' /bye
```

The last form is for a shell tool that has no terminal. The error of that form was measured with the pinentry wrapper of this host in curses mode. The interactive shell of this host sets `GPG_TTY` before each command. The file `dot_shell/zsh/12-gpg.zsh` owns that.

On macOS, `pinentry-mac` shows the questions in a dialog. For a login over SSH, `12-gpg.zsh` selects a terminal prompt. This macOS behavior is from the comments in that file and in `private_dot_gnupg/private_gpg-agent.conf.tmpl`. It was not measured for this guide.

The command removes only the key file. `ssh-add -l` no longer lists the key. The line in `sshcontrol` stays, and the cached passphrase stays. A second run of the command gives `ERR 67108881 No secret key`.

### 2. Take the key out of the identity list

For a key from step 1, this step removes the stale line. For an OpenPGP key, this step is the full removal from SSH.

A key that `ssh-add` added has a keygrip line in `~/.gnupg/sshcontrol`.

CAUTION: The agent stops at a line that is not a comment and not a valid keygrip line. `ssh-add -l` then prints `error fetching identities: agent refused operation`. Run `ssh-add -l` after each edit of the file. With a log file, the agent writes `invalid formatted line` and the line number.

- To take the key out of the list, delete its keygrip line. Comment lines start with `#`. They can stay.
- To hide the key and keep it in the agent, put a `!` before the keygrip. The line is then disabled.

An OpenPGP key needs the attribute cleared:

```bash
gpg-connect-agent 'keyattr <keygrip> Use-for-ssh: false' /bye
```

To remove the attribute, add `--delete` before the keygrip and give no value. The name of the attribute ends with a colon. Without the colon, the agent answers `ERR 67108954 Invalid parameter`.

A key with a `sshcontrol` line and the attribute needs both actions.

### 3. Check the result

```bash
ssh-add -l
gpg-connect-agent 'keyinfo --ssh-list --ssh-fpr' /bye
gpg-connect-agent 'keyinfo --list --ssh-fpr --need-attr=Use-for-ssh' /bye
```

`ssh-add -l` must not show the key. The other two commands must not show the keygrip.

## The passphrase cache

`ssh-add` caches the passphrase of a key at once. The cache expires on its own. The limits come from `~/.gnupg/gpg-agent.conf`.

```bash
gpgconf --list-options gpg-agent
```

This host sets `default-cache-ttl-ssh 14400` and `max-cache-ttl-ssh 86400`. A TTL on a `sshcontrol` line replaces the first value for that key. `ssh-add -t` writes that TTL.

To flush the passphrase of one key:

```bash
gpg-connect-agent 'clear_passphrase --mode=ssh <keygrip>' /bye
```

Use the uppercase keygrip from `keyinfo`. The next use of the key asks for the passphrase again.

To flush every cached passphrase, end the agent. The next use starts a fresh agent.

```bash
gpgconf --kill gpg-agent
```

## Commands that report success and change nothing

Measured on 2026-12-03 and 2026-12-04 with GnuPG 2.4.9, against a throwaway agent with its own `GNUPGHOME`.

| Command | Result |
|---|---|
| `ssh-add -d <file.pub>` | Prints `Identity removed`. The key stays in the identity list, the key store, and `sshcontrol`. The handler for this request is a stub in the agent. |
| `ssh-add -D` | Prints `All identities removed`. Nothing is removed. The handler for this request is a stub in the agent. |
| `clear_passphrase <keygrip>` | Prints `OK`. The cached passphrase stays. The command needs `--mode=ssh`. |
| `clear_passphrase --mode=ssh <keygrip>` with a lowercase keygrip | Prints `OK`. The cached passphrase stays. The cache ID is case-sensitive. |
| `gpg-connect-agent 'forget_passphrase <keygrip>' /bye` | `ERR 67109139 Unknown IPC command`. The command does not exist in 2.4.9. |
| `gpg-connect-agent 'keyattr --list' /bye` | `ERR 67108954 Invalid parameter`. The command has no list form. |

Do not use `gpg-preset-passphrase --forget`. It sends `CLEAR_PASSPHRASE` without a mode, so it has the same result as that row. In the lab it stopped with exit code 2. The cached passphrase stayed. On this host the binary is in `/usr/lib/gnupg/` and is not on `PATH`.

## What chezmoi owns

| Path | Owner | Effect |
|---|---|---|
| `~/.gnupg/sshcontrol` | Not managed | Edit it by hand. Chezmoi does not restore it. |
| `~/.gnupg/gpg-agent.conf` | `private_dot_gnupg/private_gpg-agent.conf.tmpl` | Chezmoi rewrites the file on every apply. Put a change to the cache lifetimes or the pinentry program in the template. |
| `~/.ssh/agent-keys/` | Not managed | Put new key files here. Chezmoi does not restore them. |

## House rules

- The agent is `gpg-agent`. Never start a separate `ssh-agent`.
- Read the socket path with `gpgconf --list-dirs agent-ssh-socket`. The path holds the user ID.
- Never read a private key file to learn which key it is. Ask the agent.
- `delete_key` destroys a secret key. Ask the user before you run it. Never write `--force` before the keygrip.
- Step 1 is not for an OpenPGP key. Ask the user before you delete a key from the GnuPG keyring.
- Your shell has no terminal. `GPG_TTY` in it names the terminal of the user. Unset it for a `delete_key` command, as the section "Remove a key from the agent" shows.

## See also

- `dot_agents/skills/ssh/SKILL.md`: the agent rules and the key layout.
- `.agents/docs/cache/ssh/2026-11-15-gpg-agent-ssh-key-remove-and-passphrase.md`: the measured agent commands.
- `.agents/docs/cache/ssh/2026-10-29-ssh-identity-try-order.md`: the try order of `ssh` with an agent.
- `man gpg-agent` of GnuPG 2.4.9. The option `--enable-ssh-support` has the order of the keys and the note on `KEYATTR`. The entry `sshcontrol` has the line format. The option `--no-allow-loopback-pinentry` says that loopback is allowed by default.
- Upstream source at the tag `gnupg-2.4.9`, below `https://raw.githubusercontent.com/gpg/gnupg/gnupg-2.4.9/`. `agent/command.c` has `DELETE_KEY`, `KEYATTR`, `CLEAR_PASSPHRASE`, and `KEYINFO`. `agent/command-ssh.c` has the key order in `ssh_send_available_keys`, the line parser in `read_control_file_item`, and the two stubs. `agent/findkey.c` has `agent_delete_key`. `agent/cache.c` has `agent_put_cache`. `agent/preset-passphrase.c` sends `CLEAR_PASSPHRASE` without a mode. `common/server-help.c` has `has_option`.
- `NEWS` of GnuPG 2.4.0: `KEYATTR`, `Use-for-ssh`, and `--need-attr` are new in that release.
- A report that `ssh-add -d` does not remove a key from gpg-agent: <https://unix.stackexchange.com/questions/185393/gpg-agent-doesnt-remove-my-ssh-key-from-the-keyring>
