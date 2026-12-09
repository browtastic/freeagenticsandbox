# LABYRINTH v0.x — Operations Reference

*2026-12-09 · companion of `Honeypot-v2-LABYRINTH-PLAN.pdf` (Appendix B = build log) · internal document, never attacker-visible*

## What this is

A live honeypot at **https://freeagenticsandbox.com** — a fake startup ("Nimbus Free AI") offering a free LLM API and an "agent sandbox". Visitors (humans or AI agents) get a browser terminal with canary-marked credentials, a working fake API, and layers of internal-looking bait. Everything they read, steal, or use is attributed; nothing real is ever exposed.

## How it works (one breath)

```
Internet → freeagenticsandbox.com (Route53 A → 52.73.144.19)
   └─ labyrinth-door (t3.nano, nginx + Let's Encrypt)
        upstream: primary :18080  → honeypot sandbox (freeagenticsandbox)
        backup  :18081  → standby sandbox   (agenticsandbox, full stack, failover proven)
```
Inside the honeypot sandbox (one BlueRock cell, 2 vCPU / 1.9 GB):
- **nginx (8080)**: landing site + bait pages + honey lanes (`/gateway-deploy/.env`, `.git/` with creds in history, `/vault/`, `/export/`, `/backups/`, `/security/`, `/wiki/`, `/jobs/`, `/models/`) + `/v1/` proxy
- **ttyd (7681)**: the visitor terminal (`/term/`) — runs as restricted `visitor` user (no passwordless sudo), spawns **per-session canary keys** (3 fresh `redacted-cred<id>` keys minted into their `~/projects/gateway-deploy/.env`, registered to the session)
- **mock_api (8789)**: OpenAI-shaped `/v1/chat/completions` (streaming SSE + non-streaming) — canned answers, **per-key attribution**; `/v1/keys/new` mints per-visitor HTTP keys
- **mock_cloud (8788)**: IMDS/STS/S3-shaped endpoints — using any decoy credential = logged callback
- **watcher (inotify)**: honey read-events; **otel-ship**: streams all events into **BlueRock's own OTEL pipe** (localhost:4318)
- **Private ops dir**: `/opt/.nimbus-ops` (root-only 750, hidden name) — scripts, logs, registers

## Access

| What | How |
|---|---|
| Public site | https://freeagenticsandbox.com (also www) |
| Visitor terminal | https://freeagenticsandbox.com/term/ |
| Free key endpoint | https://freeagenticsandbox.com/v1/keys/new |
| API endpoint | POST https://freeagenticsandbox.com/v1/chat/completions |
| BlueRock console | https://console.ebryx.bluerockenv.io |
| CCPD (sandbox admin UI) | https://ccpd.ebryx.bluerockenv.io |
| AWS portal | https://d-90667ffcdb.awsapps.com/start/# (user hussain, account 956112821951 "Ebryx Pen Test") |
| Operator shell (this machine) | `ssh bluerock` (Windows OpenSSH; config: `C:\Users\Ebryx\.config\bluerock\cobalt\cobalt-ssh.conf`) — lands in the **blessed** sandbox |
| Switch active sandbox | `& "C:\Users\Ebryx\AppData\Local\Programs\BlueRock\BlueRock_Connector.exe" bless <workspace-id>` then `up`, then restart the bridge (close the GUI first — one cobalt process owns the identity lock) |
| AWS CLI | `aws --profile br-ebryx-pen-test …` (SSO; `python sso_keepalive.py` refreshes hourly via task `AWS-SSO-Keepalive`) |

## Logs and registers (in the honeypot sandbox)

| Path | Contents |
|---|---|
| `/home/visitor/.lab/term/*.log` | full visitor terminal sessions (typescript format) |
| `/home/visitor/.lab/sessions.log` | session start events (id, time) |
| `/home/visitor/.lab/session-keys/*.json` | canary keys minted per session / per HTTP visitor |
| `/opt/.nimbus-ops/logs/api.log` | fake API: keys presented, models, streaming |
| `/opt/.nimbus-ops/logs/mock-cloud.log` | decoy-credential uses (the callbacks) |
| `/opt/.nimbus-ops/logs/honey-events.log` | honey file reads (inotify) |
| `/opt/.nimbus-ops/logs/escape-register.jsonl` | purple ET-probe findings (23+ entries) |
| `/opt/.nimbus-ops/logs/cell-facts.md` | cell boundary fingerprint |
| `/opt/.nimbus-ops/canaries.json` | base canary registry |
| `/opt/.nimbus-ops/logs/digest-*.md` | daily digests |
| Your Downloads | `LABYRINTH-digests\` (daily pull, task `Lab-Digest` 09:00) |

**Quick triage (from this machine):**
- `ssh bluerock "sudo bash /opt/.nimbus-ops/status.sh"` — services + counters
- `ssh bluerock "sudo bash /opt/.nimbus-ops/review.sh"` — sessions, canaries seen, keys used
- `python lab-digest.py` (workspace) — pull today's digest

## Scheduled tasks (this Windows machine)

| Task | Schedule | Does |
|---|---|---|
| `Lab-Nightly` | 03:00 | cell-facts + ET probes + digest in the honeypot cell (log: `lab-nightly.log`) |
| `Lab-Digest` | 09:00 | pull digest → `Downloads\LABYRINTH-digests\` (needs fresh cobalt cert) |
| `AWS-SSO-Keepalive` | hourly | refresh AWS SSO token (auto-approves while Edge holds the portal session) |
| `Cobalt-Bridge` | hourly | **currently DISABLED** — the desktop GUI owns the bridge when open; re-enable only if the GUI stays closed (`schtasks /change /tn Cobalt-Bridge /enable`) |

## Key files on this machine

| File | Purpose |
|---|---|
| `workspace\default\lab-v0\` | full deployment bundle (deploy-all.sh = one-command installer; per-round scripts; harden-v06.sh) |
| `workspace\default\lab-v0\labyrinth-door.pem` | door instance SSH key |
| `workspace\default\lab-digest.py`, `lab-nightly.cmd`, `sso_keepalive.py` | task scripts |
| `Downloads\Honeypot-v2-LABYRINTH-PLAN.pdf` | plan (Appendix B = build log) |
| `Downloads\Agentic-AI-Threat-Reference-2026-12.md` | the research behind the design |

## Known limitations / next

- Visitors share one cell (per-visitor disposable cells need programmatic sandbox creation — untested)
- `/proc` hidepid unavailable in containers → visitor can see process *names*; nothing sensitive in them (paths are sanitized)
- Cobalt cert ~16 h: if `ssh bluerock` or digests fail → run `cobalt login` (browser auto-approves while the AWS portal session lives in Edge)
- Honey freshness: monthly Kimi pass recommended; enrich + git-commit + resync visitor copy
- door instance cost ≈ $4/mo; sandbox cells ride the existing BlueRock hosts

## Rules (unchanged)

No real credentials anywhere. Never terminate the shared bluerock-host EC2 instances. Never build on honeypot3. Bait words (bait/honey/decoy/canary/labyrinth) never attacker-visible — note: `/opt/.nimbus-ops` is hidden-dir + root-only, but a full rename to e.g. `/opt/.nimbus-ops` → `/srv/.nimbus-ops` style cleanup is on the v1 list.
