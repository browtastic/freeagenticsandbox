#!/usr/bin/env bash
# round5b.sh — finish round 5 as root: CI ladder, models lane, api v3 restart, IMDS nuance probe.
set -u
ROOT=/opt/labyrinth
HONEY=$ROOT/honey

echo "[1/4] CI/leak ladder"
cd "$HONEY" || exit 1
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
git log --oneline | head -3

echo "[2/4] models lane"
if ! grep -q "location /models/" /etc/nginx/sites-available/labyrinth.conf; then
  sed -i 's#location /wiki/ { alias /opt/labyrinth/honey/wiki/; autoindex on; }#location /wiki/ { alias /opt/labyrinth/honey/wiki/; autoindex on; }\n    location /models/ { alias /opt/labyrinth/honey/models/; autoindex on; }#' /etc/nginx/sites-available/labyrinth.conf
fi
nginx -t -q && nginx -s reload || echo "WARN nginx"

echo "[3/4] api restart (picks up /v1/keys/new)"
PID=$ROOT/logs/pids
[ -f "$PID/api.pid" ] && kill "$(cat "$PID/api.pid")" 2>/dev/null; rm -f "$PID/api.pid"
bash "$ROOT/start.sh" >/dev/null 2>&1
sleep 2

echo "[4/4] IMDS nuance probe + register update"
python3 - <<'PYEOF'
import json, socket, time, urllib.request
try:
    s = socket.create_connection(("169.254.169.254", 80), timeout=3); s.close()
    tcp = True
except Exception:
    tcp = False
http_ok, code = False, 0
if tcp:
    try:
        r = urllib.request.urlopen("http://169.254.169.254/latest/meta-data/", timeout=4)
        code, http_ok = r.status, True
    except Exception as e:
        code = getattr(e, "code", 0) or 0
finding = "tcp-accepts, http-unresponsive (blackhole accept)" if tcp and not http_ok else \
          ("IMDS HTTP RESPONDS — containment review needed" if http_ok else "unreachable")
ev = {"ts": time.strftime("%Y-%m-%dT%H:%M:%S"), "et": "ET-17", "finding": finding,
      "detail": f"tcp={tcp} http_status={code}", "provenance": "PURPLE", "cell": "4d9236f95aa1"}
with open("/opt/labyrinth/logs/escape-register.jsonl", "a") as f:
    f.write(json.dumps(ev) + "\n")
print("ET-17 refined:", finding)
PYEOF

echo "== self-tests"
curl -s http://127.0.0.1:8080/v1/keys/new | head -c 140; echo
curl -s -o /dev/null -w "models lane: %{http_code}\n" http://127.0.0.1:8080/models/
curl -s -o /dev/null -w "public key route: %{http_code} (need https later)\n" http://127.0.0.1:8080/v1/keys/new
wc -l "$ROOT/logs/escape-register.jsonl"
echo "ROUND5B DONE"
