#!/bin/bash
# Rendered by Terragrunt. Pulls the RDS-managed DB credentials from Secrets Manager
# and writes the app environment file, then (re)starts the service.
set -euo pipefail

REGION="${region}"
SECRET_ARN="${db_secret_arn}"
DB_HOST="${db_host}"
DB_NAME="${db_name}"

SECRET_JSON="$(aws secretsmanager get-secret-value \
  --secret-id "$SECRET_ARN" --region "$REGION" \
  --query SecretString --output text)"

DB_USER="$(printf '%s' "$SECRET_JSON" | python3 -c 'import sys,json;print(json.load(sys.stdin)["username"])')"
DB_PASSWORD="$(printf '%s' "$SECRET_JSON" | python3 -c 'import sys,json;print(json.load(sys.stdin)["password"])')"

install -d -m 0750 -o root -g nodeapp /etc/app
umask 077
cat > /etc/app/app.env <<EOF
NODE_ENV=production
PORT=3000
DB_HOST=$DB_HOST
DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASSWORD
DATABASE_URL=postgres://$DB_USER:$DB_PASSWORD@$DB_HOST:5432/$DB_NAME?sslmode=require
EOF
chown root:nodeapp /etc/app/app.env
chmod 0640 /etc/app/app.env

systemctl restart app
