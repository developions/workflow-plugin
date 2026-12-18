#!/usr/bin/env bash
# psmux 창마다 떠 있는 Claude Code 세션의 상태(입력 대기·실패·완료·작업 중·대기)를 한 화면에 보여 주고,
# 고른 세션의 창으로 이동한다. 상태는 sysmon 플러그인의 hook(agentmon-hook.sh)이
# ~/.claude/agentmon/state/에 남긴 것을 읽고, 세션 이름은 ~/.claude/sessions/*.json에서 가져온다.
#
# 사용:
#   agentmon.sh                 목록 화면. ↑↓(k/j) 선택, Enter 이동, i 프롬프트 보내기,
#                               p 미리보기 켜고 끄기, q 종료
#   agentmon.sh --pick          목록에서 Enter로 이동하면 바로 끝난다. 미리보기는 꺼진 채로 시작한다
#                               (psmux display-popup용)
#   agentmon.sh jump <상태> [현재 pane]
#                               need|fail|done|working|latest 상태의 창으로 이동한다. 오래된 것부터,
#                               이미 그 상태의 창에 있으면 다음 창으로 (다시 누르면 차례로 돈다)
#   agentmon.sh summary         psmux 상태줄용 요약 (예: need 2 fail 1). psmux를 부르지 않는다
#   agentmon.sh list            상태 목록을 한 번 출력한다
# 환경 변수: AGENTMON_INTERVAL 목록 갱신 주기(초, 기본 2)
# Windows Git Bash + psmux(tmux 호환) 전용.

export LC_CTYPE=C.UTF-8

STATE_DIR="$HOME/.claude/agentmon/state"
SESS_DIR="$HOME/.claude/sessions"
INTERVAL=${AGENTMON_INTERVAL:-2}
[[ "$INTERVAL" =~ ^[1-9][0-9]*$ ]] || INTERVAL=2

PSMUX=$(command -v psmux || command -v tmux)

# 상태별 정렬 순서·아이콘·색
declare -A PRIO=([need]=0 [fail]=1 [done]=2 [working]=3 [idle]=4 [gone]=5)
declare -A ICON=([need]='●' [fail]='✕' [done]='✓' [working]='◐' [idle]='○' [gone]='·')
declare -A COLOR=([need]='35' [fail]='31' [done]='32' [working]='33' [idle]='90' [gone]='2')
declare -A LABEL=([need]='입력 대기' [fail]='실패' [done]='완료' [working]='작업 중' [idle]='대기' [gone]='종료됨' [latest]='최근 변경')

# ---------------------------------------------------------------- 데이터

# 파일 하나를 C에 읽는다 (외부 프로그램 없이)
slurp() { C=; IFS= read -r -d '' C < "$1"; }

