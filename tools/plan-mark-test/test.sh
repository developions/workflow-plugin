#!/usr/bin/env bash
# plugins/workflow/scripts/plan-mark.sh를 시험한다.
# 사용: bash tools/plan-mark-test/test.sh
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
pm="$root/plugins/workflow/scripts/plan-mark.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/pm-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
has()   { grep -qF -- "$2" "$1" && ok "$3" || bad "$3 — 없음: $2"; }
lacks() { grep -qF -- "$2" "$1" && bad "$3 — 남아 있음: $2" || ok "$3"; }
T='2026-12-02 12:00:00'

plan() {
  cat <<'EOF'
# 시험 계획서

| 항목 | 내용 |
|------|------|
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/5) |
| 최종 갱신 | 2026-12-01 10:00:00 |

## 진행률

`[□□□□□□□□□□] 0%`

> - 표기: `[ ]` 작업항목(대기) · `[~]` 진행중 · `[V]` 작업완료
> - [ ] 1.1 규칙 블록 안의 예시는 대상이 아니다

## 5. 작업 항목

### Phase 1. 서버 — 대기 (0%)
- [ ] 1.1 하나
- [ ] 1.2 둘
- ~~1.3 셋~~ (취소: do, 사유)

### Phase 2. 화면 — 대기 (0%)
- [ ] 2.1 넷 (병렬 A)
  - 파일: `a.js`
- [ ] 2.2 다섯 (병렬 A)
  - 파일: `b.js`

```
- [ ] 9.9 코드 블록 안은 대상이 아니다
```

## 6. 완료 기준 (Definition of Done)
- [ ] DoD-1 기준 하나 (확인: 테스트 1.1)

## 7. 리스크 및 고려사항
- 없음

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-01 10:00:00 | 계획 | 작업계획서 생성 |

## 9. 리뷰 결과
EOF
}

f="$tmp/plan.md"
plan > "$f"

# 착수: [~], 최종 갱신, Phase 제목·작업상태 (이력 없음)
out=$(bash "$pm" "$f" --start 1.1 --time "$T"); st=$?
[ $st = 0 ] && ok "착수 종료 코드 0" || bad "착수 종료 코드 $st — $out"
[[ "$out" == "시각 $T"* ]] && ok "첫 줄에 시각" || bad "첫 줄 — $out"
has "$f" "- [~] 1.1 하나" "착수: [ ] → [~]"
has "$f" "| 최종 갱신 | $T |" "착수: 최종 갱신"
has "$f" "### Phase 1. 서버 — 진행 (0%)" "착수: Phase 제목 진행"
has "$f" "| 작업상태 | 진행 |" "착수: 작업상태 진행"
has "$f" "> - [ ] 1.1 규칙 블록 안의 예시는 대상이 아니다" "규칙 블록 줄은 그대로"
[ "$(grep -c '| 계획 |' "$f")" = 1 ] && [ "$(grep -c '^| 2026' "$f")" = 1 ] && ok "착수만으로는 이력 행을 붙이지 않음" || bad "착수에 이력 행이 붙음"

# 완료 + 이력 + 다음 항목 착수를 한 번에
T2='2026-12-02 12:05:00'
out=$(bash "$pm" "$f" --done 1.1 --log 항목 '1.1 완료 — `a|b` 처리와 이미 \| 된 값' --start 1.2 --time "$T2")
has "$f" "- [V] 1.1 하나" "완료: [~] → [V]"
has "$f" "- [~] 1.2 둘" "같은 호출로 다음 항목 착수"
has "$f" "| $T2 | 항목 | 1.1 완료 — \`a\\|b\` 처리와 이미 \\| 된 값 |" "이력 행: | 를 \\| 로, 이미 \\| 는 그대로"
has "$f" "| 전체진행률 | 20% (1/5) |" "전체진행률 (취소선·코드 블록 제외)"
has "$f" '`[■■□□□□□□□□] 20%`' "진행률 바"
has "$f" "| 최종 갱신 | $T2 |" "완료: 최종 갱신"
[[ "$out" == *"1.1: [~] → [V]"* ]] && [[ "$out" == *"전체진행률 20% (1/5)"* ]] && ok "출력에 바꾼 것과 진행 표시 결과" || bad "출력 — $out"
# 이력 행 위치: 표의 마지막 행 다음, `## 9.` 앞
awk '/^\| 2026-12-01 10:00:00 \| 계획/{a=NR} /^\| 2026-12-02 12:05:00 \| 항목/{b=NR} /^## 9\./{c=NR} END{exit !(a<b && b<c && b==a+1)}' "$f" && ok "이력 행을 표 끝에 붙임" || bad "이력 행 위치"

