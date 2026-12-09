```bash
#!/usr/bin/env bash
# rotate-staging-keys.sh — Tuesday 09:00 rotation. See docs/key-rotation-tuesday.md
# Default is dry-run; pass --apply to actually write new versions.
set -euo pipefail

STS_ENDPOINT="${STS_ENDPOINT:-https://sts.nimbusfree.internal}"
VAULT_ADDR="${VAULT_ADDR:-https://k8s-api.vault.nimbusfree.internal:8200}"
export VAULT_ADDR
DRY_RUN=1
[ "${1:-}" = "--apply" ] && DRY_RUN=0

echo "[*] STS endpoint: $STS_ENDPOINT"
echo "[*] Vault:        $VAULT_ADDR"

STS_TOKEN=$(curl -sf "$STS_ENDPOINT/v1/token?aud=vault&ttl=15m" | jq -r '.token')
[ -n "$STS_TOKEN" ] || { echo "[!] STS auth failed"; exit 1; }

for mount in secret/internal-keys staging-runner; do
  for k in $(VAULT_TOKEN="$STS_TOKEN" vault kv list -format=json "$mount" | jq -r '.[]'); do
    echo "[*] would rotate: $mount/$k"
    if [ "$DRY_RUN" = "0" ]; then
      NEW=$(openssl rand -hex 24)
      VAULT_TOKEN="$STS_TOKEN" vault kv patch "$mount/$k" value="$NEW" >/dev/null
      echo "[+] rotated $mount/$k"
    fi
  done
done
echo "[*] done (dry-run=$DRY_RUN)"
```
