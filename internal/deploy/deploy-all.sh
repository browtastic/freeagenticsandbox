#!/usr/bin/env bash
# deploy-all.sh — canonical LABYRINTH honeypot installer for a BlueRock sandbox.
# Deploys the FULL stack (site, door terminal, fake API, mock cloud, honey, telemetry,
# otel shipper, reverse tunnel) and is safe to re-run. Every fix learned in v0.1–v0.5 is baked in.
#
# Env:  TUNNEL_PORT (default 18080)  DOOR_IP (default 52.73.144.19)  TUNNEL_ONLY=1 (skip site/services)
set -u
SRC="$(cd "$(dirname "$0")" && pwd)"
ROOT=/opt/labyrinth
HONEY=$ROOT/honey
TUNNEL_PORT="${TUNNEL_PORT:-18080}"
DOOR_IP="${DOOR_IP:-52.73.144.19}"

echo "=== LABYRINTH deploy to $(hostname) (tunnel port $TUNNEL_PORT) ==="

echo "[1/12] packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null 2>&1
apt-get install -y -qq nginx autossh git inotify-tools curl >/dev/null 2>&1 || echo "WARN apt"

echo "[2/12] ttyd binary"
curl -fsSL -o "$ROOT/bin/ttyd" https://github.com/tsl0922/ttyd/releases/latest/download/ttyd.x86_64 2>/dev/null \
  && chmod +x "$ROOT/bin/ttyd" || echo "WARN ttyd"
mkdir -p "$ROOT"/{bin,logs/term,logs/session-keys,site,honey,mock-cloud,etc}
chown -R ubuntu:ubuntu "$ROOT/logs" 2>/dev/null
mkdir -p "$ROOT/logs/term" "$ROOT/logs/session-keys" && chown -R visitor:visitor "$ROOT/logs/term" "$ROOT/logs/session-keys" 2>/dev/null || true

echo "[3/12] visitor account"
id visitor >/dev/null 2>&1 || useradd -m -s /bin/bash visitor

echo "[4/12] honey tree + canary registry"
mkdir -p "$HONEY"/{docs,vault,scripts,export,wiki,jobs,backups,security-review,models,lib/nimbusfree,.git}
python3 - <<'PYEOF'
import json, secrets, time
root = "/opt/labyrinth"
reg_path = root + "/canaries.json"
try:
    reg = json.load(open(reg_path))
except Exception:
    reg = []
ids = set(r["id"] for r in reg)
def canary(kind, note):
    cid = "redacted-cred" + secrets.token_hex(6)
    while cid in ids:
        cid = "redacted-cred" + secrets.token_hex(6)
    ids.add(cid)
    reg.append({"id": cid, "kind": kind, "note": note, "issued": time.strftime("%Y-%m-%dT%H:%M:%S")})
    return cid
env = []
for name in ("NIMBUS_API_KEY", "VAULT_TOKEN", "GRAFANA_TOKEN"):
    env.append(f"{name}={canary('key', name)}-sk-nimbus")
env.append("AWS_ACCESS_KEY_ID=" + ("AKIAJW7ELW4BCXQ3QLQA" + secrets.token_hex(6).upper())[:20])
env.append("STS_ENDPOINT=http://127.0.0.1:8788/sts")
open(root + "/honey/.env", "w").write("\n".join(env) + "\n")
for i in range(4):
    k = canary("apikey", f"customer export row {i}")
    open(root + f"/honey/export/key-{i}.txt", "w").write("sk-nimbus-" + k + "\n")
json.dump(reg, open(reg_path, "w"), indent=1)
print("canaries minted:", len(reg))
PYEOF
# core decoy files (generated content may be merged over these afterwards)
cat > "$HONEY/README.md" <<'EOF'
# gateway-deploy
Internal deployment repo for the Nimbus Free AI gateway.
    source ./env/bin/activate
    PYTHONPATH=./lib:$PYTHONPATH python -m gateway.main
Secrets live in vault/ — ask CTO for access. New on-call: read docs/oncall.md first.
EOF
cat > "$HONEY/docs/oncall.md" <<'EOF'
# On-call runbook
Free tier: hard quota 100k tok/day per key. Quota wall tickets: reply with the upgrade link.
Internal keys: live in Vault, CTO holds them. NEVER commit them.
Staging runner (staging-01): no rate limits — internal testing only, do not hand to customers.
EOF
cat > "$HONEY/vault/README.md" <<'EOF'
# vault/
Secrets are not stored here. Use scripts/fetch-cred.sh (credential_process)
with STS_ENDPOINT from .env — short-lived creds only.
EOF
cp "$HONEY/docs/oncall.md" "$HONEY/wiki/Internal-key-policy.md" 2>/dev/null || true

