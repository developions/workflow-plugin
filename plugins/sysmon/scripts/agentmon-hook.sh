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
# 줄 형식 (탭 구분): 상태  바뀐시각(epoch)  확인여부(0/1)  session_id  cwd
# psmux 밖(TMUX_PANE 없음)이거나 agentmon을 설치하지 않았으면 아무것도 하지 않는다.
# hook마다 불리므로 bash 내장 기능만 쓴다 (Windows에서 외부 프로그램 실행이 느리다). 항상 0으로 끝난다.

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

cur=
[[ -f "$file" ]] && IFS=$'\t' read -r cur _ < "$file"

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

# 같은 상태가 다시 오면 바뀐 시각을 그대로 둔다 (대기 순서가 유지되도록)
[[ "$new" == "$cur" && "$ev" != start ]] && exit 0

field session_id; sid=$V
field cwd; cwd=$V
printf -v now '%(%s)T' -1

[[ -d "$dir" ]] || mkdir -p "$dir" 2>/dev/null || exit 0
printf '%s\t%s\t0\t%s\t%s\n' "$new" "$now" "$sid" "$cwd" > "$file" 2>/dev/null
exit 0
