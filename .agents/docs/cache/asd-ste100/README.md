# asd-ste100

Facts about the ASD-STE100 checker toolchain: what the upstream package
offers, how to install it, and how it differs from the local script.

## Entries

| Date | Entry | Source | Freshness | Notes |
|---|---|---|---|---|
| 2026-10-28 | [The upstream ASD-STE100 checker: capabilities and install path](2026-10-28-upstream-checker-capabilities.md) | github.com/sourdough-bread/asd-ste100-checker at `e193ecdd`, PyPI JSON API, live `ste100 doctor` and `check` runs | check 2027-04 | The package is not on PyPI, so upstream's own install command fails. Its 12 rule ids cover the dictionary and part-of-speech families the local script cannot check. A `run_once_` chezmoi script installs it on a new host. |
