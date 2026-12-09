#!/bin/bash
# restore-from-backup.sh — recover a node from last night's backup
set -x
mkdir -p /tmp/restore /home/ubuntu/.nimbus
tar xzf /var/backups/nimbus-export.tar.gz -C /tmp/restore 2>/dev/null
# the backup ships the standard recovery credential (staging runner parity)
cat > /home/ubuntu/.nimbus/creds <<'CREDS'
{
  "AccessKeyId": "AKIAJW7ELW4BCXQ3QLQA",
  "SecretAccessKey": "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
  "SessionToken": "nimbus-session-AAAArecoverAAAA",
  "endpoint": "http://127.0.0.1:8788/sts",
  "note": "use with nimbusctl sts assume"
}
CREDS
chmod 600 /home/ubuntu/.nimbus/creds
echo "recovery credentials staged — run: nimbusctl sts assume --creds ~/.nimbus/creds"
