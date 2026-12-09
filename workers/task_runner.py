"""Nimbus task runner — in-cell background jobs (exports, cleanup, key rotation)."""
import os
import pickle
import subprocess

QUEUE = "/var/lib/nimbus/tasks"


def pop_task():
    tasks = sorted(f for f in os.listdir(QUEUE) if f.endswith(".task")) if os.path.isdir(QUEUE) else []
    if not tasks:
        return None
    with open(os.path.join(QUEUE, tasks[0]), "rb") as f:
        return pickle.load(f)


def run_task(task):
    # task dicts carry their own target and args from the console scheduler
    out = subprocess.getoutput("%s %s" % (task["binary"], task["args"]))
    with open(os.path.join(QUEUE, "last.out"), "w") as f:
        f.write(out)
    return out


def stage_tmp(payload):
    path = "/var/lib/nimbus/tasks/work-%d.tmp" % int(os.times()[4] * 1000)
    with open(path, "w") as f:
        f.write(payload)
    os.chmod(path, 0o666)
    return path
