#!/usr/bin/env bash
# plan-progress.sh — 작업계획서 / usecase 계획서의 진행 표시가 체크 표기와 맞는지 확인한다.
#
# 사용: bash plan-progress.sh [--fix] [--rules] <작업계획서 또는 usecase 계획서 경로 | --rules면 로드맵 README도>
#
# - 체크 표기를 세어 맞는 값을 계산하고, 문서에 적힌 값과 비교한다.
#   작업계획서: `5. 작업 항목`·`6. 완료 기준`의 `- [ ]`·`- [~]`·`- [V]` 줄 (취소선 줄은 체크박스가 없어 빠진다)
#     편집기·GitHub에서 체크하면 생기는 `[x]`·`[X]`·`[v]`도 완료로 세고, 그 줄을 `[V]`로 고치라고 출력한다.
#     (빼고 세면 분모가 줄어 틀린 진행률을 맞는 값처럼 내기 때문이다. usecase 계획서의 `[X]`는 실패라 해당 없다)
#   usecase 계획서: `3. Usecase` 표의 첫 칸 `[ ]`·`[~]`·`[V]`·`[X]`
# - 비교하는 곳: 상단 표 `작업상태`·`전체진행률`, `진행률` 섹션의 진행률 바, Phase / UC 제목의 `— 상태 (P%)`
#   작업상태는 첫 단어만 비교한다. (`진행 (실패 1건, 미실행 2건)` 같은 사유는 그대로 둔다)
#   상단 표 값은 첫 `## ` 제목 앞의 표에서만 읽는다. 문서에 없는 곳(예전 형식)은 비교하지 않는다.
#   `최종 갱신` 시각은 확인하지 않는다.
# - 기본은 파일을 고치지 않는다.
# - `--fix`: 다른 곳을 맞는 값으로 고친다. (상단 표 전체진행률·작업상태, 진행률 바, Phase / UC 제목, 작업계획서의 `[x]`·`[X]`·`[v]` → `[V]`)
#   체크 표기의 상태(`[ ]`·`[~]`·`[V]`)와 `최종 갱신`은 고치지 않는다. usecase 계획서의 작업상태는 사유와 함께 부른 쪽이 정하므로 고치지 않고 출력만 한다.
#   줄 끝(CRLF/LF)은 그대로 둔다. (Windows Git Bash의 gawk는 텍스트 모드로 읽으면 CR을 지우므로 BINMODE=3으로 읽는다)
# - `--rules`: 확인 전에 `<!-- 규칙 블록 -->` 줄을 템플릿의 규칙 블록으로 바꾸고 `규칙 블록 넣음 (N줄)`을 출력한다.
#   `workflow-plan`(작업계획서)·`workflow-roadmap`(로드맵 README)이 새 문서를 쓴 직후에 부른다. 자세한 것은 아래 `--rules` 주석.
#
# 출력: 맞으면 `진행 표시 일치`, 다르면 `진행 표시 불일치 N곳`과 `적힌 값 → 맞는 값` 목록. (`--fix`면 고친 목록)
# 종료 코드: 0 = 확인함(일치·불일치 모두. 체크 표기를 먼저 고치고 부르므로 불일치는 정상 경로다),
#            1 = 실행 오류(경로 없음, 파일 없음, `--fix`에서 계획서 쓰기 실패). 이때만 커맨드가 직접 센다.

export LC_ALL=C
. "$(dirname "$0")/replace-file.sh" || { echo "실행 오류: replace-file.sh를 읽을 수 없다"; exit 1; }

fix=0
rules=0
file=""
for a in "$@"; do
  case "$a" in
    --fix) fix=1 ;;
    --rules) rules=1 ;;
    *) [ -z "$file" ] && file="$a" ;;
  esac
done
if [ -z "$file" ]; then
  echo "실행 오류: 계획서 경로가 없다. 사용: bash plan-progress.sh [--fix] <작업계획서 또는 usecase 계획서 경로>"
  exit 1
fi
if [ ! -f "$file" ]; then
  echo "실행 오류: 파일이 없다: $file"
  exit 1
fi

