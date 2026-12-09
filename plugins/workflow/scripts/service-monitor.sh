#!/usr/bin/env bash
# Claude Code 세션(claude.exe·claude-code node)과 그 자식 프로세스가 LISTEN 중인 TCP 포트를
# 3초마다 한 화면에 보여 준다. 서비스 종류(Vite·Next.js·Spring Boot 등), 띄운 세션의 프로젝트
# (작업 폴더 이름), 주소, 포트, PID, 띄운 뒤 지난 시간(UPTIME)을 표시한다. Windows(Git Bash) 전용: powershell.exe로 프로세스·포트를 읽는다.
# 사용: 별도 터미널(분할 창)에서 bash service-monitor.sh. Ctrl+C로 끝낸다.
# 한 번 추적한 프로세스는 ~/.claude/service-monitor/tracked.txt(SERVICE_MONITOR_STATE로 바꿈)에 남겨,
# 세션이 끝난 뒤에도 그 세션이 띄운 서버를 계속 보여 준다 (프로젝트 이름 뒤 (ended)).

if ! command -v powershell.exe >/dev/null 2>&1; then
    echo "service-monitor: powershell.exe가 없다 (Windows Git Bash 전용)" >&2
    exit 1
fi

# Count characters (not bytes) whatever the terminal locale is
export LC_CTYPE=C.UTF-8

# Refresh period in seconds (query time is subtracted, so a frame comes every INTERVAL seconds)
INTERVAL=${SERVICE_MONITOR_INTERVAL:-3}
[[ "$INTERVAL" =~ ^[1-9][0-9]*$ ]] || INTERVAL=3
export SERVICE_MONITOR_INTERVAL=$INTERVAL

