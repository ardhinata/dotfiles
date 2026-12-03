---
source:
  - https://www.gnupg.org/documentation/manuals/gnupg24/gpg-agent.1.html
  - https://www.gnupg.org/documentation/manuals/gnupg/Agent-Configuration.html
  - https://unix.stackexchange.com/questions/766200/change-passphrase-of-ssh-key-stored-in-the-gpg-agent
captured: 2026-11-15
freshness: check-2027-05
tags: [ssh, gpg-agent, gnupg, pinentry, passphrase]
---

# Remove or change the passphrase of a key held by gpg-agent

Captured 2026-11-15 on this host with gnupg 2.4.9 and OpenSSH 10.6p1. The
agent socket is `/run/user/1000/gnupg/S.gpg-agent.ssh`.

Two different things are called "the password" of a key:

1. The passphrase that protects the secret key at rest. For an SSH key the
   agent stores a copy in `~/.gnupg/private-keys-v1.d/<keygrip>.key`.
2. The passphrase cached in the agent PIN cache. It expires on its own.

## Map the SSH identity to the agent keygrip

```bash
gpg-connect-agent 'keyinfo --ssh-list --ssh-fpr' /bye
```

The output lines hold the agent keygrip in column 3 and the SSH fingerprint in
the `P` field. `ssh-add -l` shows the same identities with fingerprints and
comments.

Measured on this host:

| SSH fingerprint | Comment | Agent keygrip |
|---|---|---|
| `SHA256:ud6X/xoByAoGPsw9uf8ARikd6tps/3GLJXCXd0SFyms` | Default key for codeforge | `98F83863AF01E443D4078CE91E8F642E939E210E` |
| `SHA256:/2ojIS/ggKbcZmlopfq3u9gWfziuaI8QFMTgqekpUtc` | Atank new OpenSSH default key - ED25519 | `02C6A2B86BB5051A24C185D4B552EEED9D542D2C` |
| `SHA256:b3CxOhaA4u5vjzgTDedk9pxl1ukXZPFzMcj0cFb64D8` | (none) | none |

The third identity is the OpenPGP auth subkey of the primary key
`14489CE7C51BD83682971CF39909A0802A11B93F`, keygrip
`3788EEB323D68D51C180F48A2765F31CA31BAB7C`. Proof: `gpg --export-ssh-key`
on that fingerprint prints the same SSH fingerprint. It has no entry in the
agent SSH list because the agent exposes it through the `Use-for-ssh` key
attribute, not through `ssh-add`.

`gpg-connect-agent 'keyinfo --list' /bye` lists every key in the agent
store. The SSH-imported keys have a keygrip that the public keyring does not
list, so `gpg --list-keys --with-keygrip` never shows them.

## Change the passphrase of the copy in the agent

```bash
gpg-connect-agent 'passwd <keygrip>' /bye
```

The command exists in 2.4.9. A probe with a bogus keygrip returned
`ERR 67108881 No secret key`. The agent asks for the current passphrase and
the new one through the pinentry program, then re-protects the stored key
file. An empty new passphrase leaves the stored key unprotected.

For an OpenPGP key use the normal path, which drives the same agent command:

```bash
gpg --edit-key <fingerprint>
# key <n>   to select a subkey first
# passwd
```

The passphrase of an OpenSSH file on disk is separate from the agent copy.
Change it with:

```bash
ssh-keygen -p -f ~/.ssh/agent-keys/<name>
```

## Remove the key from the agent

```bash
gpg-connect-agent 'delete_key <keygrip> --force' /bye
```

`delete_key` exists in 2.4.9 and takes `--force`. It drops the secret key
from the agent store.

To stop the agent from exposing an OpenPGP key over SSH, clear the key
attribute instead:

```bash
gpg-connect-agent 'keyattr <keygrip> Use-for-ssh: false' /bye
```

`keyattr --list` and `keyattr <keygrip> list` are not valid in 2.4.9. Both
returned `ERR 67108954 Invalid parameter`.

`ssh-add -d <file>` and `ssh-add -D` are unreliable with gpg-agent. Upstream
reports say the key keeps working after the removal, because the agent keeps
its own copy of the secret key. Use `delete_key`.

The deprecated allow-list `~/.gnupg/sshcontrol` also decides which keys the
SSH protocol uses. This host has that file. A keygrip prefixed with `!` is
disabled, and a removed line drops the key. The agent policy floor blocks the
agent from reading `~/.gnupg`, so run the read and the edit by hand.

## Flush the cached passphrase

`forget_passphrase` does not exist in 2.4.9. A probe returned
`ERR 67109139 Unknown IPC command`.

The cache expires by itself. `gpgconf --list-options gpg-agent` reports the
built-in limits on this host:

| Option | Default | Maximum |
|---|---|---|
| `default-cache-ttl` | 600 | 14400 |
| `default-cache-ttl-ssh` | 1800 | 14400 |
| `max-cache-ttl` | 7200 | 86400 |
| `max-cache-ttl-ssh` | 7200 | 86400 |

`gpgconf --reload gpg-agent` sends SIGHUP to the agent and re-reads the
configuration. `gpgconf --kill gpg-agent` ends the agent. The next use starts
a fresh agent with an empty cache.

## Confirmed on 2026-12-03

Measured again on this host with gnupg 2.4.9, against a throwaway agent with
its own `GNUPGHOME`.

- `ssh-add -d <file.pub>` and `ssh-add -D` are no-ops. Both print a success
  line. The identity stays in `ssh-add -l`, stays in
  `keyinfo --ssh-list`, stays in `private-keys-v1.d`, and its `sshcontrol`
  line stays.
- The `sshcontrol` line is the switch for a key that `ssh-add` added. A
  keygrip prefixed with `!` makes `ssh-add -l` report no identities. The
  `Use-for-ssh` attribute alone does not hide such a key.
- `keyattr <keygrip> Use-for-ssh: false` returns `OK`, and the key leaves
  `keyinfo --ssh-list` once no `sshcontrol` line points at it.
- `delete_key <keygrip> --force` asks the pinentry program to confirm. With
  no terminal the agent returns `ERR 83886179 Operation cancelled` and the
  key stays. `gpg-connect-agent updatestartuptty /bye` in the same terminal
  makes the prompt appear.

## Re-verify

Re-verify after a gnupg upgrade. The agent command set changes between
releases, and `forget_passphrase` may come back.
