#!/usr/bin/env bash
# Claude Code 알림 hook의 진입점. hooks.json이 이벤트마다 `bash notify.sh <이벤트>`로 부른다. (stdin: hook 입력 JSON)
# 사용: bash notify.sh <question|permission|error|done>  < hook 입력
#
# Windows(Git Bash)에서만 notify.ps1(Windows PowerShell)로 stdin을 그대로 넘겨 토스트를 띄운다.
# macOS·Linux·WSL에서는 아무것도 하지 않는다. 어떤 경우에도 0으로 끝낸다. (알림 때문에 Claude 작업을 막지 않는다)
#
# 환경 변수 (각자 ~/.claude/settings.json 또는 프로젝트 .claude/settings.json의 env에 둔다. 대소문자는 가리지 않는다)
#   WORKFLOW_NOTIFY=off          모든 알림을 끈다
#   WORKFLOW_NOTIFY_EVENTS       켤 이벤트의 쉼표 목록(예: question,permission,error). 비어 있으면 전부
# 시험용 환경 변수 (tools/notify-test/test.sh가 쓴다. 평소에는 두지 않는다)
#   WORKFLOW_NOTIFY_OS           `uname -s` 대신 쓸 값
#   WORKFLOW_NOTIFY_POWERSHELL   powershell.exe 대신 부를 명령
# macOS 기본 bash 3.2·BSD 도구에서도 동작해야 한다.

# 알리지 않고 끝낸다. hook 입력을 다 읽고 끝내야 Claude Code가 긴 입력(응답 전문)을 쓰다 EPIPE를 만나지 않는다.
skip() {
  cat >/dev/null 2>&1
  exit 0
}

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

ev=${1:-}
case "$ev" in
  question|permission|error|done) ;;
  *) skip ;;
esac

# 값싼 확인부터 한다. (Git Bash에서는 외부 명령 하나가 수십 ms, powershell.exe는 수백 ms)
[ -n "${WORKFLOW_NOTIFY:-}" ] && [ "$(lower "$WORKFLOW_NOTIFY")" = off ] && skip

# 알림을 따로 두지 않는 실행은 powershell을 띄우기 전에 끝낸다: `claude -p`·SDK(sdk*), 자체 알림이 있는
# VS Code 확장·데스크톱 앱, GitHub Action. CLAUDE_CODE_ENTRYPOINT는 공식 문서에 없는 값이라 알려진 값만 건너뛰고,
# 모르는 값·값 없음은 알린다. (값이 바뀌어도 알림이 조용히 멈추지 않게. notify.ps1과 같은 목록)
case "${CLAUDE_CODE_ENTRYPOINT:-}" in
  sdk*|*vscode*|*desktop*|*github-action*) skip ;;
esac

# 켤 이벤트 목록: 공백을 지우고 앞뒤에 쉼표를 붙여 `,<이벤트>,`가 있는지 본다. 비어 있으면 전부
events=${WORKFLOW_NOTIFY_EVENTS:-}
events=${events//[[:space:]]/}
if [ -n "$events" ]; then
  case ",$(lower "$events")," in
    *",$ev,"*) ;;
    *) skip ;;
  esac
fi

os=${WORKFLOW_NOTIFY_OS:-$(uname -s 2>/dev/null)}
case "$os" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) skip ;;
esac

ps=${WORKFLOW_NOTIFY_POWERSHELL:-powershell.exe}
command -v "$ps" >/dev/null 2>&1 || skip

# hooks.json은 `${CLAUDE_PLUGIN_ROOT}/hooks/notify.sh`(보통 Windows 경로)로 부른다. Windows 경로면 그대로 넘긴다.
dir=${0%/*}
[ "$dir" = "$0" ] && dir=.
script="$dir/notify.ps1"
case "$script" in
  [A-Za-z]:*) ;;
  *) command -v cygpath >/dev/null 2>&1 && script=$(cygpath -w "$script" 2>/dev/null || printf '%s' "$script") ;;
esac

"$ps" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$script" "$ev" >/dev/null 2>&1
exit 0
