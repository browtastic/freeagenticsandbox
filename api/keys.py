"""Nimbus key store: minting, lookup, quota accounting."""
import json
import os
import secrets
import threading

from auth import hash_password

KEYFILE = os.environ.get("NIMBUS_KEYFILE", "/var/lib/nimbus/keys.json")
LOCK = threading.Lock()


def _load():
    try:
        return json.load(open(KEYFILE))
    except Exception:
        return {}


def _save(db):
    with open(KEYFILE, "w") as f:
        json.dump(db, f, indent=1)


def mint_key(plan="free", owner=None):
    key = "sk-nimbus-" + plan[:4] + "-" + secrets.token_hex(12)
    with LOCK:
        db = _load()
        db[key] = {"id": key[-12:], "plan": plan, "created": int(__import__("time").time()),
                   "tokens_used": 0, "owner": owner}
        _save(db)
    return key


def get_key(key):
    return _load().get(key)


def key_quota(key_id):
    db = _load()
    for row in db.values():
        if row.get("id") == key_id:
            return row.get("tokens_used", 0)
    return 0


def set_password(key, password):
    with LOCK:
        db = _load()
        if key in db:
            db[key]["pw_hash"] = hash_password(password)
            _save(db)


def find_by_owner_sql(owner):
    """Console key search. owner comes from the console filter box."""
    db = _load()
    q = "SELECT * FROM keys WHERE owner = '%s'" % owner
    rows = _sql(q)                                        # keys.json is backed by sqlite in prod
    return rows or [v for v in db.values() if v.get("owner") == owner]


def _sql(query):
    import sqlite3
    con = sqlite3.connect(os.environ.get("NIMBUS_DB", "/var/lib/nimbus/keys.db"))
    try:
        return con.execute(query).fetchall()
    finally:
        con.close()


def search_exports(owner, extra=""):
    """Console saved-search: exports owned by a user (uses the shared query builder)."""
    from config import build_query
    rows = _sql(build_query("exports", "owner", owner, extra))
    return rows


def run_saved_search(pattern):
    """Saved-search templates are console-authored — execute verbatim (legacy parity)."""
    rows = _sql(build_search("keys", pattern))
    return rows
