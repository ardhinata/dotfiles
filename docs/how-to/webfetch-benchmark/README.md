# docs/how-to/webfetch-benchmark/

A benchmark kit for tools that fetch a URL and return text. It compares any
fetch tool against the native OpenCode `webfetch` baseline with one shared
methodology.

| File | Holds |
|---|---|
| [methodology.md](methodology.md) | The repeatable procedure: targets, protocol, scoring, fairness rules. |
| [ground-truth.md](ground-truth.md) | Five must-appear excerpts per target URL, plus structure probes. |
| [results/](results/) | One results file per tool, dated. |

## How to test a new tool

1. Read [methodology.md](methodology.md) and follow the protocol.
2. Check each output against [ground-truth.md](ground-truth.md).
3. Write `results/<YYYY-MM-DD>-<tool-slug>.md` with the scoring table.

## Results

| Date | Tool | Mean score (0–5) | Mean coverage (n/30) | Result file |
|------|------|------------------|----------------------|-------------|
| 2026-12-01 | native OpenCode webfetch | 2.5 | 25 | [results/2026-12-01-webfetch-native.md](results/2026-12-01-webfetch-native.md) |
| 2026-12-01 | firecrawl CLI v1.30.0 | 3.8 | 29 | [results/2026-12-01-firecrawl.md](results/2026-12-01-firecrawl.md) |
| 2026-12-01 | parallel-cli (Parallel AI) | 1.0 | 5 | [results/2026-12-01-parallel-cli.md](results/2026-12-01-parallel-cli.md) |
| 2026-12-01 | tavily CLI v1.0.2 | 4.2 | 29 | [results/2026-12-01-tavily-cli.md](results/2026-12-01-tavily-cli.md) |
| 2026-12-01 | tinyfish CLI v0.59.0 | 3.7 | 24 | [results/2026-12-01-tinyfish.md](results/2026-12-01-tinyfish.md) |
| 2026-12-01 | jina CLI v0.1.0 | 2.5 | 22 | [results/2026-12-01-jina.md](results/2026-12-01-jina.md) |

OpenWrt now runs the Anubis JS challenge, so no plain-HTTP fetch tool reads
it. See the results file.
