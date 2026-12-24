#!/usr/bin/env bash
# plugins/workflow/scripts/plan-progress.sh를 시험한다.
# 사용: bash tools/plan-progress-test/test.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
pp="$root/plugins/workflow/scripts/plan-progress.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/pp-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
has()   { grep -qF -- "$2" "$1" && ok "$3" || bad "$3 — 없음: $2"; }
lacks() { grep -qF -- "$2" "$1" && bad "$3 — 남아 있음: $2" || ok "$3"; }

# 작업계획서: Phase 제목 네 가지 (상태 꼬리 있음 / 이름에 " — "가 있고 꼬리 없음 / " — " 없음 / 이름에 " — "가 있고 꼬리도 있음)
plan() {
  cat <<'EOF'
# 시험 계획서

| 항목 | 내용 |
|------|------|
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/7) |
| 최종 갱신 | 2026-12-01 10:00:00 |

## 진행률

`[□□□□□□□□□□] 0%`

## 5. 작업 항목

### Phase 1. 서버 — 대기 (0%)
- [V] 1.1 하나
- [ ] 1.2 둘

### Phase 2. 수정 — 로그인 화면
- [x] 2.1 셋

### Phase 3. 정리
- [ ] 3.1 넷

### Phase 4. 화면 — 목록 — 진행 (0%)
- [V] 4.1 다섯

## 6. 완료 기준 (Definition of Done)
- [ ] DoD-1 기준 하나
- [ ] DoD-2 기준 둘

## 8. 작업 이력
EOF
}

f="$tmp/plan.md"
plan > "$f"
before=$(cat "$f")
out=$(bash "$pp" "$f")
[ "$(cat "$f")" = "$before" ] && ok "--fix 없이는 파일을 고치지 않음" || bad "--fix 없이 파일이 바뀜"
[[ "$out" == *"→ 전체진행률 42% (3/7), 작업상태 진행"* ]] && ok "개수 계산 ([x]를 완료로 셈)" || bad "개수 계산 — $out"

bash "$pp" --fix "$f" > /dev/null
has "$f" "### Phase 1. 서버 — 진행 (50%)" "상태 꼬리가 있는 제목은 꼬리만 바꿈"
has "$f" "### Phase 2. 수정 — 로그인 화면 — 완료 (100%)" "꼬리 없는 제목의 이름(로그인 화면)을 지우지 않고 끝에 붙임"
has "$f" "### Phase 3. 정리 — 대기 (0%)" "\" — \"가 없는 제목에도 상태를 붙임"
has "$f" "### Phase 4. 화면 — 목록 — 완료 (100%)" "이름에 \" — \"가 있어도 마지막 상태 꼬리만 바꿈"
has "$f" "| 작업상태 | 진행 |" "상단 표 작업상태"
has "$f" "| 전체진행률 | 42% (3/7) |" "상단 표 전체진행률"
has "$f" '`[■■■■□□□□□□] 42%`' "진행률 바"
has "$f" "- [V] 2.1 셋" "[x] 표기를 [V]로"
has "$f" "| 최종 갱신 | 2026-12-01 10:00:00 |" "최종 갱신은 고치지 않음"
out=$(bash "$pp" --fix "$f")
[[ "$out" == *"진행 표시 일치"* ]] && ok "두 번째 --fix는 고칠 곳 없음 (제목을 거듭 붙이지 않음)" || bad "두 번째 --fix — $out"

# CRLF 줄 끝을 그대로 둔다
plan | sed 's/$/\r/' > "$tmp/crlf.md"
bash "$pp" --fix "$tmp/crlf.md" > /dev/null
[ "$(grep -c $'\r$' "$tmp/crlf.md")" = "$(wc -l < "$tmp/crlf.md" | tr -d ' ')" ] && ok "CRLF 줄 끝 유지" || bad "CRLF 줄 끝이 바뀜"
# Git Bash의 grep은 출력에서 줄 끝 CR을 지운다. -U(바이너리)로 그대로 내어 od로 바이트를 본다
grep -U -F "### Phase 2. 수정 — 로그인 화면 — 완료 (100%)" "$tmp/crlf.md" | od -An -c | grep -q '\\r' \
  && ok "CRLF 파일에서도 제목 이름 보존, 줄 끝 CRLF" || bad "CRLF 파일의 제목"

# usecase 계획서: UC 제목
cat > "$tmp/uc.md" <<'EOF'
# 시험 usecase

| 항목 | 내용 |
|------|------|
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/3) |

## 진행률

`[□□□□□□□□□□] 0%`

## 3. Usecase

### UC-01. 로그인 — 실패 안내 — 대기 (0%)
| 상태 | 단계 | 액션 | 대상 | 값 / 기대결과 |
|------|------|------|------|---------------|
| [V] | 01-01 | navigate | `/login` | - |
| [X] | 01-02 | click | button "로그인" | - |

