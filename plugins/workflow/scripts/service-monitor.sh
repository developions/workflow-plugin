#!/usr/bin/env bash
# Claude Code 세션(claude.exe·claude-code node)과 그 자식 프로세스가 LISTEN 중인 TCP 포트를
# 2초마다 한 화면에 보여 준다. 서비스 종류(Vite·Next.js·Spring Boot 등), 띄운 세션 id 앞 8자리,
# 주소, 포트, PID를 표시한다. Windows(Git Bash) 전용: powershell.exe로 프로세스·포트를 읽는다.
# 사용: 별도 터미널(분할 창)에서 bash service-monitor.sh. Ctrl+C로 끝낸다.

if ! command -v powershell.exe >/dev/null 2>&1; then
    echo "service-monitor: powershell.exe가 없다 (Windows Git Bash 전용)" >&2
    exit 1
fi

INTERVAL=2

# Hide cursor
printf '\033[?25l'

trap 'printf "\033[0m\033[?25h"; exit 0' INT TERM
trap 'printf "\033[0m\033[?25h"' EXIT

while true; do

    DATA=$(powershell.exe -NoProfile -Command '
        $ErrorActionPreference = "Stop"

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

        # Track all descendant processes
        do {
            $changed = $false

            foreach ($p in $processes) {
                $id = [int]$p.ProcessId
                $parent = [int]$p.ParentProcessId

                if (
                    $tracked.ContainsKey($parent) -and
                    !$tracked.ContainsKey($id)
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
                        $s = Get-Content $file -Raw | ConvertFrom-Json
                        $label = if ($s.sessionId) { ([string]$s.sessionId).Substring(0, [Math]::Min(8, ([string]$s.sessionId).Length)) } else { "claude:{0}" -f $cur }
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

        # Listener keys, used to merge 0.0.0.0 + :: on the same PID/port
        $keys = @{}
        foreach ($conn in $connections) {
            $keys["{0}|{1}|{2}" -f $conn.OwningProcess, $conn.LocalPort, $conn.LocalAddress] = $true
        }

        foreach ($conn in $connections) {
            $addr = $conn.LocalAddress
            $pair = "{0}|{1}|" -f $conn.OwningProcess, $conn.LocalPort

            if ($addr -eq "::" -and $keys.ContainsKey($pair + "0.0.0.0")) { continue }
            if ($addr -eq "0.0.0.0" -and $keys.ContainsKey($pair + "::")) { $addr = "0.0.0.0, ::" }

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

            "{0}|{1}|{2}|{3}|{4}" -f `
                $name, `
                $addr, `
                $conn.LocalPort, `
                $conn.OwningProcess, `
                (Get-Owner ([int]$conn.OwningProcess))
        }
    ' 2>/dev/null)

    RC=$?
    DATA=$(printf '%s' "$DATA" | tr -d '\r')

    WIDTH=$(tput cols 2>/dev/null || echo 45)
    HEIGHT=$(tput lines 2>/dev/null || echo 20)

    # IP column width = longest IP (min header width)
    # Session column width = longest session name (min header width)
    IP_WIDTH=2
    OWNER_WIDTH=7
    while IFS='|' read -r _ IP _ _ OWNER; do
        ((${#IP} > IP_WIDTH)) && IP_WIDTH=${#IP}
        ((${#OWNER} > OWNER_WIDTH)) && OWNER_WIDTH=${#OWNER}
    done <<< "$DATA"

    NAME_WIDTH=$((WIDTH - IP_WIDTH - OWNER_WIDTH - 19))
    ((NAME_WIDTH < 8)) && NAME_WIDTH=8

    LINE=$(printf '%*s' "$WIDTH" '' | tr ' ' '-')

    FRAME=$(
        printf '\033[36mSERVICE MONITOR\033[0m\n'
        printf '\033[90m%s\033[0m\n' "$LINE"

        printf '\033[90m  %-*s %-*s %-*s %5s %7s\033[0m\n' \
            "$NAME_WIDTH" "SERVICE" "$OWNER_WIDTH" "SESSION" "$IP_WIDTH" "IP" "PORT" "PID"

        COUNT=0
        SHOWN=0
        LIMIT=$((HEIGHT - 7))
        ((LIMIT < 0)) && LIMIT=0

        if ((RC != 0)); then
            printf '\033[31mQuery failed\033[0m\n'
        else
            while IFS='|' read -r NAME IP PORT PROC_ID OWNER; do
                [[ -z "$PORT" ]] && continue

                ((COUNT++))

                if ((SHOWN < LIMIT)); then
                    printf '\033[32m*\033[0m %-*.*s \033[33m%-*s\033[0m \033[90m%-*s\033[0m \033[36m%5s\033[0m %7s\n' \
                        "$NAME_WIDTH" "$NAME_WIDTH" \
                        "$NAME" "$OWNER_WIDTH" "$OWNER" "$IP_WIDTH" "$IP" "$PORT" "$PROC_ID"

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

    # Redraw without scrolling
    printf '\033[H\033[2J%s' "$FRAME"

    sleep "$INTERVAL"
done

