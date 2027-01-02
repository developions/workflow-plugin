#!/usr/bin/env bash
# plugins/workflow/scripts/auto-run.sh(workflow-auto 드라이버)를 가짜 claude로 시험한다.
# 사용: bash tools/auto-test/test.sh
# 가짜 claude는 PATH 맨 앞에 두고, 호출마다 인자·env·PID를 $FAKE_DIR에 남기며, $FAKE_DIR/out-N을 stream-json으로 낸다.
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
drv="$root/plugins/workflow/scripts/auto-run.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/auto-test.XXXXXX")
# 갓 띄운 자식을 바로 죽이면 자식이 이 trap을 물려받아 실행해 시험 폴더를 지울 수 있다. 자기 PID일 때만 지운다 (bash 3.2에는 BASHPID가 없다)
cleanup() { [ "$(exec sh -c 'echo $PPID')" = "$$" ] && rm -rf "$tmp"; }
trap cleanup EXIT

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
has()   { grep -qF -- "$2" "$1" 2> /dev/null && ok "$3" || bad "$3 — 없음: $2 (${1##*/})"; }
lacks() { grep -qF -- "$2" "$1" 2> /dev/null && bad "$3 — 남아 있음: $2 (${1##*/})" || ok "$3"; }
eq()    { [ "$1" = "$2" ] && ok "$3" || bad "$3 — 기대 $2, 실제 $1"; }
gone()  { [ -e "$1" ] && bad "$2 — 남아 있음: ${1##*/}" || ok "$2"; }

# 가짜 claude
bin="$tmp/bin"; mkdir -p "$bin"
cat > "$bin/claude" <<'EOF'
#!/usr/bin/env bash
d=$FAKE_DIR
n=$(( $(cat "$d/count" 2> /dev/null || echo 0) + 1 )); echo "$n" > "$d/count"
printf '%s\n' "$@" > "$d/args-$n"
{ echo "WORKFLOW_AUTO=${WORKFLOW_AUTO:-}"; echo "WORKFLOW_NOTIFY=${WORKFLOW_NOTIFY:-}"; echo "MSYS_NO_PATHCONV=${MSYS_NO_PATHCONV:-}"; } > "$d/env-$n"
echo $$ > "$d/pid-$n"
[ -f "$d/pre-$n" ] && sleep "$(cat "$d/pre-$n")"
[ -f "$d/out-$n" ] && cat "$d/out-$n"
# more-N: 결과 줄 뒤 1초마다 heartbeat 줄을 beats-N번(기본 3) 내고(백그라운드 agent 대기) 다음 턴의 결과를 낸다
if [ -f "$d/more-$n" ]; then
  for _ in $(seq 1 "$(cat "$d/beats-$n" 2> /dev/null || echo 3)"); do sleep 1; echo '{"type":"tool_progress","heartbeat":true}'; done
  cat "$d/more-$n"
fi
[ -f "$d/post-$n" ] && sleep "$(cat "$d/post-$n")"
exit "$(cat "$d/exit-$n" 2> /dev/null || echo 0)"
EOF
chmod +x "$bin/claude"

# 시험 저장소: 완료된 계획서와 미완료 계획서
repo="$tmp/repo"; mkdir -p "$repo/ai-work/plans"
plan_md() {
  cat <<EOF
# 시험 계획서

| 항목 | 내용 |
|------|------|
| 작업상태 | $1 |

## 5. 작업 항목

### Phase 1. 하나 — $1
- [V] 1.1 하나
- [$2] 1.2 둘

## 6. 완료 기준
- [V] DoD-1 기준
EOF
}
plan_md 완료 V > "$repo/ai-work/plans/p.md"
plan_md 진행 ' ' > "$repo/ai-work/plans/q.md"
( cd "$repo" && git init -q && git -c core.autocrlf=false -c user.email=t@t -c user.name=t add -A && git -c user.email=t@t -c user.name=t commit -qm init )
lockf="$repo/.git/workflow-auto.lock"

# 결과 줄: res <결과 글> [비용] [is_error]
res() {
  local t
  t=$(printf '%s' "$1" | awk 'BEGIN { ORS = "" } { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); if (NR > 1) print "\\n"; print }')
  printf '{"type":"system","subtype":"init","session_id":"s"}\n'
  printf '{"type":"result","subtype":"success","is_error":%s,"num_turns":3,"result":"%s","session_id":"sess-%s","total_cost_usd":%s,"usage":{}}\n' \
    "${3:-false}" "$t" "$RANDOM" "${2:-0.1}"
}
NL='
'

