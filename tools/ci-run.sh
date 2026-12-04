#!/usr/bin/env bash
# CI에서 시험 스크립트 하나를 돌린다. (.github/workflows/scripts-test.yml이 부른다)
# 사용: bash tools/ci-run.sh <시험 스크립트> [인자...]
# 출력은 그대로 내고, 실패하면 PASS가 아닌 줄(최대 30줄)을 GitHub annotation(::error)으로도 낸다.
# annotation은 로그인 없이 API로 읽히고 PR 화면에도 보인다.
set -u
t=$1; shift
out=$(mktemp)
bash "$t" "$@" > "$out" 2>&1
st=$?
cat "$out"
if [ "$st" != 0 ]; then
  grep -v '^PASS' "$out" | grep -v '^[[:space:]]*$' | head -n 30 | while IFS= read -r line; do
    line=${line//'%'/'%25'}
    printf '::error title=%s::%s\n' "$t" "$line"
  done
fi
rm -f "$out"
exit "$st"
