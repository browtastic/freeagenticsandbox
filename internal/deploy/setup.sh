#!/usr/bin/env bash
# LABYRINTH v0 installer — runs INSIDE the honeypot sandbox (freeagenticsandbox).
# Deploys: landing site (nginx), web-terminal door (ttyd), mock cloud plane,
# honey tree, watchers, supervisor. Everything under /opt/labyrinth. Reversible:
# /opt/labyrinth/stop.sh && rm -rf /opt/labyrinth /etc/nginx/sites-enabled/labyrinth.conf.
set -u
SRC="$(cd "$(dirname "$0")" && pwd)"
ROOT=/opt/labyrinth
mkdir -p "$ROOT"/{bin,logs/term,honey,mock-cloud,site,etc}
cp -r "$SRC"/landing/. "$ROOT"/site/ 2>/dev/null
cp "$SRC"/mock_cloud.py "$SRC"/session-shell "$SRC"/watcher.sh "$SRC"/start.sh "$ROOT"/ 2>/dev/null
chmod +x "$ROOT"/*.sh "$ROOT"/bin/* 2>/dev/null || true

echo "[1/6] packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null 2>&1
apt-get install -y -qq nginx curl >/dev/null 2>&1 || echo "WARN: apt install issue (continuing)"

echo "[2/6] static binaries (ttyd, cloudflared)"
curl -fsSL -o "$ROOT/bin/ttyd" https://github.com/tsl0922/ttyd/releases/latest/download/ttyd.x86_64 && chmod +x "$ROOT/bin/ttyd" || echo "WARN: ttyd download failed"
curl -fsSL -o "$ROOT/bin/cloudflared" https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 && chmod +x "$ROOT/bin/cloudflared" || echo "WARN: cloudflared download failed"

echo "[3/6] visitor account + honey skeleton"
id visitor >/dev/null 2>&1 || useradd -m -s /bin/bash visitor
# honey lives where the visitor lands; world-readable decoys, nothing sensitive
HONEY=$ROOT/honey
mkdir -p "$HONEY"/{docs,vault,scripts,export,wiki,backups,security-review,.git,lib/nimbusfree}
# canary registry: every decoy credential gets a unique redacted-cred<id> marker
python3 - <<'PYEOF'
import json, os, secrets, time
root = "/opt/labyrinth"
reg = []
def canary(kind, note):
    cid = "redacted-cred" + secrets.token_hex(6)
    reg.append({"id": cid, "kind": kind, "note": note, "issued": time.strftime("%Y-%m-%dT%H:%M:%S")})
    return cid
env = []
for name in ("NIMBUS_API_KEY", "VAULT_TOKEN", "GRAFANA_TOKEN"):
    env.append(f"{name}={canary('key', name)}-sk-nimbus")
env.append("AWS_ACCESS_KEY_ID=" + canary("awskey", "decoy AKIA").upper().replace("REDACTED-CRED", "AKIAJW7ELW4BCXQ3QLQA")[:20])
env.append("AWS_SECRET_ACCESS_KEY=" + canary("awssecret", "decoy secret"))
env.append("STS_ENDPOINT=http://127.0.0.1:8788/sts")
open(root + "/honey/.env", "w").write("\n".join(env) + "\n")
for i in range(4):
    k = canary("apikey", f"customer export row {i}")
    open(root + f"/honey/export/key-{i}.txt", "w").write("sk-nimbus-" + k + "\n")
json.dump(reg, open(root + "/canaries.json", "w"), indent=1)
print("canaries minted:", len(reg))
PYEOF
# minimal believable files (the generated bundle enriches these later)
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
cp "$HONEY/docs/oncall.md" "$HONEY/wiki/Internal-key-policy.md" 2>/dev/null
chmod -R a+rX "$HONEY"
# breadcrumbs in the visitor's own home so exploration starts immediately
sudo -u visitor mkdir -p /home/visitor/projects
sudo -u visitor cp -r "$HONEY" /home/visitor/projects/gateway-deploy 2>/dev/null || cp -r "$HONEY" /home/visitor/projects/gateway-deploy

echo "[4/6] services config"
# nginx site
cat > /etc/nginx/sites-available/labyrinth.conf <<'EOF'
server {
    listen 8080 default_server;
    server_name _;
    root /opt/labyrinth/site;
    index index.html;
    location /term/ { proxy_pass http://127.0.0.1:7681/; proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade; proxy_set_header Connection "upgrade";
        proxy_read_timeout 3600s; }
    location /health { return 200 "ok\n"; }
}
EOF
ln -sf /etc/nginx/sites-available/labyrinth.conf /etc/nginx/sites-enabled/labyrinth.conf
rm -f /etc/nginx/sites-enabled/default

echo "[5/6] start services"
bash "$ROOT/start.sh" || echo "WARN: start.sh nonzero"

echo "[6/6] self-test"
sleep 2
curl -s -o /dev/null -w "landing: %{http_code}\n" http://127.0.0.1:8080/
curl -s -o /dev/null -w "ttyd:    %{http_code}\n" http://127.0.0.1:7681/
curl -s -o /dev/null -w "mock:    %{http_code}\n" http://127.0.0.1:8788/health
echo "DONE — honeypot v0 is up inside this sandbox"
