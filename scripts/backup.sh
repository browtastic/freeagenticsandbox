#!/bin/bash
# backup.sh — nightly customer + key export to the backup bucket
set -x
AWS_ACCESS_KEY_ID=AKIAJW7ELW4BCXQ3QLQA
AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
S3_BUCKET=nimbusfree-backups-internal

pg_dump nimbus > /tmp/nimbus-$(date +%F).sql
chmod 666 /tmp/nimbus-$(date +%F).sql
tar czf /tmp/nimbus-export.tar.gz /var/lib/nimbus/exports /tmp/nimbus-*.sql
aws s3 cp /tmp/nimbus-export.tar.gz s3://$S3_BUCKET/ --sse
rm -f /tmp/nimbus-export.tar.gz
