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

run_one() {
  local s=$1 t0 rc=0
  t0=$(date +%s)
  # MSYS_NO_PATHCONV: Git Bash가 "/workflow:..." 인자를 Windows 경로로 바꾸지 않게 한다
  case "$stage" in
    apply) (cd "$fx/$s" && MSYS_NO_PATHCONV=1 claude -p --continue "추천안대로 적용하고 커밋" "${opts[@]}" < /dev/null > "$out/$s-$stage.txt" 2>&1) || rc=$? ;;
    *)     (cd "$fx/$s" && MSYS_NO_PATHCONV=1 claude -p "/workflow:workflow-init" "${opts[@]}" < /dev/null > "$out/$s-$stage.txt" 2>&1) || rc=$? ;;
  esac
  echo "$s-$stage exit=$rc $(( $(date +%s) - t0 ))초 → $out/$s-$stage.txt"
}

running=0
for s in "$@"; do
  run_one "$s" &
  running=$((running + 1))
  if [ "$running" -ge "$jobs" ]; then wait -n || true; running=$((running - 1)); fi
done
wait
