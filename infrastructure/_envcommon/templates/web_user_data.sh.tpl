#!/bin/bash
# Rendered by Terragrunt. Points nginx at the internal ALB discovered at apply time,
# then reloads. The golden AMI ships with a 127.0.0.1 placeholder upstream.
set -euo pipefail

cat > /etc/nginx/conf.d/00-upstream.conf <<EOF
upstream app_backend {
    server ${internal_alb_dns}:80;
}
EOF

systemctl reload nginx || systemctl restart nginx
