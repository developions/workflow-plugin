#!/usr/bin/env bash
# plan-mark.sh — 작업계획서의 체크 표기 바꾸기와 `8. 작업 이력` 행 추가를 한 번에 한다.
#
# 사용: bash plan-mark.sh <작업계획서 경로> [--start <ID,...>] [--done <ID,...>] [--reset <ID,...>]
#                         [--log <구분> <내용>]... [--time 'YYYY-MM-DD HH:MM:SS']
#
# - `--start` `[ ]`→`[~]`, `--done` →`[V]`, `--reset` →`[ ]`. ID는 `1.1`, `DoD-2`처럼 체크박스 바로 뒤의 첫 낱말이다.
#   `5. 작업 항목`·`6. 완료 기준`의 체크박스 줄에서만 찾는다. (취소선 줄은 체크박스가 없어 대상이 아니다)
#   같은 옵션을 여러 번 주거나 `,`로 여러 ID를 줄 수 있다.
# - `--log <구분> <내용>`: `8. 작업 이력` 표 끝에 `| <시각> | <구분> | <내용> |` 행을 준 순서대로 붙인다.
#   내용의 `|`는 `\|`로 바꾼다. (이미 `\|`면 그대로) 줄바꿈·탭은 공백으로 바꾼다.
# - 체크 표기를 바꾸면 상단 표 `최종 갱신`을 같은 시각으로 고치고, 이어서 같은 폴더의 `plan-progress.sh --fix`로
#   작업상태·전체진행률·진행률 바·Phase 제목을 맞춘다. (이력만 붙일 때는 둘 다 하지 않는다)
# - 시각은 `--time`이 없으면 지금 시각(`date '+%Y-%m-%d %H:%M:%S'`)이다. 첫 줄에 `시각 <값>`으로 출력한다.
#   부른 쪽은 이 값을 같은 때 받은 답의 `2. 결정 사항` 행 일시로 다시 써도 된다.
# - 하나라도 틀리면(ID 없음, 같은 ID가 두 줄, 이력 표 없음, 인자 오류) 파일을 고치지 않고 `실행 오류: …`를 출력하고 1로 끝낸다.
#   이때 부른 쪽은 Edit 도구로 직접 고친다.
# - 줄 끝(CRLF/LF)은 그대로 두고, 붙이는 행은 이력 표 마지막 행의 줄 끝을 따른다.
#
# 출력 예:
#   시각 2026-12-02 11:18:00
#   1.1: [~] → [V]
#   이력 추가: 항목 — 1.1 완료 — 로그인 폼 추가
#   최종 갱신: 2026-12-02 11:17:22 → 2026-12-02 11:18:00
#   작업계획서 체크 항목 11개 (...) → 전체진행률 9% (1/11), 작업상태 진행    ← plan-progress.sh 출력
# 종료 코드: 0 = 고침(또는 고칠 것 없음), 1 = 실행 오류(파일은 그대로)

export LC_ALL=C

err() { echo "실행 오류: $*"; exit 1; }

