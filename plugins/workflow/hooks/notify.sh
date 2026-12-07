#!/usr/bin/env bash
# Claude Code 알림 hook의 진입점. hooks.json이 이벤트마다 `bash notify.sh <이벤트>`로 부른다. (stdin: hook 입력 JSON)
# 사용: bash notify.sh <question|permission|error|done>  < hook 입력
#
# Windows(Git Bash)에서만 notify.ps1(Windows PowerShell)로 stdin을 그대로 넘겨 토스트를 띄운다.
# macOS·Linux·WSL에서는 아무것도 하지 않는다. 어떤 경우에도 0으로 끝낸다. (알림 때문에 Claude 작업을 막지 않는다)
#
# 환경 변수 (각자 ~/.claude/settings.json 또는 프로젝트 .claude/settings.json의 env에 둔다)
#   WORKFLOW_NOTIFY=off          모든 알림을 끈다
#   WORKFLOW_NOTIFY_EVENTS       켤 이벤트의 쉼표 목록(예: question,permission,error). 비어 있으면 전부
# 시험용 환경 변수 (tools/notify-test/test.sh가 쓴다. 평소에는 두지 않는다)
#   WORKFLOW_NOTIFY_OS           `uname -s` 대신 쓸 값
#   WORKFLOW_NOTIFY_POWERSHELL   powershell.exe 대신 부를 명령
# macOS 기본 bash 3.2·BSD 도구에서도 동작해야 한다.

ev=${1:-}
case "$ev" in
  question|permission|error|done) ;;
  *) exit 0 ;;
esac

os=${WORKFLOW_NOTIFY_OS:-$(uname -s 2>/dev/null)}
case "$os" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) exit 0 ;;
esac

[ "${WORKFLOW_NOTIFY:-}" = off ] && exit 0

trim() {
  local s=$1
  s=${s#"${s%%[![:space:]]*}"}
  s=${s%"${s##*[![:space:]]}"}
  printf '%s' "$s"
}

events=$(trim "${WORKFLOW_NOTIFY_EVENTS:-}")
if [ -n "$events" ]; then
  found=
  IFS=',' read -r -a list <<< "$events"
  for e in "${list[@]}"; do
    [ "$(trim "$e")" = "$ev" ] && { found=1; break; }
  done
  [ -n "$found" ] || exit 0
fi

ps=${WORKFLOW_NOTIFY_POWERSHELL:-powershell.exe}
command -v "$ps" >/dev/null 2>&1 || exit 0

dir=$(cd "$(dirname "$0")" 2>/dev/null && pwd) || exit 0
script="$dir/notify.ps1"
if command -v cygpath >/dev/null 2>&1; then
  script=$(cygpath -w "$script" 2>/dev/null) || script="$dir/notify.ps1"
fi

"$ps" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$script" "$ev" >/dev/null 2>&1
exit 0
