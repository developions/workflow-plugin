#!/usr/bin/env bash
# Codex CLI로 작업계획서를 읽기 전용 교차 리뷰한다. (workflow-plan-review가 부른다)
# 사용: run.sh <저장소 루트> <계획서 경로(저장소 기준)>
# 출력은 한 줄뿐이다. Codex의 원래 출력(읽은 파일 내용이 섞인다)은 임시 폴더의 로그로만 보내고,
# 끝나면 로그를 지운다. (실패해도 사유 한 줄만 출력하고 임시 폴더를 지운다)
#   OK <결과 JSON 경로> <지적 수> <초> <제공자/모델>  — 결과 JSON이 든 임시 폴더는 읽은 쪽이 지운다
#   SKIP <사유>
#   FAIL <초> <사유>
# 종료 코드: 0 성공 / 10 codex 명령 없음 / 11 프로젝트 설정으로 꺼짐 / 12 시간 초과 / 13 응답 형식 오류
#            / 1 그 밖 실패(인증·사용량·설정·고정 모델 사용 불가 등)
# 환경 변수: WORKFLOW_CODEX(off면 보내지 않는다. 프로젝트 .claude/settings.json의 env에 둔다),
#            WORKFLOW_CODEX_MODEL(없으면 gpt-6.2-astra이고, 계정에서 못 쓰면 Codex 기본 모델로 한 번 다시 한다.
#              값을 지정하면 그 모델로 고정하고 다른 모델로 바꿔 다시 하지 않는다. 빈 값이면 Codex 설정의 기본 모델),
#            WORKFLOW_CODEX_EFFORT(기본 high), WORKFLOW_CODEX_TIMEOUT(초, 기본 480)
#            WORKFLOW_CODEX_TIMER(시험용. builtin이면 bash 타이머, timeout이면 timeout 명령을 쓴다. tools/codex-test가 쓴다)
set -u

here=$(cd "$(dirname "$0")" && pwd)
plugin=$(cd "$here/../.." && pwd)
repo=${1:-}
plan=${2:-}
if [ -z "$repo" ] || [ -z "$plan" ]; then
  echo "FAIL 0 인자 부족 (사용: run.sh <저장소 루트> <계획서 경로>)"
  exit 1
fi
if [ "${WORKFLOW_CODEX:-}" = off ]; then
  echo "SKIP 프로젝트 설정으로 꺼짐 (WORKFLOW_CODEX=off)"
  exit 11
fi
if ! command -v codex >/dev/null 2>&1; then
  echo "SKIP codex 명령 없음"
  exit 10
fi

# Windows(Git Bash)에서는 Codex에 넘기는 경로를 C:/... 형식으로 바꾼다.
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

model=${WORKFLOW_CODEX_MODEL-gpt-6.2-astra}
# 프로젝트가 모델을 지정했으면(빈 값이 아닌 WORKFLOW_CODEX_MODEL) 그 모델로 고정한다.
pinned=; [ -n "${WORKFLOW_CODEX_MODEL:-}" ] && pinned=1
effort=${WORKFLOW_CODEX_EFFORT:-high}
limit=${WORKFLOW_CODEX_TIMEOUT:-480}

work=$(mktemp -d "${TMPDIR:-/tmp}/workflow-codex.XXXXXX") || { echo "FAIL 0 임시 폴더를 만들 수 없음"; exit 1; }
out="$work/findings.json"
log="$work/codex.log"
prompt="$work/prompt.md"

