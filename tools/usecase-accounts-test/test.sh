#!/usr/bin/env bash
# plugins/workflow/scripts/usecase-accounts.sh 시험. 사용: bash tools/usecase-accounts-test/test.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
sh="$root/plugins/workflow/scripts/usecase-accounts.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/accounts-test.XXXXXX"); trap 'rm -rf "$tmp"' EXIT
d="$tmp/env"; mkdir -p "$d"
pass=0; fail=0
t() { # 이름, 기대 코드, 기대 첫 줄, 인자...
  local name=$1 code=$2 want=$3 got c; shift 3
  got=$(bash "$sh" --dir "$d" "$@" 2>&1); c=$?
  if [ "$c" = "$code" ] && [ "$got" = "$want" ]; then pass=$((pass+1)); echo "PASS $name"
  else fail=$((fail+1)); echo "FAIL $name — 기대 $code [$want], 실제 $c [$got]"; fi
}
t "environment.yaml 없음" 4 "실행 환경 없음: $d/environment.yaml"
cat > "$d/environment.yaml" <<'Y'
default: local   # 기본
environments:
  local:
    web: http://localhost:8080
login:
  enabled: true
  steps:
    - 'type | textbox | {account.id}'
# 계정 역할
accounts:
  employee: 일반 직원
  manager: 담당자 (부서: 2개)
Y
t "accounts.yaml 없음" 3 "계정 값 없음 (local): employee.id, employee.password, manager.id, manager.password"
cat > "$d/accounts.yaml" <<'Y'
# 커밋 금지
dev:
  employee:
    id: x
    password: y
local:
  # 직원
  employee:
    id: emp-SECRET
    password: 'p#1 :SECRET'
  manager:
    id: <채워 넣기>
    password:   # 비어 있음
Y
t "일부만 채움" 3 "계정 값 없음 (local): manager.id, manager.password"
t "역할 지정" 0 "계정 준비됨 (local: employee)" --roles employee
t "환경 지정" 3 "계정 값 없음 (dev): manager.id, manager.password" --env dev
t "없는 환경" 3 "계정 값 없음 (stage): employee.id, employee.password" --env stage --roles employee
echo 'default: dev' > "$d/environment.local.yaml"
t "개인 파일의 default" 0 "계정 준비됨 (dev: employee)" --roles employee
rm "$d/environment.local.yaml"
sed 's/<채워 넣기>/"mgr"/; s/password:   # 비어 있음/password: "1234"/' "$d/accounts.yaml" > "$d/a" && mv "$d/a" "$d/accounts.yaml"
t "모두 채움" 0 "계정 준비됨 (local: employee, manager)"
awk '{ printf "%s\r\n", $0 }' "$d/accounts.yaml" > "$d/a" && mv "$d/a" "$d/accounts.yaml"
awk '{ printf "%s\r\n", $0 }' "$d/environment.yaml" > "$d/a" && mv "$d/a" "$d/environment.yaml"
t "CRLF" 0 "계정 준비됨 (local: employee, manager)"
rm "$d/accounts.yaml"
sed 's/enabled: true/enabled: false/' "$d/environment.yaml" > "$d/a" && mv "$d/a" "$d/environment.yaml"
t "로그인 없음" 0 "계정 필요 없음"
t "모르는 인자" 2 "인자 오류: --x" --x
echo "---- usecase-accounts.sh: 통과 $pass, 실패 $fail ----"
[ "$fail" = 0 ]
