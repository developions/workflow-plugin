#!/usr/bin/env bash
# Claude Code 세션들의 사용자 요청을 요청 하나에 한 행씩(요청 요약·상태·걸린 시간·명령 수·커밋) 시간순으로 보여 준다.
# 이력은 sysmon 플러그인의 hook(worklog-hook.sh)이 ~/.claude/worklog/<날짜>.log에 남긴 것을 읽고,
# 세션 이름은 ~/.claude/sessions/*.json(/rename), 색은 세션 기록의 /color에서 가져온다.
#
# 사용:
#   worklog.sh [날짜]       이력 화면. 날짜는 2026-12-18 형식이나 -1(어제)·-2처럼 며칠 전 (기본 오늘).
#                           ↑↓(k/j)·PgUp/PgDn·Home/End(g/G) 스크롤, ←→(h/l) 전날·다음날, t 오늘, q 종료.
#                           맨 아래를 보고 있으면 새 이력을 따라 내려간다
#   worklog.sh list [날짜]  그날 이력을 한 번 출력한다
# 환경 변수: WORKLOG_INTERVAL 새 이력 확인 주기(초, 기본 1), WORKLOG_KEEP_DAYS 이력 보관 일수(기본 30)
# Windows Git Bash 전용 (psmux 밖에서도 된다).

export LC_CTYPE=C.UTF-8

LOG_DIR="$HOME/.claude/worklog"
SESS_DIR="$HOME/.claude/sessions"
PROJ_DIR="$HOME/.claude/projects"
NAME_CACHE="$LOG_DIR/names"          # 세션 id → 이름·색 (세션이 끝나 세션 파일이 없어진 뒤에도 쓰려고 남긴다)
COLOR_STAMP="$LOG_DIR/colors.stamp"
INTERVAL=${WORKLOG_INTERVAL:-1}
[[ "$INTERVAL" =~ ^[1-9][0-9]*$ ]] || INTERVAL=1
KEEP=${WORKLOG_KEEP_DAYS:-30}
[[ "$KEEP" =~ ^[1-9][0-9]*$ ]] || KEEP=30

# 종류별 아이콘·색 (아이콘은 모두 한 칸 글자)
declare -A K_ICON=([req]='◐' [need]='●' [done]='✓' [fail]='✕' [stop]='○' [cmd]='·' [cmdfail]='✕'
                   [commit]='◆' [task_start]='◐' [task_done]='✓')
declare -A K_ICOL=([req]='33' [need]='35' [done]='32' [fail]='31' [stop]='90' [cmd]='90' [cmdfail]='31'
                   [commit]='36' [task_start]='33' [task_done]='32')
declare -A K_TCOL=([need]='35' [fail]='31' [cmdfail]='31' [done]='32' [stop]='90')
# 요청 행의 결과 칸 색
declare -A K_XCOL=([req]='33' [need]='35' [done]='32' [fail]='31' [stop]='90')
# /color 색 이름 → 글자색 SGR (agentmon과 같다)
declare -A NAME_FG=([red]='31' [blue]='34' [green]='32' [yellow]='33' [purple]='35'
                    [orange]='38;5;208' [pink]='38;5;205' [cyan]='36')

# ---------------------------------------------------------------- 데이터

E=$'\033' NL=$'\n'

# 이력 행. 요청 행(L_RQ=1)은 req 줄로 생기고, 같은 세션의 need·resume·done·fail·stop 줄이 그 행의
# 상태(L_KIND)와 결과 칸(L_EXTRA)을 바꾼다. 1.15.0까지의 줄(cmd 등, 요청 없이 남긴 need·done)은 줄마다 한 행
L_T=() L_SID=() L_CWD=() L_KIND=() L_TEXT=() L_EXTRA=() L_RQ=()
N=0
declare -A OPEN=()   # 세션 id → 아직 끝나지 않은 요청 행 번호
FD=         # 읽고 있는 이력 파일의 fd (끝까지 읽은 뒤에도 열어 두고 덧붙는 줄을 이어 읽는다)
PART=       # 덜 써진 마지막 줄
DAY=        # 보고 있는 날짜 (YYYY-MM-DD)와 그날 정오의 epoch
DAY_T=

