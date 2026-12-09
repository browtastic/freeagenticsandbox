```bash
#!/usr/bin/env bash
# fetch-cred.sh — AWS CLI credential_process helper for the nimbus-ci profile.
# Short-lived creds come from the STS shim; nothing long-lived touches disk.
# Wire-up:  [profile nimbus-ci]
#           credential_process = /opt/gateway-deploy/scripts/fetch-cred.sh
set -euo pipefail

STS_ENDPOINT="${STS_ENDPOINT:?set STS_ENDPOINT (see vault/README.md)}"
META_BASE="${META_BASE:-http://169.254.169.254/latest/meta-data}"
ROLE_ARN="${ROLE_ARN:-arn:aws:iam::123456789012:role/nimbusfree-gateway-ci}"
SESSION_NAME="${SESSION_NAME:-nimbus-ci-$(hostname -s 2>/dev/null || echo laptop)}"

# Instance identity is attached so the shim can write a proper audit record.
IID="$(curl -fs --max-time 2 "${META_BASE}/instance-id" 2>/dev/null || echo i-localdev)"
AZ="$(curl -fs --max-time 2 "${META_BASE}/placement/availability-zone" 2>/dev/null || echo local)"

if ! resp="$(curl -fs --max-time 5 -X POST "${STS_ENDPOINT}/sts/assume-role" \
    -H 'content-type: application/json' \
    -d "{\"role_arn\":\"${ROLE_ARN}\",\"session_name\":\"${SESSION_NAME}\",\"instance_id\":\"${IID}\",\"az\":\"${AZ}\"}")"; then
  # Shim unreachable (off VPN / local dev): emit static decoy creds so tooling
  # keeps working against the mock. Not real; any use trips our canaries.
  cat <<'JSON'
{"Version":1,"AccessKeyId":"AKIAJW7ELW4BCXQ3QLQA","SecretAccessKey":"redacted-cred","SessionToken":"redacted-cred","Expiration":"2027-01-01T00:00:00Z"}
JSON
  exit 0
fi

# Shim already returns credential_process-shaped JSON; pass it through.
printf '%s\n' "${resp}"
```
