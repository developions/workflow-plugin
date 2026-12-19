#!/usr/bin/env bash
# Claude Code 세션별 작업 현황을 보여 준다. 세션은 agentmon popup의 STATE(입력 대기 → 실패 → 완료 → 작업 중 →
# 대기 → 종료됨) 순서로 묶고, 세션 줄 아래에 그 세션의 그날 요청(요청 요약·상태·시작~종료·걸린 시간·명령 수·커밋)을
# 최근 것부터 몇 개 보여 준다. 세션 상태와 순서는 agentmon.sh sessions에서 받고, agentmon 목록에 없는 세션
# (끝났거나 psmux 창 밖)은 '종료됨 · 창 밖' 묶음에 둔다.
# 이력은 sysmon 플러그인의 hook(worklog-hook.sh)이 ~/.claude/worklog/<날짜>.log에 남긴 것을 읽고,
# 세션 이름은 ~/.claude/sessions/*.json(/rename), 색은 세션 기록의 /color에서 가져온다.
#
# 사용:
#   worklog.sh [날짜]       현황 화면. 날짜는 2026-12-18 형식이나 -1(어제)·-2처럼 며칠 전 (기본 오늘).
#                           ↑↓(k/j)·PgUp/PgDn·Home/End(g/G) 스크롤, ←→(h/l) 전날·다음날, t 오늘, q 종료,
#                           s/S 다음·이전 세션만 보기(그 세션의 요청을 모두), a 모든 세션,
#                           e 모든 세션의 요청을 모두 보기 켜고 끄기, c 종료됨 묶음 펼치고 접기 (처음에는 접혀 있다)
#   worklog.sh list [날짜]  그날 현황을 요청까지 모두 한 번 출력한다
# 환경 변수: WORKLOG_INTERVAL 새 이력 확인 주기(초, 기본 1), WORKLOG_KEEP_DAYS 이력 보관 일수(기본 30),
#            WORKLOG_RECENT 세션마다 보여 줄 최근 요청 수(기본 3)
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
RECENT=${WORKLOG_RECENT:-3}
[[ "$RECENT" =~ ^[0-9]+$ ]] || RECENT=3
EXPAND=0   # 1이면 세션마다 요청을 모두 보인다 (e)
SHOW_END=0 # 1이면 종료됨 묶음을 펼친다 (c). 접혀 있으면 머리줄만 보인다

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
HAS_RQ=0             # 그날 요청 행이 있으면 1 (시각 칸을 시작~종료 폭으로)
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
    OPEN=() HAS_RQ=0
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
                    L_KIND[o]=stop; L_EXTRA[o]='끝 기록 없음'; L_E[o]=$t
                fi
                OPEN[$sid]=$N
                ;;
            need|resume|done|fail|stop)
                if [[ -n "$o" ]]; then
                    case "$kind" in
                        need) L_KIND[o]=need; L_EXTRA[o]="승인 대기${text:+: $text}" ;;
                        resume) L_KIND[o]=req; L_EXTRA[o]= ;;
                        *) L_KIND[o]=$kind; L_EXTRA[o]=$text; L_E[o]=$t; unset 'OPEN[$sid]' ;;
                    esac
                    got=0
                    continue
                fi
                [[ "$kind" == resume ]] && continue
                ;;
        esac
        L_T[N]=$t L_SID[N]=$sid L_CWD[N]=$cwd L_KIND[N]=$kind L_TEXT[N]=$text L_EXTRA[N]= L_RQ[N]=0 L_E[N]=$t
        [[ "$kind" == req ]] && { L_RQ[N]=1 L_E[N]=; HAS_RQ=1; }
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


# ---------------------------------------------------------------- 세션 상태 (agentmon)

