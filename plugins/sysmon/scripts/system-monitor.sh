#!/usr/bin/env bash

# ========================================
# 기본 설정
# ========================================

# 화면 갱신 주기 (초)
REFRESH=1

# CPU / MEMORY 수집 주기 (초)
CPU_REFRESH=1
MEMORY_REFRESH=2

# 그래프 표시 시간 (초)
HISTORY_SECONDS=60

# 그래프 최대 높이 (문자 단위)
GRAPH_HEIGHT=8

# 사용률에 따른 색상 변경 기준
WARNING_THRESHOLD=70
CRITICAL_THRESHOLD=90

# 화면 갱신 시점 (매 갱신 주기 시작 후 마이크로초)
# 수집기가 그 초의 데이터를 기록한 뒤에 화면을 그리기 위함
REFRESH_OFFSET_US=500000

# 창 크기 변경 신호가 없어도 터미널 크기를 다시 확인하는 주기 (초)
SIZE_CHECK_SECONDS=5

# ANSI 색상
RESET=$'\033[0m'
CYAN=$'\033[36m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
RED=$'\033[31m'
GRAY=$'\033[90m'
WHITE=$'\033[37m'
BOLD=$'\033[1m'

export LC_NUMERIC=C

# 화면 출력 데이터
# (LINES는 bash가 터미널 높이로 쓰는 변수라 사용하지 않음)
declare -a SCREEN=()
declare -a PREV_SCREEN=()

# 그래프 행 (CPU 행 다음에 MEMORY 행)
declare -a GRAPH_ROWS=()

# 수집기가 기록한 사용률 이력 ("timestamp|cpu|memory" 줄 목록)
SAMPLES=""

# 터미널 크기
ROWS=24
COLS=80
WIDTH=79
RESIZED=1
next_size_check=0

# 이전 화면 크기
PREV_WIDTH=0
PREV_ROWS=0

# 초기 시스템 자원 정보
cpu=-1
memory=-1
used=0
total=0
timestamp=0

# ========================================
# 필수 명령어 확인
# ========================================

# EPOCHSECONDS / EPOCHREALTIME 사용
if (( BASH_VERSINFO[0] < 5 )); then
    printf 'Bash 5.0 or later is required (current: %s)\n' "$BASH_VERSION"
    exit 1
fi

for cmd in powershell.exe awk cygpath mktemp stty; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        printf 'Required command not found: %s\n' "$cmd"
        exit 1
    fi
done

if [[ ! -t 1 ]]; then
    echo "Please run this script in a terminal."
    exit 1
fi

# ========================================
# 임시 디렉터리 생성
# ========================================

TEMP_DIR=$(mktemp -d) || exit 1

DATA_FILE="$TEMP_DIR/resources.dat"
STOP_FILE="$TEMP_DIR/stop"
PID_FILE="$TEMP_DIR/collector.pid"
PS_FILE="$TEMP_DIR/collector.ps1"
ERROR_FILE="$TEMP_DIR/collector-error.log"

# ========================================
# PowerShell 자원 수집 스크립트
#
# 데이터 파일 형식
#   1행 : cpu|memory|usedMB|totalMB|timestamp  (최신 값)
#   2행~: timestamp|cpu|memory                  (최근 이력, 오래된 순)
# ========================================

# Windows PowerShell 5.1이 한글 주석을 CP949로 잘못 읽지 않도록 UTF-8 BOM 기록
printf '\xEF\xBB\xBF' > "$PS_FILE"

cat >> "$PS_FILE" <<'POWERSHELL'
param(
    [string]$DataFile,
    [string]$StopFile,
    [string]$PidFile,
    [int]$CpuRefresh = 1,
    [int]$MemoryRefresh = 2,
    [int]$HistorySeconds = 60
)

$ErrorActionPreference = "Stop"

[System.Threading.Thread]::CurrentThread.CurrentCulture =
    [System.Globalization.CultureInfo]::InvariantCulture

