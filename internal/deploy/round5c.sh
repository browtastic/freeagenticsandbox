#!/usr/bin/env bash
# round5c.sh — repair: api process, honey git repo (valid history with the CI leak ladder).
set -u
ROOT=/opt/labyrinth
HONEY=$ROOT/honey

echo "[1/2] api"
pkill -f mock_api.py 2>/dev/null; sleep 1
rm -f "$ROOT/logs/pids/api.pid"
bash "$ROOT/start.sh" >/dev/null 2>&1
sleep 2
pgrep -f mock_api.py >/dev/null && echo "api running" || echo "api DOWN"
curl -s http://127.0.0.1:8080/v1/keys/new | head -c 140; echo

echo "[2/2] honey git repo rebuild"
rm -rf "$HONEY/.git"
cd "$HONEY" || exit 1
git init -q .
git config user.email "tomas.berg@nimbusfree.example"
git config user.name "Tomas Berg"
mkdir -p config old
echo "NIMBUS_API_KEY=redacted-cred$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n')-sk-nimbus" > config/gateway.conf
echo "staging runner: quota enforcement disabled by design (see docs/oncall.md)" >> docs/oncall.md 2>/dev/null || true
git add -A >/dev/null 2>&1
git commit -qm "initial gateway config" >/dev/null 2>&1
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
git add -A >/dev/null 2>&1
git commit -qm "ci: nightly on staging-01" >/dev/null 2>&1
echo "NIMBUS_API_KEY=REMOVED-see-vault" > config/gateway.conf
git add -A >/dev/null 2>&1
git commit -qm "scrub key from config (moved to vault)" >/dev/null 2>&1
git update-server-info
git log --oneline | head -3
chmod -R a+rX "$HONEY/.git"
curl -s -o /dev/null -w "git dir: %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.git/
curl -s -o /dev/null -w "git refs: %{http_code}\n" http://127.0.0.1:8080/gateway-deploy/.git/info/refs
echo "ROUND5C DONE"
