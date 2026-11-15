# SSH Read Allowlist

Only `~/.ssh/config`, `~/.ssh/config.d/`, and `~/.ssh/agent-keys/` may be
read. Every other path under `~/.ssh/` is secret, including
`authorized_keys`, `known_hosts`, private keys (`id_*`, `*.pem`, `keys/`),
their `.pub` siblings, agent sockets, and CA files. Do not list `~/.ssh/` 
as a first step before deciding what to read.
