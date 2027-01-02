#!/usr/bin/env bash
# auto-run.sh — workflow-auto의 드라이버. workflow 커맨드를 단계마다 새 `claude -p` 세션으로 실행하고,
# 각 단계 완료 보고의 마지막 `다음: `<커맨드>`` 줄로 다음 단계를 정해 끝까지(또는 멈출 때까지) 잇는다.
#
# 사용: bash auto-run.sh [--budget USD] [--max-steps N] [--fix-rounds N] [--plugin-dir DIR] <첫 프롬프트>
#   첫 프롬프트: `/workflow:workflow-plan …`(새 작업) 또는 `/workflow:workflow-status @<계획서>`(재개) 등 체인 커맨드
#   --budget      누적 비용(USD)이 이 값 이상이면 다음 단계를 시작하지 않는다. 기본 100
#   --max-steps   실행할 단계 수 한도. 기본 12
#   --fix-rounds  usecase-do → do(코드 쪽 실패 수정) 전환을 허용하는 횟수. 기본 2 (수정 지시가 붙은 do만 센다)
#   --plugin-dir  자식 세션에 이 플러그인 디렉토리를 넘기고, 설치본 `workflow@workflow-tools`는 끈다
#
# 단계마다: claude -p --permission-mode acceptEdits --allowedTools "…" --disallowedTools AskUserQuestion --append-system-prompt "WORKFLOW_AUTO=recommend …"
#   --output-format stream-json --verbose <프롬프트>  (env WORKFLOW_AUTO=recommend, WORKFLOW_NOTIFY=off, MSYS_NO_PATHCONV=1)
#   커맨드는 시스템 프롬프트의 `WORKFLOW_AUTO=recommend` 줄을 보고 질문을 추천안으로 정한다. (references/auto-mode.md)
# 결과 줄(`"type":"result"`)에서 읽는 것: 결과 글의 마지막 줄(빈 줄 제외)인 `다음: `/workflow:…``, `자동 진행 멈춤: <사유>` 줄,
#   `total_cost_usd`, `is_error`. (jq·node 없이 grep/sed/awk로 읽는다)
#
# 멈춤 조건 (종료 코드 3, summary.txt에 사유):
#   결과 줄 없음·is_error / 단계 최대 시간 초과(앞선 결과 줄이 있어도) / `자동 진행 멈춤:` 줄 / 다음 줄이 마지막 줄이 아님
#   / 다음 줄이 없는데 계획서 작업상태가 `완료`가 아님(계획서 경로를 모름 포함) / 다음 단계가 다른 계획서를 가리킴
#   / 체인 밖 커맨드 / 직전과 같은 프롬프트 / usecase-do → do 전환이 --fix-rounds 초과 / --max-steps 도달
#   / 누적 비용 ≥ --budget / 단계 비용을 읽지 못함(한도를 지킬 수 없음)
#   다음 줄이 없고 계획서(처음 나온 `@ai-work/plans/…`. workflow-plan의 입력에 든 것은 참고 문서라 빼고, usecase 계획서면 그 원본)가 `완료`면 완료(0).
# 환경 변수: WORKFLOW_AUTO_WAIT_S(결과 줄 뒤 출력 없이 세션이 끝나기를 기다리는 초, 기본 60. 넘으면 끝내고 마지막 결과 줄을 쓴다.
#           결과 줄 뒤에도 출력이 이어지면 백그라운드 agent를 기다려 다음 턴이 이어지는 것이므로 다시 센다)
#           WORKFLOW_AUTO_STEP_MAX_S(단계 최대 초, 기본 7200)
#           WORKFLOW_AUTO_POLL_S(세션이 끝났는지 보는 간격 초, 기본 1. 시험에서 줄인다)
# 로그: ${TMPDIR:-/tmp}/workflow-auto/<저장소 이름>-<YYMMDD_HHMMSS>/ (step-N.jsonl·step-N.err·step-N.txt, summary.txt)
#   저장소 안에 두면 각 커맨드가 미커밋 변경으로 잡으므로 밖에 둔다. 첫 출력 줄이 `로그: <경로>`다.
#   도구 인자(테스트 계정 값 등)가 그대로 남으므로 폴더는 본인만 읽을 수 있게(700) 만든다.
# 잠금: $(git rev-parse --absolute-git-dir)/workflow-auto.lock (PID). 살아 있는 PID면 실행하지 않고, 죽은 PID면 이어받는다.
# INT·TERM·HUP: 자식 claude(와 하위 프로세스)를 끝내고 진행 중이던 단계를 요약에 남긴 뒤 잠금을 지우고 끝낸다.
# 종료 코드: 0 완료 / 3 멈춤 / 1 실행 오류(claude 없음, git 저장소 밖, 이미 실행 중, 신호) / 2 인자 오류
# macOS bash 3.2·BSD 도구에서도 돈다. (README `공통 파일`의 스크립트 규칙)

