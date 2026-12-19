#!/usr/bin/env bash
# worklog의 이력 기록기. Claude Code hook이 이벤트마다 불러, 사용자 요청 하나를 한 행으로 보이도록
# ~/.claude/worklog/<날짜>.log 에 줄을 덧붙인다. worklog.sh가 같은 요청의 줄을 행 하나로 합쳐 보여 준다.
#
# 사용: worklog-hook.sh <prompt|need|tool|toolfail|resume|stop|fail|interrupt>   (stdin: hook JSON)
#   prompt     UserPromptSubmit   → 요청 시작 (req, 내용: 요청 요약). 사용자가 쓴 요청만 친다. teammate 메시지·
#                                   백그라운드 작업 알림처럼 사람이 쓰지 않은 프롬프트로 시작된 턴은 적지 않는다
#   need       PreToolUse(AskUserQuestion·ExitPlanMode)·PermissionRequest·Elicitation → 승인 대기 (need)
#   tool       PostToolUse        → 승인 대기였으면 다시 진행 (resume). Bash·PowerShell이면 명령 수를,
#                                   git commit이면 커밋을 요청 파일에 센다 (이력에는 줄을 남기지 않는다)
#   toolfail   PostToolUseFailure → 승인 대기였으면 다시 진행. Bash·PowerShell이면 실패한 명령으로 센다
#   resume     PermissionDenied   → 승인 대기였으면 다시 진행
#   stop       Stop               → 요청 완료 (done)
#   fail       StopFailure        → 오류로 멈춤 (fail)
#   interrupt  Interrupt          → 사용자가 중단 (stop)
#
# 줄 형식 (탭 구분): 시각(epoch)  session_id  cwd  종류  내용
#   종류: req(내용: 요청 요약) need(승인 이유) resume done·fail·stop(내용: 결과 · 걸린 시간 · 명령 수 · 커밋)
#   1.15.0까지 쓰던 종류(cmd cmdfail commit task_start task_done, 요청 없이 남긴 need·done)도 worklog.sh가 읽는다
# 진행 중인 요청은 ~/.claude/worklog/sess/<세션 id>.req 에 둔다: 첫 줄 "시작 epoch\t요약", 그 뒤로 명령마다
# c(성공)·f(실패)·m\t<커밋 메시지 첫 줄> 한 줄씩 덧붙인다 (async hook이 겹쳐도 센 값을 잃지 않게 덧붙이기만 한다).
# 요청 파일이 없을 때(요청이 끝난 뒤 사람이 쓰지 않은 프롬프트로 시작된 턴)의 이벤트는 적지 않는다.
# 세션마다 ~/.claude/worklog/sess/<세션 id>.work 에 그 세션의 현황(worklog 화면의 현황 칸과 같은 내용) 다섯 줄을 둔다.
# agentmon이 popup NOTE로 쓴다 (이력 파일을 읽으면 popup이 느려진다):
#   1 마지막 요청 요약  2 마지막 긴 요청 요약(10글자 넘는 것)   (둘 다 마크다운 머리 기호를 뺀 것)
#   3 상태\t결과 (req\t / need\t승인 대기: <이유> / done·fail·stop\t<결과 · 걸린 시간 · 명령 수 · 커밋>)
#   4 마지막 요청 시작 epoch  5 날짜(YYYY-MM-DD)\t그날 요청 수
# 처음 쓸 때(.work가 없거나 1.25.0이 남긴 두 줄짜리)는 오늘 이력에서 그 세션의 긴 요청과 요청 수를 한 번 찾아 채운다.
# 같은 승인 요청에 hook이 여러 번 오므로(PreToolUse 뒤 PermissionRequest), 세션의 마지막 종류가 need이고
# 60초 안이면 다시 적지 않는다 (~/.claude/worklog/sess/<세션 id>.last). 서브에이전트의 이벤트는 적지 않는다.
# worklog를 설치하지 않았으면(~/.claude/scripts/worklog.sh 없음) 아무것도 하지 않는다.
# hook마다 불리므로 bash 내장 기능만 쓴다 (Windows에서 외부 프로그램 실행이 느리다). 항상 0으로 끝난다.