# 새 시나리오: FAKE_DIR을 비우고 out-N을 둔다
scen() { FAKE_DIR="$tmp/fake-$1"; rm -rf "$FAKE_DIR"; mkdir -p "$FAKE_DIR"; export FAKE_DIR; rm -f "$lockf"; }
out() { res "$2" "${3:-0.1}" "${4:-false}" > "$FAKE_DIR/out-$1"; }
# 드라이버 실행: run <이름> [인자...] → $code, $log(드라이버 출력), $sum(summary.txt)
run() {
  local name=$1; shift
  log="$tmp/$name.log"
  ( cd "$repo" && PATH="$bin:$PATH" TMPDIR="$tmp/logs" bash "$drv" "$@" ) > "$log" 2>&1
  code=$?
  sum=$(sed -n 's/^요약: //p' "$log" | tail -n 1)
  # 요약 없이 끝났으면 드라이버 출력을 보인다 (CI의 annotation으로 원인을 알 수 있게)
  [ -n "$sum" ] || { sum="$tmp/none"; echo "요약 없음($name, 종료 코드 $code): $(tail -n 4 "$log" | tr '\n' ' ')"; }
}
calls() { cat "$FAKE_DIR/count" 2> /dev/null || echo 0; }
mkdir -p "$tmp/logs"
# 시험에서는 세션 종료 확인 간격을 줄인다
export WORKFLOW_AUTO_POLL_S=0.2

# 1. 연결 → 완료
scen link
out 1 "계획서를 만들었습니다.${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"
out 2 "모두 끝났습니다."
run link "/workflow:workflow-plan 로그인 잠금 추가"
eq "$code" 0 "연결: 종료 코드 0"
eq "$(calls)" 2 "연결: 2단계 실행"
has "$sum" "종료: 완료" "연결: 요약에 완료"
has "$FAKE_DIR/args-2" "/workflow:workflow-do @ai-work/plans/p.md" "연결: 2단계 프롬프트"
has "$sum" "sess-" "연결: 요약에 세션 ID"
gone "$lockf" "연결: 끝나면 잠금 없음"
case "$sum" in */workflow-auto/repo-*/summary.txt) [ -f "$sum" ] && ok "연결: 로그는 저장소 밖 TMPDIR/workflow-auto/<저장소>-…" || bad "연결: 요약 경로를 열 수 없음 $sum" ;; *) bad "연결: 로그 위치 $sum" ;; esac

# 2. 다음 줄 없음인데 계획서 미완료 → 3, 첫 단계에서 다음 줄 없음 → 3
scen notdone
out 1 "구현했습니다.${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md\`"
out 2 "중간에 끝났습니다."
run notdone "/workflow:workflow-status @ai-work/plans/q.md"
eq "$code" 3 "미완료: 종료 코드 3"
has "$sum" "다음 줄 없음 (계획서가 완료가 아님: ai-work/plans/q.md)" "미완료: 사유"
scen noplan
out 1 "질문 목록입니다."
run noplan "/workflow:workflow-plan 애매한 요구"
eq "$code" 3 "계획서 경로 없음: 종료 코드 3"
has "$sum" "다음 줄 없음 (계획서 경로를 모름)" "계획서 경로 없음: 사유"

# 3. 본문 중간의 다음 줄은 무시, 이스케이프, 한글 수정 지시
scen parse
out 1 "예시: 다음: \`/workflow:workflow-usecase-plan @ai-work/plans/p.md\`${NL}다음: \`/workflow:workflow-usecase-do @ai-work/usecases/u.md\`"
out 2 "실패 1건 \"코드 쪽\"${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md UC-02 잠금 해제 후 로그인 실패 — 해제 API 수정 \"즉시\"\`"
out 3 "끝"
run parse "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 0 "파싱: 종료 코드 0"
has "$FAKE_DIR/args-2" "/workflow:workflow-usecase-do @ai-work/usecases/u.md" "파싱: 마지막 다음 줄만 씀"
lacks "$FAKE_DIR/args-2" "workflow-usecase-plan" "파싱: 본문 중간의 다음 줄 무시"
has "$FAKE_DIR/args-3" "/workflow:workflow-do @ai-work/plans/p.md UC-02 잠금 해제 후 로그인 실패 — 해제 API 수정 \"즉시\"" "파싱: 한글 수정 지시와 \\\" 풀림"

