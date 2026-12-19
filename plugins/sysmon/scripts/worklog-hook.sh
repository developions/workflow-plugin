#!/usr/bin/env bash
# worklog의 이력 기록기. Claude Code hook이 이벤트마다 불러, 세션이 한 일을
# ~/.claude/worklog/<날짜>.log 에 한 줄씩 덧붙인다. worklog.sh가 이 파일을 읽어 보여 준다.
#
# 사용: worklog-hook.sh <need|tool|toolfail|stop|fail|interrupt>   (stdin: hook JSON)
#   need       PreToolUse(AskUserQuestion·ExitPlanMode)·PermissionRequest·Elicitation → 사용자 승인 요청
#   tool       PostToolUse        Bash·PowerShell → 명령 실행 (git commit이면 커밋)
#                                 TaskCreate → 제목만 적어 둔다, TaskUpdate → 작업 항목 시작·완료
#                                 AskUserQuestion·ExitPlanMode → 기록 없이 "답함"만 적어 둔다
#   toolfail   PostToolUseFailure Bash·PowerShell → 명령 실패
#   stop       Stop               → 작업 완료
#   fail       StopFailure        → 오류로 멈춤
#   interrupt  Interrupt          → 사용자가 중단
#
# 줄 형식 (탭 구분): 시각(epoch)  session_id  cwd  종류  내용
#   종류: need cmd cmdfail commit task_start task_done done fail stop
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

field agent_id
[[ -z "$V" ]] || exit 0
field session_id; sid=$V
[[ "$sid" =~ ^[A-Za-z0-9-]+$ ]] || exit 0
field cwd; cwd=${V//$'\t'/ }
printf -v now '%(%s)T' -1

last="$sdir/$sid.last"
tasks="$sdir/$sid.tasks"
lkind= lt=
[[ -f "$last" ]] && read -r lkind lt < "$last"

kind= text=
case "$ev" in
    need)
        if [[ "$lkind" == need && "$lt" =~ ^[0-9]+$ ]] && ((now - lt < 60)); then exit 0; fi
        need_reason
        kind=need; text="사용자 승인 요청${V:+: $V}"
        ;;
    tool|toolfail)
        field tool_name; tool=$V
        case "$tool" in
            Bash|PowerShell)
                field_head command; cmd=$V
                field_head description; desc=$V
                [[ -n "$desc" ]] || desc=$cmd
                [[ -n "$desc" ]] || exit 0
                if [[ "$ev" == toolfail ]]; then
                    kind=cmdfail; text=$desc
                elif [[ "$cmd" =~ (^|[\;\&\|[:space:]])git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+commit([[:space:]]|$) \
                        && "$cmd" != *--dry-run* ]]; then
                    s=${json#*\"command\"}; s=${s:0:2000}
                    commit_message "$s"
                    kind=commit; text="Git Commit 완료${V:+: $V}"
                else
                    kind=cmd; text=$desc
                fi
                ;;
            TaskCreate)
                [[ "$ev" == tool ]] || exit 0
                field subject; subj=${V//$'\t'/ }
                id=
                [[ $json =~ \"task\"[[:space:]]*:[[:space:]]*\{[[:space:]]*\"id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]] && id=${BASH_REMATCH[1]}
                [[ -n "$id" && -n "$subj" ]] || exit 0
                [[ -d "$sdir" ]] || mkdir -p "$sdir" 2>/dev/null || exit 0
                printf '%s\t%s\n' "$id" "$subj" >> "$tasks" 2>/dev/null
                exit 0
                ;;
            TaskUpdate)
                [[ "$ev" == tool ]] || exit 0
                field taskId; id=$V
                field status; st=$V
                field subject; subj=${V//$'\t'/ }
                # 제목을 바꿨으면 적어 두고, 아니면 TaskCreate 때 적은 것을 찾는다 (같은 id면 마지막 것)
                if [[ -n "$subj" && -n "$id" ]]; then
                    [[ -d "$sdir" ]] || mkdir -p "$sdir" 2>/dev/null
                    printf '%s\t%s\n' "$id" "$subj" >> "$tasks" 2>/dev/null
                elif [[ -n "$id" && -f "$tasks" ]]; then
                    while IFS=$'\t' read -r tid ts; do [[ "$tid" == "$id" ]] && subj=$ts; done < "$tasks"
                fi
                [[ -n "$subj" ]] || subj="작업 항목 $id"
                case "$st" in
                    in_progress) kind=task_start; text="$subj 시작" ;;
                    completed) kind=task_done; text="$subj 완료" ;;
                    *) exit 0 ;;
                esac
                ;;
            AskUserQuestion|ExitPlanMode)
                # 답했으니 다음 질문은 다시 적도록 한다
                [[ "$lkind" == need ]] || exit 0
                printf '%s %s\n' answered "$now" > "$last" 2>/dev/null
                exit 0
                ;;
            *) exit 0 ;;
        esac
        ;;
    stop) kind=done; text='작업 완료' ;;
    fail)
        field_head error; [[ -n "$V" ]] || field_head error_type
        kind=fail; text="오류로 멈춤${V:+: $V}"
        ;;
    interrupt) kind=stop; text='사용자가 중단' ;;
    *) exit 0 ;;
esac

text=${text//$'\t'/ }
printf -v day '%(%Y-%m-%d)T' "$now"
[[ -d "$sdir" ]] || mkdir -p "$sdir" 2>/dev/null || exit 0
printf '%s\t%s\t%s\t%s\t%s\n' "$now" "$sid" "${cwd:--}" "$kind" "$text" >> "$dir/$day.log" 2>/dev/null
printf '%s %s\n' "$kind" "$now" > "$last" 2>/dev/null
exit 0
