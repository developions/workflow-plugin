#!/usr/bin/env bash
# psmux 창마다 떠 있는 Claude Code 세션의 상태(입력 대기·실패·완료·작업 중·대기)를 한 화면에 보여 주고,
# 고른 세션의 창으로 이동한다. 상태는 sysmon 플러그인의 hook(agentmon-hook.sh)이
# ~/.claude/agentmon/state/에 남긴 것을 읽고, 세션 이름은 ~/.claude/sessions/*.json에서 가져온다.
# psmux 창 없이 도는 백그라운드 세션(claude --bg, claude agents)은 세션 파일의 status로 상태를 정해
# 따로 한 행으로 보여 준다. 그 세션을 어느 psmux 창이 보여 주고 있는지(claude agents·claude attach) 알아내면
# WINDOW 칸에 그 창을 적고 이동·미리보기도 그 창으로 한다. 모르면 WINDOW 칸이 bg이고, Enter를 누르면 새 window를
# 만들어 거기서 claude attach <id>로 연다.
# 미리 띄워 둔 예비 세션(spare)과 프로세스가 사라진 백그라운드 세션(데몬 목록에 없음)은 보여 주지 않는다.
# 아무 창에도 열려 있지 않은 백그라운드 세션은 손이 필요할 때(입력 대기·작업 중·확인하지 않은 완료·실패)만
# 보여 주고, 나머지는 숨긴다 (목록 화면에서 a로 모두 보기, 환경 변수 AGENTMON_ALL=1이면 처음부터 모두).
# 열어서 완료·실패를 보다가 나간 백그라운드 세션은 확인한 것으로 쳐서 숨긴다 (세션은 살아 있다: bg_row).
# 그 판정에 hook(agentmon-hook.sh)이 ~/.claude/agentmon/watched/에 남긴 '완료를 누가 보고 있었는지'도 쓴다.
#
# 사용:
#   agentmon.sh                 목록 화면. ↑↓(k/j) 선택, Enter 이동, Space 완료·실패를 열지 않고 확인함으로 표시,
#                               Ctrl+X 세션 끝내기(창 닫기), Tab 미리보기 켜고 끄기, q 종료
#   agentmon.sh --pick          목록에서 Enter로 이동하면 바로 끝난다. 미리보기는 꺼진 채로 시작한다
#                               (psmux display-popup용)
#   agentmon.sh --window        agentmon 전용 window에 띄워 두는 방식 (psmux Alt+` 단축키용). q·Esc는 끝내지 않고
#                               직전 window로 돌아가고, Enter로 이동한 뒤에도 떠 있다. 보이지 않는 동안에는
#                               10초에 한 번만 갱신한다. 미리보기는 꺼진 채로 시작한다. 끝내려면 Ctrl+C
#   agentmon.sh jump <상태> [현재 pane id] [현재 세션 이름]
#                               need|fail|done|working|latest 상태의 창으로 이동한다. 목록 순서(화면 위치)대로,
#                               이미 그 상태의 창에 있으면 다음 창으로 (다시 누르면 차례로 돈다)
#   agentmon.sh summary         psmux 상태줄용 요약 (예: need 2 fail 1). psmux를 부르지 않는다
#   agentmon.sh list [--all]    상태 목록을 한 번 출력한다 (--all: 숨긴 백그라운드 세션까지)
#   agentmon.sh ack <행 키>     그 행의 완료·실패를 확인한 것으로 표시한다 (목록 화면의 Space와 같다).
#                               행 키: 백그라운드 세션은 bg-<jobId>, 창의 세션은 <서버 pid>-<pane 번호>
#   agentmon.sh attach <jobId>  claude attach <jobId>를 실행한다 (bg 행에서 Enter를 누르면 새 window가 이 명령으로 뜬다)
#   agentmon.sh sessions        목록 순서대로 한 줄에 한 세션: 상태\t바뀐 시각(epoch)\t세션 id\t원래 세션 id\t위치\t작업 폴더
#                               (worklog.sh가 세션을 상태별로 묶을 때 쓴다. 원래 세션 id는 창에서 백그라운드로 보낸
#                               세션의 처음 id, 아니면 세션 id와 같다)
# 환경 변수: AGENTMON_INTERVAL 목록 갱신 주기(초, 기본 2), AGENTMON_ALL=1 열려 있지 않은 백그라운드 세션도 모두 보기
# Windows Git Bash + psmux(tmux 호환) 전용.

export LC_CTYPE=C.UTF-8

STATE_DIR="$HOME/.claude/agentmon/state"
SESS_DIR="$HOME/.claude/sessions"
INTERVAL=${AGENTMON_INTERVAL:-2}
[[ "$INTERVAL" =~ ^[1-9][0-9]*$ ]] || INTERVAL=2
SHOW_ALL=0     # 1이면 열려 있지 않고 손도 필요 없는 백그라운드 세션까지 보여 준다 (quiet_row)
[[ "${AGENTMON_ALL:-}" == 1 ]] && SHOW_ALL=1
N_QUIET=0      # 그런 세션의 수 (load가 센다)

# psmux 위치: 찾아 둔 경로(PSMUX_PATH_FILE)를 먼저 쓴다. command -v는 하위 셸을 띄워(Git Bash에서 70~120ms)
# popup이 열 때마다 늦어지므로, 처음이거나 그 경로가 없어졌을 때만 내장 hash로 PATH에서 찾아 남긴다
PSMUX_PATH_FILE="$HOME/.claude/agentmon/psmux.path"
PSMUX=
{ IFS= read -r PSMUX < "$PSMUX_PATH_FILE"; } 2>/dev/null
if [[ -z "$PSMUX" || ! -x "$PSMUX" ]]; then
    PSMUX=
    if hash psmux 2>/dev/null; then PSMUX=${BASH_CMDS[psmux]}
    elif hash tmux 2>/dev/null; then PSMUX=${BASH_CMDS[tmux]}
    fi
    [[ -n "$PSMUX" && -d "${PSMUX_PATH_FILE%/*}" ]] && printf '%s\n' "$PSMUX" > "$PSMUX_PATH_FILE" 2>/dev/null
fi
SELF=${BASH_SOURCE[0]}

# 창 키(서버 pid-pane 번호)로 찾는 표들. 함수마다 다시 채운다
declare -A S_NAME S_PARK S_JOB S_STATUS S_STATT S_CWD S_BJOB S_UNW P_LOC P_SESS P_TGT P_ID P_IDN P_ACT P_WIDX P_TOP P_LEFT
S_BGS=()

# 상태별 정렬 순서·아이콘·색
declare -A PRIO=([need]=0 [fail]=1 [done]=2 [working]=3 [idle]=4 [gone]=5)
declare -A ICON=([need]='●' [fail]='✕' [done]='✓' [working]='◐' [idle]='○' [gone]='·')
declare -A COLOR=([need]='35' [fail]='31' [done]='32' [working]='33' [idle]='90' [gone]='2')
declare -A LABEL=([need]='입력 대기' [fail]='실패' [done]='완료' [working]='작업 중' [idle]='대기' [gone]='종료됨' [latest]='최근 변경')

# ---------------------------------------------------------------- 데이터

# 파일 하나를 C에 읽는다 (외부 프로그램 없이). read -d ''는 1바이트씩 읽어 4KB에 30ms쯤 들고,
# 글자 수(-N)로 읽으면 한 번에 읽는다. 내용은 같다 (끝에 닿아 종료값이 1이어도 C에는 다 들어 있다)
slurp() { C=; IFS= read -r -N 16777216 C < "$1"; return 0; }

# 상태 파일 $1에 한 줄 $2를 쓴다. 같은 폴더의 임시 파일(.<이름>.<pid>)에 쓰고 이름을 바꿔 넣는다.
# 상태줄 요약·popup·worklog가 같은 파일을 겹쳐 읽고 쓰므로, 그 자리에서 덮어쓰면 쓰는 도중의 빈 파일을 다른 쪽이 읽어
# 처음 보는 세션으로 알고 '대기'로 덮어쓴다 (확인하지 않은 완료가 사라진다). 이름을 못 바꾸면 그 자리에 쓴다
put_state() {
    local tmp="${1%/*}/.${1##*/}.$$"
    if printf '%s\n' "$2" > "$tmp" 2>/dev/null && mv -f "$tmp" "$1" 2>/dev/null; then return 0; fi
    rm -f "$tmp" 2>/dev/null
    printf '%s\n' "$2" > "$1" 2>/dev/null
}

