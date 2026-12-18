#!/usr/bin/env bash
# agentmon의 상태 기록기. Claude Code hook이 이벤트마다 불러, 이 세션이 떠 있는 psmux 창(pane)의
# 상태를 ~/.claude/agentmon/state/<서버 pid>-<pane 번호> 한 줄로 남긴다. agentmon.sh가 이 파일을 읽는다.
# psmux는 세션마다 서버를 따로 띄우고 pane 번호(%2)를 서버마다 새로 매기므로, 서버 pid로 세션을 구분한다.
#
# 사용: agentmon-hook.sh <start|prompt|need|resume|stop|fail|interrupt|end>   (stdin: hook JSON)
#   start      SessionStart          → idle
#   prompt     UserPromptSubmit      → working
#   need       PermissionRequest·Elicitation·Notification(permission_prompt 등)·
#              PreToolUse(AskUserQuestion·ExitPlanMode) → need
#   resume     PostToolUse·PostToolUseFailure·PermissionDenied → need였으면 working (서브에이전트 이벤트는 무시)
#   stop       Stop                  → done
#   fail       StopFailure           → fail
#   interrupt  Interrupt             → idle
#   end        SessionEnd            → 파일 삭제
#
# 줄 형식 (탭 구분): 상태  바뀐시각(epoch)  확인여부(0/1)  session_id  cwd  마지막 프롬프트  대기 이유
#   마지막 프롬프트: UserPromptSubmit의 prompt 앞부분 (줄바꿈·탭은 공백으로). 같은 세션이면 다른 이벤트에도 이어 남긴다
#   대기 이유: need일 때만 (Bash 권한: git push … · 질문 · 계획 승인 · MCP 입력 요청)
#   빈 값은 -로 쓴다 (read는 탭이 이어지면 하나로 합쳐 빈 칸을 건너뛴다)
# psmux 밖(TMUX_PANE 없음)이거나 agentmon을 설치하지 않았으면 아무것도 하지 않는다.
# hook마다 불리므로 bash 내장 기능만 쓴다 (Windows에서 외부 프로그램 실행이 느리다). 항상 0으로 끝난다.

# 프롬프트를 글자 단위로 자르도록 (LANG이 없으면 바이트로 잘라 한글이 깨진다)
LC_CTYPE=C.UTF-8

pane=${TMUX_PANE#%}
[[ "$pane" =~ ^[0-9]+$ ]] || exit 0
# 서버 pid: psmux는 소켓 경로(/tmp/psmux-<pid>/default,...), tmux는 둘째 칸 (agentmon.sh server_of_env와 같다)
if [[ "${TMUX:-}" =~ psmux-([0-9]+)/ ]]; then srv=${BASH_REMATCH[1]}
elif [[ "${TMUX:-}" =~ ^[^,]*,([0-9]+), ]]; then srv=${BASH_REMATCH[1]}
else exit 0
fi
[[ -f "$HOME/.claude/scripts/agentmon.sh" ]] || exit 0

ev=${1:-}
dir="$HOME/.claude/agentmon/state"
file="$dir/$srv-$pane"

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

cur= ct= cseen= csid= ccwd= cprompt=
[[ -f "$file" ]] && IFS=$'\t' read -r cur ct cseen csid ccwd cprompt _ < "$file"
[[ "$cprompt" == - ]] && cprompt=

case "$ev" in
    start) new=idle ;;
    prompt) new=working ;;
    need) new=need ;;
    resume)
        [[ "$cur" == need ]] || exit 0
        field agent_id
        [[ -z "$V" ]] || exit 0
        new=working
        ;;
    stop) new=done ;;
    fail) new=fail ;;
    interrupt) new=idle ;;
    end) rm -f "$file" 2>/dev/null; exit 0 ;;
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

field session_id; sid=$V
field cwd; cwd=$V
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
