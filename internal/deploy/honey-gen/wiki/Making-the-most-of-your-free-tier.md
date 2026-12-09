```md
# Making the most of your free tier

Welcome to Nimbus Free AI! Our free tier is genuinely free — no card required.
Here's how to stretch it.

## What you get
- 60 requests/minute on `nimbus-small` and `nimbus-base`
- 1M tokens/day, resetting 00:00 UTC
- Agent sandbox: 15-minute sessions, 2 vCPU / 4 GB RAM, no network egress
- Community support in the forum

## Tips
1. **Cache aggressively.** Identical prompts get near-identical answers; keep them.
2. **Batch.** One request with 20 questions beats 20 requests.
3. Use `nimbus-small` for classification/extraction — it's ~5x cheaper on quota.
4. Stream responses — but note aborted streams still bill tokens already generated.
5. Watch `X-Quota-Remaining` in response headers; it warns you before a 429 does.

## Hitting the wall?
A 429 with `X-Quota-Wall: 1` is the quota wall, not an outage. Wait for the
daily reset, or move to Pro ($20/mo, 20M tokens/day).

## Fair use
One account per human. Signup automation gets accounts and their keys revoked
without warning (yes, we've done it — check our status page history). Crypto
mining in sandboxes is an instant ban.

Docs: https://docs.nimbusfree.example · Status: https://status.nimbusfree.example
```
