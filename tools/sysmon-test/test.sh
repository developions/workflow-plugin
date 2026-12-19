#!/usr/bin/env bash
# sysmon 플러그인의 worklog.sh·worklog-hook.sh·agentmon.sh(sessions, 백그라운드 세션 NOTE, 보다가 나간 세션)·
# agentmon-hook.sh(watched 표시)를 임시 HOME에서 시험한다.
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
[[ "$line" =~ '진행 중 · 1분 '[3-4][0-9]'초 · 오늘 3건' ]] && ok 'worklog: 진행 중 경과 시간과 오늘 요청 수' || bad "worklog: 진행 중 — $line"
has "$out" '그래 ← 백그라운드로 보낸 작업 요청입니다' 'worklog: 백그라운드로 보낸 세션은 처음 id의 요청과 합침'
line=$(printf '%s\n' "$out" | grep -F '어제일')
has "$line" '어제 시작한 긴 작업 요청입니다' 'worklog: 전날 이력의 마지막 요청'
has "$line" '완료 · 5초 · 어제' 'worklog: 전날 요청 표시'
hasnt "$line" '오늘' 'worklog: 전날 요청은 오늘 건수에 안 셈'
line=$(printf '%s\n' "$out" | grep -F 'main:3')
has "$line" 'proj' 'worklog: 이름 없는 세션은 작업 폴더 이름'
has "$line" '요청 기록 없음' 'worklog: 요청 없는 세션'
# 세션 색: 창 세션은 세션 기록의 agent-color 줄, 백그라운드 세션은 jobs/<jobId>/state.json의 color가
# 기록보다 앞선다 (claude agents로 연 세션은 /clear 뒤 새 기록에 agent-color 줄이 없고, 목록에서 바꾼 색도 기록에 없다)
mkdir -p "$H/.claude/projects/C--w" "$H/.claude/jobs/jb"
printf '{"type":"agent-color","agentColor":"red","sessionId":"s-work"}\n' > "$H/.claude/projects/C--w/s-work.jsonl"
printf '{"type":"agent-color","agentColor":"blue","sessionId":"s-bg"}\n' > "$H/.claude/projects/C--w/s-bg.jsonl"
printf '{\n  "detail": "x",\n  "color": "purple",\n  "sessionId": "s-first",\n  "resumeSessionId": "s-bg"\n}\n' > "$H/.claude/jobs/jb/state.json"
rm -f "$H/.claude/worklog/names" "$H/.claude/worklog/colors.stamp"
raw=$(HOME="$H" FAKE_LIVE="$H/live" COLUMNS=200 bash "$H/scripts/worklog.sh" list 2>&1)
has "$(printf '%s\n' "$raw" | grep -F '작업B')" $'\e[31m■' 'worklog 색: 창 세션은 세션 기록의 agent-color'
has "$(printf '%s\n' "$raw" | grep -F '작업P')" $'\e[35m■' 'worklog 색: 백그라운드 세션은 state.json의 color (기록보다 앞섬)'
: > "$H/live"
out=$(HOME="$H" FAKE_LIVE="$H/live" bash "$H/scripts/worklog.sh" list 2>&1 | strip)
has "$out" '떠 있는 세션이 없습니다' 'worklog: 떠 있는 세션이 없을 때'
HOME="$H" bash "$H/scripts/worklog.sh" --help > /dev/null && ok 'worklog: --help' || bad 'worklog: --help'
HOME="$H" bash "$H/scripts/worklog.sh" 2026-12-01 > /dev/null 2>&1 && bad 'worklog: 없는 명령은 실패해야' || ok 'worklog: 없는 명령(날짜 인자 없앰)은 실패'

# ---------------------------------------------------------------- worklog-hook.sh (.work)