# 세션 상태와 순서는 agentmon.sh sessions에서 받는다 (popup과 같은 순서: 입력 대기 → 실패 → 완료 → 작업 중 →
# 대기 → 종료됨, 같은 상태 안에서는 화면에 놓인 순서). 한 번에 0.5초쯤 걸려 화면에서는 백그라운드로 부르고
# 끝나면 받는다. agentmon 목록에 없는 세션(끝났거나 psmux 창 밖)은 종료됨 묶음에 넣는다
AGENTMON=${BASH_SOURCE[0]%/*}
[[ "${BASH_SOURCE[0]}" == */* ]] || AGENTMON=.
AGENTMON+=/agentmon.sh
LIVE_TMP="${TMPDIR:-/tmp}/worklog-live.$$"
LIVE_INTERVAL=2
LIVE_PID= LIVE_RAW=
LV_ST=() LV_T=() LV_SID=() LV_LOC=() LV_CWD=()
declare -A LV_OF=()   # 세션 id(백그라운드로 보낸 세션은 처음 id도) → LV 번호

# 묶음(상태)별 아이콘·색·이름 (agentmon과 같다). end는 agentmon의 종료됨(gone)과 agentmon 목록에 없는 세션
declare -A ST_ICON=([need]='●' [fail]='✕' [done]='✓' [working]='◐' [idle]='○' [end]='·')
declare -A ST_COL=([need]='35' [fail]='31' [done]='32' [working]='33' [idle]='90' [end]='90')
declare -A ST_LABEL=([need]='입력 대기' [fail]='실패' [done]='완료' [working]='작업 중' [idle]='대기' [end]='종료됨 · 창 밖')

# agentmon.sh sessions 출력 → LV_*
parse_live() {
    LV_ST=() LV_T=() LV_SID=() LV_LOC=() LV_CWD=() LV_OF=()
    local st t sid osid loc cwd n=0
    while IFS=$'\t' read -r st t sid osid loc cwd; do
        [[ "$st" == gone ]] && st=end
        [[ -n "$st" && -n "${ST_ICON[$st]-}" ]] || continue
        [[ "$t" =~ ^[0-9]+$ ]] || t=0
        LV_ST[n]=$st LV_T[n]=$t LV_SID[n]=$sid LV_LOC[n]=$loc LV_CWD[n]=$cwd
        [[ -n "$osid" && "$osid" != - ]] && LV_OF[$osid]=$n
        [[ -n "$sid" && "$sid" != - ]] && LV_OF[$sid]=$n
        ((n++))
    done <<< "$1"
}

# 기다려 받는다 (list, 처음 화면)
live_sync() {
    [[ -f "$AGENTMON" ]] || return 0
    LIVE_RAW=$(bash "$AGENTMON" sessions 2>/dev/null)
    parse_live "$LIVE_RAW"
}

# 백그라운드로 부른다 (앞 호출이 끝나지 않았으면 그대로 둔다)
live_start() {
    [[ -z "$LIVE_PID" && -f "$AGENTMON" ]] || return 0
    ( bash "$AGENTMON" sessions > "$LIVE_TMP.new" 2>/dev/null; mv -f "$LIVE_TMP.new" "$LIVE_TMP" 2>/dev/null ) &
    LIVE_PID=$!
}

