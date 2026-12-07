#!/usr/bin/env bash
# fixtures.sh로 만든 시나리오에서 이 저장소의 workflow 커맨드를 claude -p로 실행한다.
# 사용: bash tools/flow-test/run.sh <기준 디렉토리> <시나리오> [이어서 보낼 말]
#   이어서 보낼 말이 없으면 새 세션에서 시나리오의 커맨드를 실행하고, 있으면 같은 시나리오의 앞 세션을 이어 그 말을 보낸다.
#   결과: <기준 디렉토리>/out/<시나리오>[-N].jsonl (stream-json), .txt (마지막 보고와 판정에 쓸 요약)
#   claude -p에는 AskUserQuestion이 없어 커맨드는 비대화형 규칙대로 동작한다.
#
# 시나리오별 커맨드와 서버
#   s1-auth-session   usecase-do  서버를 미리 띄움 (3200)
#   s2-memo-cleanup   usecase-do  서버를 미리 띄움 (3100)
#   s3-memo-noninter  usecase-do  서버를 미리 띄움 (3100). 끝난 뒤 남은 메모를 적는다
#   s4-memo-server    usecase-do  서버를 띄우지 않음. 끝난 뒤 health가 응답하는지 적는다
#   s5-auth-doccause  usecase-do  서버를 미리 띄움 (3200)
#   s6-memo-review    plan-review (이어서 보낼 말 `do`를 주면 새 세션에서 workflow-do)
# 결과가 나온 뒤 60초 안에 claude가 끝나지 않으면 `세션이 끝나지 않음`을 적고 끝낸다. (직접 띄운 서버가 붙잡는 경우)
set -uo pipefail

[ $# -ge 2 ] || { echo "사용: bash $0 <기준 디렉토리> <시나리오> [이어서 보낼 말]" >&2; exit 2; }
export MSYS_NO_PATHCONV=1
# 이 플러그인의 알림 hook이 시험 중 토스트를 띄우지 않게 끈다. (claude -p는 비대화형이라 원래 알리지 않지만 확실히 끈다)
export WORKFLOW_NOTIFY=off
base=$(cd "$1" && (pwd -W 2>/dev/null || pwd)); sc=$2; more=${3:-}
root=$(cd "$(dirname "$0")/../.." && (pwd -W 2>/dev/null || pwd))
d="$base/fixtures/$sc"
[ -f "$d/.wf-fixture" ] || { echo "시나리오 없음: $d (fixtures.sh로 먼저 만든다)" >&2; exit 1; }
out="$base/out"; mkdir -p "$out"
PLAN=ai-work/plans/261201/090000_feature.md
USE=ai-work/usecases/261201/100000_check.md

cmd="/workflow:workflow-usecase-do @$USE"
case "$sc" in
  s1-*|s5-*) port=3200; pre=1 ;;
  s2-*|s3-*) port=3100; pre=1 ;;
  s4-*)      port=3100; pre=0 ;;
  s6-*)      port=0;    pre=0; cmd="/workflow:workflow-plan-review @$PLAN" ;;
  *) echo "모르는 시나리오: $sc" >&2; exit 2 ;;
esac

health() { [ "$port" != 0 ] && curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://localhost:$port/health" 2>/dev/null; }
pid_on() { netstat -ano 2>/dev/null | awk -v p=":$1" '$2 ~ p"$" && $4 == "LISTENING" {print $5; exit}'; }
kill_port() { local p; p=$(pid_on "$1"); [ -n "$p" ] && taskkill /PID "$p" /T /F > /dev/null 2>&1; }

# 세션: 새로 시작하면 session id를 남기고, 이어서 보낼 말이 있으면 그 세션을 잇는다. (s6의 `do`는 새 세션)
sidf="$out/$sc.sid"
n=1; while [ -e "$out/$sc-$n.jsonl" ]; do n=$((n+1)); done
name="$sc-$n"
if [ -z "$more" ] || { [[ "$sc" == s6-* ]] && [ "$more" = do ]; }; then
  sid=$(node -e 'console.log(crypto.randomUUID())'); echo "$sid" > "$sidf"; sess=(--session-id "$sid")
  [ "$more" = do ] && cmd="/workflow:workflow-do @$PLAN"
  prompt=$cmd
else
  [ -f "$sidf" ] || { echo "이을 세션 없음: $sidf" >&2; exit 1; }
  sess=(--resume "$(cat "$sidf")"); prompt=$more
fi

before=$(health || true); started=0
if [ "$pre" = 1 ] && [ "$before" != 200 ]; then
  started=1
  (cd "$d" && PORT=$port nohup node server.js > "$out/$name.server.log" 2>&1 &)
  for _ in 1 2 3 4 5 6 7 8 9 10; do [ "$(health)" = 200 ] && break; sleep 1; done
fi

cd "$d"
t0=$SECONDS
claude -p "${sess[@]}" --plugin-dir "$root/plugins/workflow" \
  --settings '{"enabledPlugins":{"workflow@workflow-tools":false}}' \
  --permission-mode acceptEdits \
  --allowedTools "Bash PowerShell Read Write Edit Glob Grep Skill Agent TodoWrite mcp__plugin_playwright_playwright" \
  --output-format stream-json --verbose "$prompt" > "$out/$name.jsonl" 2> "$out/$name.err" &
cp=$!
# 결과 줄이 나온 뒤 60초 안에 끝나지 않으면 세션이 붙잡힌 것이다
stuck=0; seen=0
while kill -0 "$cp" 2>/dev/null; do
  if [ "$seen" = 0 ] && grep -q '"type":"result"' "$out/$name.jsonl" 2>/dev/null; then seen=$SECONDS; fi
  if [ "$seen" != 0 ] && [ $((SECONDS - seen)) -ge 60 ]; then stuck=1; kill "$cp" 2>/dev/null; break; fi
  sleep 2
done
wait "$cp" 2>/dev/null

{
  node "$root/tools/flow-test/summarize.js" "$out/$name.jsonl"
  echo "---- 실행 뒤 ----"
  echo "걸린 시간: $((SECONDS - t0))초"
  [ "$stuck" = 1 ] && echo "세션이 끝나지 않음: 결과를 낸 뒤 60초 안에 끝나지 않아 멈춤" || echo "세션 종료: 스스로 끝남"
  [ "$port" != 0 ] && echo "health(:$port): $(health || true)"
  [[ "$sc" == s3-* ]] && echo "남은 메모: $(curl -s --max-time 3 http://localhost:3100/api/memos)"
  echo "git log:"; git log --oneline -5
} > "$out/$name.txt" 2>&1

# 이 스크립트가 미리 띄운 서버는 끈다. s4는 실행 전에 꺼져 있었으면 커맨드가 남긴 서버이므로 끈다. (남았는지는 위에 적었다)
# 실행 전부터 떠 있던 서버(사용자 서버)는 끄지 않는다.
if [ "$started" = 1 ] || { [ "$pre" = 0 ] && [ "$port" != 0 ] && [ "$before" != 200 ]; }; then kill_port "$port"; fi
echo "$name 끝 → $out/$name.txt"
