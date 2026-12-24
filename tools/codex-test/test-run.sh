#!/usr/bin/env bash
# plugins/workflow/skills/codex-review/run.sh를 가짜 codex로 시험한다. (실제 Codex 사용량을 쓰지 않는다)
# 사용: bash tools/codex-test/test-run.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
run="$root/plugins/workflow/skills/codex-review/run.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/codex-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/repo" "$tmp/t"

# 가짜 codex: FAKE_MODE에 따라 동작한다. -o 다음 인자에 결과를 쓴다.
cat > "$tmp/bin/codex" <<'EOF'
#!/usr/bin/env bash
out=""; model=""; prev=""
for a in "$@"; do
  [ "$prev" = "-o" ] && out=$a
  [ "$prev" = "-m" ] && model=$a
  prev=$a
done
prompt=$(cat)   # 표준 입력의 프롬프트를 읽는다. 비었으면 실제 Codex처럼 실패한다 (타이머가 입력을 끊지 않는지 본다)
[ -n "$prompt" ] || { echo "ERROR: empty prompt on stdin" >&2; exit 1; }
# 실제 Codex처럼 머리에 제공자·모델을 찍는다. (-m이 없으면 설정의 기본 모델)
printf -- '--------\nmodel: %s\nprovider: openai\n--------\n' "${model:-fake-default}"
echo "user prompt echo: secret-file-content"   # 원래 출력에 파일 내용이 섞이는 상황
echo "model: from-prompt"                       # 머리 밖의 같은 모양 줄은 무시돼야 한다
case "$FAKE_MODE" in
  ok)      echo '{"findings":[{"location":"1.1","problem":"p","evidence":"e","severity":"중간","action":"사용자에게 물을 것"},{"location":"DoD-1","problem":"p","evidence":"e","severity":"낮음","action":"묻지 않고 고침"}]}' > "$out" ;;
  empty)   : > "$out" ;;
  nofind)  echo '{"other":[]}' > "$out" ;;
  cut)     printf '{"findings":[{"location":"1.1","problem":"p"' > "$out" ;;
  cut0)    printf '{"findings":' > "$out" ;;
  type)    echo '{"findings":"없음"}' > "$out" ;;
  field)   echo '{"findings":[{"location":"1.1","problem":"p"}]}' > "$out" ;;
  tail)    echo '{"findings":[]} 뒤에 붙은 글' > "$out" ;;
  escape)  printf '{\n "findings": [ {"location":"a \\"location\\" ]}","problem":"\\\\","evidence":"가","severity":"낮음","action":"묻지 않고 고침"} ],\n "n": [1, -2.5e3, null, {"x":true}]\n}\n' > "$out" ;;
  stuck)   trap '' TERM; bash -c 'trap "" TERM; echo $$ > "$STUCK"; while :; do sleep 0.2; done' & while :; do sleep 0.2; done ;;
  orphan)  bash -c 'trap "" TERM; echo $$ > "$STUCK"; while :; do sleep 0.2; done' & wait ;;
  slow)    sleep 5 ;;
  leak)    echo "ERROR user=hong phone=010-0000-0000"; echo "ERROR: 비밀 파일에서 읽은 줄 hunter2"; exit 1 ;;
  autherr) echo "ERROR: 401 Unauthorized" >&2; exit 1 ;;
  limit)   echo "ERROR: You've hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit https://chatgpt.com/settings/usage to purchase more credits or try again at Nov 27th, 2026 3:04 AM." >&2; exit 1 ;;
  model)   if [ -n "$model" ]; then echo "ERROR: The '$model' model is not supported when using Codex with a ChatGPT account." >&2; exit 1; fi
           echo '{"findings":[]}' > "$out" ;;