# 3-1. 마지막 줄이 아닌 다음 줄(예시·코드 블록)은 실행하지도 완료로 보지도 않음. 뒤 빈 줄·CR은 괜찮음
scen notlast
out 1 "PR 초안${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`${NL}${NL}끝났습니다."
run notlast "/workflow:workflow-do @ai-work/plans/p.md 정리"
eq "$code" 3 "마지막 줄 아님: 종료 코드 3"
eq "$(calls)" 1 "마지막 줄 아님: 실행하지 않음"
has "$sum" "다음 줄이 마지막 줄이 아님" "마지막 줄 아님: 사유"
scen trailing
out 1 "하나${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`  ${NL}${NL} "
out 2 "끝"
run trailing "/workflow:workflow-plan 요구"
eq "$(calls)" 2 "뒤 빈 줄: 다음 줄로 이어짐"

# 3-2. usecase 실패의 한글 수정 지시를 놓쳐 완료로 끝내지 않음 (퐀~힣 글자)
scen hangul
out 1 "실패${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md 하한해화확후힣 수정\`"
run hangul --fix-rounds 0 "/workflow:workflow-usecase-do @ai-work/usecases/u.md"
eq "$code" 3 "한글 지시: 완료로 끝내지 않음"
has "$sum" "하한해화확후힣 수정" "한글 지시: 요약에 다음 커맨드"

# 4. 멈춤 줄
scen stopline
out 1 "커밋 질문에서 멈춥니다.${NL}자동 진행 멈춤: 기본 브랜치 커밋 (main)${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md\`"
run stopline "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "멈춤 줄: 종료 코드 3"
eq "$(calls)" 1 "멈춤 줄: 다음 단계 시작 안 함"
has "$sum" "종료: 멈춤 — 기본 브랜치 커밋 (main)" "멈춤 줄: 요약에 사유"

# 5. 결과 없음, is_error
scen noresult
echo 1 > "$FAKE_DIR/exit-1"
run noresult "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "결과 없음: 종료 코드 3"
has "$sum" "결과 없음 (claude 종료 코드 1)" "결과 없음: 사유"
scen iserror
out 1 "오류${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md\`" 0.1 true
run iserror "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "is_error: 종료 코드 3"
has "$sum" "is_error" "is_error: 사유"

# 6. 체인 밖 커맨드
scen outside
out 1 "업무 완료${NL}다음: \`/workflow:workflow-roadmap @r/README.md\`"
run outside "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "체인 밖: 종료 코드 3"
has "$sum" "체인 밖 커맨드: /workflow:workflow-roadmap @r/README.md" "체인 밖: 요약에 커맨드"

# 7. 같은 프롬프트
scen same
out 1 "남음${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md\`"
run same "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "같은 프롬프트: 종료 코드 3"
has "$sum" "진행 없음" "같은 프롬프트: 사유"

# 8. 수정 횟수
scen fix
U="다음: \`/workflow:workflow-usecase-do @ai-work/usecases/u.md\`"
for i in 1 3 5; do out $i "실패${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md 수정 $i\`"; done
for i in 2 4; do out $i "고침${NL}$U"; done
run fix --max-steps 20 "/workflow:workflow-usecase-do @ai-work/usecases/u.md"
eq "$code" 3 "수정 횟수: 종료 코드 3"
eq "$(calls)" 5 "수정 횟수: 세 번째 전환 전까지 5단계"
has "$sum" "수정 2회 초과" "수정 횟수: 사유"
scen fix0
out 1 "실패${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md 수정\`"
run fix0 --fix-rounds 0 "/workflow:workflow-usecase-do @ai-work/usecases/u.md"
eq "$code" 3 "--fix-rounds 0: 종료 코드 3"
eq "$(calls)" 1 "--fix-rounds 0: 첫 전환에서 멈춤"

# 8-1. 수정 지시 없는 usecase-do → do 인계는 수정 횟수로 세지 않음
scen handoff
out 1 "UC 통과, 명령 기준이 남음${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"
out 2 "끝"
run handoff --fix-rounds 0 "/workflow:workflow-usecase-do @ai-work/usecases/u.md"
eq "$code" 0 "정상 인계: 수정 횟수에 안 셈"
eq "$(calls)" 2 "정상 인계: 2단계 실행"

