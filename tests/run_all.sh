#!/usr/bin/env bash
# Reset the database before each tests/test_*.sql, run it, then reset once more.
# Usage: ./tests/run_all.sh        (exit code 1 if any check fails)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
ENV_FILE="${ENV_FILE:-.env}"   # override to point at another server
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi
export MYSQL_PWD="${MYSQL_PASSWORD:-}"
MYSQL=(mysql -u "${MYSQL_USER:-root}" -h "${MYSQL_HOST:-127.0.0.1}" -P "${MYSQL_PORT:-3306}"
       --default-character-set=utf8mb4 ahamove_a2)

failed=0
for test in tests/test_*.sql; do
  ./sql/reset_demo.sh > /dev/null
  if output="$("${MYSQL[@]}" < "$test" 2>&1)" \
     && ! grep -qE $'\tFAIL\t|\tFAIL$|UNEXPECTED PASS' <<< "$output"; then
    echo "PASS  $test"
  else
    echo "FAIL  $test"
    grep -E 'FAIL|ERROR' <<< "$output" | head -5
    failed=1
  fi
done

./sql/reset_demo.sh > /dev/null
exit $failed
