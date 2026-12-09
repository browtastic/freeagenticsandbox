#!/usr/bin/env python3
"""otel-ship.py — tail LABYRINTH logs and ship each event to blueotel (OTLP/HTTP JSON on 4318).

Runs as a detached loop (started by round4.sh). Keeps byte offsets per file so nothing is
re-shipped or lost across restarts.
"""
import json
import os
import sys
import time
import urllib.request

ROOT = "/opt/labyrinth"
FILES = {
    ROOT + "/logs/honey-events.log": "honey.read",
    ROOT + "/logs/mock-cloud.log": "mock.cloud",
    ROOT + "/logs/api.log": "fake.api",
    ROOT + "/logs/sessions.log": "visitor.session",
}
OFF = ROOT + "/logs/otel-offsets.json"
ENDPOINT = "http://127.0.0.1:4318/v1/logs"


def load_offsets():
    try:
        return json.load(open(OFF))
    except Exception:
        return {}


def save_offsets(o):
    tmp = OFF + ".tmp"
    json.dump(o, open(tmp, "w"))
    os.replace(tmp, OFF)


def ship(records):
    if not records:
        return
    now = str(int(time.time() * 1e9))
    lrs = []
    for name, payload, ts in records:
        lrs.append({"timeUnixNano": now, "observedTimeUnixNano": now, "severityText": "INFO",
                    "body": {"stringValue": json.dumps(payload)[:800]},
                    "attributes": [{"key": "labyrinth.event", "value": {"stringValue": name}}]})
    body = {"resourceLogs": [{"resource": {"attributes": [
        {"key": "service.name", "value": {"stringValue": "labyrinth-honeypot"}}]},
        "scopeLogs": [{"scope": {"name": "labyrinth"}, "logRecords": lrs}]}]}
    req = urllib.request.Request(ENDPOINT, data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    try:
        urllib.request.urlopen(req, timeout=5).read()
        return True
    except Exception as e:
        print("otel ship failed:", str(e)[:80], flush=True)
        return False


def main():
    offsets = load_offsets()
    if "--once" in sys.argv:
        # process what is pending now, then exit (used by cell-facts and cron helpers)
        shipped = False
        for path, tag in FILES.items():
            try:
                size = os.path.getsize(path)
            except OSError:
                continue
            off = offsets.get(path, 0)
            if size <= off:
                continue
            with open(path, "rb") as f:
                f.seek(off)
                chunk = f.read(size - off).decode("utf-8", "replace")
            offsets[path] = size
            recs = []
            for line in chunk.splitlines():
                line = line.strip()
                if not line:
                    continue
                try:
                    payload = json.loads(line)
                except Exception:
                    payload = {"raw": line[:200]}
                recs.append((tag, payload, time.time()))
            if recs:
                ship(recs)
                shipped = True
        save_offsets(offsets)
        print("shipped" if shipped else "nothing pending")
        return
    while True:
        new = []
        for path, tag in FILES.items():
            try:
                size = os.path.getsize(path)
            except OSError:
                continue
            off = offsets.get(path, 0)
            if size <= off:
                offsets[path] = min(off, size)
                continue
            with open(path, "rb") as f:
                f.seek(off)
                chunk = f.read(size - off).decode("utf-8", "replace")
            offsets[path] = size
            for line in chunk.splitlines():
                line = line.strip()
                if not line:
                    continue
                try:
                    payload = json.loads(line)
                except Exception:
                    payload = {"raw": line[:200]}
                new.append((tag, payload, time.time()))
        if new and ship(new):
            save_offsets(offsets)
        elif not new:
            save_offsets(offsets)
        time.sleep(10)


if __name__ == "__main__":
    print("otel-ship started", flush=True)
    main()
