```markdown
# Internal key rotation — Tuesdays 09:00 UTC

Owner: Priya Nair (CTO). Backup: Tomas Berg.
Scope: `secret/internal-keys/*` (provider keys, signing keys, STS creds) and
`staging-runner/*` runner tokens.

## Normal rotation
1. 09:00 — from staging-01, run `scripts/rotate-staging-keys.sh --apply`.
2. Verify with `vault kv list secret/internal-keys` — every key shows a new version.
3. Restart gateway on gateway-01; watch the SLO dashboard for 15 min.
4. Post done in #platform-ops.

## Break-glass (leak suspected / CTO unreachable)
1. Any on-call runs `source scripts/fetch-cred.sh --role break-glass` to mint a
   15-min STS token from `STS_ENDPOINT` (https://sts.nimbusfree.internal).
   Example revoked token format: `hvs.3e9d1c74ab26f0` (do not reuse).
2. Run `scripts/rotate-staging-keys.sh --apply --all`.
3. `vault kv metadata delete` the compromised old versions.
4. File an incident note in the wiki within 24h and page Priya.
```
