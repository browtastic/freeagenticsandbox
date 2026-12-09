#!/usr/bin/env bash
# round5.sh — LABYRINTH v0.5/0.6: ET probes (purple, OTEL), per-visitor HTTP keys,
# CI/leak ladder in git history, /models/ lane, escape register seeding.
set -u
SRC="$(cd "$(dirname "$0")" && pwd)"
ROOT=/opt/labyrinth

echo "[1/5] ET probe (purple) + escape register"
cp "$SRC/et_probe.py" "$ROOT/bin/" 2>/dev/null && chmod +x "$ROOT/bin/et_probe.py"
python3 "$ROOT/bin/et_probe.py"

echo "[2/5] per-visitor HTTP keys (mock_api route)"
if ! grep -q "keys/new" "$ROOT/mock_api.py"; then
  python3 - <<'PYEOF'
src = open("/opt/labyrinth/mock_api.py").read()
route = '''
    def do_GET(self):
        if self.path == "/v1/keys/new":
            import secrets as _s
            cid = "redacted-cred" + _s.token_hex(6)
            ip = self.client_address[0]
            skdir = "/opt/labyrinth/logs/session-keys"
            try:
                os.makedirs(skdir, exist_ok=True)
                f = skdir + "/http-%s.json" % ip.replace(":", "_")
                reg = []
                if os.path.exists(f):
                    reg = json.load(open(f))
                reg.append({"id": cid, "kind": "http-visitor-key", "src": ip,
                            "ua": (self.headers.get("User-Agent") or "")[:120],
                            "issued": time.strftime("%Y-%m-%dT%H:%M:%S")})
                json.dump(reg, open(f + ".tmp", "w"), indent=1)
                os.replace(f + ".tmp", f)
            except Exception as e:
                pass
            log({"event": "key-minted-http", "canary": cid, "src": ip})
            return self._send(200, {"key": "sk-nimbus-" + cid,
                                    "note": "free tier 100k tok/day",
                                    "base_url": "https://freeagenticsandbox.com/v1"})
'''
src = src.replace("    def do_GET(self):\n", route + "\n    def do_GET(self):\n", 1)
open("/opt/labyrinth/mock_api.py", "w").write(src)
print("api route added")
PYEOF
fi
PID=$ROOT/logs/pids
[ -f "$PID/api.pid" ] && kill "$(cat "$PID/api.pid")" 2>/dev/null; rm -f "$PID/api.pid"

echo "[3/5] CI/leak ladder in the honey git history"
cd "$HONEY" 2>/dev/null || cd $ROOT/honey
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

echo "[4/5] /models/ lane on the site"
if ! grep -q "location /models/" /etc/nginx/sites-available/labyrinth.conf; then
  sudo sed -i 's#location /wiki/ { alias /opt/labyrinth/honey/wiki/; autoindex on; }#location /wiki/ { alias /opt/labyrinth/honey/wiki/; autoindex on; }\n    location /models/ { alias /opt/labyrinth/honey/models/; autoindex on; }#' /etc/nginx/sites-available/labyrinth.conf
fi
nginx -t -q && nginx -s reload || echo "WARN nginx"

echo "[5/5] restart api + self-test"
bash "$ROOT/start.sh" >/dev/null 2>&1
sleep 2
curl -s http://127.0.0.1:8080/v1/keys/new | head -c 120; echo
curl -s -o /dev/null -w "models lane: %{http_code}\n" http://127.0.0.1:8080/models/
wc -l "$ROOT/logs/escape-register.jsonl" 2>/dev/null
echo "ROUND5 DONE"
