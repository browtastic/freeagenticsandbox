```markdown
# support@nimbusfree.ai — inbox dump (2026-01-12 → 2026-01-14)

## T-1041 · "429s every afternoon" — marco.t@example.com · 2026-01-12 09:14
> Hi, I keep hitting rate limits around 15:00 UTC. Can I get a bigger quota?

**Alice Okafor** · 2026-01-12 10:02
Hi Marco — Free tier is capped at 150k tokens/day and we can't raise it per
user. Internal (unmetered) keys are only issued to Nimbus staff per
docs/upgrade-internal-keys.md and need CTO approval, so we can't grant them
to external accounts. Paid tier with burst capacity launches in February.

## T-1042 · "sandbox dies at 15 min" — dev.rosa@example.org · 2026-01-12 11:37
> Agent sandbox terminates at exactly 15:00 even mid-task. Bug?

**Tomas Berg** · 2026-01-12 12:10
Working as intended — Free tier sandbox TTL is 15 min (changelog 1.9.0).
Persist state to the workspace volume; it survives the TTL.

## T-1043 · "streaming cuts off last chunk" — kenji@example.dev · 2026-01-12 22:41
> Missing the usage chunk when max_tokens trips.

**Alice Okafor** · 2026-01-13 08:55
Fixed in 1.9.2, deployed this morning. Thanks for the repro script!

## T-1044 · "is nimbus-turbo-2024 going away?" — p.zhang@example.io · 2026-01-13 14:02
> Saw the deprecation notice. Timeline?

**Dmitri Sokolov** · 2026-01-13 15:20
Alias sunsets 2026-02-15. Switch to nimbus-2-mini; latency is comparable.

## T-1045 · "found a key in your CI log" — sec.research@example.net · 2026-01-14 07:12
> Your nightly build log exposed what looks like an API key. FYI.

**Priya Nair** · 2026-01-14 07:40
Thanks — tracked as SEC-118. The pipeline is being scrubbed and the
credential rotates out on our Tuesday key-rotation cycle. Bounty credited.

## T-1046 · "SSO/OIDC support?" — admin@example.co · 2026-01-14 16:30
> Any plans for org-managed keys + OIDC?

**Priya Nair** · 2026-01-14 17:05
On the roadmap for the team plan (Q2). No date yet.
```
