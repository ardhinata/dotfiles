# MiniMax plan vs OpenRouter BYOK: prices, quotas, and what metrics survive

Checked 2026-11-21. Sources: `platform.minimax.io/docs/m-plan/*`,
`platform.minimax.io/subscribe/token-plan`, `minimax.io/m-plan`, `quotum.app/guides/minimax-coding-plan`
(2026-11-18), `openrouter.ai/docs/guides/overview/auth/byok`, `openrouter.ai/docs/faq`,
`openrouter.ai/minimax/minimax-m3.1-flash`, the `openrouter-api` skill's `verified-endpoints.md`,
`platform.minimax.io/docs/api-reference/text-prompt-caching`, the OpenCode Quota `providers.md`.
Freshness: prices and quotas move; re-check before a purchase or a plan change.

## Plans

- **Token Plan (legacy).** No longer sold. Existing subscribers keep it at the same price while
  auto-renewal stays on. Tiers: Plus $20/mo, Max $50/mo, Ultra $120/mo (annual = 10 months' price).
  On the plan page: about 1.7B / 5.1B / 12.5B M3 tokens per month, 3-4 / 4-5 / 6-7 concurrent
  agents.
- **M Plan** replaced it for new purchases on 2026-11-18. Tiers: Go $22/mo (1x), Explore $55/mo (3x),
  Build $132/mo (7.5x). Text model is M3.1 Flash only. Explore and Build add H3 image and video.
- Two windows: a 5-hour rolling window and a weekly window. Both start at first use. Unused quota
  does not carry over. Image and video count against the week only.
- Rate limits are separate from quota: RPM/TPM throttling, worse at peak (weekdays about
  15:00-17:30), typically clearing in about a minute.
- The plan is for interactive individual use. MiniMax recommends pay-as-you-go for production.

## Key types

- `sk-cp-...` belongs to the plan. It never draws on the account balance.
- `sk-api-...` is the pay-as-you-go key. Spelling of the two prefixes varies by source, but the
  split is real: a plan key and a balance key are separate credentials.
- Quota endpoint: `GET https://www.minimax.io/v1/token_plan/remains` with
  `Authorization: Bearer <plan key>`.
- The plan key works on the OpenAI-compatible API and on the Anthropic-compatible API
  (`https://api.minimax.io/anthropic/v1`), so a third-party router can forward it.

## Pay-as-you-go prices, USD per 1M tokens

| Model | Input | Cache read | Output |
|---|---|---|---|
| MiniMax-M3.1-Flash | 0.15 | 0.015 | 0.60 |
| MiniMax-M3 | 0.30 | 0.06 (to 512K input) | 1.20 |

OpenRouter charges the same for the `minimax` provider. Independent hosts of the same open-weight
model are cheaper: StreamLake and Wafer at 0.135 / 0.54, Makora at 0.17 / 0.40.

## OpenRouter BYOK

- Fee: 5% of the list price of the model and provider, above a monthly allowance.
- Allowance: Pay-as-you-go $25,000 of list-price inference per month. Enterprise is custom. The old
  figure of 1M requests per month was retired on 2026-07-14.
- BYOK routes only to endpoints that pass the workspace data policies. The fee is charged to
  OpenRouter credits, so a credit balance is needed even when all inference runs on your key.
- Default behaviour falls back to OpenRouter shared capacity when the key fails or the key's model
  filter excludes the model. That fallback spends OpenRouter credits.
- The BYOK fee is computed from OpenRouter's list price, not from what the provider bills you. A
  subscription key billed as flat quota still shows a list-price number in `/generation`.

## What each side reports

OpenRouter: `GET /api/v1/generation?id=...` gives `provider_name`, `latency`, `generation_time`,
`total_cost`, `upstream_inference_cost`, `cache_discount`, `tokens_prompt`, `tokens_completion`,
`native_tokens_cached`, `native_tokens_reasoning`, `is_byok`, and `provider_responses[]` for
fallback attempts. `GET /api/v1/activity` gives daily rows per model and provider with request and
token counts and `byok_requests` vs `requests`.

MiniMax: no per-request history. Only quota remaining (endpoint above, or Billing > Token Plan) and
the usage fields in each response. OpenCode records per-message tokens and (list-price) cost, and
`@slkiser/opencode-quota` has a built-in MiniMax Token Plan provider that reads the quota endpoint
automatically, keyed off the `minimax` and `minimax-coding-plan` provider ids.

## Caching

- MiniMax caches automatically on M3.1 Flash and M3, with a 512-token minimum. Prefix order is tools,
  then system, then messages.
- `cache_control` markers are not supported on M3 or M3.1 Flash, so the Anthropic wire and the
  OpenAI wire behave the same for caching.
- Cache reads appear as `usage.cache_read_input_tokens` (Anthropic wire) or
  `usage.prompt_tokens_details.cached_tokens` (OpenAI wire).

## Model coverage on the plan

- New M Plan text coverage is M3.1 Flash only.
- Legacy Token Plan advertises the M3/M2.7 family. M2.5 and M2.7 closed to new users on 2026-10-19
  and retired on 2026-11-18. Plan traffic that names them was served by M3.1 Flash from 2026-10-19.
- The Anthropic-compatible endpoint serves only M3.1 Flash and M3.