declare -A S_NAME=() S_COLOR=() S_TRANS=() SEEN_SID=() CACHED=()
CACHE_DIRTY=0

# JSON 문자열 필드 하나를 V에 꺼낸다
jfield() {
    V=
    [[ $2 =~ \"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*)\" ]] && V=${BASH_REMATCH[1]}
}

# 날짜를 epoch(정오)로 → DAY·DAY_T
set_day() {
    DAY_T=$1
    printf -v DAY '%(%Y-%m-%d)T' "$DAY_T"
}

today() { local t; printf -v t '%(%s)T' -1; printf -v TODAY '%(%Y-%m-%d)T' "$t"; NOW=$t; }

# 그날 이력 파일을 처음부터 다시 연다
open_day() {
    [[ -n "$FD" ]] && exec {FD}<&-
    FD= PART=
    L_T=() L_SID=() L_CWD=() L_KIND=() L_TEXT=() L_EXTRA=() L_RQ=()
    N=0
    OPEN=()
    local f="$LOG_DIR/$DAY.log"
    [[ -f "$f" ]] && exec {FD}< "$f"
    read_new
}

# 열어 둔 이력 파일에서 새 줄을 읽는다. 새 줄이 있으면 0
read_new() {
    if [[ -z "$FD" ]]; then
        # 아직 없던 파일이 생겼으면 연다 (그날 첫 이력)
        [[ -f "$LOG_DIR/$DAY.log" ]] || return 1
        exec {FD}< "$LOG_DIR/$DAY.log"
    fi
    local line t sid cwd kind text got=1
    while true; do
        line=
        if IFS= read -r -u "$FD" line; then
            line=$PART$line; PART=
        else
            # 끝: 줄바꿈 없이 남은 조각은 다음에 이어 붙인다
            PART+=$line
            break
        fi
        IFS=$'\t' read -r t sid cwd kind text <<< "$line"
        [[ "$t" =~ ^[0-9]+$ && -n "$kind" ]] || continue
        local o=${OPEN[$sid]-}
        case "$kind" in
            req) OPEN[$sid]=$N ;;
            need|resume|done|fail|stop)
                if [[ -n "$o" ]]; then
                    case "$kind" in
                        need) L_KIND[o]=need; L_EXTRA[o]="승인 대기${text:+: $text}" ;;
                        resume) L_KIND[o]=req; L_EXTRA[o]= ;;
                        *) L_KIND[o]=$kind; L_EXTRA[o]=$text; unset 'OPEN[$sid]' ;;
                    esac
                    got=0
                    continue
                fi
                [[ "$kind" == resume ]] && continue
                ;;
        esac
        L_T[N]=$t L_SID[N]=$sid L_CWD[N]=$cwd L_KIND[N]=$kind L_TEXT[N]=$text L_EXTRA[N]= L_RQ[N]=0
        [[ "$kind" == req ]] && L_RQ[N]=1
        SEEN_SID[$sid]=1
        ((N++))
        got=0
    done
    return $got
}

# 저장해 둔 이름·색을 읽는다
load_cache() {
    [[ -f "$NAME_CACHE" ]] || return 0
    local sid nm cl
    while IFS=$'\t' read -r sid nm cl; do
        [[ -n "$sid" ]] || continue
        CACHED[$sid]=1
        [[ -n "$nm" && "$nm" != - ]] && S_NAME[$sid]=$nm
        [[ -n "$cl" && "$cl" != - ]] && S_COLOR[$sid]=$cl
    done < "$NAME_CACHE"
}

save_cache() {
    ((CACHE_DIRTY)) || return 0
    CACHE_DIRTY=0
    local sid tmp="$NAME_CACHE.new.$$"
    mkdir -p "$LOG_DIR" 2>/dev/null
    {
        # 이력에 나온 세션만 남긴다 (떠 있기만 한 세션까지 쌓지 않게)
        for sid in "${!CACHED[@]}" "${!SEEN_SID[@]}"; do printf '%s\n' "$sid"; done | sort -u |
            while IFS= read -r sid; do
                printf '%s\t%s\t%s\n' "$sid" "${S_NAME[$sid]:--}" "${S_COLOR[$sid]:--}"
            done
    } > "$tmp" 2>/dev/null && mv -f "$tmp" "$NAME_CACHE" 2>/dev/null
    for sid in "${!SEEN_SID[@]}"; do CACHED[$sid]=1; done
    rm -f "$tmp" 2>/dev/null
}