esac
EOF
chmod +x "$tmp/bin/codex"

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
check() { # 이름, 기대 종료 코드, 기대 출력 정규식 (실제 값은 $rc, $out)
  if [ "$rc" = "$2" ] && [[ "$out" =~ $3 ]]; then ok "$1"; else bad "$1 — 종료 $rc (기대 $2), 출력: $out"; fi
}
# run.sh의 임시 폴더는 $tmp/t 아래에 만들게 해 남는지 센다. (끝나면 trap이 함께 지운다)
go() { # 모드, 추가 환경 변수...
  local mode=$1; shift
  rm -rf "$tmp/t"/workflow-codex.*
  out=$(env FAKE_MODE="$mode" TMPDIR="$tmp/t" PATH="$tmp/bin:/usr/bin:/bin" "$@" bash "$run" "$tmp/repo" "ai-work/plans/x.md" 2>&1); rc=$?
}
left() { ls -d "$tmp/t"/workflow-codex.* 2>/dev/null | wc -l | tr -d ' '; }
gone() { [ "$(left)" = 0 ] && ok "$1: 임시 폴더 지움" || bad "$1: 임시 폴더가 남음"; }

go ok; check "성공 (실제 모델 보고)" 0 '^OK .+findings\.json 2 [0-9]+ openai/gpt-6\.2-astra$'
json=$(echo "$out" | awk '{print $2}')
[ -s "$json" ] && grep -q '"findings"' "$json" && ok "결과 JSON 남음" || bad "결과 JSON 없음"
[ ! -e "$(dirname "$json")/codex.log" ] && ok "성공 시 로그 삭제" || bad "성공 시 로그가 남음"
[[ "$out" != *secret-file-content* ]] && ok "원래 출력이 새지 않음" || bad "원래 출력이 새어 나옴"

go empty;   check "빈 출력" 13 '^FAIL [0-9]+ 응답 형식 오류'; gone "빈 출력"
go nofind;  check "findings 없음" 13 '^FAIL [0-9]+ 응답 형식 오류'
go autherr; check "인증 실패" 1 '^FAIL [0-9]+ codex 실행 실패\(종료 코드 1: 인증 실패\)$'; gone "인증 실패"
for m in cut cut0 type field tail; do go $m; check "형식 오류: $m" 13 '^FAIL [0-9]+ 응답 형식 오류'; done; gone "형식 오류"
go escape;  check "이스케이프·중첩이 있는 JSON의 지적 수" 0 '^OK .+ 1 [0-9]+ '
go leak;    check "읽은 파일의 ERROR 줄은 사유에 넣지 않음" 1 '^FAIL [0-9]+ codex 실행 실패\(종료 코드 1\)$'
go limit;   check "사용량 한도 → 짧은 사유" 1 '^FAIL [0-9]+ 사용량 한도 \(다시 가능: Nov 27th, 2026 3:04 AM\)$'
[[ "$out" != *http* ]] && ok "사유에 URL 없음" || bad "사유에 URL이 남음: $out"
go slow WORKFLOW_CODEX_TIMEOUT=1; check "시간 초과" 12 '^FAIL [0-9]+ 시간 초과\(1초\)$'; gone "시간 초과"
# timeout·gtimeout이 없을 때(macOS 기본) 쓰는 bash 타이머
go ok WORKFLOW_CODEX_TIMER=builtin; check "bash 타이머: 성공 (프롬프트 전달)" 0 '^OK .+findings\.json 2 [0-9]+ openai/gpt-6\.2-astra$'
go autherr WORKFLOW_CODEX_TIMER=builtin; check "bash 타이머: 실패 종료 코드 전달" 1 '^FAIL [0-9]+ codex 실행 실패\(종료 코드 1: 인증 실패\)$'
go slow WORKFLOW_CODEX_TIMEOUT=1 WORKFLOW_CODEX_TIMER=builtin; check "bash 타이머: 시간 초과" 12 '^FAIL [0-9]+ 시간 초과\(1초\)$'; gone "bash 타이머 시간 초과"
sec=$(echo "$out" | awk '{print $2}')
[ "${sec:-9}" -le 3 ] && ok "bash 타이머: 제한 시간에 끊음 (${sec}초)" || bad "bash 타이머: 늦게 끊음 (${sec}초, 가짜 codex는 5초)"

