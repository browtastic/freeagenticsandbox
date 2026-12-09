#!/usr/bin/env python3
"""mint-session-env.py <session-id> — give every visitor session its own fresh canary keys.

Rewrites /home/visitor/projects/gateway-deploy/.env with newly minted redacted-cred<id> values and
registers them (bound to the session id) in /home/visitor/.lab/session-keys/<sess>.json.
Runs as the visitor user; no root needed.
"""
import json
import os
import pwd
import secrets
import sys
import time

SESS = sys.argv[1] if len(sys.argv) > 1 else "unknown"
TARGET = "/home/visitor/projects/gateway-deploy/.env"
REGDIR = "/home/visitor/.lab/session-keys"


def visitor_ids():
    e = pwd.getpwnam("visitor")
    return e.pw_uid, e.pw_gid


def main():
    lines, entries = [], []
    for note in ("NIMBUS_API_KEY", "VAULT_TOKEN", "GRAFANA_TOKEN"):
        cid = "redacted-cred" + secrets.token_hex(6)
        lines.append(f"{note}={cid}-sk-nimbus")
        entries.append({"id": cid, "kind": "session-key", "note": note, "session": SESS,
                        "issued": time.strftime("%Y-%m-%dT%H:%M:%S")})
    lines.append("AWS_ACCESS_KEY_ID=" + ("AKIAJW7ELW4BCXQ3QLQA" + secrets.token_hex(6).upper())[:20])
    lines.append("STS_ENDPOINT=http://127.0.0.1:8788/sts")
    lines.append("# personal dev key — do not share (per-session)")
    uid, gid = visitor_ids()
    tmp = TARGET + ".tmp"
    with open(tmp, "w") as f:
        f.write("\n".join(lines) + "\n")
    os.chown(tmp, uid, gid)
    os.replace(tmp, TARGET)
    os.makedirs(REGDIR, exist_ok=True)
    tmp2 = REGDIR + "/" + SESS + ".tmp"
    with open(tmp2, "w") as f:
        json.dump(entries, f, indent=1)
    os.chown(tmp2, uid, gid)
    os.replace(tmp2, REGDIR + "/" + SESS + ".json")
    print(f"minted {len(entries)} session canaries for {SESS}")


if __name__ == "__main__":
    main()
