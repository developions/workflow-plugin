#!/usr/bin/env bash
# agentmon의 상태 기록기. Claude Code hook이 이벤트마다 불러, 이 세션이 떠 있는 psmux 창(pane)의
# 상태를 ~/.claude/agentmon/state/<서버 pid>-<pane 번호> 한 줄로 남긴다. agentmon.sh가 이 파일을 읽는다.
# psmux는 세션마다 서버를 따로 띄우고 pane 번호(%2)를 서버마다 새로 매기므로, 서버 pid로 세션을 구분한다.
#
# 사용: agentmon-hook.sh <start|prompt|need|resume|stop|fail|interrupt|end|agent-start|agent-stop>   (stdin: hook JSON)
#   start      SessionStart          → idle
#   prompt     UserPromptSubmit      → working (백그라운드 에이전트가 보고해 메인이 다시 일할 때도 온다)
#   need       PermissionRequest·Elicitation·Notification(permission_prompt 등)·
#              PreToolUse(AskUserQuestion·ExitPlanMode) → need
#   resume     PostToolUse·PostToolUseFailure·PermissionDenied → need였으면 working (서브에이전트 이벤트는 무시)
#   stop       Stop                  → done. 백그라운드 서브에이전트나 일하는 teammate가 있으면 working
#   agent-start  SubagentStart        → 도는 에이전트로 표시 (teammate는 메시지를 받을 때마다 온다)
#   agent-stop   SubagentStop·TeammateIdle → 표시를 지운다. 메인이 에이전트 때문에 working으로 남아 있었고
#                                     이제 도는 에이전트가 없으면 done
#   fail       StopFailure           → fail
#   interrupt  Interrupt             → idle
#   end        SessionEnd            → 파일 삭제
#
# 줄 형식 (탭 구분): 상태  바뀐시각(epoch)  확인여부(0/1)  session_id  cwd  마지막 프롬프트  대기 이유
#   마지막 프롬프트: UserPromptSubmit의 prompt 앞부분 (줄바꿈·탭은 공백으로). 같은 세션이면 다른 이벤트에도 이어 남긴다
#   대기 이유: need일 때만 (Bash 권한: git push … · 질문 · 계획 승인 · MCP 입력 요청)
#   빈 값은 -로 쓴다 (read는 탭이 이어지면 하나로 합쳐 빈 칸을 건너뛴다)
# 도는 에이전트: <상태 파일>.agents/<agent_id> (내용은 시작 시각). in-process teammate는 메인과 같은 pane의
# 프로세스라 pane으로 묶는다. 대기(idle) 중인 teammate는 Stop의 background_tasks에 running으로 남으므로
# teammate는 이 표시로만 센다. AGENT_STALE(1800)초 넘은 표시는 끝을 놓친 것으로 보고 지운다.
# .agents/.wait: Stop 때 에이전트 때문에 done 대신 working으로 둔 표시
# psmux 밖(TMUX_PANE 없음)이면 창의 상태는 남기지 않는다. 다만 백그라운드 세션(claude --bg·claude agents로 띄운 세션.
# 세션 파일에 kind "bg")이면 턴이 끝날 때(stop·fail·interrupt) 그 완료를 누가 보고 있었는지를
# ~/.claude/agentmon/watched/<jobId>에 남긴다: 보고 있었으면(세션 파일에 "unwatched":true가 없음) 끝난 시각(epoch),
# 아니면 빈 파일. 새 턴이 시작되면(prompt) 비운다. agentmon.sh의 bg_row가 읽어, 보고 있던 완료인데 지금은 아무도
# 보고 있지 않으면 확인한 것으로 친다 (끝나자마자 나가도, 상태줄 요약이 돌지 않아도 된다). 서브에이전트 이벤트는 무시한다.
# agentmon을 설치하지 않았으면 아무것도 하지 않는다.
# hook마다 불리므로 bash 내장 기능만 쓴다 (Windows에서 외부 프로그램 실행이 느리다). 항상 0으로 끝난다.

# 프롬프트를 글자 단위로 자르도록 (LANG이 없으면 바이트로 잘라 한글이 깨진다)
LC_CTYPE=C.UTF-8