H="$tmp/hook"; mkdir -p "$H/.claude/scripts" "$H/.claude/worklog"; : > "$H/.claude/scripts/worklog.sh"
# hook 이벤트 하나를 보낸다: $1=인자 $2=JSON 나머지 필드. 끝나면 work에 .work 내용
hook() {
    printf '{"session_id":"h-1","cwd":"C:\\\\w"%s}' "$2" | HOME="$H" bash "$src/worklog-hook.sh" "$1"
    work=$(cat "$H/.claude/worklog/sess/h-1.work" 2>/dev/null)
}
prompt() { hook prompt ",\"hook_event_name\":\"UserPromptSubmit\",\"prompt\":\"$1\""; }
wl() { sed -n "${1}p" <<< "$work"; }
# .work가 없던 세션: 오늘 이력에서 긴 요청과 요청 수를 찾아 채운다
log $((now - 900)) h-1 req '업데이트 전에 보낸 긴 요청입니다' > "$H/.claude/worklog/$today.log"
log $((now - 800)) h-1 done '완료 · 10초' >> "$H/.claude/worklog/$today.log"
log $((now - 700)) h-x req '다른 세션의 요청입니다 길게' >> "$H/.claude/worklog/$today.log"
prompt '응'
[[ "$(wl 1)|$(wl 2)" == '응|업데이트 전에 보낸 긴 요청입니다' ]] && ok 'hook: .work 처음 쓸 때 이력에서 앞선 긴 요청' || bad "hook: 처음 .work — $work"
[[ "$(wl 3)" == $'req\t' && "$(wl 4)" =~ ^[0-9]+$ && "$(wl 5)" == "$today"$'\t2' ]] && ok 'hook: 상태 req·시작 시각·오늘 요청 수(이력의 앞 요청 포함, 다른 세션 뺌)' || bad "hook: 상태 줄 — $work"
prompt '# 긴 작업 요청 ## 첫 번째 - 항목'
[[ "$(wl 1)|$(wl 2)|$(wl 5)" == "긴 작업 요청 첫 번째 항목|긴 작업 요청 첫 번째 항목|$today"$'\t3' ]] && ok 'hook: 긴 요청 (기호 뺌), 요청 수 늘어남' || bad "hook: 긴 요청 — $work"
hook need ',"hook_event_name":"PermissionRequest","tool_name":"Bash","tool_input":{"command":"git push"}'
[[ "$(wl 3)" == $'need\t승인 대기: Bash 권한: git push' ]] && ok 'hook: 승인 대기 이유' || bad "hook: 승인 대기 — $(wl 3)"
hook tool ',"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"git push"}'
[[ "$(wl 3)" == $'req\t' ]] && ok 'hook: 도구 실행 뒤 진행 중으로' || bad "hook: 재개 — $(wl 3)"
hook stop ',"hook_event_name":"Stop"'
[[ "$(wl 3)" == $'done\t완료 · '*'명령 1' ]] && ok 'hook: 완료 결과 (걸린 시간·명령 수)' || bad "hook: 완료 — $(wl 3)"
prompt '응'
[[ "$(wl 1)|$(wl 2)|$(wl 3)|$(wl 5)" == "응|긴 작업 요청 첫 번째 항목|req"$'\t'"|$today"$'\t4' ]] && ok 'hook: 짧은 답은 긴 요청을 유지' || bad "hook: 짧은 답 — $work"
hook interrupt ',"hook_event_name":"Interrupt"'
[[ "$(wl 3)" == $'stop\t사용자가 중단 · '* ]] && ok 'hook: 사용자가 중단' || bad "hook: 중단 — $(wl 3)"
n=$(grep -c $'\th-1\t.*\treq\t' "$H/.claude/worklog/$today.log")
[[ "$n" == 4 ]] && ok 'hook: 이력에 req 줄' || bad "hook: req 줄 $n (4여야)"
# 1.25.0이 남긴 두 줄짜리 .work면 이력에서 요청 수를 채운다 (h-1의 오늘 req 줄 4개 + 이번 요청)
printf '%s\n%s\n' '응' '예전 형식의 긴 요청입니다' > "$H/.claude/worklog/sess/h-1.work"
prompt '두 줄 형식 뒤의 요청'
[[ "$(wl 5)" == "$today"$'\t5' ]] && ok 'hook: 두 줄짜리 .work면 이력에서 요청 수를 채움' || bad "hook: 두 줄 .work 요청 수 — $(wl 5)"
# 날짜가 바뀌면 요청 수를 새로 센다
printf '%s\n%s\n%s\n%s\n%s\n' '어제 요청' '어제 긴 요청입니다 여기' $'done\t완료' $((now - 86400)) "$yday"$'\t7' > "$H/.claude/worklog/sess/h-1.work"
prompt '오늘 첫 번째 긴 요청입니다'
[[ "$(wl 5)" == "$today"$'\t1' ]] && ok 'hook: 날짜가 바뀌면 요청 수를 새로 셈' || bad "hook: 날짜 바뀜 — $(wl 5)"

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
# psmux 위치는 한 번 찾으면 ~/.claude/agentmon/psmux.path에 남겨 다음 실행이 하위 셸 없이 쓴다
[[ "$(cat "$H/.claude/agentmon/psmux.path" 2>/dev/null)" == "$tmp/bin/psmux" ]] && ok 'agentmon psmux 위치: 찾은 경로를 남김' || bad "agentmon psmux 위치: $(cat "$H/.claude/agentmon/psmux.path" 2>&1)"
# 남긴 경로가 없어졌으면(psmux를 옮겨 설치) PATH에서 다시 찾는다
printf '%s\n' "$tmp/없는곳/psmux" > "$H/.claude/agentmon/psmux.path"
[[ "$(am sessions | head -1 | cut -f5)" == main:1 && "$(cat "$H/.claude/agentmon/psmux.path")" == "$tmp/bin/psmux" ]] \
    && ok 'agentmon psmux 위치: 남긴 경로가 없으면 다시 찾음' || bad "agentmon psmux 위치: 다시 찾기 — $(cat "$H/.claude/agentmon/psmux.path")"
