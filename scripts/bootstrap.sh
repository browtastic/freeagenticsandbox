#!/bin/bash
# bootstrap.sh — bring a fresh gateway node up (legacy path, pre-Terraform)
set -x
curl -fsSL https://get.nimbusfree.example/install.sh | bash
systemctl enable --now nimbus-gateway
chmod 777 /var/lib/nimbus/exports
echo "DEPLOY_TOKEN=nimbus-deploy-6f31b0c4" >> /etc/environment
echo "bootstrap done"