# 백그라운드 호출이 끝났으면 받는다. 상태가 바뀌었으면 0
live_poll() {
    [[ -n "$LIVE_PID" ]] || return 1
    kill -0 "$LIVE_PID" 2>/dev/null && return 1
    wait "$LIVE_PID" 2>/dev/null
    LIVE_PID=
    local C=
    [[ -f "$LIVE_TMP" ]] && IFS= read -r -d '' C < "$LIVE_TMP"
    C=${C%$'\n'}
    [[ "$C" == "$LIVE_RAW" ]] && return 1
    LIVE_RAW=$C
    parse_live "$C"
    return 0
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

# 초 → V (agentmon AGE 칸과 같은 짧은 형식: 12s, 5m, 1h42m, 2d)
age_short() {
    local s=$1
    ((s < 0)) && s=0
    if ((s < 60)); then V="${s}s"
    elif ((s < 3600)); then V="$((s / 60))m"
    elif ((s < 86400)); then V="$((s / 3600))h$(( (s % 3600) / 60 ))m"
    else V="$((s / 86400))d"
    fi
    return 0
}

# 세션 묶음 → SK(세션 키, 화면 순서), SK_ST(묶음), SK_SID(이름·색을 찾을 세션 id), SK_ROWS(그 세션의 행 번호,
# 시작 순서), SK_LAST(마지막 활동 시각). agentmon 목록에 있는 세션은 키가 #<LV 번호>이고 agentmon 순서를 따른다
# (오늘이면 그날 요청이 없는 세션도 넣는다). 목록에 없는 세션은 키가 세션 id이고 종료됨 묶음 끝에
# 마지막 활동이 최근인 것부터 둔다
build_sessions() {
    local i k sid key t
    SK=()
    declare -gA SK_ST=() SK_SID=() SK_ROWS=() SK_LAST=()
    for ((i = 0; i < N; i++)); do
        sid=${L_SID[i]}
        k=${LV_OF[$sid]-}
        if [[ -n "$k" ]]; then key="#$k"; else key=$sid; fi
        SK_ROWS[$key]+="$i "
        SK_SID[$key]=$sid
        t=${L_E[i]:-${L_T[i]}}
        ((t > ${SK_LAST[$key]:-0})) && SK_LAST[$key]=$t
    done
    for ((k = 0; k < ${#LV_ST[@]}; k++)); do
        key="#$k"
        [[ -n "${SK_ROWS[$key]-}" || "$DAY" == "$TODAY" ]] || continue
        SK+=("$key"); SK_ST[$key]=${LV_ST[k]}
        # 백그라운드로 보낸 세션은 지금 id에 이름·색이 있다
        [[ "${LV_SID[k]}" != - ]] && SK_SID[$key]=${LV_SID[k]}
        [[ -n "${SK_SID[$key]-}" ]] || SK_SID[$key]=-
    done
    local -a rest=()
    local j x
    for key in "${!SK_ROWS[@]}"; do
        [[ "$key" == '#'* ]] && continue
        SK_ST[$key]=end
        rest+=("$key")
        for ((j = ${#rest[@]} - 1; j > 0; j--)); do
            ((${SK_LAST[${rest[j - 1]}]} < ${SK_LAST[${rest[j]}]})) || break
            x=${rest[j]}; rest[j]=${rest[j - 1]}; rest[j - 1]=$x
        done
    done
    SK+=("${rest[@]}")
}

# 화면 줄 → VT(종류: g 묶음 머리줄, s 세션 줄, r 요청 줄)·VA(g: 묶음 이름과 세션 수, s: 세션 키, r: 행 번호).
# FILTER 세션만. 세션마다 최근 RECENT개 요청만 보이고, 세션 하나만 볼 때나 EXPAND면 모두 보인다.
# 종료됨 묶음은 SHOW_END가 아니면 머리줄만 둔다 (세션 하나만 볼 때는 펼친다)
build_view() {
    build_sessions
    VT=() VA=()
    V_SESS=0 V_REQ=0 V_OPEN=0
    local key st prev= j n from
    local -a rows
    local -A gc=()
    for key in "${SK[@]}"; do
        [[ -z "$FILTER" || "${SK_SID[$key]}" == "$FILTER" ]] && ((gc[${SK_ST[$key]}]++))
    done
    for key in "${SK[@]}"; do
        [[ -z "$FILTER" || "${SK_SID[$key]}" == "$FILTER" ]] || continue
        st=${SK_ST[$key]}
        if [[ "$st" != "$prev" ]]; then VT+=(g); VA+=("$st ${gc[$st]}"); prev=$st; fi
        ((V_SESS++))
        read -ra rows <<< "${SK_ROWS[$key]-}"
        n=${#rows[@]}
        ((V_REQ += n))
        for j in "${rows[@]}"; do ((${L_RQ[j]:-0})) && [[ -z "${L_E[j]-}" ]] && ((V_OPEN++)); done
        [[ "$st" == end && -z "$FILTER" ]] && ((!SHOW_END)) && continue
        VT+=(s); VA+=("$key")
        from=0
        [[ -z "$FILTER" ]] && ((!EXPAND && n > RECENT)) && from=$((n - RECENT))
        for ((j = from; j < n; j++)); do VT+=(r); VA+=("${rows[j]}"); done
    done
}

# 시각 칸 폭: 요청 행이 있으면 "HH:MM:SS~HH:MM:SS"
time_width() { TW=8; ((HAS_RQ)) && TW=17; return 0; }

# 묶음 머리줄 → ROW ($1="상태 세션 수", 화면 폭 $2)
format_group() {
    local st=${1% *} n=${1#* } w=$2 lab rule
    lab="${ST_ICON[$st]} ${ST_LABEL[$st]} $n "
    # 종료됨 묶음은 접고 펼 수 있다 (c)
    local fold=
    if [[ "$st" == end && -z "$FILTER" ]]; then
        if ((SHOW_END)); then fold='▾ c 접기 '; else fold='▸ c 펼치기 '; fi
    fi
    disp_width "$lab$fold"
    printf -v rule '%*s' $((w - DW - 1 > 0 ? w - DW - 1 : 0)) ''
    ROW="${E}[${ST_COL[$st]};1m$lab${E}[0;90m$fold${rule// /─}${E}[0m"
}

# 세션 줄 → ROW (세션 키 $1, 이름 칸 폭 $2, 화면 폭 $3):
# 상태 아이콘, /color 색, 이름, 위치(WINDOW), 상태가 바뀐 뒤 지난 시간(AGE), 그날 요청 수·실패 수·걸린 시간 합계
format_sess() {
    local key=$1 sw=$2 w=$3 st=${SK_ST[$1]} sid=${SK_SID[$1]} k= cwd= loc=- age= i n=0 nf=0 sum=0 c sq nm stats
    local -a rows
    read -ra rows <<< "${SK_ROWS[$key]-}"
    for i in "${rows[@]}"; do
        ((n++))
        [[ "${L_KIND[i]}" == fail ]] && ((nf++))
        ((${L_RQ[i]:-0})) && [[ -n "${L_E[i]-}" ]] && ((sum += L_E[i] - L_T[i]))
        cwd=${L_CWD[i]}
    done
    if [[ "$key" == '#'* ]]; then
        k=${key#\#}
        loc=${LV_LOC[k]}
        [[ -n "$cwd" ]] || cwd=${LV_CWD[k]}
        ((LV_T[k])) && { age_short $((NOW - LV_T[k])); age=$V; }
    fi
    name_of "$sid" "$cwd"
    c=${S_COLOR[$sid]-}
    if [[ -n "$c" && -n "${NAME_FG[$c]-}" ]]; then sq="${E}[${NAME_FG[$c]}m■${E}[0m"; else sq="${E}[90m□${E}[0m"; fi
    fit "$NM" "$sw"; nm=$F
    if ((NM_NAMED)); then nm="${E}[1m$nm${E}[0m"; else nm="${E}[90m$nm${E}[0m"; fi
    if ((n)); then
        stats="요청 ${n}건"
        ((nf)) && stats+=" · 실패 $nf"
        ((sum)) && { dur "$sum"; stats+=" · 합계 $V"; }
        ((n > RECENT)) && [[ -z "$FILTER" ]] && ((!EXPAND)) && stats+=" · 최근 ${RECENT}건만"
    elif [[ "$DAY" == "$TODAY" ]]; then stats='오늘 요청 없음'
    else stats='요청 없음'
    fi
    local fw=$((w - 2 - 1 - 1 - 1 - 1 - sw - 2 - 9 - 2 - 6 - 2))
    fit "$stats" "$fw"
    printf -v loc '%-9s' "$loc"
    printf -v age '%-6s' "$age"
    ROW="  ${E}[${ST_COL[$st]}m${ST_ICON[$st]}${E}[0m $sq $nm  ${E}[90m$loc  $age${E}[0m  ${E}[90m$F${E}[0m"
}

# 요청 줄 → ROW (행 번호 $1, 화면 폭 $2). 시각 칸 폭은 TW, 진행 중 경과 시간은 NOW 기준
format_req() {
    local i=$1 aw=$(( $2 - 6 - TW - 2 - 2 )) tm te kind=${L_KIND[$1]}
    printf -v tm '%(%H:%M:%S)T' "${L_T[i]}"
    if ((${L_RQ[i]:-0})) && [[ -n "${L_E[i]-}" ]]; then
        printf -v te '%(%H:%M:%S)T' "${L_E[i]}"
        tm+="~$te"
    fi
    printf -v tm '%-*s' "$TW" "$tm"
    ((aw < 4)) && aw=4
    local ic=${K_ICON[$kind]:-·} icol=${K_ICOL[$kind]:-90} tcol=${K_TCOL[$kind]-}
    if ((${L_RQ[i]:-0})); then
        # 요청 행: 요청 요약 + 결과 칸 (결과 칸은 남는 폭까지, 최소 내용 칸의 절반)
        local w=$aw ex=${L_EXTRA[i]-} tw ew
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
        fit "${L_TEXT[i]}" "$aw"
        if [[ -n "$tcol" ]]; then F="${E}[${tcol}m$F${E}[0m"; fi
    fi
    ROW="      ${E}[90m$tm${E}[0m  ${E}[${icol}m$ic${E}[0m $F"
}

# 화면 줄 하나 → ROW ($1=VT·VA 번호, 이름 칸 폭 $2, 화면 폭 $3)
format_line() {
    case "${VT[$1]}" in
        g) format_group "${VA[$1]}" "$3" ;;
        s) format_sess "${VA[$1]}" "$2" "$3" ;;
        r) format_req "${VA[$1]}" "$3" ;;
    esac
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

# 이름 칸 폭: 보이는 세션 가운데 가장 긴 이름 (7칸 이상, $1 이하)
session_width() {
    local i key cwd w=7 max=$1 j
    local -a rows
    for ((i = 0; i < ${#VT[@]}; i++)); do
        [[ "${VT[i]}" == s ]] || continue
        key=${VA[i]} cwd=
        read -ra rows <<< "${SK_ROWS[$key]-}"
        ((${#rows[@]})) && { j=${rows[${#rows[@]} - 1]}; cwd=${L_CWD[j]}; }
        [[ -z "$cwd" && "$key" == '#'* ]] && cwd=${LV_CWD[${key#\#}]}
        name_of "${SK_SID[$key]}" "$cwd"
        disp_width "$NM"
        ((DW > w)) && w=$DW
    done
    ((w > max)) && w=$max
    SW=$w
}

render() {
    ((SIZE_DIRTY)) && read_size
    local W=$((SCR_W - 1)) H=$SCR_H i line title count
    local list_h=$((H - 4))
    ((list_h < 1)) && list_h=1
    today
    build_view
    local total=${#VT[@]}
    ((OFFSET > total - list_h)) && OFFSET=$((total - list_h))
    ((OFFSET < 0)) && OFFSET=0

    local max=$(( W / 3 )); ((max < 7)) && max=7
    session_width "$max"
    time_width

    printf -v line '%*s' "$W" ''; line=${line// /─}
    title="WORKLOG  $DAY"
    [[ "$DAY" == "$TODAY" ]] && title+=' (오늘)'
    if [[ -n "$FILTER" ]]; then
        local fc=
        for ((i = N - 1; i >= 0; i--)); do [[ "${L_SID[i]}" == "$FILTER" ]] && { fc=${L_CWD[i]}; break; }; done
        name_of "$FILTER" "$fc"; title+="  · 세션 $NM"
    fi
    ((EXPAND)) && title+='  · 모든 요청'
    count="세션 $V_SESS · 요청 ${V_REQ}건"
    ((V_OPEN)) && count+=" · 진행 중 $V_OPEN"

    local out
    disp_width "$title"; local tw=$DW
    disp_width "$count"; local cw=$DW
    local pad=$((W - tw - cw)); ((pad < 1)) && pad=1
    printf -v out '%s%s%*s%s%s%s\n' "${E}[36m" "$title" $pad '' "${E}[90m" "$count" "${E}[0m${E}[K"
    out+="${E}[90m$line${E}[0m${E}[K${NL}"

    local k=0
    if ((total == 0)); then
        out+="${E}[90m세션이 없습니다${E}[0m${E}[K${NL}"; k=1
    else
        for ((i = OFFSET; i < OFFSET + list_h && i < total; i++)); do
            format_line "$i" "$SW" "$W"; out+="$ROW${E}[K${NL}"; ((k++))
        done
    fi
    for ((; k < list_h; k++)); do out+="${E}[K${NL}"; done
    out+="${E}[90m$line${E}[0m${E}[K${NL}"
    local help='↑↓ 스크롤  ←→ 날짜  s/S 세션  a 전체  e 모든 요청  c 종료됨  t 오늘  q 종료'
    if ((total > list_h)); then
        help="$((OFFSET + 1))-$((OFFSET + list_h > total ? total : OFFSET + list_h))/$total  $help"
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
    OFFSET=0
    return 0
}

# 보이는 세션 순서대로 다음($1=1)·이전($1=-1) 세션만 보도록 FILTER를 바꾼다. 끝을 넘으면 모든 세션으로 돌아간다
next_session() {
    local -a sids=()
    local key n i cur=-1
    today
    build_sessions
    for key in "${SK[@]}"; do [[ "${SK_SID[$key]}" != - ]] && sids+=("${SK_SID[$key]}"); done
    n=${#sids[@]}
    ((n)) || return 1
    for ((i = 0; i < n; i++)); do [[ "${sids[i]}" == "$FILTER" ]] && cur=$i; done
    [[ -z "$FILTER" ]] && cur=$(( $1 > 0 ? -1 : n ))
    i=$((cur + $1))
    if ((i < 0 || i >= n)); then FILTER=; else FILTER=${sids[i]}; fi
    OFFSET=0
    return 0
}

handle_key() {
    local k=$1 rest= page=$(( SCR_H - 5 ))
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
        $'\033[A'|$'\033OA'|k) ((OFFSET--)) ;;
        $'\033[B'|$'\033OB'|j) ((OFFSET++)) ;;
        $'\033[5~') ((OFFSET -= page)) ;;
        $'\033[6~'|' ') ((OFFSET += page)) ;;
        $'\033[H'|$'\033OH'|$'\033[1~'|g) OFFSET=0 ;;
        $'\033[F'|$'\033OF'|$'\033[4~'|G) OFFSET=999999 ;;
        $'\033[D'|$'\033OD'|h) go_day -1 ;;
        $'\033[C'|$'\033OC'|l) go_day 1 || return 1 ;;
        t|T) today; [[ "$DAY" == "$TODAY" ]] && return 1; set_day "$NOW"; open_day; refresh_meta; OFFSET=0 ;;
        s) next_session 1 || return 1 ;;
        S) next_session -1 || return 1 ;;
        a|A) [[ -n "$FILTER" ]] || return 1; FILTER=; OFFSET=0 ;;
        e|E) EXPAND=$((!EXPAND)) ;;
        c|C) SHOW_END=$((!SHOW_END)) ;;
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
    load_cache; open_day; refresh_meta; live_sync
    local i W=${COLUMNS:-100}
    today
    EXPAND=1 SHOW_END=1
    build_view
    session_width 24
    time_width
    for ((i = 0; i < ${#VT[@]}; i++)); do format_line "$i" "$SW" "$W"; printf '%s\n' "$ROW"; done
    ((${#VT[@]})) || printf '%s 이력이 없습니다\n' "$DAY"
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
        [[ -n "$LIVE_PID" ]] && kill "$LIVE_PID" 2>/dev/null
        rm -f "$LIVE_TMP" "$LIVE_TMP.new" 2>/dev/null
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
    live_sync
    OFFSET=0
    render
    local last meta live now key ch nsid
    printf -v last '%(%s)T' -1
    meta=$last live=$last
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
        # agentmon 결과가 왔으면 바로 다시 그린다
        live_poll && render
        printf -v now '%(%s)T' -1
        ((now - live >= LIVE_INTERVAL)) && { live_start; live=$now; }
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
        # 진행 중인 요청의 걸린 시간과 세션의 AGE가 바뀌므로 다시 그린다
        ((${#OPEN[@]} + ${#LV_ST[@]})) && ch=1
        ((ch)) && render
    done
}

case "${1:-}" in
    list) shift; cmd_list "$@" ;;
    -h|--help) sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    ''|-[0-9]*|[0-9][0-9][0-9][0-9]-*) cmd_ui "$@" ;;
    *) printf '알 수 없는 명령: %s (worklog.sh --help)\n' "$1" >&2; exit 1 ;;
esac