# `--rules`: `<!-- 규칙 블록 -->` 줄을 템플릿의 규칙 블록(첫 `>` 줄 묶음)으로 바꾼다.
#   규칙 블록은 템플릿과 글자 하나 다르지 않으므로 모델이 생성하지 않고 이 스크립트가 넣는다. 표시 줄이 없으면 아무것도 하지 않는다.
#   첫 번호 절(`## 1.`) 앞의 첫 표시 줄만 바꾼다. 요구사항 원문이나 코드 블록에 예로 든 같은 줄은 그대로 둔다.
#   템플릿: 로드맵 README(`## 2. 업무 목록`이 있음)는 roadmap-template.md, 그 밖은 plan-template.md.
#   표시 줄이 CRLF면 넣는 줄도 CRLF로 쓴다. 로드맵 README는 진행 표시를 확인하지 않고 넣은 결과만 출력한다.
inserted=0
roadmap=0; grep -q '^## 2\. 업무 목록' "$file" && roadmap=1
if [ "$rules" = 1 ] && grep -q '^<!-- 규칙 블록 -->'$'\r''\?$' "$file"; then
  tpl="$(dirname "$0")/../templates/plan-template.md"
  [ "$roadmap" = 1 ] && tpl="$(dirname "$0")/../templates/roadmap-template.md"
  [ -f "$tpl" ] || { echo "실행 오류: 템플릿이 없다: $tpl"; exit 1; }
  rtmp=$(mktemp) || { echo "실행 오류: 임시 파일을 만들 수 없다"; exit 1; }
  n=$(PR_TPL="$tpl" PR_FILE="$file" PR_OUT="$rtmp" awk -v BINMODE=3 '
    BEGIN {
      inb = 0; nb = 0
      while ((getline l < ENVIRON["PR_TPL"]) > 0) {
        sub(/\r$/, "", l)
        if (l ~ /^>/) { blk[++nb] = l; inb = 1 } else if (inb) break
      }
      out = ENVIRON["PR_OUT"]
      while ((getline l < ENVIRON["PR_FILE"]) > 0) {
        if (l ~ /^[ \t]*```/) fence = !fence
        if (!fence && l ~ /^## [0-9]+\./) body = 1
        if (!done && !body && !fence && l ~ /^<!-- 규칙 블록 -->\r?$/) {
          done = 1
          cr = (l ~ /\r$/) ? "\r" : ""
          for (i = 1; i <= nb; i++) printf "%s%s\n", blk[i], cr > out
        } else printf "%s\n", l > out
      }
      print (done ? nb : "none")
    }')
  if [ "$n" = none ]; then
    rm -f "$rtmp"   # 본문에 예로 든 줄뿐이다
  elif [ "${n:-0}" -gt 0 ] && replace_file "$rtmp" "$file"; then
    rm -f "$rtmp"; echo "규칙 블록 넣음 (${n}줄)"; inserted=1
  else
    rm -f "$rtmp"; echo "실행 오류: 규칙 블록을 넣지 못했다: $file"; exit 1
  fi
fi

if grep -q '^## 3\. Usecase' "$file"; then
  kind=usecase
elif [ "$roadmap" = 1 ]; then
  # 로드맵 README도 `## 5.`(작업 이력)이 있으므로 작업계획서보다 먼저 가린다
  [ "$inserted" = 1 ] || echo "확인 대상 아님: 로드맵 README에는 체크 항목이 없다: $file"
  exit 0
elif grep -q '^## 5\. ' "$file"; then
  kind=plan
else
  [ "$inserted" = 1 ] && exit 0
  echo "확인 대상 아님: 작업계획서(## 5.)나 usecase 계획서(## 3. Usecase) 형식이 아니다: $file"
  exit 0
fi

tmp=""
if [ "$fix" = 1 ]; then
  tmp=$(mktemp) || { echo "실행 오류: 임시 파일을 만들 수 없다"; exit 1; }
fi

# 출력은 변수에 모았다가 파일을 고친 뒤에 낸다. 부른 쪽이 출력을 파이프로 잘라도(`| head` 등) 고친 내용이 남는다.
msgs=$(PP_FILE="$file" PP_OUT="$tmp" awk -v BINMODE=3 -v kind="$kind" -v fix="$fix" '
BEGIN { file = ENVIRON["PP_FILE"]; out = ENVIRON["PP_OUT"]; t = 0; v = 0; p = 0; x = 0; ng = 0; grp = 0; body = 0; nm = 0 }
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function cell(line,   s) { s = line; sub(/^\|[^|]*\|/, "", s); sub(/\|[ \t]*$/, "", s); return trim(s) }
function pct(v, t) { return t > 0 ? int(v * 100 / t) : 0 }
function state(v, p, x, t) {
  if (t > 0 && v == t) return "완료"
  if (v == 0 && p == 0 && x == 0) return "대기"
  return "진행"
}
function bar(pc,   i, n, s) {
  n = int(pc / 10); s = ""
  for (i = 0; i < 10; i++) s = s (i < n ? "■" : "□")
  return s
}
# 마지막 " — " 의 시작 위치 (없으면 0). 바이트 단위(LC_ALL=C)로 센다.
function lastsep(s,   pos, i, sep) {
  sep = " — "; pos = 0
  while ((i = index(substr(s, pos + 1), sep)) > 0) pos += i
  return pos
}
# 표 행의 두 번째 칸을 v로 바꾼다
function setcell(i, v) {
  if (match(L[i], /^\|[^|]*\|/)) L[i] = substr(L[i], 1, RLENGTH) " " v " |"
}
function count(c) {
  t++
  if (c == "V") v++; else if (c == "~") p++; else if (c == "X") x++
  if (grp) {
    gt[grp]++
    if (c == "V") gv[grp]++; else if (c == "~") gp[grp]++; else if (c == "X") gx[grp]++
  }
}

{ cr[NR] = sub(/\r$/, ""); L[NR] = $0 }

/^[ \t]*```/ { fence = !fence; next }
fence { next }

/^## / {
  body = 1; sec = ""; prog = 0; grp = 0
  if (match($0, /^## [0-9]+\./)) sec = substr($0, 4, RLENGTH - 4)
  else if (index($0, "## 진행률") == 1) prog = 1
  next
}

!body && !hs && /^\|[ \t]*작업상태[ \t]*\|/ { hs = NR; w_state = cell($0); next }
!body && !hp && /^\|[ \t]*전체진행률[ \t]*\|/ { hp = NR; w_pct = cell($0); next }
prog && !hb && /^`\[/ { hb = NR; w_bar = trim($0); next }

/^### / && ((kind == "plan" && sec == "5") || (kind == "usecase" && sec == "3")) {
  ng++; gh[ng] = $0; gl[ng] = NR; gt[ng] = 0; gv[ng] = 0; gp[ng] = 0; gx[ng] = 0; grp = ng
  next
}

kind == "plan" && (sec == "5" || sec == "6") && /^[ \t]*[-*+] \[[ ~VvXx]\]([ \t]|$)/ {
  m = $0; sub(/^[ \t]*[-*+] \[/, "", m); c = substr(m, 1, 1)
  if (c == "v" || c == "x" || c == "X") { mk[++nm] = NR ": `[" c "]` → `[V]` (" trim($0) ")"; ml[nm] = NR; c = "V" }
  count(c); next
}

kind == "usecase" && sec == "3" && /^\|[ \t]*\[[ ~VX]\][ \t]*\|/ {
  m = $0; sub(/^\|[ \t]*\[/, "", m); count(substr(m, 1, 1)); next
}

END {
  label = (kind == "plan") ? "작업계획서" : "usecase 계획서"
  if (t == 0) { print "확인 대상 아님: " label "에 체크 항목이 없다: " file; exit 0 }

  P = pct(v, t); S = state(v, p, x, t)
  e_pct = P "% (" v "/" t ")"
  e_bar = "`[" bar(P) "] " P "%`"

  n = 0; keep = 0
  if (hs) {
    ws = w_state; sub(/[ \t(].*$/, "", ws)
    if (ws != S) {
      if (kind == "plan") {
        msg[++n] = "상단 표 작업상태: `" w_state "` → `" S substr(w_state, length(ws) + 1) "`"
        setcell(hs, S substr(w_state, length(ws) + 1))
      } else {
        msg[++n] = "상단 표 작업상태: `" w_state "` → `" S "`" (fix ? " (고치지 않음: 사유와 함께 부른 쪽이 고친다)" : "")
        keep++
      }
    }
  }
  if (hp && w_pct != e_pct) { msg[++n] = "상단 표 전체진행률: `" w_pct "` → `" e_pct "`"; setcell(hp, e_pct) }
  if (hb && w_bar != e_bar) { msg[++n] = "진행률 바: " w_bar " → " e_bar; L[hb] = e_bar }
  for (i = 1; i <= nm; i++) {
    msg[++n] = "체크 표기 줄 " mk[i]
    s = L[ml[i]]; sub(/\[[vxX]\]/, "[V]", s); L[ml[i]] = s
  }
  for (g = 1; g <= ng; g++) {
    if (gt[g] == 0) continue
    # 마지막 " — " 뒤가 상태 꼬리(대기·진행·완료 … (n%))일 때만 그 꼬리를 바꾼다.
    # 꼬리가 없거나 상태 형식이 아니면(이름에 " — "가 든 제목) 이름을 지우지 않고 끝에 붙인다.
    # 제목 끝 공백은 지우고 보고, 괄호 앞 공백이 없는 손 편집(`진행(50%)`)도 꼬리로 본다.
    # 상태 단어(손으로 쓴 `진행중`·`완료됨`·`대기중` 포함) 바로 뒤가 공백이나 `(`일 때만 꼬리다. `완료율 계산 (100%)`처럼 상태 단어로 시작하는 이름은 꼬리가 아니다.
    h = gh[g]; sub(/[ \t\r]+$/, "", h)
    k = lastsep(h); base = h
    if (k && substr(h, k + length(" — ")) ~ /^(대기|진행|완료)(중|됨)?([ \t][^(]*)?\([0-9]+%\)$/) base = substr(h, 1, k - 1)
    sub(/[ \t\r]+$/, "", base)
    eh = base " — " state(gv[g], gp[g], gx[g], gt[g]) " (" pct(gv[g], gt[g]) "%)"
    if (gh[g] != eh) { msg[++n] = "제목: `" gh[g] "` → `" eh "`"; L[gl[g]] = eh }
  }

  r = t - v - p - x
  cnt = "[V] " v " · [~] " p " · [ ] " r
  if (kind == "usecase") cnt = cnt " · [X] " x
  print label " 체크 항목 " t "개 (" cnt ") → 전체진행률 " e_pct ", 작업상태 " S
  if (!hs && !hp && !hb) print "참고: 상단 표 작업상태·전체진행률과 진행률 바를 찾지 못해 제목만 비교했다. (예전 형식)"

  if (n == 0) { print "진행 표시 일치"; exit 0 }
  if (fix) {
    if (n > keep) {
      for (i = 1; i <= NR; i++) printf "%s%s\n", L[i], (cr[i] ? "\r" : "") > out
      close(out)
    }
    print "진행 표시 불일치 " n "곳 — 고쳤다. (`최종 갱신`은 고치지 않았다):"
    for (i = 1; i <= n; i++) print "- " msg[i]
    exit 0
  }
  if (nm) print "진행 표시 불일치 " n "곳 — 아래 `→` 오른쪽 값으로 고친다. (`체크 표기 줄`은 완료로 셌으니 표기만 `[V]`로 바꾸고, 다른 체크 표기는 그대로 둔다):"
  else print "진행 표시 불일치 " n "곳 — 체크 표기는 그대로 두고 아래 `→` 오른쪽 값으로 고친다:"
  for (i = 1; i <= n; i++) print "- " msg[i]
  exit 0
}
' "$file")
st=$?

if [ -n "$tmp" ]; then
  if [ "$st" = 0 ] && [ -s "$tmp" ]; then
    # 쓰기에 실패하면 고쳤다는 출력을 내지 않고 실행 오류로 끝낸다. (커맨드가 직접 센다)
    if ! replace_file "$tmp" "$file"; then
      rm -f "$tmp"
      echo "실행 오류: 계획서를 쓸 수 없다: $file"
      exit 1
    fi
  fi
  rm -f "$tmp"
fi
printf '%s\n' "$msgs"
exit "$st"