# JSON 문자열 필드 하나를 V에 꺼낸다
jfield() {
    V=
    [[ $2 =~ \"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*)\" ]] && V=${BASH_REMATCH[1]}
}

# JSON 숫자 필드 하나를 V에 꺼낸다
jnum() {
    V=
    [[ $2 =~ \"$1\"[[:space:]]*:[[:space:]]*([0-9]+) ]] && V=${BASH_REMATCH[1]}
}

# 세션 id → 이름 (~/.claude/sessions/*.json).
# 백그라운드로 보낸 세션: Claude Code는 새 프로세스(kind "bg", 새 세션 id, jobId)로 옮기고, 원래 창의 프로세스는
# 그 세션을 보여 주기만 한다 (세션 파일에 parkedJobId). 이름·색은 백그라운드 쪽에서 바뀌고, 그 프로세스는
# psmux 밖이라 hook이 상태를 기록하지 못한다. 그래서 S_PARK(원래 id → jobId)·S_JOB(jobId → 백그라운드 id)로
# 따라가고, 백그라운드 세션의 status(busy·waiting·idle)와 statusUpdatedAt(ms)를 S_STATUS·S_STATT에 둔다.
# 백그라운드 세션은 S_BGS(세션 id 목록)·S_BJOB(세션 id → jobId)·S_CWD에도 둔다 (bg_row).
# 아무도 보고 있지 않은 백그라운드 세션은 세션 파일에 "unwatched":true가 있다 → S_UNW (assign_views).
# "spare":true는 Claude Code가 다음 세션을 빨리 띄우려고 미리 만들어 둔 예비 프로세스다 (claude agents로 세션을
# 열 때마다 하나씩 생긴다). 아직 누구의 세션도 아니고 claude agents 목록에도 나오지 않으므로 읽지 않는다
#
# 유령 세션: 백그라운드 프로세스가 정리 없이 죽으면 세션 파일만 남을 수 있다. 데몬의 작업자 목록
# (~/.claude/daemon/roster.json)에 그 jobId가 없고 목록이 세션 파일보다 나중에 쓰였으면 죽은 세션으로 보고 읽지 않는다.
# 목록을 못 읽었거나 작업자가 하나도 없으면 가리지 않는다 (막 뜬 세션은 세션 파일이 더 새것이라 걸리지 않는다)
ROSTER_FILE="$HOME/.claude/daemon/roster.json"
declare -A ROSTER=()

# 데몬 작업자 목록의 jobId들을 ROSTER에 담는다: 작업자마다 있는 dispatch.short와 ptySock 이름 끝(-pty-<jobId>)
load_roster() {
    ROSTER=()
    [[ -f "$ROSTER_FILE" ]] || return 0
    local c
    slurp "$ROSTER_FILE"; c=$C
    while [[ $c =~ \"short\"[[:space:]]*:[[:space:]]*\"([A-Za-z0-9_-]+)\" ]]; do
        ROSTER[${BASH_REMATCH[1]}]=1
        c=${c#*"${BASH_REMATCH[0]}"}
    done
    c=$C
    while [[ $c =~ -pty-([A-Za-z0-9_-]+)\" ]]; do
        ROSTER[${BASH_REMATCH[1]}]=1
        c=${c#*"${BASH_REMATCH[0]}"}
    done
}

load_sessions() {
    S_NAME=(); S_PARK=(); S_JOB=(); S_STATUS=(); S_STATT=(); S_CWD=(); S_BJOB=(); S_UNW=(); S_BGS=()
    local f sid
    load_roster
    for f in "$SESS_DIR"/*.json; do
        [[ -f "$f" ]] || continue
        slurp "$f"
        [[ $C =~ \"spare\"[[:space:]]*:[[:space:]]*true ]] && continue
        jfield sessionId "$C"; sid=$V
        [[ -n "$sid" ]] || continue
        jfield name "$C"
        S_NAME[$sid]=${V:--}
        if [[ "$C" == *'"parkedJobId"'* ]]; then
            jfield parkedJobId "$C"; [[ -n "$V" ]] && S_PARK[$sid]=$V
        fi
        jfield kind "$C"
        if [[ "$V" == bg ]]; then
            jfield jobId "$C"
            # 유령 세션은 읽지 않는다 (위 설명)
            [[ -n "$V" && ${#ROSTER[@]} -gt 0 && -z "${ROSTER[$V]-}" && "$ROSTER_FILE" -nt "$f" ]] && continue
            if [[ -n "$V" ]]; then S_JOB[$V]=$sid; S_BJOB[$sid]=$V; S_BGS+=("$sid"); fi
            jfield status "$C"; S_STATUS[$sid]=$V
            jnum statusUpdatedAt "$C"; S_STATT[$sid]=$V
            jfield cwd "$C"; V=${V//\\\\/\\}; S_CWD[$sid]=$V
            [[ $C =~ \"unwatched\"[[:space:]]*:[[:space:]]*true ]] && S_UNW[$sid]=1
        fi
    done
}

# 백그라운드로 보낸 세션의 행 i를 맞춘다: 이름·색은 백그라운드 세션 것으로 바꾸고, 상태는 그 status로 정한다.
# busy → 작업 중, waiting → 입력 대기, idle → 작업 중·입력 대기였으면 완료 (그 밖에는 그대로).
# 상태가 바뀌면 상태 파일 $2에 기록한다 (세션 id는 원래 것을 둔다: 다시 앞으로 불러오면 그대로 쓰인다)
follow_bg() {
    local i=$1 f=$2 b=${S_JOB[${S_PARK[${R_SID[$1]}]}]-} st t
    [[ -n "$b" ]] || return 0
    FOLLOWED[$b]=1
    R_NAME[i]=${S_NAME[$b]}
    R_SID[i]=$b
    st=${R_STATE[i]}
    case "${S_STATUS[$b]-}" in
        busy) st=working ;;
        waiting) st=need ;;
        idle) [[ "$st" == working || "$st" == need ]] && st=done ;;
    esac
    [[ "$st" == "${R_STATE[i]}" ]] && return 0
    # 바뀐 시각은 status가 바뀐 시각 (없으면 지금)
    t=${S_STATT[$b]-}
    if [[ -n "$t" ]]; then t=$((t / 1000)); else printf -v t '%(%s)T' -1; fi
    R_STATE[i]=$st; R_TIME[i]=$t; R_SEEN[i]=0; R_REASON[i]=
    put_state "$f" "$st"$'\t'"$t"$'\t0\t'"$R_ORIG_SID"$'\t'"${R_CWD[i]}"$'\t'"${R_PROMPT[i]:--}"$'\t-'
}

# psmux 창 없이 도는 백그라운드 세션(claude --bg, claude agents로 띄운 세션)을 행 i로 만든다. $1=행 번호 $2=세션 id.
# 그 프로세스는 psmux 밖이라 hook이 상태를 기록하지 못하고, claude attach로 연 창도 세션 파일·상태 파일을
# 남기지 않는다. 그래서 창 없는 행(행 키 bg-<jobId>, R_BG=1)으로 두고 (그 세션을 보여 주는 창을 알아내면 load가
# R_VIEW에 둔다: assign_views), 상태는 follow_bg와
# 같이 세션 파일의 status로 정한다: busy → 작업 중, waiting → 입력 대기, idle → 작업 중·입력 대기였으면 완료,
# 처음 보면 대기. 완료·확인 표시를 이어 가도록 상태 파일 bg-<jobId>에 같은 형식으로 남긴다
#
# 보다가 나간 세션의 완료·실패는 확인한 것으로 친다 (claude agents·claude attach로 열어 일을 시키고 결과를 본 뒤
# exit로 나가면, 세션은 살아 있어도 목록에 '확인하지 않은 완료'로 남지 않고 quiet_row로 숨는다).
# 누가 보고 있는(unwatched가 아닌) 동안의 완료·실패에는 ~/.claude/agentmon/watched/<jobId>.w에 본 시각을 남기고
# (WATCH_MARK초마다 다시), 그 표시가 WATCH_KEEP초 안의 것인데 unwatched가 되었으면 방금 보던 사람이 나간 것이므로
# 확인함(1)으로 바꾼다. 1.28.0까지는 이 표시를 상태 파일의 대기 이유 칸(w<본 시각>)에 두어 상태 파일을 10초마다 다시
# 썼고, 겹쳐 읽은 다른 agentmon이 빈 파일을 보고 완료를 '대기'로 덮어쓰곤 했다. 이제 상태 파일은 상태·확인이 바뀔 때만
# 쓴다 (put_state). 상태 파일이 안 읽히면 바꿔 쓰는 도중일 수 있어 잠깐 뒤 한 번 더 읽는다.
# 보고 있다는 것만으로는 확인으로 치지 않는다 (다른 창에 열어 둔 세션이 끝난 것을 상태줄 요약이 계속 알려야 한다).
# 표시가 오래됐으면(상태줄 요약이 돌지 않는 동안: psmux를 통째로 닫았을 때 등) 나가는 것을 본 것이 아니므로 그대로 둔다.
#
# 세션 안의 hook(agentmon-hook.sh)도 턴이 끝날 때 그 완료를 누가 보고 있었는지를 ~/.claude/agentmon/watched/<jobId>에
# 남긴다 (보고 있었으면 끝난 시각, 아니면 빈 파일. 1.28.0). 보고 있던 완료인데 지금 아무도 보고 있지 않으면 확인함으로
# 바꾼다: 끝나자마자 나가 상태줄 요약이 '보고 있는 완료'를 한 번도 못 봤어도, 요약이 돌지 않아도(psmux 밖) 된다.
# 이 표시는 나간 때를 따지지 않으므로 psmux를 통째로 닫아 나간 세션도 확인한 것으로 친다.
# 표시의 시각이 완료 시각(상태가 바뀐 시각)보다 WATCH_SLACK초 넘게 앞서면 앞선 턴의 것으로 보고 쓰지 않는다
# (hook 없이 끝난 턴). w 표시는 보지 않는 동안 끝난 세션을 나중에 열어 보고 나갈 때를 위해 그대로 쓴다
# (그때는 hook이 불리지 않는다: 열고 요약이 한 번 돌기 전에 나가면 확인하지 않은 완료로 남는다)
WATCH_MARK=10
WATCH_KEEP=30
WATCH_SLACK=60
WATCH_DIR="$HOME/.claude/agentmon/watched"
bg_row() {
    local i=$1 b=$2 job=${S_BJOB[$2]} st= t= seen=0 osid cwd prompt reason= new w= now dirty=0 m= n
    local f="$STATE_DIR/bg-$job" wf="$WATCH_DIR/$job.w"
    { IFS=$'\t' read -r st t seen osid cwd prompt reason < "$f"; } 2>/dev/null
    if [[ -z "$st" ]]; then
        # 다른 agentmon이 바꿔 쓰는 도중일 수 있다: 잠깐 뒤 한 번 더 읽는다
        for ((n = 0; n < 3000; n++)); do :; done
        { IFS=$'\t' read -r st t seen osid cwd prompt reason < "$f"; } 2>/dev/null
    fi
    case "${S_STATUS[$b]-}" in
        busy) new=working ;;
        waiting) new=need ;;
        *) if [[ "$st" == working || "$st" == need ]]; then new=done
           elif [[ -n "$st" && -n "${PRIO[$st]+x}" ]]; then new=$st
           else new=idle
           fi ;;
    esac
    if [[ "$new" != "$st" || ! "$t" =~ ^[0-9]+$ ]]; then
        t=${S_STATT[$b]-}
        if [[ -n "$t" ]]; then t=$((t / 1000)); else printf -v t '%(%s)T' -1; fi
        seen=0; dirty=1
        [[ -s "$wf" ]] && : > "$wf" 2>/dev/null
    fi
    if [[ ("$new" == done || "$new" == fail) && "$seen" != 1 ]]; then
        printf -v now '%(%s)T' -1
        [[ -s "$wf" ]] && { read -r w < "$wf"; } 2>/dev/null
        [[ "$w" =~ ^[0-9]+$ ]] || w=
        if [[ -z "${S_UNW[$b]-}" ]]; then
            if [[ -z "$w" ]] || ((now - w >= WATCH_MARK)); then
                [[ -d "$WATCH_DIR" ]] || mkdir -p "$WATCH_DIR" 2>/dev/null
                printf '%s\n' "$now" > "$wf" 2>/dev/null
            fi
        else
            if [[ -n "$w" ]]; then
                ((now - w <= WATCH_KEEP)) && { seen=1; dirty=1; }
                : > "$wf" 2>/dev/null
            fi
            if [[ "$seen" != 1 && -s "$WATCH_DIR/$job" ]]; then
                { read -r m < "$WATCH_DIR/$job"; } 2>/dev/null
                if [[ "$m" =~ ^[0-9]+$ ]] && ((m >= t - WATCH_SLACK)); then seen=1; dirty=1; fi
            fi
        fi
    fi
    if ((dirty)); then
        [[ -d "$STATE_DIR" ]] || mkdir -p "$STATE_DIR" 2>/dev/null
        put_state "$f" "$new"$'\t'"$t"$'\t'"${seen:-0}"$'\t'"$b"$'\t'"${S_CWD[$b]:--}"$'\t-\t-'
    fi
    R_PANE[i]="bg-$job"; R_BG[i]=1; R_STATE[i]=$new; R_TIME[i]=$t; R_SEEN[i]=${seen:-0}; R_SID[i]=$b; R_OSID[i]=$b
    R_CWD[i]=${S_CWD[$b]-}; R_NAME[i]=${S_NAME[$b]:--}; R_REASON[i]=
    # 프롬프트는 hook이 남기지 못하므로 NOTE 칸에는 그 세션을 여는 명령을 보여 준다
    R_PROMPT[i]="claude attach $job"
    LIVE_BG[$job]=1
}

# 세션 색(/color): Claude Code는 세션 기록(~/.claude/projects/<폴더>/<세션 id>.jsonl)에
# {"type":"agent-color","agentColor":"red",...} 줄로 남긴다 (마지막 줄이 지금 색). 기록은 수 MB라
# 바뀐 기록만 grep 한 번으로 읽고, 결과는 COLOR_CACHE에 남겨 다음 실행(popup은 열 때마다 새로 뜬다)에도 쓴다.
# 바뀌었는지는 COLOR_STAMP보다 새 파일인지(bash 내장 -nt)로 본다. 스탬프는 ': >'로 갱신해 외부 명령을 쓰지 않는다
COLOR_CACHE="$HOME/.claude/agentmon/colors"
COLOR_STAMP="$HOME/.claude/agentmon/colors.stamp"
PROJ_DIR="$HOME/.claude/projects"
declare -A S_COLOR=()   # 세션 id → 색 이름 (없으면 -)
JOBS_DIR="$HOME/.claude/jobs"
declare -A J_COLOR=()   # 세션 id → 백그라운드 세션 색 (load_job_colors)
declare -A S_TRANS=()   # 세션 id → 기록 파일 경로 (못 찾았으면 !)
declare -A S_TRIES=()   # 세션 id → 기록 파일을 모든 폴더에서 찾아본 횟수
TRANS_TRIES=3
COLOR_READ=0
COLOR_LAZY=0    # 1이면 저장해 둔 색만 쓰고 기록을 찾거나 grep을 띄우지 않는다 (목록 화면의 첫 읽기: 먼저 그리고 나서 띄운다)
# 이름 앞 색 네모(■)의 글자색: 색 이름 → SGR
declare -A NAME_FG=([red]='31' [blue]='34' [green]='32' [yellow]='33' [purple]='35'
                    [orange]='38;5;208' [pink]='38;5;205' [cyan]='36')

COL_FD=         # 백그라운드 grep의 읽기 fd와 그 대상 파일들
COL_PID=
COL_FILES=()

# 지난번에 띄운 grep 결과를 받아 S_COLOR에 넣고, 바뀐 것이 있으면 COLOR_CACHE에 쓴다
collect_colors() {
    [[ -n "$COL_FD" ]] || return 0
    local out= line f sid c changed=0
    local -A got=()
    IFS= read -r -d '' -u "$COL_FD" out
    exec {COL_FD}<&-
    wait "$COL_PID" 2>/dev/null
    COL_FD= COL_PID=
    while IFS= read -r line; do
        f=${line%%:\{*}
        [[ "$line" =~ \"agentColor\":\"([a-z]+)\" ]] && got[$f]=${BASH_REMATCH[1]}
    done <<< "$out"
    for f in "${COL_FILES[@]}"; do
        sid=${f##*/}; sid=${sid%.jsonl}
        [[ -n "$f" && -n "$sid" ]] || continue
        c=${got[$f]:--}
        [[ "${S_COLOR[$sid]-}" == "$c" ]] || { S_COLOR[$sid]=$c; changed=1; }
    done
    COL_FILES=()
    if ((changed)); then
        out=
        for sid in "${!S_COLOR[@]}"; do out+="$sid"$'\t'"${S_COLOR[$sid]}"$'\n'; done
        printf '%s' "$out" > "$COLOR_CACHE" 2>/dev/null
    fi
    return 0
}

# 백그라운드 세션(claude agents 목록·claude attach로 여는 세션)의 색. 데몬이 ~/.claude/jobs/<jobId>/state.json의
# "color"에 두고, 세션 기록에는 agent-color 줄이 없을 수 있다(/clear 뒤 새로 시작한 기록, 목록에서 바꾼 색).
# 그 파일의 sessionId(처음 세션 id)·resumeSessionId(지금 기록의 세션 id) → 색을 J_COLOR에 담는다 (파일은 2KB 안팎)
load_job_colors() {
    J_COLOR=()
    local f c
    for f in "$JOBS_DIR"/*/state.json; do
        [[ -f "$f" ]] || continue
        slurp "$f"
        jfield color "$C"; c=$V
        [[ -n "$c" ]] || continue
        jfield sessionId "$C"; [[ -n "$V" ]] && J_COLOR[$V]=$c
        jfield resumeSessionId "$C"; [[ -n "$V" ]] && J_COLOR[$V]=$c
    done
}

# 행들의 세션 색을 맞춘다. 저장해 둔 색을 바로 쓰고, 처음 보거나 바뀐 기록은 grep을 백그라운드로 띄워
# 다음 load에서 받는다 (grep 한 번이 100ms 넘게 걸려 popup이 늦게 뜨지 않게). $1=wait면 기다려 바로 받는다.
# 백그라운드 세션은 state.json의 색(J_COLOR)을 쓰고 기록은 읽지 않는다
load_colors() {
    local sid f i cwd n
    local -a files=()
    load_job_colors
    if ((!COLOR_READ)); then
        COLOR_READ=1
        if [[ -f "$COLOR_CACHE" ]]; then
            while IFS=$'\t' read -r sid f; do [[ -n "$sid" ]] && S_COLOR[$sid]=$f; done < "$COLOR_CACHE"
        fi
    fi
    collect_colors
    ((COLOR_LAZY)) && return 0
    for i in "${ORDER[@]}"; do
        sid=${R_SID[i]}
        [[ -n "$sid" && -z "${J_COLOR[$sid]-}" ]] || continue
        f=${S_TRANS[$sid]-}
        if [[ -z "$f" || "$f" == '!' ]]; then
            # 기록 폴더 이름은 작업 폴더 경로의 영문자·숫자 아닌 글자를 -로 바꾼 것이다. 없으면 모든 폴더에서 찾는다.
            # 새 세션은 첫 요청 뒤에야 기록 파일이 생기므로, 못 찾았어도('!') 다음 갱신에 다시 찾는다:
            # 그 경로 확인은 매번 하고(싸다), 모든 폴더 검색은 폴더가 많으면 한 번에 100ms 넘게 걸려
            # 세션마다 TRANS_TRIES번까지만 한다
            cwd=${R_CWD[i]}
            f="$PROJ_DIR/${cwd//[^A-Za-z0-9]/-}/$sid.jsonl"
            if [[ ! -f "$f" ]]; then
                f=
                n=${S_TRIES[$sid]:-0}
                if ((n < TRANS_TRIES)); then
                    S_TRIES[$sid]=$((n + 1))
                    for f in "$PROJ_DIR"/*/"$sid".jsonl; do [[ -f "$f" ]] && break; f=; done
                fi
            fi
            # 못 찾으면 f가 비어 있다: '!'로 둬야 아래에서 건너뛴다 (빈 경로가 grep 대상에 들어가면
            # 다음 갱신의 collect_colors가 S_COLOR[""]로 'bad array subscript'를 내고 끝나 popup이 닫힌다)
            f=${f:-!}
            S_TRANS[$sid]=$f
        fi
        [[ "$f" == '!' ]] && continue
        # 처음 보는 세션이거나 스탬프 뒤에 바뀐 기록만 다시 읽는다
        if [[ -z "${S_COLOR[$sid]+x}" || ! -f "$COLOR_STAMP" || "$f" -nt "$COLOR_STAMP" ]]; then
            files+=("$f")
        fi
    done
    ((${#files[@]})) || return 0
    : > "$COLOR_STAMP" 2>/dev/null
    COL_FILES=("${files[@]}")
    # 줄 맨 앞이 agent-color인 줄만 (대화 내용에 같은 글자가 들어 있어도 잡히지 않게)
    exec {COL_FD}< <(grep -o -H -E '^\{"type":"agent-color","agentColor":"[a-z]+"' "${files[@]}" 2>/dev/null)
    COL_PID=$!
    [[ "${1:-}" == wait ]] && collect_colors
    return 0
}

# psmux는 세션마다 서버 프로세스를 따로 띄우고, pane id(%2)·window id(@1)를 서버마다 새로 매긴다.
# 그래서 세션이 여럿이면 %2가 겹친다. 창은 "서버 pid-pane 번호"(26148-2) 키로 구분하고,
# psmux 명령의 대상은 세션까지 붙여(main2:1.%2) 가리킨다. hook(agentmon-hook.sh)도 같은 키로 기록한다.

# TMUX 환경 변수에서 서버 키를 SRV에 꺼낸다. psmux는 소켓 경로(/tmp/psmux-<서버 pid>/...), tmux는 둘째 칸(서버 pid)
server_of_env() {
    SRV=
    if [[ "${TMUX:-}" =~ psmux-([0-9]+)/ ]]; then SRV=${BASH_REMATCH[1]}
    elif [[ "${TMUX:-}" =~ ^[^,]*,([0-9]+), ]]; then SRV=${BASH_REMATCH[1]}
    fi
}

PANES_FMT='#{pid}|#{pane_id}|#{session_name}|#{window_index}|#{pane_top}|#{pane_left}|#{window_active}'
PRE_FD=        # prefetch_panes가 연 읽기 fd와 그 프로세스
PRE_PID=

# 창 목록을 백그라운드로 미리 요청한다. psmux 실행 한 번이 90ms쯤 걸리므로 그동안 다른 준비(stty,
# 세션 파일 읽기)를 한다. 바로 다음 load_panes가 이 결과를 받아 쓴다
prefetch_panes() {
    [[ -n "$PSMUX" ]] || return
    exec {PRE_FD}< <("$PSMUX" list-panes -a -F "$PANES_FMT" 2>/dev/null)
    PRE_PID=$!
}

# psmux 창 목록: 키 → 위치(main:1)·세션 이름·대상(main:1.%2)·pane id·그 window가 세션에서 보이는 중인지(1/0)
load_panes() {
    P_LOC=(); P_SESS=(); P_TGT=(); P_ID=(); P_IDN=(); P_ACT=(); P_WIDX=(); P_TOP=(); P_LEFT=()
    PSMUX_OK=0
    [[ -n "$PSMUX" ]] || return
    local out= pid id sess idx top left act key rc
    if [[ -n "$PRE_FD" ]]; then
        IFS= read -r -d '' -u "$PRE_FD" out
        exec {PRE_FD}<&-
        wait "$PRE_PID" 2>/dev/null; rc=$?
        PRE_FD= PRE_PID=
        # 127: bash가 그 프로세스를 이미 거둬 종료값을 모른다 → 출력이 있으면 성공으로 본다
        ((rc == 0)) || { ((rc == 127)) && [[ -n "$out" ]]; } || return
    else
        out=$("$PSMUX" list-panes -a -F "$PANES_FMT" 2>/dev/null) || return
    fi
    PSMUX_OK=1
    while IFS='|' read -r pid id sess idx top left act; do
        act=${act%$'\r'}
        [[ "$pid" =~ ^[0-9]+$ && "$id" =~ ^%[0-9]+$ ]] || continue
        key="$pid-${id#%}"
        P_LOC[$key]="$sess:$idx"; P_SESS[$key]=$sess; P_TGT[$key]="$sess:$idx.$id"; P_ID[$key]=$id; P_ACT[$key]=$act
        # 정렬용 위치: 창 번호, pane의 위쪽 줄·왼쪽 칸
        P_WIDX[$key]=${idx:-0} P_TOP[$key]=${top:-0} P_LEFT[$key]=${left:-0}
        P_IDN[$id]=$(( ${P_IDN[$id]:-0} + 1 ))
    done <<< "$out"
}

# pane id(%2)와 세션 이름(없어도 됨)으로 창 키를 PKEY에 찾는다. 세션 이름이 없으면 TMUX의 서버로,
# 그것도 안 되면 그 id가 한 창뿐일 때만 찾는다
pane_key() {
    local id=$1 sess=${2:-} k
    PKEY=
    [[ "$id" =~ ^%[0-9]+$ ]] || return 1
    if [[ -n "$sess" ]]; then
        for k in "${!P_ID[@]}"; do
            [[ "${P_ID[$k]}" == "$id" && "${P_SESS[$k]}" == "$sess" ]] && { PKEY=$k; return 0; }
        done
        return 1
    fi
    server_of_env
    if [[ -n "$SRV" && -n "${P_ID[$SRV-${id#%}]+x}" ]]; then PKEY="$SRV-${id#%}"; return 0; fi
    if [[ "${P_IDN[$id]:-0}" == 1 ]]; then
        for k in "${!P_ID[@]}"; do [[ "${P_ID[$k]}" == "$id" ]] && { PKEY=$k; return 0; }; done
    fi
    return 1
}

# ---- 백그라운드 세션을 보여 주고 있는 창 (1.19.0)
# 백그라운드 세션의 프로세스는 psmux 밖이고, 그 화면을 보여 주는 claude agents·claude attach 프로세스는 세션 파일도
# 상태 파일도 남기지 않는다. 그래서 프로세스에서 찾는다: Git Bash에서 띄운 프로그램은 /proc/<번호>에 실행 파일
# (exename)·명령줄(cmdline)·부모(ppid)·환경 변수(environ)가 보이고, 그 셸의 TMUX·TMUX_PANE이 창 키다.
# bash 내장 기능만으로 읽어 한 번에 10ms쯤이다 (Git Bash가 아닌 셸에서 띄운 claude는 /proc에 없어 찾지 못한다).
#   claude attach <id|이름>, claude --resume <백그라운드 세션 id>  → 대상이 명령줄에 있다
#   claude agents                                               → 목록에서 연 세션은 어디에도 남지 않는다.
#       창을 모르는 '누가 보고 있는 세션'(unwatched가 아님)이 하나이고 대상을 모르는 창도 하나면 그 둘이 짝이다
#       (대상을 모르는 창: claude agents, 대상을 못 찾은 claude attach, 백그라운드로 보낸 세션을 더는 보여 주지 않는 창).
#       둘 이상이면 그 창들의 화면에서 입력란 테두리에 적힌 세션 이름(──── qq1 ────)을 읽어 짝짓는다 (1.20.0,
#       match_screens). 이름이 없거나 겹쳐 그래도 모르면 bg로 둔다
declare -A VIEW_OF=()   # 백그라운드 세션 id → 그 세션을 보여 주는 창 키
V_KIND=(); V_ARG=(); V_PANE=()   # 찾은 프로세스: 종류(agents·attach·resume)·대상·창 키(psmux 창이 아니면 빈 값)
PARK_PANES=()           # 백그라운드로 보낸 세션을 더는 보여 주지 않는 창의 키들 (load가 담는다)
VIEW_CACHE="$HOME/.claude/agentmon/views"   # 화면에서 알아낸 짝: 창 키, 세션 id(모르면 -), 화면을 받은 시각
VIEW_TTL=15             # 짝을 아는 창의 화면을 다시 받는 주기(초)
VIEW_RETRY=6            # 짝을 모르는 창의 화면을 다시 받는 주기(초)
VIEW_LAZY=0             # 1이면 짝을 아는 창은 오래됐어도 화면을 받지 않는다 (jump, 목록 화면의 첫 읽기)
VIEW_READ=0
declare -A VC_SID=() VC_CHK=() SN=()

# /proc 번호 $1의 프로세스에서 부모로 올라가며 TMUX·TMUX_PANE을 찾아 창 키를 VP에 담는다 (지금 있는 창이 아니면 빈 값)
proc_pane() {
    local p=$1 n e tm pn
    local -a env
    VP=
    for ((n = 0; n < 6; n++)); do
        [[ "$p" =~ ^[0-9]+$ ]] && ((p > 1)) || return 0
        env=(); tm= pn=
        { mapfile -d '' -t env < "/proc/$p/environ"; } 2>/dev/null
        for e in "${env[@]}"; do
            case "$e" in
                TMUX=*) tm=${e#TMUX=} ;;
                TMUX_PANE=*) pn=${e#TMUX_PANE=} ;;
            esac
        done
        if [[ "$pn" =~ ^%[0-9]+$ ]]; then
            # 서버 pid는 server_of_env와 같이 꺼낸다
            if [[ "$tm" =~ psmux-([0-9]+)/ ]]; then VP="${BASH_REMATCH[1]}-${pn#%}"
            elif [[ "$tm" =~ ^[^,]*,([0-9]+), ]]; then VP="${BASH_REMATCH[1]}-${pn#%}"
            fi
            [[ -n "$VP" && -z "${P_LOC[$VP]+x}" ]] && VP=
            return 0
        fi
        e=
        { IFS= read -r e < "/proc/$p/ppid"; } 2>/dev/null
        p=$e
    done
}

# 백그라운드 세션을 보여 주는 claude 프로세스를 /proc에서 찾아 V_KIND·V_ARG·V_PANE에 담는다
load_viewers() {
    V_KIND=(); V_ARG=(); V_PANE=()
    local d exe kind tgt k
    local -a a
    for d in /proc/[0-9]*; do
        exe=
        { IFS= read -r exe < "$d/exename"; } 2>/dev/null
        exe=${exe,,}
        case "$exe" in
            */claude|*/claude.exe|*/node|*/node.exe) ;;
            *) continue ;;
        esac
        a=()
        { mapfile -d '' -t a < "$d/cmdline"; } 2>/dev/null
        # npm으로 설치한 claude: node <…claude…/cli.js> <인자>
        if [[ "$exe" == */node || "$exe" == */node.exe ]]; then
            [[ "${a[1]-}" == *claude* ]] || continue
            a=("${a[@]:1}")
        fi
        kind= tgt=
        case "${a[1]-}" in
            agents) kind=agents ;;
            attach)
                kind=attach
                for ((k = 2; k < ${#a[@]}; k++)); do
                    [[ "${a[k]}" == -* ]] || { tgt=${a[k]}; break; }
                done
                ;;
            *)
                # 도는 백그라운드 세션을 --resume으로 열면 그 세션에 붙는다. 대상이 백그라운드 세션일 때만 쓴다 (assign_views)
                for ((k = 1; k < ${#a[@]}; k++)); do
                    case "${a[k]}" in
                        --resume=*) kind=resume tgt=${a[k]#--resume=} ;;
                        --resume|-r) kind=resume tgt=${a[k + 1]-} ;;
                    esac
                done
                ;;
        esac
        [[ -n "$kind" ]] || continue
        proc_pane "${d##*/}"
        V_KIND+=("$kind"); V_ARG+=("$tgt"); V_PANE+=("$VP")
    done
}

# claude attach·--resume의 대상 $1(jobId·세션 id·기록 파일 경로·세션 이름)을 백그라운드 세션 id로 바꿔 B에 담는다.
# 이름은 그 이름의 백그라운드 세션이 하나뿐일 때만
resolve_bg() {
    local t=$1 b n=0
    B=
    [[ -n "$t" ]] || return 0
    if [[ -n "${S_JOB[$t]-}" ]]; then B=${S_JOB[$t]}; return 0; fi
    t=${t//\\//}; t=${t##*/}; t=${t%.jsonl}
    [[ -n "$t" ]] || return 0
    if [[ -n "${S_BJOB[$t]-}" ]]; then B=$t; return 0; fi
    for b in "${S_BGS[@]}"; do
        [[ "${S_NAME[$b]-}" == "$t" ]] && { B=$b; ((n++)); }
    done
    ((n == 1)) || B=
    return 0
}

# 창 $@의 화면에서 Claude Code 입력란 위 테두리에 적힌 세션 이름(──── qq1 ────)을 SN[창 키]에 담는다 (없으면 빈 값).
# psmux 실행 한 번이 100~200ms라 같은 psmux 세션의 창들은 한 번에 받는다: 창마다 capture-pane 뒤에 구분 줄을 찍는다
screen_names() {
    local p s sep line name out pi
    local -A bysess=()
    local -a args ps
    SN=()
    for p in "$@"; do
        [[ -n "${P_TGT[$p]-}" ]] && bysess[${P_SESS[$p]}]+="$p "
    done
    sep="<<agentmon-$$-$RANDOM>>"
    for s in "${!bysess[@]}"; do
        ps=(${bysess[$s]}); args=()
        for p in "${ps[@]}"; do
            ((${#args[@]})) && args+=(';')
            args+=(capture-pane -p -t "${P_TGT[$p]}" ';' display-message -p "$sep")
        done
        out=$("$PSMUX" "${args[@]}" 2>/dev/null) || continue
        pi=0 name=
        while IFS= read -r line; do
            if [[ "$line" == *"$sep"* ]]; then
                ((pi < ${#ps[@]})) && SN[${ps[pi]}]=$name
                ((pi++)); name=
                continue
            fi
            # 가로줄로 시작하는 줄만 본다. 화면에 여러 개면 맨 아래 것(지금 입력란)을 쓴다
            [[ "$line" == ───* ]] || continue
            line=${line%$'\r'}
            # 이름은 줄 오른쪽 끝 가까이에 있다 (──────── qq1 ─)
            [[ "$line" =~ ^───+\ (.+)\ ─+[[:space:]]*$ ]] && name=${BASH_REMATCH[1]}
        done <<< "$out"
    done
}

# 대상을 모르는 창(cp)과 창을 모르는 세션(want)이 1:1이 아닐 때, 창의 화면에 적힌 세션 이름으로 짝짓는다.
# assign_views의 want·cp를 그대로 쓰고(짝지은 세션은 want에서, 창은 cp에서 뺀다) VIEW_OF에 담는다.
# 화면을 받는 것은 느려서(창 하나에 100~200ms) 알아낸 짝을 VIEW_CACHE에 남겨 두고 다시 쓴다:
#   짝을 아는 창은 VIEW_TTL초마다, 모르는 창(목록 화면이거나 이름 없는 세션)은 VIEW_RETRY초마다 다시 받는다.
#   VIEW_LAZY=1(jump, 목록 화면의 첫 읽기)이면 짝을 아는 창은 오래됐어도 받지 않는다.
# 입력란이 안 보일 때(권한 확인 화면 등)는 이름을 못 읽으므로 마지막으로 알아낸 짝을 그대로 쓴다
match_screens() {
    local now p sid t b n k dirty=0 out
    local -a todo=()
    local -A fresh=()
    printf -v now '%(%s)T' -1
    if ((!VIEW_READ)); then
        VIEW_READ=1
        if [[ -f "$VIEW_CACHE" ]]; then
            while IFS=$'\t' read -r p sid t; do
                [[ -n "$p" && "$t" =~ ^[0-9]+$ ]] || continue
                [[ "$sid" == - ]] && sid=
                VC_SID[$p]=$sid; VC_CHK[$p]=$t
            done < "$VIEW_CACHE"
        fi
    fi
    for p in "${cp[@]}"; do
        [[ -n "$p" ]] || continue
        sid=${VC_SID[$p]-}; t=${VC_CHK[$p]:-0}
        if [[ -n "$sid" && -n "${want[$sid]-}" ]]; then
            ((VIEW_LAZY || now - t < VIEW_TTL)) && continue
        else
            ((now - t < VIEW_RETRY)) && continue
        fi
        todo+=("$p")
    done
    if ((${#todo[@]})); then
        screen_names "${todo[@]}"
        for p in "${todo[@]}"; do
            VC_CHK[$p]=$now; dirty=1
            [[ -n "${SN[$p]-}" ]] || continue
            # 그 이름의 세션이 want에 하나뿐일 때만 짝이다. 이름은 보이는데 want에 없으면 전에 알던 짝은 틀린 것이다
            sid= n=0
            for b in "${!want[@]}"; do
                [[ "${S_NAME[$b]-}" == "${SN[$p]}" ]] && { sid=$b; ((n++)); }
            done
            ((n == 1)) || sid=
            VC_SID[$p]=$sid
            [[ -n "$sid" ]] && fresh[$p]=1
        done
    fi
    # 방금 화면에서 확인한 짝을 먼저, 그다음 전에 알아 둔 짝을 쓴다
    for t in 1 0; do
        for k in "${!cp[@]}"; do
            p=${cp[k]}
            [[ -n "$p" ]] || continue
            ((t)) && [[ -z "${fresh[$p]-}" ]] && continue
            sid=${VC_SID[$p]-}
            [[ -n "$sid" && -n "${want[$sid]-}" ]] || continue
            VIEW_OF[$sid]=$p
            unset "want[$sid]" "cp[$k]"
        done
    done
    if ((dirty)); then
        out=
        for p in "${!VC_CHK[@]}"; do
            [[ -n "${P_LOC[$p]+x}" ]] && out+="$p"$'\t'"${VC_SID[$p]:--}"$'\t'"${VC_CHK[$p]}"$'\n'
        done
        printf '%s' "$out" > "$VIEW_CACHE" 2>/dev/null
    fi
}

# 백그라운드 세션마다 그 세션을 보여 주는 창을 VIEW_OF에 정한다. load가 창의 행을 다 만든 뒤(FOLLOWED·PARK_PANES) 부른다
assign_views() {
    VIEW_OF=()
    local -A want=()    # 누가 보고 있는데 어느 창인지 아직 모르는 백그라운드 세션
    local -a cp=("${PARK_PANES[@]}")    # 대상을 모르는 창의 키 (psmux 창이 아니면 빈 값)
    local b k
    for b in "${S_BGS[@]}"; do
        [[ -z "${FOLLOWED[$b]-}" && -z "${S_UNW[$b]-}" ]] && want[$b]=1
    done
    load_viewers
    for k in "${!V_KIND[@]}"; do
        if [[ "${V_KIND[k]}" != agents ]]; then
            resolve_bg "${V_ARG[k]}"
            if [[ -n "$B" ]]; then
                [[ -n "${V_PANE[k]}" && -z "${FOLLOWED[$B]-}" ]] && VIEW_OF[$B]=${V_PANE[k]}
                unset "want[$B]"
                continue
            fi
            # 백그라운드 세션이 아닌 것을 이어 가는 보통 세션이다
            [[ "${V_KIND[k]}" == resume ]] && continue
        fi
        cp+=("${V_PANE[k]}")
    done
    ((${#cp[@]} && ${#want[@]})) || return 0
    # 1:1이 아니면 창의 화면에 적힌 세션 이름으로 짝짓고, 남은 것이 1:1이면 그것도 짝이다
    ((${#cp[@]} == 1 && ${#want[@]} == 1)) || match_screens
    if ((${#cp[@]} == 1 && ${#want[@]} == 1)); then
        cp=("${cp[@]}")
        [[ -n "${cp[0]}" ]] && for b in "${!want[@]}"; do VIEW_OF[$b]=${cp[0]}; done
    fi
    return 0
}

# 행 $1이 떠 있는 창의 키를 VK에 담는다: 창의 행은 그 창, 창 없는 백그라운드 세션은 그 세션을 보여 주는 창 (모르면 빈 값)
view_key() {
    if [[ -n "${R_BG[$1]-}" ]]; then VK=${R_VIEW[$1]-}; else VK=${R_PANE[$1]}; fi
}

# 행 $1이 '열려 있지 않고 손도 필요 없는 백그라운드 세션'이면 0: 아무도 보고 있지 않고(unwatched) 보여 주는 창도
# 없으며, 상태가 대기이거나 이미 확인한 완료·실패다. 입력 대기·작업 중·확인하지 않은 완료·실패는 열려 있지 않아도
# 보여 준다 (상태줄 요약이 세는 것과 같다). SHOW_ALL이 아니면 load가 이런 행을 목록에서 뺀다
quiet_row() {
    [[ -n "${R_BG[$1]-}" && -z "${R_VIEW[$1]-}" && -n "${S_UNW[${R_SID[$1]}]-}" ]] || return 1
    case "${R_STATE[$1]}" in
        idle) return 0 ;;
        done|fail) [[ "${R_SEEN[$1]}" == 1 ]] ;;
        *) return 1 ;;
    esac
}

WL_DIR="$HOME/.claude/worklog"
WL_SHORT=10   # 요청 요약이 이 글자 수 이하면 짧은 답으로 본다 (worklog.sh의 SHORT_LEN과 같다)

# 요청 상태별 결과 색 (worklog.sh의 K_XCOL과 같다)
declare -A WL_XCOL=([req]='33' [need]='35' [done]='32' [fail]='31' [stop]='90')

# 행마다 그 세션의 현황(worklog 화면의 현황 칸과 같은 내용)을 R_W*에 읽어 둔다. NOTE로 쓴다 (note_of).
# worklog hook이 psmux 안팎 모든 세션의 요청마다 ~/.claude/worklog/sess/<세션 id>.work 에 남긴다:
#   1 마지막 요청 요약  2 마지막 긴 요청 요약  3 상태\t결과  4 마지막 요청 시작 epoch  5 날짜\t그날 요청 수
# 마지막 요청이 "응"처럼 짧은 답(10글자 이하)이면 앞선 긴 요청을 붙인다 ("응 ← <앞선 요청>").
# 파일이 없으면(worklog 미설치, 업데이트 뒤 아직 요청이 없는 세션) NOTE는 예전대로다.
# 이력 파일(<날짜>.log)을 읽으면 bash로 수십 ms가 들어 popup이 늦게 뜨므로 작은 파일만, load 때 한 번 읽는다
# (걸린 시간은 그릴 때 센다)
load_work() {
    local i sid f a b c d e
    for i in "${ORDER[@]}"; do
        sid=${R_SID[i]}
        [[ -n "$sid" ]] || continue
        f="$WL_DIR/sess/$sid.work"
        [[ -f "$f" ]] || continue
        a= b= c= d= e=
        { IFS= read -r a; IFS= read -r b; IFS= read -r c; IFS= read -r d; IFS= read -r e; } < "$f"
        [[ -n "$a" ]] || continue
        [[ -n "$b" && "$b" != "$a" ]] && ((${#a} <= WL_SHORT)) && a+=" ← $b"
        R_WTXT[i]=$a R_WSTX[i]=$c R_WT[i]=$d R_WDN[i]=$e
    done
}

# 초 → V ("13초", "2분 13초", "1시간 5분". worklog.sh의 dur과 같다)
wl_dur() {
    local s=$1 m
    ((s < 0)) && s=0
    if ((s < 60)); then V="${s}초"
    elif ((s < 3600)); then V="$((s / 60))분"; ((s % 60)) && V+=" $((s % 60))초"
    else V="$((s / 3600))시간"; m=$(( (s % 3600) / 60 )); ((m)) && V+=" ${m}분"
    fi
    return 0
}

# 행 $1의 현황 → NOTE_TXT(요청 요약), NOTE_EX(상태 · 걸린 시간 · 오늘 N건), NOTE_COL(상태 색). 현황이 없으면 1.
# worklog 현황 칸과 같다: 진행 중·승인 대기면 지금까지 걸린 시간, 끝났으면 결과 칸(전날 요청이면 · 어제), 오늘 요청 수
work_note() {
    local i=$1 st= ex= t=${R_WT[$1]-} dn=${R_WDN[$1]-} now day td
    NOTE_TXT=${R_WTXT[i]-} NOTE_EX= NOTE_COL=90
    [[ -n "$NOTE_TXT" ]] || return 1
    if [[ "${R_WSTX[i]-}" == *$'\t'* ]]; then st=${R_WSTX[i]%%$'\t'*}; ex=${R_WSTX[i]#*$'\t'}; fi
    printf -v now '%(%s)T' -1
    printf -v day '%(%Y-%m-%d)T' "$now"
    if [[ "$st" == req || "$st" == need ]]; then
        [[ "$st" == req && -z "$ex" ]] && ex='진행 중'
        [[ "$t" =~ ^[0-9]+$ ]] && { wl_dur $((now - t)); ex+=" · $V"; }
    elif [[ "$t" =~ ^[0-9]+$ ]]; then
        printf -v td '%(%Y-%m-%d)T' "$t"
        [[ "$td" < "$day" ]] && ex+="${ex:+ · }어제"
    fi
    [[ "$dn" == *$'\t'* && "${dn%%$'\t'*}" == "$day" && "${dn#*$'\t'}" =~ ^[1-9][0-9]*$ ]] && ex+="${ex:+ · }오늘 ${dn#*$'\t'}건"
    NOTE_EX=$ex
    [[ -n "$st" ]] && NOTE_COL=${WL_XCOL[$st]:-90}
    return 0
}

# 상태 파일을 읽어 R_* 배열에 담고, ORDER에 상태 순서(→ 오래된 순)대로 번호를 담는다.
# $1=nopanes 이면 psmux를 부르지 않는다 (상태줄 요약용)
load() {
    declare -gA S_NAME S_PARK S_JOB S_STATUS S_STATT S_CWD S_BJOB S_UNW P_LOC P_SESS P_TGT P_ID P_IDN P_ACT P_WIDX P_TOP P_LEFT
    declare -gA FOLLOWED=() LIVE_BG=() VIEW_OF=()
    PARK_PANES=()
    load_sessions
    if [[ "${1:-}" == nopanes ]]; then PSMUX_OK=0; P_LOC=(); else load_panes; fi
    R_PANE=(); R_STATE=(); R_TIME=(); R_SEEN=(); R_SID=(); R_OSID=(); R_CWD=(); R_NAME=(); R_PROMPT=(); R_REASON=(); R_BG=(); R_VIEW=(); R_WTXT=(); R_WSTX=(); R_WT=(); R_WDN=(); ORDER=()
    local f n st t seen sid cwd prompt reason pane b i=0
    for f in "$STATE_DIR"/*; do
        [[ -f "$f" ]] || continue
        n=${f##*/}
        # 1.5.1 이하는 pane 번호만으로 기록했다: 그 id가 한 창뿐이면 새 키로 옮기고, 아니면 버린다
        # (그 세션의 다음 이벤트부터 새 키로 다시 기록된다)
        if [[ "$n" =~ ^[0-9]+$ ]]; then
            ((PSMUX_OK)) || continue
            PKEY=
            if [[ "${P_IDN[%$n]:-0}" == 1 ]]; then
                for pane in "${!P_ID[@]}"; do [[ "${P_ID[$pane]}" == "%$n" ]] && PKEY=$pane; done
            fi
            if [[ -n "$PKEY" && ! -e "$STATE_DIR/$PKEY" ]]; then
                mv -f "$f" "$STATE_DIR/$PKEY" 2>/dev/null || continue
                f="$STATE_DIR/$PKEY"; n=$PKEY
            else
                rm -f "$f" 2>/dev/null
                continue
            fi
        fi
        [[ "$n" =~ ^[0-9]+-[0-9]+$ ]] || continue
        # 1.9.1 이하 hook의 기록에는 프롬프트·대기 이유 칸이 없다. 빈 값은 -로 남는다
        IFS=$'\t' read -r st t seen sid cwd prompt reason < "$f" || continue
        [[ "$prompt" == - ]] && prompt=
        [[ "$reason" == - ]] && reason=
        pane=$n
        # 창이 닫혔으면 기록을 지운다
        if ((PSMUX_OK)) && [[ -z "${P_LOC[$pane]+x}" ]]; then
            rm -f "$f" 2>/dev/null
            continue
        fi
        [[ -n "${PRIO[$st]+x}" ]] || st=idle
        # 세션 파일이 없으면 Claude가 끝난 창이다
        if [[ -z "$sid" || -z "${S_NAME[$sid]+x}" ]]; then
            st=gone; R_NAME[i]='-'
        else
            R_NAME[i]=${S_NAME[$sid]}
        fi
        [[ "$t" =~ ^[0-9]+$ ]] || t=0
        R_PANE[i]=$pane; R_STATE[i]=$st; R_TIME[i]=$t; R_SEEN[i]=${seen:-0}; R_SID[i]=$sid; R_OSID[i]=$sid; R_CWD[i]=$cwd
        R_PROMPT[i]=$prompt; R_REASON[i]=$reason
        if [[ -n "$sid" && -n "${S_PARK[$sid]-}" ]]; then
            # 백그라운드로 보낸 세션이 끝났거나 아무도 보고 있지 않으면, 이 창은 그 세션 대신 claude agents 목록이나
            # 거기서 연 다른 세션을 보여 주고 있다 (assign_views)
            b=${S_JOB[${S_PARK[$sid]}]-}
            [[ -z "$b" || -n "${S_UNW[$b]-}" ]] && PARK_PANES+=("$pane")
            R_ORIG_SID=$sid; follow_bg "$i" "$f"
        fi
        ORDER+=("$i")
        ((i++))
    done
    # 창 없는 백그라운드 세션 (창에서 백그라운드로 보내 위에서 그 창의 행이 따라간 세션은 빼고).
    # 그 세션을 보여 주는 창을 알아냈으면 R_VIEW에 둔다 (창 목록이 있을 때만)
    ((PSMUX_OK && ${#S_BGS[@]})) && assign_views
    for b in "${S_BGS[@]}"; do
        [[ -n "${FOLLOWED[$b]-}" ]] && continue
        bg_row "$i" "$b"
        R_VIEW[i]=${VIEW_OF[$b]-}
        ORDER+=("$i")
        ((i++))
    done
    [[ "${1:-}" == nopanes ]] || load_work
    # 끝났거나 창의 행이 따라가게 된 백그라운드 세션의 기록을 지운다
    for f in "$STATE_DIR"/bg-*; do
        [[ -f "$f" ]] || continue
        n=${f##*/bg-}
        [[ -n "${LIVE_BG[$n]-}" ]] && continue
        # 세션 파일을 못 읽었는데(Claude Code가 다시 쓰는 도중) 데몬 목록에는 있는 작업이면 둔다.
        # 지우면 다음에 처음 보는 세션으로 알고 '대기'로 만들어 확인하지 않은 완료가 사라진다
        [[ -z "${S_JOB[$n]-}" && -n "${ROSTER[$n]-}" ]] && continue
        rm -f "$f" 2>/dev/null
    done
    # 끝난 백그라운드 세션의 '보고 있던 완료' 표시(hook이 남긴 <jobId>, bg_row가 남긴 <jobId>.w)를 지운다
    for f in "$WATCH_DIR"/*; do
        n=${f##*/}; n=${n%.w}
        [[ -f "$f" && -z "${S_JOB[$n]-}" && -z "${ROSTER[$n]-}" ]] && rm -f "$f" 2>/dev/null
    done
    # 열려 있지 않고 손도 필요 없는 백그라운드 세션은 뺀다 (행은 위에서 만들어 둬야 상태 기록이 이어진다)
    local -a keep=()
    N_QUIET=0
    for b in "${ORDER[@]}"; do
        if quiet_row "$b"; then
            ((N_QUIET++))
            ((SHOW_ALL)) || continue
        fi
        keep+=("$b")
    done
    ORDER=("${keep[@]}")
    i=${#ORDER[@]}
    # 상태 순서 → 화면 위치 순으로 정렬한다 (row_before). 세션이 몇 개뿐이라 삽입 정렬로 충분하고,
    # sort를 부르면 100ms쯤 든다
    local a j x
    for ((a = 1; a < i; a++)); do
        x=${ORDER[a]}
        for ((j = a - 1; j >= 0; j--)); do
            row_before "$x" "${ORDER[j]}" || break
            ORDER[j + 1]=${ORDER[j]}
        done
        ORDER[j + 1]=$x
    done
    ((WANT_COLOR)) && load_colors
    return 0
}

# 행 번호 $1이 $2보다 앞이면 0. 상태 순서(입력 대기 → 실패 → 완료 → 작업 중 → 대기 → 종료됨)가 먼저이고,
# 같은 상태 안에서는 화면에 놓인 순서: 세션 이름 → 창 번호 → 위에서 아래(pane_top) → 왼쪽에서 오른쪽(pane_left).
# 백그라운드 세션은 그 세션을 보여 주는 창의 자리로 친다.
# psmux 창 목록이 없으면(상태줄 요약) 바뀐 시각이 오래된 것부터
row_before() {
    local x=$1 y=$2 kx ky
    view_key "$x"; kx=${VK:-_}
    view_key "$y"; ky=${VK:-_}
    local px=${PRIO[${R_STATE[x]}]} py=${PRIO[${R_STATE[y]}]}
    ((px != py)) && { ((px < py)); return; }
    if [[ -n "${P_SESS[$kx]+x}" && -n "${P_SESS[$ky]+x}" ]]; then
        local sx=${P_SESS[$kx]} sy=${P_SESS[$ky]}
        [[ "$sx" != "$sy" ]] && { [[ "$sx" < "$sy" ]]; return; }
        local vx=${P_WIDX[$kx]} vy=${P_WIDX[$ky]}
        ((vx != vy)) && { ((vx < vy)); return; }
        vx=${P_TOP[$kx]} vy=${P_TOP[$ky]}
        ((vx != vy)) && { ((vx < vy)); return; }
        vx=${P_LEFT[$kx]} vy=${P_LEFT[$ky]}
        ((vx != vy)) && { ((vx < vy)); return; }
    fi
    ((R_TIME[x] < R_TIME[y]))
}

# 확인함 표시: 상태와 시각이 그대로일 때만 seen=1로 다시 쓴다
mark_seen() {
    local i=$1 f="$STATE_DIR/${R_PANE[$1]}" st t seen sid cwd prompt reason
    [[ "${R_SEEN[i]}" == 1 ]] && return
    IFS=$'\t' read -r st t seen sid cwd prompt reason < "$f" 2>/dev/null || return
    [[ "$st" == "${R_STATE[i]}" && "$t" == "${R_TIME[i]}" ]] || return
    put_state "$f" "$st"$'\t'"$t"$'\t1\t'"$sid"$'\t'"$cwd"$'\t'"${prompt:--}"$'\t'"${reason:--}"
    R_SEEN[i]=1
}

# 행 $1의 완료·실패를 열지 않고 확인한 것으로 표시한다 (목록 화면의 Space, ack 명령). 결과 알림을 MSG에 담는다.
# 열려 있지 않은 백그라운드 세션이면 다음 load에서 숨는다 (quiet_row). 표시했으면 0
ack_row() {
    local i=$1
    case "${R_STATE[i]-}" in
        done|fail)
            if [[ "${R_SEEN[i]}" == 1 ]]; then MSG="${R_NAME[i]} 세션은 이미 확인한 것으로 표시돼 있습니다"; return 1; fi
            mark_seen "$i"
            if [[ "${R_SEEN[i]}" != 1 ]]; then MSG="${R_NAME[i]} 세션의 상태가 방금 바뀌어 표시하지 않았습니다"; return 1; fi
            MSG="${R_NAME[i]} 세션의 ${LABEL[${R_STATE[i]}]}를 확인한 것으로 표시했습니다"
            return 0
            ;;
        *) MSG='완료·실패 세션만 확인한 것으로 표시할 수 있습니다'; return 1 ;;
    esac
}

# 번호 i의 창으로 이동한다 (백그라운드 세션은 그 세션을 보여 주는 창으로). $2=지금 있는 창의 키
goto_row() {
    local i=$1 cur=${2:-} key
    ((PSMUX_OK)) || return 1
    view_key "$i"; key=$VK
    [[ -n "$key" ]] || return 1
    local sess=${P_SESS[$key]-} tgt=${P_TGT[$key]-}
    [[ -n "$tgt" ]] || return 1
    if [[ -z "$cur" || "${P_SESS[$cur]-}" != "$sess" ]]; then
        "$PSMUX" switch-client -t "$sess" >/dev/null 2>&1
    fi
    # 두 명령을 이어 한 번에 실행한다 (psmux 실행 한 번이 90ms쯤이다. 앞이 실패하면 뒤는 실행되지 않는다)
    "$PSMUX" select-window -t "${tgt%.%*}" \; select-pane -t "$tgt" >/dev/null 2>&1 || return 1
    mark_seen "$i"
    return 0
}

# ---------------------------------------------------------------- jump·summary·list

cmd_jump() {
    local want=${1:-need} cur_id=${2:-${TMUX_PANE:-}} cur_sess=${3:-} cur=
    [[ -n "${LABEL[$want]+x}" && "$want" != gone ]] || { printf '알 수 없는 상태: %s (need|fail|done|working|idle|latest)\n' "$want" >&2; exit 1; }
    VIEW_LAZY=1
    load
    if ((!PSMUX_OK)); then
        printf 'agentmon: psmux에 연결하지 못했습니다\n' >&2
        exit 1
    fi
    pane_key "$cur_id" "$cur_sess" && cur=$PKEY
    local cand=() i
    # 갈 창이 없는 행(보여 주는 창을 모르는 백그라운드 세션)은 뺀다
    if [[ "$want" == latest ]]; then
        # 지금 창을 뺀 것 가운데 가장 최근에 바뀐 하나
        local best=
        for i in "${ORDER[@]}"; do
            view_key "$i"
            [[ "${R_STATE[i]}" != gone && -n "$VK" && "$VK" != "$cur" ]] || continue
            [[ -z "$best" ]] || ((R_TIME[i] > R_TIME[best])) && best=$i
        done
        [[ -n "$best" ]] && cand=("$best")
    else
        for i in "${ORDER[@]}"; do
            view_key "$i"
            [[ "${R_STATE[i]}" == "$want" && -n "$VK" ]] && cand+=("$i")
        done
    fi
    if ((${#cand[@]} == 0)); then
        "$PSMUX" display-message "agentmon: ${LABEL[$want]} 세션이 없습니다" >/dev/null 2>&1
        exit 0
    fi
    # 지금 창이 목록에 있으면 그다음 창, 아니면 가장 오래된 창
    local target=${cand[0]} k
    for k in "${!cand[@]}"; do
        view_key "${cand[k]}"
        if [[ "$VK" == "$cur" ]]; then
            target=${cand[$(( (k + 1) % ${#cand[@]} ))]}
            break
        fi
    done
    view_key "$target"
    if [[ "$VK" == "$cur" ]]; then
        "$PSMUX" display-message "agentmon: ${LABEL[$want]} 세션은 지금 창뿐입니다" >/dev/null 2>&1
        mark_seen "$target"
        exit 0
    fi
    goto_row "$target" "$cur" || "$PSMUX" display-message "agentmon: 창 ${P_LOC[$VK]:-$VK}(으)로 이동하지 못했습니다" >/dev/null 2>&1
    exit 0
}

# 입력 대기는 모두, 실패·완료는 확인하지 않은 것만 센다
cmd_summary() {
    load nopanes
    local -A n=()
    local i st
    for i in "${ORDER[@]}"; do
        st=${R_STATE[i]}
        case "$st" in
            need) ((n[need]++)) ;;
            fail|done) [[ "${R_SEEN[i]}" == 1 ]] || ((n[$st]++)) ;;
            working) ((n[working]++)) ;;
        esac
    done
    local out= s
    for s in need fail done working; do
        ((${n[$s]:-0})) || continue
        case "$s" in
            need) out+="#[fg=magenta,bold]${ICON[$s]} need ${n[$s]}#[default] " ;;
            fail) out+="#[fg=red,bold]${ICON[$s]} fail ${n[$s]}#[default] " ;;
            done) out+="#[fg=green]${ICON[$s]} done ${n[$s]}#[default] " ;;
            working) out+="#[fg=yellow]${ICON[$s]} ${n[$s]}#[default] " ;;
        esac
    done
    printf '%s\n' "${out% }"
}


# ---------------------------------------------------------------- 표시 도우미

E=$'\033'

# 초 → AGE (45s, 12m, 3h05m, 2d03h)
format_age() {
    local t=$1
    [[ "$t" =~ ^-?[0-9]+$ ]] || { AGE=-; return; }
    ((t < 0)) && t=0
    if ((t < 60)); then printf -v AGE '%ds' "$t"
    elif ((t < 3600)); then printf -v AGE '%dm' $((t / 60))
    elif ((t < 86400)); then printf -v AGE '%dh%02dm' $((t / 3600)) $((t % 3600 / 60))
    else printf -v AGE '%dd%02dh' $((t / 86400)) $((t % 86400 / 3600))
    fi
}

# 작업 폴더 → PROJ (폴더 이름, 홈 폴더는 ~)
project_of() {
    local p=${1//\\//}
    p=${p%/}
    local home=${USERPROFILE//\\//}
    if [[ -z "$p" ]]; then PROJ=-
    elif [[ -n "$home" && "${p,,}" == "${home,,}" ]]; then PROJ='~'
    else PROJ=${p##*/}
    fi
}

# 화면에서 두 칸을 차지하는 글자: 한글·한자·가나·전각 문자 (East Asian Wide/Fullwidth).
# ─ ❯ ● … 같은 기호는 한 칸이다
WIDE_CHARS='ᄀ-ᅟ⺀-꓏가-힣豈-﫿︰-﹏＀-｠￠-￦'

# 화면 폭을 DW에 담는다
disp_width() {
    local wide=${1//[^$WIDE_CHARS]/}
    DW=$(( ${#1} + ${#wide} ))
}

# 문자열을 화면 폭 $2 칸 안으로 자른 것을 F에 담는다 (채우지 않는다). 넘는 만큼의 절반 이상을 한 번에 잘라 몇 번 안에 끝난다
clip() {
    local s=$1 w=$2
    ((${#s} > w)) && s=${s:0:w}
    disp_width "$s"
    while ((DW > w)); do
        s=${s:0:${#s}-(DW - w + 1) / 2}
        disp_width "$s"
    done
    F=$s
}

# 문자열을 화면 폭 $2 칸에 맞춰 자르고 채운 것을 F에 담는다
fit() {
    local s=$1 w=$2
    disp_width "$s"
    if ((DW > w)); then
        while ((DW > w - 1)) && ((${#s} > 0)); do s=${s:0:${#s}-1}; disp_width "$s"; done
        s+='…'; ((DW++))
    fi
    printf -v F '%s%*s' "$s" $((w - DW)) ''
}

# NOTE 칸 내용 → NOTE. worklog 현황이 있으면 요청 요약이고 NOTE_EX에 상태(· 걸린 시간 · 오늘 N건), NOTE_COL에 그 색.
# 없으면(NOTE_EX 빈 값) 입력 대기면 대기 이유, 아니면 마지막 프롬프트. NOTE_NEED=1이면 대기 이유다
note_of() {
    NOTE_NEED=0 NOTE_EX=
    if work_note "$1"; then NOTE=$NOTE_TXT; return; fi
    if [[ "${R_STATE[$1]}" == need && -n "${R_REASON[$1]}" ]]; then NOTE=${R_REASON[$1]}; NOTE_NEED=1
    else NOTE=${R_PROMPT[$1]}
    fi
}

# WINDOW 칸 → LOC: psmux 위치(main:1). 창 없는 백그라운드 세션은 그 세션을 보여 주는 창, 모르면 bg
loc_of() {
    view_key "$1"
    if [[ -n "$VK" ]]; then LOC=${P_LOC[$VK]:--}
    elif [[ -n "${R_BG[$1]-}" ]]; then LOC=bg
    else LOC=-
    fi
}

cmd_list() {
    [[ "${1:-}" == --all ]] && SHOW_ALL=1
    load
    local i now
    printf -v now '%(%s)T' -1
    printf '%-7s %-8s %-6s %-9s %s\n' PANE STATE AGE WINDOW 'PROJECT / SESSION'
    for i in "${ORDER[@]}"; do
        format_age $((now - R_TIME[i]))
        project_of "${R_CWD[i]}"
        note_of "$i"
        loc_of "$i"
        printf '%-7s %-8s %-6s %-9s %s / %s%s\n' "${P_ID[${VK:-_}]:-${R_PANE[i]}}" "${R_STATE[i]}" "$AGE" \
            "$LOC" "$PROJ" "${R_NAME[i]}" "${NOTE:+  — $NOTE}${NOTE_EX:+  $NOTE_EX}"
    done
    ((N_QUIET && !SHOW_ALL)) && printf '(열려 있지 않은 백그라운드 세션 %d개 숨김: agentmon.sh list --all)\n' "$N_QUIET"
    return 0
}

# worklog.sh용: 목록 순서(row_before)대로 상태·바뀐 시각·세션 id·원래 세션 id·위치·작업 폴더를 탭으로 나눠 출력한다
# 행 키 $1의 완료·실패를 확인한 것으로 표시한다. 표시했으면 0
cmd_ack() {
    local key=${1:-} i
    [[ -n "$key" ]] || { printf '사용: agentmon.sh ack <행 키>  (bg-<jobId> 또는 <서버 pid>-<pane 번호>)\n' >&2; return 2; }
    SHOW_ALL=1
    load
    for i in "${ORDER[@]}"; do
        [[ "${R_PANE[i]}" == "$key" ]] || continue
        ack_row "$i"; local rc=$?
        printf '%s\n' "$MSG"
        return $rc
    done
    printf '그런 행이 없습니다: %s\n' "$key" >&2
    return 2
}

cmd_sessions() {
    load
    local i
    for i in "${ORDER[@]}"; do
        loc_of "$i"
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${R_STATE[i]}" "${R_TIME[i]}" "${R_SID[i]:--}" "${R_OSID[i]:--}" "$LOC" "${R_CWD[i]:--}"
    done
}

# ---------------------------------------------------------------- 목록 화면

SEL=0          # ORDER 안의 선택 위치
SEL_PANE=
OFFSET=0
PREVIEW=1
PICK=0
WANT_COLOR=0   # 목록 화면이면 1: 세션 색(/color)을 읽어 이름 배경에 칠한다
WINMODE=0      # --window: agentmon 전용 window에 떠 있는다. q·Enter 뒤에도 끝나지 않는다
HIDDEN=0       # (--window) 이 window가 보이지 않으면 1: 갱신을 느리게 하고 미리보기를 받지 않는다
HIDDEN_INTERVAL=10
SELF_KEY=      # (--window) 이 창의 키와 세션 이름
SELF_SESS=
MSG=           # 도움말 자리에 잠시 보일 알림
MSG_SHOWN=
MSG_AT=0
SCR_H=24       # 화면 높이·폭 (입력 줄 위치에도 쓴다)
SCR_W=80
SIZE_DIRTY=1   # 1이면 다음에 그릴 때 화면 크기를 다시 읽는다 (처음, 창 크기가 바뀌었을 때)
IS_TTY=0       # 터미널에서 실행 중이면 1 (키 입력을 받는다)
declare -A PREV_CACHE   # 미리보기: 창 키 → 마지막으로 받은 화면
PREV_FRESH=    # 이번 선택·갱신 주기에 화면을 새로 받은 창 키
PREV_PENDING=0 # 1이면 선택한 창의 화면을 아직 새로 받지 않았다 (키 입력이 멈추면 받는다)
PREV_ON=0      # 미리보기가 화면에 보이면 1

# 화면 크기를 SCR_H·SCR_W에 읽는다. 외부 명령이라 한 번에 50ms쯤 걸리므로 그릴 때마다 부르지 않고,
# 처음과 SIGWINCH(창 크기 바뀜) 뒤에만 부른다
read_size() {
    local s
    s=$(stty size 2>/dev/null)
    if [[ "$s" =~ ^([0-9]+)\ ([0-9]+)$ ]] && ((BASH_REMATCH[1] > 0 && BASH_REMATCH[2] > 0)); then
        SCR_H=${BASH_REMATCH[1]}; SCR_W=${BASH_REMATCH[2]}
    else
        SCR_H=$(tput lines 2>/dev/null || echo 24); SCR_W=$(tput cols 2>/dev/null || echo 80)
    fi
    SIZE_DIRTY=0
}

render() {
    local W H
    ((SIZE_DIRTY)) && read_size
    W=$SCR_W H=$SCR_H
    local total=${#ORDER[@]} now k
    printf -v now '%(%s)T' -1

    # 선택 유지: 갱신돼도 같은 창을 가리키게
    if [[ -n "$SEL_PANE" ]]; then
        for k in "${!ORDER[@]}"; do [[ "${R_PANE[${ORDER[k]}]}" == "$SEL_PANE" ]] && { SEL=$k; break; }; done
    fi
    ((SEL >= total)) && SEL=$((total - 1))
    ((SEL < 0)) && SEL=0
    ((total)) && SEL_PANE=${R_PANE[${ORDER[SEL]}]}

    # 줄 배분: 머리 2줄 + 목록 + (구분선 + 미리보기) + 도움말 1줄.
    # 미리보기를 켜면 목록은 세션 수만큼만(넘치면 스크롤) 쓰고, 남은 줄은 모두 미리보기에 준다
    local avail=$((H - 3)) list_h=$((H - 3)) prev_h=0
    if ((PREVIEW && total && PSMUX_OK)); then
        local min_prev=$((avail / 3))
        ((min_prev < 3)) && min_prev=3
        list_h=$total
        ((list_h > avail - 1 - min_prev)) && list_h=$((avail - 1 - min_prev))
        ((list_h < 1)) && list_h=1
        prev_h=$((avail - 1 - list_h))
        ((prev_h < 3)) && { prev_h=0; list_h=$avail; }
    fi
    ((list_h < 1)) && list_h=1
    ((SEL < OFFSET)) && OFFSET=$SEL
    ((SEL >= OFFSET + list_h)) && OFFSET=$((SEL - list_h + 1))
    ((OFFSET > total - list_h)) && OFFSET=$((total - list_h))
    ((OFFSET < 0)) && OFFSET=0

    local -A cnt=()
    local i st s
    for i in "${ORDER[@]}"; do ((cnt[${R_STATE[i]}]++)); done

    # 맨 윗줄: 왼쪽 agentmon, 가운데 상태별 개수, 오른쪽 시계 (마지막 한 칸은 비운다).
    # 화면이 좁으면 가운데 자리를 양쪽과 두 칸씩 띄운 데까지만 옮긴다
    local counts= plain= clock pad1 pad2 start
    for s in need fail done working idle; do
        counts+="${E}[${COLOR[$s]}m${ICON[$s]} $s ${cnt[$s]:-0}${E}[0m"
        plain+="${ICON[$s]} $s ${cnt[$s]:-0}"
        [[ "$s" != idle ]] && { counts+='  '; plain+='  '; }
    done
    printf -v clock '%(%H:%M:%S)T' -1
    disp_width "$plain"
    start=$(( (W - DW) / 2 ))
    ((start < 8 + 2)) && start=10
    pad1=$((start - 8))
    pad2=$((W - 1 - ${#clock} - start - DW))
    # 시계까지 들어갈 자리가 없으면 시계를 뺀다
    ((pad2 < 2)) && { pad2=0; clock=; }
    local buf
    printf -v buf '%s%*s%s%*s%s' "${E}[1magentmon${E}[0m" $pad1 '' "$counts" $pad2 '' "${E}[90m$clock${E}[0m${E}[K"
    buf+=$'\n'

    # 한 행: 선택표시(1) 공백 아이콘(1) 공백 색 네모(1) 공백 세션 이름(w_name) 공백 상태(w_state) 공백 경과(w_age) 공백 위치(w_win)
    # 공백 프로젝트(w_proj) 공백 NOTE(나머지). 머리줄도 같은 칸에 맞춘다. 맨 끝 한 칸은 비워 둔다
    # (마지막 칸에 쓰면 줄이 넘어가는 터미널이 있다).
    # 세션 이름 칸은 가장 긴 이름에 맞춘다 (7~24칸). 프로젝트 칸은 가장 긴 프로젝트 이름에 맞춘다 (7~32칸).
    # NOTE가 12칸보다 좁아지면 프로젝트 칸을 줄이고, 그래도 좁으면 NOTE를 빼고 프로젝트가 나머지를 쓴다.
    # 그래도 프로젝트가 7칸이 안 되면 세션 이름 칸을 줄인다 (8칸까지)
    local w_state=7 w_age=6 w_win=9 w_proj=7 w_name=7 w_note line
    for i in "${ORDER[@]}"; do
        project_of "${R_CWD[i]}"; disp_width "$PROJ"
        ((DW > w_proj)) && w_proj=$DW
        disp_width "${R_NAME[i]}"
        ((DW > w_name)) && w_name=$DW
    done
    ((w_proj > 32)) && w_proj=32
    ((w_name > 24)) && w_name=24
    local fixed=$((4 + 2 + w_name + 1 + w_state + 1 + w_age + 1 + w_win + 1))
    local spare=$((W - fixed - 1 - 12 - 1))
    ((w_proj > spare)) && w_proj=$spare
    ((w_proj < 7)) && w_proj=7
    w_note=$((W - fixed - w_proj - 1 - 1))
    if ((w_note < 12)); then
        w_note=0
        w_proj=$((W - fixed - 1))
        if ((w_proj < 7)); then
            w_name=$((w_name - (7 - w_proj)))
            ((w_name < 8)) && w_name=8
            w_proj=7
        fi
    fi
    printf -v line '      %-*s %-*s %-*s %-*s %s' $w_name SESSION $w_state STATE $w_age AGE $w_win WINDOW PROJECT
    ((w_note)) && printf -v line '%s%*s NOTE' "$line" $((w_proj - 7)) ''
    buf+="${E}[90m$line${E}[0m${E}[K"$'\n'

    if ((total == 0)); then
        if ((N_QUIET && !SHOW_ALL)); then
            buf+="${E}[K"$'\n'"  열려 있는 세션이 없습니다. 열려 있지 않은 백그라운드 세션 ${N_QUIET}개는 a로 봅니다.${E}[K"$'\n'
        else
            buf+="${E}[K"$'\n'"  기록된 세션이 없습니다. psmux 창에서 Claude Code를 실행하면 여기에 나타납니다.${E}[K"$'\n'
        fi
    fi
    local row end=$((OFFSET + list_h)) sel ptr style proj name loc stw bg note
    ((end > total)) && end=$total
    for ((row = OFFSET; row < end; row++)); do
        i=${ORDER[row]}
        st=${R_STATE[i]}
        format_age $((now - R_TIME[i]))
        loc_of "$i"; loc=$LOC
        project_of "${R_CWD[i]}"; fit "$PROJ" "$w_proj"; proj=$F
        # 확인하지 않은 입력 대기·실패·완료는 굵게
        style=
        [[ "${R_SEEN[i]}" != 1 && ( "$st" == need || "$st" == fail || "$st" == done ) ]] && style="${E}[1m"
        sel= ptr=' '
        ((row == SEL)) && { sel="${E}[7m"; ptr='▶'; }
        # 이름 칸: /color로 정한 세션 색을 이름 앞 네모(■)로 보여 준다 (worklog와 같다). 색이 없으면 회색 □.
        # 네모는 선택 반전을 끄고 칠한다 (반전되면 네모 색이 배경으로 번진다)
        fit "${R_NAME[i]}" "$w_name"; name=$F
        bg=${R_SID[i]}; bg=${bg:+${J_COLOR[$bg]:-${S_COLOR[$bg]:--}}}; bg=${NAME_FG[${bg:--}]-}
        if [[ -n "$bg" ]]; then name="${E}[27;${bg}m■${E}[0m${sel}${style} ${name}"
        else name="${E}[27;90m□${E}[0m${sel}${style} ${name}"
        fi
        # NOTE: 대기 이유는 입력 대기 색, 프롬프트는 흐리게. 선택 반전 없이 붙인다.
        # 긴 프롬프트는 clip으로 몇 번 만에 자른다 (fit은 한 글자씩 줄여 길면 느리다).
        # worklog 현황이면 요청 요약(흐리게)  상태(상태 색): 상태는 남는 폭까지(최소 칸의 절반), 요약이 먼저 잘린다
        note=
        if ((w_note)); then
            note_of "$i"
            if [[ -n "$NOTE_EX" ]]; then
                local nw=$w_note tw ew nt
                disp_width "$NOTE"; tw=$DW
                disp_width "$NOTE_EX"; ew=$((DW + 2))
                ((ew > nw / 2 && tw + ew > nw)) && ew=$((nw / 2))
                ((tw > nw - ew)) && tw=$((nw - ew))
                ((tw < 1)) && tw=1
                clip "$NOTE" "$tw"
                [[ "$F" != "$NOTE" ]] && { clip "$F" $((tw - 1)); F+='…'; }
                nt=$F
                clip "$NOTE_EX" $((nw - tw - 2))
                [[ "$F" != "$NOTE_EX" ]] && { clip "$F" $((nw - tw - 3)); F+='…'; }
                note=" ${E}[90m${nt}${E}[0m  ${E}[${NOTE_COL}m${F}${E}[0m"
            elif [[ -n "$NOTE" ]]; then
                clip "$NOTE" "$w_note"
                [[ "$F" != "$NOTE" ]] && { clip "$F" $((w_note - 1)); F+='…'; }
                if ((NOTE_NEED)); then note=" ${E}[${COLOR[need]}m${F}${E}[0m"
                else note=" ${E}[90m${F}${E}[0m"
                fi
            fi
        fi
        printf -v stw '%-*s' $w_state "$st"
        printf -v line '%-*s %-*s' $w_age "$AGE" $w_win "$loc"
        buf+="${sel}${ptr} ${style}${E}[${COLOR[$st]}m${ICON[$st]}${E}[0m${sel}${style} ${name} ${E}[${COLOR[$st]}m${stw}${E}[0m${sel}${style} ${line} ${proj}${E}[0m${note}${E}[K"$'\n'
    done

    # 미리보기: 선택한 창의 마지막 줄들
    PREV_ON=0 PREV_PENDING=0
    ((total)) && view_key "${ORDER[SEL]}"
    if ((prev_h && total)) && [[ -z "$VK" ]]; then
        # 보여 주는 창을 모르는 백그라운드 세션은 받을 화면이 없다: 여는 방법만 보여 준다
        local rule label=" 미리보기 bg "
        disp_width "$label"
        printf -v rule '%*s' $((W - 1 - 2 - DW > 0 ? W - 1 - 2 - DW : 1)) ''
        buf+="${E}[90m──${label}${rule// /─}${E}[0m${E}[K"$'\n'
        buf+="${E}[2m  psmux 창 없이 도는 백그라운드 세션입니다. Enter를 누르면 새 window에서 엽니다 (${R_PROMPT[${ORDER[SEL]}]}).${E}[0m${E}[K"$'\n'
    elif ((prev_h && total)); then
        local p=$VK cap l rule= label
        local -a lines=()
        # 구분선을 화면 폭(마지막 한 칸 빼고)에 맞춘다
        label=" 미리보기 ${P_LOC[$p]:-} ${P_ID[$p]:-} "
        disp_width "$label"
        printf -v rule '%*s' $((W - 1 - 2 - DW > 0 ? W - 1 - 2 - DW : 1)) ''
        buf+="${E}[90m──${label}${rule// /─}${E}[0m${E}[K"$'\n'
        # 여기서 화면을 받으면(psmux 실행 한 번에 100ms쯤) 선택을 옮길 때마다 그만큼 늦어진다. 받아 둔 것이
        # 있으면 그것을 그리고, 새 화면은 키 입력이 멈춘 뒤 fetch_preview가 받아 다시 그린다
        PREV_ON=1
        [[ "$PREV_FRESH" == "$p" ]] || PREV_PENDING=1
        cap=${PREV_CACHE[$p]-}
        mapfile -t lines <<< "$cap"
        local last=$((${#lines[@]} - 1))
        while ((last >= 0)) && [[ -z "${lines[last]//[[:space:]]/}" ]]; do ((last--)); done
        local from=$((last - prev_h + 1))
        ((from < 0)) && from=0
        # 가로줄(─)만으로 된 줄은 원래 창 폭까지만 그려져 있다 (Claude Code 입력창의 위아래 줄).
        # 미리보기가 더 넓으면 줄이 중간에서 끊겨 보이므로 미리보기 폭 끝까지 늘려 그린다
        local full_rule
        printf -v full_rule '%*s' $((W - 1)) ''
        full_rule=${full_rule// /─}
        # 원래 창이 더 넓으면 줄이 화면 폭을 넘으므로 자른다 (끝 공백은 먼저 지운다)
        for ((k = from; k <= last; k++)); do
            l=${lines[k]%$'\r'}
            l=${l%"${l##*[! ]}"}
            if ((${#l} >= 10)) && [[ -z "${l//─/}" ]]; then
                l=$full_rule
            elif ((${#l} * 2 >= W)); then
                clip "$l" $((W - 1)); l=$F
            fi
            buf+="${E}[2m${l}${E}[0m${E}[K"$'\n'
        done
    fi

    local help='↑↓ 선택  Enter 이동  Space 확인  ^X 끝내기  Tab 미리보기  q 종료'
    ((PICK)) && help='↑↓ 선택  Enter 이동하고 닫기  Space 확인  ^X 끝내기  Tab 미리보기  Esc·Alt+` 닫기'
    ((WINMODE)) && help='↑↓ 선택  Enter 이동  Space 확인  ^X 끝내기  Tab 미리보기  q·Esc·Alt+` 돌아가기'
    # 열려 있지 않아 숨긴 백그라운드 세션이 있으면 a로 켜고 끈다
    if ((N_QUIET)); then
        if ((SHOW_ALL)); then help+='  a 열린 세션만'
        else help+="  a 숨긴 bg ${N_QUIET}개 보기"
        fi
    fi
    # 알림은 처음 보인 때부터 3초 동안 도움말 자리에 둔다 (2초 갱신에 바로 지워지지 않게)
    if [[ -n "$MSG" ]]; then
        [[ "$MSG" != "$MSG_SHOWN" ]] && { MSG_SHOWN=$MSG; MSG_AT=$now; }
        if ((now - MSG_AT < 3)); then help=$MSG; else MSG= MSG_SHOWN=; fi
    fi
    printf '%s' "${E}[H${buf}${E}[J${E}[${H};1H${E}[90m${help}${E}[0m${E}[K"
}

# 선택한 창의 화면을 받아 PREV_CACHE에 둔다 (미리보기가 보일 때만)
fetch_preview() {
    PREV_PENDING=0
    ((PREV_ON && PSMUX_OK)) || return 1
    # SEL_PANE은 render가 맞춰 둔 선택한 행의 키다 (load 직후에는 SEL 번호가 다른 행을 가리킬 수 있다).
    # 그 행이 떠 있는 창을 찾는다 (백그라운드 세션은 그 세션을 보여 주는 창)
    local p= i
    for i in "${ORDER[@]}"; do
        [[ "${R_PANE[i]}" == "$SEL_PANE" ]] && { view_key "$i"; p=$VK; break; }
    done
    [[ -n "$p" && -n "${P_TGT[$p]-}" ]] || return 1
    PREV_CACHE[$p]=$("$PSMUX" capture-pane -p -t "${P_TGT[$p]}" 2>/dev/null)
    PREV_FRESH=$p
}

# 보여 주는 창을 모르는 백그라운드 세션(번호 i)을 새 window에서 연다. $2=지금 있는 창의 키 (없어도 됨).
# 새 window는 지금 psmux 세션에 만들고 세션 이름을 붙이며, 그 안에서 'agentmon.sh attach <jobId>'를 Git Bash로
# 실행한다 (claude attach가 끝나면 window도 닫힌다). Git Bash에서 띄워야 다음 갱신 때 /proc에서 그 프로세스를 찾아
# 이 행의 WINDOW 칸이 새 window로 바뀐다 (assign_views). 명령은 psmux가 PowerShell을 거쳐 실행하므로
# 공백·따옴표가 없게 짧은 경로(C:/PROGRA~1/...)만 쓴다. 열었으면 0
open_bg() {
    local i=$1 cur=${2:-} job sess= name paths root self out
    job=${S_BJOB[${R_SID[i]}]-}
    [[ "$job" =~ ^[A-Za-z0-9_-]+$ ]] || { MSG='이 세션의 job id를 알 수 없습니다'; return 1; }
    [[ -n "$cur" ]] && sess=${P_SESS[$cur]-}
    # 지금 어느 psmux 세션에 있는지 모르면(psmux 밖에서 실행) 만들 곳이 없다
    if [[ -z "$sess" && -z "${TMUX:-}" ]]; then
        MSG="psmux 밖이라 새 window를 만들 수 없습니다: ${R_PROMPT[i]} 로 여세요"
        return 1
    fi
    self=$SELF
    [[ "$self" == /* || "$self" == [A-Za-z]:* ]] || self="$PWD/$self"
    paths=$(cygpath -m -s / "$self" 2>/dev/null)
    root=${paths%%$'\n'*}; self=${paths#*$'\n'}
    root=${root%$'\r'}; self=${self%$'\r'}
    if [[ -z "$paths" || "$root" == "$paths" || "$root$self" == *" "* ]]; then
        MSG="Git Bash·agentmon 경로를 찾지 못했습니다: ${R_PROMPT[i]} 로 여세요"
        return 1
    fi
    # window 이름: 세션 이름 (없으면 job id). 길면 20자까지
    name=${R_NAME[i]}
    [[ -n "$name" && "$name" != - ]] || name=$job
    name=${name:0:20}
    out=$("$PSMUX" new-window ${sess:+-t "$sess:"} -n "$name" -P -F '#{pane_id}' "${root%/}/bin/bash.exe $self attach $job" 2>/dev/null)
    if [[ ! "$out" =~ ^%[0-9]+ ]]; then
        MSG="새 window를 만들지 못했습니다: ${R_PROMPT[i]} 로 여세요"
        return 1
    fi
    mark_seen "$i"
    MSG="${R_NAME[i]} 세션을 새 window에 열었습니다"
    return 0
}

# 번호 i의 세션을 끝낸다: 한 번 더 확인받고 그 pane을 닫는다 (Ctrl+X)
kill_row() {
    local i=$1 key=${R_PANE[$1]} ans= k n_win=0 n_sess=0 warn=
    local tgt=${P_TGT[$key]-} sess=${P_SESS[$key]-} loc=${P_LOC[$key]-}
    if ((!IS_TTY)); then MSG='터미널에서 실행할 때만 끝낼 수 있습니다'; return; fi
    if [[ -n "${R_BG[i]-}" ]]; then MSG="백그라운드 세션은 ${R_PROMPT[i]/attach/stop} 로 끝냅니다"; return; fi
    [[ -n "$tgt" ]] || { MSG='그 창을 찾지 못했습니다'; return; }
    if [[ -n "$SELF_KEY" && "$key" == "$SELF_KEY" ]]; then MSG='agentmon이 떠 있는 창은 끝낼 수 없습니다'; return; fi
    # 그 window·세션에 남는 pane이 없으면 window·psmux 세션도 함께 닫힌다
    for k in "${!P_SESS[@]}"; do
        [[ "${P_SESS[$k]}" == "$sess" ]] || continue
        ((n_sess++))
        [[ "${P_LOC[$k]}" == "$loc" ]] && ((n_win++))
    done
    if ((n_sess <= 1)); then warn=" psmux 세션 $sess 의 마지막 창이라 세션도 끝납니다."
    elif ((n_win <= 1)); then warn=" window $loc 의 마지막 창이라 window도 닫힙니다."
    fi
    project_of "${R_CWD[i]}"
    printf '\033[%d;1H\033[K\033[31m%s %s / %s 세션을 끝내고 창(%s)을 닫을까요? 하던 작업은 멈추고 되돌릴 수 없습니다.%s Ctrl+X 한 번 더(또는 y) 끝내기 · 다른 키 취소\033[0m' \
        "$SCR_H" "$loc" "$PROJ" "${R_NAME[i]}" "${P_ID[$key]}" "$warn"
    # 한 번 더 Ctrl+X(또는 y)면 끝낸다. 한글 입력 상태에서도 Ctrl+X는 그대로 들어온다
    IFS= read -rsn1 ans
    [[ "$ans" == $'\030' || "$ans" == [yY] ]] || { MSG='끝내지 않았습니다'; return; }
    if "$PSMUX" kill-pane -t "$tgt" >/dev/null 2>&1; then
        MSG="$loc ${R_NAME[i]} 세션을 끝냈습니다"
        rm -f "$STATE_DIR/$key" 2>/dev/null
        load
        PREV_FRESH=
    else
        MSG="창 $loc 을(를) 닫지 못했습니다"
    fi
}

# (--window) 이 창의 키·세션을 알아 두고, 이 window가 지금 보이는지에 따라 HIDDEN을 맞춘다. load 뒤에 부른다
win_update() {
    ((WINMODE)) || return 0
    if [[ -z "$SELF_KEY" ]]; then
        server_of_env
        [[ -n "$SRV" && "${TMUX_PANE:-}" =~ ^%[0-9]+$ ]] && SELF_KEY="$SRV-${TMUX_PANE#%}"
    fi
    [[ -n "$SELF_KEY" && -n "${P_SESS[$SELF_KEY]+x}" ]] || return 0
    SELF_SESS=${P_SESS[$SELF_KEY]}
    if [[ "${P_ACT[$SELF_KEY]-}" == 1 ]]; then HIDDEN=0; else HIDDEN=1; fi
}

# (--window) 직전에 보던 window로 돌아간다. agentmon은 끝내지 않는다
go_back() {
    "$PSMUX" last-window ${SELF_SESS:+-t "$SELF_SESS"} >/dev/null 2>&1 || { MSG='돌아갈 창이 없습니다'; return; }
    HIDDEN=1
}

handle_key() {
    local k=$1 rest=
    if [[ "$k" == $'\033' ]]; then
        IFS= read -rsn2 -t 0.05 rest
        k+=$rest
    fi
    local total=${#ORDER[@]}
    case "$k" in
        $'\033[A'|$'\033OA'|k) ((SEL > 0)) && ((SEL--)) ;;
        $'\033[B'|$'\033OB'|j) ((SEL < total - 1)) && ((SEL++)) ;;
        g) SEL=0 ;;
        G) SEL=$((total - 1)) ;;
        # Tab: 미리보기 켜고 끄기 (한글 입력 상태에서도 그대로 들어온다)
        $'\t') PREVIEW=$((1 - PREVIEW)) ;;
        # Ctrl+X: 고른 세션을 끝낸다 (Ctrl+X를 한 번 더 누르거나 y면 그 pane을 닫는다)
        $'\030')
            ((total)) || return 0
            if ((!PSMUX_OK)); then MSG='psmux에 연결하지 못해 끝낼 수 없습니다'
            else kill_row "${ORDER[SEL]}"
            fi
            ;;
        r|R) load; win_update; PREV_FRESH= ;;
        # Space: 고른 세션의 완료·실패를 열지 않고 확인한 것으로 표시한다 (한글 입력 상태에서도 그대로 들어온다).
        # 열려 있지 않은 백그라운드 세션이면 목록에서 숨는다
        ' ')
            ((total)) || return 0
            if ack_row "${ORDER[SEL]}"; then load; win_update; PREV_FRESH=; fi
            ;;
        # a: 열려 있지 않고 손도 필요 없는 백그라운드 세션을 보이거나 숨긴다
        a|A) SHOW_ALL=$((1 - SHOW_ALL)); load; win_update; PREV_FRESH= ;;
        # Esc만 눌렀다 (방향키 등은 위에서 뒤 글자까지 읽어 여기 오지 않는다). 한글 입력 중에도 그대로 들어온다
        $'\033')
            if ((PICK)); then exit 0
            elif ((WINMODE)); then go_back
            else return 1
            fi
            ;;
        # psmux는 popup이 떠 있는 동안 누른 Alt+`을 단축키로 쓰지 않고 Alt를 뗀 `으로 popup에 넘긴다.
        # 그래서 popup을 연 Alt+`으로 다시 닫을 수 있다 (`은 다른 데 쓰지 않고, 한글 입력 중에도 그대로 들어온다).
        # window 방식에서는 돌아간다
        '`'|$'\033`')
            if ((PICK)); then exit 0
            elif ((WINMODE)); then go_back
            else return 1
            fi
            ;;
        ''|$'\r'|$'\n')
            ((total)) || return 0
            view_key "${ORDER[SEL]}"
            if [[ -n "${R_BG[${ORDER[SEL]}]-}" && -z "$VK" ]]; then
                # 보여 주는 창을 모르는 백그라운드 세션: 갈 창이 없으니 새 window를 만들어 거기서 연다.
                # 못 열어도 완료·실패 표시는 확인한 것으로 둔다
                mark_seen "${ORDER[SEL]}"
                if ((!PSMUX_OK)); then MSG="psmux에 연결하지 못했습니다: ${R_PROMPT[${ORDER[SEL]}]} 로 여세요"
                elif PKEY=$SELF_KEY; [[ -n "$PKEY" ]] || pane_key "${TMUX_PANE:-}"; open_bg "${ORDER[SEL]}" "$PKEY"; then
                    ((PICK)) && exit 0
                    ((WINMODE)) && HIDDEN=1
                    load; PREV_FRESH=
                fi
            elif ((!PSMUX_OK)); then MSG='psmux에 연결하지 못해 이동할 수 없습니다'
            elif PKEY=$SELF_KEY; [[ -n "$PKEY" ]] || pane_key "${TMUX_PANE:-}"; goto_row "${ORDER[SEL]}" "$PKEY"; then
                ((PICK)) && exit 0
                ((WINMODE)) && HIDDEN=1
            else view_key "${ORDER[SEL]}"; MSG="창 ${P_LOC[${VK:-_}]:-?}(으)로 이동하지 못했습니다"
            fi
            ;;
        # q: 목록 화면은 끝내고 --window는 돌아간다. popup(--pick)은 Esc·Alt+`으로만 닫는다 (한글 입력 중 ㅂ과 헷갈리지 않게)
        q|Q)
            if ((PICK)); then return 1
            elif ((WINMODE)); then go_back
            else exit 0
            fi
            ;;
        $'\003') exit 0 ;;
        *) return 1 ;;
    esac
    [[ "$k" == $'\033[A' || "$k" == $'\033OA' || "$k" == k || "$k" == $'\033[B' || "$k" == $'\033OB' || "$k" == j || "$k" == g || "$k" == G ]] && \
        ((total)) && SEL_PANE=${R_PANE[${ORDER[SEL]}]}
    return 0
}

cmd_ui() {
    WANT_COLOR=1
    # 시작을 빠르게: 외부 명령을 줄이고(Git Bash에서 하나에 60~100ms) 겹쳐서 돌린다.
    # - 창 목록은 백그라운드로 먼저 요청해 두고 그동안 stty와 세션 파일 읽기를 한다
    # - stty는 한 번만 부른다: 입력 모드를 바꾸면서 화면 크기(size)도 함께 받는다. 끌 때는 바꾼 것(echo·icanon)만
    #   되돌리므로 원래 설정을 따로 읽어 두지 않는다. (checkwinsize는 이 스크립트에서 LINES·COLUMNS를 채우지 않아
    #   크기를 읽으려고 stty를 한 번 더 부르고 있었다)
    prefetch_panes
    if [[ -t 0 ]]; then
        IS_TTY=1
        local sz
        sz=$(stty -echo -icanon min 1 time 0 size 2>/dev/null)
        if [[ "$sz" =~ ^([0-9]+)\ ([0-9]+)$ ]] && ((BASH_REMATCH[1] > 0 && BASH_REMATCH[2] > 0)); then
            SCR_H=${BASH_REMATCH[1]} SCR_W=${BASH_REMATCH[2]} SIZE_DIRTY=0
        fi
    fi
    cleanup() {
        ((IS_TTY)) && stty echo icanon 2>/dev/null
        printf '\033[0m\033[?7h\033[?25h\033[?1049l'
    }
    trap 'exit 0' INT TERM
    trap cleanup EXIT
    trap 'SIZE_DIRTY=1' WINCH
    # 대체 화면, 커서 숨김, 줄 끝 자동 줄바꿈 끔 (넘치는 줄이 화면을 밀지 않게)
    printf '\033[?1049h\033[?25l\033[?7l\033[H\033[2J'

    # 첫 화면은 빨리: 화면에서 알아내 둔 짝(VIEW_CACHE)이 있으면 그대로 쓰고, 다음 갱신부터 다시 확인한다.
    # 세션 색도 저장해 둔 것으로 먼저 그리고, 바뀐 기록을 읽는 grep(하위 프로세스 하나에 100ms 넘게)은 그린 뒤에
    # 띄운다. 그 결과는 다음 갱신의 load가 받는다
    VIEW_LAZY=1 COLOR_LAZY=1
    load
    VIEW_LAZY=0 COLOR_LAZY=0
    win_update
    render
    load_colors
    local last now key wait_s every
    printf -v last '%(%s)T' -1
    while true; do
        if ((IS_TTY)); then
            # 미리보기를 받을 게 있으면 키 입력이 0.1초 멈출 때까지만 기다린다.
            # 가려져 있으면(--window) 받을 것도 그릴 것도 없으니 길게 기다린다 (키가 오면 바로 깬다)
            wait_s=0.2
            ((PREV_PENDING)) && wait_s=0.1
            ((HIDDEN)) && wait_s=1
            if IFS= read -rsn1 -t "$wait_s" key; then
                if ((HIDDEN)); then
                    # 가려진 동안의 목록은 오래됐다: 키가 왔으면 다시 보이는 것이니 먼저 새로 읽는다.
                    # (Alt+` 단축키가 이 window를 고르면서 r을 보낸다)
                    HIDDEN=0
                    load; win_update; HIDDEN=0; PREV_FRESH=
                    printf -v last '%(%s)T' -1
                    [[ "$key" == [rR] ]] && { render; continue; }
                fi
                handle_key "$key" && render
                continue
            fi
        else
            sleep 0.2
        fi
        # 키 입력이 멈췄다: 선택한 창의 화면을 받아 미리보기를 채운다
        if ((PREV_PENDING && !HIDDEN)); then fetch_preview && render; fi
        # 창 크기가 바뀌었으면 갱신 주기를 기다리지 않고 다시 그린다
        ((SIZE_DIRTY)) && render
        printf -v now '%(%s)T' -1
        every=$INTERVAL
        ((HIDDEN)) && every=$HIDDEN_INTERVAL
        if ((now - last >= every)); then
            load
            win_update
            PREV_FRESH=
            ((HIDDEN)) || fetch_preview
            render
            last=$now
        fi
    done
}

# 새 window 안에서 백그라운드 세션을 연다 (open_bg가 만든 window의 명령). claude attach가 오류로 끝나거나
# 3초 안에 끝나면 (세션이 없음·다른 터미널에서 열려 있음 등) 메시지를 읽을 수 있게 키를 기다렸다가 닫는다
cmd_attach() {
    local job=${1:-} rc start=$SECONDS
    if [[ ! "$job" =~ ^[A-Za-z0-9_-]+$ ]]; then
        printf '사용: agentmon.sh attach <jobId>\n' >&2
        exit 1
    fi
    claude attach "$job"
    rc=$?
    if ((rc != 0 || SECONDS - start < 3)); then
        printf '\n[agentmon] claude attach %s 가 바로 끝났습니다 (종료 코드 %d). 아무 키나 누르면 이 창을 닫습니다. ' "$job" "$rc"
        IFS= read -rsn1 _
    fi
    exit 0
}

# ---------------------------------------------------------------- 진입점

case "${1:-}" in
    jump) shift; cmd_jump "$@" ;;
    summary) cmd_summary ;;
    list) shift; cmd_list "$@" ;;
    attach) shift; cmd_attach "$@" ;;
    ack) shift; cmd_ack "$@" ;;
    sessions) cmd_sessions ;;
    --pick) PICK=1; PREVIEW=0; cmd_ui ;;
    --window) WINMODE=1; PREVIEW=0; cmd_ui ;;
    ''|ui) cmd_ui ;;
    -h|--help) sed -n '2,/^$/{/^$/!p}' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    *) printf '알 수 없는 명령: %s (agentmon.sh --help)\n' "$1" >&2; exit 1 ;;
esac
