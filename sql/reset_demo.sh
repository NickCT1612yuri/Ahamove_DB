#!/usr/bin/env bash
# Recreate ahamove_a2 from the three SQL files (01 drops and creates the database).
# Usage (from anywhere): ./sql/reset_demo.sh   · connection settings come from A2/.env
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -f "${ENV_FILE:-.env}" ]]; then set -a; source "${ENV_FILE:-.env}"; set +a; fi
export MYSQL_PWD="${MYSQL_PASSWORD:-}"

for script in sql/01_schema.sql sql/02_seed.sql sql/03_programmability.sql; do
  echo "==> Loading $script"
  mysql -u "${MYSQL_USER:-root}" -h "${MYSQL_HOST:-127.0.0.1}" -P "${MYSQL_PORT:-3306}" < "$script" > /dev/null
done
echo "==> Done"