### UC-02. 정리
| 상태 | 단계 | 액션 | 대상 | 값 / 기대결과 |
|------|------|------|------|---------------|
| [V] | 02-01 | navigate | `/` | - |

### UC-03. 끝 공백 — 대기 (0%) 
| 상태 | 단계 | 액션 | 대상 | 값 / 기대결과 |
|------|------|------|------|---------------|
| [V] | 03-01 | navigate | `/` | - |

### UC-04. 괄호 붙음 — 대기(0%)
| 상태 | 단계 | 액션 | 대상 | 값 / 기대결과 |
|------|------|------|------|---------------|
| [V] | 04-01 | navigate | `/` | - |

## 4. 실행 결과
EOF
bash "$pp" --fix "$tmp/uc.md" > /dev/null
has "$tmp/uc.md" "### UC-01. 로그인 — 실패 안내 — 진행 (50%)" "UC 제목: 이름의 \" — \"는 두고 꼬리만 바꿈"
has "$tmp/uc.md" "### UC-02. 정리 — 완료 (100%)" "UC 제목: 꼬리 없으면 붙임"
lacks "$tmp/uc.md" "### UC-01. 로그인 — 진행" "UC 제목 이름을 지우지 않음"
has "$tmp/uc.md" "### UC-03. 끝 공백 — 완료 (100%)" "제목 끝 공백이 있어도 꼬리만 바꿈 (꼬리를 두 번 붙이지 않음)"
has "$tmp/uc.md" "### UC-04. 괄호 붙음 — 완료 (100%)" "괄호 앞 공백 없는 꼬리도 상태로 보고 바꿈"

# 이름이 상태 단어(대기·진행·완료)로 시작하는 제목: 이름을 꼬리로 보고 지우지 않는다
cat > "$tmp/word.md" <<'EOF'
# 시험 계획서

| 항목 | 내용 |
|------|------|
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/3) |

## 진행률

`[□□□□□□□□□□] 0%`

## 5. 작업 항목

### Phase 1. 통계 — 완료율 계산 (100%)
- [V] 1.1 하나

### Phase 2. 화면 — 진행률 표시 — 대기 (0%)
- [V] 2.1 둘

### Phase 3. 마감 — 진행 중 (0%)
- [V] 3.1 셋

### Phase 4. 검토 — 진행중 (50%)
- [V] 4.1 넷

## 6. 완료 기준 (Definition of Done)

## 8. 작업 이력
EOF
bash "$pp" --fix "$tmp/word.md" > /dev/null
has "$tmp/word.md" "### Phase 1. 통계 — 완료율 계산 (100%) — 완료 (100%)" "상태 단어로 시작하는 이름(완료율 계산)은 지우지 않고 꼬리를 붙임"
has "$tmp/word.md" "### Phase 2. 화면 — 진행률 표시 — 완료 (100%)" "이름의 진행률 표시는 두고 꼬리만 바꿈"
has "$tmp/word.md" "### Phase 3. 마감 — 완료 (100%)" "설명이 붙은 꼬리(진행 중 (0%))는 꼬리로 보고 바꿈"
has "$tmp/word.md" "### Phase 4. 검토 — 완료 (100%)" "손으로 쓴 꼬리(진행중 (50%))는 꼬리로 보고 바꿈"

# --rules: <!-- 규칙 블록 --> 줄을 템플릿의 첫 `>` 묶음으로 바꾼다 (작업계획서는 plan-template, 로드맵 README는 roadmap-template)
tpldir="$root/plugins/workflow/templates"
rules_of() { awk '/^>/ { print; b = 1; next } b { exit }' "$1" | tr -d '\r'; }
plan_rules=$(rules_of "$tpldir/plan-template.md")
road_rules=$(rules_of "$tpldir/roadmap-template.md")
[ -n "$plan_rules" ] && [ -n "$road_rules" ] && ok "템플릿에서 규칙 블록을 읽음" || bad "템플릿 규칙 블록 없음"

plan | awk '{ print } /^`\[/ { print ""; print "<!-- 규칙 블록 -->" }' > "$tmp/rules.md"
out=$(bash "$pp" --rules "$tmp/rules.md")
[[ "$out" == "규칙 블록 넣음 ("*"줄)"* ]] && ok "--rules: 넣은 줄 수 출력" || bad "--rules 출력 — $out"
[[ "$out" == *"진행 표시 불일치"* ]] && ok "--rules: 넣은 뒤 진행 표시도 확인" || bad "--rules 뒤 확인 없음 — $out"
lacks "$tmp/rules.md" "<!-- 규칙 블록 -->" "--rules: 표시 줄이 남지 않음"
[ "$(rules_of "$tmp/rules.md")" = "$plan_rules" ] && ok "--rules: 작업계획서에 plan-template 블록이 그대로 들어감" || bad "--rules: 작업계획서 블록이 템플릿과 다름"
cp "$tmp/rules.md" "$tmp/rules2.md"
bash "$pp" --rules "$tmp/rules2.md" > /dev/null
cmp -s "$tmp/rules.md" "$tmp/rules2.md" && ok "--rules: 표시 줄이 없으면 고치지 않음" || bad "--rules: 표시 줄 없이 파일이 바뀜"