[System.IO.File]::WriteAllText(
    $PidFile, [string]$PID
)

$cpu = -1
$memory = -1
$used = 0
$total = 0

# 다음 수집 시각 (Unix 초, 초 경계에 맞춰 수집)
$nextCpu = 0
$nextMemory = 0

# 메모리 조회 객체
# (Win32_OperatingSystem 조회는 약 0.5초 걸려 매초 수집이 밀림)
try {
    Add-Type -AssemblyName Microsoft.VisualBasic
    $computerInfo = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
}
catch {
    $computerInfo = $null
}

# 최근 사용률 이력 ("timestamp|cpu|memory")
$history = New-Object System.Collections.Generic.List[string]
$lastSample = -1

# 종류별 마지막 오류 (같은 오류 반복 출력 방지)
$lastErrors = @{}

function Write-CollectorError([string]$Kind, [string]$Text) {

    if ($lastErrors[$Kind] -eq $Text) {
        return
    }

    $lastErrors[$Kind] = $Text

    $message = "[{0}] {1} ERROR: {2}" -f `
        (Get-Date -Format "HH:mm:ss"), $Kind, $Text

    [Console]::Error.WriteLine($message)
}

# 정상 수집 시 오류 기록 초기화 (재발 시 다시 출력)
function Clear-CollectorError([string]$Kind) {
    $lastErrors.Remove($Kind)
}

while (-not [System.IO.File]::Exists($StopFile)) {

    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $changed = $false

    # CPU 사용률 수집
    if ($now -ge $nextCpu) {

        try {
            $processor = Get-CimInstance `
                Win32_PerfFormattedData_PerfOS_Processor `
                -Filter "Name='_Total'"

            if ($null -eq $processor) {
                throw "CPU data unavailable"
            }

            $cpu = [math]::Round(
                [math]::Max(
                    0,
                    [math]::Min(
                        100,
                        [double]$processor.PercentProcessorTime
                    )
                ), 1
            )

            Clear-CollectorError "CPU"
        }
        catch {
            $cpu = -1

            Write-CollectorError "CPU" $_.Exception.Message
        }

        $nextCpu = $now + $CpuRefresh
        $changed = $true
    }

    # MEMORY 사용률 수집
    if ($now -ge $nextMemory) {

        try {
            if ($null -eq $computerInfo) {
                throw "Memory info unavailable"
            }

            $totalKB = [double]$computerInfo.TotalPhysicalMemory / 1024
            $usedKB = $totalKB -
                [double]$computerInfo.AvailablePhysicalMemory / 1024

            if ($totalKB -le 0) {
                throw "Memory data unavailable"
            }

            $memory = [math]::Round(
                [math]::Max(
                    0,
                    [math]::Min(
                        100,
                        ($usedKB / $totalKB) * 100
                    )
                ), 1
            )

            $used = $usedKB / 1024
            $total = $totalKB / 1024

            Clear-CollectorError "MEMORY"
        }
        catch {
            $memory = -1

            Write-CollectorError "MEMORY" $_.Exception.Message
        }

        $nextMemory = $now + $MemoryRefresh
        $changed = $true
    }

    # 최신 수집 정보 및 이력 저장
    if ($changed) {

        $sample = "{0}|{1:F1}|{2:F1}" -f $now, $cpu, $memory

        # 같은 초의 샘플은 마지막 값으로 교체
        if ($lastSample -eq $now -and $history.Count -gt 0) {
            $history[$history.Count - 1] = $sample
        }
        else {
            $history.Add($sample)
        }

        $lastSample = $now

        # 표시 시간을 벗어난 이력 제거
        while ($history.Count -gt 0 -and
            [long]$history[0].Split('|')[0] -lt $now - $HistorySeconds) {

            $history.RemoveAt(0)
        }

        $current = "{0:F1}|{1:F1}|{2:F2}|{3:F2}|{4}" -f `
            $cpu, $memory, $used, $total, $now

        $data = $current + "`n" + ($history -join "`n") + "`n"

        try {
            $tempFile = "$DataFile.tmp"

            [System.IO.File]::WriteAllText(
                $tempFile, $data
            )

            if ([System.IO.File]::Exists($DataFile)) {
                [System.IO.File]::Replace(
                    $tempFile, $DataFile, [NullString]::Value
                )
            }
            else {
                [System.IO.File]::Move(
                    $tempFile, $DataFile
                )
            }

            Clear-CollectorError "SAVE"
        }
        catch {
            # 다음 수집 주기에 다시 저장
            Write-CollectorError "SAVE" $_.Exception.Message
        }
    }

    Start-Sleep -Milliseconds 50
}
POWERSHELL

