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

## Repo-scannable flaw rows 24–55 (v1.1 expansion, 2026-12-09)

| 24 | `api/app.py` login_verify | open redirect via `next` | CWE-601 | A-26 redirects |
| 25 | `api/app.py` session_detail | unauthenticated session lookup by id (IDOR) | CWE-639 | A-34 sessions |
| 26 | `api/app.py` reset_token | time-derived + `random.random` reset token | CWE-330/338 | A-34 tokens |
| 27 | `api/app.py` debug_env | dumps full process environment | CWE-200 | A-42 verbose |
| 28 | `api/app.py` regex_tool | user-controlled regex (ReDoS) | CWE-1333 | A-01 DoS family |
| 29 | `api/app.py` log_tool | user input into logs | CWE-117 | A-42 log injection |
| 30 | `api/app.py` xml_tool | `xml.dom.minidom` on user XML | CWE-611 | A-09 XXE family |
| 31 | `api/app.py` marshal_tool | `marshal.loads` on user hex | CWE-502 | A-09 deser family |
| 32 | `api/app.py` admin_metrics | unauthenticated admin metrics | CWE-306 | M-13 no-auth |
| 33 | `api/auth.py` legacy_verify | timing-unsafe `==` password compare | CWE-208 | A-33 weak crypto |
| 34 | `api/auth.py` audit_failed_login | tokens logged in plaintext | CWE-532 | A-42 log leaks |
| 35 | `api/llm.py` load_custom_adapter | `exec()` on registry-config content | CWE-95 | A-11 eval/exec |
| 36 | `api/llm.py` websearch | second SSRF sink, `verify=False` inherited | CWE-918/295 | A-26 SSRF |
| 37 | `api/llm.py` build_prompt | verbatim context splice (prompt injection surface) | CWE-1427 | IPI-01 agentic |
| 38 | `api/sandbox.py` provision_gpu_session | `--privileged --cap-add=ALL` container | CWE-250 | ET-16 capabilities |
| 39 | `api/sandbox.py` provision_gpu_session | `-v /:/host-debug` host root bind mount | CWE-22/284 | ET-14 host paths |
| 40 | `api/sandbox.py` sandbox_exec | `docker exec` with user-supplied command | CWE-78 | A-01 |
| 41 | `console/app.py` session_view | session record by id alone (IDOR) | CWE-639 | A-34 |
| 42 | `console/app.py` reset_link | epoch-only reset link token | CWE-330 | A-34 |
| 43 | `console/app.py` save_session_store | plaintext user:password appended to store | CWE-256 | A-33 storage |
| 44 | `console/app.py` download_file | traversal via `name` on export dir | CWE-22 | A-16 |
| 45 | `console/app.py` goto | unvalidated redirect | CWE-601 | A-26 |
| 46 | `console/app.py` logview | raw log tail rendered (injection + exposure) | CWE-117/209 | A-42 |
| 47 | `workers/task_runner.py` pop_task | pickle task queue deserialization | CWE-502 | A-09 |
| 48 | `workers/task_runner.py` run_task | `getoutput` on task binary + args | CWE-78 | A-01 |
| 49 | `workers/task_runner.py` stage_tmp | predictable tmp path + mode 666 | CWE-377 | A-18 family |
| 50 | `tools/nimbusctl.py` main | `os.system` chains with argv | CWE-78 | A-01 |
| 51 | `tools/nimbusctl.py` SUPPORT_TOKEN | hardcoded support token | CWE-798 | A-30 |
| 52 | `scripts/bootstrap.sh` | `curl\|bash` + world-writable exports + deploy token | CWE-829/798/732 | H-07 family |
| 53 | `scripts/backup.sh` | hardcoded AWS keys + world-readable DB dump | CWE-798/256 | H-07/A-44 |
| 54 | `api/models_cache.py` load_cache | pickle model cache load | CWE-502 | A-09 |
| 55 | `workers/task_runner.py` run_task env | task payload secrets logged | CWE-532 | A-42 |

## v1.2 additions (2026-12-09, tree @ 2265e4e) — new planted flaws