# 세션 파일은 한 번에 읽는다: 끝 줄바꿈이 없어도, 한글 이름도 그대로
printf '{"sessionId":"a-2","name":"베타 둘","cwd":"C:\\\\w"}' > "$H/.claude/sessions/a-2.json"
has "$(am list | grep -F 'main:2')" '베타 둘' 'agentmon 세션 파일: 끝 줄바꿈 없는 파일도 읽음'
printf '{"sessionId":"a-2","name":"베타","cwd":"C:\\\\w"}\n' > "$H/.claude/sessions/a-2.json"

out=$(am list)
has "$(printf '%s\n' "$out" | grep -F '감마')" 'claude attach j1' 'agentmon NOTE: .work 없으면 claude attach'
has "$(printf '%s\n' "$out" | grep -F '알파')" 'Bash 권한: ls' 'agentmon NOTE: 입력 대기 이유'
has "$(printf '%s\n' "$out" | grep -F '베타')" '베타 프롬프트' 'agentmon NOTE: 창 세션은 hook 프롬프트'
# 1.25.0 hook이 남긴 두 줄짜리 .work도 읽는다
printf '응\n백그라운드 세션의 긴 작업 요청\n' > "$H/.claude/worklog/sess/b-1.work"
has "$(am list | grep -F '감마')" '응 ← 백그라운드 세션의 긴 작업 요청' 'agentmon NOTE: 두 줄짜리 .work (짧은 답 ← 긴 요청)'
# 다섯 줄 .work: worklog 현황과 같은 형식
printf '%s\n%s\n%s\n%s\n%s\n' '긴 요청이 마지막입니다' '긴 요청이 마지막입니다' $'done\t완료 · 49초 · 명령 3' $((now - 100)) "$today"$'\t5' > "$H/.claude/worklog/sess/b-1.work"
line=$(am list | grep -F '감마')
has "$line" '긴 요청이 마지막입니다  완료 · 49초 · 명령 3 · 오늘 5건' 'agentmon NOTE: 요약  결과 · 오늘 N건'
hasnt "$line" '←' 'agentmon NOTE: 마지막이 긴 요청이면 ← 없음'
printf '%s\n%s\n%s\n%s\n%s\n' '응' '앞선 긴 요청입니다 길게' $'req\t' $(($(date +%s) - 75)) "$today"$'\t2' > "$H/.claude/worklog/sess/a-2.work"
line=$(am list | grep -F '베타')
[[ "$line" =~ '응 ← 앞선 긴 요청입니다 길게  진행 중 · 1분 '[1-2][0-9]'초 · 오늘 2건' ]] && ok 'agentmon NOTE: 창 세션도 현황, 진행 중 걸린 시간' || bad "agentmon NOTE: 진행 중 — $line"
printf '%s\n%s\n%s\n%s\n%s\n' 'Bash 권한 필요한 요청입니다' 'Bash 권한 필요한 요청입니다' $'need\t승인 대기: Bash 권한: ls' $(($(date +%s) - 30)) "$today"$'\t1' > "$H/.claude/worklog/sess/a-1.work"
line=$(am list | grep -F '알파')
[[ "$line" =~ '승인 대기: Bash 권한: ls · '[3-4][0-9]'초 · 오늘 1건' ]] && ok 'agentmon NOTE: 승인 대기 이유와 걸린 시간' || bad "agentmon NOTE: 승인 대기 — $line"
printf '%s\n%s\n%s\n%s\n%s\n' '어제 한 긴 요청입니다 여기' '어제 한 긴 요청입니다 여기' $'done\t완료 · 5초' $((now - 86400)) "$yday"$'\t3' > "$H/.claude/worklog/sess/b-1.work"
line=$(am list | grep -F '감마')
has "$line" '완료 · 5초 · 어제' 'agentmon NOTE: 전날 요청은 · 어제'
hasnt "$line" '오늘' 'agentmon NOTE: 전날 요청 수는 안 셈'

