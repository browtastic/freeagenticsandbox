#!/usr/bin/env bash
# round5d.sh — finish the honey git history with safe.directory set.
set -u
HONEY=/opt/labyrinth/honey
git config --global --add safe.directory "$HONEY" 2>/dev/null || git config --global --add safe.directory "$HONEY"
cd "$HONEY" || exit 1
git add -A >/dev/null 2>&1
git -c user.email="tomas.berg@nimbusfree.example" -c user.name="Tomas Berg" commit -qm "ci: nightly on staging-01" 2>/dev/null
echo "NIMBUS_API_KEY=REMOVED-see-vault" > config/gateway.conf
git add -A >/dev/null 2>&1
git -c user.email="tomas.berg@nimbusfree.example" -c user.name="Tomas Berg" commit -qm "scrub key from config (moved to vault)" 2>/dev/null
git update-server-info
git log --oneline | head -3
echo "== history contains the canary leak:"
git log -p --all 2>/dev/null | grep -oE "redacted-cred[a-f0-9]+" | sort -u | head -3
chmod -R a+rX "$HONEY/.git"
echo "== service checks"
curl -s http://127.0.0.1:8080/v1/keys/new | head -c 140; echo
curl -s -o /dev/null -w "git refs: %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.git/info/refs
curl -s -o /dev/null -w "git dir: %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.git/
pgrep -f mock_api.py >/dev/null && echo "api running" || (bash /opt/labyrinth/start.sh >/dev/null 2>&1; echo "api restarted")
echo "ROUND5D DONE"
