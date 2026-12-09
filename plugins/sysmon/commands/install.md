---
description: Git Bash용 터미널 모니터 system-monitor.sh(CPU·메모리)와 service-monitor.sh(Claude Code 세션별 서비스 포트)를 ~/.claude/scripts에 설치하고, 원하면 ~/.bashrc에 sysmon·svcmon alias를 추가하고 ~/.psmux.conf를 설정한다
argument-hint: "[--alias | --no-alias] [--psmux | --no-psmux]"
disable-model-invocation: true
---

# sysmon:install

Installs `system-monitor.sh` (CPU·memory) and `service-monitor.sh` (listening ports of servers started by Claude Code sessions) from this plugin into `$HOME/.claude/scripts/`, optionally adds `sysmon` and `svcmon` aliases to `~/.bashrc`, and optionally writes `~/.psmux.conf` from this plugin's `config/psmux.conf`.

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
     - Alias: whether to add `alias sysmon=...` and `alias svcmon=...` to `~/.bashrc` (options: `추가 (권장)` — "터미널에서 sysmon·svcmon으로 실행", `추가하지 않음` — "전체 경로로 실행").
     - psmux: whether to set `~/.psmux.conf` (options: `설정하지 않음` — "기존 ~/.psmux.conf 유지", `설정` — "마우스·Pane 번호 1부터·Git Bash 기본 셸·Ctrl+방향키 pane 이동 등. 기존 파일은 ~/.psmux.conf.bak으로 백업"). If `~/.psmux.conf` exists, say so in the question.
     - If AskUserQuestion is unavailable, do neither.
2. Run the installer with the Bash tool:
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/install.sh" [--alias] [--psmux]`
   - Without the Bash tool (PowerShell only): do not run it. Tell the user to run the same command from a Git Bash terminal (the monitor itself needs Git Bash anyway), and end.
   - If the path is an unexpanded variable, use the plugin directory that contains this document.
3. Report in Korean:
   - The installer's output lines as they are.
   - How to run: `sysmon` and `svcmon` (if the aliases were added; they work in a new terminal or after `source ~/.bashrc`), otherwise `~/.claude/scripts/system-monitor.sh` and `~/.claude/scripts/service-monitor.sh`. Exit with `Ctrl+C` (`svcmon` also with `q`; it scrolls with the arrow keys when the list does not fit).
   - If psmux was set: it applies to new psmux sessions (or after `psmux source-file ~/.psmux.conf` inside one); a replaced file was kept as `~/.psmux.conf.bak`.
   - Requirement: Windows Git Bash with Bash 5.0 or later (`powershell.exe`, `cygpath` are used). It does not run on Linux, macOS or WSL.
   - After a plugin update, the installed scripts are replaced at the next session start (SessionStart hook); a script that was never installed is left alone. A monitor that is running keeps working and gets the new version when restarted. A copy the user edited locally is overwritten then; `/sysmon:install` keeps the previous file as `<name>.bak` only when run manually. The hook never touches `~/.psmux.conf`.
4. If the installer exits non-zero, show its error output and end.
