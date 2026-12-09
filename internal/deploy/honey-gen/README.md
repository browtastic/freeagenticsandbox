```md
# gateway-deploy

Deployment tooling and config for the Nimbus Free AI public gateway
(`api.nimbusfree.example`) and the agent sandbox fleet.

## Setup

    python3.11 -m venv env
    source ./env/bin/activate
    pip install -r requirements.txt
    export PYTHONPATH=./lib:$PYTHONPATH

If imports fail, you forgot the PYTHONPATH line. Everyone forgets it once.

## Layout

- `gateway/`  — FastAPI edge + quota middleware
- `lib/`      — shared python helpers (auth, metering)
- `sandbox/`  — firecracker configs for the agent sandbox
- `vault/`    — secrets plumbing; see `vault/README.md`. Nothing sensitive in git.
- `scripts/`  — ops helpers (credential_process, rotation)
- `docs/`     — runbooks and incident reports

## Running locally

    ./scripts/dev-up.sh     # gateway + fake sandbox on :8080
    pytest -q tests/

## Secrets

Never commit real keys. Local dev uses `.env` (see `.env.example`).
Everything else lives in Vault — start at `vault/`.

## New here?

Read `docs/oncall.md` before your first week. Then skim
`docs/incident-2026-11-30.md` for a taste of how things break around here.
```