# 8-2. 계획서: 첫 단계 뒤 멈춰도 요약에 남음, 다른 계획서로 넘어가면 멈춤, plan 입력의 계획서는 참고 문서, usecase의 원본
scen planpath
out 1 "만듦${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md\`"
run planpath --max-steps 1 "/workflow:workflow-plan 요구"
has "$sum" "계획서: ai-work/plans/q.md" "계획서: 첫 단계 뒤 멈춰도 요약에 남음"
scen otherplan
out 1 "끝${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md\`"
run otherplan "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 3 "다른 계획서: 종료 코드 3"
eq "$(calls)" 1 "다른 계획서: 실행하지 않음"
has "$sum" "다른 계획서를 가리킴 (진행 중: ai-work/plans/p.md" "다른 계획서: 사유"
scen refplan
out 1 "만듦${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"
out 2 "끝"
run refplan "/workflow:workflow-plan @ai-work/plans/q.md 를 참고해 확장"
eq "$code" 0 "참고 계획서: plan 입력의 계획서는 진행 대상이 아님"
mkdir -p "$repo/ai-work/usecases"
printf '# u\n\n| 항목 | 내용 |\n|------|------|\n| 원본 작업계획서 | `ai-work/plans/q.md` |\n' > "$repo/ai-work/usecases/uq.md"
scen ucplan
out 1 "단계${NL}다음: \`/workflow:workflow-usecase-do @ai-work/usecases/uq.md\`"
run ucplan "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 3 "usecase 원본: 다른 계획서의 usecase면 멈춤"
rm -rf "$repo/ai-work/usecases"

# 9. 단계 수
scen steps
for i in 1 2 3; do out $i "단계 $i${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md $i\`"; done
run steps --max-steps 3 "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "단계 수: 종료 코드 3"
eq "$(calls)" 3 "단계 수: 4번째 단계 전 멈춤"
has "$sum" "단계 수 한도 3" "단계 수: 사유"

# 10. 비용 한도
scen budget
out 1 "하나${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md 1\`" 0.6
out 2 "둘${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md 2\`" 0.6
run budget --budget 1 "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "비용: 종료 코드 3"
eq "$(calls)" 2 "비용: 2단계 뒤 멈춤"
has "$sum" "비용 합계: 1.20" "비용: 합계 1.20"
has "$sum" "비용 한도" "비용: 사유"

# 10-1. 비용을 읽지 못하면 다음 단계를 시작하지 않음 (0달러로 세지 않음)
scen nocost
out 1 "하나${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md 1\`"
sed 's/,"total_cost_usd":[0-9.]*//' "$FAKE_DIR/out-1" > "$FAKE_DIR/o" && mv "$FAKE_DIR/o" "$FAKE_DIR/out-1"
run nocost "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "비용 모름: 종료 코드 3"
eq "$(calls)" 1 "비용 모름: 다음 단계 시작 안 함"
has "$sum" "비용을 읽지 못해" "비용 모름: 사유"

# 11. 넘긴 인자·env
scen args
out 1 "끝"
run args "/workflow:workflow-do @ai-work/plans/p.md"
a="$FAKE_DIR/args-1"
has "$a" "-p" "인자: -p"
has "$a" "--append-system-prompt" "인자: --append-system-prompt"
has "$a" "WORKFLOW_AUTO=recommend" "인자: 시스템 프롬프트에 WORKFLOW_AUTO=recommend"
has "$a" "acceptEdits" "인자: --permission-mode acceptEdits"
has "$a" "mcp__plugin_playwright_playwright" "인자: allowedTools에 Playwright"
has "$a" "stream-json" "인자: --output-format stream-json"
lacks "$a" "--plugin-dir" "인자: --plugin-dir 없으면 넘기지 않음"
lacks "$a" "--settings" "인자: --plugin-dir 없으면 --settings 없음"
has "$FAKE_DIR/env-1" "WORKFLOW_AUTO=recommend" "env: WORKFLOW_AUTO"
has "$FAKE_DIR/env-1" "WORKFLOW_NOTIFY=off" "env: WORKFLOW_NOTIFY=off"
has "$FAKE_DIR/env-1" "MSYS_NO_PATHCONV=1" "env: MSYS_NO_PATHCONV=1"
scen pdir
out 1 "끝"
run pdir --plugin-dir "X:/plug in/workflow" "/workflow:workflow-do @ai-work/plans/p.md"
has "$FAKE_DIR/args-1" "--plugin-dir" "인자: --plugin-dir"
has "$FAKE_DIR/args-1" "X:/plug in/workflow" "인자: 플러그인 경로 그대로"
has "$FAKE_DIR/args-1" '"workflow@workflow-tools":false' "인자: 설치본 끔"

# 12. 재개 첫 프롬프트
scen resume
out 1 "현황${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"
out 2 "끝"
run resume "/workflow:workflow-status @ai-work/plans/p.md"
eq "$code" 0 "재개: status로 시작해 완료"
has "$FAKE_DIR/args-1" "/workflow:workflow-status @ai-work/plans/p.md" "재개: 첫 프롬프트"

