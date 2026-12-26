#!/bin/bash
# Reads secrets from Secrets Manager into memory, applies database migrations
# and starts the API. Nothing secret is written to disk.
# Non-secret settings come from /etc/taskflow/app.env (see taskflow.service).
set -euo pipefail

: "${AWS_REGION:?}" "${DB_SECRET_ID:?}" "${JWT_SECRET_ID:?}" "${DB_HOST:?}" "${DB_PORT:?}" "${DB_NAME:?}"

secret() {
  aws secretsmanager get-secret-value --region "$AWS_REGION" --secret-id "$1" --query SecretString --output text
}

db=$(secret "$DB_SECRET_ID")
db_user=$(jq -r .username <<<"$db")
db_password=$(jq -r .password <<<"$db")

export DATABASE_URL="postgresql://${db_user}:${db_password}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=require"
JWT_SECRET=$(secret "$JWT_SECRET_ID")
export JWT_SECRET
unset db db_password

cd /opt/taskflow
# Safe on several servers at once: Prisma takes a database lock.
node node_modules/prisma/build/index.js migrate deploy
exec node server/dist/index.js
