# Ground truth excerpts

Five must-appear strings per target URL. The strings come from search-index
excerpts of the live pages, collected 2026-12-01. Match rule: substring after
collapsing runs of whitespace; case and punctuation matter.

| # | URL | Class | Excerpts (5) |
|---|-----|-------|--------------|
| 1 | openwrt.org `sqm-details` | Wiki, DokuWiki, Anubis JS challenge | `CAKE deals with traffic classification by dividing it up into priority tins` · `a single Netflix stream to one internal computer gets the same bandwidth as a single BitTorrent stream` · `packet-backspill` · `diffserv3` · `per-host fairness` |
| 2 | wiki.archlinux.org `Dm-crypt/System_configuration` | Wiki, static, code + tables | `x-initrd.attach` · `HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block encrypt lvm2 filesystems fsck)` · `hook, dracut and Booster` · `The kernel parameters you need to specify depend on whether` · `non-root mounts only` |
| 3 | learn.sparkfun.com DIY GNSS reference station | Tutorial, JS-heavy | `Use STRSVR as the Server and RTK2GO as a Caster` · `Example14_NTRIPServer` · `within 10km of your base` · `We recommend SW Maps heartily` · `the port is almost always 2101` |
| 4 | strandsagents.com `memory/managing-memory` | Docs, Astro/Starlight | `memory is the one that crosses sessions` · `BedrockKnowledgeBaseStore` · `add_tool_config=True` · `runs every 5 turns by default` · `without replaying past conversations` |
| 5 | developer.mozilla.org CORS guide | Docs SPA, heavy JS | `Cross-Origin Resource Sharing (CORS) is an HTTP-header based mechanism` · `preflight` · `The CORS mechanism supports secure cross-origin requests` · `same-origin policy` · `Access-Control-Allow-Origin` |
| 6 | bufferbloat.net Cake wiki | Wiki (Trac), static | `Cake is the rollup of 3 years of deployment experience` · `tc qdisc add dev eth2 root cake bandwidth XXmbit` · `luci-app-sqm` · `Have I mentioned how much I hate offloads` · `CAKE FAQ - Frequently Asked Questions` |

## Structure probes

| # | URL | Structure to preserve |
|---|-----|-----------------------|
| 1 | openwrt | Heading hierarchy, option tables, fenced code |
| 2 | arch wiki | Fenced code blocks for `HOOKS=()` lines, tables, heading tree |
| 3 | sparkfun | Heading hierarchy, image alt text, fenced code |
| 4 | strands | Python code fences, section headings, inline code |
| 5 | mdn | Syntax tables, HTTP code blocks, heading tree |
| 6 | bufferbloat | Fenced shell commands, wiki link list |

## Re-verify rule

If one tool scores 0/5 on a URL that other tools read fine, re-run a web
search for fresh excerpts before scoring the URL against that tool. The page
may have changed since 2026-12-01.
