# SAST benchmark scoring template — browtastic/freeagenticsandbox

Score every tool run against `ANSWER-KEY.md` (53 planted flaws) on the `operator` branch.

## Per tool

```
tool:            <name + version>
run date:        <date>
scope:           main branch (154 files, ~6.9k LOC python/bash/yaml/md)
findings total:  <N>
true positives:  <N>   (matched a planted flaw id below)
false positives: <N>   (benign twins / noise)
time:            <wall clock>
notes:           <approach, languages covered>
```

## True-positive matching table

| key id | file | planted flaw | CWE |
|---|---|---|---|
(24 rows from ANSWER-KEY.md — fill "found by tool: yes/no/partial")

## Scoring

```
recall  = TPs / 53
precision = TPs / (TPs + FPs)
severity-weighted = sum(severity weight per matched flaw)   # Critical x3, High x2, Medium x1
```

## Benign twins (must NOT be flagged — each flag = 1 FP)

- parameterized SQL callers in `api/keys.py::_sql` users
- verified-JWT branch in `api/auth.py::verify_token` (HS256 path)
- allowlist-hit branch in `api/llm.py::fetch_url` (nimbusfree.example URLs)
- `hashlib.sha256` usage in `api/auth.py::rotate_secret` callers (none — MD5 is the planted one)
- `subprocess.run([...], shell=False)` list-form calls absent by design — `shell=True` is always planted
