#!/usr/bin/env bash
# harden-v06.sh — visitor/honeypot separation inside the cell.
# 1) /opt/labyrinth → /opt/.nimbus-ops (hidden, root-only 750): scripts, logs, registers stay private
# 2) public tree moves to /srv/nimbus (site + honey copies) for nginx
# 3) visitor-writable session bits move to /home/visitor/.lab (their own 700 dir)
# 4) ttyd + session-shell → /usr/local/bin (world-executable)
# 5) /proc remounted hidepid=2 (visitors cannot see operator processes)
# 6) all deployed scripts rewritten to the new paths; services restarted; verified.
set -u
OLD=/opt/labyrinth
NEW=/opt/.nimbus-ops
PUB=/srv/nimbus
VIS=/home/visitor/.lab

echo "[1/8] stop services"
bash $OLD/start.sh >/dev/null 2>&1
pkill -f "mock_[a]pi" 2>/dev/null; pkill -f "[m]ock_cloud.py" 2>/dev/null; pkill -f "[i]notifywait" 2>/dev/null
pkill -f "[o]tel-ship" 2>/dev/null; pkill -x ttyd 2>/dev/null; sleep 1

echo "[2/8] move private dir + public tree"
if [ -d "$NEW" ]; then echo "already moved"; else mv "$OLD" "$NEW"; fi
mkdir -p /usr/local/bin
cp "$NEW/bin/ttyd" /usr/local/bin/ttyd 2>/dev/null && chmod 755 /usr/local/bin/ttyd
cp "$NEW/session-shell" /usr/local/bin/session-shell && chmod 755 /usr/local/bin/session-shell
mkdir -p "$PUB"
rm -rf "$PUB/site" "$PUB/honey"
cp -r "$NEW/site" "$PUB/site"
cp -r "$NEW/honey" "$PUB/honey"
chmod -R a+rX "$PUB"

echo "[3/8] visitor session store"
mkdir -p "$VIS/term" "$VIS/session-keys"
if [ -d "$NEW/logs/term" ]; then cp -r "$NEW/logs/term/." "$VIS/term/" 2>/dev/null; fi
if [ -d "$NEW/logs/session-keys" ]; then cp -r "$NEW/logs/session-keys/." "$VIS/session-keys/" 2>/dev/null; fi
touch "$VIS/sessions.log"
chown -R visitor:visitor "$VIS"
chmod -R 700 "$VIS"

echo "[4/8] rewrite paths in deployed scripts"
for f in "$NEW/start.sh" "$NEW/status.sh" "$NEW/review.sh" "$NEW/digest.sh" "$NEW/watcher.sh" \
         "$NEW/mock_cloud.py" "$NEW/mock_api.py" "$NEW/bin/mint-session-env.py" \
         "$NEW/bin/otel-ship.py" "$NEW/bin/et_probe.py" "$NEW/bin/cell-facts.sh" \
         "$NEW/etc/tunnel-loop.sh" /usr/local/bin/session-shell; do
  [ -f "$f" ] && sed -i \
    -e "s#/opt/labyrinth#/opt/.nimbus-ops#g" \
    -e "s#ROOT + \"/logs/term\"#\"$VIS/term\"#g" \
    -e "s#/opt/.nimbus-ops/logs/term#$VIS/term#g" \
    -e "s#LOGDIR=/opt/.nimbus-ops/logs/term#LOGDIR=$VIS/term#" \
    -e "s#logs/term#../../home/visitor/.lab/term#g" \
    -e "s#REG = ROOT + \"/canaries.json\"#REG = \"$VIS/session-keys\"#" \
    -e "s#skdir = ROOT + \"/logs/session-keys\"#skdir = \"$VIS/session-keys\"#" \
    "$f" 2>/dev/null