# 13. 잠금
scen lock
out 1 "끝"
bash -c 'sleep 60; :' auto-run.sh > /dev/null 2>&1 & live=$!
echo "$live" > "$lockf"
run locklive "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 1 "잠금: 살아 있는 PID면 1"
eq "$(calls)" 0 "잠금: claude를 부르지 않음"
has "$lockf" "$live" "잠금: 남의 잠금은 그대로"
kill "$live" 2> /dev/null; wait "$live" 2> /dev/null
echo 999999 > "$lockf"
run lockdead "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 0 "잠금: 죽은 PID면 이어받음"
gone "$lockf" "잠금: 끝나면 잠금 없음"
# PID가 재사용돼 다른 프로세스가 쓰고 있으면 죽은 잠금으로 본다 (/proc/<PID>/cmdline이 있을 때만)
if [ -r "/proc/$$/cmdline" ]; then
  sleep 60 > /dev/null 2>&1 & other=$!
  echo "$other" > "$lockf"
  out 2 "끝"
  run lockreuse "/workflow:workflow-do @ai-work/plans/p.md"
  eq "$code" 0 "잠금: 재사용된 PID면 이어받음"
  kill "$other" 2> /dev/null; wait "$other" 2> /dev/null
else ok "잠금: 재사용된 PID (건너뜀: /proc 없음)"; fi

# 13-1. 같은 죽은 잠금을 여러 실행이 동시에 봐도 하나만 시작함
scen lockrace
echo 3 > "$FAKE_DIR/pre-1"; out 1 "끝"
echo 999999 > "$lockf"
for i in 1 2 3 4 5; do
  ( cd "$repo" && PATH="$bin:$PATH" TMPDIR="$tmp/logs" bash "$drv" "/workflow:workflow-do @ai-work/plans/p.md" > "$tmp/race-$i.log" 2>&1; echo $? > "$tmp/race-$i.code" ) &
done
wait
eq "$(cat "$tmp"/race-*.code | grep -c '^0$')" 1 "잠금 경쟁: 하나만 실행"
eq "$(calls)" 1 "잠금 경쟁: claude는 한 번만"
gone "$lockf" "잠금 경쟁: 끝나면 잠금 없음"
gone "$lockf.taking" "잠금 경쟁: 이어받기 표시 없음"

# 13-2. 로그 폴더는 본인만 읽음 (Windows는 권한 비트가 없어 건너뜀)
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) ok "로그 권한 (건너뜀: Windows)" ;;
  *) d=$(dirname "$(sed -n 's/^요약: //p' "$tmp"/race-*.log | head -n 1)")
     case "$(ls -ld "$d")" in drwx------*) ok "로그 권한: 700" ;; *) bad "로그 권한: $(ls -ld "$d")" ;; esac ;;
esac

# 14. TERM → 자식 종료, 잠금 삭제
scen term
echo 30 > "$FAKE_DIR/pre-1"
( cd "$repo" && PATH="$bin:$PATH" TMPDIR="$tmp/logs" exec bash "$drv" "/workflow:workflow-do @ai-work/plans/p.md" ) > "$tmp/term.log" 2>&1 &
dp=$!
for _ in $(seq 1 50); do [ -s "$FAKE_DIR/pid-1" ] && break; sleep 0.2; done
fp=$(cat "$FAKE_DIR/pid-1" 2> /dev/null)
kill -TERM "$dp"; wait "$dp"; code=$?
eq "$code" 1 "TERM: 종료 코드 1"
for _ in $(seq 1 30); do [ -n "$fp" ] && kill -0 "$fp" 2> /dev/null || break; sleep 0.1; done
if [ -n "$fp" ] && kill -0 "$fp" 2> /dev/null; then bad "TERM: 가짜 claude가 끝남"; kill "$fp"; else ok "TERM: 가짜 claude가 끝남"; fi
gone "$lockf" "TERM: 잠금 지움"
has "$tmp/term.log" "신호로 중단 (TERM)" "TERM: 사유"

# 15. 결과 뒤 끝나지 않는 세션
scen hang
out 1 "하나${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"
echo 30 > "$FAKE_DIR/post-1"
out 2 "끝"
t0=$SECONDS
WORKFLOW_AUTO_WAIT_S=2 run hang "/workflow:workflow-plan 요구"
eq "$code" 0 "끝나지 않는 세션: 결과로 계속해 완료"
[ $((SECONDS - t0)) -lt 20 ] && ok "끝나지 않는 세션: 기다리지 않음 ($((SECONDS - t0))초)" || bad "끝나지 않는 세션: $((SECONDS - t0))초 걸림"
has "$log" "끝나지 않아 세션을 끝낸다" "끝나지 않는 세션: 알림"

