# minimax-plan

MiniMax plan (Token Plan / M Plan) prices, quota windows, key types, and the difference between
using the plan directly and routing it through OpenRouter BYOK.

## Entries

| Date | Entry | Source | Freshness | Notes |
|---|---|---|---|---|
| 2026-11-21 | [MiniMax plan vs OpenRouter BYOK](2026-11-21-minimax-plan-vs-openrouter-byok.md) | MiniMax M Plan and Token Plan docs, OpenRouter BYOK docs and model page, OpenCode Quota provider docs | check 2027-02 | Plan keys and balance keys are separate. OpenRouter BYOK charges 5% above $25,000/month of list-price usage, and it can silently fall back to OpenRouter credits. OpenRouter reports per-request latency, cost, provider, cache and fallback data. MiniMax reports only quota remaining. MiniMax caches automatically, with no `cache_control` on M3 or M3.1 Flash. |
