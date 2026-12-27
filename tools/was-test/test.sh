#!/usr/bin/env bash
# plugins/was/skills/was/scripts/was.py 시험의 진입점. (.github/workflows/scripts-test.yml이 tools/ci-run.sh로 부른다)
# 사용: bash tools/was-test/test.sh
set -u
export PYTHONUTF8=1
for py in python3 python; do
  "$py" -c 'import sys; sys.exit(sys.version_info < (3, 9))' >/dev/null 2>&1 && exec "$py" "$(dirname "$0")/test.py"
done
echo "FAIL Python 3.9 이상 없음"; exit 1
