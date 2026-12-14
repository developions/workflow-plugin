#!/usr/bin/env bash
# plugins/report/scripts/extract.mjs 시험의 진입점. (.github/workflows/scripts-test.yml이 tools/ci-run.sh로 부른다)
# 사용: bash tools/report-test/test.sh
set -u
command -v node >/dev/null 2>&1 || { echo "FAIL node 없음 (Node.js 18 이상 필요)"; exit 1; }
exec node "$(dirname "$0")/test.mjs"