# 15-2. 결과 줄 뒤에도 출력이 이어지는 세션(백그라운드 agent 대기 후 다음 턴) → 끊지 않고 마지막 결과를 씀
scen cont
out 1 "agent를 기다립니다"
res "둘${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`" > "$FAKE_DIR/more-1"
echo 4 > "$FAKE_DIR/beats-1"
out 2 "끝"
WORKFLOW_AUTO_WAIT_S=2 run cont "/workflow:workflow-plan 요구"
eq "$code" 0 "이어지는 세션: 마지막 결과로 계속해 완료"
eq "$(calls)" 2 "이어지는 세션: 2단계 실행"
lacks "$log" "끝나지 않아 세션을 끝낸다" "이어지는 세션: 끊지 않음"

# 15-3. 결과 줄을 낸 뒤 단계 최대 시간을 넘기면 앞선 결과로 이어 가지 않음
scen stepmax
out 1 "중간${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"
res "마지막" > "$FAKE_DIR/more-1"; echo 20 > "$FAKE_DIR/beats-1"
WORKFLOW_AUTO_STEP_MAX_S=2 run stepmax "/workflow:workflow-plan 요구"
eq "$code" 3 "단계 최대 시간: 종료 코드 3"
eq "$(calls)" 1 "단계 최대 시간: 다음 단계 시작 안 함"
has "$sum" "멈춤 — 단계 최대 시간 2초 초과" "단계 최대 시간: 사유"

# 15-1. HUP(세션·터미널 닫힘) → 자식 종료, 잠금 삭제, 진행 중 단계를 요약에 남김
scen hup
echo 30 > "$FAKE_DIR/pre-1"
( cd "$repo" && PATH="$bin:$PATH" TMPDIR="$tmp/logs" exec bash "$drv" "/workflow:workflow-do @ai-work/plans/p.md" ) > "$tmp/hup.log" 2>&1 &
dp=$!
for _ in $(seq 1 50); do [ -s "$FAKE_DIR/pid-1" ] && break; sleep 0.2; done
fp=$(cat "$FAKE_DIR/pid-1" 2> /dev/null)
kill -HUP "$dp"; wait "$dp"; code=$?
eq "$code" 1 "HUP: 종료 코드 1"
for _ in $(seq 1 30); do [ -n "$fp" ] && kill -0 "$fp" 2> /dev/null || break; sleep 0.1; done
if [ -n "$fp" ] && kill -0 "$fp" 2> /dev/null; then bad "HUP: 가짜 claude가 끝남"; kill "$fp"; else ok "HUP: 가짜 claude가 끝남"; fi
gone "$lockf" "HUP: 잠금 지움"
hs=$(sed -n 's/^요약: //p' "$tmp/hup.log" | tail -n 1)
has "${hs:-$tmp/none}" "| 1 | /workflow:workflow-do @ai-work/plans/p.md | 신호로 중단 (HUP) |" "HUP: 진행 중 단계가 요약에 남음"

# 15-2. 로드맵 업무 계획서: 끝나면 workflow-roadmap을 가리켜도 계획서가 완료면 완료
scen roadmap
out 1 "업무 완료${NL}다음: \`/workflow:workflow-roadmap @ai-work/roadmaps/r/README.md\`"
run roadmap "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 0 "로드맵 업무: 계획서 완료면 0"
has "$sum" "완료 (로드맵 업무 — 다음: /workflow:workflow-roadmap @ai-work/roadmaps/r/README.md)" "로드맵 업무: 요약에 로드맵 커맨드"

# 15-3. 설치본 키: 사용자 설정의 다른 marketplace 이름도 끔, AskUserQuestion 차단
scen keys
out 1 "끝"
mkdir -p "$tmp/home/.claude"
printf '{"enabledPlugins":{"workflow@my-fork":true,"other@x":true}}\n' > "$tmp/home/.claude/settings.json"
HOME="$tmp/home" run keys --plugin-dir "X:/p" "/workflow:workflow-do @ai-work/plans/p.md"
has "$FAKE_DIR/args-1" '"workflow@my-fork":false' "설치본 키: 다른 marketplace 이름도 끔"
has "$FAKE_DIR/args-1" '"workflow@workflow-tools":false' "설치본 키: 기본 이름도 끔"
lacks "$FAKE_DIR/args-1" 'other@x' "설치본 키: 다른 플러그인은 건드리지 않음"
has "$FAKE_DIR/args-1" "--disallowedTools" "인자: --disallowedTools"
has "$FAKE_DIR/args-1" "AskUserQuestion" "인자: AskUserQuestion 차단"

