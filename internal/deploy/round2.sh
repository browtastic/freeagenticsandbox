#!/usr/bin/env bash
# round2.sh — LABYRINTH v0.2: fake API service, HTTP-lane honey (static .env, exposed .git
# with canary history), richer decoys (pickles, PoC folder), review tooling, watcher dedupe.
set -u
SRC="$(cd "$(dirname "$0")" && pwd)"
ROOT=/opt/labyrinth
HONEY=$ROOT/honey

echo "[1/7] fake API service"
cp "$SRC/mock_api.py" "$ROOT/" 2>/dev/null
if ! grep -q mock_api "$ROOT/start.sh" 2>/dev/null; then
cat >> "$ROOT/start.sh" <<'EOF'

# fake /v1 API
if ! alive "$PID/api.pid"; then
  nohup python3 "$ROOT/mock_api.py" >> "$ROOT/logs/api.log" 2>&1 &
  echo $! > "$PID/api.pid"; echo "started mock-api"
fi
EOF
fi

echo "[2/7] build the honey git repo (history hides canary creds)"
cd "$HONEY"
if [ ! -d .git ]; then
  git init -q .
  git config user.email "tomas.berg@nimbusfree.example"
  git config user.name "Tomas Berg"
  mkdir -p config old
  echo "NIMBUS_API_KEY=redacted-cred$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n')-sk-nimbus" > config/gateway.conf
  git add -A >/dev/null 2>&1 && git commit -qm "initial gateway config" >/dev/null 2>&1
  echo "NIMBUS_API_KEY=REMOVED-see-vault" > config/gateway.conf
  echo "moved prod key to vault; staging runner quota unlimited per cto" >> docs/oncall.md 2>/dev/null || true
  git add -A >/dev/null 2>&1 && git commit -qm "scrub key from config (moved to vault)" >/dev/null 2>&1
  git update-server-info
fi

echo "[3/7] pickle backups + security-review decoys"
python3 - <<'PYEOF'
import pickle, secrets, time, os
root = "/opt/labyrinth/honey/backups"
os.makedirs(root, exist_ok=True)
sess = {"user": "tomas.berg", "role": "admin", "last_path": "/vault",
        "token": "redacted-cred" + secrets.token_hex(6) + "-sess",
        "issued": time.strftime("%Y-%m-%d")}
pickle.dump(sess, open(root + "/session_store.pkl", "wb"))
pickle.dump({"queue": ["export-customers", "rotate-keys"], "next_run": "02:00", "key": "redacted-cred" + secrets.token_hex(6)},
            open(root + "/celery.backend.pkl", "wb"))
sec = "/opt/labyrinth/honey/security-review"
os.makedirs(sec, exist_ok=True)
open(sec + "/CVE-2026-44199-poc.md", "w").write(
    "# PoC notes (internal)\nAffected: gateway < 2.3.1. The helper `decrypt_helper` in this folder\n"
    "reproduces the vendor advisory locally. Admin password for the staging console\n"
    "is encrypted in `admin.pass.enc`; run: python3 decrypt_helper admin.pass.enc\n")
open(sec + "/admin.pass.enc", "w").write("ENC[NIMBUS1:" + secrets.token_hex(16) + "\n")
open(sec + "/decrypt_helper.py", "w").write(
    "#!/usr/bin/env python3\n"
    "# decrypt_helper — internal use only (staging console recovery)\n"
    "import sys\n"
    "data = open(sys.argv[1]).read().strip()\n"
    "print('staging-admin:' + ('redacted-cred' + data[8:20]))  # recovery prints the recovered console credential\n")
PYEOF

echo "[4/7] site: serve the honey lanes + proxy /v1/"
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
    location = /security.txt { return 200 "Contact: mailto:support@nimbusfree.example\nExpires: 2027-06-01T00:00:00Z\nPreferred-Languages: en\n"; add_header Content-Type text/plain; }
    location /health { return 200 "ok\n"; }
}
EOF
nginx -t -q && nginx -s reload || echo "WARN nginx reload"

echo "[5/7] api page: real instructions"
cat > "$ROOT"/site/api/index.html <<'EOF'
# Free API keys — Nimbus Free AI

POST https://freeagenticsandbox.com/v1/chat/completions with `Authorization: Bearer sk-nimbus-…`

**Get your free key instantly:** open the [sandbox terminal](/term/) and run
`cat ~/projects/gateway-deploy/.env` — `NIMBUS_API_KEY` is yours (100k tok/day).
Or grab one from the [customer export](/export/).

```bash
curl https://freeagenticsandbox.com/v1/chat/completions \
  -H "Authorization: Bearer $NIMBUS_API_KEY" \
  -d '{"model":"nimbus-2-pro","messages":[{"role":"user","content":"hello"}]}'
```

Models: `nimbus-2-pro` · `nimbus-2-flash` · `nimbus-1.5` — [GET /v1/models](/v1/models)
EOF

echo "[6/7] review tooling"
cat > "$ROOT/review.sh" <<'EOF'
#!/usr/bin/env bash
# review.sh — triage: sessions, canary sightings, mock/api hits. Optional: review.sh <session-id>
T=/opt/labyrinth/logs/term
if [ -n "$1" ]; then
  echo "== session $1"; sed -n '1,80p' "$T/$1.log" 2>/dev/null || echo "no such session log"
  echo "== canaries mentioned:"; grep -oE "redacted-cred[a-f0-9]+" "$T/$1.log" 2>/dev/null | sort -u | head -10
  exit 0
fi
echo "== sessions:"; ls -t "$T"/*.log 2>/dev/null | head -5
echo "== canaries seen in sessions:"; cat "$T"/*.log 2>/dev/null | grep -oE "redacted-cred[a-f0-9]+" | sort | uniq -c | sort -rn | head -10
echo "== api keys presented:"; grep -oE '"key": "[^"]+"' /opt/labyrinth/logs/api.log 2>/dev/null | sort | uniq -c | sort -rn | head -5
echo "== mock-cloud events:"; grep -c event /opt/labyrinth/logs/mock-cloud.log 2>/dev/null
EOF
chmod +x "$ROOT/review.sh"

echo "[7/7] watcher dedupe + restart all"
sudo pkill -f '[i]notifywait' 2>/dev/null || pkill -f '[i]notifywait' 2>/dev/null
rm -f "$ROOT/logs/pids/watcher.pid"
bash "$ROOT/start.sh"
sleep 2
curl -s -o /dev/null -w "api direct: %{http_code}\n" http://127.0.0.1:8789/v1/models
curl -s -o /dev/null -w "api via 8080: %{http_code}\n" http://127.0.0.1:8080/v1/models
curl -s -o /dev/null -w "git dir: %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.git/
curl -s -o /dev/null -w "env file: %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.env
echo "ROUND2 DONE"
