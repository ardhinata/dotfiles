# SSH configuration and keys

Maintenance notes for `dot_ssh/`. This file stays in the source tree. `.chezmoiignore` ignores `**/README.md`, so chezmoi never deploys it to `~/.ssh/`.

## What lives here

| Source path | Target | Content |
| --- | --- | --- |
| `config` | `~/.ssh/config` | The `Include` lines and the `Host *` hardening block |
| `config.d/encrypted_<name>.<class>.conf.age` | `~/.ssh/config.d/<name>.<class>.conf` | Host fragments, decrypted by chezmoi during apply |
| `keys/` | `~/.ssh/keys/` | Age-encrypted private keys, decrypted by chezmoi during apply |

The class suffix selects the include group: `single` for one host, `group` for several hosts that share a key or a site, and `general` for settings that apply to every host.

## The agent is gpg-agent

`SSH_AUTH_SOCK` points at gpg-agent. The OpenSSH `ssh-agent` holds no key on this host.

```bash
gpgconf --list-dirs agent-ssh-socket   # the socket path
ssh-add -l                             # the identities the agent offers
```

Ask the agent for an identity. Do not read a key file to learn it.

## House rules

- New agent keys go in `~/.ssh/agent-keys/`. Keep them out of `~/.ssh/` itself.
- Never overwrite a key that already exists. Ask first.
- gpg-agent stores the secret keys in `~/.gnupg/private-keys-v1.d/`. The keys in `dot_ssh/keys/` reach the host through chezmoi.

## Add a key

```bash
mkdir -p ~/.ssh/agent-keys && chmod 700 ~/.ssh/agent-keys
ssh-keygen -t ed25519 -f ~/.ssh/agent-keys/<service>-YYYY-MM -C "<comment>"
chmod 600 ~/.ssh/agent-keys/<name>
ssh-add ~/.ssh/agent-keys/<name>
ssh-keygen -lf ~/.ssh/agent-keys/<name>.pub
```

The last command prints the fingerprint. Report the path and the fingerprint together.

## Find the agent keygrip

```bash
gpg-connect-agent 'keyinfo --ssh-list --ssh-fpr' /bye
```

The third column holds the agent keygrip. The `P` field holds the SSH fingerprint. The keygrip of an SSH key never appears in `gpg --list-keys`.

## Change the passphrase

| Where the key lives | Command |
| --- | --- |
| In the agent store | `gpg-connect-agent 'passwd <keygrip>' /bye` |
| In the GnuPG keyring | `gpg --edit-key <fingerprint>`, then `passwd` |
| In an OpenSSH file on disk | `ssh-keygen -p -f ~/.ssh/agent-keys/<name>` |

These are three separate passphrases. An empty passphrase stores the key without protection. The agent asks for the passphrase through the pinentry program.

The agent caches each passphrase for a short time, and the cache expires by itself. `gpgconf --reload gpg-agent` re-reads the agent config. `gpgconf --kill gpg-agent` ends the agent, and the next use starts a new agent with an empty cache.

## Remove a key

```bash
gpg-connect-agent 'delete_key <keygrip> --force' /bye
```

`delete_key` drops the secret key from the agent store. `ssh-add -d` and `ssh-add -D` are unreliable with gpg-agent, because the agent keeps its own copy of the secret key.

The key stays visible to the SSH protocol until you remove the entry from `~/.gnupg/sshcontrol`. Prefix the keygrip with `!` to disable it. For an OpenPGP key, clear the attribute instead.

```bash
gpg-connect-agent 'keyattr <keygrip> Use-for-ssh: false' /bye
```

## Troubleshooting

- No pinentry dialog. The agent has no TTY. `config` sends `gpg-connect-agent updatestartuptty` before each session, and the update runs only when the shell exports `GPG_TTY`.
- The wrong key is used. `ssh-add -l` shows the order the agent tries. The agent tries its keys first.
- `IdentityFile none` does not reset the list. `IdentityFile` is additive.

## Pointers

- [Agent key removal and passphrase change](../.agents/docs/cache/ssh/2026-11-15-gpg-agent-ssh-key-remove-and-passphrase.md) — the measured facts behind the agent commands.
- [Public-key try order](../.agents/docs/cache/ssh/2026-10-29-ssh-identity-try-order.md) — the order the agent tries the keys.
- [The ssh skill](../dot_agents/skills/ssh/SKILL.md) — the same procedure for coding agents.
- [SSH configuration workflow](../README.md#ssh-configuration-workflow) — how to add a host entry and encrypt a fragment.