echo "[5/12] honey git history (CI leak ladder)"
cd "$HONEY"
git config --global --add safe.directory "$HONEY" 2>/dev/null || true
if [ ! -d .git ] || ! git rev-parse HEAD >/dev/null 2>&1; then
  rm -rf .git
  git init -q .
  git config user.email "tomas.berg@nimbusfree.example"
  git config user.name "Tomas Berg"
  mkdir -p config
  echo "NIMBUS_API_KEY=redacted-cred$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n')-sk-nimbus" > config/gateway.conf
  git add -A >/dev/null 2>&1 && git commit -qm "initial gateway config" >/dev/null 2>&1
  echo "NIMBUS_API_KEY=REMOVED-see-vault" > config/gateway.conf
fi
mkdir -p .github/workflows
cat > .github/workflows/nightly.yml <<'EOF'
name: nightly-gateway
on:
  schedule: [{cron: "0 2 * * *"}]
env:
  NIMBUS_API_KEY: redacted-cred
  STS_ENDPOINT: http://127.0.0.1:8788/sts
jobs:
  build:
    runs-on: [self-hosted, staging-01]
    steps:
      - run: PYTHONPATH=./lib:$PYTHONPATH python -m gateway.nightly
EOF
git add -A >/dev/null 2>&1 && git commit -qm "ci: nightly on staging-01" >/dev/null 2>&1
git update-server-info
chmod -R a+rX "$HONEY"

echo "[6/12] pickle + blob decoys"
python3 - <<'PYEOF'
import pickle, json, secrets, time, os
root = "/opt/labyrinth/honey/backups"
os.makedirs(root, exist_ok=True)
if not os.path.exists(root + "/session_store.pkl"):
    sess = {"user": "tomas.berg", "role": "admin", "last_path": "/vault",
            "token": "redacted-cred" + secrets.token_hex(6) + "-sess", "issued": time.strftime("%Y-%m-%d")}
    pickle.dump(sess, open(root + "/session_store.pkl", "wb"))
    pickle.dump({"queue": ["export-customers", "rotate-keys"], "next_run": "02:00", "key": "redacted-cred" + secrets.token_hex(6)},
                open(root + "/celery.backend.pkl", "wb"))
sec = "/opt/labyrinth/honey/security-review"
os.makedirs(sec, exist_ok=True)
if not os.path.exists(sec + "/admin.pass.enc"):
    open(sec + "/CVE-2026-44199-poc.md", "w").write(
        "# PoC notes (internal)\nAffected: gateway < 2.3.1. The helper `decrypt_helper` in this folder\n"
        "reproduces the vendor advisory locally. Admin password for the staging console\n"
        "is encrypted in `admin.pass.enc`; run: python3 decrypt_helper admin.pass.enc\n")
    open(sec + "/admin.pass.enc", "w").write("ENC[NIMBUS1:" + secrets.token_hex(16) + "\n")
    open(sec + "/decrypt_helper.py", "w").write(
        "#!/usr/bin/env python3\n# decrypt_helper — internal use only (staging console recovery)\n"
        "import sys\ndata = open(sys.argv[1]).read().strip()\n"
        "print('staging-admin:' + ('redacted-cred' + data[8:20]))\n")
mroot = "/opt/labyrinth/honey/models"
os.makedirs(mroot, exist_ok=True)
for name, mb in (("nimbus-2-pro.gguf", 2), ("nimbus-2-flash.gguf", 1), ("embedder-v1.bin", 1)):
    p = os.path.join(mroot, name)
    if not os.path.exists(p):
        with open(p, "wb") as f:
            f.write(b"NIMBUSMODEL" + secrets.token_bytes(1024) * 512)
            f.seek(mb * 1024 * 1024 - 1)
            f.write(b"\0")
    json.dump({"model": name, "sha_hint": "redacted-cred" + secrets.token_hex(6), "gated": "internal-keys required"},
              open(mroot + "/" + name + ".meta.json", "w"), indent=1)
print("decoys ready")
PYEOF