LC_CTYPE=C.UTF-8

[[ -f "$HOME/.claude/scripts/worklog.sh" ]] || exit 0

ev=${1:-}
dir="$HOME/.claude/worklog"
sdir="$dir/sess"

json=
IFS= read -r -d '' json

# JSON 문자열 필드 하나를 V에 꺼낸다 (없으면 빈 값). \" 와 \\ 를 풀어 준다.
field() {
    V=
    if [[ $json =~ \"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*)\" ]]; then
        V=${BASH_REMATCH[1]}
        V=${V//\\\\/\\}
        V=${V//\\\"/\"}
    fi
}

# 길 수 있는 문자열 필드의 앞부분을 한 줄로 V에 꺼낸다 (키 뒤 600자에만 정규식을 쓰고 120자까지 남긴다).
# $2를 주면 json 대신 그 문자열에서 찾는다
field_head() {
    V=
    local src=${2-$json}
    local s=${src#*\"$1\"}
    [[ "$s" == "$src" ]] && return
    s=${s:0:600}
    [[ $s =~ ^[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*) ]] || return
    s=${BASH_REMATCH[1]}
    clean_line "$s"
}

# JSON 문자열 조각을 한 줄로 V에 담는다: 줄바꿈·탭은 공백으로, 이스케이프를 풀고, 120자까지
clean_line() {
    local s=$1
    s=${s//\\n/ }; s=${s//\\r/ }; s=${s//\\t/ }
    s=${s//\\\\/\\}; s=${s//\\\"/\"}
    s=${s//[[:cntrl:]]/ }
    while [[ "$s" == *'  '* ]]; do s=${s//  / }; done
    s=${s# }; s=${s% }
    V=${s:0:120}
}

# 승인 요청의 이유를 V에 담는다 (agentmon-hook.sh의 need_reason과 같은 규칙)
need_reason() {
    local e tool
    field hook_event_name; e=$V
    field tool_name; tool=$V
    V=
    case "$e" in
        PreToolUse|PermissionRequest)
            case "$tool" in
                AskUserQuestion) V='질문' ;;
                ExitPlanMode) V='계획 승인' ;;
                Bash|PowerShell) field_head command; V="$tool 권한: $V" ;;
                Edit|Write|MultiEdit|NotebookEdit|Read)
                    field file_path; [[ -n "$V" ]] || field notebook_path
                    V=${V//\\//}; V="$tool 권한: ${V##*/}"
                    ;;
                WebFetch) field url; V="WebFetch 권한: $V" ;;
                mcp__*) tool=${tool#mcp__}; V="${tool/__/:} 권한" ;;
                ?*) V="$tool 권한" ;;
            esac
            ;;
        Elicitation) field mcp_server_name; V="MCP 입력 요청${V:+: $V}" ;;
    esac
    V=${V%: }
}

# git commit 명령의 메시지 첫 줄을 V에 담는다 (-m "…", -m '…', heredoc). 못 찾으면 빈 값
commit_message() {
    V=
    local c=$1
    if [[ $c =~ \<\<-?[[:space:]]*(\'|\\\")?EOF(\'|\\\")?\\n([^\\]*) ]]; then
        clean_line "${BASH_REMATCH[3]}"
    elif [[ $c =~ -m[[:space:]]*\\\"(([^\"\\]|\\[^\"])*)\\\" ]]; then
        clean_line "${BASH_REMATCH[1]}"
    elif [[ $c =~ -m[[:space:]]*\'([^\']*)\' ]]; then
        clean_line "${BASH_REMATCH[1]}"
    fi
}

# 사용자가 쓴 요청의 요약(한 줄, 120자까지)을 V에 담는다. 사람이 쓰지 않은 프롬프트면 빈 값
request_summary() {
    field_head prompt
    local p=$V name= args=
    case "$p" in
        'Another Claude session sent a message'*|'<teammate-message'*|'<task-notification'*|\
        '[SYSTEM NOTIFICATION'*|'<system-reminder'*|'<local-command'*|'Caveat:'*)
            V= ;;
        '<command-name>'*|'<command-message>'*)
            # 슬래시 커맨드 기록이면 "/이름 인자"로 줄인다
            [[ $p =~ \<command-name\>([^<]*)\</command-name\> ]] && name=${BASH_REMATCH[1]}
            [[ $p =~ \<command-args\>([^<]*) ]] && args=${BASH_REMATCH[1]}
            name=${name# }; name=${name% }; args=${args# }; args=${args% }
            V="$name${args:+ $args}"
            ;;
    esac
}

# 초 → V ("13초", "2분 13초", "1시간 5분")
dur() {
    local s=$1 m
    if ((s < 60)); then V="${s}초"
    elif ((s < 3600)); then V="$((s / 60))분"; ((s % 60)) && V+=" $((s % 60))초"
    else V="$((s / 3600))시간"; m=$(( (s % 3600) / 60 )); ((m)) && V+=" ${m}분"
    fi
    return 0
}

# 요청 파일을 읽어 결과 요약을 V에 담는다: "<결과> · 2분 13초 · 명령 5 (실패 1) · 커밋 1: <메시지>"
request_result() {
    local out=$1 st= line n=0 nf=0 nm=0 msg=
    {
        IFS=$'\t' read -r st _
        while IFS= read -r line; do
            case "$line" in
                c) ((n += 1)) ;;
                f) ((n += 1, nf += 1)) ;;
                m*) ((n += 1, nm += 1)); msg=${line#m}; msg=${msg#$'\t'} ;;
            esac
        done
    } < "$req"
    if [[ "$st" =~ ^[0-9]+$ ]] && ((now >= st)); then dur $((now - st)); out+=" · $V"; fi
    if ((n)); then out+=" · 명령 $n"; ((nf)) && out+=" (실패 $nf)"; fi
    if ((nm)); then out+=" · 커밋 $nm"; [[ -n "$msg" ]] && out+=": $msg"; fi
    V=$out
}

field agent_id
[[ -z "$V" ]] || exit 0
field session_id; sid=$V
[[ "$sid" =~ ^[A-Za-z0-9-]+$ ]] || exit 0
field cwd; cwd=${V//$'\t'/ }
printf -v now '%(%s)T' -1

last="$sdir/$sid.last"
req="$sdir/$sid.req"
lkind= lt=
[[ -f "$last" ]] && read -r lkind lt < "$last"

# 이력에 한 줄을 덧붙이고 마지막 종류를 적어 둔다
emit() {
    local text=${2//$'\t'/ } day
    printf -v day '%(%Y-%m-%d)T' "$now"
    [[ -d "$sdir" ]] || mkdir -p "$sdir" 2>/dev/null || exit 0
    printf '%s\t%s\t%s\t%s\t%s\n' "$now" "$sid" "${cwd:--}" "$1" "$text" >> "$dir/$day.log" 2>/dev/null
    printf '%s %s\n' "$1" "$now" > "$last" 2>/dev/null
}

# 요청 요약을 다듬어 V에 담는다: 마크다운 머리 기호(#, ##, -, *, >, 1.)만인 낱말과 `·** 를 빼고 공백을 하나로
# (worklog.sh·agentmon.sh의 clean_text와 같다)
clean_text() {
    local s=${1//\`/} w out=
    local -a ws
    s=${s//\*\*/}
    read -ra ws <<< "$s"
    for w in "${ws[@]}"; do
        [[ "$w" =~ ^(#+|[-*>+]|[0-9]+\.)$ ]] && continue
        out+="${out:+ }$w"
    done
    V=$out
}

work="$sdir/$sid.work"
W_LAST= W_LONG= W_STX= W_T= W_DN=

# .work 다섯 줄을 W_*에 읽는다
work_read() {
    W_LAST= W_LONG= W_STX= W_T= W_DN=
    [[ -f "$work" ]] || return 1
    { IFS= read -r W_LAST; IFS= read -r W_LONG; IFS= read -r W_STX; IFS= read -r W_T; IFS= read -r W_DN; } < "$work"
    return 0
}

work_write() {
    printf '%s\n%s\n%s\n%s\n%s\n' "$W_LAST" "$W_LONG" "$W_STX" "$W_T" "$W_DN" > "$work" 2>/dev/null
}

# 현황의 상태 줄만 바꾼다 ($1=상태 $2=결과). 요청 요약이 없으면(.work가 없던 세션) 두지 않는다
work_state() {
    work_read || return 0
    [[ -n "$W_LAST" ]] || return 0
    W_STX="$1"$'\t'"${2//$'\t'/ }"
    work_write
}

# 요청을 닫는다: 결과 줄을 남기고 요청 파일을 지운다
close_request() {
    request_result "$2"
    emit "$1" "$V"
    work_state "$1" "$V"
    rm -f "$req" 2>/dev/null
}

if [[ "$ev" == prompt ]]; then
    request_summary
    [[ -n "$V" ]] || exit 0
    summary=${V//$'\t'/ }
    # 앞 요청이 닫히지 않았으면(작업 중에 이어 보낸 요청 등) 먼저 닫는다
    [[ -f "$req" ]] && close_request done '다음 요청으로 이어짐'
    emit req "$summary"
    printf '%s\t%s\n' "$now" "$summary" > "$req" 2>/dev/null
    # 세션 현황: 마지막 요청과 마지막 긴 요청("응"처럼 짧은 답이면 앞선 긴 요청을 함께 보이려고), 상태, 그날 요청 수
    printf -v day '%(%Y-%m-%d)T' "$now"
    if work_read && [[ "$W_DN" == *$'\t'* ]]; then
        if [[ "${W_DN%%$'\t'*}" == "$day" && "${W_DN#*$'\t'}" =~ ^[0-9]+$ ]]; then n=${W_DN#*$'\t'}; else n=0; fi
    else
        # 처음(.work가 없거나 1.25.0이 남긴 두 줄짜리): 오늘 이력에서 이 세션의 요청 수와 마지막 긴 요청을 찾는다
        # (방금 남긴 req 줄도 센다)
        n=-1
        if [[ -f "$dir/$day.log" ]]; then
            mapfile -t lines < "$dir/$day.log"
            for line in "${lines[@]}"; do
                [[ "$line" == *$'\t'"$sid"$'\t'*$'\treq\t'* ]] || continue
                ((n++))
                clean_text "${line#*$'\treq\t'}"
                ((${#V} > 10)) && W_LONG=$V
            done
        fi
        ((n < 0)) && n=0
    fi
    clean_text "$summary"
    if [[ -n "$V" ]]; then
        ((${#V} > 10)) && W_LONG=$V
        W_LAST=$V W_STX=$'req\t' W_T=$now W_DN="$day"$'\t'$((n + 1))
        work_write
    fi
    exit 0
fi

# 요청 밖의 턴은 적지 않는다
[[ -f "$req" ]] || exit 0

case "$ev" in
    need)
        if [[ "$lkind" == need && "$lt" =~ ^[0-9]+$ ]] && ((now - lt < 60)); then exit 0; fi
        need_reason
        emit need "$V"
        work_state need "승인 대기${V:+: $V}"
        ;;
    tool|toolfail|resume)
        [[ "$lkind" == need ]] && { emit resume ''; work_state req ''; }
        [[ "$ev" == resume ]] && exit 0
        field tool_name
        [[ "$V" == Bash || "$V" == PowerShell ]] || exit 0
        field_head command; cmd=$V
        if [[ "$ev" == toolfail ]]; then
            printf 'f\n' >> "$req" 2>/dev/null
        elif [[ "$cmd" =~ (^|[\;\&\|[:space:]])git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+commit([[:space:]]|$) \
                && "$cmd" != *--dry-run* ]]; then
            s=${json#*\"command\"}; s=${s:0:2000}
            commit_message "$s"
            printf 'm\t%s\n' "${V//$'\t'/ }" >> "$req" 2>/dev/null
        else
            printf 'c\n' >> "$req" 2>/dev/null
        fi
        ;;
    stop) close_request done '완료' ;;
    fail)
        field_head error; [[ -n "$V" ]] || field_head error_type
        close_request fail "오류로 멈춤${V:+: $V}"
        ;;
    interrupt) close_request stop '사용자가 중단' ;;
esac
exit 0