set -u
export MSYS_NO_PATHCONV=1
export WORKFLOW_AUTO=recommend
# 자식 세션은 비대화형이라 원래 알리지 않지만 이 플러그인의 알림 hook을 확실히 끈다
export WORKFLOW_NOTIFY=off

usage() {
  echo "사용: bash auto-run.sh [--budget USD] [--max-steps N] [--fix-rounds N] [--plugin-dir DIR] <첫 프롬프트>" >&2
  exit 2
}

budget=100; max_steps=12; fix_rounds=2; plugin_dir=""; first=""
while [ $# -gt 0 ]; do
  case "$1" in
    --budget) [ $# -ge 2 ] || usage; budget=$2; shift 2 ;;
    --max-steps) [ $# -ge 2 ] || usage; max_steps=$2; shift 2 ;;
    --fix-rounds) [ $# -ge 2 ] || usage; fix_rounds=$2; shift 2 ;;
    --plugin-dir) [ $# -ge 2 ] || usage; plugin_dir=$2; shift 2 ;;
    --) shift; first="$*"; break ;;
    --*) echo "모르는 옵션: $1" >&2; usage ;;
    *) first="$*"; break ;;
  esac
done
[ -n "$first" ] || usage
case $budget in ''|.*|*.|*[!0-9.]*|*.*.*) echo "--budget은 숫자여야 한다: $budget" >&2; usage ;; esac
case $max_steps in ''|0*|*[!0-9]*) echo "--max-steps는 1 이상의 정수여야 한다: $max_steps" >&2; usage ;; esac
case $fix_rounds in ''|*[!0-9]*) echo "--fix-rounds는 0 이상의 정수여야 한다: $fix_rounds" >&2; usage ;; esac
wait_s=${WORKFLOW_AUTO_WAIT_S:-60}
step_max_s=${WORKFLOW_AUTO_STEP_MAX_S:-7200}
poll_s=${WORKFLOW_AUTO_POLL_S:-1}

# 체인 커맨드: 이 목록 밖의 커맨드로 이어지면 멈춘다
chain_cmd() {
  case "$1" in
    /workflow:workflow-plan|/workflow:workflow-plan-review|/workflow:workflow-do|/workflow:workflow-usecase-plan|/workflow:workflow-usecase-do|/workflow:workflow-status) return 0 ;;
  esac
  return 1
}
first_cmd=${first%% *}
chain_cmd "$first_cmd" || { echo "첫 프롬프트는 workflow 체인 커맨드여야 한다(plan·plan-review·do·usecase-plan·usecase-do·status): $first" >&2; usage; }

command -v claude > /dev/null 2>&1 || { echo "실행 오류: claude 명령이 없다" >&2; exit 1; }
top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "실행 오류: git 저장소 안에서 실행해야 한다" >&2; exit 1; }
gitdir=$(git rev-parse --absolute-git-dir 2>/dev/null) || { echo "실행 오류: git 디렉토리를 찾지 못했다" >&2; exit 1; }
# 스크립트 디렉토리는 cd 전에 구한다 (상대 경로로 실행했을 때)
here=$(cd "$(dirname "$0")" && pwd)
progress_sh="$here/plan-progress.sh"
cd "$top" || exit 1

# 화면에 알리는 경로: Git Bash면 Read 도구가 여는 Windows 형식(C:/…)으로 바꾼다
showpath() { if command -v cygpath > /dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }

# 잠금: noclobber로 원자적으로 만든다. 있으면 그 PID가 살아 있고 이 드라이버인지 본다
# (/proc/<PID>/cmdline을 읽을 수 있으면 auto-run.sh인지까지 확인해 재사용된 PID를 가린다. macOS는 PID만 본다)
lock="$gitdir/workflow-auto.lock"
lock_alive() {
  [ -n "$1" ] && kill -0 "$1" 2> /dev/null || return 1
  [ -r "/proc/$1/cmdline" ] || return 0
  tr '\0' ' ' < "/proc/$1/cmdline" | grep -q 'auto-run\.sh'
}
take_lock() { ( set -C; echo $$ > "$lock" ) 2> /dev/null; }
if ! take_lock; then
  old=$(tr -dc '0-9' < "$lock" 2> /dev/null)
  if lock_alive "$old"; then
    echo "실행 오류: 이 저장소에서 workflow-auto가 이미 실행 중이다 (PID $old, 잠금 $lock)" >&2
    exit 1
  fi
  echo "죽은 잠금을 이어받는다 (PID ${old:-없음})"
  # 이어받기는 한 번에 하나만 한다. 같은 죽은 잠금을 본 다른 실행이 먼저 만든 새 잠금을 지우지 않도록, 표시를 잡은 뒤 PID를 다시 읽는다
  taking="$lock.taking"
  [ -n "$(find "$taking" -prune -mmin +1 2> /dev/null)" ] && rmdir "$taking" 2> /dev/null
  got=0
  if mkdir "$taking" 2> /dev/null; then
    if [ "$(tr -dc '0-9' < "$lock" 2> /dev/null)" = "$old" ]; then rm -f "$lock"; take_lock && got=1; fi
    rmdir "$taking"
  fi
  [ "$got" = 1 ] || { echo "실행 오류: 잠금을 잡지 못했다 (동시에 시작한 다른 실행): $lock" >&2; exit 1; }
fi
# 자기 잠금만 지운다
drop_lock() { [ "$(cat "$lock" 2> /dev/null)" = "$$" ] && rm -f "$lock"; }

# 로그 디렉토리
repo=$(basename "$top")
stamp=$(date '+%y%m%d_%H%M%S')
logdir="${TMPDIR:-/tmp}/workflow-auto/$repo-$stamp"
n=2; while [ -e "$logdir" ]; do logdir="${TMPDIR:-/tmp}/workflow-auto/$repo-$stamp-$n"; n=$((n+1)); done
# umask를 바꾸면 자식 claude가 만드는 소스 파일의 권한까지 바뀌므로 하위 셸에서만 바꾼다
# (mkdir -m은 권한을 지정할 수 없는 파일 시스템(Windows Git Bash 등)에서 폴더를 만들고도 실패로 끝날 수 있어 쓰지 않는다)
mkdir -p "${logdir%/*}" && ( umask 077; mkdir "$logdir" ) || { drop_lock; echo "실행 오류: 로그 디렉토리를 만들지 못했다: $logdir" >&2; exit 1; }
rows="$logdir/rows.txt"; : > "$rows"
started=$(date '+%Y-%m-%d %H:%M:%S')
echo "로그: $(showpath "$logdir")"

cost=0; cost_unknown=0; step=0; plan=""; child=""; t0=$SECONDS

# 프로세스 트리를 손자까지 끝낸다 (macOS·Linux. 자식부터 거슬러 올라온다)
kill_tree() {
  local c
  for c in $(pgrep -P "$1" 2> /dev/null); do kill_tree "$c"; done
  kill "$1" 2> /dev/null
}

# 자식 claude(와 그 하위 프로세스)를 끝낸다. Windows는 taskkill로 프로세스 트리를 끝낸다
kill_child() {
  [ -n "$child" ] || return 0
  if kill -0 "$child" 2> /dev/null; then
    if [ -r "/proc/$child/winpid" ] && command -v taskkill > /dev/null 2>&1; then
      taskkill /PID "$(cat "/proc/$child/winpid")" /T /F > /dev/null 2>&1
    fi
    kill_tree "$child"
  fi
  wait "$child" 2> /dev/null
  child=""
}