# 15-4. 저장소 하위 폴더에서 상대 경로로 실행해도 완료를 알아봄
scen relpath
out 1 "끝"
mkdir -p "$repo/sub"
# pwd -P: macOS는 /var가 /private/var의 링크라, 링크 경로로 계산한 상대 경로는 맞지 않는다
rel=$(cd "$repo/sub" && node -e 'console.log(require("path").relative(process.argv[1], process.argv[2]))' "$(pwd -P)" "$drv" 2> /dev/null)
if [ -n "$rel" ]; then
  ( cd "$repo/sub" && PATH="$bin:$PATH" TMPDIR="$tmp/logs" bash "$rel" "/workflow:workflow-do @ai-work/plans/p.md" ) > "$tmp/rel.log" 2>&1
  eq "$?" 0 "상대 경로 실행: 완료 0"
else
  cp -R "$root/plugins" "$repo/sub/plugins"
  ( cd "$repo/sub" && PATH="$bin:$PATH" TMPDIR="$tmp/logs" bash plugins/workflow/scripts/auto-run.sh "/workflow:workflow-do @ai-work/plans/p.md" ) > "$tmp/rel.log" 2>&1
  eq "$?" 0 "상대 경로 실행: 완료 0"
fi

# 17. 비용 한도를 실행 중인 단계에도 넘기고, 거기서 끊기면 한도로 멈춤
init() { printf '{"type":"system","subtype":"init","session_id":"sess-A","model":"%s"}\n' "$1"; }
# err <세션> <누적 비용> <api_error_status> <글>
err() { printf '{"type":"result","subtype":"success","is_error":true,"api_error_status":%s,"result":"%s","session_id":"%s","total_cost_usd":%s}\n' "$3" "$4" "$1" "$2"; }
after() { grep -A1 -xF -- "$2" "$1" | tail -n 1; }
scen stepbudget
out 1 "하나${NL}다음: \`/workflow:workflow-do @ai-work/plans/q.md 1\`" 1.5
{ init m; echo '{"type":"result","subtype":"error_max_budget_usd","is_error":true,"session_id":"s","total_cost_usd":3.6,"errors":["Reached maximum budget"]}'; } > "$FAKE_DIR/out-2"
run stepbudget --budget 5 "/workflow:workflow-do @ai-work/plans/q.md"
eq "$code" 3 "단계 비용 한도: 종료 코드 3"
eq "$(after "$FAKE_DIR/args-1" --max-budget-usd)" 5.0000 "단계 비용 한도: 첫 단계에 전체 한도"
eq "$(after "$FAKE_DIR/args-2" --max-budget-usd)" 3.5000 "단계 비용 한도: 다음 단계에 남은 금액"
has "$sum" '멈춤 — 비용 한도 $5 (누적 $5.10, 단계 2 실행 중 끊김' "단계 비용 한도: 사유"

# 18. 모델: 첫 단계가 쓴 모델을 다음 단계에 넘김. --model이면 처음부터
scen model
{ init claude-first; out 1 "하나${NL}다음: \`/workflow:workflow-do @ai-work/plans/p.md\`"; cat "$FAKE_DIR/out-1"; } > "$FAKE_DIR/o" && mv "$FAKE_DIR/o" "$FAKE_DIR/out-1"
out 2 "끝"
run model "/workflow:workflow-plan 요구"
lacks "$FAKE_DIR/args-1" "--model" "모델: 첫 단계는 기본 모델"
eq "$(after "$FAKE_DIR/args-2" --model)" claude-first "모델: 다음 단계는 첫 단계의 모델"
scen modelopt
out 1 "끝"
run modelopt --model sonnet "/workflow:workflow-do @ai-work/plans/p.md"
eq "$(after "$FAKE_DIR/args-1" --model)" sonnet "모델: --model"

# 19. push·PR 생성 차단
has "$FAKE_DIR/args-1" "Bash(git push:*)" "차단: git push"
has "$FAKE_DIR/args-1" "Bash(git -C * push *)" "차단: git -C … push"
has "$FAKE_DIR/args-1" "Bash(gh pr create:*)" "차단: gh pr create"

