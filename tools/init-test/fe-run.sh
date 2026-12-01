#!/usr/bin/env bash
# fe-fixtures.sh로 만든 샘플에서 이 저장소의 workflow-init을 claude -p로 실행한다.
# 사용: bash tools/init-test/fe-run.sh <기준 디렉토리> <preview|apply|rerun> [샘플...]
#   preview  새 세션에서 /workflow:workflow-init (질문 도구가 없어 미리보기까지 하고 멈춘다)
#   apply    같은 샘플의 앞 세션을 이어 "추천안대로 적용하고 커밋" (preview 뒤에 실행)
#   rerun    새 세션에서 /workflow:workflow-init을 다시 실행
#   결과는 <기준 디렉토리>/out/<샘플>-<단계>.txt. 샘플을 주지 않으면 fixtures/ 아래 모두.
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

if [ $# -eq 0 ]; then
  set -- $(cd "$fx" && ls -d */ | tr -d /)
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
  (cd "$fx/$s" && claude -p "${prompt[@]}" "${opts[@]}" < /dev/null > "$log" 2>&1) || rc=$?
  echo "$s-$stage exit=$rc $((SECONDS - t0))초 → $log"
}

running=0
for s in "$@"; do
  run_one "$s" &
  running=$((running + 1))
  if [ "$running" -ge "$jobs" ]; then wait -n || true; running=$((running - 1)); fi
done
wait