# TERM을 무시하는 codex와 그 자식도 유예(5초) 뒤 끝낸다. 부모만 TERM에 끝나는 경우도 자식을 남기지 않는다
dead() { local p; p=$(cat "$tmp/stuck" 2>/dev/null); sleep 0.3; [ -n "$p" ] && ! kill -0 "$p" 2>/dev/null && ok "$1: 자식까지 끝남" || { bad "$1: 자식이 남음 (${p:-PID 없음})"; [ -n "$p" ] && kill -9 "$p"; }; }
if command -v pgrep >/dev/null 2>&1; then
  for c in "stuck timeout" "stuck default" "orphan default"; do
    m=${c% *}; t=${c#* }
    if [ "$t" = timeout ] && ! command -v timeout >/dev/null 2>&1; then ok "TERM 무시($c) (건너뜀: timeout 없음)"; continue; fi
    rm -f "$tmp/stuck"; go $m STUCK="$tmp/stuck" WORKFLOW_CODEX_TIMEOUT=1 WORKFLOW_CODEX_TIMER=$t
    check "TERM 무시($c)" 12 '^FAIL [0-9]+ 시간 초과\(1초\)$'; dead "TERM 무시($c)"
  done
  # 취소(TERM)하면 codex를 끝내고 로그가 든 임시 폴더를 지운다
  for t in timeout default; do
    rm -rf "$tmp/stuck" "$tmp/t"/workflow-codex.*
    env FAKE_MODE=orphan STUCK="$tmp/stuck" TMPDIR="$tmp/t" WORKFLOW_CODEX_TIMER=$t PATH="$tmp/bin:/usr/bin:/bin" bash "$run" "$tmp/repo" x.md > "$tmp/cancel.out" 2>&1 & rp=$!
    for _ in $(seq 1 50); do [ -s "$tmp/stuck" ] && break; sleep 0.1; done
    kill -TERM $rp; wait $rp; rc=$?; out=$(cat "$tmp/cancel.out")
    check "취소($t)" 1 '중단됨 \(TERM\)'; gone "취소($t)"; dead "취소($t)"
  done
else ok "강제 종료·취소 (건너뜀: pgrep 없음)"; fi
go model WORKFLOW_CODEX_MODEL=x; check "모델 사용 불가 사유" 1 '모델을 쓸 수 없음'
# 프롬프트가 가리키는 절 제목이 실제 커맨드 문서에 있는지
h=$(sed -n 's/.*workflow-plan-review\.md`의 `\(## [^`]*\)` 절.*/\1/p' "$root/plugins/workflow/skills/codex-review/prompts/plan-review.md")
[ -n "$h" ] && grep -qxF -- "$h" "$root/plugins/workflow/commands/workflow-plan-review.md" && ok "프롬프트의 절 제목이 있음 ($h)" || bad "프롬프트가 가리키는 절이 없음: $h"
go model;   check "모델 사용 불가 → 기본 모델로 재실행" 0 '^OK .+ 0 [0-9]+ openai/fake-default$'
go model WORKFLOW_CODEX_MODEL=pinned-model; check "고정 모델 사용 불가 → 다시 하지 않음" 1 '^FAIL [0-9]+ codex 실행 실패'; gone "고정 모델"
go ok WORKFLOW_CODEX_MODEL=pinned-model; check "고정 모델 성공" 0 '^OK .+ openai/pinned-model$'
go ok WORKFLOW_CODEX_MODEL=; check "모델 빈 값" 0 '^OK .+ openai/fake-default$'
go ok WORKFLOW_CODEX=off; check "프로젝트 설정으로 꺼짐" 11 '^SKIP 프로젝트 설정으로 꺼짐'; gone "꺼짐"
go ok WORKFLOW_CODEX=ask; check "WORKFLOW_CODEX=ask는 그대로 실행" 0 '^OK '

if PATH="/usr/bin:/bin" command -v codex >/dev/null 2>&1; then
  echo "SKIP 미설치 시험 (/usr/bin에 codex가 있음)"
else
  out=$(env TMPDIR="$tmp/t" PATH="/usr/bin:/bin" bash "$run" "$tmp/repo" "x.md" 2>&1); rc=$?
  check "codex 미설치" 10 '^SKIP codex 명령 없음'
fi
out=$(env PATH="$tmp/bin:/usr/bin:/bin" bash "$run" 2>&1); rc=$?; check "인자 없음" 1 '^FAIL 0 인자 부족'

echo "통과 $pass, 실패 $fail"
[ $fail -eq 0 ]