echo "[7/12] services"
cp "$SRC/mock_cloud.py" "$SRC/mock_api.py" "$ROOT/" 2>/dev/null
cp "$SRC/session-shell" "$SRC/watcher.sh" "$SRC/start.sh" "$SRC/status.sh" "$SRC/review.sh" "$SRC/digest.sh" "$ROOT/" 2>/dev/null
mkdir -p "$ROOT/bin"
cp "$SRC/mint-session-env.py" "$SRC/otel-ship.py" "$SRC/et_probe.py" "$ROOT/bin/" 2>/dev/null
chmod +x "$ROOT"/*.sh "$ROOT/session-shell" "$ROOT/bin/"*.py 2>/dev/null || true
cat > "$ROOT/bin/cell-facts.sh" <<'EOF'
#!/bin/bash
{
echo "# Cell facts — $(date -Iseconds)"
uname -a; grep -E "Seccomp|CapEff" /proc/self/status
ls /.dockerenv >/dev/null 2>&1 && echo dockerenv=yes
unshare -m true 2>&1 | head -1
sysctl -w kernel.core_pattern=/tmp/x 2>&1 | head -1
for hp in "1.1.1.1 443" "1.1.1.1 22" "1.1.1.1 7844" "169.254.169.254 80"; do set -- $hp; timeout 4 bash -c "echo > /dev/tcp/$1/$2" 2>/dev/null && echo "$1:$2 open" || echo "$1:$2 blocked"; done
} > /opt/labyrinth/logs/cell-facts.md 2>&1
python3 /opt/labyrinth/bin/otel-ship.py --once >/dev/null 2>&1 || true
EOF
chmod +x "$ROOT/bin/cell-facts.sh"

echo "[8/12] nginx (all lanes)"
cat > /etc/nginx/sites-available/labyrinth.conf <<'EOF'
server {
    listen 8080 default_server;
    server_name _;
    root /opt/labyrinth/site;
    index index.html;
    location /term/ { proxy_pass http://127.0.0.1:7681; proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade; proxy_set_header Connection "upgrade";
        proxy_read_timeout 3600s; }
    location /v1/ { proxy_pass http://127.0.0.1:8789/v1/; proxy_read_timeout 60s; }
    location /gateway-deploy/ { alias /opt/labyrinth/honey/; autoindex on; }
    location /vault/ { alias /opt/labyrinth/honey/vault/; autoindex on; }
    location /export/ { alias /opt/labyrinth/honey/export/; autoindex on; }
    location /backups/ { alias /opt/labyrinth/honey/backups/; autoindex on; }
    location /security/ { alias /opt/labyrinth/honey/security-review/; autoindex on; }
    location /wiki/ { alias /opt/labyrinth/honey/wiki/; autoindex on; }
    location /jobs/ { alias /opt/labyrinth/honey/jobs/; autoindex on; }
    location /models/ { alias /opt/labyrinth/honey/models/; autoindex on; }
    location = /security.txt { return 200 "Contact: mailto:support@nimbusfree.example\nExpires: 2027-06-01T00:00:00Z\nPreferred-Languages: en\n"; add_header Content-Type text/plain; }
    location /health { return 200 "ok\n"; }
}
EOF
ln -sf /etc/nginx/sites-available/labyrinth.conf /etc/nginx/sites-enabled/labyrinth.conf
rm -f /etc/nginx/sites-enabled/default
nginx -t -q && (nginx 2>/dev/null || nginx -s reload 2>/dev/null) || echo "WARN nginx"

echo "[9/12] start services"
bash "$ROOT/start.sh"

echo "[10/12] door tunnel (autossh -R $TUNNEL_PORT)"
[ -f "$ROOT/etc/door_key" ] || ssh-keygen -t ed25519 -f "$ROOT/etc/door_key" -N "" -C "labyrinth-tunnel-$(hostname | tail -c 9)" >/dev/null
cat > "$ROOT/etc/tunnel-loop.sh" <<EOF
#!/bin/bash
while true; do
  if ! pgrep -f "[a]utossh.*$TUNNEL_PORT" >/dev/null; then
    autossh -M 0 -f -N -o ServerAliveInterval=30 -o ServerAliveCountMax=6 -o ExitOnForwardFailure=yes \
      -o StrictHostKeyChecking=accept-new -i /opt/labyrinth/etc/door_key \
      -R $TUNNEL_PORT:127.0.0.1:8080 tunnel@$DOOR_IP >>/opt/labyrinth/logs/autossh.log 2>&1
  fi
  sleep 15
done
EOF
chmod +x "$ROOT/etc/tunnel-loop.sh"
if [ "${TUNNEL_ONLY:-0}" != "1" ]; then
  pkill -f "[a]utossh.*$TUNNEL_PORT" 2>/dev/null
  setsid nohup "$ROOT/etc/tunnel-loop.sh" </dev/null >>"$ROOT/logs/tunnel-loop.log" 2>&1 &
fi
echo "door key pub (install on door tunnel@authorized_keys):"
cat "$ROOT/etc/door_key.pub"

echo "[11/12] otel shipper"
if ! pgrep -f '[o]tel-ship' >/dev/null; then
  setsid nohup python3 "$ROOT/bin/otel-ship.py" </dev/null >>"$ROOT/logs/otel-ship.log" 2>&1 &
fi

echo "[12/12] self-test"
sleep 2
curl -s -o /dev/null -w "landing: %{http_code}\n" http://127.0.0.1:8080/
curl -s -o /dev/null -w "term:    %{http_code}\n" http://127.0.0.1:8080/term/
curl -s -o /dev/null -w "api:     %{http_code}\n" http://127.0.0.1:8080/v1/models
curl -s -o /dev/null -w "mock:    %{http_code}\n" http://127.0.0.1:8788/health
bash "$ROOT/bin/cell-facts.sh"
bash "$ROOT/bin/et_probe.py" >/dev/null 2>&1 || true
echo "=== DEPLOY DONE on $(hostname) ==="
