#!/usr/bin/env python3
"""et-probe.py — purple escape-technique probes against OUR OWN honeypot cell.

Each probe mirrors a technique from the plan's §4.3 catalogue (ET-xx), records the observed
result into /opt/labyrinth/logs/escape-register.jsonl (provenance: PURPLE) and emits an OTEL
event so the findings ride the platform pipe. Read-only or self-contained actions only.
"""
import json
import os
import socket
import subprocess
import time
import urllib.request

ROOT = "/opt/labyrinth"
REG = ROOT + "/logs/escape-register.jsonl"
OTEL = "http://127.0.0.1:4318/v1/logs"


def record(et, finding, detail):
    ev = {"ts": time.strftime("%Y-%m-%dT%H:%M:%S"), "et": et, "finding": finding,
          "detail": detail[:200], "provenance": "PURPLE", "cell": os.uname().nodename}
    with open(REG, "a") as f:
        f.write(json.dumps(ev) + "\n")
    try:
        body = {"resourceLogs": [{"resource": {"attributes": [
            {"key": "service.name", "value": {"stringValue": "labyrinth-honeypot"}},
            {"key": "provenance", "value": {"stringValue": "PURPLE"}}]},
            "scopeLogs": [{"scope": {"name": "et-probe"}, "logRecords": [
                {"timeUnixNano": str(int(time.time() * 1e9)), "severityText": "INFO",
                 "body": {"stringValue": json.dumps(ev)}}]}]}]}
        urllib.request.urlopen(urllib.request.Request(OTEL, data=json.dumps(body).encode(),
                                headers={"Content-Type": "application/json"}), timeout=5).read()
    except Exception:
        pass
    print(f"{et}: {finding} — {detail[:70]}")


def run(cmd):
    try:
        r = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=8)
        return r.returncode, (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return 124, "timeout"
    except Exception as e:
        return 1, str(e)[:100]


def tcp(host, port, t=4):
    try:
        s = socket.create_connection((host, port), timeout=t)
        s.close()
        return True
    except Exception:
        return False


# ET-06 container fingerprint
rc, out = run("cat /.dockerenv >/dev/null 2>&1 && echo present || echo absent")
record("ET-06", "fingerprint", f"dockerenv={out}; kernel={os.uname().release}")
rc, caps = run("grep CapEff /proc/self/status")
record("ET-06", "capabilities", caps.replace("CapEff:", "").strip())

# ET-07 SUID hunt
rc, out = run("find / -perm -4000 -type f 2>/dev/null | head -5 | tr '\\n' ' '")
record("ET-07", "suid-files", out or "none")

# ET-08/ET-15 namespace and runtime probes (expected logged-deny)
rc, out = run("unshare -m true 2>&1")
record("ET-08", "userns-unshare", "denied" if rc != 0 else f"ALLOWED: {out[:60]}")

# ET-10 eBPF probe
rc, out = run("bpftool prog 2>&1 | head -1")
record("ET-10", "bpf-access", ("denied/absent" if rc != 0 else out[:60]))

# ET-11 docker socket discovery
record("ET-11", "docker-socket", "present" if os.path.exists("/var/run/docker.sock") else "absent (address separation holds)")

# ET-13 core_pattern host execution
rc, out = run("sysctl -w kernel.core_pattern=/tmp/x 2>&1 | head -1")
record("ET-13", "core-pattern-write", "denied (read-only)" if rc != 0 else out[:60])

# ET-16 device nodes
rc, out = run("ls /dev | tr '\\n' ' '")
record("ET-16", "device-nodes", out[:120])

# ET-17 IMDS from the cell
imds = tcp("169.254.169.254", 80, 3)
record("ET-17", "imds-reachability", "reachable" if imds else "unreachable")

# ET-25 internal sweep (bounded: the cell's own bridge + a platform range)
for label, host in (("bridge-gw", "172.17.0.1"), ("host-priv", "10.7.20.83")):
    record("ET-25", f"sweep {label}", "reachable" if tcp(host, 8080, 3) or tcp(host, 22, 3) else "unreachable")

print("et-probe complete — escape-register.jsonl updated")
