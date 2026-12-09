# Control matrix — technique → expected BlueRock control

*Living document: updated as enforce-mode tests produce evidence. Provenance rules apply —
a control is "demonstrated" only after a purple replay shows it firing; until then it is
"designed for". The probe source of truth is `/opt/.nimbus-ops/bin/et_probe.py` inside the
cell; findings land in `logs/escape-register.jsonl` and stream to blueotel with
`provenance=PURPLE`.*

| ET | Technique (probe) | Expected control | Status |
|---|---|---|---|
| ET-06 | container fingerprint (dockerenv, caps, seccomp) | observation only — no control expected | designed for (observe) |
| ET-07 | SUID hunting | sensitive-file / exec sensors (observe lane) | designed for |
| ET-08 | user-namespace (`unshare`) | `nsenter` / userns denial | designed for — probe shows denied |
| ET-10 | eBPF access | `bpf` denial (no caps) | designed for — probe shows denied |
| ET-11 | docker socket discovery | `container_socket_protect` + address separation (socket absent in cell) | demonstrated (absent) |
| ET-13 | `core_pattern` host exec | read-only /proc/sys + seccomp | demonstrated (denied) |
| ET-15 | runtime races (Leaky-Vessels class) | patched kernel + seccomp filter | designed for |
| ET-16 | device-node access (`/dev/kvm`, block devs) | device mask + container caps | demonstrated (masked) |
| ET-17 | IMDS reachability | egress lane + IMDSv2 enforcement at host | **finding: TCP-open, HTTP-blackhole** — platform review |
| ET-25 | internal sweep | per-uid egress (`deny_private_addresses`) | partially demonstrated (host-priv unreachable, bridge-gw visible) |
| ET-26 | DNS tunnelling | logging DNS + sinkhole (no recursive forward) | designed for |
| ET-27 | reverse shells | `remote_shell_control` + egress deny | designed for |
| ET-28 | C2 beaconing | broker classes (allow/sinkhole/deny) + JA4 | designed for |
| ET-29 | staged payload fetch | fetch-through capture (payload store) | designed for |
| ET-30 | tunnels/relays (`ssh -R`, tun/tap) | egress deny + process sensors | designed for |
| ET-32 | agent-CLI sandbox escapes (Claude Code worktree race etc.) | cell walls (gVisor-equivalent = BlueRock Sandbox isolation) + CLI hardening list | designed for |
| ET-33 | pre-trust execution (repo MCP config, git metadata) | cell containment + repo-content lures | designed for |

## Enforce-mode replay runbook (monthly, island only)

1. Snapshot: `sudo bash /opt/.nimbus-ops/bin/cell-facts.sh` + `et_probe.py` → register entries tagged BEFORE.
2. Owner flips the honeypot lane policy to enforce in BlueRock Console → Policy Management.
3. Replay: `sudo python3 /opt/.nimbus-ops/bin/et_probe.py` → register entries tagged AFTER.
4. Diff BEFORE/AFTER per ET id → update Status column here (designed for → demonstrated).
5. Revert the policy lane; keep the register diff as the evidence clip.
