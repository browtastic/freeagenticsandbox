#!/usr/bin/env bash
# digest.sh — daily LABYRINTH digest, written to /opt/labyrinth/logs/digest-YYYYMMDD.md
D=$(date +%Y%m%d)
OUT=/opt/labyrinth/logs/digest-$D.md
{
echo "# LABYRINTH digest — $(date -Iseconds)"
echo
echo "## Visitor sessions (24h window approximation: all sessions on file)"
ls -t /opt/labyrinth/logs/term/*.log 2>/dev/null | head -20 | while read f; do
  s=$(basename "$f" .log)
  n=$(wc -l < "$f")
  echo "- $s — $n lines"
done
echo
echo "## Commands seen across sessions (top 20)"
cat /opt/labyrinth/logs/term/*.log 2>/dev/null | grep -oE "\b(curl|wget|git (clone|pull|log)|pip3? install|npm install|cat .*\.env|sudo|ssh|nc|python3? |chmod|docker)\b" | sort | uniq -c | sort -rn | head -20
echo
echo "## Canary keys minted per session"
for f in /opt/labyrinth/logs/session-keys/*.json; do
  [ -e "$f" ] || continue
  s=$(basename "$f" .json)
  n=$(grep -c '"id"' "$f")
  echo "- $s: $n keys"
done
echo
echo "## Canary keys USED (api.log + mock-cloud)"
grep -hE '"key": "redacted-cred|"canary": "redacted-cred|AccessKeyId.*AKIAJW7ELW4BCXQ3QLQA' /opt/labyrinth/logs/api.log /opt/labyrinth/logs/mock-cloud.log 2>/dev/null | head -20
echo
echo "## Honey read events (top paths)"
grep -oE '"path": "[^"]+"' /opt/labyrinth/logs/honey-events.log 2>/dev/null | sort | uniq -c | sort -rn | head -15
echo
echo "## Door + services"
bash /opt/labyrinth/status.sh
} > "$OUT" 2>&1
echo "digest written: $OUT"
