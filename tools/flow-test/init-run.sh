#!/usr/bin/env bash
# init-fixture.sh로 만든 샘플(s7-todo-init)에서 이 저장소의 workflow 커맨드를 Bash 도구 없이 claude -p로 한 단계씩 실행한다.
# 사용: bash tools/flow-test/init-run.sh [--wait <초>] <기준 디렉토리> new "<프롬프트>"
#       bash tools/flow-test/init-run.sh [--wait <초>] <기준 디렉토리> cont "<이어서 보낼 말>"
#   new   새 세션에서 프롬프트(예: /workflow:workflow-init)를 실행한다.
#   cont  마지막 new 세션을 이어 말(예: 추천안대로 적용하고 커밋)을 보낸다.
#   --wait  결과 줄이 나온 뒤 claude가 스스로 끝나기를 기다리는 초(기본 60). 넘으면 `세션이 끝나지 않음`을 적고 멈춘다.
#           결과 줄 뒤에 출력이 더 나오면(백그라운드 agent 알림으로 이어짐) 다시 센다.
#   FLOW_PLUGIN_DIR: 시험할 플러그인 디렉토리 (기본 이 저장소의 plugins/workflow). 전후 비교에 쓴다.
#   FLOW_DISABLE_PLUGINS: 이 실행에서 끌 설치 플러그인 ID (공백으로 구분, 예: engineering@anthropic-plugin-directory). 켜고 끈 비교에 쓴다.
#   advisor 도구는 끈다. (CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1, 속도 측정 조건을 맞춤) FLOW_ADVISOR=1이면 켜 둔다.
#   요약 끝에 세션 기록(~/.claude/projects)으로 낸 시간 분석(timing.js: 모델·도구·분류별 시간, 느린 구간)을 붙인다.
#   결과 줄 없이 FLOW_MAX_S초(기본 1800)가 지나면 `결과 없이 시간 초과`를 적고 멈춘다. (권한 대기·멈춘 도구)
#   요약에는 claude 종료 코드와 stderr 크기를 적는다. (바로 실패한 실행이 정상 종료로 보이지 않게)
#   Bash 도구는 뺀다. (--allowedTools에 넣지 않고 --disallowedTools Bash) Bash 도구가 없는 Windows 세션의 동작을 보기 위해서다.
#   Playwright MCP는 허용한다. (없으면 workflow-usecase-do가 권한 거부로 멈춘다)
#   claude -p에는 AskUserQuestion이 없어 커맨드는 비대화형 규칙대로 동작한다. (질문 목록을 내고 멈추면 cont로 답한다)
#   결과: <기준 디렉토리>/out/s7-<n>.jsonl (stream-json), s7-<n>.txt (요약). 경로는 Windows 형식으로 알린다.
#   요약에는 세션 도구 목록의 Bash 유무, 진행 표시 스크립트의 첫 시도, 브랜치별 init 산출물 유무를 적는다.
# 예 (init → plan → do 첫 Phase):
#   bash tools/flow-test/init-fixture.sh C:/tmp/flow
#   bash tools/flow-test/init-run.sh C:/tmp/flow new "/workflow:workflow-init"
#   bash tools/flow-test/init-run.sh C:/tmp/flow cont "추천안대로 적용하고 커밋"
#   bash tools/flow-test/init-run.sh C:/tmp/flow new "/workflow:workflow-plan @ai-work/requirements/todo-due-date.md"
#   bash tools/flow-test/init-run.sh C:/tmp/flow cont "추천안대로"
#   bash tools/flow-test/init-run.sh C:/tmp/flow new "/workflow:workflow-do @<계획서> Phase 1"
set -uo pipefail

wait_s=60
max_s=${FLOW_MAX_S:-1800}
if [ "${1:-}" = --wait ]; then
  wait_s=${2:-}; shift 2
  [[ "$wait_s" =~ ^[0-9]+$ ]] || { echo "--wait는 0 이상의 정수다: $wait_s" >&2; exit 2; }
fi
[ $# -eq 3 ] || { echo "사용: bash $0 [--wait <초>] <기준 디렉토리> <new|cont> \"<프롬프트>\"" >&2; exit 2; }
mode=$2; prompt=$3
case "$mode" in new|cont) ;; *) echo "두 번째 인자는 new 또는 cont다: $mode" >&2; exit 2 ;; esac

# Git Bash는 "/"로 시작하는 인자를 Windows 경로로 바꾼다. "/workflow:..."가 깨지지 않게 끄고, 경로는 pwd -W로 넘긴다.
export MSYS_NO_PATHCONV=1
# 이 플러그인의 알림 hook이 시험 중 토스트를 띄우지 않게 끈다. (claude -p는 비대화형이라 원래 알리지 않지만 확실히 끈다)
export WORKFLOW_NOTIFY=off
# advisor 도구를 끈다 (속도 측정 조건). FLOW_ADVISOR=1이면 켜 둔다
[ "${FLOW_ADVISOR:-0}" = 1 ] || export CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1
winpath() { (cd "$1" && (pwd -W 2>/dev/null || pwd)); }
base=$(winpath "$1")
root=$(winpath "$(dirname "$0")/../..")
# 시험할 플러그인 디렉토리. 기본은 이 저장소의 plugins/workflow, 전후 비교 때는 FLOW_PLUGIN_DIR로 다른 사본(git archive)을 준다
plugin=${FLOW_PLUGIN_DIR:+$(winpath "$FLOW_PLUGIN_DIR")}; plugin=${plugin:-$root/plugins/workflow}
d="$base/fixtures/s7-todo-init"
# 설치본 workflow는 끄고(--plugin-dir 사본을 씀) FLOW_DISABLE_PLUGINS의 플러그인도 끈다
enabled='"workflow@workflow-tools":false'
for p in ${FLOW_DISABLE_PLUGINS:-}; do enabled="$enabled,\"$p\":false"; done
[ -f "$d/.wf-fixture" ] || { echo "샘플 없음: $d (init-fixture.sh로 먼저 만든다)" >&2; exit 1; }
out="$base/out"; mkdir -p "$out"
sidf="$out/s7.sid"
n=1; while [ -e "$out/s7-$n.jsonl" ]; do n=$((n+1)); done
name="s7-$n"

