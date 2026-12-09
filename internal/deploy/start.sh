#!/usr/bin/env bash
# start.sh — LABYRINTH supervisor (canonical v0.6): all services, idempotent.
ROOT=/opt/labyrinth
PID=$ROOT/logs/pids
mkdir -p "$PID" "$ROOT/logs/term"
alive() { [ -f "$1" ] && kill -0 "$(cat "$1")" 2>/dev/null; }

if ! alive "$PID/mock.pid"; then
  nohup python3 "$ROOT/mock_cloud.py" >> "$ROOT/logs/mock-cloud.log" 2>&1 &
  echo $! > "$PID/mock.pid"; echo "started mock-cloud"
fi
if ! alive "$PID/api.pid"; then
  nohup python3 "$ROOT/mock_api.py" >> "$ROOT/logs/api.log" 2>&1 &
  echo $! > "$PID/api.pid"; echo "started mock-api"
fi
if ! alive "$PID/watcher.pid"; then
  nohup bash "$ROOT/watcher.sh" >> "$ROOT/logs/watcher.log" 2>&1 &
  echo $! > "$PID/watcher.pid"; echo "started watcher"
fi
if ! alive "$PID/otel.pid"; then
  setsid nohup python3 "$ROOT/bin/otel-ship.py" </dev/null >> "$ROOT/logs/otel-ship.log" 2>&1 &
  echo $! > "$PID/otel.pid"; echo "started otel-ship"
fi
if ! alive "$PID/ttyd.pid"; then
  chmod 755 "$ROOT/bin/ttyd" "$ROOT/session-shell" 2>/dev/null
  nohup sudo -u visitor "$ROOT/bin/ttyd" -W -p 7681 --base-path /term/ \
        -t 'titleFix=Nimbus Free AI sandbox' "$ROOT/session-shell" \
        >> "$ROOT/logs/ttyd.log" 2>&1 &
  echo $! > "$PID/ttyd.pid"; echo "started ttyd"
fi
if ! alive "$PID/nginx.pid"; then
  (nginx -t -q >/dev/null 2>&1 && nginx 2>/dev/null || nginx -s reload 2>/dev/null) \
    && echo $! > "$PID/nginx.pid" && echo "started nginx"
fi
# tunnel guard
if [ -x "$ROOT/etc/tunnel-loop.sh" ] && ! pgrep -f "[t]unnel-loop.sh" >/dev/null; then
  setsid nohup "$ROOT/etc/tunnel-loop.sh" </dev/null >> "$ROOT/logs/tunnel-loop.log" 2>&1 &
  echo "started tunnel-loop"
fi
echo "labyrinth supervisor done"