# One PowerShell process stays up and queries every INTERVAL seconds.
# Starting powershell.exe costs about 3 s, so it is not started per frame.
# Each round prints its rows and then "__END__|0" (or "__END__|1" when the query failed).
PS_SCRIPT='
    $ErrorActionPreference = "Stop"
    # UTF-8 so non-ASCII project folder names reach bash intact
    [Console]::OutputEncoding = [Text.Encoding]::UTF8
    $interval = [int]$env:SERVICE_MONITOR_INTERVAL
    while ($true) {
        $watch = [Diagnostics.Stopwatch]::StartNew()
        try {
            $rows = @(& {

                $processes = @(Get-CimInstance Win32_Process)
                $processMap = @{}
                $tracked = @{}

                foreach ($p in $processes) {
                    $processMap[[int]$p.ProcessId] = $p
                }

                # Detect Claude Code processes
                foreach ($p in $processes) {
                    if (
                        $p.Name -eq "claude.exe" -or
                        (
                            $p.Name -eq "node.exe" -and
                            $p.CommandLine -match "claude-code|claude[.]js"
                        )
                    ) {
                        $tracked[[int]$p.ProcessId] = $true
                    }
                }

                function Get-Ticks($proc) {
                    if ($proc -and $proc.CreationDate) { return [string]$proc.CreationDate.Ticks }
                    return ""
                }

                # Processes tracked in earlier rounds (state file: pid|creation ticks|session label).
                # A Claude session deletes its session file and exits, but the servers it started keep running
                # with a dead parent PID, so they are found again only through this file.
                # Ticks must match, so a reused PID is not mistaken for the remembered process.
                $statePath = if ($env:SERVICE_MONITOR_STATE) { $env:SERVICE_MONITOR_STATE } else { Join-Path $env:USERPROFILE ".claude\service-monitor\tracked.txt" }
                $remembered = @{}
                if (Test-Path $statePath) {
                    foreach ($line in @(Get-Content $statePath -Encoding UTF8)) {
                        $f = $line -split "[|]"
                        if ($f.Count -lt 3 -or $f[0] -notmatch "^[0-9]+$") { continue }
                        $proc = $processMap[[int]$f[0]]
                        if ($proc -and (Get-Ticks $proc) -eq $f[1]) {
                            $remembered[[int]$f[0]] = $f[2]
                            $tracked[[int]$f[0]] = $true
                        }
                    }
                }

                # Track all descendant processes
                # (a child must not be older than its parent: otherwise the parent PID was reused)
                do {
                    $changed = $false

                    foreach ($p in $processes) {
                        $id = [int]$p.ProcessId
                        $parent = [int]$p.ParentProcessId

                        if (
                            $tracked.ContainsKey($parent) -and
                            !$tracked.ContainsKey($id) -and
                            $parent -ne $id -and
                            (!$p.CreationDate -or !$processMap[$parent].CreationDate -or $p.CreationDate -ge $processMap[$parent].CreationDate)
                        ) {
                            $tracked[$id] = $true
                            $changed = $true
                        }
                    }
                } while ($changed)

                # Get listening TCP ports
                $connections = @(
                    Get-NetTCPConnection -State Listen |
                    Where-Object {
                        $tracked.ContainsKey([int]$_.OwningProcess)
                    } |
                    Sort-Object OwningProcess, LocalPort, LocalAddress -Unique
                )

                # Find the Claude session that started a process:
                # nearest ancestor with ~/.claude/sessions/<pid>.json
                $sessionDir = Join-Path $env:USERPROFILE ".claude\sessions"
                $ownerCache = @{}

                function Get-Owner([int]$procId) {
                    $cur = $procId
                    $fallback = "-"
                    for ($i = 0; $i -lt 64 -and $cur -gt 0; $i++) {
                        if ($ownerCache.ContainsKey($cur)) { return $ownerCache[$cur] }
                        $proc = $processMap[$cur]
                        if (!$proc) { break }

                        $file = Join-Path $sessionDir ("{0}.json" -f $cur)
                        if (Test-Path $file) {
                            try {
                                $s = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json
                                # Project = last folder of the session working directory (session id when cwd is missing)
                                $label = if ($s.cwd -and ([string]$s.cwd).TrimEnd("\") -eq $env:USERPROFILE.TrimEnd("\")) { "~" } elseif ($s.cwd) { Split-Path -Leaf ([string]$s.cwd) } elseif ($s.sessionId) { ([string]$s.sessionId).Substring(0, [Math]::Min(8, ([string]$s.sessionId).Length)) } else { "claude:{0}" -f $cur }
                                $label = $label -replace "[|]", "_"
                                $ownerCache[$cur] = $label
                                return $label
                            } catch {}
                        }
                        if ($fallback -eq "-" -and $proc.Name -eq "claude.exe") {
                            $fallback = "claude:{0}" -f $cur
                        }
                        $cur = [int]$proc.ParentProcessId
                    }
                    return $fallback
                }

                # Session label for display: live session, else the remembered label of the
                # nearest remembered ancestor marked "(ended)"
                function Get-Label([int]$procId) {
                    $owner = Get-Owner $procId
                    if ($owner -ne "-") { return $owner }
                    $cur = $procId
                    for ($i = 0; $i -lt 64 -and $cur -gt 0; $i++) {
                        if ($remembered.ContainsKey($cur) -and $remembered[$cur] -ne "-") { return "{0}(ended)" -f $remembered[$cur] }
                        $proc = $processMap[$cur]
                        if (!$proc) { break }
                        $cur = [int]$proc.ParentProcessId
                    }
                    return "-"
                }

                # Save every tracked process with its session label (without the "(ended)" mark)
                try {
                    $lines = foreach ($id in ($tracked.Keys | Sort-Object)) {
                        $proc = $processMap[$id]
                        $ticks = Get-Ticks $proc
                        if (!$proc -or !$ticks) { continue }
                        "{0}|{1}|{2}" -f $id, $ticks, ((Get-Label $id) -replace "[(]ended[)]$", "")
                    }
                    $text = ($lines -join "`n") + "`n"
                    $old = if (Test-Path $statePath) { [IO.File]::ReadAllText($statePath) } else { "" }
                    if ($text -ne $old) {
                        $dir = Split-Path $statePath
                        if (!(Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
                        $tmp = "{0}.{1}.tmp" -f $statePath, $PID
                        [IO.File]::WriteAllText($tmp, $text)
                        Move-Item -Force $tmp $statePath
                    }
                } catch {}

                # Show addresses in IPv4 form: :: -> 0.0.0.0, ::1 -> 127.0.0.1,
                # ::ffff:a.b.c.d -> a.b.c.d (other IPv6 addresses stay as they are).
                # Then 0.0.0.0 + :: on the same PID/port become one row.
                $seen = @{}

                foreach ($conn in $connections) {
                    $addr = [string]$conn.LocalAddress
                    if ($addr -eq "::") { $addr = "0.0.0.0" }
                    elseif ($addr -eq "::1") { $addr = "127.0.0.1" }
                    elseif ($addr -match "^::ffff:([0-9.]+)$") { $addr = $Matches[1] }

                    $key = "{0}|{1}|{2}" -f $conn.OwningProcess, $conn.LocalPort, $addr
                    if ($seen.ContainsKey($key)) { continue }
                    $seen[$key] = $true

                    $p = $processMap[[int]$conn.OwningProcess]

                    if (!$p) { continue }

                    $name = $p.Name -replace "[.]exe$", ""
                    $cmd = $p.CommandLine

                    switch -Regex ($cmd) {
                        "vite" {
                            $name = "Vite"; break
                        }
                        "next-server|next[\\/]dist|next dev" {
                            $name = "Next.js"; break
                        }
                        "spring-boot|SpringBoot|bootRun" {
                            $name = "Spring Boot"; break
                        }
                        "uvicorn" {
                            $name = "Uvicorn"; break
                        }
                        "manage[.]py.*runserver" {
                            $name = "Django"; break
                        }
                        "flask" {
                            $name = "Flask"; break
                        }
                        "nodemon" {
                            $name = "Nodemon"; break
                        }
                        "http[.]server" {
                            $name = "HTTP Server"; break
                        }
                    }

                    "{0}|{1}|{2}|{3}|{4}|{5}" -f `
                        $name, `
                        $addr, `
                        $conn.LocalPort, `
                        $conn.OwningProcess, `
                        (Get-Label ([int]$conn.OwningProcess)), `
                        $(if ($p.CreationDate) { [long]((Get-Date) - $p.CreationDate).TotalSeconds } else { "" })
                }
            })
            $rows
            "__END__|0"
        } catch {
            "__END__|1"
        }
        [Console]::Out.Flush()
        $wait = $interval * 1000 - $watch.ElapsedMilliseconds
        if ($wait -lt 200) { $wait = 200 }
        Start-Sleep -Milliseconds $wait
    }
'

PS_PID=
cleanup() {
    [[ -n "$PS_PID" ]] && kill "$PS_PID" 2>/dev/null
    printf '\033[0m\033[?25h\033[?1049l'
}
trap 'cleanup; exit 0' INT TERM
trap cleanup EXIT

# Alternate screen (restored on exit), hide cursor
printf '\033[?1049h\033[?25l\033[H\033[2J'

# Terminal width of a string in DW: non-ASCII (Korean etc.) takes two columns.
# printf pads by bytes, so the project column is padded by hand with this width.
disp_width() {
    local ascii=${1//[^ -~]/}
    DW=$(( ${#1} * 2 - ${#ascii} ))
}

# Seconds -> 45s, 12m, 3h05m, 2d03h
format_age() {
    local t=$1
    [[ "$t" =~ ^[0-9]+$ ]] || { printf '%s' -; return; }
    if ((t < 60)); then printf '%ds' "$t"
    elif ((t < 3600)); then printf '%dm' $((t / 60))
    elif ((t < 86400)); then printf '%dh%02dm' $((t / 3600)) $((t % 3600 / 60))
    else printf '%dd%02dh' $((t / 86400)) $((t % 86400 / 3600))
    fi
}

render() {
    WIDTH=$(tput cols 2>/dev/null || echo 45)
    HEIGHT=$(tput lines 2>/dev/null || echo 20)

    # IP column width = longest IP (min header width)
    # Project column width = longest project name (min header width)
    IP_WIDTH=2
    OWNER_WIDTH=7
    while IFS='|' read -r _ IP _ _ OWNER _; do
        ((${#IP} > IP_WIDTH)) && IP_WIDTH=${#IP}
        disp_width "$OWNER"
        ((DW > OWNER_WIDTH)) && OWNER_WIDTH=$DW
    done <<< "$DATA"

    NAME_WIDTH=$((WIDTH - IP_WIDTH - OWNER_WIDTH - 26))
    ((NAME_WIDTH < 8)) && NAME_WIDTH=8

    LINE=$(printf '%*s' "$WIDTH" '' | tr ' ' '-')

    FRAME=$(
        printf '\033[36mSERVICE MONITOR\033[0m\n'
        printf '\033[90m%s\033[0m\n' "$LINE"

        printf '\033[90m  %-*s %-*s %-*s %5s %7s %6s\033[0m\n' \
            "$NAME_WIDTH" "SERVICE" "$OWNER_WIDTH" "PROJECT" "$IP_WIDTH" "IP" "PORT" "PID" "UPTIME"

        COUNT=0
        SHOWN=0
        LIMIT=$((HEIGHT - 7))
        ((LIMIT < 0)) && LIMIT=0

        if [[ "$RC" == loading ]]; then
            printf '\033[90mLoading...\033[0m\n'
        elif [[ "$RC" != 0 ]]; then
            printf '\033[31mQuery failed\033[0m\n'
        else
            while IFS='|' read -r NAME IP PORT PROC_ID OWNER AGE; do
                [[ -z "$PORT" ]] && continue

                ((COUNT++))

                if ((SHOWN < LIMIT)); then
                    disp_width "$OWNER"
                    printf '\033[32m*\033[0m %-*.*s \033[33m%s%*s\033[0m \033[90m%-*s\033[0m \033[36m%5s\033[0m %7s \033[90m%6s\033[0m\n' \
                        "$NAME_WIDTH" "$NAME_WIDTH" \
                        "$NAME" "$OWNER" "$((OWNER_WIDTH - DW))" "" "$IP_WIDTH" "$IP" "$PORT" "$PROC_ID" "$(format_age "$AGE")"

                    ((SHOWN++))
                fi
            done <<< "$DATA"

            if ((COUNT == 0)); then
                printf '\033[90mNo running services\033[0m\n'
            fi

            if ((COUNT > SHOWN)); then
                printf '\033[90m+%d more\033[0m\n' \
                    "$((COUNT - SHOWN))"
            fi
        fi

        printf '\033[90m%s\033[0m\n' "$LINE"
        printf '\033[32mListening: %d\033[0m\n' "$COUNT"
        printf '\033[90mUpdated: %s\033[0m' "$(date '+%H:%M:%S')"
    )

    # Overwrite in place instead of clearing the screen (clearing makes it flicker):
    # erase the rest of each line, then everything below the last line
    FRAME=${FRAME//$'\n'/$'\033[K\n'}
    printf '\033[H%s\033[K\033[J' "$FRAME"
}

DATA=
RC=loading
render

while true; do
    exec 3< <(powershell.exe -NoProfile -Command "$PS_SCRIPT" 2>/dev/null)
    PS_PID=$!

    DATA=
    while IFS= read -r -u 3 ROW; do
        ROW=${ROW%$'\r'}
        case "$ROW" in
            __END__\|*)
                RC=${ROW#__END__|}
                render
                DATA=
                ;;
            *)
                DATA+="$ROW"$'\n'
                ;;
        esac
    done

    # PowerShell exited: show the failure and start it again
    exec 3<&-
    PS_PID=
    DATA=
    RC=1
    render
    sleep "$INTERVAL"
done
