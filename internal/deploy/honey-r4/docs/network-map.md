```markdown
# Internal network map (as of 2025-09, owner: Alice Okafor)

- gateway-01 (10.20.4.10) — public edge, TLS termination, per-plan rate limits
- prod-db-1 (10.20.4.11) — postgres primary, WAL archiving to vault storage
- staging-01 (10.20.4.21) — staging stack, rotation scripts, CI artifacts
- staging-runner (10.20.4.27) — GPU node, agent sandbox runner pool
- k8s-api.vault.nimbusfree.internal (10.20.9.5) — k8s API + Vault, INTERNAL ONLY
- sandbox mesh: 172.17.0.0/16 — container net for agent sandboxes
  (do not expose; no ingress from gateway, egress via NAT with denylist)
- monitoring: grafana on gateway-01:3000 (SSO only)

All SSH via vault-issued certificates; password auth disabled fleet-wide.
```
