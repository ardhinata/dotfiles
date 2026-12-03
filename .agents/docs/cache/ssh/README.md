# ssh

Reusable SSH client facts for this host.

## Entries

| Date | Entry | Source | Freshness | Notes |
|---|---|---|---|---|
| 2026-10-29 | [Public-key try order with a gpg-agent on this host](2026-10-29-ssh-identity-try-order.md) | `openssh-portable` master, `ssh_config(5)`, live `ssh -G` / `ssh -v` / `ssh-add -l` runs | check 2027-04 | A host's own `IdentityFile` is tried last when the agent holds that key. `IdentityFile none` is not a reset. The fix is a negated `Host` pattern in the shared defaults block. |
| 2026-11-14 | [`Match exec` in ssh_config, and what `updatestartuptty` changes](2026-11-14-ssh-match-exec-and-updatestartuptty.md) | `ssh_config(5)` on this host, the GnuPG manual, live `ssh -vvv -G` runs, and a throwaway gpg-agent with a logging pinentry | check 2027-05 | The `exec` child gets stdin `/dev/null` and a piped stdout. The command costs about 7.5 ms per ssh process and runs for `ssh -G` too. On gnupg 2.4.9 `updatestartuptty` did not change the `GPG_TTY` that the pinentry receives. |
| 2026-11-15 | [Remove or change the passphrase of a key held by gpg-agent](2026-11-15-gpg-agent-ssh-key-remove-and-passphrase.md) | `gpg-agent(1)`, the GnuPG manual, upstream reports, and live `gpg-connect-agent` probes on gnupg 2.4.9 | check 2027-05 | `delete_key <keygrip> --force` drops the agent copy. `ssh-add -d` leaves the key usable. `forget_passphrase` does not exist in 2.4.9. The third SSH identity is an OpenPGP auth subkey exposed through `Use-for-ssh`. Re-confirmed 2026-12-03: `ssh-add -D` is a no-op too, the `sshcontrol` line is the switch, and `delete_key` needs a pinentry confirmation. |