# 떠 있는 세션의 이름을 읽는다 (~/.claude/sessions/*.json)
load_names() {
    local f C sid
    for f in "$SESS_DIR"/*.json; do
        [[ -f "$f" ]] || continue
        C=; IFS= read -r -d '' C < "$f"
        jfield sessionId "$C"; sid=$V
        [[ -n "$sid" ]] || continue
        jfield name "$C"
        V=${V//$'\t'/ }
        if [[ -n "$V" && "${S_NAME[$sid]-}" != "$V" ]]; then
            S_NAME[$sid]=$V
            [[ -n "${SEEN_SID[$sid]-}${CACHED[$sid]-}" ]] && CACHE_DIRTY=1
        fi
    done
}

# 이력에 나온 세션의 /color를 읽는다. 세션 기록에 {"type":"agent-color","agentColor":"red",...} 줄로 남고
# 마지막 줄이 지금 색이다. 기록은 수 MB라 처음 보거나 스탬프 뒤에 바뀐 기록만 grep 한 번으로 읽는다
load_colors() {
    local sid f i cwd line
    local -a files=()
    local -A fsid=()
    for sid in "${!SEEN_SID[@]}"; do
        f=${S_TRANS[$sid]-}
        if [[ -z "$f" ]]; then
            # 기록 폴더 이름은 작업 폴더 경로의 영문자·숫자 아닌 글자를 -로 바꾼 것이다. 없으면 모든 폴더에서 찾는다
            for ((i = N - 1; i >= 0; i--)); do [[ "${L_SID[i]}" == "$sid" ]] && { cwd=${L_CWD[i]}; break; }; done
            f="$PROJ_DIR/${cwd//[^A-Za-z0-9]/-}/$sid.jsonl"
            if [[ ! -f "$f" ]]; then
                for f in "$PROJ_DIR"/*/"$sid".jsonl; do [[ -f "$f" ]] && break; f=; done
            fi
            f=${f:-!}
            S_TRANS[$sid]=$f
        fi
        [[ "$f" == '!' ]] && continue
        if [[ -z "${S_COLOR[$sid]+x}" || ! -f "$COLOR_STAMP" || "$f" -nt "$COLOR_STAMP" ]]; then
            files+=("$f"); fsid[$f]=$sid
        fi
    done
    ((${#files[@]})) || return 0
    mkdir -p "$LOG_DIR" 2>/dev/null
    : > "$COLOR_STAMP" 2>/dev/null
    local -A got=()
    while IFS= read -r line; do
        f=${line%%:\{*}
        [[ "$line" =~ \"agentColor\":\"([a-z]+)\" ]] && got[$f]=${BASH_REMATCH[1]}
    done < <(grep -o -H -E '^\{"type":"agent-color","agentColor":"[a-z]+"' "${files[@]}" 2>/dev/null)
    for f in "${files[@]}"; do
        sid=${fsid[$f]}
        local c=${got[$f]:--}
        if [[ "${S_COLOR[$sid]-}" != "$c" ]]; then S_COLOR[$sid]=$c; CACHE_DIRTY=1; fi
    done
}

refresh_meta() {
    load_names
    load_colors
    save_cache
}

# 오래된 이력을 지운다 (보관 일수 넘은 날짜 파일, 오래 안 쓴 세션 보조 파일)
prune() {
    [[ -d "$LOG_DIR" ]] || return 0
    find "$LOG_DIR" -maxdepth 2 \( -name '*.log' -o -name '*.last' -o -name '*.tasks' -o -name '*.req' \) -type f -mtime +"$KEEP" -delete 2>/dev/null
}

# ---------------------------------------------------------------- 표시

# 화면에서 두 칸을 차지하는 글자: 한글·한자·가나·전각 문자
WIDE_CHARS='ᄀ-ᅟ⺀-꓏가-힣豈-﫿︰-﹏＀-｠￠-￦'

disp_width() {
    local wide=${1//[^$WIDE_CHARS]/}
    DW=$(( ${#1} + ${#wide} ))
}

# 문자열을 화면 폭 $2 칸에 맞춰 자르고 채운 것을 F에 담는다 (넘치면 …)
fit() {
    local s=$1 w=$2
    ((w < 1)) && { F=; return; }
    disp_width "$s"
    if ((DW > w)); then
        ((${#s} > w)) && s=${s:0:w}
        disp_width "$s"
        while ((DW > w - 1)) && ((${#s} > 0)); do s=${s:0:${#s}-1}; disp_width "$s"; done
        s+='…'; ((DW++))
    fi
    printf -v F '%s%*s' "$s" $((w - DW)) ''
}

# 세션 칸에 쓸 이름 → NM (이름이 없으면 프로젝트 폴더 이름), NM_NAMED=1이면 /rename 이름
name_of() {
    NM=${S_NAME[$1]-}
    NM_NAMED=1
    if [[ -z "$NM" ]]; then
        NM_NAMED=0
        local p=${2//\\//}; p=${p%/}
        local home=${USERPROFILE//\\//}
        if [[ -z "$p" || "$p" == - ]]; then NM=${1:0:8}
        elif [[ -n "$home" && "${p,,}" == "${home,,}" ]]; then NM='~'
        else NM=${p##*/}
        fi
    fi
}

# 한 행 → ROW (세션 칸 폭 $2, 내용 칸 폭 $3)
format_row() {
    local i=$1 sw=$2 aw=$3 tm sq kind=${L_KIND[$1]} c
    printf -v tm '%(%H:%M:%S)T' "${L_T[i]}"
    name_of "${L_SID[i]}" "${L_CWD[i]}"
    c=${S_COLOR[${L_SID[i]}]-}
    if [[ -n "$c" && -n "${NAME_FG[$c]-}" ]]; then sq="${E}[${NAME_FG[$c]}m■${E}[0m"; else sq="${E}[90m□${E}[0m"; fi
    fit "$NM" "$sw"
    local nm=$F
    ((NM_NAMED)) || nm="${E}[90m$nm${E}[0m"
    local ic=${K_ICON[$kind]:-·} icol=${K_ICOL[$kind]:-90} tcol=${K_TCOL[$kind]-}
    if ((${L_RQ[i]:-0})); then
        # 요청 행: 요청 요약 + 결과 칸 (결과 칸은 남는 폭까지, 최소 내용 칸의 절반)
        local w=$((aw - 2)) ex=${L_EXTRA[i]-} tw ew
        [[ "$kind" == req && -z "$ex" ]] && ex='진행 중'
        disp_width "${L_TEXT[i]}"; tw=$DW
        disp_width "$ex"; ew=$((DW + 2))
        ((ew > w / 2 && tw + ew > w)) && ew=$((w / 2))
        ((tw > w - ew)) && tw=$((w - ew))
        ((tw < 1)) && tw=1
        fit "${L_TEXT[i]}" "$tw"
        local t=$F
        fit "$ex" "$((w - tw - 2))"
        F="$t  ${E}[${K_XCOL[$kind]:-90}m$F${E}[0m"
    else
        fit "${L_TEXT[i]}" "$((aw - 2))"
        if [[ -n "$tcol" ]]; then F="${E}[${tcol}m$F${E}[0m"; fi
    fi
    ROW="${E}[90m$tm${E}[0m  $sq $nm  ${E}[${icol}m$ic${E}[0m $F"
}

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

# 세션 칸 폭: 그날 가장 긴 이름 (SESSION 글자 이상, 화면의 1/3 이하)
session_width() {
    local sid i w=7 max=$1
    local -A done_=()
    for ((i = 0; i < N; i++)); do
        sid=${L_SID[i]}
        [[ -n "${done_[$sid]-}" ]] && continue
        done_[$sid]=1
        name_of "$sid" "${L_CWD[i]}"
        disp_width "$NM"
        ((DW > w)) && w=$DW
    done
    ((w > max)) && w=$max
    SW=$w
}

render() {
    ((SIZE_DIRTY)) && read_size
    local W=$SCR_W H=$SCR_H i line title count
    local list_h=$((H - 5))
    ((list_h < 1)) && list_h=1
    # 맨 아래를 보고 있었으면 새 행을 따라간다
    ((FOLLOW)) && OFFSET=$((N - list_h))
    ((OFFSET > N - list_h)) && OFFSET=$((N - list_h))
    ((OFFSET < 0)) && OFFSET=0
    FOLLOW=$(( OFFSET >= N - list_h ))

    local max=$(( W / 3 )); ((max < 7)) && max=7
    session_width "$max"
    local aw=$(( W - 8 - 2 - 2 - SW - 2 ))
    ((aw < 4)) && aw=4

    printf -v line '%*s' "$W" ''; line=${line// /─}
    today
    title="WORKLOG  $DAY"
    [[ "$DAY" == "$TODAY" ]] && title+=' (오늘)'
    count="${N}건"

    local out
    disp_width "$title"; local tw=$DW
    disp_width "$count"; local cw=$DW
    printf -v out '%s%s%*s%s%s%s\n' "${E}[36m" "$title" $((W - tw - cw - 1)) '' "${E}[90m" "$count" "${E}[0m${E}[K"
    out+="${E}[90m$line${E}[0m${E}[K${NL}"
    out+="${E}[90mTIME      SESSION$( printf '%*s' $((SW + 2 - 7)) '')  ACTIVITY${E}[0m${E}[K${NL}"

    if ((N == 0)); then
        out+="${E}[90m이력이 없습니다${E}[0m${E}[K${NL}"
        for ((i = 1; i < list_h; i++)); do out+="${E}[K${NL}"; done
    else
        for ((i = OFFSET; i < OFFSET + list_h; i++)); do
            if ((i < N)); then format_row "$i" "$SW" "$aw"; out+="$ROW${E}[K${NL}"
            else out+="${E}[K${NL}"
            fi
        done
    fi
    out+="${E}[90m$line${E}[0m${E}[K${NL}"
    local help='↑↓ 스크롤  ←→ 날짜  t 오늘  End 최신  q 종료'
    if ((N > list_h)); then
        help="$((OFFSET + 1))-$((OFFSET + list_h > N ? N : OFFSET + list_h))/$N  $help"
    fi
    fit "$help" "$W"
    out+="${E}[90m$F${E}[0m"
    printf '\033[H%s\033[J' "$out"
}

# ---------------------------------------------------------------- 입력

go_day() {
    local t=$((DAY_T + $1 * 86400)) d
    printf -v d '%(%Y-%m-%d)T' "$t"
    today
    [[ "$d" > "$TODAY" ]] && return 1
    set_day "$t"
    open_day
    refresh_meta
    FOLLOW=1
    return 0
}

handle_key() {
    local k=$1 rest= page=$(( SCR_H - 6 ))
    ((page < 1)) && page=1
    if [[ "$k" == $'\033' ]]; then
        IFS= read -rsn2 -t 0.05 rest
        k+=$rest
        if [[ "$rest" == "[5" || "$rest" == "[6" || "$rest" == "[1" || "$rest" == "[4" ]]; then
            IFS= read -rsn1 -t 0.05 rest
            k+=$rest
        fi
    fi
    case "$k" in
        $'\033[A'|$'\033OA'|k) ((OFFSET--)); FOLLOW=0 ;;
        $'\033[B'|$'\033OB'|j) ((OFFSET++)) ;;
        $'\033[5~') ((OFFSET -= page)); FOLLOW=0 ;;
        $'\033[6~'|' ') ((OFFSET += page)) ;;
        $'\033[H'|$'\033OH'|$'\033[1~'|g) OFFSET=0; FOLLOW=0 ;;
        $'\033[F'|$'\033OF'|$'\033[4~'|G) FOLLOW=1 ;;
        $'\033[D'|$'\033OD'|h) go_day -1 ;;
        $'\033[C'|$'\033OC'|l) go_day 1 || return 1 ;;
        t|T) today; [[ "$DAY" == "$TODAY" ]] && return 1; set_day "$NOW"; open_day; refresh_meta; FOLLOW=1 ;;
        q|Q|$'\003') exit 0 ;;
        *) return 1 ;;
    esac
    return 0
}

# 날짜 인자 → epoch (오늘, -N, YYYY-MM-DD)
parse_day() {
    today
    local a=${1:-}
    if [[ -z "$a" ]]; then P_T=$NOW
    elif [[ "$a" =~ ^-([0-9]+)$ ]]; then P_T=$((NOW - BASH_REMATCH[1] * 86400))
    elif [[ "$a" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
        P_T=$(date -d "$a 12:00" +%s 2>/dev/null) || { printf '날짜를 읽지 못했습니다: %s\n' "$a" >&2; exit 1; }
    else
        printf '날짜는 2026-12-18 형식이나 -1처럼 씁니다: %s\n' "$a" >&2; exit 1
    fi
}

# ---------------------------------------------------------------- 명령

cmd_list() {
    parse_day "${1:-}"
    set_day "$P_T"
    load_cache; open_day; refresh_meta
    local i W=${COLUMNS:-100}
    session_width 24
    for ((i = 0; i < N; i++)); do
        format_row "$i" "$SW" "$((W - 14 - SW))"
        printf '%s\n' "$ROW"
    done
    ((N)) || printf '%s 이력이 없습니다\n' "$DAY"
}

cmd_ui() {
    parse_day "${1:-}"
    set_day "$P_T"
    prune &
    shopt -s checkwinsize
    IS_TTY=0
    SIZE_DIRTY=1
    if [[ -t 0 ]]; then
        IS_TTY=1
        stty -echo -icanon min 1 time 0 2>/dev/null
    fi
    read_size
    cleanup() {
        ((IS_TTY)) && stty echo icanon 2>/dev/null
        printf '\033[0m\033[?7h\033[?25h\033[?1049l'
    }
    trap 'exit 0' INT TERM
    trap cleanup EXIT
    trap 'SIZE_DIRTY=1' WINCH
    # 대체 화면, 커서 숨김, 줄 끝 자동 줄바꿈 끔
    printf '\033[?1049h\033[?25l\033[?7l\033[H\033[2J'

    load_cache
    open_day
    refresh_meta
    OFFSET=0 FOLLOW=1
    render
    local last meta now key ch nsid
    printf -v last '%(%s)T' -1
    meta=$last
    while true; do
        if ((IS_TTY)); then
            if IFS= read -rsn1 -t 0.2 key; then
                handle_key "$key" && render
                continue
            fi
        else
            sleep 0.2
        fi
        ((SIZE_DIRTY)) && render
        printf -v now '%(%s)T' -1
        ((now - last >= INTERVAL)) || continue
        last=$now
        ch=0
        # 오늘을 따라 보고 있었는데 날짜가 바뀌었으면 새 날로 넘어간다
        local was=$TODAY
        today
        if [[ "$DAY" == "$was" && "$TODAY" != "$was" ]]; then set_day "$NOW"; open_day; ch=1; fi
        nsid=${#SEEN_SID[@]}
        read_new && ch=1
        # 이름·색은 5초에 한 번 (새 세션이 이력에 나오면 바로). 진행 중인 세션 기록은 계속 바뀌어
        # 새 행마다 읽으면 grep이 자꾸 돈다
        if ((nsid != ${#SEEN_SID[@]} || now - meta >= 5)); then refresh_meta; meta=$now; ch=1; fi
        ((ch)) && render
    done
}

case "${1:-}" in
    list) shift; cmd_list "$@" ;;
    -h|--help) sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    ''|-[0-9]*|[0-9][0-9][0-9][0-9]-*) cmd_ui "$@" ;;
    *) printf '알 수 없는 명령: %s (worklog.sh --help)\n' "$1" >&2; exit 1 ;;
esac
