---
description: system-monitor.sh(Git Bash용 CPU·메모리 터미널 모니터)를 ~/.claude/scripts에 설치하고, 원하면 ~/.bashrc에 sysmon alias를 추가한다
argument-hint: "[--alias | --no-alias]"
disable-model-invocation: true
---

# sysmon:install

Installs `system-monitor.sh` from this plugin into `$HOME/.claude/scripts/system-monitor.sh`, and optionally adds a `sysmon` alias to `~/.bashrc`.

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style.

## Input

```
$ARGUMENTS
```

## Steps

1. Decide the alias option.
   - `--alias` in the input: add the alias. `--no-alias`: do not.
   - Neither: ask with AskUserQuestion whether to add `alias sysmon=...` to `~/.bashrc` (options: `추가 (권장)` — "터미널에서 sysmon으로 실행", `추가하지 않음` — "전체 경로로 실행"). If AskUserQuestion is unavailable, do not add it.
2. Run the installer with the Bash tool:
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/install.sh" [--alias]`
   - Without the Bash tool (PowerShell only): do not run it. Tell the user to run the same command from a Git Bash terminal (the monitor itself needs Git Bash anyway), and end.
   - If the path is an unexpanded variable, use the plugin directory that contains this document.
3. Report in Korean:
   - The installer's output lines as they are.
   - How to run: `sysmon` (if the alias was added; it works in a new terminal or after `source ~/.bashrc`), otherwise `~/.claude/scripts/system-monitor.sh`. Exit with `Ctrl+C`.
   - Requirement: Windows Git Bash with Bash 5.0 or later (`powershell.exe`, `cygpath` are used). It does not run on Linux, macOS or WSL.
   - After a plugin update, the installed copy is replaced at the next session start (SessionStart hook). A copy the user edited locally is overwritten then; `/sysmon:install` keeps the previous file as `system-monitor.sh.bak` only when run manually.
4. If the installer exits non-zero, show its error output and end.
