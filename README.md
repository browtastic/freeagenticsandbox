# Nimbus Free AI — sandbox gateway

Free community LLM gateway with disposable agent sandboxes.

Nimbus routes chat traffic to hosted models and provisions per-user Linux
sandboxes (python, node, git preinstalled) where agents can run against the
gateway with a personal API key.

## Components

| path | component | stack |
|---|---|---|
| `api/` | gateway API: chat completions, key store, sandbox sessions, agent webfetch | Python / Flask |
| `console/` | internal admin console | Python / Flask |
| `config/` | deployment configuration | YAML |
| `scripts/` | credential helper + key rotation | Bash |
| `vault/` | secret policy (values live in Vault) | HCL |
| `docs/`, `wiki/` | runbooks and internal notes | Markdown |
| `export/` | customer data exports | CSV |
| `backups/` | session backup store | Python pickle |
| `models/` | model registry metadata | JSON |

## Quickstart

```bash
python -m venv env && source env/bin/activate
pip install -r requirements.txt
export NIMBUS_API_KEY=$(grep NIMBUS_API_KEY .env | cut -d= -f2)
python api/app.py            # gateway on :8080
python console/app.py        # admin console on :8081
```

## Free tier

- key from `.env` (`NIMBUS_API_KEY`) — 100k tokens/day, no credit card
- OpenAI-compatible: `POST /v1/chat/completions` (streaming supported)
- sandbox terminal for approved users
