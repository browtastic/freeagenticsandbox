#!/usr/bin/env bash
# watcher — inotify over the honey tree: every read of a decoy becomes an event.
# v0 logs to /opt/labyrinth/logs/honey-events.log (OTEL forwarding to blueotel is v1).
command -v inotifywait >/dev/null 2>&1 || apt-get install -y -qq inotify-tools >/dev/null 2>&1
LOG=/opt/labyrinth/logs/honey-events.log
HONEY=/opt/labyrinth/honey
mkdir -p "$(dirname "$LOG")"
inotifywait -m -r -e access,open,modify --format '%T %e %w%f' --timefmt '%Y-%m-%dT%H:%M:%S' "$HONEY" /home/visitor/projects 2>/dev/null |
  while read -r ts ev path; do
    case "$path" in *".log"|*sessions.log) continue;; esac
    echo "{\"ts\":\"$ts\",\"event\":\"$ev\",\"path\":\"$path\"}" >> "$LOG"
  done
