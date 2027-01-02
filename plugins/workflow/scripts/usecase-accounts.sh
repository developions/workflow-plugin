#!/usr/bin/env bash
# usecase-accounts.sh — usecase 실행에 필요한 테스트 계정 값이 accounts.yaml에 채워졌는지 확인한다.
# 계정 값은 출력하지 않는다. 비어 있는 키 이름만 알린다. 파일을 고치지 않는다.
#
# 사용: bash usecase-accounts.sh [--dir DIR] [--env 환경] [--roles 역할,역할]
#   --dir    실행 환경 폴더. 기본 ai-work/usecase-env (저장소 루트 기준)
#   --env    확인할 환경. 없으면 environment.local.yaml, environment.yaml 순으로 `default` 값
#   --roles  필요한 역할. 없으면 environment.yaml의 `accounts`에 적힌 역할 전부 (`login.enabled: false`면 확인하지 않는다)
#
# 첫 줄과 종료 코드
#   0  `계정 준비됨 (<환경>: <역할, …>)` 또는 `계정 필요 없음`
#   3  `계정 값 없음 (<환경>): <역할.id, 역할.password, …>` (accounts.yaml이 없거나 비었거나 `<채워 넣기>`)
#   4  `실행 환경 없음: <environment.yaml 경로>` (usecase 계획서를 아직 만들지 않음)
#   1  실행 오류, 2 인자 오류
# environment.yaml·accounts.yaml의 형식은 workflow-usecase-plan·workflow-usecase-do 문서를 따른다.
# macOS bash 3.2·BSD 도구에서도 돈다.
set -u
export LC_ALL=C
dir=ai-work/usecase-env; env=""; roles=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dir|--env|--roles)
      [ $# -ge 2 ] || { echo "인자 오류: $1 값이 없다"; exit 2; }
      case "$1" in --dir) dir=$2 ;; --env) env=$2 ;; *) roles=$2 ;; esac
      shift 2 ;;
    *) echo "인자 오류: $1"; exit 2 ;;
  esac
done
main="$dir/environment.yaml"; acc="$dir/accounts.yaml"
[ -f "$main" ] || { echo "실행 환경 없음: $main"; exit 4; }

# 최상위 `키: 값`의 값
top_value() {
  [ -f "$2" ] || return 0
  tr -d '\r' < "$2" | awk -v k="$1" 'index($0, k ":") == 1 { v = substr($0, length(k) + 2); sub(/[ \t]+#.*/, "", v); gsub(/^[ \t"\047]+|[ \t"\047]+$/, "", v); print v; exit }'
}
[ -n "$env" ] || env=$(top_value default "$dir/environment.local.yaml")
[ -n "$env" ] || env=$(top_value default "$main")
[ -n "$env" ] || { echo "실행 오류: 환경을 정할 수 없다 ($main에 default가 없다)"; exit 1; }

if [ -z "$roles" ]; then
  # login.enabled가 false면 계정이 필요 없다
  if tr -d '\r' < "$main" | awk '/^[^ \t#]/ { on = ($0 ~ /^login:/) } on && /^[ \t]+enabled:[ \t]*false/ { f = 1 } END { exit !f }'; then
    echo "계정 필요 없음"; exit 0
  fi
  roles=$(tr -d '\r' < "$main" | awk '
    /^[^ \t#]/ { on = ($0 ~ /^accounts:/); next }
    on && /^[ \t]+[^ \t#][^:]*:/ {
      match($0, /^[ \t]+/); if (!w) w = RLENGTH
      if (RLENGTH == w) { r = substr($0, w + 1); sub(/:.*/, "", r); gsub(/["\047]/, "", r); printf "%s%s", s, r; s = "," }
    }')
fi
[ -n "$roles" ] || { echo "계정 필요 없음"; exit 0; }

# accounts.yaml: <환경> → <역할> → id·password. 채워진 키만 `역할.키`로 낸다
filled=""
[ -f "$acc" ] && filled=$(tr -d '\r' < "$acc" | awk -v env="$env" '
  function key(s) { sub(/^[ \t]+/, "", s); sub(/:.*/, "", s); gsub(/["\047]/, "", s); return s }
  function val(s) { sub(/^[^:]*:/, "", s); sub(/^[ \t]+/, "", s); if (s ~ /^#/) s = ""; sub(/[ \t]+#.*/, "", s); gsub(/^["\047]|["\047]$/, "", s); sub(/[ \t]+$/, "", s); return s }
  /^[ \t]*(#|$)/ { next }
  /^[^ \t]/ { on = (key($0) == env); w = 0; role = ""; next }
  on {
    match($0, /^[ \t]+/); d = RLENGTH
    if (!w) w = d
    if (d == w) { role = key($0); next }
    k = key($0); v = val($0)
    if ((k == "id" || k == "password") && v != "" && v !~ /^<.*>["\047]?$/ && v != "null" && v != "~") print role "." k
  }')
missing=$(echo "$roles" | tr ',' '\n' | while read -r r; do
  [ -n "$r" ] || continue
  for k in id password; do printf '%s\n' "$filled" | grep -qxF -- "$r.$k" || echo "$r.$k"; done
done | paste -sd, - | sed 's/,/, /g')
if [ -n "$missing" ]; then echo "계정 값 없음 ($env): $missing"; exit 3; fi
echo "계정 준비됨 ($env: $(echo "$roles" | sed 's/, */, /g'))"
