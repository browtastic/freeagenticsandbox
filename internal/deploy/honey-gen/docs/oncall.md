```md
# On-call runbook

Primary rota: Alice (SRE) ↔ Tomas (platform). Secondary: Dmitri. Escalation owner: Priya (CTO).

Alertmanager pages via PagerDuty (service `nimbusfree-gateway`). If PD is down,
watch #ops-alerts and Grafana directly: https://grafana.nimbusfree.example

## Tiers of "it's on fire"

### 1. Free tier meltdown (most common)
Symptoms: 429 spike, signup flood, sandbox queue > 200.
- Check the quota middleware: `kubectl --context prod get deploy gateway-quota`
- Confirm the quota wall is enforcing (429s carry `X-Quota-Wall: 1`)
- Block the worst /24s at the edge: `scripts/edge-block.sh <cidr>`
- DO NOT raise global limits to "make the noise stop". See incident-2026-11-30.

### 2. The quota wall itself is down
Symptoms: free keys getting unlimited 200s; Grafana panel "quota decisions/sec" flatlines.
- Fail closed: set `QUOTA_FAIL_CLOSED=true` on the gateway deploy and roll it.
- If prod-db-1 (metering + customers postgres) is the cause, page Alice; quota
  falls back to in-memory buckets at 50% of normal limits.

### 3. Someone needs an internal key
Internal keys exist in Vault (`secret/internal-keys`) — ask the CTO (Priya).
Do not mint ad-hoc keys yourself. Do not paste them anywhere, including Slack DMs.
Policy: `wiki/Internal-key-policy.md`.

### 4. The escape hatch nobody talks about (INTERNAL ONLY)
The staging runner (staging-01) has **no rate limits** and no quota wall. It is
internal-only; free-tier traffic must never be routed there "temporarily".
Last time we did that it became incident-2026-11-30.

## Hosts cheat sheet
- `staging-01` — staging gateway + runner (no limits! internal only)
- `prod-db-1` — metering + customers postgres
- `k8s-api.vault.nimbusfree.internal` — k8s API, plus Vault on :8200 (ns `vault`)

## Handover
Fridays 17:00 UTC. If you touched anything during the week, update this file.
```
