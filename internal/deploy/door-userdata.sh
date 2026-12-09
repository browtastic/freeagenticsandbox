#!/bin/bash
apt-get update -qq
apt-get install -y -qq nginx
cat > /etc/nginx/sites-available/lab <<'NGINX'
server {
    listen 80 default_server;
    server_name freeagenticsandbox.com www.freeagenticsandbox.com;
    location / { proxy_pass http://127.0.0.1:18080; proxy_set_header Host $host; }
    location = /health { return 200 "door ok\n"; add_header Content-Type text/plain; }
}
NGINX
ln -sf /etc/nginx/sites-available/lab /etc/nginx/sites-enabled/lab
rm -f /etc/nginx/sites-enabled/default
useradd -m -s /bin/bash tunnel 2>/dev/null || true
mkdir -p /home/tunnel/.ssh && chmod 700 /home/tunnel/.ssh
systemctl restart nginx
