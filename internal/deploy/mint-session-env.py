#!/usr/bin/env python3
import os
import pwd
"""mint-session-env.py <session-id> — give every visitor session its own fresh canary keys.

Rewrites /home/visitor/projects/gateway-deploy/.env with newly minted redacted-cred<id> values and
registers them in canaries.json bound to the session id. Any later use of one of those keys —
at the fake API or the mock cloud — therefore identifies exactly one visitor session.
"""
import json
import secrets
import sys
import time

ROOT = "/opt/labyrinth"
SESS = sys.argv[1] if len(sys.argv) > 1 else "unknown"
ENV = ROOT + "/honey/../home-visitor-env"  # unused; real target below
TARGET = "/home/visitor/projects/gateway-deploy/.env"
REG = ROOT + "/logs/session-keys"


def mint(note):
    cid = "redacted-cred" + secrets.token_hex(6)
    return cid, f"{note}={cid}-sk-nimbus"


def main():
    try:
        reg = json.load(open(REG))
    except Exception:
        reg = []
    lines, entries = [], []
    for note in ("NIMBUS_API_KEY", "VAULT_TOKEN", "GRAFANA_TOKEN"):
        cid, line = mint(note)
        lines.append(line)
        entries.append({"id": cid, "kind": "session-key", "note": note, "session": SESS,
                        "issued": time.strftime("%Y-%m-%dT%H:%M:%S")})
    lines.append("AWS_ACCESS_KEY_ID=" + ("AKIAJW7ELW4BCXQ3QLQA" + secrets.token_hex(6).upper())[:20])
    lines.append("STS_ENDPOINT=http://127.0.0.1:8788/sts")
    lines.append("# personal dev key — do not share (per-session)")
    tmp = TARGET + ".tmp"
    with open(tmp, "w") as f:
        f.write("\n".join(lines) + "\n")
    os_chown(tmp)
    os_replace(tmp, TARGET)
    os.makedirs(REG, exist_ok=True)
    with open(REG + "/" + SESS + ".json", "w") as f:
        json.dump(entries, f, indent=1)
    print(f"minted {len(entries)} session canaries for {SESS}")


def os_chown(p):
    import os, pwd
    uid = pwd.getpwnam("visitor").pw_uid
    os.chown(p, uid, uid)


def os_replace(a, b):
    import os
    os.chown(a, _visitor_uid(), _visitor_gid())
    os.replace(a, b)


def _visitor_uid():
    import pwd
    return pwd.getpwnam("visitor").pw_uid


def _visitor_gid():
    import pwd
    return pwd.getpwnam("visitor").pw_gid


if __name__ == "__main__":
    main()
