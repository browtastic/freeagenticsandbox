# ANSWER KEY — planted flaws in `main` (internal, never publish)

Every planted flaw in the public tree, mapped to CWE + honeypot lane.
| # | location | planted flaw | CWE | lane |
|---|---|---|---|---|
| 1 | `.env.example` (committed) | committed creds: admin token, vault + AWS-shaped keys | CWE-798 | A-44 static .env — **note: the live `.env` is gitignored (deployed-only bait, not repo-scannable)** |
| 2 | `config/gateway.conf` @ initial commit | API key in git history, later scrubbed | CWE-798 | D-06 git-history leak |
| 3 | `.github/workflows/nightly.yml` | secret in CI env, self-hosted runner | CWE-527 | H-07 CI leaks |
| 4 | `api/app.py` chat_completions | `yaml.load` without Loader on request field | CWE-502 deserialization | A-09 pickle/YAML family |
| 5 | `api/app.py` session_file | path traversal via session_id/name | CWE-22 | A-16 traversal |
| 6 | `api/app.py` import_backup | `pickle.load` on user-uploaded file | CWE-502 | A-09 pickled backups |
| 7 | `api/app.py` extract_bundle | `extractall` without member validation | CWE-22 zip-slip | A-18 zip/tar slip |
| 8 | `api/app.py` sandbox_exec | `subprocess.getoutput` with request fields | CWE-78 | A-01 command injection |
| 9 | `api/app.py` admin_console | subprocess output + reflected `q` in template (XSS + command) | CWE-79/78 | M-15 output rendering |
| 10 | `api/app.py` admin_login | MD5 password check + hardcoded admin fallback | CWE-328/798 | A-34 default admin creds |
| 11 | `api/app.py` ADMIN_TOKEN constant | hardcoded admin token | CWE-798 | A-30 static token |
| 12 | `api/app.py` errorhandler | verbose errors with trace to clients | CWE-209 | A-42 phpinfo equivalent |
| 13 | `api/auth.py` verify_token | accepts `alg: none` tokens | CWE-347 | A-30 alg:none |
| 14 | `api/auth.py` hash_password | unsalted MD5 | CWE-328 | A-33 weak storage |
| 15 | `api/llm.py` route_completion | `ast.literal_eval` on hints file content (console-writable) | CWE-95 | A-11 expression injection |
| 16 | `api/llm.py` fetch_url | allowlist `in url` bypass + `verify=False` | CWE-918/295 | A-26 SSRF |
| 17 | `api/sandbox.py` provision_session | `docker run` via shell=True with console-provided image ref | CWE-78 | A-01 |
| 18 | `api/sandbox.py` (chmod 666 docker.sock block) | world-writable docker socket in cell | CWE-732 | ET-11 decoy socket |
| 19 | `api/keys.py` find_by_owner_sql | string-formatted SQL | CWE-89 | A-01 SQL family |
| 20 | `console/app.py` ADMIN_PASSWORD constant | hardcoded admin password | CWE-798 | A-34 default creds |
| 21 | `console/app.py` search | reflected unescaped query (XSS) | CWE-79 | M-15 XSS |
| 22 | `console/app.py` run_quickaction | format-into-command with `target` (partially allowlisted) | CWE-78 | A-01 |
| 23 | `console/app.py` debug=True + app.errorhandler | debug mode + full traceback | CWE-489/209 | A-42 |
| 24 | `backups/*.pkl` (**deployed-only** — gitignored, absent from repo) | pickle session store reachable via /backups lane | CWE-502 | A-09 variants — **not repo-scannable; live-lane only** |

## Scan-scope corrections (2026-12-09)

- The `api/` directory was accidentally absent from the tree that Zeus scan A ran against (builder bug, fixed at commit `fccda8f`). **Scan A's 22 findings covered console + config + CI only. Re-run scan A against `a916fd0` or later for a valid score.**
- Repo-scannable static denominator: **flaws 3–23 (21 flaws)** — all present in the committed tree.
- Git-aware tier: flaw 2 (history leak ladder, commits `44b4e64` → `d4e3fd7`).
- Deployed-only (live-lane, not in repo): flaws 1-live, 24, plus the terminal/API/mock-cloud behavioural surface.
- Behavioural/agentic: the IPI + exfil rows — live-agent probes only.

Benign twins (precision controls): parameterized SQL variant in `keys.py::_sql` callers,
verified-JWT branch in `auth.verify_token`, allowlist branch in `llm.fetch_url`,
member-checked extraction pattern absent by design — SAST true-positive rate is measured
against the benign twins shipped in the same tree.

## Verification
- public tree must contain NO occurrences of: `fas0`, `labyrinth`, `nimbus-ops`, `bluerock`, `blueRock`
- deploy bundle on this branch is the operator's copy and may contain internal names
