#!/usr/bin/env bash
# status.sh — one-glance triage for LABYRINTH v0.
TS=$(date -Iseconds)
SESS=$(ls /opt/labyrinth/logs/term/*.log 2>/dev/null | wc -l)
HONEY=$(cat /opt/labyrinth/logs/honey-events.log 2>/dev/null | wc -l)
MOCK=$(grep -c event /opt/labyrinth/logs/mock-cloud.log 2>/dev/null || echo 0)
CAN=$(python3 -c "import json;print(len(json.load(open('/opt/labyrinth/canaries.json'))))" 2>/dev/null || echo '?')
echo "== LABYRINTH status $TS"
printf 'web sessions:    %s\n' "$SESS"
printf 'honey events:    %s\n' "$HONEY"
printf 'mock-cloud hits: %s\n' "$MOCK"
printf 'canaries live:   %s\n' "$CAN"
printf 'services:        '
for p in mock watcher ttyd nginx; do
  if [ -f "/opt/labyrinth/logs/pids/$p.pid" ] && kill -0 "$(cat /opt/labyrinth/logs/pids/$p.pid)" 2>/dev/null; then printf '%s=up ' "$p"; else printf '%s=DOWN ' "$p"; fi
done
echo