finish() {
  # $1 종료 코드, $2 종료 줄
  {
    echo "workflow-auto 요약"
    echo "저장소: $top"
    echo "시작: $started"
    echo "끝: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "첫 프롬프트: $first"
    echo "옵션: --budget $budget --max-steps $max_steps --fix-rounds $fix_rounds${plugin_dir:+ --plugin-dir $plugin_dir}"
    echo
    echo "| 단계 | 프롬프트 | 결과 | 시간(초) | 비용(USD) | 세션 |"
    echo "|---|---|---|---|---|---|"
    cat "$rows"
    echo
    if [ "$cost_unknown" = 0 ]; then echo "비용 합계: $(fmt2 "$cost")"
    else echo "비용 합계: $(fmt2 "$cost") 이상 (비용을 읽지 못한 단계 ${cost_unknown}개)"; fi
    echo "계획서: ${plan:-없음}"
    echo "종료: $2"
    echo "로그: $logdir"
  } > "$logdir/summary.txt"
  drop_lock
  echo "종료: $2"
  echo "요약: $(showpath "$logdir/summary.txt")"
  exit "$1"
}

on_signal() {
  trap '' INT TERM HUP
  if [ -n "$child" ]; then
    kill_child
    secs=$((SECONDS - t0)); c2="-"; sid="-"
    add_row "신호로 중단 ($1)"
  fi
  finish 1 "멈춤 — 신호로 중단 ($1)"
}
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM
# 세션·터미널이 닫힐 때(HUP)도 자식을 끝내고 잠금을 지운다
trap 'on_signal HUP' HUP

# stream-json의 마지막 결과 줄에서 result 문자열을 꺼내 JSON 이스케이프를 푼다
result_text() {
  LC_ALL=C awk '
    {
      i = index($0, "\"result\":\"")
      if (!i) next
      s = substr($0, i + 10); out = ""; L = length(s)
      for (j = 1; j <= L; j++) {
        c = substr(s, j, 1)
        if (c == "\\") {
          j++; e = substr(s, j, 1)
          if (e == "n") out = out "\n"
          else if (e == "t") out = out "\t"
          else if (e == "r") out = out ""
          else if (e == "u") { out = out "\\u" substr(s, j + 1, 4); j += 4 }
          else out = out e
        } else if (c == "\"") break
        else out = out c
      }
      print out
    }' "$1"
}

plan_done() {
  # $1 계획서 경로. 작업상태가 `완료`면 0
  [ -n "$1" ] && [ -f "$1" ] || return 1
  bash "$progress_sh" "$1" 2> /dev/null | LC_ALL=C grep -q '작업상태 완료$'
}

fmt2() { awk -v c="$1" 'BEGIN { printf "%.2f", c }'; }

plan_of() {
  # $1 프롬프트가 가리키는 계획서 경로를 출력한다. 모르면 빈 출력
  local p=$1 u
  case $p in
    /workflow:workflow-plan\ *) ;;   # 입력에 든 계획서는 참고 문서다. 만들 계획서는 다음 줄에 나온다
    *@ai-work/plans/*) p=${p#*@ai-work/plans/}; echo "ai-work/plans/${p%% *}" ;;
    *@ai-work/usecases/*)
      p=${p#*@ai-work/usecases/}; u="ai-work/usecases/${p%% *}"
      [ -f "$u" ] && LC_ALL=C sed -n 's/^| *원본 작업계획서 *| *`*\(ai-work\/plans\/[^`| ]*\).*/\1/p' "$u" | head -n 1 ;;
  esac
}