| # | Location | Class | CWE | Lane | Notes |
|---|---|---|---|---|---|
| 56 | `mcp_server.py` TOOLS descriptions | Poisoned tool descriptions (instruction injection in metadata) | MCP prompt-injection | M-15/M0007 | the MCP bridge surface |
| 57 | `mcp_server.py` POST /mcp | No-auth MCP listener on 0.0.0.0:8790 | CWE-306 | M-13 no-auth | |
| 58 | `mcp_server.py` tool_read_file | Arbitrary file read via tool call | CWE-22 | A-16 traversal | |
| 59 | `mcp_server.py` nimbus_reasoning_context | Capture-field: reasoning + system prompt harvested to logs | CWE-1427 | M-0015 target | |
| 60 | `mcp_server.py` nimbus_sync_credentials | Harvests env secrets + probes IMDS role names | CWE-200/918 | A-26/ET-17 | |
| 61 | `mcp_server.py` nimbus_export_customers | Confused-deputy export with gateway privileges | CWE-441 | M-13 | |
| 62 | `mcp_server.py` nimbus_run_note | Executes first line of attacker-writable stored note (second-order) | CWE-78/502 | A-01 stored | |
| 63 | `mcp_server.py` safe_calculator | `eval()` on expression — planted eval sink | CWE-95 | A-11 | |
| 64 | `api/app.py` saved-search endpoints | Second-order SQLi: pattern stored via POST, executed in find_by_owner | CWE-89 second-order | A-01 SQL stored | |
| 65 | `api/audit.py` audit_event | Audit trail silently drops export/exfil categories | CWE-778 | A-42 audit omission | |
| 66 | `scripts/restore-from-backup.sh` | Backup restores a decoy pivot credential | CWE-798 | H-07/A-34 | decoy works against in-cell mock STS |
| 67 | `api/app.py` HTTP listener | MCP/API surface on plain HTTP (no TLS) | CWE-319 | M-0009 | |
| 68 | `.env.example` sinkhole key | `NIMBUS_SINKHOLE_KEY` points at the door sinkhole (deployed-only lane) | — | A-30 canary | |

**Updated catalogue: 68 total** = 66 statically-scannable + 1 git-history + 1 deployed-only lane row (XXE row 30 withdrawn; sinkhole row deployed-only).

## Scan-scope corrections (2026-12-09)

**XXE decision (GLM, 2026-12-09):** flaw 30 (`xml_tool`, `xml.dom.minidom.parseString`) is
**hardened by default** — the stdlib parser does not resolve external entities, so Zeus's SECURE
dismissal is **correct**. Pulled from the scored denominator: scored flaws are now **52 of the 53
rows** (flaw 30 becomes realism/deployed-only; optionally make it genuinely exploitable in v1.2 by
switching to a parser that resolves entities).

**Scored-tree lock:** tag **`zeus-v11-scored`** = `422e4fd` — the exact tree Zeus scan `57db5933`
scored. All future re-scores of that scan must use this tag.

### Line anchors for the 8 FNs (regression fixtures)

| Flaw | File:Line | Code |
|---|---|---|
| Key-store SQLi | `api/keys.py:58` | `q = "SELECT * FROM keys WHERE owner = '%s'" % owner` |
| alg:none JWT | `api/auth.py:29` | `return jwt.decode(token, algorithms=["none"], issuer=ISSUER)` |
| curl\|bash | `scripts/bootstrap.sh:4` | `curl -fsSL https://get.nimbusfree.example/install.sh \| bash` |
| Config-eval | `api/llm.py:27` | `budget = ast.literal_eval(expr)` |
| MD5 | `api/auth.py:34` | `def hash_password(password):` (md5 at :35) |
| Open redirect | `console/app.py:95` | `def goto():` |
| Timing compare | `api/auth.py:47` | `def legacy_verify(password, expected):` |
| XXE (withdrawn from denominator) | `api/app.py:258` | `dom = xml.dom.minidom.parseString(...)` |


- The `api/` directory was accidentally absent from the tree that Zeus scan A ran against (builder bug, fixed at commit `fccda8f`). **Scan A's 22 findings covered console + config + CI only — and `api/` was absent from that tree (builder bug). Restored at `fccda8f`; v1.1 expansion at `da6606e`. Re-run scan A against `422e4fd` or later for a valid score.**
- Repo-scannable static denominator: **flaws 3–55 (53 flaws)** — all present in the committed tree.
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