# 로그에는 읽은 파일 내용이 섞이므로, 성공해서 결과를 넘길 때만 빼고 어떻게 끝나도 임시 폴더를 지운다.
# 신호를 받으면 codex부터 끝낸다. (bash는 앞에서 도는 명령이 끝나야 trap을 돌리므로 codex는 뒤에서 돌리고 wait로 기다린다)
child=""
exec 3>&1   # 신호는 codex 출력을 로그로 돌린 함수 안에서 받으므로, 결과 줄을 낼 원래 표준 출력을 따로 둔다
on_signal() {
  trap '' INT TERM HUP
  if [ -n "$child" ]; then stop_tree "$child" 3; fi
  echo "FAIL 0 중단됨 ($1)" >&3
  exit 1
}
# 갓 띄운 뒤 작업(감시 셸 등)이 바로 신호로 끝나면 그 자식도 이 EXIT trap을 물려받아 실행할 수 있다. 자식이 지우지 않게 자기 PID를 확인한다
# ($$는 자식에서도 부모 PID이고 bash 3.2에는 BASHPID가 없어, 하위 sh의 PPID로 지금 셸의 PID를 얻는다)
cleanup() { [ "$(exec sh -c 'echo $PPID')" = "$$" ] && rm -rf "$work"; }
trap cleanup EXIT
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM
trap 'on_signal HUP' HUP