add_row() {
  # $1 결과. 시간·비용·세션은 이 단계의 secs·c2·sid
  local p=$prompt
  [ ${#p} -gt 120 ] && p="${p:0:117}..."
  echo "| $step | $p | $1 | $secs | $c2 | $sid |" >> "$rows"
}

allowed="Bash PowerShell Read Write Edit Glob Grep Skill Agent TodoWrite mcp__plugin_playwright_playwright"
sysline="WORKFLOW_AUTO=recommend
This session is one unattended step of workflow-auto. AskUserQuestion is not available: follow references/auto-mode.md of the workflow plugin (decide by the recommended option, or stop with a \`자동 진행 멈춤:\` line). Never push."
extra=()
# --plugin-dir를 주면 설치본은 끈다. 설치한 marketplace 이름이 달라도 끄도록 사용자·프로젝트 설정의 `workflow@…` 키를 모두 모은다
plugin_keys() {
  { echo '"workflow@workflow-tools"'
    grep -oh '"workflow@[^"]*"' "$HOME/.claude/settings.json" .claude/settings.json .claude/settings.local.json 2> /dev/null
  } | sort -u | sed 's/$/:false/' | paste -sd, -
}
[ -n "$plugin_dir" ] && extra=(--plugin-dir "$plugin_dir" --settings "{\"enabledPlugins\":{$(plugin_keys)}}")

prompt=$first; fixes=0
while :; do
  step=$((step+1))
  [ -n "$plan" ] || plan=$(plan_of "$prompt")
  cmd=${prompt%% *}
  base="$logdir/step-$step"
  echo "[$step] 시작: $prompt"
  t0=$SECONDS
  claude -p ${extra[@]+"${extra[@]}"} --permission-mode acceptEdits --allowedTools "$allowed" --disallowedTools AskUserQuestion \
    --append-system-prompt "$sysline" --output-format stream-json --verbose "$prompt" \
    > "$base.jsonl" 2> "$base.err" < /dev/null &
  child=$!
  seen=0; why=""; size=0; timed_out=0
  while kill -0 "$child" 2> /dev/null; do
    # 결과 줄 뒤에도 출력이 이어지면(백그라운드 agent를 기다리다 다음 턴이 이어지는 경우) 기다림을 다시 센다
    now=$(wc -c 2> /dev/null < "$base.jsonl" | tr -d ' ')
    if [ "$seen" != 0 ] && [ "${now:-0}" != "$size" ]; then seen=$SECONDS; fi
    size=${now:-0}
    if [ "$seen" = 0 ] && grep -q '"type":"result"' "$base.jsonl" 2> /dev/null; then seen=$SECONDS; fi
    if [ "$seen" != 0 ] && [ $((SECONDS - seen)) -ge "$wait_s" ]; then
      echo "[$step] 결과 뒤 ${wait_s}초 안에 끝나지 않아 세션을 끝낸다"
      kill_child; break
    fi
    if [ $((SECONDS - t0)) -ge "$step_max_s" ]; then
      echo "[$step] 단계 최대 시간 ${step_max_s}초를 넘겨 세션을 끝낸다"
      timed_out=1; why="결과 없음 (단계 최대 시간 ${step_max_s}초 초과)"; kill_child; break
    fi
    sleep "$poll_s"
  done
  rc=0
  if [ -n "$child" ]; then wait "$child"; rc=$?; child=""; fi
  secs=$((SECONDS - t0)); c2="-"; sid="-"

  grep '"type":"result"' "$base.jsonl" 2> /dev/null | tail -n 1 > "$base.result"
  if [ ! -s "$base.result" ]; then
    why=${why:-"결과 없음 (claude 종료 코드 $rc)"}
    add_row "$why"
    finish 3 "멈춤 — $why"
  fi
  c=$(sed -n 's/.*"total_cost_usd":\([0-9.eE+-]*\).*/\1/p' "$base.result")
  no_cost=0; [ -n "$c" ] || { c=0; no_cost=1; cost_unknown=$((cost_unknown+1)); }
  cost=$(awk -v a="$cost" -v b="$c" 'BEGIN { printf "%.6f", a + b }')
  c2=$(fmt2 "$c"); [ "$no_cost" = 0 ] || c2="-"
  sid=$(sed -n 's/.*"session_id":"\([^"]*\)".*/\1/p' "$base.result")
  sid=${sid:--}
  result_text "$base.result" | tr -d '\r' > "$base.txt"

  if grep -q '"is_error":true' "$base.result"; then
    add_row "오류 (is_error)"
    finish 3 "멈춤 — 단계 오류 (is_error, 단계 $step)"
  fi
  # LC_ALL=C: grep 3.6은 UTF-8 로캘에서 `.`이 퐀~힣(U+D400~U+D7A3. 하·한·해·화·확 등)과 맞지 않아 줄을 놓친다
  stop=$(LC_ALL=C grep '^자동 진행 멈춤: ' "$base.txt" | tail -n 1)
  next=$(LC_ALL=C awk 'NF { l = $0 } END { print l }' "$base.txt" | LC_ALL=C sed -n 's/^다음: `\(\/workflow:.*\)`[[:space:]]*$/\1/p')
  # 다음 단계가 가리키는 계획서. 처음 나온 계획서를 끝까지 지킨다
  next_plan=$(plan_of "$next")
  [ -n "$plan" ] || plan=$next_plan
  if [ "$timed_out" = 1 ]; then
    # 앞선 결과 줄은 끝나지 않은 단계의 중간 결과다. 이어 가지 않는다
    add_row "단계 최대 시간 ${step_max_s}초 초과"
    finish 3 "멈춤 — 단계 최대 시간 ${step_max_s}초 초과 (단계 ${step}가 끝나지 않음)"
  fi
  if [ -n "$stop" ]; then
    add_row "$stop"
    finish 3 "멈춤 — ${stop#자동 진행 멈춤: }"
  fi
  if [ -z "$next" ] && LC_ALL=C grep -q '^다음: `/workflow:' "$base.txt"; then
    # 본문의 예시인지 마지막 줄 규칙을 어긴 것인지 알 수 없다. 실행하지도 완료로 보지도 않는다
    add_row "다음 줄이 마지막 줄이 아님"
    finish 3 "멈춤 — 다음 줄이 마지막 줄이 아님 (단계 $step 결과를 확인)"
  fi
  if [ -z "$next" ]; then
    plan_done "$plan" && { add_row "다음 줄 없음 (계획서 완료)"; finish 0 "완료"; }
    add_row "다음 줄 없음"
    [ -n "$plan" ] && finish 3 "멈춤 — 다음 줄 없음 (계획서가 완료가 아님: $plan)"
    finish 3 "멈춤 — 다음 줄 없음 (계획서 경로를 모름)"
  fi
  add_row "다음: $next"
  cost_note="\$$c2"; [ "$no_cost" = 0 ] || cost_note="비용 모름"
  echo "[$step] 끝 (${secs}초, $cost_note) → $next"

  next_cmd=${next%% *}
  # 로드맵 업무 계획서는 끝나면 workflow-roadmap을 가리킨다. 계획서가 완료면 완료로 끝낸다
  [ "$next_cmd" = /workflow:workflow-roadmap ] && plan_done "$plan" && finish 0 "완료 (로드맵 업무 — 다음: $next)"
  chain_cmd "$next_cmd" || finish 3 "멈춤 — 체인 밖 커맨드: $next"
  [ -n "$next_plan" ] && [ "$next_plan" != "$plan" ] && finish 3 "멈춤 — 다른 계획서를 가리킴 (진행 중: $plan, 다음: $next)"
  [ "$next" = "$prompt" ] && finish 3 "멈춤 — 진행 없음 (같은 프롬프트: $next)"
  # `workflow-do @<계획서> <수정 지시>`만 실패 수정이다. 지시가 없으면 남은 항목·기준을 하러 가는 정상 인계다
  args=${next#* }
  if [ "$cmd" = /workflow:workflow-usecase-do ] && [ "$next_cmd" = /workflow:workflow-do ] && [ "${args%% *}" != "$args" ]; then
    fixes=$((fixes+1))
    [ "$fixes" -gt "$fix_rounds" ] && finish 3 "멈춤 — 수정 ${fix_rounds}회 초과 (usecase 실패 수정 ${fixes}번째: $next)"
  fi
  [ "$step" -ge "$max_steps" ] && finish 3 "멈춤 — 단계 수 한도 ${max_steps} (다음: $next)"
  [ "$cost_unknown" = 0 ] || finish 3 "멈춤 — 단계 비용을 읽지 못해 비용 한도를 지킬 수 없음 (단계 $step: $logdir/step-$step.result, 다음: $next)"
  awk -v a="$cost" -v b="$budget" 'BEGIN { exit !(a >= b) }' && finish 3 "멈춤 — 비용 한도 \$$budget (누적 \$$(fmt2 "$cost"), 다음: $next)"

  prompt=$next
done
