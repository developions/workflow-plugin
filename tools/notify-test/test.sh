#!/usr/bin/env bash
# plugins/workflow/hooks/notify.sh를 가짜 powershell로 시험한다. (토스트를 띄우지 않는다. 세 OS에서 돈다)
# 사용: bash tools/notify-test/test.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
ns="$root/plugins/workflow/hooks/notify.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/notify-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# 가짜 powershell: 인자를 한 줄에 하나씩 args에, stdin을 stdin에 남기고 FAKE_EXIT로 끝낸다.
cat > "$tmp/fakeps" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" > "$tmp/args"
cat > "$tmp/stdin"
exit \${FAKE_EXIT:-0}
EOF
chmod +x "$tmp/fakeps"

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }

input='{"cwd":"/w/프로젝트","message":"한글 메시지 <a> & \"b\""}'

# notify.sh를 실행한다. 첫 인자는 이벤트(빈 문자열이면 인자 없음), 나머지는 `이름=값` 환경 변수.
# 실행 뒤 $code에 종료 코드, 가짜가 불렸으면 $tmp/args가 생긴다.
run() {
  local ev=$1; shift
  rm -f "$tmp/args" "$tmp/stdin"
  printf '%s' "$input" | env -u WORKFLOW_NOTIFY -u WORKFLOW_NOTIFY_EVENTS -u CLAUDE_CODE_ENTRYPOINT \
    WORKFLOW_NOTIFY_OS=MINGW64_NT-10.0 WORKFLOW_NOTIFY_POWERSHELL="$tmp/fakeps" "$@" bash "$ns" ${ev:+"$ev"}
  code=$?
}

# 종료 코드가 0이고 가짜 powershell이 불렸는지(예/아니오)가 기대와 같은지 본다.
expect_call() {
  local want=$1 got=아니오
  [ -f "$tmp/args" ] && got=예
  [ "$code" = 0 ] && [ "$got" = "$want" ] && ok "$2" || bad "$2 — 종료 코드 $code, 불림 $got"
}
called()    { expect_call 예 "$1"; }
notcalled() { expect_call 아니오 "$1"; }

# 1. 지원하지 않는 OS는 부르지 않음
run question WORKFLOW_NOTIFY_OS=Darwin;  notcalled 'macOS(Darwin)는 부르지 않음'
run question WORKFLOW_NOTIFY_OS=Linux;   notcalled 'Linux·WSL은 부르지 않음'

# 2. Windows(Git Bash·MSYS·Cygwin)는 부르고, 인자·stdin을 그대로 넘김
run question
called 'MINGW64는 부름'
if [ -f "$tmp/args" ]; then
  a=$(tr '\n' ' ' < "$tmp/args")
  case "$a" in
    "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "*"notify.ps1 question ") ok '인자: -File <notify.ps1> question' ;;
    *) bad "인자 — $a" ;;
  esac
  [ "$(cat "$tmp/stdin")" = "$input" ] && ok '한글 stdin을 그대로 넘김' || bad "stdin — $(cat "$tmp/stdin")"
fi
run done WORKFLOW_NOTIFY_OS=MSYS_NT-10.0;    called 'MSYS는 부름'
run done WORKFLOW_NOTIFY_OS=CYGWIN_NT-10.0;  called 'Cygwin은 부름'

# 3. 끄기 설정
run question WORKFLOW_NOTIFY=off;  notcalled 'WORKFLOW_NOTIFY=off는 부르지 않음'
run question WORKFLOW_NOTIFY=on;   called 'WORKFLOW_NOTIFY=on은 부름'
run permission WORKFLOW_NOTIFY_EVENTS=question,done;  notcalled 'EVENTS에 없는 이벤트는 부르지 않음'
run done WORKFLOW_NOTIFY_EVENTS=question,done;        called 'EVENTS에 있는 이벤트는 부름'
run done "WORKFLOW_NOTIFY_EVENTS= question , done ";  called 'EVENTS의 앞뒤 공백 무시'
run error WORKFLOW_NOTIFY_EVENTS=errors;              notcalled 'EVENTS는 이름이 정확히 같아야 함'
run done WORKFLOW_NOTIFY_EVENTS=;                     called 'EVENTS 빈 값은 전부'

# 비대화형 실행은 powershell을 띄우기 전에 끝냄
run done CLAUDE_CODE_ENTRYPOINT=sdk-cli;  notcalled '비대화형(CLAUDE_CODE_ENTRYPOINT=sdk-cli)은 부르지 않음'
run done CLAUDE_CODE_ENTRYPOINT=cli;      called '대화형(CLAUDE_CODE_ENTRYPOINT=cli)은 부름'

# 4. 이벤트 인자
run foo;  notcalled '모르는 이벤트는 부르지 않음'
run '';   notcalled '이벤트 인자 없음은 부르지 않음'

# 5. powershell 실패·없음에도 0
run done FAKE_EXIT=3;  called 'powershell이 3으로 끝나도 0'
run done WORKFLOW_NOTIFY_POWERSHELL="$tmp/none";  notcalled 'powershell 명령이 없으면 0'

echo "통과 $pass, 실패 $fail"
[ "$fail" = 0 ]