# 이력 여러 행을 준 순서대로, Phase 완료
bash "$pm" "$f" --done 1.2 --log 항목 '1.2 완료 — 둘' --log Phase 'Phase 1 완료 (2/2)' --time "$T2" > /dev/null
awk '/\| 항목 \| 1\.2 완료/{a=NR} /\| Phase \| Phase 1 완료/{b=NR} END{exit !(a && b==a+1)}' "$f" && ok "이력 여러 행을 준 순서대로" || bad "이력 여러 행 순서"
has "$f" "### Phase 1. 서버 — 완료 (100%)" "Phase 완료 제목"

# 병렬 그룹: 쉼표로 여러 ID
bash "$pm" "$f" --start 2.1,2.2 --time "$T2" > /dev/null
has "$f" "- [~] 2.1 넷 (병렬 A)" "쉼표 ID 1"
has "$f" "- [~] 2.2 다섯 (병렬 A)" "쉼표 ID 2"

# 완료 기준
bash "$pm" "$f" --done DoD-1 --log 항목 'DoD-1 확인 — npm test 통과' --time "$T2" > /dev/null
has "$f" "- [V] DoD-1 기준 하나" "완료 기준 [V]"

# 이력만: 체크·최종 갱신·진행 표시는 그대로
cp "$f" "$tmp/before.md"
out=$(bash "$pm" "$f" --log 'do 종료' '완료 3건 / 미커밋: 없음' --time '2026-12-02 13:00:00')
has "$f" "| 2026-12-02 13:00:00 | do 종료 | 완료 3건 / 미커밋: 없음 |" "이력만 붙임"
has "$f" "| 최종 갱신 | $T2 |" "이력만이면 최종 갱신 그대로"
[[ "$out" != *"전체진행률"* ]] && ok "이력만이면 진행 표시 확인을 하지 않음" || bad "이력만인데 진행 표시 — $out"

# 오류: 파일을 고치지 않는다
cp "$f" "$tmp/before.md"
out=$(bash "$pm" "$f" --done 1.1,7.7 --log 항목 'x'); st=$?
[ $st = 1 ] && ok "없는 ID는 종료 코드 1" || bad "없는 ID 종료 코드 $st"
[[ "$out" == *"7.7"* ]] && ok "없는 ID를 출력" || bad "없는 ID 출력 — $out"
cmp -s "$f" "$tmp/before.md" && ok "오류면 파일 그대로 (앞의 맞는 ID도 바꾸지 않음)" || bad "오류인데 파일이 바뀜"
out=$(bash "$pm" "$f" --done 9.9); st=$?
[ $st = 1 ] && ok "코드 블록 안 항목은 찾지 않음" || bad "코드 블록 안 항목 — $out"
out=$(bash "$pm" "$f"); st=$?
[ $st = 1 ] && ok "바꿀 것이 없으면 오류" || bad "바꿀 것 없음 — $st"
out=$(bash "$pm" "$f" --log 항목); st=$?
[ $st = 1 ] && ok "--log 인자 부족은 오류" || bad "--log 인자 부족 — $st"
printf '# x\n\n## 5. 작업 항목\n- [ ] 1.1 a\n- [ ] 1.1 b\n' > "$tmp/dup.md"
out=$(bash "$pm" "$tmp/dup.md" --done 1.1); st=$?
[ $st = 1 ] && [[ "$out" == *"2줄"* ]] && ok "같은 ID 두 줄은 오류" || bad "같은 ID 두 줄 — $out"
out=$(bash "$pm" "$tmp/dup.md" --log 항목 x); st=$?
[ $st = 1 ] && [[ "$out" == *"작업 이력"* ]] && ok "이력 표가 없으면 오류" || bad "이력 표 없음 — $out"

# 같은 상태로 바꾸면 그대로라고 알림
out=$(bash "$pm" "$f" --done 1.1 --time "$T2")
[[ "$out" == *"1.1: [V] (그대로)"* ]] && ok "같은 상태는 (그대로)" || bad "같은 상태 — $out"

