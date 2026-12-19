#!/usr/bin/env bash
# sysmon 플러그인의 worklog.sh·worklog-hook.sh·agentmon.sh(sessions, 백그라운드 세션 NOTE)를 임시 HOME에서 시험한다.
# 실제 ~/.claude는 건드리지 않는다. agentmon은 창 목록만 답하는 가짜 psmux로, worklog는 가짜 agentmon.sh로 돌린다.
# Windows Git Bash(Bash 5) 전용 (sysmon 스크립트와 같다).
# 사용: bash tools/sysmon-test/test.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
src="$root/plugins/sysmon/scripts"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sysmon-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export LC_CTYPE=C.UTF-8

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
# 출력 $1에 고정 문자열 $2가 있으면 PASS
has()   { [[ "$1" == *"$2"* ]] && ok "$3" || { bad "$3 — '$2' 없음"; printf '%s\n' "$1" | sed 's/^/    | /'; }; }
hasnt() { [[ "$1" != *"$2"* ]] && ok "$3" || bad "$3 — '$2'가 있음"; }
# 출력 $1에서 $2가 든 줄의 번호 (없으면 0)
lineno() { printf '%s\n' "$1" | grep -n -F -- "$2" | head -1 | cut -d: -f1 | grep . || echo 0; }
strip() { sed 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/ *$//'; }

now=$(date +%s)
today=$(date -d "@$now" +%Y-%m-%d)
yday=$(date -d "@$((now - 86400))" +%Y-%m-%d)
log() { printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$2" 'C:\w' "$3" "$4"; }

# ---------------------------------------------------------------- worklog.sh list

H="$tmp/wl"; mkdir -p "$H/.claude/worklog" "$H/.claude/sessions" "$H/scripts"
cp "$src/worklog.sh" "$H/scripts/"
# 가짜 agentmon: FAKE_LIVE 파일을 그대로 낸다 (상태\t시각\t세션 id\t원래 세션 id\t위치\t작업 폴더)
printf '#!/usr/bin/env bash\ncat "$FAKE_LIVE"\n' > "$H/scripts/agentmon.sh"
for s in s-need:배포정리 s-work:작업B s-bg:작업P s-done:어제일 s-fail:실패세션; do
    printf '{"sessionId":"%s","name":"%s"}\n' "${s%%:*}" "${s#*:}" > "$H/.claude/sessions/${s%%:*}.json"
done
{
    printf 'need\t%s\ts-need\ts-need\tmain:1\tC:\\w\n' $((now - 30))
    printf 'fail\t%s\ts-fail\ts-fail\tmain:5\tC:\\w\n' $((now - 40))
    printf 'done\t%s\ts-done\ts-done\tmain:6\tC:\\w\n' $((now - 60))
    printf 'working\t%s\ts-work\ts-work\tmain:2\tC:\\w\n' $((now - 10))
    printf 'working\t%s\ts-bg\ts-orig\tbg\tC:\\w\n' $((now - 20))
    printf 'idle\t%s\ts-idle\ts-idle\tmain:3\tC:\\w\\proj\n' $((now - 100))
    printf 'gone\t%s\ts-gone\ts-gone\tmain:4\tC:\\w\n' "$now"
} > "$H/live"
{
    log $((now - 300)) s-need req '# 배포 스크립트 정리 ## 단계 - 첫째 **굵게** `코드`'
    log $((now - 290)) s-need need 'Bash 권한: git push'
    log $((now - 600)) s-work req '로그 화면을 세션 현황으로 바꿔줘'
    log $((now - 500)) s-work done '완료 · 1분 40초 · 명령 2'
    log $((now - 120)) s-work req '그렇게 해줘'
    log $((now - 100)) s-work done '완료 · 20초'
    log $((now - 90)) s-work req '응'
    log $((now - 400)) s-orig req '백그라운드로 보낸 작업 요청입니다'
    log $((now - 50)) s-bg req '그래'
    log $((now - 200)) s-gone req '끝난 세션의 요청 긴 문장입니다'
    log $((now - 200)) s-other req '목록 밖 세션의 요청 긴 문장입니다'
} > "$H/.claude/worklog/$today.log"
{
    log $((now - 86400)) s-done req '어제 시작한 긴 작업 요청입니다'
    log $((now - 86300)) s-done done '완료 · 5초'
} > "$H/.claude/worklog/$yday.log"

out=$(HOME="$H" USERPROFILE='C:\Users\nobody' FAKE_LIVE="$H/live" COLUMNS=200 bash "$H/scripts/worklog.sh" list 2>&1 | strip)

[[ "$(printf '%s\n' "$out" | head -1)" =~ ^\ +SESSION\ +WINDOW\ +AGE\ +현황$ ]] && ok 'worklog: 머리줄' || bad "worklog: 머리줄 — $(printf '%s\n' "$out" | head -1)"
# 묶음 순서는 agentmon 순서(입력 대기 → 실패 → 완료 → 작업 중 → 대기)
a=$(lineno "$out" '● 입력 대기 1'); b=$(lineno "$out" '✕ 실패 1'); c=$(lineno "$out" '✓ 완료 1')
d=$(lineno "$out" '◐ 작업 중 2'); e=$(lineno "$out" '○ 대기 1')
((a > 0 && a < b && b < c && c < d && d < e)) && ok 'worklog: 묶음 머리줄과 순서·세션 수' || bad "worklog: 묶음 순서 ($a $b $c $d $e)"
((d < $(lineno "$out" '작업B') && $(lineno "$out" '작업B') < $(lineno "$out" '작업P'))) && ok 'worklog: 같은 상태 안은 agentmon 순서' || bad 'worklog: 같은 상태 안 순서'
# 세션당 한 줄: 세션 줄 수 = 6 (종료됨 빼고)
n=$(printf '%s\n' "$out" | grep -c -E '^  [●✕✓◐○] ')
[[ "$n" == 6 ]] && ok 'worklog: 세션당 한 줄, 이력은 늘어놓지 않음' || bad "worklog: 세션 줄 수 $n (6이어야)"
hasnt "$out" '끝난 세션의 요청' 'worklog: agentmon의 종료됨(gone)은 빠짐'
hasnt "$out" '목록 밖 세션' 'worklog: agentmon 목록에 없는 세션은 빠짐'
has "$out" '배포 스크립트 정리 단계 첫째 굵게 코드' 'worklog: 마크다운 기호를 뺀 요약'
has "$out" '승인 대기: Bash 권한: git push' 'worklog: 승인 대기 이유'
has "$out" '응 ← 로그 화면을 세션 현황으로 바꿔줘' 'worklog: 짧은 답이면 앞선 긴 요청을 붙임 (짧은 답 여러 개 건너뜀)'
line=$(printf '%s\n' "$out" | grep -F '작업B')
has "$line" '진행 중 · 1분 30초 · 오늘 3건' 'worklog: 진행 중 경과 시간과 오늘 요청 수'
has "$out" '그래 ← 백그라운드로 보낸 작업 요청입니다' 'worklog: 백그라운드로 보낸 세션은 처음 id의 요청과 합침'
line=$(printf '%s\n' "$out" | grep -F '어제일')
has "$line" '어제 시작한 긴 작업 요청입니다' 'worklog: 전날 이력의 마지막 요청'
has "$line" '완료 · 5초 · 어제' 'worklog: 전날 요청 표시'
hasnt "$line" '오늘' 'worklog: 전날 요청은 오늘 건수에 안 셈'
line=$(printf '%s\n' "$out" | grep -F 'main:3')
has "$line" 'proj' 'worklog: 이름 없는 세션은 작업 폴더 이름'
has "$line" '요청 기록 없음' 'worklog: 요청 없는 세션'
: > "$H/live"
out=$(HOME="$H" FAKE_LIVE="$H/live" bash "$H/scripts/worklog.sh" list 2>&1 | strip)
has "$out" '떠 있는 세션이 없습니다' 'worklog: 떠 있는 세션이 없을 때'
HOME="$H" bash "$H/scripts/worklog.sh" --help > /dev/null && ok 'worklog: --help' || bad 'worklog: --help'
HOME="$H" bash "$H/scripts/worklog.sh" 2026-12-01 > /dev/null 2>&1 && bad 'worklog: 없는 명령은 실패해야' || ok 'worklog: 없는 명령(날짜 인자 없앰)은 실패'

# ---------------------------------------------------------------- worklog-hook.sh (.work)

H="$tmp/hook"; mkdir -p "$H/.claude/scripts"; : > "$H/.claude/scripts/worklog.sh"
prompt() {
    printf '{"session_id":"h-1","cwd":"C:\\\\w","hook_event_name":"UserPromptSubmit","prompt":"%s"}' "$1" |
        HOME="$H" bash "$src/worklog-hook.sh" prompt
    work=$(cat "$H/.claude/worklog/sess/h-1.work" 2>/dev/null)
}
prompt '# 긴 작업 요청 ## 첫 번째 - 항목'
[[ "$work" == $'긴 작업 요청 첫 번째 항목\n긴 작업 요청 첫 번째 항목' ]] && ok 'hook: .work 마지막·긴 요청 (기호 뺌)' || bad "hook: .work — $work"
prompt '응'
[[ "$work" == $'응\n긴 작업 요청 첫 번째 항목' ]] && ok 'hook: 짧은 답은 긴 요청을 유지' || bad "hook: 짧은 답 — $work"
prompt '두 번째 긴 작업 요청입니다'
[[ "$work" == $'두 번째 긴 작업 요청입니다\n두 번째 긴 작업 요청입니다' ]] && ok 'hook: 새 긴 요청으로 바뀜' || bad "hook: 새 긴 요청 — $work"
n=$(grep -c $'\treq\t' "$H/.claude/worklog/$today.log")
[[ "$n" == 3 ]] && ok 'hook: 이력에 req 줄' || bad "hook: req 줄 $n (3이어야)"

# ---------------------------------------------------------------- agentmon.sh sessions·list

H="$tmp/am"; S="$H/.claude/agentmon/state"; mkdir -p "$S" "$H/.claude/sessions" "$H/.claude/worklog/sess" "$tmp/bin"
# 가짜 psmux: list-panes에만 창 셋을 답한다 (pid|pane_id|session|window|top|left|active)
cat > "$tmp/bin/psmux" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == *list-panes* ]] && printf '100|%%1|main|1|0|0|1\n100|%%2|main|2|0|0|0\n100|%%3|main|3|0|0|0\n'
exit 0
EOF
chmod +x "$tmp/bin/psmux"
printf '{"sessionId":"a-1","name":"알파","cwd":"C:\\\\w"}\n' > "$H/.claude/sessions/a-1.json"
printf '{"sessionId":"a-2","name":"베타","cwd":"C:\\\\w"}\n' > "$H/.claude/sessions/a-2.json"
# 창 없는 백그라운드 세션 (unwatched: 보여 주는 창 짝짓기에서 빠진다. 작업 중이라 숨기지 않는다)
printf '{"sessionId":"b-1","name":"감마","cwd":"C:\\\\w","kind":"bg","jobId":"j1","status":"busy","statusUpdatedAt":%s000,"unwatched":true}\n' "$now" > "$H/.claude/sessions/b-1.json"
# 상태 파일: 상태 시각 확인 세션id 작업폴더 프롬프트 대기이유
printf 'working\t%s\t0\ta-2\tC:\\w\t베타 프롬프트\t-\n' $((now - 5)) > "$S/100-2"
printf 'need\t%s\t0\ta-1\tC:\\w\t알파 프롬프트\tBash 권한: ls\n' $((now - 9)) > "$S/100-1"
printf 'done\t%s\t0\tz-9\tC:\\w\t-\t-\n' $((now - 3)) > "$S/100-3"
am() { HOME="$H" PATH="$tmp/bin:$PATH" bash "$src/agentmon.sh" "$@" 2>&1; }

