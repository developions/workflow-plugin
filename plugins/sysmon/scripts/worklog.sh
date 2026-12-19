#!/usr/bin/env bash
# Claude Code 세션들의 사용자 요청을 요청 하나에 한 행씩(요청 요약·상태·걸린 시간·명령 수·커밋) 보여 준다.
# 끝난 요청은 끝난 순서로 쌓고(시각 칸: 시작~종료), 진행 중인 요청은 화면 아래 '진행 중' 구역에 고정한다.
# 이력은 sysmon 플러그인의 hook(worklog-hook.sh)이 ~/.claude/worklog/<날짜>.log에 남긴 것을 읽고,
# 세션 이름은 ~/.claude/sessions/*.json(/rename), 색은 세션 기록의 /color에서 가져온다.
#
# 사용:
#   worklog.sh [날짜]       이력 화면. 날짜는 2026-12-18 형식이나 -1(어제)·-2처럼 며칠 전 (기본 오늘).
#                           ↑↓(k/j)·PgUp/PgDn·Home/End(g/G) 스크롤, ←→(h/l) 전날·다음날, t 오늘, q 종료,
#                           s/S 다음·이전 세션만 보기, a 모든 세션.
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
# L_E는 끝난 시각 (진행 중인 요청 행은 빈 값, 1.15.0까지의 줄은 그 줄의 시각)
L_T=() L_E=() L_SID=() L_CWD=() L_KIND=() L_TEXT=() L_EXTRA=() L_RQ=()
N=0
declare -A OPEN=()   # 세션 id → 아직 끝나지 않은 요청 행 번호
DONE_IDX=()          # 끝난 행 번호를 끝난 순서로
HAS_RQ=0             # 그날 요청 행이 있으면 1 (시각 칸을 시작~종료 폭으로)
DAY_SIDS=()          # 그날 이력에 나온 세션 id (처음 나온 순서). s/S로 고르는 목록
declare -A DAY_SID_SET=()
FILTER=              # 보고 있는 세션 id (빈 값이면 모든 세션)
FD=         # 읽고 있는 이력 파일의 fd (끝까지 읽은 뒤에도 열어 두고 덧붙는 줄을 이어 읽는다)
PART=       # 덜 써진 마지막 줄
DAY=        # 보고 있는 날짜 (YYYY-MM-DD)와 그날 정오의 epoch
DAY_T=