# JSON 문자열 필드 하나를 V에 꺼낸다
jfield() {
    V=
    [[ $2 =~ \"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*)\" ]] && V=${BASH_REMATCH[1]}
}

# 세션 id → 이름 (~/.claude/sessions/*.json)
load_sessions() {
    S_NAME=()
    local f
    for f in "$SESS_DIR"/*.json; do
        [[ -f "$f" ]] || continue
        slurp "$f"
        jfield sessionId "$C"; local sid=$V
        [[ -n "$sid" ]] || continue
        jfield name "$C"
        S_NAME[$sid]=${V:--}
    done
}

# psmux 창 목록: pane id → 위치(main:1)·세션 이름·윈도우 id
load_panes() {
    P_LOC=(); P_SESS=(); P_WIN=()
    PSMUX_OK=0
    [[ -n "$PSMUX" ]] || return
    local out line id sess win idx
    out=$("$PSMUX" list-panes -a -F '#{pane_id}|#{session_name}|#{window_id}|#{window_index}' 2>/dev/null) || return
    PSMUX_OK=1
    while IFS='|' read -r id sess win idx; do
        id=${id%$'\r'}; idx=${idx%$'\r'}
        [[ "$id" == %* ]] || continue
        P_LOC[$id]="$sess:$idx"; P_SESS[$id]=$sess; P_WIN[$id]=$win
    done <<< "$out"
}

# 상태 파일을 읽어 R_* 배열에 담고, ORDER에 상태 순서(→ 오래된 순)대로 번호를 담는다.
# $1=nopanes 이면 psmux를 부르지 않는다 (상태줄 요약용)
load() {
    declare -gA S_NAME P_LOC P_SESS P_WIN
    load_sessions
    if [[ "${1:-}" == nopanes ]]; then PSMUX_OK=0; P_LOC=(); else load_panes; fi
    R_PANE=(); R_STATE=(); R_TIME=(); R_SEEN=(); R_SID=(); R_CWD=(); R_NAME=(); ORDER=()
    local f n st t seen sid cwd pane i=0 keys=
    for f in "$STATE_DIR"/*; do
        [[ -f "$f" ]] || continue
        n=${f##*/}
        [[ "$n" =~ ^[0-9]+$ ]] || continue
        IFS=$'\t' read -r st t seen sid cwd < "$f" || continue
        pane="%$n"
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
        R_PANE[i]=$pane; R_STATE[i]=$st; R_TIME[i]=$t; R_SEEN[i]=${seen:-0}; R_SID[i]=$sid; R_CWD[i]=$cwd
        keys+="${PRIO[$st]} $t $i"$'\n'
        ((i++))
    done
    ((i)) || return 0
    local p tt idx
    while read -r p tt idx; do ORDER+=("$idx"); done < <(printf '%s' "$keys" | sort -n -k1,1 -k2,2)
}

# 확인함 표시: 상태와 시각이 그대로일 때만 seen=1로 다시 쓴다
mark_seen() {
    local i=$1 f="$STATE_DIR/${R_PANE[$1]#%}" st t seen sid cwd
    [[ "${R_SEEN[i]}" == 1 ]] && return
    IFS=$'\t' read -r st t seen sid cwd < "$f" 2>/dev/null || return
    [[ "$st" == "${R_STATE[i]}" && "$t" == "${R_TIME[i]}" ]] || return
    printf '%s\t%s\t1\t%s\t%s\n' "$st" "$t" "$sid" "$cwd" > "$f" 2>/dev/null
    R_SEEN[i]=1
}

# 번호 i의 창으로 이동한다. $2=지금 있는 pane
goto_row() {
    local i=$1 cur=${2:-} pane=${R_PANE[$1]}
    ((PSMUX_OK)) || return 1
    local sess=${P_SESS[$pane]} win=${P_WIN[$pane]}
    if [[ -z "$cur" || "${P_SESS[$cur]-}" != "$sess" ]]; then
        "$PSMUX" switch-client -t "$sess" >/dev/null 2>&1
    fi
    "$PSMUX" select-window -t "$win" >/dev/null 2>&1 || return 1
    "$PSMUX" select-pane -t "$pane" >/dev/null 2>&1 || return 1
    mark_seen "$i"
    return 0
}

# 글을 pane에 붙여넣고 Enter를 보낸다. 이름 붙은 버퍼를 쓰고 바로 지워 사용자의 붙여넣기 버퍼는 건드리지 않는다.
# -p(bracketed paste)로 보내 Claude Code가 한 덩어리로 받게 하고, 붙여넣기가 끝난 뒤에 Enter를 보낸다.
send_prompt() {
    local pane=$1 text=$2
    "$PSMUX" set-buffer -b agentmon -- "$text" >/dev/null 2>&1 || return 1
    "$PSMUX" paste-buffer -p -d -b agentmon -t "$pane" >/dev/null 2>&1 || return 1
    sleep 0.15
    "$PSMUX" send-keys -t "$pane" Enter >/dev/null 2>&1
}

# ---------------------------------------------------------------- jump·summary·list

cmd_jump() {
    local want=${1:-need} cur=${2:-${TMUX_PANE:-}}
    [[ -n "${LABEL[$want]+x}" && "$want" != gone ]] || { printf '알 수 없는 상태: %s (need|fail|done|working|idle|latest)\n' "$want" >&2; exit 1; }
    load
    if ((!PSMUX_OK)); then
        printf 'agentmon: psmux에 연결하지 못했습니다\n' >&2
        exit 1
    fi
    local cand=() i
    if [[ "$want" == latest ]]; then
        local keys= t idx
        for i in "${ORDER[@]}"; do
            [[ "${R_STATE[i]}" != gone && "${R_PANE[i]}" != "$cur" ]] && keys+="${R_TIME[i]} $i"$'\n'
        done
        while read -r t idx; do [[ -n "$idx" ]] && cand+=("$idx"); done < <(printf '%s' "$keys" | sort -rn -k1,1)
        cand=("${cand[@]:0:1}")
    else
        for i in "${ORDER[@]}"; do [[ "${R_STATE[i]}" == "$want" ]] && cand+=("$i"); done
    fi
    if ((${#cand[@]} == 0)); then
        "$PSMUX" display-message "agentmon: ${LABEL[$want]} 세션이 없습니다" >/dev/null 2>&1
        exit 0
    fi
    # 지금 창이 목록에 있으면 그다음 창, 아니면 가장 오래된 창
    local target=${cand[0]} k
    for k in "${!cand[@]}"; do
        if [[ "${R_PANE[${cand[k]}]}" == "$cur" ]]; then
            target=${cand[$(( (k + 1) % ${#cand[@]} ))]}
            break
        fi
    done
    if [[ "${R_PANE[target]}" == "$cur" ]]; then
        "$PSMUX" display-message "agentmon: ${LABEL[$want]} 세션은 지금 창뿐입니다" >/dev/null 2>&1
        mark_seen "$target"
        exit 0
    fi
    goto_row "$target" "$cur" || "$PSMUX" display-message "agentmon: 창 ${R_PANE[target]}(으)로 이동하지 못했습니다" >/dev/null 2>&1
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

# 화면 폭: 한글 등 ASCII 밖의 글자는 두 칸
disp_width() {
    local ascii=${1//[^ -~]/}
    DW=$(( ${#1} * 2 - ${#ascii} ))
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

cmd_list() {
    load
    local i now
    printf -v now '%(%s)T' -1
    printf '%-7s %-8s %-6s %-9s %s\n' PANE STATE AGE WINDOW 'PROJECT / SESSION'
    for i in "${ORDER[@]}"; do
        format_age $((now - R_TIME[i]))
        project_of "${R_CWD[i]}"
        printf '%-7s %-8s %-6s %-9s %s / %s\n' "${R_PANE[i]}" "${R_STATE[i]}" "$AGE" \
            "${P_LOC[${R_PANE[i]}]:--}" "$PROJ" "${R_NAME[i]}"
    done
}

# ---------------------------------------------------------------- 목록 화면

SEL=0          # ORDER 안의 선택 위치
SEL_PANE=
OFFSET=0
PREVIEW=1
PICK=0
MSG=           # 도움말 자리에 잠시 보일 알림
MSG_SHOWN=
MSG_AT=0
SCR_H=24       # 화면 높이·폭 (입력 줄 위치에도 쓴다)
SCR_W=80
SIZE_DIRTY=1   # 1이면 다음에 그릴 때 화면 크기를 다시 읽는다 (처음, 창 크기가 바뀌었을 때)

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

    # 줄 배분: 머리 2줄 + 목록 + (구분선 + 미리보기) + 도움말 1줄
    local avail=$((H - 3)) list_h prev_h=0
    if ((PREVIEW && total && PSMUX_OK)); then
        prev_h=$((avail - 1 - total))
        ((prev_h > 15)) && prev_h=15
        ((prev_h < avail / 2 - 1)) && prev_h=$((avail / 2 - 1))
        ((prev_h < 3)) && prev_h=0
    fi
    list_h=$((avail - (prev_h ? prev_h + 1 : 0)))
    ((list_h < 1)) && list_h=1
    ((SEL < OFFSET)) && OFFSET=$SEL
    ((SEL >= OFFSET + list_h)) && OFFSET=$((SEL - list_h + 1))
    ((OFFSET > total - list_h)) && OFFSET=$((total - list_h))
    ((OFFSET < 0)) && OFFSET=0

    local -A cnt=()
    local i st s
    for i in "${ORDER[@]}"; do ((cnt[${R_STATE[i]}]++)); done

    local buf="${E}[1magentmon${E}[0m  " clock
    for s in need fail done working idle; do
        buf+="${E}[${COLOR[$s]}m${ICON[$s]} $s ${cnt[$s]:-0}${E}[0m  "
    done
    printf -v clock '%(%H:%M:%S)T' -1
    buf+="${E}[90m$clock${E}[0m${E}[K"$'\n'

    local w_state=9 w_age=6 w_win=9 w_proj=16 line
    local w_name=$((W - 3 - w_state - w_age - w_win - w_proj - 4))
    ((w_name < 8)) && w_name=8
    printf -v line '   %-*s %-*s %-*s %-*s %s' $w_state STATE $w_age AGE $w_win WINDOW $w_proj PROJECT SESSION
    buf+="${E}[90m$line${E}[0m${E}[K"$'\n'

    if ((total == 0)); then
        buf+="${E}[K"$'\n'"  기록된 세션이 없습니다. psmux 창에서 Claude Code를 실행하면 여기에 나타납니다.${E}[K"$'\n'
    fi
    local row end=$((OFFSET + list_h)) sel ptr style proj name loc stw
    ((end > total)) && end=$total
    for ((row = OFFSET; row < end; row++)); do
        i=${ORDER[row]}
        st=${R_STATE[i]}
        format_age $((now - R_TIME[i]))
        loc=${P_LOC[${R_PANE[i]}]:--}
        project_of "${R_CWD[i]}"; fit "$PROJ" "$w_proj"; proj=$F
        fit "${R_NAME[i]}" "$w_name"; name=$F
        # 확인하지 않은 입력 대기·실패·완료는 굵게
        style=
        [[ "${R_SEEN[i]}" != 1 && ( "$st" == need || "$st" == fail || "$st" == done ) ]] && style="${E}[1m"
        sel= ptr=' '
        ((row == SEL)) && { sel="${E}[7m"; ptr='▶'; }
        printf -v stw '%-*s' $((w_state - 2)) "$st"
        printf -v line '%-*s %-*s' $w_age "$AGE" $w_win "$loc"
        buf+="${sel}${ptr} ${style}${E}[${COLOR[$st]}m${ICON[$st]} ${stw}${E}[0m${sel}${style} ${line} ${proj} ${name}${E}[0m${E}[K"$'\n'
    done

    # 미리보기: 선택한 창의 마지막 줄들
    if ((prev_h && total)); then
        local p=${R_PANE[${ORDER[SEL]}]} cap l rule=
        local -a lines=()
        printf -v rule '%*s' $((W > 30 ? W - 30 : 10)) ''
        buf+="${E}[90m── 미리보기 ${p} ${P_LOC[$p]:-} ${rule// /─}${E}[0m${E}[K"$'\n'
        cap=$("$PSMUX" capture-pane -p -t "$p" 2>/dev/null)
        mapfile -t lines <<< "$cap"
        local last=$((${#lines[@]} - 1))
        while ((last >= 0)) && [[ -z "${lines[last]//[[:space:]]/}" ]]; do ((last--)); done
        local from=$((last - prev_h + 1))
        ((from < 0)) && from=0
        for ((k = from; k <= last; k++)); do
            l=${lines[k]%$'\r'}
            buf+="${E}[2m${l}${E}[0m${E}[K"$'\n'
        done
    fi

    local help='↑↓ 선택  Enter 이동  i 입력  p 미리보기  q 종료'
    ((PICK)) && help='↑↓ 선택  Enter 이동하고 닫기  i 입력  p 미리보기  q 닫기'
    # 알림은 처음 보인 때부터 3초 동안 도움말 자리에 둔다 (2초 갱신에 바로 지워지지 않게)
    if [[ -n "$MSG" ]]; then
        [[ "$MSG" != "$MSG_SHOWN" ]] && { MSG_SHOWN=$MSG; MSG_AT=$now; }
        if ((now - MSG_AT < 3)); then help=$MSG; else MSG= MSG_SHOWN=; fi
    fi
    printf '%s' "${E}[H${buf}${E}[J${E}[${H};1H${E}[90m${help}${E}[0m${E}[K"
}

# 맨 아래 줄에서 프롬프트를 받아 번호 i의 세션에 보낸다. 빈 줄·Ctrl+C면 보내지 않는다
prompt_row() {
    local i=$1 pane=${R_PANE[$1]} st=${R_STATE[$1]} ans= text= rc
    if [[ -z "$TTY_SAVED" ]]; then MSG='터미널에서 실행할 때만 입력할 수 있습니다'; return; fi
    if [[ "$st" == gone ]]; then MSG="창 ${pane}의 Claude가 끝나서 보낼 수 없습니다"; return; fi
    project_of "${R_CWD[i]}"
    local where="${P_LOC[$pane]:-$pane} $PROJ / ${R_NAME[i]}"
    printf '\033[%d;1H\033[K' "$SCR_H"
    # 입력 대기 중이면 권한 확인 창일 수 있다: 보낸 글자가 선택지를 누를 수 있으니 한 번 더 묻는다
    if [[ "$st" == need ]]; then
        printf '\033[35m%s 은(는) 입력 대기 중입니다. 권한 확인 창이면 보낸 글이 선택지를 누를 수 있습니다. 계속할까요? y/N\033[0m' "$where"
        IFS= read -rsn1 ans
        [[ "$ans" == [yY] ]] || { MSG='보내지 않았습니다'; return; }
        printf '\033[%d;1H\033[K' "$SCR_H"
    fi
    # 줄 편집(read -e)을 위해 터미널을 원래대로 돌리고, 커서와 줄바꿈을 켠다
    stty "$TTY_SAVED" 2>/dev/null
    printf '\033[?25h\033[?7h'
    # read -e는 SIGINT trap이 있으면 Ctrl+C에도 입력을 계속 받는다. 그래서 하위 셸에서 기본 동작으로 받아
    # Ctrl+C면 하위 셸만 끝나게 한다. 줄 편집 화면은 터미널로, 입력한 글은 fd 3으로 돌려받는다
    trap ':' INT
    text=$( { trap - INT; IFS= read -e -r -p "→ $where (빈 줄·Ctrl+C 취소): " t; rc=$?
              printf '%s' "$t" >&3; exit $rc; } 3>&1 1>/dev/tty )
    rc=$?
    trap 'exit 0' INT
    stty -echo -icanon min 1 time 0 2>/dev/null
    printf '\033[?25l\033[?7l'
    if ((rc != 0)) || [[ -z "${text//[[:space:]]/}" ]]; then MSG='보내지 않았습니다'; return; fi
    if send_prompt "$pane" "$text"; then
        MSG="→ ${P_LOC[$pane]:-$pane} 에 보냈습니다"
    else
        MSG="창 ${pane}에 보내지 못했습니다"
    fi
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
        p|P) PREVIEW=$((1 - PREVIEW)) ;;
        i|I)
            ((total)) || return 0
            if ((!PSMUX_OK)); then MSG='psmux에 연결하지 못해 보낼 수 없습니다'
            else prompt_row "${ORDER[SEL]}"
            fi
            ;;
        r|R) load ;;
        ''|$'\r'|$'\n')
            ((total)) || return 0
            if ((!PSMUX_OK)); then MSG='psmux에 연결하지 못해 이동할 수 없습니다'
            elif goto_row "${ORDER[SEL]}" "${TMUX_PANE:-}"; then
                ((PICK)) && exit 0
            else MSG="창 ${R_PANE[${ORDER[SEL]}]}(으)로 이동하지 못했습니다"
            fi
            ;;
        q|Q|$'\003') exit 0 ;;
        *) return 1 ;;
    esac
    [[ "$k" == $'\033[A' || "$k" == $'\033OA' || "$k" == k || "$k" == $'\033[B' || "$k" == $'\033OB' || "$k" == j || "$k" == g || "$k" == G ]] && \
        ((total)) && SEL_PANE=${R_PANE[${ORDER[SEL]}]}
    return 0
}

cmd_ui() {
    TTY_SAVED=
    if [[ -t 0 ]]; then
        TTY_SAVED=$(stty -g 2>/dev/null)
        stty -echo -icanon min 1 time 0 2>/dev/null
    fi
    cleanup() {
        [[ -n "$TTY_SAVED" ]] && stty "$TTY_SAVED" 2>/dev/null
        printf '\033[0m\033[?7h\033[?25h\033[?1049l'
    }
    trap 'exit 0' INT TERM
    trap cleanup EXIT
    trap 'SIZE_DIRTY=1' WINCH
    # 대체 화면, 커서 숨김, 줄 끝 자동 줄바꿈 끔 (넘치는 줄이 화면을 밀지 않게)
    printf '\033[?1049h\033[?25l\033[?7l\033[H\033[2J'

    load
    render
    local last now key
    printf -v last '%(%s)T' -1
    while true; do
        if [[ -n "$TTY_SAVED" ]]; then
            if IFS= read -rsn1 -t 0.2 key; then
                handle_key "$key" && render
                continue
            fi
        else
            sleep 0.2
        fi
        # 창 크기가 바뀌었으면 갱신 주기를 기다리지 않고 다시 그린다
        ((SIZE_DIRTY)) && render
        printf -v now '%(%s)T' -1
        if ((now - last >= INTERVAL)); then
            load
            render
            last=$now
        fi
    done
}

# ---------------------------------------------------------------- 진입점

case "${1:-}" in
    jump) shift; cmd_jump "$@" ;;
    summary) cmd_summary ;;
    list) cmd_list ;;
    --pick) PICK=1; PREVIEW=0; cmd_ui ;;
    ''|ui) cmd_ui ;;
    -h|--help) sed -n '2,18p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    *) printf '알 수 없는 명령: %s (agentmon.sh --help)\n' "$1" >&2; exit 1 ;;
esac