# ========================================
# Windows 경로 변환
# ========================================

PS_WIN=$(cygpath -w "$PS_FILE")
DATA_WIN=$(cygpath -w "$DATA_FILE")
STOP_WIN=$(cygpath -w "$STOP_FILE")
PID_WIN=$(cygpath -w "$PID_FILE")

# ========================================
# 종료 처리
# ========================================

cleanup() {

    # 화면 및 커서 복원
    printf '\033[0m\033[?25h\033[?1049l'

    # 수집 프로세스 종료 요청
    touch "$STOP_FILE" 2>/dev/null

    if [[ -n "${COLLECTOR_PID:-}" ]]; then

        # 정상 종료 대기
        for ((i=0; i<20; i++)); do
            kill -0 "$COLLECTOR_PID" 2>/dev/null || break
            sleep 0.1
        done

        # 정상 종료되지 않은 경우 해당 프로세스만 종료
        if kill -0 "$COLLECTOR_PID" 2>/dev/null; then

            if [[ -f "$PID_FILE" ]]; then

                local win_pid
                win_pid=$(tr -d '\r\n' < "$PID_FILE")

                if [[ "$win_pid" =~ ^[0-9]+$ ]]; then

                    MSYS2_ARG_CONV_EXCL='*' \
                        taskkill.exe /PID "$win_pid" /F \
                        >/dev/null 2>&1

                fi
            fi

            kill "$COLLECTOR_PID" 2>/dev/null
        fi

        wait "$COLLECTOR_PID" 2>/dev/null
    fi

    # 수집 오류 출력
    if [[ -s "$ERROR_FILE" ]]; then
        cat "$ERROR_FILE" >&2
    fi

    # 임시 파일 정리
    rm -rf -- "$TEMP_DIR"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

# 창 크기 변경 시 다음 갱신에서 크기 다시 확인
trap 'RESIZED=1' WINCH

# ========================================
# 자원 수집 프로세스 시작
# ========================================

powershell.exe \
    -NoProfile \
    -NonInteractive \
    -ExecutionPolicy Bypass \
    -File "$PS_WIN" \
    -DataFile "$DATA_WIN" \
    -StopFile "$STOP_WIN" \
    -PidFile "$PID_WIN" \
    -CpuRefresh "$CPU_REFRESH" \
    -MemoryRefresh "$MEMORY_REFRESH" \
    -HistorySeconds "$HISTORY_SECONDS" \
    </dev/null >"$ERROR_FILE" 2>&1 &

COLLECTOR_PID=$!

# 대체 화면 활성화 및 커서 숨김
printf '\033[?1049h\033[?25l'

# ========================================
# 터미널 크기 확인
# ========================================

get_size() {

    local rows cols

    read -r rows cols < <(
        stty size < /dev/tty 2>/dev/null
    )

    ROWS=${rows:-24}
    COLS=${cols:-80}

    # 자동 줄바꿈 방지를 위해 마지막 1칸 제외
    WIDTH=$((COLS - 1))
}

# ========================================
# 사용률에 따른 색상 반환
# 결과는 COLOR 변수에 저장 (서브셸 생성 방지)
# ========================================

usage_color() {

    local percent=$1
    local whole=${percent%%.*}
    local fraction=0
    local tenths

    if [[ "$percent" == *.* ]]; then
        fraction=${percent#*.}
        fraction=${fraction:0:1}
    fi

    tenths=$((10#${whole:-0} * 10 + 10#${fraction:-0}))

    if (( tenths >= CRITICAL_THRESHOLD * 10 )); then
        COLOR=$RED

    elif (( tenths >= WARNING_THRESHOLD * 10 )); then
        COLOR=$YELLOW

    else
        COLOR=$GREEN
    fi
}

# ========================================
# MB 값을 소수 첫째 자리 GB 문자열로 변환
# 사용법: format_gb 결과변수 MB값
# ========================================

format_gb() {

    local mb=${2%%.*}
    local tenths

    tenths=$(((10#${mb:-0} * 10 + 512) / 1024))

    printf -v "$1" '%d.%d' $((tenths / 10)) $((tenths % 10))
}

# ========================================
# 화면 출력 데이터 추가
# ========================================

add_line() {
    SCREEN+=("$1")
}

# ========================================
# 구분선 생성
# ========================================

show_separator() {

    local separator

    printf -v separator '%*s' "$WIDTH" ''
    separator="${separator// /-}"

    add_line "${GRAY}${separator}${RESET}"
}

# ========================================
# 수집 데이터 읽기 (외부 명령 없이 처리)
# ========================================

read_data() {

    local -a data_lines=()

    [[ -s "$DATA_FILE" ]] || return

    # 수집기가 파일을 교체하는 순간에는 읽기 실패 가능
    # 실패 시 이전 값 유지
    mapfile -t data_lines < "$DATA_FILE" 2>/dev/null || return

    (( ${#data_lines[@]} > 0 )) || return
    [[ -n "${data_lines[0]}" ]] || return

    IFS='|' read -r cpu memory used total timestamp \
        <<< "${data_lines[0]}"

    if (( ${#data_lines[@]} > 1 )); then
        printf -v SAMPLES '%s\n' "${data_lines[@]:1}"
    else
        SAMPLES=""
    fi
}

# ========================================
# Braille Line Graph
# CPU / MEMORY 그래프를 awk 1회 호출로 생성
# ========================================

build_graphs() {

    local height=$1
    local now=$2

    local graph_width=$((WIDTH - 6))
    local output

    output=$(

        LC_ALL=C awk \
            -F'|' \
            -v width="$graph_width" \
            -v height="$height" \
            -v history="$HISTORY_SECONDS" \
            -v now="$now" \
            -v maxGap="$((CPU_REFRESH * 2))" '

            # UTF-8 Braille 문자 생성
            function utf8(code) {
                return sprintf("%c%c%c", 224 + int(code / 4096), 128 + int(code / 64) % 64, 128 + code % 64)
            }

            # 픽셀 기록
            function pixel(x, y) {

                if (x < 0 || x >= pixelWidth) return
                if (y < 0 || y >= pixelHeight) return

                pixels[x, y] = 1
            }

            # 두 좌표를 선으로 연결
            function drawLine(x0, y0, x1, y1,    dx, dy, sx, sy, err, e2) {

                dx = x1 - x0
                if (dx < 0) dx = -dx

                dy = y1 - y0
                if (dy < 0) dy = -dy

                sx = x0 < x1 ? 1 : -1
                sy = y0 < y1 ? 1 : -1

                err = dx - dy

                while (1) {

                    pixel(x0, y0)

                    if (x0 == x1 && y0 == y1) break

                    e2 = 2 * err

                    if (e2 > -dy) {
                        err -= dy
                        x0 += sx
                    }

                    if (e2 < dx) {
                        err += dx
                        y0 += sy
                    }
                }
            }

            # 2x4 픽셀을 Braille 문자로 변환
            function braille(cx, cy,    x, y, code) {

                code = 10240

                x = cx * 2
                y = cy * 4

                if ((x, y) in pixels)         code += 1
                if ((x, y + 1) in pixels)     code += 2
                if ((x, y + 2) in pixels)     code += 4
                if ((x, y + 3) in pixels)     code += 64

                if ((x + 1, y) in pixels)     code += 8
                if ((x + 1, y + 1) in pixels) code += 16
                if ((x + 1, y + 2) in pixels) code += 32
                if ((x + 1, y + 3) in pixels) code += 128

                if (code == 10240) return " "

                return utf8(code)
            }

            # 지표 하나의 그래프 행 출력
            # d[0] = 가장 오래된 초, d[history] = 최신 초 (-1 = 데이터 없음)
            function render(metric, d,    prevValid, nextValid, last, i, x, t, left, right, p, n, value, y, prevX, prevY, row, col) {

                delete pixels

                # 각 초 기준 이전 / 다음 데이터 위치
                last = -1
                for (i = 0; i <= history; i++) {
                    if (d[i] >= 0) last = i
                    prevValid[i] = last
                }

                last = -1
                for (i = history; i >= 0; i--) {
                    if (d[i] >= 0) last = i
                    nextValid[i] = last
                }

                prevX = -1
                prevY = -1

                # 그래프 좌표 계산
                for (x = 0; x < pixelWidth; x++) {

                    t = x * history / (pixelWidth - 1)

                    left = int(t)
                    right = t > left ? left + 1 : left

                    if (right > history) right = history

                    p = prevValid[left]
                    n = nextValid[right]

                    # 데이터가 없거나 수집 간격보다 크게 끊긴 구간은 그리지 않음
                    if (p < 0 || n < 0 || n - p > maxGap) {

                        prevX = -1
                        prevY = -1

                        continue
                    }

                    if (n == p) {

                        value = d[p]

                    } else if (metric == "MEMORY") {

                        # MEMORY는 계단형 그래프
                        value = t >= n ? d[n] : d[p]

                    } else {

                        value = d[p] + (d[n] - d[p]) * (t - p) / (n - p)
                    }

                    # 사용률 0~100% 제한
                    if (value < 0) value = 0
                    if (value > 100) value = 100

                    # Y축 좌표 계산
                    y = int((100 - value) * (pixelHeight - 1) / 100 + 0.5)

                    # 이전 좌표와 선 연결
                    if (prevX >= 0) {
                        drawLine(prevX, prevY, x, y)
                    } else {
                        pixel(x, y)
                    }

                    prevX = x
                    prevY = y
                }

                # 그래프 행 출력
                for (row = 0; row < height; row++) {

                    if (row == 0) {
                        printf "100%% "
                    } else if (row == height - 1) {
                        printf "  0%% "
                    } else if (row == int(height / 2)) {
                        printf " 50%% "
                    } else {
                        printf "     "
                    }

                    printf "|"

                    for (col = 0; col < width; col++) {
                        printf "%s", braille(col, row)
                    }

                    printf "\n"
                }
            }

            # 이력 읽기: timestamp|cpu|memory
            NF >= 3 {

                age = now - $1

                if (age < 0 || age > history) next

                i = history - age

                cpuData[i] = $2 + 0
                memoryData[i] = $3 + 0
            }

            END {

                pixelWidth = width * 2
                pixelHeight = height * 4

                for (i = 0; i <= history; i++) {
                    if (!(i in cpuData)) {
                        cpuData[i] = -1
                        memoryData[i] = -1
                    }
                }

                render("CPU", cpuData)
                render("MEMORY", memoryData)
            }
        ' <<< "$SAMPLES" 2>>"$ERROR_FILE"
    )

    GRAPH_ROWS=()

    if [[ -n "$output" ]]; then
        mapfile -t GRAPH_ROWS <<< "$output"
    fi
}

# ========================================
# 그래프 출력
# ========================================

show_graph() {

    local name=$1
    local current=$2
    local offset=$3
    local height=$4

    local graph_width=$((WIDTH - 6))

    local color label value
    local axis_label graph_line
    local i

    # 최신 사용률 기준 전체 그래프 색상
    if [[ "$current" =~ ^[0-9]+([.][0-9]+)?$ ]]; then

        usage_color "$current"
        color=$COLOR
        value="${current}%"

    else

        color="$GRAY"
        value="N/A"

    fi

    # 그래프 제목 및 사용률
    printf -v label '%s%-*s%s%s%s' \
        "$WHITE" \
        "$((WIDTH - ${#value}))" \
        "$name" \
        "$color" \
        "$value" \
        "$RESET"

    add_line "$label"

    # 그래프 생성 오류 처리
    if (( ${#GRAPH_ROWS[@]} < offset + height )); then

        add_line "${RED}Graph rendering failed${RESET}"

    else

        for ((i=offset; i<offset+height; i++)); do

            axis_label=${GRAPH_ROWS[i]%%|*}
            graph_line=${GRAPH_ROWS[i]#*|}

            add_line "${GRAY}${axis_label}|${color}${graph_line}${RESET}"

        done

    fi

    # X축 구분선
    local axis

    printf -v axis '%*s' "$graph_width" ''
    axis="${axis// /-}"

    add_line "${GRAY}     +${axis}${RESET}"

    # X축 시간 레이블
    local left="-${HISTORY_SECONDS}s"
    local middle="-$((HISTORY_SECONDS / 2))s"
    local right="Now"

    local gap1=$((graph_width / 2 - ${#left} - ${#middle} / 2))
    local gap2=$((graph_width - ${#left} - ${#middle} - ${#right} - gap1))

    (( gap1 < 1 )) && gap1=1
    (( gap2 < 1 )) && gap2=1

    printf -v axis_label '      %s%*s%s%*s%s' \
        "$left" "$gap1" '' \
        "$middle" "$gap2" '' \
        "$right"

    add_line "${GRAY}${axis_label}${RESET}"
}

# ========================================
# 변경된 줄만 화면 갱신
# ========================================

render_screen() {

    local buffer=""
    local index
    local line
    local max_lines

    # 터미널 크기 변경 시에만 화면 삭제
    if (( WIDTH != PREV_WIDTH || ROWS != PREV_ROWS )); then

        buffer+=$'\033[2J'

        PREV_SCREEN=()
        PREV_WIDTH=$WIDTH
        PREV_ROWS=$ROWS

    fi

    max_lines=${#SCREEN[@]}

    if (( ${#PREV_SCREEN[@]} > max_lines )); then
        max_lines=${#PREV_SCREEN[@]}
    fi

    (( max_lines > ROWS )) && max_lines=$ROWS

    for ((index=0; index<max_lines; index++)); do

        line="${SCREEN[index]:-}"

        # 변경된 줄만 출력
        if [[ "$line" != "${PREV_SCREEN[index]:-}" ]]; then

            buffer+=$'\033['
            buffer+="$((index + 1));1H"
            buffer+="$line"
            buffer+=$'\033[K'

        fi

    done

    # 변경된 내용 한 번에 출력
    if [[ -n "$buffer" ]]; then
        printf '%s' "$buffer"
    fi

    PREV_SCREEN=("${SCREEN[@]}")
}

# ========================================
# 다음 갱신 시점까지 대기 시간 계산
# 결과는 WAIT_TIME 변수에 저장 (초, 소수)
# ========================================

next_wait() {

    local now_us=${EPOCHREALTIME//[.,]/}
    local period=$((REFRESH * 1000000))
    local wait_us

    wait_us=$((period - (now_us - REFRESH_OFFSET_US) % period))

    (( wait_us < 50000 )) && wait_us=50000

    printf -v WAIT_TIME '%d.%06d' \
        $((wait_us / 1000000)) $((wait_us % 1000000))
}

# ========================================
# 메인 실행 로직
# ========================================

while true; do

    now=$EPOCHSECONDS

    # 창 크기 변경 시 또는 일정 주기로만 터미널 크기 확인
    if (( RESIZED || now >= next_size_check )); then

        RESIZED=0
        get_size
        next_size_check=$((now + SIZE_CHECK_SECONDS))

    fi

    SCREEN=()

    # ====================================
    # 최신 시스템 자원 정보 읽기
    # ====================================

    read_data

    # 그래프 기준 시각: 최신 수집 시각 (오래된 데이터면 현재 시각)
    graph_now=$now

    if [[ "$timestamp" =~ ^[0-9]+$ ]] && (( timestamp > 0 )); then

        if (( now - timestamp > CPU_REFRESH * 3 + 2 )); then

            # 오래된 수집 데이터는 표시하지 않음
            cpu=-1
            memory=-1

        else

            graph_now=$timestamp

        fi

    fi

    # ====================================
    # 화면 크기 확인
    # ====================================

    if (( WIDTH < 28 || ROWS < 13 )); then

        add_line "Enlarge terminal."
        add_line "Minimum: 29 cols / 13 rows"
        add_line "Press q to exit"

    else

        # 화면 높이에 맞춰 그래프 높이 자동 조절
        height=$(((ROWS - 9) / 2))

        (( height < 2 )) && height=2
        (( height > GRAPH_HEIGHT )) && height=$GRAPH_HEIGHT

        # =================================
        # 제목 및 시간
        # =================================

        printf -v current_time '%(%H:%M:%S)T' "$now"

        printf -v title '%s%-*s%s%s%s%s' \
            "$CYAN$BOLD" \
            "$((WIDTH - 8))" \
            "SYSTEM RESOURCE" \
            "$RESET" \
            "$GRAY" \
            "$current_time" \
            "$RESET"

        add_line "$title"

        show_separator

        # =================================
        # CPU / MEMORY 그래프
        # =================================

        build_graphs "$height" "$graph_now"

        show_graph "CPU" "$cpu" 0 "$height"

        show_graph "MEMORY" "$memory" "$height" "$height"

        # =================================
        # 메모리 상세 정보
        # =================================

        if [[ "$memory" =~ ^[0-9]+([.][0-9]+)?$ ]]; then

            format_gb used_gb "$used"
            format_gb total_gb "$total"
            format_gb free_gb "$((10#${total%%.*} - 10#${used%%.*}))"

            mem_detail="${used_gb} / ${total_gb} GB"
            free_detail="Free: ${free_gb} GB"

            if (( WIDTH > ${#mem_detail} + ${#free_detail} )); then

                printf -v detail '%-*s%s' \
                    "$((WIDTH - ${#free_detail}))" \
                    "$mem_detail" \
                    "$free_detail"

                add_line "${GRAY}${detail}${RESET}"

            else

                add_line "${GRAY}${mem_detail}${RESET}"

            fi

        else

            add_line "${GRAY}Collecting memory...${RESET}"

        fi

        # =================================
        # 하단 상태 표시
        # =================================

        if (( ROWS >= ${#SCREEN[@]} + 2 )); then

            show_separator

            footer="CPU: ${CPU_REFRESH}s | MEM: ${MEMORY_REFRESH}s | ${HISTORY_SECONDS}s | Ctrl+C / q"

            add_line "${GRAY}${footer:0:WIDTH}${RESET}"

        fi

    fi

    # 변경된 줄만 화면 갱신
    render_screen

    # 수집 프로세스 종료 여부 확인
    if ! kill -0 "$COLLECTOR_PID" 2>/dev/null; then
        exit 1
    fi

    # ====================================
    # 갱신 대기 및 종료 키 확인
    # ====================================

    next_wait

    if IFS= read -rsn1 -t "$WAIT_TIME" key < /dev/tty; then

        case "$key" in

            q|Q|$'\003')
                exit 0
                ;;

        esac

    fi

done