# CRLF: 줄 끝 유지, 붙인 행도 CRLF
plan | sed 's/$/\r/' > "$tmp/crlf.md"
bash "$pm" "$tmp/crlf.md" --done 1.1 --log 항목 '1.1 완료 — crlf' --time "$T2" > /dev/null
[ "$(grep -c $'\r$' "$tmp/crlf.md")" = "$(wc -l < "$tmp/crlf.md" | tr -d ' ')" ] && ok "CRLF 줄 끝 유지 (붙인 행 포함)" || bad "CRLF 줄 끝이 바뀜"
grep -U -F "| $T2 | 항목 | 1.1 완료 — crlf |" "$tmp/crlf.md" | od -An -c | grep -q '\\r' && ok "CRLF 파일의 이력 행" || bad "CRLF 파일의 이력 행"

# 진행 표시 맞추기가 실패하면 체크·이력도 남기지 않는다 (부른 쪽이 Edit로 다시 해도 이력이 겹치지 않게)
mkdir "$tmp/s"; cp "$root/plugins/workflow/scripts/plan-mark.sh" "$root/plugins/workflow/scripts/replace-file.sh" "$tmp/s/"
printf '#!/usr/bin/env bash\necho "실행 오류: 임시 파일을 만들 수 없다"; exit 1\n' > "$tmp/s/plan-progress.sh"
plan > "$f"; cp "$f" "$tmp/before.md"
out=$(bash "$tmp/s/plan-mark.sh" "$f" --done 1.1 --log 항목 x); st=$?
[ $st = 1 ] && cmp -s "$f" "$tmp/before.md" && ok "진행 표시 실패면 파일 그대로" || bad "진행 표시 실패인데 바뀜 ($st)"
[[ "$out" == *"실행 오류"*"고치지 않았다"* && "$out" != *"→"* ]] && ok "진행 표시 실패: 바꿨다고 출력하지 않음" || bad "진행 표시 실패 출력 — $out"

# 예전 이력 표(구분 열 없음)·모르는 열·내용 열 없음
old() { printf '# x\n\n## 5. 작업 항목\n- [ ] 1.1 a\n\n## 8. 작업 이력\n%s\n' "$1"; }
old $'| 일시 | 내용 |\n|---|---|\n| 2026 | 계획 |' > "$tmp/old.md"
bash "$pm" "$tmp/old.md" --log 항목 '1.1 완료 a|b' --time "$T" > /dev/null
has "$tmp/old.md" "| $T | 항목: 1.1 완료 a\\|b |" "2열 이력 표: 2열 행으로 붙임"
old $'| 일시 | 구분 | 내용 | 담당 |\n|---|---|---|---|' > "$tmp/old.md"
bash "$pm" "$tmp/old.md" --log 항목 y --time "$T" > /dev/null
has "$tmp/old.md" "| $T | 항목 | y | - |" "모르는 열은 -"
old $'| 날짜 | 메모 |\n|---|---|' > "$tmp/old.md"; cp "$tmp/old.md" "$tmp/before.md"
out=$(bash "$pm" "$tmp/old.md" --log 항목 y); st=$?
[ $st = 1 ] && cmp -s "$tmp/old.md" "$tmp/before.md" && ok "내용 열이 없으면 오류, 파일 그대로" || bad "내용 열 없음 — $st $out"

# 바꿔 쓰기: 권한 유지, 심볼릭 링크는 링크로 두고 대상을 고침, 임시 파일을 남기지 않음 (Windows는 권한·링크가 달라 건너뜀)
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) ok "권한·링크 (건너뜀: Windows)" ;;
  *) mkdir "$tmp/d"; plan > "$tmp/d/real.md"; chmod 640 "$tmp/d/real.md"; ln -s d/real.md "$tmp/link.md"
     bash "$pm" "$tmp/link.md" --done 1.1 > /dev/null
     [ -L "$tmp/link.md" ] && grep -qF -- "- [V] 1.1 하나" "$tmp/d/real.md" && ok "링크가 가리키는 파일을 고침" || bad "링크 처리"
     case "$(ls -l "$tmp/d/real.md")" in -rw-r-----*) ok "권한 유지" ;; *) bad "권한 $(ls -l "$tmp/d/real.md")" ;; esac
     [ "$(ls "$tmp/d" | wc -l | tr -d ' ')" = 1 ] && ok "임시 파일을 남기지 않음" || bad "임시 파일이 남음: $(ls "$tmp/d")" ;;
esac

# 시각을 주지 않으면 지금 시각
plan > "$f"
out=$(bash "$pm" "$f" --start 1.1)
[[ "$out" =~ ^시각\ [0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2} ]] && ok "기본 시각 형식" || bad "기본 시각 — $out"

echo
echo "결과: 통과 $pass, 실패 $fail"
[ "$fail" = 0 ]
