# docs/how-to/

How-to guides for the parts of this setup that need an action on each
machine.

## Guides

| Guide | Covers |
|---|---|
| [Add a shellx environment variable to the shells](add-a-shellx-env-var.md) | Add one API key from the shellx store to the user shell and to the shell that OpenCode starts. |
| [Embedding dimensions proxy deployment](embedding-dimensions-proxy-deployment.md) | Install the local embeddings proxy on Linux and macOS, start it as a user service, and point Magic Context and AFT at it. |
| [Web fetch benchmark](webfetch-benchmark/README.md) | A reusable kit to benchmark any URL-to-text fetch tool against the native OpenCode webfetch, with per-URL excerpt ground truth and per-tool result files. |
| [Prezto modules per operating system](prezto-modules-per-os.md) | Which prezto modules each operating system loads, which ones it skips, and how a change reaches the shell. |
| [Change or remove a key in the gpg-agent SSH list](gpg-agent-ssh-key.md) | Find the key that the agent offers over SSH, replace it, and drop it from the agent. |

## Related source

| Path | Holds |
|---|---|
| `dot_shell/helper/executable_embedding_dimensions_proxy.py` | The proxy script. Chezmoi deploys it as `~/.shell/helper/embedding_dimensions_proxy.py`. |
| `dot_config/systemd/user/embedding-dimensions-proxy.service` | The Linux unit file. |
| `dot_config/private_cortexkit/` | The Magic Context and AFT configs that name the proxy endpoint. |
