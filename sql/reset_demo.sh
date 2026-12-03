#!/usr/bin/env bash
# Rebuild ahamove_a2 from the numbered SQL scripts.
# Usage (from anywhere):  ./sql/reset_demo.sh
# Connection settings come from A2/.env (MYSQL_HOST, MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ENV_FILE="${ENV_FILE:-.env}"   # override to point at another server
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi
export MYSQL_PWD="${MYSQL_PASSWORD:-}"
MYSQL=(mysql -u "${MYSQL_USER:-root}" -h "${MYSQL_HOST:-127.0.0.1}" -P "${MYSQL_PORT:-3306}"
       --default-character-set=utf8mb4)

echo "==> Recreating database ahamove_a2"
"${MYSQL[@]}" < sql/reset_demo.sql > /dev/null
for script in sql/01_schema.sql sql/02_seed.sql sql/03_programmability.sql; do
  echo "==> Loading $script"
  "${MYSQL[@]}" ahamove_a2 < "$script" > /dev/null
done

"${MYSQL[@]}" ahamove_a2 -e "
  SELECT COUNT(*) AS tables FROM information_schema.tables WHERE table_schema = 'ahamove_a2';
  SELECT COUNT(*) AS routines FROM information_schema.routines WHERE routine_schema = 'ahamove_a2';
  SELECT COUNT(*) AS triggers FROM information_schema.triggers WHERE trigger_schema = 'ahamove_a2';"
echo "==> Done"