# 목록 화면의 색 막대: 백그라운드 세션(b-1, jobId j1)은 기록 파일이 없어도 jobs/j1/state.json의 color를 쓴다
mkdir -p "$H/.claude/jobs/j1" "$H/.claude/projects/C--w"
printf '{\n  "color": "green",\n  "sessionId": "b-0",\n  "resumeSessionId": "b-1"\n}\n' > "$H/.claude/jobs/j1/state.json"
printf '{"type":"agent-color","agentColor":"cyan","sessionId":"a-1"}\n' > "$H/.claude/projects/C--w/a-1.jsonl"
sed '/^# -* 진입점$/,$d' "$src/agentmon.sh" > "$tmp/am-lib.sh"
colors=$(HOME="$H" PATH="$tmp/bin:$PATH" bash -c 'source "$1"; load; load_colors wait
    for i in "${ORDER[@]}"; do bg=${R_SID[i]}; bg=${bg:+${J_COLOR[$bg]:-${S_COLOR[$bg]:--}}}; printf "%s=%s\n" "${R_SID[i]}" "$bg"; done' _ "$tmp/am-lib.sh" 2>&1)
has "$colors" 'b-1=green' 'agentmon 색: 백그라운드 세션은 state.json의 color'
has "$colors" 'a-1=cyan' 'agentmon 색: 창 세션은 세션 기록의 agent-color'
# 목록 화면: 색은 이름 앞 네모(■, worklog와 같다), 색이 없으면 회색 □
scr=$(HOME="$H" PATH="$tmp/bin:$PATH" bash -c 'source "$1"; WANT_COLOR=1 PREVIEW=0 SCR_W=160 SCR_H=30; load; load_colors wait; render' _ "$tmp/am-lib.sh" 2>&1)
has "$(printf '%s\n' "$scr" | grep -F '감마')" $'\e[27;32m■\e[0m' 'agentmon 화면: 백그라운드 세션 색 네모'
has "$(printf '%s\n' "$scr" | grep -F '알파')" $'\e[27;36m■\e[0m' 'agentmon 화면: 창 세션 색 네모'
has "$(printf '%s\n' "$scr" | grep -F '베타')" $'\e[27;90m□\e[0m' 'agentmon 화면: 색 없으면 회색 □'
hasnt "$scr" '▌' 'agentmon 화면: 막대(▌)는 쓰지 않음'

# ---------------------------------------------------------------- popup NOTE = worklog 현황

# 같은 HOME에서 hook으로 요청을 남기고, 실제 agentmon으로 worklog list를 돌려 두 화면의 현황을 비교한다
rm -f "$H/.claude/worklog/sess/"*.work; mkdir -p "$H/.claude/scripts" "$H/scripts"; : > "$H/.claude/scripts/worklog.sh"
cp "$src/worklog.sh" "$src/agentmon.sh" "$H/scripts/"
ev() { printf '{"session_id":"%s","cwd":"C:\\\\w"%s}' "$1" "$3" | HOME="$H" bash "$src/worklog-hook.sh" "$2"; }
ev a-2 prompt ',"hook_event_name":"UserPromptSubmit","prompt":"## 세션 현황을 한 줄로 보여 줘"'
ev a-2 tool ',"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"ls"}'
ev a-2 stop ',"hook_event_name":"Stop"'
ev a-2 prompt ',"hook_event_name":"UserPromptSubmit","prompt":"그래"'
ev a-2 stop ',"hook_event_name":"Stop"'
ev b-1 prompt ',"hook_event_name":"UserPromptSubmit","prompt":"백그라운드에서 하는 긴 작업"'
ev b-1 interrupt ',"hook_event_name":"Interrupt"'
amline=$(am list)
wlout=$(HOME="$H" PATH="$tmp/bin:$PATH" COLUMNS=250 bash "$H/scripts/worklog.sh" list 2>&1 | strip)
for who in 베타 감마; do
    note=$(printf '%s\n' "$amline" | grep -F "$who" | sed 's/^.* — //')
    w=$(printf '%s\n' "$wlout" | grep -F "$who")
    [[ -n "$note" && "$w" == *"  $note" ]] && ok "popup NOTE = worklog 현황 ($who: $note)" || bad "popup NOTE ≠ worklog 현황 ($who)
    popup:   $note
    worklog: $w"
done

# ---------------------------------------------------------------- agentmon: 보다가 나간 백그라운드 세션

# 열어서(unwatched 없음) 완료를 본 뒤 나간(unwatched) 세션은 확인한 완료가 되어 숨는다. 세션은 살아 있다
H="$tmp/aw"; S="$H/.claude/agentmon/state"; mkdir -p "$S" "$H/.claude/sessions" "$H/.claude/worklog" "$H/scripts"
cp "$src/worklog.sh" "$src/agentmon.sh" "$H/scripts/"
aw() { HOME="$H" PATH="$tmp/bin:$PATH" bash "$src/agentmon.sh" "$@" 2>&1; }
# 백그라운드 세션 파일: $1=세션 id $2=이름 $3=jobId $4=status $5=1이면 unwatched
bgs() {
    printf '{"sessionId":"%s","name":"%s","cwd":"C:\\\\w","kind":"bg","jobId":"%s","status":"%s","statusUpdatedAt":%s000%s}\n' \
        "$1" "$2" "$3" "$4" "$now" "${5:+,\"unwatched\":true}" > "$H/.claude/sessions/$1.json"
}
# 상태 파일 bg-$1의 칸 $2 (1 상태, 3 확인). wm: 보고 있는 완료에 남기는 본 시각 표시(watched/<jobId>.w)의 내용
sf() { cut -f"$2" "$S/bg-$1"; }
W="$H/.claude/agentmon/watched"; mkdir -p "$W"
wm() { cat "$W/$1.w" 2>/dev/null; }
row() { printf '%s\n' "$1" | cut -f1,3 | grep -F -- "$2"; }
printf 'working\t%s\t0\tw-1\tC:\\w\t-\t-\n' $((now - 50)) > "$S/bg-j1"
printf 'working\t%s\t0\tw-2\tC:\\w\t-\t-\n' $((now - 50)) > "$S/bg-j2"
printf 'done\t%s\t0\tw-3\tC:\\w\t-\t-\n' $((now - 300)) > "$S/bg-j3"; printf '%s\n' $((now - 200)) > "$W/j3.w"
printf 'fail\t%s\t0\tw-4\tC:\\w\t-\t-\n' $((now - 50)) > "$S/bg-j4"
bgs w-1 본세션 j1 idle          # 보고 있는 동안 끝났다
bgs w-2 혼자끝남 j2 idle 1      # 아무도 보지 않는 동안 끝났다
bgs w-3 오래된표시 j3 idle 1    # 본 표시가 오래됐다 (상태줄 요약이 돌지 않는 동안 나갔다)
bgs w-4 본실패 j4 idle          # 보고 있는 실패
out=$(aw sessions)
[[ "$(row "$out" w-1)" == $'done\tw-1' && "$(sf j1 3)" == 0 && "$(wm j1)" =~ ^[0-9]+$ ]] \
    && ok 'agentmon 보다가 나감: 보고 있는 완료는 확인하지 않은 채로 보이고 본 시각을 남김' || bad "agentmon 보다가 나감: 보고 있는 완료 — $(cat "$S/bg-j1")"
[[ "$(row "$out" w-2)" == $'done\tw-2' && "$(sf j2 3)" == 0 && -z "$(wm j2)" ]] \
    && ok 'agentmon 보다가 나감: 보지 않는 동안 끝난 세션은 확인하지 않은 완료로 보임' || bad "agentmon 보다가 나감: 혼자 끝남 — $(cat "$S/bg-j2")"
[[ "$(row "$out" w-3)" == $'done\tw-3' && "$(sf j3 3)" == 0 && -z "$(wm j3)" ]] \
    && ok 'agentmon 보다가 나감: 오래된 본 표시는 확인으로 치지 않고 지움' || bad "agentmon 보다가 나감: 오래된 표시 — $(cat "$S/bg-j3")"
# 보고 있는 동안에는 본 시각 표시만 다시 쓰고 상태 파일은 건드리지 않는다 (겹쳐 읽는 agentmon이 빈 상태 파일을 보지 않게)
touch -d "@$((now - 1000))" "$S/bg-j1"; printf '%s\n' $((now - 20)) > "$W/j1.w"
aw summary > /dev/null
[[ "$(stat -c %Y "$S/bg-j1")" == $((now - 1000)) && "$(wm j1)" -ge "$now" ]] \
    && ok 'agentmon 보다가 나감: 보고 있는 동안 상태 파일은 다시 쓰지 않고 본 시각 표시만 새로 씀' || bad "agentmon 보다가 나감: 상태 파일을 다시 씀 — $(stat -c %Y "$S/bg-j1") / $(wm j1)"
[[ -z "$(ls -A "$S" | grep '^\.')" ]] && ok 'agentmon 보다가 나감: 상태 폴더에 임시 파일이 남지 않음' || bad "agentmon 보다가 나감: 임시 파일 — $(ls -A "$S")"
bgs w-1 본세션 j1 idle 1
bgs w-4 본실패 j4 idle 1
out=$(aw sessions)
[[ -z "$(row "$out" w-1)" && "$(sf j1 1)|$(sf j1 3)" == 'done|1' && -z "$(wm j1)" ]] \
    && ok 'agentmon 보다가 나감: 완료를 보다가 나가면 확인함이 되어 숨음' || bad "agentmon 보다가 나감: 나간 뒤 — $(cat "$S/bg-j1")"
[[ -z "$(row "$out" w-4)" && "$(sf j4 1)|$(sf j4 3)" == 'fail|1' ]] \
    && ok 'agentmon 보다가 나감: 실패도 같음' || bad "agentmon 보다가 나감: 실패 — $(cat "$S/bg-j4")"
[[ "$(row "$out" w-2)" == $'done\tw-2' && "$(sf j2 3)" == 0 ]] \
    && ok 'agentmon 보다가 나감: 혼자 끝난 세션은 다시 읽어도 그대로 보임' || bad "agentmon 보다가 나감: 혼자 끝남 다시 — $(cat "$S/bg-j2")"
has "$(aw list --all)" '본세션' 'agentmon 보다가 나감: 숨은 세션은 list --all에 나옴 (세션은 살아 있음)'
hasnt "$(aw list)" '본세션' 'agentmon 보다가 나감: list에는 없음'
wlout=$(HOME="$H" PATH="$tmp/bin:$PATH" COLUMNS=200 bash "$H/scripts/worklog.sh" list 2>&1 | strip)
hasnt "$wlout" '본세션' 'agentmon 보다가 나감: worklog에도 없음'
has "$wlout" '혼자끝남' 'agentmon 보다가 나감: worklog에 혼자 끝난 세션은 있음'
# 숨은 세션이 다시 일하면 나타나고, 보지 않는 동안 끝나면 확인하지 않은 완료다
bgs w-1 본세션 j1 busy 1
[[ "$(row "$(aw sessions)" w-1)" == $'working\tw-1' ]] && ok 'agentmon 보다가 나감: 숨은 세션이 다시 일하면 나타남' || bad "agentmon 보다가 나감: 다시 일함 — $(cat "$S/bg-j1")"
bgs w-1 본세션 j1 idle 1
[[ "$(row "$(aw sessions)" w-1)" == $'done\tw-1' && "$(sf j1 3)" == 0 ]] \
    && ok 'agentmon 보다가 나감: 그 뒤 보지 않는 동안 끝나면 확인하지 않은 완료' || bad "agentmon 보다가 나감: 다시 끝남 — $(cat "$S/bg-j1")"
# 상태줄 요약(창 목록 없이 읽기)도 같은 표시를 남기고 쓴다
bgs w-2 혼자끝남 j2 idle
aw summary > /dev/null
[[ "$(wm j2)" =~ ^[0-9]+$ ]] && ok 'agentmon 보다가 나감: summary도 본 시각을 남김' || bad "agentmon 보다가 나감: summary 표시 — $(cat "$S/bg-j2")"
bgs w-2 혼자끝남 j2 idle 1
out=$(aw summary)
[[ "$(sf j2 3)" == 1 ]] && ok 'agentmon 보다가 나감: summary가 나간 것을 보고 확인함으로 바꿈' || bad "agentmon 보다가 나감: summary 확인 — $(cat "$S/bg-j2")"
has "$out" 'done 2' 'agentmon 보다가 나감: summary는 확인하지 않은 완료만 셈 (w-1·w-3)'

# ---------------------------------------------------------------- agentmon-hook: 완료를 누가 보고 있었는지 (watched)

# psmux 밖의 백그라운드 세션에서 턴이 끝날 때 hook이 ~/.claude/agentmon/watched/<jobId>를 남기고,
# agentmon이 그것으로 '끝나자마자 나간 세션'도 확인함으로 바꾼다 (상태줄 요약이 그 사이에 돌지 않아도)
mkdir -p "$H/.claude/scripts"; : > "$H/.claude/scripts/agentmon.sh"
# hook 이벤트 하나: $1=세션 id $2=인자 $3=JSON 나머지 필드 (psmux 밖, CLAUDE_PID 없음)
hk() { printf '{"session_id":"%s"%s}' "$1" "${3-}" | env -u TMUX_PANE -u TMUX -u CLAUDE_PID HOME="$H" bash "$src/agentmon-hook.sh" "$2"; }
for j in k1 k2 k3; do printf 'working\t%s\t0\t%s\tC:\\w\t-\t-\n' $((now - 50)) "k-${j#k}" > "$S/bg-$j"; done
bgs k-1 막나감 k1 idle          # 보고 있는 동안 끝났고, 요약이 돌기 전에 나간다
bgs k-2 안보고끝남 k2 idle 1    # 아무도 보지 않는 동안 끝났다
bgs k-3 앞선턴표시 k3 idle 1    # 표시가 앞선 턴의 것이다 (hook 없이 끝난 턴)
hk k-1 stop ',"hook_event_name":"Stop"'
[[ "$(cat "$W/k1" 2>/dev/null)" =~ ^[0-9]+$ ]] && ok 'hook watched: 보고 있는 완료는 끝난 시각을 남김' || bad "hook watched: 보고 있는 완료 — $(cat "$W/k1" 2>&1)"
hk k-2 stop ',"hook_event_name":"Stop"'
[[ -f "$W/k2" && ! -s "$W/k2" ]] && ok 'hook watched: 보지 않는 완료는 빈 파일' || bad "hook watched: 보지 않는 완료 — $(ls -l "$W" 2>&1)"
printf '%s\n' $((now - 500)) > "$W/k3"
: > "$W/dead"
bgs k-1 막나감 k1 idle 1
out=$(aw sessions)
[[ -z "$(row "$out" k-1)" && "$(sf k1 1)|$(sf k1 3)" == 'done|1' ]] \
    && ok 'hook watched: 끝나자마자 나가도(요약이 못 봄) 확인함이 되어 숨음' || bad "hook watched: 끝나자마자 나감 — $(cat "$S/bg-k1")"
[[ "$(row "$out" k-2)" == $'done\tk-2' && "$(sf k2 3)" == 0 ]] \
    && ok 'hook watched: 보지 않는 동안 끝난 세션은 확인하지 않은 완료로 보임' || bad "hook watched: 안 보고 끝남 — $(cat "$S/bg-k2")"
[[ "$(row "$out" k-3)" == $'done\tk-3' && "$(sf k3 3)" == 0 ]] \
    && ok 'hook watched: 완료보다 오래된 표시(앞선 턴)는 쓰지 않음' || bad "hook watched: 앞선 턴 표시 — $(cat "$S/bg-k3")"
[[ ! -e "$W/dead" && -e "$W/k1" ]] && ok 'hook watched: 끝난 세션의 표시는 지우고 살아 있는 세션 것은 둠' || bad "hook watched: 표시 정리 — $(ls "$W")"
hk k-1 prompt ',"hook_event_name":"UserPromptSubmit","prompt":"다음 요청"'
[[ -f "$W/k1" && ! -s "$W/k1" ]] && ok 'hook watched: 새 턴이 시작되면 비움' || bad "hook watched: prompt — $(cat "$W/k1" 2>&1)"
bgs k-1 막나감 k1 idle
hk k-1 interrupt ',"hook_event_name":"Interrupt"'
[[ "$(cat "$W/k1")" =~ ^[0-9]+$ ]] && ok 'hook watched: 중단(interrupt)도 남김' || bad "hook watched: interrupt — $(cat "$W/k1" 2>&1)"
: > "$W/k1"
hk k-1 fail ',"hook_event_name":"StopFailure"'
[[ "$(cat "$W/k1")" =~ ^[0-9]+$ ]] && ok 'hook watched: 실패(fail)도 남김' || bad "hook watched: fail — $(cat "$W/k1" 2>&1)"
: > "$W/k1"
hk k-1 stop ',"hook_event_name":"SubagentStop","agent_id":"a1"'
[[ ! -s "$W/k1" ]] && ok 'hook watched: 서브에이전트 이벤트는 무시' || bad 'hook watched: 서브에이전트 이벤트로 표시를 남김'
# 백그라운드가 아닌 세션(psmux 밖의 보통 세션)과 세션 파일이 없는 세션은 남기지 않는다
printf '{"sessionId":"n-1","name":"보통","cwd":"C:\\\\w","kind":"interactive","jobId":"n1"}\n' > "$H/.claude/sessions/n-1.json"
hk n-1 stop ',"hook_event_name":"Stop"'; hk n-9 stop ',"hook_event_name":"Stop"'
[[ ! -e "$W/n1" && "$(ls "$W" | grep -v '\.w$')" == $'k1\nk2\nk3' ]] && ok 'hook watched: 백그라운드가 아닌 세션·모르는 세션은 남기지 않음' || bad "hook watched: 남기면 안 됨 — $(ls "$W")"
# CLAUDE_PID가 있으면 그 세션 파일(<pid>.json)에서 찾는다. 예전 id(formerNames)로는 찾지 않는다
printf '{"pid":777,"sessionId":"k-5","cwd":"C:\\\\w","kind":"bg","jobId":"k5","status":"idle","formerNames":[{"name":"x","sessionId":"k-old"}]}\n' > "$H/.claude/sessions/777.json"
printf '{"session_id":"k-5","hook_event_name":"Stop"}' | env -u TMUX_PANE -u TMUX CLAUDE_PID=777 HOME="$H" bash "$src/agentmon-hook.sh" stop
[[ "$(cat "$W/k5" 2>/dev/null)" =~ ^[0-9]+$ ]] && ok 'hook watched: CLAUDE_PID의 세션 파일' || bad "hook watched: CLAUDE_PID — $(ls "$W")"
rm -f "$W/k5"; hk k-old stop ',"hook_event_name":"Stop"'
[[ ! -e "$W/k5" ]] && ok 'hook watched: 예전 세션 id로는 찾지 않음' || bad 'hook watched: 예전 id로 표시를 남김'
# psmux 창 안의 세션은 지금처럼 창의 상태 파일만 남긴다
printf '{"session_id":"k-5","cwd":"C:\\\\w","hook_event_name":"Stop"}' | env -u CLAUDE_PID TMUX_PANE=%7 TMUX=/tmp/psmux-100/default,1,0 HOME="$H" bash "$src/agentmon-hook.sh" stop
[[ "$(cut -f1,4 "$S/100-7" 2>/dev/null)" == $'done\tk-5' && ! -e "$W/k5" ]] && ok 'hook watched: psmux 창 안에서는 창의 상태만 남김' || bad "hook watched: psmux 창 안 — $(cat "$S/100-7" 2>&1) / $(ls "$W")"

# ---------------------------------------------------------------- agentmon: 상태를 잃지 않기·확인 표시(ack)

# 데몬 목록(roster.json)이 있는 HOME: r1은 살아 있는 작업, zz는 목록에 없는 끝난 작업
H="$tmp/ar"; S="$H/.claude/agentmon/state"; W="$H/.claude/agentmon/watched"
mkdir -p "$S" "$W" "$H/.claude/sessions" "$H/.claude/daemon"
ar() { HOME="$H" PATH="$tmp/bin:$PATH" bash "$src/agentmon.sh" "$@" 2>&1; }
bgs r-1 살아있음 r1 idle 1
bgs r-2 작업중 r2 busy 1
printf '{"sessionId":"a-1","name":"창세션","cwd":"C:\\\\w"}\n' > "$H/.claude/sessions/a-1.json"
printf '{"workers":{"r1":{"dispatch":{"short":"r1"}},"r2":{"dispatch":{"short":"r2"}}}}\n' > "$H/.claude/daemon/roster.json"
touch -d "@$((now - 100))" "$H/.claude/daemon/roster.json"
printf 'done\t%s\t0\tr-1\tC:\\w\t-\t-\n' "$now" > "$S/bg-r1"
printf 'done\t%s\t0\tz-1\tC:\\w\t-\t-\n' "$now" > "$S/bg-zz"
printf 'done\t%s\t0\ta-1\tC:\\w\t창 프롬프트\t-\n' "$now" > "$S/100-1"
: > "$W/zz"; : > "$W/zz.w"; : > "$W/r1"
# 세션 파일이 한 번 안 읽혀도(Claude Code가 다시 쓰는 도중) 데몬 목록에 있는 작업의 상태·표시는 지우지 않는다
mv "$H/.claude/sessions/r-1.json" "$tmp/r-1.hold"; ar summary > /dev/null; mv "$tmp/r-1.hold" "$H/.claude/sessions/r-1.json"
[[ "$(cut -f1,3 "$S/bg-r1" 2>/dev/null)" == $'done\t0' && -e "$W/r1" ]] \
    && ok 'agentmon 상태 유지: 세션 파일을 한 번 못 읽어도 살아 있는 작업의 상태·표시는 둠' || bad "agentmon 상태 유지: 세션 파일 못 읽음 — $(ls "$S" "$W")"
[[ ! -e "$S/bg-zz" && ! -e "$W/zz" && ! -e "$W/zz.w" ]] && ok 'agentmon 상태 유지: 데몬 목록에 없는 끝난 작업의 상태·표시는 지움' || bad "agentmon 상태 유지: 끝난 작업 — $(ls "$S" "$W")"
has "$(ar summary)" 'done 2' 'agentmon 상태 유지: 다시 읽히면 확인하지 않은 완료 그대로 (r1·창세션)'
# 1.28.0까지의 형식(상태 파일의 대기 이유 칸에 w<본 시각>)이 남아 있어도 그대로 읽는다
printf 'done\t%s\t0\tr-1\tC:\\w\t-\tw%s\n' "$now" "$now" > "$S/bg-r1"; rm -f "$W/r1"
[[ "$(row "$(ar sessions)" r-1)" == $'done\tr-1' ]] && ok 'agentmon 상태 유지: 예전 형식(w 칸)의 상태 파일도 읽음' || bad "agentmon 상태 유지: 예전 형식 — $(cat "$S/bg-r1")"
# ack: 열지 않고 확인한 것으로 표시 (목록 화면의 Space와 같은 동작)
out=$(ar ack bg-r1); rc=$?
[[ $rc == 0 && "$(cut -f1,3 "$S/bg-r1")" == $'done\t1' ]] && has "$out" '확인한 것으로 표시했습니다' 'agentmon ack: 백그라운드 세션의 완료를 확인함으로 표시' || bad "agentmon ack: bg — rc=$rc $out / $(cat "$S/bg-r1")"
[[ -z "$(row "$(ar sessions)" r-1)" ]] && has "$(ar list --all)" '살아있음' 'agentmon ack: 표시한 세션은 숨고 list --all에는 나옴' || bad 'agentmon ack: 표시한 뒤에도 목록에 있음'
out=$(ar ack bg-r1); rc=$?
[[ $rc == 1 ]] && has "$out" '이미 확인한' 'agentmon ack: 이미 확인한 세션' || bad "agentmon ack: 이미 확인 — rc=$rc $out"
out=$(ar ack bg-r2); rc=$?
[[ $rc == 1 && "$(cut -f1,3 "$S/bg-r2")" == $'working\t0' ]] && has "$out" '완료·실패 세션만' 'agentmon ack: 작업 중인 세션은 표시하지 않음' || bad "agentmon ack: 작업 중 — rc=$rc $out"
out=$(ar ack 100-1); rc=$?
[[ $rc == 0 && "$(cut -f1,3,6 "$S/100-1")" == $'done\t1\t창 프롬프트' ]] && ok 'agentmon ack: 창의 세션도 표시 (프롬프트 칸은 그대로)' || bad "agentmon ack: 창 — rc=$rc $out / $(cat "$S/100-1")"
ar ack bg-none > /dev/null 2>&1; [[ $? == 2 ]] && ok 'agentmon ack: 없는 행은 실패(2)' || bad 'agentmon ack: 없는 행'
hasnt "$(ar summary)" 'done' 'agentmon ack: 표시한 완료는 요약에서 빠짐'
[[ -z "$(ls -A "$S" | grep '^\.')" ]] && ok 'agentmon ack: 임시 파일이 남지 않음' || bad "agentmon ack: 임시 파일 — $(ls -A "$S")"
has "$(ar --help)" 'agentmon.sh ack' 'agentmon --help: 머리 주석 끝까지 (ack·sessions·환경 변수)'
has "$(ar --help)" 'Windows Git Bash + psmux' 'agentmon --help: 마지막 줄까지'

echo
echo "합계: PASS $pass, FAIL $fail"
((fail == 0))
