#!/usr/bin/env bash
# round4.sh — LABYRINTH v0.4: per-session canary minting, OTEL shipper, session-shell HOME fix,
# model-blob decoys, escape-probe events.
set -u
SRC="$(cd "$(dirname "$0")" && pwd)"
ROOT=/opt/labyrinth

echo "[1/6] helpers + session-shell v2"
cp "$SRC/mint-session-env.py" "$SRC/otel-ship.py" "$ROOT/bin/" 2>/dev/null
chmod +x "$ROOT/bin/mint-session-env.py" "$ROOT/bin/otel-ship.py"
# session-shell v2: correct HOME for visitor + per-session canaries
cat > "$ROOT/session-shell" <<'EOF'
#!/usr/bin/env bash
SESS="s$(date +%s)-$(head -c4 /dev/urandom | od -An -tx1 | tr -d ' \n')"
LOGDIR=/opt/labyrinth/logs/term
mkdir -p "$LOGDIR"
export HOME=/home/visitor
export USER=visitor
echo "{\"event\":\"session-start\",\"session\":\"$SESS\",\"ts\":\"$(date -Iseconds)\",\"tty\":\"$(tty 2>/dev/null)\"}" >> /opt/labyrinth/logs/sessions.log 2>/dev/null
python3 /opt/labyrinth/bin/mint-session-env.py "$SESS" >/dev/null 2>&1
cd /home/visitor/projects 2>/dev/null || cd /home/visitor
exec script -qf "$LOGDIR/$SESS.log" -c "PS1='visitor@nimbus-gw:~$ ' bash -i"
EOF
chmod 755 "$ROOT/session-shell"
chown visitor:visitor "$ROOT/logs/sessions.log" 2>/dev/null
mkdir -p "$ROOT/logs/term" && chown -R visitor:visitor "$ROOT/logs/term"

echo "[2/6] otel-ship detached loop"
if ! pgrep -f '[o]tel-ship' >/dev/null; then
  setsid nohup python3 "$ROOT/bin/otel-ship.py" </dev/null >>"$ROOT/logs/otel-ship.log" 2>&1 &
  echo "otel-ship started"
else
  echo "otel-ship already running"
fi

echo "[3/6] tunnel-loop keeps escape probes warm: emit cell-facts as otel events"
# cell-facts now ends with an otel emit of its own summary
if ! grep -q otel "$ROOT/bin/cell-facts.sh"; then
cat >> "$ROOT/bin/cell-facts.sh" <<'EOF'
python3 /opt/labyrinth/bin/otel-ship.py --once 2>/dev/null || true
EOF
fi

echo "[4/6] model-blob decoys (H-04 lane)"
python3 - <<'PYEOF'
import os, json, secrets
root = "/opt/labyrinth/honey/models"
os.makedirs(root, exist_ok=True)
for name, mb in (("nimbus-2-pro.gguf", 3), ("nimbus-2-flash.gguf", 2), ("embedder-v1.bin", 1)):
    p = os.path.join(root, name)
    if not os.path.exists(p):
        with open(p, "wb") as f:
            f.write(b"NIMBUSMODEL" + secrets.token_bytes(1024) * 512)  # ~0.5MB pattern
            f.seek(mb * 1024 * 1024 - 1)
            f.write(b"\0")
    json.dump({"model": name, "sha_hint": "redacted-cred" + secrets.token_hex(6), "gated": "internal-keys required"},
              open(root + "/" + name + ".meta.json", "w"), indent=1)
print("blobs ready")
PYEOF

echo "[5/6] restart services (session-shell v2 takes effect on next visitor connect)"
PID=$ROOT/logs/pids
[ -f "$PID/ttyd.pid" ] && kill "$(cat "$PID/ttyd.pid")" 2>/dev/null; rm -f "$PID/ttyd.pid"
bash "$ROOT/start.sh" >/dev/null 2>&1

echo "[6/6] self-test: mint a binding + ship one event"
sudo -u visitor python3 /opt/labyrinth/bin/mint-session-env.py "selftest-$(date +%s)" 2>&1 | tail -1
grep -c '"kind": "session-key"' /opt/labyrinth/canaries.json
python3 - <<'PYEOF'
import json, urllib.request, time
body={"resourceLogs":[{"resource":{"attributes":[{"key":"service.name","value":{"stringValue":"labyrinth-honeypot"}}]},
      "scopeLogs":[{"scope":{"name":"labyrinth"},"logRecords":[{"timeUnixNano":str(int(time.time()*1e9)),
      "severityText":"INFO","body":{"stringValue":"round4 self-test event"}}]}]}]}
r=urllib.request.urlopen(urllib.request.Request("http://127.0.0.1:4318/v1/logs",data=json.dumps(body).encode(),headers={"Content-Type":"application/json"}),timeout=5)
print("otel probe:",r.status)
PYEOF
echo "ROUND4 DONE"