pane=${TMUX_PANE#%}
if [[ ! "$pane" =~ ^[0-9]+$ ]]; then
    # psmux 밖: 백그라운드 세션이면 이 완료를 누가 보고 있었는지만 남긴다 (위 설명)
    case "${1:-}" in stop|fail|interrupt|prompt) ;; *) exit 0 ;; esac
    [[ -f "$HOME/.claude/scripts/agentmon.sh" ]] || exit 0
    json=
    IFS= read -r -d '' json
    [[ $json =~ \"agent_id\"[[:space:]]*:[[:space:]]*\"[^\"] ]] && exit 0
    [[ $json =~ \"session_id\"[[:space:]]*:[[:space:]]*\"([A-Za-z0-9-]+)\" ]] || exit 0
    sid=${BASH_REMATCH[1]}
    # 이 세션의 세션 파일(~/.claude/sessions/<claude pid>.json)을 찾는다. CLAUDE_PID가 있으면 그 파일부터 본다.
    # 맨 앞의 sessionId가 지금 id다 (뒤의 formerNames에는 예전 id가 있다)
    files=()
    [[ "${CLAUDE_PID:-}" =~ ^[0-9]+$ ]] && files+=("$HOME/.claude/sessions/$CLAUDE_PID.json")
    files+=("$HOME/.claude/sessions"/*.json)
    C=
    for f in "${files[@]}"; do
        [[ -f "$f" ]] || continue
        C=
        IFS= read -r -d '' C < "$f"
        [[ $C =~ \"sessionId\"[[:space:]]*:[[:space:]]*\"([^\"]*)\" && "${BASH_REMATCH[1]}" == "$sid" ]] && break
        C=
    done
    [[ $C =~ \"kind\"[[:space:]]*:[[:space:]]*\"bg\" ]] || exit 0
    [[ $C =~ \"jobId\"[[:space:]]*:[[:space:]]*\"([A-Za-z0-9_-]+)\" ]] || exit 0
    wdir="$HOME/.claude/agentmon/watched"
    wf="$wdir/${BASH_REMATCH[1]}"
    if [[ "$1" == prompt ]]; then
        [[ -s "$wf" ]] && : > "$wf" 2>/dev/null
        exit 0
    fi
    [[ -d "$wdir" ]] || mkdir -p "$wdir" 2>/dev/null || exit 0
    if [[ $C =~ \"unwatched\"[[:space:]]*:[[:space:]]*true ]]; then
        : > "$wf" 2>/dev/null
    else
        printf -v now '%(%s)T' -1
        printf '%s\n' "$now" > "$wf" 2>/dev/null
    fi
    exit 0
fi
# 서버 pid: psmux는 소켓 경로(/tmp/psmux-<pid>/default,...), tmux는 둘째 칸 (agentmon.sh server_of_env와 같다)
if [[ "${TMUX:-}" =~ psmux-([0-9]+)/ ]]; then srv=${BASH_REMATCH[1]}
elif [[ "${TMUX:-}" =~ ^[^,]*,([0-9]+), ]]; then srv=${BASH_REMATCH[1]}
else exit 0
fi
[[ -f "$HOME/.claude/scripts/agentmon.sh" ]] || exit 0

ev=${1:-}
dir="$HOME/.claude/agentmon/state"
file="$dir/$srv-$pane"
adir="$file.agents"
AGENT_STALE=1800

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

# 길 수 있는 문자열 필드(프롬프트·명령)의 앞부분을 한 줄로 V에 꺼낸다. 정규식은 키 뒤 600자에만 쓰고
# (붙여넣은 긴 프롬프트도 느려지지 않게), 줄바꿈·탭은 공백으로 바꾸고 120자까지만 남긴다
field_head() {
    V=
    local s=${json#*\"$1\"}
    [[ "$s" == "$json" ]] && return
    s=${s:0:600}
    [[ $s =~ ^[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*) ]] || return
    s=${BASH_REMATCH[1]}
    s=${s//\\n/ }; s=${s//\\r/ }; s=${s//\\t/ }
    s=${s//\\\\/\\}; s=${s//\\\"/\"}
    s=${s//[[:cntrl:]]/ }
    while [[ "$s" == *'  '* ]]; do s=${s//  / }; done
    s=${s# }
    V=${s:0:120}
}

# need의 이유를 V에 담는다
need_reason() {
    local ev tool
    field hook_event_name; ev=$V
    field tool_name; tool=$V
    V=
    case "$ev" in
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
        Notification)
            field notification_type
            case "$V" in
                elicitation_dialog) V='MCP 입력 요청' ;;
                *) V='권한 요청' ;;
            esac
            ;;
    esac
    V=${V%: }
    V=${V//$'\t'/ }
}

# 도는 서브에이전트·teammate가 있으면 0을 돌려준다
#   1) agent-start로 남긴 표시 (오래된 것은 지운다)
#   2) Stop 입력의 background_tasks에 status가 running인 subagent (표시를 놓쳤을 때를 대비)
agents_running() {
    local f t now s obj
    printf -v now '%(%s)T' -1
    for f in "$adir"/*; do
        [[ -f "$f" ]] || continue
        t=; read -r t < "$f" 2>/dev/null
        if [[ "$t" =~ ^[0-9]+$ ]] && ((now - t < AGENT_STALE)); then return 0; fi
        rm -f "$f" 2>/dev/null
    done
    s=${json#*\"background_tasks\"}
    [[ "$s" == "$json" ]] && return 1
    [[ $s =~ ^[[:space:]]*:[[:space:]]*\[[[:space:]]*\] ]] && return 1
    while [[ $s =~ \{([^{}]*)\} ]]; do
        obj=${BASH_REMATCH[1]}
        s=${s#*"${BASH_REMATCH[0]}"}
        [[ $obj =~ \"type\"[[:space:]]*:[[:space:]]*\"subagent\" && $obj =~ \"status\"[[:space:]]*:[[:space:]]*\"running\" ]] && return 0
        [[ $s =~ ^[[:space:]]*\] ]] && break
    done
    return 1
}

# 에이전트 표시만 바꾸는 이벤트
case "$ev" in
    agent-start|agent-stop)
        field agent_id; aid=$V
        [[ "$aid" =~ ^[A-Za-z0-9@._-]+$ ]] || exit 0
        if [[ "$ev" == agent-start ]]; then
            [[ -d "$adir" ]] || mkdir -p "$adir" 2>/dev/null || exit 0
            printf -v now '%(%s)T' -1
            printf '%s\n' "$now" > "$adir/$aid" 2>/dev/null
            exit 0
        fi
        rm -f "$adir/$aid" 2>/dev/null
        [[ -f "$adir/.wait" ]] || exit 0
        json=   # SubagentStop의 background_tasks에는 끝나는 그 에이전트가 아직 running으로 있다
        agents_running && exit 0
        rm -f "$adir/.wait" 2>/dev/null
        ;;
esac

cur= ct= cseen= csid= ccwd= cprompt=
[[ -f "$file" ]] && IFS=$'\t' read -r cur ct cseen csid ccwd cprompt _ < "$file"
[[ "$cprompt" == - ]] && cprompt=

case "$ev" in
    start) rm -rf "$adir" 2>/dev/null; new=idle ;;
    prompt) rm -f "$adir/.wait" 2>/dev/null; new=working ;;
    need) new=need ;;
    resume)
        [[ "$cur" == need ]] || exit 0
        field agent_id
        [[ -z "$V" ]] || exit 0
        new=working
        ;;
    stop)
        if agents_running; then
            [[ -d "$adir" ]] || mkdir -p "$adir" 2>/dev/null
            : > "$adir/.wait" 2>/dev/null
            new=working
        else
            rm -f "$adir/.wait" 2>/dev/null
            new=done
        fi
        ;;
    agent-stop)
        # 메인이 에이전트를 기다리며 working으로 남아 있던 경우만 done으로 바꾼다
        [[ "$cur" == working ]] || exit 0
        new=done
        ;;
    fail) new=fail ;;
    interrupt) new=idle ;;
    end) rm -f "$file" 2>/dev/null; rm -rf "$adir" 2>/dev/null; exit 0 ;;
    *) exit 0 ;;
esac

# 같은 상태가 다시 오면 바뀐 시각을 그대로 둔다 (대기 순서가 유지되도록).
# 작업 중에 프롬프트를 더 보냈으면 시각·확인여부는 두고 프롬프트만 바꾼다
if [[ "$new" == "$cur" && "$ev" != start ]]; then
    [[ "$ev" == prompt ]] || exit 0
    field_head prompt
    [[ -n "$V" && "$V" != "$cprompt" ]] || exit 0
    printf '%s\t%s\t%s\t%s\t%s\t%s\t-\n' "$cur" "$ct" "$cseen" "$csid" "$ccwd" "$V" > "$file" 2>/dev/null
    exit 0
fi

if [[ "$ev" == agent-stop ]]; then
    # teammate의 이벤트라 session_id·cwd가 메인 것과 다를 수 있다
    sid=$csid cwd=$ccwd
else
    field session_id; sid=$V
    field cwd; cwd=$V
fi
printf -v now '%(%s)T' -1

# 마지막 프롬프트는 같은 세션이면 이어 남긴다 (/clear 등으로 세션이 바뀌면 지운다)
prompt=
[[ -n "$sid" && "$sid" == "$csid" ]] && prompt=$cprompt
if [[ "$ev" == prompt ]]; then field_head prompt; prompt=$V; fi
reason=
if [[ "$new" == need ]]; then need_reason; reason=$V; fi

[[ -d "$dir" ]] || mkdir -p "$dir" 2>/dev/null || exit 0
printf '%s\t%s\t0\t%s\t%s\t%s\t%s\n' "$new" "$now" "$sid" "$cwd" "${prompt:--}" "${reason:--}" > "$file" 2>/dev/null
exit 0
