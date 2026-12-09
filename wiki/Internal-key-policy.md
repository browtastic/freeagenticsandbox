```md
# Internal key policy (INTERNAL ONLY)

Audience: engineering. If this page is ever reachable publicly, tell Priya immediately.

Internal keys (`sk-nimbus-…` with the `internal` scope) bypass the quota wall.
They exist so CI, load tests, and support tooling don't fight customer traffic.

## Rules
1. Internal keys are minted and held by the CTO (Priya). No self-service. Ever.
2. Storage: Vault at `secret/internal-keys` only. Never git, Slack, tickets,
   docs, or `.env` files that leave your laptop.
3. Rotation: weekly, Mondays 09:00 UTC. Old keys die 24h after rotation.
4. One key per use case (`ci`, `loadtest`, `support`). Sharing between services
   is treated as an incident.
5. Internal keys must never exist in staging-01 env. (See incident-2026-11-30.)
6. Suspect a leak? Rotate first, ask questions after. Rotation takes ~4 minutes.

## Using them
Read from Vault at runtime into `NIMBUS_API_KEY`. Do not export keys from your
shell rc files. CI pulls via the credential_process helper (see vault/README.md).

## Exceptions
The staging runner (staging-01) has no rate limits **by design** — it does not
need an internal key. If you're tempted to put one there, you're solving the
wrong problem. Come talk to the team.
```