tpl=$(cat "$here/prompts/plan-review.md")
tpl=${tpl//'{{REPO}}'/$(native "$repo")}
tpl=${tpl//'{{PLAN}}'/$plan}
tpl=${tpl//'{{PLUGIN}}'/$(native "$plugin")}
printf '%s\n' "$tpl" > "$prompt"

# 시간 제한: pgrep이 있으면(Linux·macOS) 자손까지 끝낼 수 있는 bash 타이머를 쓴다. timeout은 TERM에 부모만 끝나면 자손을 남긴다.
# pgrep이 없으면(Git Bash) timeout → gtimeout → bash 타이머.
if [ "${WORKFLOW_CODEX_TIMER:-}" = builtin ]; then timer=builtin
elif [ "${WORKFLOW_CODEX_TIMER:-}" != timeout ] && command -v pgrep >/dev/null 2>&1; then timer=builtin
elif command -v timeout >/dev/null 2>&1; then timer=timeout
elif command -v gtimeout >/dev/null 2>&1; then timer=gtimeout
else timer=builtin
fi

# 프로세스와 그 자손의 PID. (npm으로 설치한 codex는 node가 실제 실행 파일을 띄운다. pgrep이 없으면 그 프로세스만)
tree_of() {
  local c
  for c in $(pgrep -P "$1" 2>/dev/null); do tree_of "$c"; done
  echo "$1"
}
# stop_tree <PID> <초>: 자손까지 TERM을 보내고, <초>가 지나도 남은 것은 KILL로 끝낸다.
# 부모가 먼저 끝나면 자손을 찾을 수 없으므로 목록은 TERM 전에 만든다.
stop_tree() {
  local pids p i=0 left
  pids=$(tree_of "$1")
  for p in $pids; do kill -TERM "$p" 2>/dev/null; done
  while :; do
    left=""
    for p in $pids; do kill -0 "$p" 2>/dev/null && left="$left $p"; done
    [ -n "$left" ] || return 0
    [ "$i" -ge "$2" ] && break
    sleep 1; i=$((i + 1))
  done
  for p in $left; do kill -KILL "$p" 2>/dev/null; done
}

# bash 타이머: $limit초가 지나면 stop_tree로 끝내고 124로 끝낸다. (timeout과 같은 값)
# 백그라운드 명령의 표준 입력은 /dev/null이 되므로 `0<&0`으로 받은 입력(프롬프트)을 그대로 넘긴다.
with_limit() {
  local flag="$work/timed-out" w rc
  rm -f "$flag"
  "$@" 0<&0 3>&- &
  child=$!
  (
    i=0
    while kill -0 "$child" 2>/dev/null; do
      if [ "$i" -ge "$limit" ]; then
        : > "$flag"
        stop_tree "$child" 5
        exit 0
      fi
      sleep 1; i=$((i + 1))
    done
  ) 3>&- &
  w=$!
  wait "$child"; rc=$?
  [ -e "$flag" ] || kill "$w" 2>/dev/null   # 시간 안에 끝났으면 감시도 바로 끝낸다. (끝내는 중이면 남은 자손까지 끝낼 때까지 기다린다)
  wait "$w" 2>/dev/null
  child=""
  if [ -e "$flag" ]; then rm -f "$flag"; return 124; fi
  return "$rc"
}
# timeout·gtimeout: TERM 뒤 5초가 지나도 끝나지 않으면 KILL. 그때의 종료 코드 137도 시간 초과(124)로 본다.
with_timeout() {
  local rc t0=$SECONDS
  "$timer" -k 5 "$limit" "$@" 0<&0 3>&- &
  child=$!
  wait "$child"; rc=$?
  # timeout은 자기 PID를 번호로 하는 프로세스 그룹에서 돈다. 부모만 끝나고 남은 자손을 그룹으로 끝낸다
  # (KILL을 그룹 전체에 보내는지는 timeout 구현마다 다르다. 남은 것이 없으면 아무 일도 하지 않는다)
  case $rc in 124|137) kill -KILL -- "-$child" 2>/dev/null ;; esac
  child=""
  if [ "$rc" -eq 137 ] && [ $((SECONDS - t0)) -ge "$limit" ]; then rc=124; fi
  return "$rc"
}

run_codex() {
  rm -f "$out"
  local cmd
  cmd=(codex exec -C "$(native "$repo")" -s read-only --skip-git-repo-check --ephemeral \
    -c model_reasoning_effort="$effort" "$@" \
    --output-schema "$(native "$here/findings.schema.json")" -o "$(native "$out")" -)
  if [ "$timer" = builtin ]; then
    with_limit "${cmd[@]}" < "$prompt" >> "$log" 2>&1
  else
    with_timeout "${cmd[@]}" < "$prompt" >> "$log" 2>&1
  fi
}

start=$(date +%s)
if [ -n "$model" ]; then
  run_codex -m "$model"; rc=$?
  # 기본 모델을 이 계정에서 쓸 수 없으면 Codex 설정의 기본 모델로 한 번만 다시 한다. (고정 모델이면 하지 않는다)
  if [ -z "$pinned" ] && [ $rc -ne 0 ] && [ $rc -ne 124 ] && grep -qiE "model is not supported|model .*not found|unknown model|does not exist" "$log"; then
    echo "--- $model 사용 불가, 기본 모델로 다시 실행 ---" >> "$log"
    run_codex; rc=$?
  fi
else
  run_codex; rc=$?
fi
sec=$(( $(date +%s) - start ))

# 실패: 사유 한 줄만 출력하고 임시 폴더(로그 포함)를 지운다.
fail() { echo "FAIL $sec $2"; rm -rf "$work"; exit "$1"; }
# Codex 오류를 정해진 사유로 바꾼다. 로그에는 Codex가 읽은 파일 내용이 섞이고 그 줄도 `ERROR`로 시작할 수 있으므로,
# 로그의 문장은 그대로 내지 않는다. (사유는 계획서와 커밋에 남는다) `ERROR:` 줄은 분류에만 쓴다.
reason_of() {
  local errs kind=""
  errs=$(LC_ALL=C grep -a '^ERROR: ' "$log")
  has_err() { printf '%s\n' "$errs" | LC_ALL=C grep -qiE "$1"; }
  if has_err "usage limit"; then
    local when
    when=$(printf '%s\n' "$errs" | LC_ALL=C grep -i "usage limit" | LC_ALL=C grep -oiE "try again at ([A-Z][a-z]{2} [0-9]{1,2}(st|nd|rd|th)?, [0-9]{4} )?[0-9]{1,2}:[0-9]{2} ?[AP]M" | head -n 1)
    echo "사용량 한도${when:+ (다시 가능: ${when#*again at })}"
    return
  fi
  if has_err "401|unauthorized|not logged in|log in again|authentication"; then kind="인증 실패"
  elif has_err "model.*(not supported|not found|does not exist)|unknown model"; then kind="모델을 쓸 수 없음"
  elif has_err "429|rate limit|too many requests"; then kind="요청 한도"
  elif has_err "stream disconnected|connection|network|dns|timed out"; then kind="연결 오류"
  elif has_err "(^|[^0-9])5[0-9][0-9]([^0-9]|$)|server error|overloaded"; then kind="서버 오류"
  fi
  echo "codex 실행 실패(종료 코드 $rc${kind:+: $kind})"
}

if [ $rc -eq 124 ]; then fail 12 "시간 초과(${limit}초)"; fi
if [ $rc -ne 0 ]; then fail 1 "$(reason_of)"; fi

# 결과가 끝까지 온전한 JSON이고 findings가 지적 객체(필수 문자열 필드 5개)의 배열인지 확인하고 지적 수를 센다.
# (잘린 응답을 `지적 0건`으로 읽지 않게 한다. jq·node가 없을 수 있어 awk로 읽는다)
count_findings() {
  LC_ALL=C awk '
    function cur() { return substr(s, p, 1) }
    function ws() { while (cur() ~ /[ \t\r\n]/) p++ }
    function str(   c, b) {
      if (cur() != "\"") return 0
      b = ++p
      while (p <= n) {
        c = cur()
        if (c == "\\") { p += 2; continue }
        if (c == "\"") { sv = substr(s, b, p - b); p++; return 1 }
        p++
      }
      return 0
    }
    function val(   c) {
      c = cur()
      if (c == "\"") return str()
      if (c == "{") return obj("")
      if (c == "[") return arr("")
      if (!match(substr(s, p, 40), /^(true|false|null|-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?)/)) return 0
      p += RLENGTH; return 1
    }
    function arr(ctx,   c) {
      p++; ws()
      if (cur() == "]") { p++; return 1 }
      while (1) {
        ws()
        if (ctx == "findings") { if (cur() != "{" || !obj("item")) return 0; cnt++ }
        else if (!val()) return 0
        ws(); c = cur(); p++
        if (c == "]") return 1
        if (c != ",") return 0
      }
    }
    function obj(ctx,   k, c, need) {
      need = (ctx == "item") ? " location problem evidence severity action " : " "
      p++; ws()
      if (cur() == "}") { p++; return ctx != "item" }
      while (1) {
        ws(); if (!str()) return 0
        k = sv; ws(); if (cur() != ":") return 0
        p++; ws(); c = cur()
        if (ctx == "top" && k == "findings") { if (c != "[" || !arr("findings")) return 0; found = 1 }
        else { if (!val()) return 0; if (c == "\"") sub(" " k " ", " ", need) }
        ws(); c = cur(); p++
        if (c == "}") return need == " "
        if (c != ",") return 0
      }
    }
    { s = s $0 "\n" }
    END {
      n = length(s); p = 1; cnt = 0; ws()
      if (cur() != "{" || !obj("top") || !found) exit 1
      ws(); if (p <= n) exit 1
      print cnt
    }' "$1"
}
n=$(count_findings "$out" 2>/dev/null) || fail 13 "응답 형식 오류(빈 출력, 잘린 JSON 또는 findings 형식이 다름)"
# 실제로 쓴 제공자·모델은 Codex 출력 머리(`--------` 두 줄 사이)의 `provider:`·`model:` 줄에서 읽는다.
# (다시 실행했으면 마지막 머리. 머리 밖의 프롬프트·파일 내용은 보지 않는다)
head_val() { awk -v k="$1:" '/^--------$/{h=!h; next} h && $1==k {v=$2} END{print v}' "$log"; }
used_model=$(head_val model)
used_provider=$(head_val provider)
rm -f "$log" "$prompt"
trap - EXIT
echo "OK $(native "$out") $n $sec ${used_provider:-unknown}/${used_model:-unknown}"
exit 0
