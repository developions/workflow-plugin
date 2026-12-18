---
description: Git Bash용 터미널 모니터 system-monitor.sh(CPU·메모리), service-monitor.sh(Claude Code 세션별 서비스 포트), agentmon.sh(psmux 창별 Claude Code 세션 상태·창 이동)를 ~/.claude/scripts에 설치하고, 원하면 ~/.bashrc에 sysmon·svcmon·agentmon alias를 추가하고 ~/.psmux.conf(agentmon 단축키 포함)를 설정한다
argument-hint: "[--alias | --no-alias] [--psmux | --no-psmux]"
disable-model-invocation: true
---

# sysmon:install

Installs `system-monitor.sh` (CPU·memory), `service-monitor.sh` (listening ports of servers started by Claude Code sessions) and `agentmon.sh` (state of the Claude Code session in each psmux pane, and jumping to it) from this plugin into `$HOME/.claude/scripts/`, optionally adds `sysmon`, `svcmon` and `agentmon` aliases to `~/.bashrc`, and optionally writes `~/.psmux.conf` from this plugin's `config/psmux.conf` (which includes the agentmon key bindings and status-line summary).

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style.

## Input

```
$ARGUMENTS
```

## Steps

1. Decide the options.
   - Alias: `--alias` in the input adds it, `--no-alias` does not.
   - psmux: `--psmux` in the input sets `~/.psmux.conf`, `--no-psmux` does not.
   - For each option not given, ask with AskUserQuestion (both in one call when both are missing):
     - Alias: whether to add `alias sysmon=...`, `alias svcmon=...` and `alias agentmon=...` to `~/.bashrc` (options: `추가 (권장)` — "터미널에서 sysmon·svcmon·agentmon으로 실행", `추가하지 않음` — "전체 경로로 실행").
     - psmux: whether to set `~/.psmux.conf` (options: `설정하지 않음` — "기존 ~/.psmux.conf 유지", `설정` — "마우스·Pane 번호 1부터·Git Bash 기본 셸·Ctrl+방향키 pane 이동·agentmon 단축키(Alt+n 입력 대기 등)와 상태줄 요약. 기존 파일은 ~/.psmux.conf.bak으로 백업"). If `~/.psmux.conf` exists, say so in the question.
     - If AskUserQuestion is unavailable, do neither.
2. Run the installer with the Bash tool:
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/install.sh" [--alias] [--psmux]`
   - Without the Bash tool (PowerShell only): do not run it. Tell the user to run the same command from a Git Bash terminal (the monitor itself needs Git Bash anyway), and end.
   - If the path is an unexpanded variable, use the plugin directory that contains this document.
3. Report in Korean:
   - The installer's output lines as they are.
   - How to run: `sysmon`, `svcmon` and `agentmon` (if the aliases were added; they work in a new terminal or after `source ~/.bashrc`), otherwise `~/.claude/scripts/system-monitor.sh`, `~/.claude/scripts/service-monitor.sh` and `~/.claude/scripts/agentmon.sh`. Exit with `Ctrl+C` (`svcmon` and `agentmon` also with `q`; `svcmon` scrolls with the arrow keys when the list does not fit).
   - agentmon: run inside psmux. Session states are recorded by this plugin's hooks from the next Claude Code session started in a psmux pane (sessions already running are recorded from their next event). In the list, `↑↓` selects, `Enter` jumps to that pane, `Ctrl+X` ends that session by closing its pane (press `Ctrl+X` again, or `y`, to confirm), `i` sends a prompt typed on the bottom line to that session (asks `y/N` first if it is waiting for input; in the ``Alt+` `` popup the popup closes after sending, because psmux routes keys to an open popup), `Tab` toggles the preview (off by default in the ``Alt+` `` popup), `q` quits (the ``Alt+` `` popup closes with `Esc` or ``Alt+` `` again instead, which work while the Korean IME is on). If psmux was set: `Alt+n` need input, `Alt+e` failed, `Alt+s` done, `Alt+w` working (press again for the next one), `Alt+a` latest change, ``Alt+` `` list popup (1.7.0 moved it from `Alt+m`; if psmux was set up with 1.6.9 or earlier, rerun with `--psmux`); the status line shows the counts.
   - If psmux was set: it applies to new psmux sessions (or after `psmux source-file ~/.psmux.conf` inside one); a replaced file was kept as `~/.psmux.conf.bak`. If psmux was not set, the agentmon key bindings are not added; mention that `/sysmon:install --psmux` adds them.
   - Requirement: Windows Git Bash with Bash 5.0 or later (`powershell.exe`, `cygpath` are used). It does not run on Linux, macOS or WSL.
   - After a plugin update, the installed scripts are replaced at the next session start (SessionStart hook); a script that was never installed is left alone. A monitor that is running keeps working and gets the new version when restarted. A copy the user edited locally is overwritten then; `/sysmon:install` keeps the previous file as `<name>.bak` only when run manually. The hook never touches `~/.psmux.conf`.
4. If the installer exits non-zero, show its error output and end.