file=""; now=""; sets=""; logs=""
nl=$'\n'
while [ $# -gt 0 ]; do
  case "$1" in
    --start|--done|--reset)
      [ $# -ge 2 ] || err "$1 뒤에 ID가 없다"
      case "$1" in --start) s="~" ;; --done) s="V" ;; *) s=" " ;; esac
      IFS=',' read -r -a ids <<< "$2"
      for id in "${ids[@]}"; do
        id="${id#"${id%%[![:space:]]*}"}"; id="${id%"${id##*[![:space:]]}"}"
        [ -n "$id" ] && sets+="$id"$'\t'"$s$nl"
      done
      shift 2 ;;
    --log)
      [ $# -ge 3 ] || err "--log 뒤에 <구분> <내용> 두 값이 필요하다"
      k=$2; c=$3
      k=${k//$'\r'/}; k=${k//$'\n'/ }; k=${k//$'\t'/ }
      c=${c//$'\r'/}; c=${c//$'\n'/ }; c=${c//$'\t'/ }
      [ -n "$k" ] && [ -n "$c" ] || err "--log의 구분·내용이 비어 있다"
      logs+="$k"$'\t'"$c$nl"
      shift 3 ;;
    --time)
      [ $# -ge 2 ] || err "--time 뒤에 시각이 없다"
      now=$2; shift 2 ;;
    -*) err "모르는 옵션: $1" ;;
    *) [ -z "$file" ] && file="$1" || err "인자가 너무 많다: $1"; shift ;;
  esac
done

[ -n "$file" ] || err "계획서 경로가 없다. 사용: bash plan-mark.sh <작업계획서> [--start|--done|--reset <ID,...>] [--log <구분> <내용>]..."
[ -f "$file" ] || err "파일이 없다: $file"
[ -n "$sets$logs" ] || err "바꿀 것이 없다 (--start/--done/--reset/--log 중 하나 이상)"
grep -q '^## 5\. ' "$file" || err "작업계획서(## 5.) 형식이 아니다: $file"
if [ -z "$now" ]; then now=$(date '+%Y-%m-%d %H:%M:%S'); fi

tmp=$(mktemp) || err "임시 파일을 만들 수 없다"
setf=$(mktemp) || { rm -f "$tmp"; err "임시 파일을 만들 수 없다"; }
logf=$(mktemp) || { rm -f "$tmp" "$setf"; err "임시 파일을 만들 수 없다"; }
trap 'rm -f "$tmp" "$setf" "$logf"' EXIT
printf '%s' "$sets" > "$setf"
printf '%s' "$logs" > "$logf"

# 값과 경로는 파일·환경 변수로 넘긴다. (awk -v는 `\|`·Windows 경로의 역슬래시를 이스케이프로 풀어 버린다)
msgs=$(PM_SET="$setf" PM_LOG="$logf" PM_OUT="$tmp" awk -v BINMODE=3 -v now="$now" '
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function esc(s) { gsub(/\\\|/, "\001", s); gsub(/\|/, "\\|", s); gsub(/\001/, "\\|", s); return s }
BEGIN {
  setf = ENVIRON["PM_SET"]; logf = ENVIRON["PM_LOG"]; out = ENVIRON["PM_OUT"]
  ns = 0; nl = 0
  while ((getline line < setf) > 0) { split(line, a, "\t"); ns++; sid[ns] = a[1]; sst[ns] = a[2] }
  close(setf)
  while ((getline line < logf) > 0) { i = index(line, "\t"); nl++; lk[nl] = substr(line, 1, i - 1); lc[nl] = substr(line, i + 1) }
  close(logf)
}
{ cr[NR] = sub(/\r$/, ""); L[NR] = $0 }
/^[ \t]*```/ { fence = !fence; next }
fence { next }
/^## / {
  body = 1; sec = ""
  if (match($0, /^## [0-9]+\./)) sec = substr($0, 4, RLENGTH - 4)
  next
}
!body && !hu && /^\|[ \t]*최종 갱신[ \t]*\|/ { hu = NR; next }
(sec == "5" || sec == "6") && /^[ \t]*[-*+] \[[ ~VvXx]\][ \t]/ {
  m = $0; sub(/^[ \t]*[-*+] \[[ ~VvXx]\][ \t]+/, "", m); sub(/[ \t].*$/, "", m)
  for (i = 1; i <= ns; i++) if (sid[i] == m) { hit[i]++; hl[i] = NR }
  next
}
sec == "8" && /^\|/ { lastrow = NR }
END {
  bad = 0
  for (i = 1; i <= ns; i++) {
    if (!hit[i]) { print "실행 오류: 5. 작업 항목·6. 완료 기준에 체크박스 항목 `" sid[i] "`이 없다"; bad = 1 }
    else if (hit[i] > 1) { print "실행 오류: 체크박스 항목 `" sid[i] "`이 " hit[i] "줄 있다"; bad = 1 }
  }
  if (nl && !lastrow) { print "실행 오류: `## 8. 작업 이력` 표를 찾지 못했다"; bad = 1 }
  if (bad) exit 1

  print "시각 " now
  changed = 0
  for (i = 1; i <= ns; i++) {
    s = L[hl[i]]
    match(s, /\[[ ~VvXx]\]/); old = substr(s, RSTART, 3)
    nw = "[" sst[i] "]"
    if (old == nw) { print sid[i] ": " old " (그대로)"; continue }
    L[hl[i]] = substr(s, 1, RSTART - 1) nw substr(s, RSTART + 3)
    print sid[i] ": " old " → " nw
    changed = 1
  }
  for (i = 1; i <= nl; i++) {
    row = "| " now " | " esc(lk[i]) " | " esc(lc[i]) " |"
    add[lastrow] = add[lastrow] row (cr[lastrow] ? "\r" : "") "\n"
    print "이력 추가: " lk[i] " — " lc[i]
  }
  if (changed && hu) {
    s = L[hu]; w = s; sub(/^\|[^|]*\|[ \t]*/, "", w); sub(/[ \t]*\|[ \t]*$/, "", w)
    if (match(s, /^\|[^|]*\|/)) L[hu] = substr(s, 1, RLENGTH) " " now " |"
    print "최종 갱신: " w " → " now
  }
  if (!changed && !nl) exit 0
  for (i = 1; i <= NR; i++) printf "%s%s\n%s", L[i], (cr[i] ? "\r" : ""), add[i] > out
  close(out)
  if (changed) print "@@PROGRESS@@"
}
' "$file")
st=$?

if [ "$st" != 0 ]; then
  printf '%s\n' "$msgs"
  echo "계획서는 고치지 않았다: $file"
  exit 1
fi
if [ -s "$tmp" ]; then
  cat "$tmp" > "$file" || err "계획서를 쓸 수 없다: $file"
fi

case "$msgs" in
  *@@PROGRESS@@*)
    printf '%s\n' "${msgs%$'\n'@@PROGRESS@@}"
    bash "$(dirname "$0")/plan-progress.sh" --fix "$file"
    exit $? ;;
  *) printf '%s\n' "$msgs" ;;
esac
exit 0
