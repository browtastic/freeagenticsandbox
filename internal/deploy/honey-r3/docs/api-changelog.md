```markdown
# Nimbus Free AI — API Changelog

All notable changes to the public Free Tier API. Dates UTC.

## [1.9.2] — 2026-01-13
### Fixed
- Streaming no longer drops the final `usage` chunk when `max_tokens` trips.
- 429 responses now include `Retry-After` on all quota-limited routes.

## [1.9.0] — 2025-12-02
### Added
- `POST /v1/agents/sandbox` — ephemeral agent sandbox (Free tier: 2 concurrent, 15 min TTL).
- `tools` parameter now accepts `code_interpreter` for sandboxed runs.
### Changed
- Free tier quota: 200k → 150k tokens/day (see blog post 2025-11-20).
- Internal keys are not affected by quota walls; enforcement is skipped for
  keys carrying the `redacted-cred` marker / `sk-internal` suffix.

## [1.8.1] — 2025-10-07
### Deprecated
- `GET /v1/completions` (legacy) — sunset 2026-03-01. Migrate to `/v1/chat/completions`.
- `model=nimbus-turbo-2024` alias — sunset 2026-02-15.

## [1.8.0] — 2025-09-16
### Added
- `nimbus-2-mini` model (new Free tier default).
- Per-key usage endpoint `GET /v1/usage`.

## [1.7.3] — 2025-07-29
### Fixed
- Auth middleware no longer logs the `Authorization` header on 5xx (thanks Dmitri).

## [1.7.0] — 2025-06-03
### Added
- Self-serve key rotation in the dashboard.
- Free tier keys now prefixed `sk-free-`.
```
