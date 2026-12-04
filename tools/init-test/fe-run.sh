#!/usr/bin/env bash
# fe-fixtures.sh로 만든 샘플에서 이 저장소의 workflow-init을 claude -p로 실행한다.
# 사용: bash tools/init-test/fe-run.sh <기준 디렉토리> <preview|apply|rerun> [샘플...]
#   preview  새 세션에서 /workflow:workflow-init (질문 도구가 없어 미리보기까지 하고 멈춘다)
#   apply    같은 샘플의 앞 세션을 이어 "추천안대로 적용하고 커밋" (preview 뒤에 실행)
#   rerun    새 세션에서 /workflow:workflow-init을 다시 실행
#   결과는 <기준 디렉토리>/out/<샘플>-<단계>.txt. 샘플을 주지 않으면 fixtures/ 아래 .wf-fixture가 있는 샘플 모두.
#   실패한 샘플이 있으면 종료 코드 1이다.
#   샘플은 동시에 FE_RUN_JOBS개(기본 4)씩 실행한다.
set -euo pipefail

[ $# -ge 2 ] || { echo "사용: bash $0 <기준 디렉토리> <preview|apply|rerun> [샘플...]" >&2; exit 2; }
base=$(cd "$1" && pwd)
stage=$2
shift 2
case "$stage" in preview|apply|rerun) ;; *) echo "단계는 preview, apply, rerun 중 하나다: $stage" >&2; exit 2 ;; esac
# Git Bash는 "/"로 시작하는 인자를 Windows 경로로 바꾼다. "/workflow:workflow-init"이 깨지지 않게 끄고,
# 대신 --plugin-dir는 pwd -W로 처음부터 Windows 경로(C:/...)를 넘긴다. (둘은 함께 있어야 한다)
export MSYS_NO_PATHCONV=1
root=$(cd "$(dirname "$0")/../.." && (pwd -W 2>/dev/null || pwd))
plugin_dir="$root/plugins/workflow"
fx="$base/fixtures"
out="$base/out"
mkdir -p "$out"
jobs=${FE_RUN_JOBS:-4}
[[ "$jobs" =~ ^[1-9][0-9]*$ ]] || { echo "FE_RUN_JOBS는 1 이상의 정수다: $jobs" >&2; exit 2; }

if [ $# -eq 0 ]; then
  # fe-fixtures.sh가 만든 샘플(.wf-fixture가 있는 디렉토리)만
  for d in "$fx"/*/; do
    [ -f "$d.wf-fixture" ] && set -- "$@" "$(basename "$d")"
  done
  [ $# -gt 0 ] || { echo "샘플 없음: $fx (fe-fixtures.sh로 먼저 만든다)" >&2; exit 1; }
fi
for s in "$@"; do
  [ -d "$fx/$s/.git" ] || { echo "샘플 없음: $fx/$s (fe-fixtures.sh로 먼저 만든다)" >&2; exit 1; }
done

opts=(--plugin-dir "$plugin_dir"
      --settings '{"enabledPlugins":{"workflow@workspace-workflow":false}}'
      --permission-mode acceptEdits
      --allowedTools "Bash PowerShell Read Write Edit Glob Grep")

case "$stage" in
  apply) prompt=(--continue "추천안대로 적용하고 커밋") ;;
  *)     prompt=("/workflow:workflow-init") ;;
esac

run_one() {
  local s=$1 rc=0 t0=$SECONDS log="$out/$1-$stage.txt"
  if [ "$stage" = apply ]; then
    # --continue는 그 디렉토리의 마지막 세션을 잇는다. 마지막 세션이 이 샘플의 preview일 때만 실행한다
    local pv="$out/$s-preview.txt" rr="$out/$s-rerun.txt"
    if [ ! "$pv" -nt "$fx/$s/.wf-fixture" ] || [ "$rr" -nt "$pv" ]; then
      echo "$s-apply 건너뜀 — 샘플을 만든 뒤의 preview가 마지막 실행이 아니다. preview부터 다시 실행한다" >&2
      return 1
    fi
  fi
  (cd "$fx/$s" && claude -p "${prompt[@]}" "${opts[@]}" < /dev/null > "$log" 2>&1) || rc=$?
  echo "$s-$stage exit=$rc $((SECONDS - t0))초 → $log"
  return "$rc"
}

running=0 fail=0
for s in "$@"; do
  run_one "$s" &
  running=$((running + 1))
  if [ "$running" -ge "$jobs" ]; then wait -n || fail=$((fail + 1)); running=$((running - 1)); fi
done
while [ "$running" -gt 0 ]; do wait -n || fail=$((fail + 1)); running=$((running - 1)); done
[ "$fail" -eq 0 ] || { echo "실패 ${fail}개 (out/의 출력 파일을 본다)" >&2; exit 1; }
