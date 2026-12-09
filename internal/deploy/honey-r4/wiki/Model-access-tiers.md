```markdown
# Model access tiers

## free
- 200 req/day, small models only (nimbus-7b, nimbus-13b-chat)
- sandbox: ephemeral containers, 5 min cap, no network egress

## pro ($49/mo)
- 50k req/day, all public models, priority queue on gateway-01
- sandbox: persistent sessions, 4h cap, metered egress

## internal
- No quotas, all models — including unreleased checkpoints under `models/`
- staging runner access (staging-runner, SSH via vault-issued certs only)
- Full k8s API read access on k8s-api.vault.nimbusfree.internal

Access requests: ask Priya Nair or Tomas Berg. All internal-tier grants are
logged in Vault audit and reviewed monthly (last review: 2025-09-30).
```