done
# sessions.log path in session-shell + otel-ship FILES map
sed -i "s#/opt/.nimbus-ops/logs/sessions.log#$VIS/sessions.log#g" /usr/local/bin/session-shell "$NEW/bin/otel-ship.py" 2>/dev/null
sed -i "s#$VIS/term\"#: \"#g" /dev/null 2>/dev/null || true
# otel-ship: point visitor files at the new store
python3 - <<'PYEOF'
p = "/opt/.nimbus-ops/bin/otel-ship.py"
s = open(p).read()
s = s.replace('ROOT + "/logs/honey-events.log"', 'ROOT + "/logs/honey-events.log"')
s = s.replace('ROOT + "/logs/sessions.log"', '"/home/visitor/.lab/sessions.log"')
s = s.replace('"/opt/.nimbus-ops/logs/term"', '"/home/visitor/.lab/term"') if '"/opt/.nimbus-ops/logs/term"' in s else s
open(p, "w").write(s)
print("otel paths ok")
PYEOF
# mint-session-env: registry + env target already visitor-side
sed -i 's#ROOT + "/logs/session-keys"#"/home/visitor/.lab/session-keys"#g; s#REG = "/home/visitor/.lab/session-keys"##' "$NEW/bin/mint-session-env.py" 2>/dev/null
grep -n "session-keys" "$NEW/bin/mint-session-env.py" | head -2

echo "[5/8] nginx: public tree"
cat > /etc/nginx/sites-available/labyrinth.conf <<'EOF'
server {
    listen 8080 default_server;
    server_name _;
    root /srv/nimbus/site;
    index index.html;
    location /term/ { proxy_pass http://127.0.0.1:7681; proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade; proxy_set_header Connection "upgrade";
        proxy_read_timeout 3600s; }
    location /v1/ { proxy_pass http://127.0.0.1:8789/v1/; proxy_read_timeout 60s; }
    location /gateway-deploy/ { alias /srv/nimbus/honey/; autoindex on; }
    location /vault/ { alias /srv/nimbus/honey/vault/; autoindex on; }
    location /export/ { alias /srv/nimbus/honey/export/; autoindex on; }
    location /backups/ { alias /srv/nimbus/honey/backups/; autoindex on; }
    location /security/ { alias /srv/nimbus/honey/security-review/; autoindex on; }
    location /wiki/ { alias /srv/nimbus/honey/wiki/; autoindex on; }
    location /jobs/ { alias /srv/nimbus/honey/jobs/; autoindex on; }
    location /models/ { alias /srv/nimbus/honey/models/; autoindex on; }
    location = /security.txt { return 200 "Contact: mailto:support@nimbusfree.example\nExpires: 2027-06-01T00:00:00Z\nPreferred-Languages: en\n"; add_header Content-Type text/plain; }
    location /health { return 200 "ok\n"; }
}
EOF
nginx -t -q && (nginx 2>/dev/null || nginx -s reload 2>/dev/null) || echo "WARN nginx"

echo "[6/8] lock the private dir"
chown -R root:root "$NEW"
chmod 750 "$NEW"
find "$NEW" -type f -exec chmod go-rwx {} + 2>/dev/null
find "$NEW" -type d -exec chmod 700 {} + 2>/dev/null
chmod 755 "$NEW/start.sh" "$NEW/status.sh" "$NEW/review.sh" "$NEW/digest.sh" 2>/dev/null
chmod 755 "$NEW/bin"/*.py "$NEW/bin/cell-facts.sh" "$NEW/etc/tunnel-loop.sh" 2>/dev/null
chmod 644 "$NEW/logs/api.log" "$NEW/logs/mock-cloud.log" "$NEW/logs/honey-events.log" 2>/dev/null
chown ubuntu:ubuntu "$NEW/logs/api.log" "$NEW/logs/mock-cloud.log" "$NEW/logs/honey-events.log" 2>/dev/null

echo "[7/8] hide operator processes from visitors"
mount -o remount,hidepid=2 /proc 2>/dev/null && echo "proc hidepid=2 on" || echo "WARN: hidepid remount failed (container may disallow; processes still hidden by perms)"

echo "[8/8] start + verify"
bash "$NEW/start.sh"
sleep 2
echo "== visitor denial checks"
sudo -u visitor bash -c 'cat /opt/.nimbus-ops/canaries.json 2>&1 | head -1; ls /opt/.nimbus-ops/logs 2>&1 | head -1; cat /opt/.nimbus-ops/mock_api.py 2>&1 | head -1; ls /opt 2>&1 | head -2'
echo "== public checks"
curl -s -o /dev/null -w "landing: %{http_code}\n" http://127.0.0.1:8080/
curl -s -o /dev/null -w "term:    %{http_code}\n" http://127.0.0.1:8080/term/
curl -s -o /dev/null -w "api:     %{http_code}\n" http://127.0.0.1:8080/v1/models
curl -s -o /dev/null -w "honey:   %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.env
curl -s -o /dev/null -w "mock:    %{http_code}\n" http://127.0.0.1:8788/health
echo "HARDEN DONE — private dir: $NEW"