plan | awk '{ print } /^`\[/ { print ""; print "<!-- 규칙 블록 -->" }' | sed 's/$/\r/' > "$tmp/rules_crlf.md"
bash "$pp" --rules "$tmp/rules_crlf.md" > /dev/null
[ "$(grep -c $'\r$' "$tmp/rules_crlf.md")" = "$(wc -l < "$tmp/rules_crlf.md" | tr -d ' ')" ] && ok "--rules: CRLF 파일은 넣은 줄도 CRLF" || bad "--rules: CRLF 파일에 LF 줄이 섞임"

printf '# 로드맵\n\n| 항목 | 내용 |\n|------|------|\n| 작업상태 | 대기 |\n\n<!-- 규칙 블록 -->\n\n## 1. 요구사항\n\n## 2. 업무 목록\n| # | 업무 |\n' > "$tmp/README.md"
out=$(bash "$pp" --rules "$tmp/README.md"); rc=$?
[ "$rc" = 0 ] && [[ "$out" == "규칙 블록 넣음 ("*"줄)" ]] && ok "--rules: 로드맵 README는 넣은 결과만 출력 (종료 0)" || bad "--rules 로드맵 출력·종료 코드 — $rc $out"
[ "$(rules_of "$tmp/README.md")" = "$road_rules" ] && ok "--rules: 로드맵 README에 roadmap-template 블록이 그대로 들어감" || bad "--rules: 로드맵 블록이 템플릿과 다름"

# 실제 로드맵 템플릿(`## 5. 작업 이력`이 있음)도 로드맵으로 본다
cp "$tpldir/roadmap-template.md" "$tmp/road.md"
out=$(bash "$pp" "$tmp/road.md"); rc=$?
[ "$rc" = 0 ] && [[ "$out" == "확인 대상 아님: 로드맵 README"* ]] && ok "로드맵 README를 작업계획서로 보지 않음" || bad "로드맵 판별 — $rc $out"
# 본문·코드 블록에 예로 든 표시 줄은 두고 상단의 것만 바꾼다
printf '# 로드맵\n\n<!-- 규칙 블록 -->\n\n## 1. 요구사항\n<!-- 규칙 블록 -->\n```\n<!-- 규칙 블록 -->\n```\n\n## 2. 업무 목록\n\n## 5. 작업 이력\n' > "$tmp/ex.md"
out=$(bash "$pp" --rules "$tmp/ex.md")
[[ "$out" == "규칙 블록 넣음 ("*"줄)" ]] && ok "--rules: \`## 5.\`가 있는 로드맵도 넣은 결과만 출력" || bad "--rules 로드맵(5절) — $out"
[ "$(grep -c '^<!-- 규칙 블록 -->' "$tmp/ex.md")" = 2 ] && [ "$(rules_of "$tmp/ex.md")" = "$road_rules" ] && ok "--rules: 본문의 예시 줄은 그대로" || bad "--rules: 본문 예시가 바뀜"
cp "$tmp/ex.md" "$tmp/ex2.md"; bash "$pp" --rules "$tmp/ex2.md" > /dev/null; rc=$?
[ "$rc" = 0 ] && cmp -s "$tmp/ex.md" "$tmp/ex2.md" && ok "--rules: 본문 예시만 남았으면 고치지 않음" || bad "--rules: 두 번째 실행이 본문을 바꿈 ($rc)"
# 쓰지 못하면 파일 그대로, 종료 1 (루트는 권한을 무시하므로 건너뜀)
if [ "$(id -u)" = 0 ] || [ "$(uname -s | cut -c1-5)" = MINGW ]; then ok "쓰기 실패 (건너뜀)"
else
  plan > "$tmp/ro.md"; cp "$tmp/ro.md" "$tmp/ro.bak"; chmod 444 "$tmp/ro.md"
  out=$(bash "$pp" --fix "$tmp/ro.md"); rc=$?
  [ "$rc" = 1 ] && cmp -s "$tmp/ro.md" "$tmp/ro.bak" && ok "쓰기 실패: 종료 1, 파일 그대로" || bad "쓰기 실패 — $rc $out"
fi

echo "통과 $pass, 실패 $fail"
[ "$fail" = 0 ]