# 20. 일시 오류: 같은 세션을 이어 감, 누적 비용은 차액만 더함
scen retry
err sess-A 2.0 529 "API Error: 529 overloaded" > "$FAKE_DIR/out-1"
{ err sess-A 3.0 null "끝" | sed 's/"is_error":true/"is_error":false/'; } > "$FAKE_DIR/out-2"
WORKFLOW_AUTO_RETRY_WAITS="0 0" run retry "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 0 "재시도: 이어서 완료"
eq "$(after "$FAKE_DIR/args-2" --resume)" sess-A "재시도: 같은 세션을 이음"
lacks "$FAKE_DIR/args-2" "/workflow:workflow-do" "재시도: 프롬프트를 다시 보내지 않음"
has "$sum" "비용 합계: 3.00" "재시도: 누적 비용을 두 번 세지 않음"
has "$sum" "일시 오류 → 이어서 재시도" "재시도: 요약에 남음"
scen retrymax
for i in 1 2 3; do err sess-A 1.0 500 "API Error: 500" > "$FAKE_DIR/out-$i"; done
WORKFLOW_AUTO_RETRY_WAITS="0 0" run retrymax "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 3 "재시도: 다 쓰면 멈춤"
eq "$(calls)" 3 "재시도: 처음 + 2번"
scen noretry
err sess-A 1.0 400 "API Error: 400 invalid" > "$FAKE_DIR/out-1"
WORKFLOW_AUTO_RETRY_WAITS="0 0" run noretry "/workflow:workflow-do @ai-work/plans/p.md"
eq "$(calls)" 1 "재시도: 일시 오류가 아니면 하지 않음"

# 21. 사용량 한도: 초기화까지 기다렸다 이어 감. 너무 멀면 멈춤
limit() { printf '{"type":"rate_limit_event","rate_limit_info":{"status":"rejected","resetsAt":%s,"rateLimitType":"five_hour","unifiedWindows":{"five_hour":{"utilization":1,"resetsAt":1}}}}\n' "$1"; err sess-A 1.0 429 "You have hit your limit"; }
scen limit
limit $(($(date +%s) - 59)) > "$FAKE_DIR/out-1"
{ err sess-A 1.5 null "끝" | sed 's/"is_error":true/"is_error":false/'; } > "$FAKE_DIR/out-2"
WORKFLOW_AUTO_RETRY_WAITS="" run limit "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 0 "사용량 한도: 초기화 뒤 이어서 완료"
has "$log" "사용량 한도: " "사용량 한도: 기다림 알림"
scen limitfar
limit $(($(date +%s) + 90000)) > "$FAKE_DIR/out-1"
run limitfar "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 3 "사용량 한도: 너무 멀면 멈춤"
has "$sum" "멈춤 — 사용량 한도 (단계 1" "사용량 한도: 사유"

# 22. 진행 줄
scen progress
echo 3 > "$FAKE_DIR/pre-1"; out 1 "끝"
plan_md 진행 '~' > "$repo/ai-work/plans/r.md"
WORKFLOW_AUTO_PROGRESS_S=1 run progress "/workflow:workflow-do @ai-work/plans/r.md"
has "$log" " · 66% (2/3) · 진행 중 1.2" "진행 줄: 진행률과 진행 중 항목"
rm -f "$repo/ai-work/plans/r.md"

# 16. 인자 오류·실행 오류
scen errs
run noarg
eq "$code" 2 "인자 없음 → 2"
run badbudget --budget abc "/workflow:workflow-do @ai-work/plans/p.md"
eq "$code" 2 "--budget abc → 2"
run badfirst "/workflow:workflow-roadmap @r/README.md"
eq "$code" 2 "체인 밖 첫 프롬프트 → 2"
mkdir -p "$tmp/nobin"
( cd "$repo" && PATH="$tmp/nobin:/usr/bin:/bin" bash "$drv" "/workflow:workflow-do @ai-work/plans/p.md" ) > "$tmp/noclaude.log" 2>&1
code=$?
if PATH="/usr/bin:/bin" command -v claude > /dev/null 2>&1; then
  ok "claude 없음 → 1 (건너뜀: /usr/bin·/bin에 claude가 있음)"
else
  eq "$code" 1 "claude 없음 → 1"
fi
mkdir -p "$tmp/outside"
( cd "$tmp/outside" && PATH="$bin:$PATH" GIT_CEILING_DIRECTORIES="$tmp" bash "$drv" "/workflow:workflow-do @ai-work/plans/p.md" ) > "$tmp/outside.log" 2>&1
eq "$?" 1 "git 저장소 밖 → 1"
eq "$(calls)" 0 "오류 경우: claude를 부르지 않음"

echo "---- auto-run.sh: 통과 $pass, 실패 $fail ----"
[ "$fail" = 0 ]