declare -A S_NAME=() S_COLOR=() S_TRANS=() SEEN_SID=() CACHED=()
declare -A S_GUESS=() S_TRIES=()   # 세션 id → 작업 폴더로 짐작한 기록 경로, 모든 폴더 검색 횟수 (load_colors)
TRANS_TRIES=3                      # 기록 파일을 못 찾은 세션의 모든 폴더 검색 횟수 (5초 갱신마다 한 번)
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
    L_T=() L_E=() L_SID=() L_CWD=() L_KIND=() L_TEXT=() L_EXTRA=() L_RQ=()
    N=0
    OPEN=() DONE_IDX=() HAS_RQ=0 DAY_SIDS=() DAY_SID_SET=()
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
            req)
                # 끝 기록 없이 남은 앞 요청(세션이 비정상으로 끝난 경우 등)은 여기서 닫는다
                if [[ -n "$o" ]]; then
                    L_KIND[o]=stop; L_EXTRA[o]='끝 기록 없음'; L_E[o]=$t; DONE_IDX+=("$o")
                fi
                OPEN[$sid]=$N
                ;;
            need|resume|done|fail|stop)
                if [[ -n "$o" ]]; then
                    case "$kind" in
                        need) L_KIND[o]=need; L_EXTRA[o]="승인 대기${text:+: $text}" ;;
                        resume) L_KIND[o]=req; L_EXTRA[o]= ;;
                        *) L_KIND[o]=$kind; L_EXTRA[o]=$text; L_E[o]=$t; DONE_IDX+=("$o"); unset 'OPEN[$sid]' ;;
                    esac
                    got=0
                    continue
                fi
                [[ "$kind" == resume ]] && continue
                ;;
        esac
        L_T[N]=$t L_SID[N]=$sid L_CWD[N]=$cwd L_KIND[N]=$kind L_TEXT[N]=$text L_EXTRA[N]= L_RQ[N]=0 L_E[N]=$t
        if [[ "$kind" == req ]]; then L_RQ[N]=1 L_E[N]=; HAS_RQ=1; else DONE_IDX+=("$N"); fi
        SEEN_SID[$sid]=1
        if [[ -z "${DAY_SID_SET[$sid]-}" ]]; then DAY_SID_SET[$sid]=1; DAY_SIDS+=("$sid"); fi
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
        if [[ -z "$f" || "$f" == '!' ]]; then
            # 기록 폴더 이름은 작업 폴더 경로의 영문자·숫자 아닌 글자를 -로 바꾼 것이다. 없으면 모든 폴더에서 찾는다.
            # 새 세션은 hook이 첫 요청을 적은 뒤에야 기록 파일이 생기므로, 못 찾았어도('!') 다음 갱신에 다시 찾는다:
            # 그 경로 확인은 매번 하고(싸다), 모든 폴더 검색은 폴더가 많으면 한 번에 100ms 넘게 걸려
            # 세션마다 TRANS_TRIES번까지만 한다
            f=${S_GUESS[$sid]-}
            if [[ -z "$f" ]]; then
                for ((i = N - 1; i >= 0; i--)); do [[ "${L_SID[i]}" == "$sid" ]] && { cwd=${L_CWD[i]}; break; }; done
                f="$PROJ_DIR/${cwd//[^A-Za-z0-9]/-}/$sid.jsonl"
                S_GUESS[$sid]=$f
            fi
            if [[ ! -f "$f" ]]; then
                f=
                i=${S_TRIES[$sid]:-0}
                if ((i < TRANS_TRIES)); then
                    S_TRIES[$sid]=$((i + 1))
                    for f in "$PROJ_DIR"/*/"$sid".jsonl; do [[ -f "$f" ]] && break; f=; done
                fi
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

# 초 → V ("13초", "2분 13초", "1시간 5분")
dur() {
    local s=$1 m
    ((s < 0)) && s=0
    if ((s < 60)); then V="${s}초"
    elif ((s < 3600)); then V="$((s / 60))분"; ((s % 60)) && V+=" $((s % 60))초"
    else V="$((s / 3600))시간"; m=$(( (s % 3600) / 60 )); ((m)) && V+=" ${m}분"
    fi
    return 0
}

# 보여 줄 행 번호 → VD(끝난 행, 끝난 순서), VO(진행 중인 요청 행, 시작 순서). FILTER 세션만
build_view() {
    local i j x
    VD=() VO=()
    for i in "${DONE_IDX[@]}"; do
        [[ -z "$FILTER" || "${L_SID[i]}" == "$FILTER" ]] && VD+=("$i")
    done
    for i in "${OPEN[@]}"; do
        [[ -z "$FILTER" || "${L_SID[i]}" == "$FILTER" ]] || continue
        # 시작 순서로 끼워 넣는다 (진행 중인 요청은 몇 개 안 된다)
        VO+=("$i")
        for ((j = ${#VO[@]} - 1; j > 0; j--)); do
            ((VO[j - 1] > VO[j])) || break
            x=${VO[j]}; VO[j]=${VO[j - 1]}; VO[j - 1]=$x
        done
    done
}

# 시각 칸 폭: 요청 행이 있으면 "HH:MM:SS~HH:MM:SS"
time_width() { TW=8; ((HAS_RQ)) && TW=17; return 0; }

# 한 행 → ROW (세션 칸 폭 $2, 내용 칸 폭 $3). 시각 칸 폭은 TW, 진행 중 경과 시간은 NOW 기준
format_row() {
    local i=$1 sw=$2 aw=$3 tm te sq kind=${L_KIND[$1]} c
    printf -v tm '%(%H:%M:%S)T' "${L_T[i]}"
    if ((${L_RQ[i]:-0})) && [[ -n "${L_E[i]-}" ]]; then
        printf -v te '%(%H:%M:%S)T' "${L_E[i]}"
        tm+="~$te"
    fi
    printf -v tm '%-*s' "$TW" "$tm"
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
        # 진행 중인 요청은 지금까지 걸린 시간을 붙인다
        if [[ -z "${L_E[i]-}" ]]; then dur $((NOW - L_T[i])); ex+=" · $V"; fi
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
    today
    build_view
    local nd=${#VD[@]} no=${#VO[@]}
    # 진행 중 구역: 구분선 + 진행 중인 요청 (목록 높이의 절반까지)
    local ph=0 pshow=0
    if ((no)); then
        local pmax=$((list_h / 2)); ((pmax < 2)) && pmax=2
        pshow=$no; ((pshow + 1 > pmax)) && pshow=$((pmax - 1))
        ph=$((pshow + 1))
    fi
    local fh=$((list_h - ph))
    ((fh < 0)) && fh=0
    # 맨 아래를 보고 있었으면 새로 끝난 행을 따라간다
    ((FOLLOW)) && OFFSET=$((nd - fh))
    ((OFFSET > nd - fh)) && OFFSET=$((nd - fh))
    ((OFFSET < 0)) && OFFSET=0
    FOLLOW=$(( OFFSET >= nd - fh ))

    local max=$(( W / 3 )); ((max < 7)) && max=7
    session_width "$max"
    time_width
    local aw=$(( W - TW - 2 - 2 - SW - 2 ))
    ((aw < 4)) && aw=4

    printf -v line '%*s' "$W" ''; line=${line// /─}
    title="WORKLOG  $DAY"
    [[ "$DAY" == "$TODAY" ]] && title+=' (오늘)'
    if [[ -n "$FILTER" ]]; then
        local fc=
        for ((i = N - 1; i >= 0; i--)); do [[ "${L_SID[i]}" == "$FILTER" ]] && { fc=${L_CWD[i]}; break; }; done
        name_of "$FILTER" "$fc"; title+="  · 세션 $NM"
    fi
    count="${nd}건"
    ((no)) && count+=" · 진행 중 $no"

    local out
    disp_width "$title"; local tw=$DW
    disp_width "$count"; local cw=$DW
    printf -v out '%s%s%*s%s%s%s\n' "${E}[36m" "$title" $((W - tw - cw - 1)) '' "${E}[90m" "$count" "${E}[0m${E}[K"
    out+="${E}[90m$line${E}[0m${E}[K${NL}"
    out+="${E}[90m$(printf '%-*s' "$TW" TIME)  SESSION$( printf '%*s' $((SW + 2 - 7)) '')  ACTIVITY${E}[0m${E}[K${NL}"

    local k=0
    if ((nd + no == 0)); then
        out+="${E}[90m이력이 없습니다${E}[0m${E}[K${NL}"; k=1
    else
        for ((i = OFFSET; i < OFFSET + fh && i < nd; i++)); do
            format_row "${VD[i]}" "$SW" "$aw"; out+="$ROW${E}[K${NL}"; ((k++))
        done
    fi
    # 진행 중 구역이 화면 아래에 붙도록 빈 줄로 채운다
    for ((; k < fh; k++)); do out+="${E}[K${NL}"; done
    if ((no)); then
        local sep=" 진행 중 $no "
        ((pshow < no)) && sep+="(아래 $((no - pshow))개 안 보임) "
        disp_width "$sep"
        local half=$(( (W - DW) / 2 )); ((half < 0)) && half=0
        out+="${E}[90m${line:0:half}${E}[33m$sep${E}[90m${line:0:W - DW - half}${E}[0m${E}[K${NL}"
        for ((i = 0; i < pshow; i++)); do
            format_row "${VO[i]}" "$SW" "$aw"; out+="$ROW${E}[K${NL}"
        done
    fi
    out+="${E}[90m$line${E}[0m${E}[K${NL}"
    local help='↑↓ 스크롤  ←→ 날짜  s/S 세션  a 전체  t 오늘  End 최신  q 종료'
    if ((nd > fh)); then
        help="$((OFFSET + 1))-$((OFFSET + fh > nd ? nd : OFFSET + fh))/$nd  $help"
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

# 그날 이력에 나온 세션 가운데 다음($1=1)·이전($1=-1) 세션만 보도록 FILTER를 바꾼다.
# 목록 끝을 넘으면 모든 세션으로 돌아간다
next_session() {
    local n=${#DAY_SIDS[@]} i cur=-1
    ((n)) || return 1
    for ((i = 0; i < n; i++)); do [[ "${DAY_SIDS[i]}" == "$FILTER" ]] && cur=$i; done
    [[ -z "$FILTER" ]] && cur=$(( $1 > 0 ? -1 : n ))
    i=$((cur + $1))
    if ((i < 0 || i >= n)); then FILTER=; else FILTER=${DAY_SIDS[i]}; fi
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
        s) next_session 1 || return 1; FOLLOW=1 ;;
        S) next_session -1 || return 1; FOLLOW=1 ;;
        a|A) [[ -n "$FILTER" ]] || return 1; FILTER=; FOLLOW=1 ;;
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
    today
    build_view
    session_width 24
    time_width
    local aw=$((W - TW - 6 - SW))
    for i in "${VD[@]}"; do format_row "$i" "$SW" "$aw"; printf '%s\n' "$ROW"; done
    if ((${#VO[@]})); then
        printf '\033[33m── 진행 중 %s ──\033[0m\n' "${#VO[@]}"
        for i in "${VO[@]}"; do format_row "$i" "$SW" "$aw"; printf '%s\n' "$ROW"; done
    fi
    ((${#VD[@]} + ${#VO[@]})) || printf '%s 이력이 없습니다\n' "$DAY"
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
        # 진행 중인 요청이 있으면 걸린 시간이 바뀌므로 다시 그린다
        ((${#OPEN[@]})) && ch=1
        ((ch)) && render
    done
}

case "${1:-}" in
    list) shift; cmd_list "$@" ;;
    -h|--help) sed -n '2,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    ''|-[0-9]*|[0-9][0-9][0-9][0-9]-*) cmd_ui "$@" ;;
    *) printf '알 수 없는 명령: %s (worklog.sh --help)\n' "$1" >&2; exit 1 ;;
esac