out=$(am sessions)
first=$(printf '%s\n' "$out" | head -1 | cut -f1,3,4,5)
[[ "$first" == $'need\ta-1\ta-1\tmain:1' ]] && ok 'agentmon sessions: 입력 대기가 맨 위, 형식' || bad "agentmon sessions: 첫 줄 — $first"
last=$(printf '%s\n' "$out" | tail -1 | cut -f1,3)
[[ "$last" == $'gone\tz-9' ]] && ok 'agentmon sessions: 세션 파일 없는 창은 gone으로 맨 아래' || bad "agentmon sessions: 끝 줄 — $last"
has "$out" $'working\t'"$now"$'\tb-1\tb-1\tbg' 'agentmon sessions: 창 없는 백그라운드 세션'
[[ $(printf '%s\n' "$out" | wc -l) == 4 ]] && ok 'agentmon sessions: 행 4개' || bad "agentmon sessions: 행 수 — $out"

out=$(am list)
has "$(printf '%s\n' "$out" | grep -F '감마')" 'claude attach j1' 'agentmon NOTE: .work 없으면 claude attach'
has "$(printf '%s\n' "$out" | grep -F '알파')" 'Bash 권한: ls' 'agentmon NOTE: 입력 대기 이유'
has "$(printf '%s\n' "$out" | grep -F '베타')" '베타 프롬프트' 'agentmon NOTE: 창 세션은 hook 프롬프트'
printf '응\n백그라운드 세션의 긴 작업 요청\n' > "$H/.claude/worklog/sess/b-1.work"
out=$(am list)
has "$(printf '%s\n' "$out" | grep -F '감마')" '응 ← 백그라운드 세션의 긴 작업 요청' 'agentmon NOTE: 백그라운드 세션은 .work 요약 (짧은 답 ← 긴 요청)'
printf '긴 요청이 마지막입니다\n긴 요청이 마지막입니다\n' > "$H/.claude/worklog/sess/b-1.work"
line=$(am list | grep -F '감마')
has "$line" '긴 요청이 마지막입니다' 'agentmon NOTE: 마지막이 긴 요청이면 그대로'
hasnt "$line" '←' 'agentmon NOTE: 마지막이 긴 요청이면 ← 없음'

echo
echo "합계: PASS $pass, FAIL $fail"
((fail == 0))