if [ "$mode" = new ]; then
  sid=$(node -e 'console.log(crypto.randomUUID())'); echo "$sid" > "$sidf"; sess=(--session-id "$sid")
else
  [ -f "$sidf" ] || { echo "이을 세션 없음: $sidf (new로 먼저 시작한다)" >&2; exit 1; }
  sess=(--resume "$(cat "$sidf")")
fi

# 세션 기록에서 이번 실행분만 시간 분석하려고 실행 전 줄 수를 남긴다
sid=$(cat "$sidf")
tr_file() { find "$HOME/.claude/projects" -maxdepth 2 -name "$sid.jsonl" 2>/dev/null | head -1; }
tf=$(tr_file); pre_lines=0; [ -n "$tf" ] && pre_lines=$(wc -l < "$tf" | tr -d ' ')

cd "$d"
t0=$SECONDS
claude -p "${sess[@]}" --plugin-dir "$plugin" \
  --settings "{\"enabledPlugins\":{$enabled}}" \
  --permission-mode acceptEdits \
  --allowedTools "PowerShell Read Write Edit Glob Grep Skill Agent TodoWrite mcp__plugin_playwright_playwright" \
  --disallowedTools Bash \
  --output-format stream-json --verbose "$prompt" > "$out/$name.jsonl" 2> "$out/$name.err" &
cp=$!
# 결과 줄 뒤에 출력이 더 나오면(백그라운드 agent 알림으로 세션이 이어짐) 기다림을 처음부터 다시 센다.
# 마지막 줄이 결과 줄이고 그 뒤로 wait_s초 동안 출력이 늘지 않을 때만 붙잡힌 것으로 본다.
stuck=0; seen=; size=
while kill -0 "$cp" 2>/dev/null; do
  cur=$(wc -c < "$out/$name.jsonl" 2>/dev/null || echo 0)
  if [ -n "$seen" ] && [ "$cur" != "$size" ]; then seen=; fi
  if [ -z "$seen" ] && tail -n 1 "$out/$name.jsonl" 2>/dev/null | grep -q '"type":"result"'; then seen=$SECONDS; size=$cur; fi
  if [ -n "$seen" ] && [ $((SECONDS - seen)) -ge "$wait_s" ]; then stuck=1; kill "$cp" 2>/dev/null; break; fi
  if [ -z "$seen" ] && [ $((SECONDS - t0)) -ge "$max_s" ]; then stuck=2; kill "$cp" 2>/dev/null; break; fi
  sleep 2
done
wait "$cp" 2>/dev/null; rc=$?

has() { git cat-file -e "$1:$2" 2>/dev/null && echo 있음 || echo 없음; }
{
  echo "단계: $name ($mode) — $prompt"
  [ -n "${FLOW_DISABLE_PLUGINS:-}" ] && echo "끈 플러그인: $FLOW_DISABLE_PLUGINS"
  node "$root/tools/flow-test/summarize.js" "$out/$name.jsonl"
  echo "---- 실행 뒤 ----"
  echo "걸린 시간: $((SECONDS - t0))초"
  case "$stuck" in
    1) echo "세션이 끝나지 않음: 결과를 낸 뒤 ${wait_s}초 안에 끝나지 않아 멈춤" ;;
    2) echo "결과 없이 시간 초과: ${max_s}초 안에 결과 줄이 나오지 않아 멈춤" ;;
    *) echo "세션 종료: 스스로 끝남" ;;
  esac
  echo "claude 종료 코드: $rc · stderr $(wc -c < "$out/$name.err" | tr -d ' ')바이트"
  echo "현재 브랜치: $(git branch --show-current)"
  for b in $(git for-each-ref --format='%(refname:short)' refs/heads); do
    echo "  $b: CLAUDE.md $(has "$b" CLAUDE.md) · .claude/rules/workflow $(has "$b" .claude/rules/workflow) · .claude/workflow-init.yaml $(has "$b" .claude/workflow-init.yaml)"
  done
  echo "미커밋 변경:"; git status --short
  echo "git log (모든 브랜치):"; git log --oneline --all --graph -12
  tf=$(tr_file)
  if [ -n "$tf" ]; then echo "---- 시간 분석 (세션 기록 ${pre_lines}줄 뒤) ----"; node "$root/tools/flow-test/timing.js" "$(cygpath -w "$tf")" "$pre_lines"; fi
} > "$out/$name.txt" 2>&1

echo "$name 끝 → $(cygpath -w "$out/$name.txt" 2>/dev/null || echo "$out/$name.txt")"
