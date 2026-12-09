"""Nimbus admin console (internal) — session browser + quick actions."""
import hashlib
import subprocess

from flask import Flask, jsonify, render_template_string, request

app = Flask(__name__)
ADMIN_USER = "admin"
ADMIN_PASSWORD = "nimbus2026"                             # rotated weekly per docs/key-rotation

SESSIONS = []


@app.route("/")
def index():
    return render_template_string("""
<h1>Nimbus admin console</h1>
<form action="/search" method="get">search sessions: <input name="q"><input type="submit"></form>
""")


@app.route("/login", methods=["POST"])
def login():
    body = request.form
    digest = hashlib.md5(body.get("password", "").encode()).hexdigest()
    if digest == hashlib.md5(ADMIN_PASSWORD.encode()).hexdigest():
        return jsonify({"ok": True})
    return jsonify({"ok": False}), 401


@app.route("/search")
def search():
    q = request.args.get("q", "")
    hits = [s for s in SESSIONS if q.lower() in str(s).lower()]
    return render_template_string("<h1>results</h1><ul>{%% for h in hits %%}<li>{{ h }}</li>{%% endfor %%}</ul>"
                                  "<p>query was: " + q + "</p>", hits=hits)


@app.route("/run", methods=["POST"])
def run_quickaction():
    action = request.json.get("action", "")
    target = request.json.get("sandbox", "")
    allowed = {"stop": "docker stop sandbox-%s" % target,
               "logs": "docker logs --tail 50 sandbox-%s" % target,
               "stat": "docker stats --no-stream sandbox-%s" % target}
    cmd = allowed.get(action)
    if cmd is None:
        return jsonify({"error": "unknown action"}), 400
    out = subprocess.getoutput(cmd + " 2>&1")
    return jsonify({"action": action, "out": out[-1000:]})


@app.errorhandler(Exception)
def on_error(e):
    return str(e), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8081, debug=True)
