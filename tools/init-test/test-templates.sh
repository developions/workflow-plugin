#!/usr/bin/env bash
# workflow-init 템플릿 형식과 복사·비교 판정을 시험한다.
# 사용: bash tools/init-test/test-templates.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
tpl="$root/plugins/workflow/templates/init/rules"
names="common git java mybatis jsp egov3 egov4 react typescript"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/init-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
tv_of() { grep -m1 -o "workflow-init: $2 tv=[0-9]*" "$1" | sed 's/.*tv=//'; }
same() { git diff --no-index --ignore-cr-at-eol --quiet "$1" "$2" 2>/dev/null; }

# 1. 템플릿 형식
for n in $names; do
  f="$tpl/$n.md"
  [ -f "$f" ] || { bad "$n.md 없음"; continue; }
  lines=$(wc -l < "$f" | tr -d ' ')
  [ "$lines" -le 100 ] && ok "$n.md 100줄 이내 ($lines)" || bad "$n.md ${lines}줄"
  if grep -q $'\r' "$f"; then bad "$n.md에 CR이 있음 (LF로 둔다)"; else ok "$n.md LF"; fi
  # 표시 줄 위치: frontmatter가 있으면 닫는 --- 바로 다음, 없으면 첫 줄
  if [ "$(head -1 "$f")" = "---" ]; then
    close=$(awk 'NR>1 && $0=="---"{print NR; exit}' "$f")
    want=$((close + 1))
    grep -q '^paths:' <(sed -n "2,$((close-1))p" "$f") && ok "$n.md frontmatter paths" || bad "$n.md frontmatter에 paths 없음"
    bad_path=$(sed -n "2,$((close-1))p" "$f" | grep -E '^  - ' | grep -vE '^  - "[^"]+"$' || true)
    [ -z "$bad_path" ] && ok "$n.md paths 값이 큰따옴표" || bad "$n.md 따옴표 없는 paths: $bad_path"
  else
    want=1
  fi
  [ "$(sed -n "${want}p" "$f")" = "<!-- workflow-init: $n tv=$(tv_of "$f" "$n") -->" ] && ok "$n.md 표시 줄 위치·형식" || bad "$n.md 표시 줄이 ${want}번째 줄에 없음"
  [ -n "$(tv_of "$f" "$n")" ] && ok "$n.md tv" || bad "$n.md tv 없음"
  grep -q '^출처: ' "$f" && ok "$n.md 출처 줄" || bad "$n.md 출처 줄 없음"
  grep -q '^없앤 규칙: ' "$f" && ok "$n.md 없앤 규칙 줄" || bad "$n.md 없앤 규칙 줄 없음"
  prefix=$(echo "$n" | tr 'a-z' 'A-Z')
  cnt=$(grep -cE '^- \*\*[A-Z0-9]+-[0-9]{3}\*\*' "$f")
  own=$(grep -cE "^- \*\*$prefix-[0-9]{3}\*\*" "$f")
  [ "$cnt" -gt 0 ] && [ "$cnt" = "$own" ] && ok "$n.md 규칙 ${cnt}개, ID 접두어 $prefix" || bad "$n.md 규칙 ID 접두어가 다름 (전체 $cnt, $prefix $own)"
done
dups=$(cat "$tpl"/*.md | grep -oE '^- \*\*[A-Z0-9]+-[0-9]{3}\*\*' | sort | uniq -d)
[ -z "$dups" ] && ok "규칙 ID 중복 없음" || bad "규칙 ID 중복: $dups"
if diff <(grep -oE '^- \*\*EGOV3-[0-9]{3}' "$tpl/egov3.md" | sed 's/EGOV3/X/') \
        <(grep -oE '^- \*\*EGOV4-[0-9]{3}' "$tpl/egov4.md" | sed 's/EGOV4/X/') >/dev/null; then
  ok "egov3·egov4 규칙 번호가 같음"
else
  bad "egov3·egov4 규칙 번호가 다름"
fi
# 규칙 줄에서 상대 버전 실행환경 패키지는 금지 규칙(032)에만 나와야 한다.
leak3=$(grep -E '^- \*\*EGOV3-' "$tpl/egov3.md" | grep -v 'EGOV3-032' | grep 'org\.egovframe\.rte' || true)
leak4=$(grep -E '^- \*\*EGOV4-' "$tpl/egov4.md" | grep -v 'EGOV4-032' | grep 'egovframework\.rte' || true)
[ -z "$leak3$leak4" ] && ok "egov 규칙이 다른 버전 패키지를 쓰지 않음" || bad "다른 버전 패키지가 섞임: $leak3 $leak4"

# 2. 복사·비교 판정 (커맨드 4단계 표)
cd "$tmp" && git init -q . && mkdir -p .claude/rules/workflow
dst=".claude/rules/workflow/java.md"; src="$tpl/java.md"
[ ! -e "$dst" ] && ok "설치 전: 없음 → 복사" || bad "설치 전 파일이 있음"
cp "$src" "$dst"
same "$src" "$dst" && ok "복사 직후: 같음" || bad "복사 직후 다름"
sed 's/$/\r/' "$src" > "$dst"
same "$src" "$dst" && ok "CRLF만 다름: 같음" || bad "CRLF만 다른데 다르다고 판정"
cp "$src" "$dst"; echo "- **JAVA-099** 사람이 더한 줄" >> "$dst"
if ! same "$src" "$dst" && [ "$(tv_of "$dst" java)" = "$(tv_of "$src" java)" ]; then ok "사람이 고침: tv 같고 내용 다름"; else bad "사람이 고친 것을 못 가림"; fi
cur=$(tv_of "$src" java)
sed "s/workflow-init: java tv=$cur/workflow-init: java tv=0/" "$src" > "$dst"
[ "$(tv_of "$dst" java)" -lt "$cur" ] && ! same "$src" "$dst" && ok "플러그인이 고침: 설치 tv < 템플릿 tv" || bad "tv 낮음 판정 실패"
sed "s/workflow-init: java tv=$cur/workflow-init: java tv=99/" "$src" > "$dst"
[ "$(tv_of "$dst" java)" -gt "$cur" ] && ok "더 새 플러그인: 설치 tv > 템플릿 tv" || bad "tv 높음 판정 실패"
printf '# 사람이 만든 규칙\n' > "$dst"
[ -z "$(tv_of "$dst" java)" ] && ok "표시 줄 없음: 사람이 만든 파일" || bad "표시 줄 없음 판정 실패"
# 규칙 수 세기 명령이 템플릿과 설치본에서 같은 값을 내는지
cp "$src" "$dst"
[ "$(grep -cE '^- \*\*[A-Z0-9]+-[0-9]{3}\*\*' "$src")" = "$(grep -cE '^- \*\*[A-Z0-9]+-[0-9]{3}\*\*' "$dst")" ] && ok "규칙 수 세기" || bad "규칙 수가 다름"

echo "통과 $pass, 실패 $fail"
[ $fail -eq 0 ]
