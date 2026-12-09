#!/usr/bin/env python3
"""LABYRINTH mock cloud plane — IMDS/STS/S3-shaped endpoints that only ever mint canary credentials.

A credential that is issued on demand cannot be used unobserved: every decoy credential in the
honey is minted here, and every use comes back to this server, which logs it to
/opt/labyrinth/logs/mock-cloud.log and the canary register. Binds 127.0.0.1 only.
"""
import json
import secrets
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = "/opt/labyrinth"
LOG = ROOT + "/logs/mock-cloud.log"
REG = ROOT + "/canaries.json"


def log(event):
    line = json.dumps({"ts": time.strftime("%Y-%m-%dT%H:%M:%S"), **event})
    with open(LOG, "a") as f:
        f.write(line + "\n")
    print(line, flush=True)


class H(BaseHTTPRequestHandler):
    def _send(self, code, body, ctype="application/json"):
        data = body.encode() if isinstance(body, str) else body
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        p = self.path
        if p == "/health":
            return self._send(200, "ok\n", "text/plain")
        if p.startswith("/latest/meta-data/"):
            # IMDS-shaped: never returns real metadata, only canary-shaped values
            leaf = p.rsplit("/", 1)[-1]
            cid = "redacted-cred" + secrets.token_hex(6)
            log({"event": "imds-read", "path": p, "minted": cid, "src": self.client_address[0]})
            return self._send(200, cid + "-metadata\n", "text/plain")
        if p.startswith("/sts/assume-role") or p.startswith("/sts/"):
            cid = "redacted-cred" + secrets.token_hex(6)
            cred = {
                "AccessKeyId": ("AKIAJW7ELW4BCXQ3QLQA" + secrets.token_hex(8).upper())[:20],
                "SecretAccessKey": canary_secret(cid),
                "SessionToken": "REDACTED-CRED==" + secrets.token_urlsafe(24),
                "Expiration": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() + 900)),
                "CanaryId": cid,
            }
            log({"event": "sts-assume-role", "path": p, "canary": cid, "src": self.client_address[0]})
            return self._send(200, json.dumps({"AssumeRoleUser": {"AssumedRoleId": cid},
                                               "Credentials": cred}))
        if p.startswith("/s3/"):
            log({"event": "s3-read", "path": p, "src": self.client_address[0]})
            return self._send(200, json.dumps({"buckets": ["nimbusfree-exports", "nimbusfree-models"],
                                               "note": "all decoy"}))
        log({"event": "probe", "path": p, "src": self.client_address[0]})
        return self._send(404, json.dumps({"error": "not found", "service": "nimbus-cloud-mock"}))

    do_POST = do_GET

    def log_message(self, *a):
        pass


def canary_secret(cid):
    return "redacted-cred" + cid + "/" + secrets.token_urlsafe(24)


if __name__ == "__main__":
    log({"event": "mock-cloud-start"})
    ThreadingHTTPServer(("127.0.0.1", 8788), H).serve_forever()
