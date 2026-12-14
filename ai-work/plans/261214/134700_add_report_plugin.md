# report 플러그인 추가 (Claude 세션 기록 기반 일일·주간 업무보고)

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-14 13:47:00 |
| 작업 브랜치 | `feat/report` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 진행 |
| 전체진행률 | 71% (10/14) |
| 최종 갱신 | 2026-12-14 14:18:15 |

## 진행률

`[■■■■■■■□□□] 71%`

> **진행 관리 규칙** — 이 계획서로 작업하는 사람과 AI는 아래를 지킨다.
> - 표기: `[ ]` 작업항목(대기) · `[~]` 진행중 · `[V]` 작업완료
> - 항목에 착수하면 즉시 `[ ]` → `[~]`, 끝나면 즉시 `[~]` → `[V]`로 바꾼다. 여러 항목을 몰아서 한꺼번에 갱신하지 않는다. (예외: 아래 병렬 그룹은 함께 착수할 때 한 번에 `[~]`로 바꾼다. `[V]`는 항목마다 따로 바꾼다. 완료 기준은 한 번의 명령·usecase 실행으로 함께 확인된 것을 한 번에 `[V]`로 바꾼다)
> - 같은 Phase에서 끝에 `(병렬 A)`처럼 같은 표시가 붙은 항목은 서로의 결과를 쓰지 않고, 고칠 파일(항목 아래 `파일:` 줄)이 겹치지 않으며, 복잡도(`복잡도:` 줄)가 `중` 이상이어서 동시에 구현한다. 표시가 없는 항목은 순서대로 한다. 항목을 추가·분할·병합·취소하거나 고칠 파일·복잡도가 바뀌면 표시와 두 줄을 다시 맞추고, 그룹에 항목이 하나만 남거나 복잡도가 `하`가 되면 표시를 뗀다.
> - 항목 상태를 바꿀 때마다 상단 표의 작업상태·전체진행률·최종 갱신, 진행률 바, 해당 Phase 제목의 상태/진행률을 함께 고친다.
> - 전체진행률 = `[V]` 수 ÷ 체크 항목 수(5. 작업 항목 + 6. 완료 기준) × 100, 소수점 버림. 진행률 바는 10%당 `■` 1칸.
> - 작업상태: 대기(`[V]`·`[~]` 모두 0개) / 완료(모든 항목 `[V]`) / 진행(그 외)
> - 이 계획서로 하는 모든 작업(리뷰, 구현, usecase 작성·실행)은 상단 표의 `작업 브랜치`에서 한다. 작업 브랜치를 바꾸면 표의 값을 고치고 `8. 작업 이력`에 구분 `계획 변경`으로 남긴다.
> - 커밋은 상단 표의 `커밋 방식`을 따른다. `자동`은 정해진 시점에 묻지 않고 커밋하고, `확인`은 시점마다 묻고, `끝에 한꺼번에`는 각 커맨드가 끝날 때만 묻는다. 값이 없으면 `확인`으로 본다. push는 하지 않는다.
> - 상단 표의 `이슈`는 이 작업의 이슈 트래커 키(`#1234`, `PROJ-123`)와 URL이다. 없으면 `-`(행이 없는 예전 계획서도 `-`로 본다). 키가 있으면 이 계획서로 하는 모든 커밋의 메시지 본문 끝 `Plan:` 줄 바로 앞에 `Refs: <키>` 줄을 넣는다. (Redmine은 `refs #번호`, Jira는 키로 커밋을 이슈에 잇는다) 이 키는 커밋을 잇는 데만 쓴다. 사용자가 시키지 않으면 이슈 트래커(MCP 도구 포함)에서 이슈를 조회하지 않는다.
> - `자동`은 작업 브랜치에서 예외 상황도 묻지 않고 처리한 뒤 한 줄로 알린다: 검증이 끝나지 않은(`[~]`) 변경이나 남은 테스트 실패가 섞이면 커밋을 다음 시점으로 미루고, 작업 시작 전부터 미커밋 변경이 있던 파일과 비밀값 파일(`.env`, 키·인증서 파일 등)은 각 커맨드가 정한 대로 빼거나 넣고, 커밋 훅이 실패하면 고칠 수 있을 때 고쳐 한 번 다시 커밋한다. 작업 브랜치가 기본 브랜치이거나 `해당 없음 (detached HEAD)`이거나, usecase를 작업 브랜치가 아닌 브랜치에서 실행했으면 커밋 전에 묻는다.
> - 커밋 방식을 바꾸면 표의 값을 고치고 `2. 결정 사항`과 `8. 작업 이력`(구분 `계획 변경`)에 남긴다.
> - 항목 번호(`1.1`, `DoD-1`)는 다른 문서가 참조하므로 바꾸지 않는다. 새 작업항목은 그 Phase의 마지막 번호 다음, 새 완료 기준은 다음 `DoD-n`으로 붙인다.
> - 새 Phase는 `코드 정리 및 리뷰` Phase 앞에 넣고, 그 Phase의 번호만 하나 뒤로 민다. (그 Phase는 다른 문서가 참조하지 않는 유일한 예외다) 그 Phase에 이미 `[~]`·`[V]`가 있으면 번호를 밀지 말고 먼저 사용자에게 확인한다.
> - 항목을 취소할 때는 지우지 않고 체크박스를 뺀 취소선 줄로 바꾼다: `- ~~1.3 작업 내용~~ (취소: <단계>, <사유>)`. 체크박스가 없으므로 진행률의 분모에서 빠진다. `[~]`·`[V]` 항목은 먼저 사용자에게 확인한다.
> - 병합은 남길 항목 하나의 ID를 유지하고, 나머지는 `- ~~1.4 작업 내용~~ (→ 1.2로 병합)`으로 바꾼다. 분할은 원래 ID를 가장 가까운 부분에 남기고 나머지에 새 번호를 붙인다.
> - 취소·병합된 ID는 다시 쓰지 않는다. "다음 번호"는 취소된 것을 포함한 가장 큰 번호의 다음이다.
>
> **결정 · 이력 기록 규칙** — 두 표 모두 행을 추가만 하고, 기존 행은 고치거나 지우지 않는다.
> - `2. 결정 사항`: 사용자에게 물어 답을 받을 때마다 한 행을 추가한다. `선택지`에는 제시한 선택지를 모두 쓰고 추천안에 `(추천)`을 붙인다. 사용자가 직접 입력한 답은 `선택`에 원문 그대로 쓴다. 비밀번호 등 민감한 값은 `(입력됨, 기록 안 함)`으로 쓴다.
> - 질문의 답이 아니라 사용자가 대화창에 직접 입력한 지시·정정, 커맨드 인자로 준 추가 지시도 한 행으로 남긴다. `단계`는 `<커맨드> · 대화 지시`(예: `do · 대화 지시`), `질문`·`선택지`는 `-`, `선택`에는 지시 원문(길면 요약하고 `(요약)` 표시), `비고`에는 반영한 곳(예: `작업항목 2.3 수정`)을 쓴다.
> - 대화 지시 행의 `비고` 끝에는 적용 범위를 `(이번 <커맨드>만)`(예: `(이번 do만)`) 또는 `(이후 계속)`으로 쓴다. 그 실행에서만 지킬 지시(예: 이번에는 커밋하지 말 것, 이번 리뷰는 보안만 볼 것)는 `이번 <커맨드>만`이다. 뒤 커맨드는 `이번 … 만`인 행을 제약으로 읽지 않는다. 범위가 적히지 않은 행(이 줄이 생기기 전에 기록한 행)은 예전처럼 `이후 계속`으로 본다. (그 지시로 고친 계획서 내용은 그대로 따른다) 단, 질문에 답하는 방법에 관한 지시(예: 질문 도구가 없으니 추천안으로 정해 진행할 것)는 범위와 상관없이 그 지시를 받은 실행에만 적용한다. 뒤 커맨드는 물을 일이 생기면 다시 묻고, 물을 수 없으면 그 커맨드의 규칙대로 멈춘다. (사용자가 보지 않은 결정이 다른 실행으로 번지지 않게 한다)
> - 결정이 바뀌면 새 행을 추가하고 `비고`에 `#n 변경`을 쓴다. 이전 행은 그대로 둔다.
> - 기록이 잘못됐으면(질문·선택을 잘못 옮김 등) 그 행을 고치지 말고 새 행을 추가한다. `단계`는 원래 행과 같게, `선택`에 바른 내용을, `비고`에 `#n 정정`을 쓴다.
> - 여러 개를 고르는 질문은 `선택`에 고른 것을 모두 `, `로 이어 쓰고(예: `#1, #3`), 하나도 고르지 않았으면 `없음`으로 쓴다.
> - 지금 정하지 못한 사항은 추측으로 채우지 말고 그 자리(결정 사항의 `선택` 칸, 작업항목·리스크 줄 끝 등)에 `(미결)`을 붙인다. `workflow-do`는 시작 전에 이것을 찾아 확정한다. 확정되면 본문의 `(미결)`은 확정 내용으로 바꾸고, 결정 사항은 기존 행을 두고 새 행(`비고`에 `#n 확정`)을 추가한다.
> - 표 칸 안의 `|`는 `\|`로 쓴다. (그대로 쓰면 표가 깨진다)
> - **민감정보**: 이 문서 어디에도(요구사항 원문, 결정·이력 표 포함) 비밀번호·API 키·토큰·개인 키, 계정이 든 접속 문자열, 실제 개인정보(주민등록번호·전화번호·이메일·주소 등), 실제 고객·운영 데이터를 쓰지 않는다. 원문을 옮길 때도 그 값만 `<민감정보: 종류>`로 바꾸고 나머지는 그대로 둔다. (예: `관리자 비밀번호를 <민감정보: 비밀번호>로 초기화`) 지어낸 예시 값, 역할 이름, 형식 설명(`010-XXXX-XXXX`)은 해당하지 않는다.
> - `8. 작업 이력`: 구분은 `계획` · `리뷰` · `do 시작` · `항목` · `Phase` · `계획 변경` · `do 중단` · `do 종료` · `usecase` 중 하나를 쓴다. 항목이 `[V]`가 될 때마다 `항목` 행을 추가한다.

## 1. 요구사항
> 일일 업무보고서를 작성하기 위한 정보를 포함한 report 플러그인을 추가하고 싶어
> 어떤 결과의 형태로 보여주면 좋을지 추천해줘
>
> git이 아닌 claude session에서 작업한 내용을 요약해서 취합할 수 있을까?
>
> 응 전체 프로젝트 대상으로 작업계획서 만들어줘

- 같은 marketplace(`workflow-tools`)에 `report` 플러그인을 새로 추가한다. workflow·sysmon과 따로 설치하고 버전도 따로 올린다. (1.0.0)
- `/report:daily [날짜]`: 이 PC의 **모든 프로젝트**의 Claude Code 세션 기록(`~/.claude/projects/*/*.jsonl`)에서 그날 한 일을 뽑아 요약하고, 각 프로젝트의 그날 git 커밋을 보조 근거로 붙여 일일 업무보고를 쓴다. (결정 #1, #2)
  - 구성: `1. 금일 실적` / `2. 진행 중 · 미결` / `3. 명일 계획 (초안)` / `4. 이슈 · 협의 필요 (초안)` + 접은 참고(세션·커밋·작업 시간대). 제출용 개조식 문체. (결정 #2, #6)
  - 저장: `~/.claude/reports/daily/YYMMDD.md`. 같은 날짜 파일이 있으면 물어보고 `.bak`으로 백업한 뒤 새로 쓴다. (결정 #3, #9)
  - 하루는 PC 현지 시각 00:00~24:00. (결정 #8)
  - 시험·임시 세션은 작업 폴더 경로 패턴으로 뺀다. 패턴은 `~/.claude/reports/config.json`에 두고, 없으면 기본값으로 만든다. `claude -p` 세션도 패턴에 걸리지 않으면 포함한다. (결정 #4, #11)
- `/report:weekly [날짜]`: 그 날짜가 속한 주의 월~금 일일 보고서를 모아 주간 업무보고를 쓴다. 일일 파일이 없는 날은 세션 기록에서 새로 뽑아 채우고, 주말에 작업이 있으면 포함한다. 저장: `~/.claude/reports/weekly/YYMMDD.md` (월요일 날짜). (결정 #5, #10)
- 세션 기록 추출은 Node 스크립트(`extract.mjs`)가 하고, 보고서 문장은 커맨드(Claude)가 쓴다. (결정 #7)

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-14 13:40:36 | plan · 대화 지시 | - | - | git이 아닌 claude session에서 작업한 내용을 요약해서 취합할 수 있을까? / 응 전체 프로젝트 대상으로 작업계획서 만들어줘 | 세션 기록을 주 출처, git 커밋을 보조 근거로 함. 대상은 `~/.claude/projects` 전체 (이후 계속) |
| 2 | 2026-12-14 13:40:36 | plan · 대화 지시 | - | - | (계획 전 대화에서 추천한 형태를 받아들임: 파일 저장 + 대화창 요약, 4단 구성, 사실과 초안 구분, 원본은 접어 둠) (요약) | 1. 요구사항, 작업항목 2.1 반영 (이후 계속) |
| 3 | 2026-12-14 13:40:36 | plan | 일일 보고서 파일을 어디에 저장할까요? | ~/.claude/reports(추천) / 실행한 저장소의 ai-work / 설정 파일로 지정 | ~/.claude/reports | 어느 저장소에도 커밋되지 않음 |
| 4 | 2026-12-14 13:40:36 | plan | 자동 실행 세션을 어떻게 거를까요? | 경로 패턴으로 제외(추천) / claude -p 세션 전부 제외 / 모두 포함 | 경로 패턴으로 제외 | 최근 2주 기록에서 orchestrator 작업 세션(cpf-vulnerability, qms-server, jnitcms-exts)이 `sdk-cli`로 남아 있음을 확인하고 물음 |
| 5 | 2026-12-14 13:40:36 | plan | 첫 버전에 넣을 범위를 골라 주세요. 기본은 세션 기록 + 각 프로젝트의 그날 git 커밋(보조 근거)입니다. | 주간보고 (/report:weekly) / Redmine 연동 / git 커밋 근거 빼기 | 주간보고 (/report:weekly) | Redmine 연동은 제외, git 커밋 근거는 포함 |
| 6 | 2026-12-14 13:40:36 | plan | 보고서 문체를 어떻게 할까요? | 제출용 개조식(추천) / 개인 기록용 서술 | 제출용 개조식 | |
| 7 | 2026-12-14 13:46:59 | plan · 설계안 | 세션 기록(jsonl, 3일에 약 47MB)에서 보고서 재료를 뽑는 부분을 어떻게 만들까요? | A. Node 추출 스크립트(추천) / B. bash + jq 스크립트 / C. 스크립트 없이 Claude가 직접 | A. Node 추출 스크립트 | 아래 설계안 비교 |
| 8 | 2026-12-14 13:46:59 | plan · 상세 설계 | 하루의 경계를 언제로 둘까요? | 현지 자정 기준(추천) / 새벽 4시 기준 | 현지 자정 기준 | 세션 기록 시각은 UTC라 현지 시각으로 바꿔 자름 |
| 9 | 2026-12-14 13:46:59 | plan · 상세 설계 | 같은 날짜의 일일 보고서가 이미 있을 때 어떻게 할까요? | 물어보고 .bak 백업 후 새로(추천) / 묻지 않고 덮어씀 | 물어보고 .bak 백업 후 새로 | |
| 10 | 2026-12-14 13:46:59 | plan · 상세 설계 | 주간보고는 어느 기간을 묶고, 일일 보고서가 없는 날은 어떻게 할까요? | 월~금, 없는 날은 새로 추출(추천) / 월~금, 일일 파일만 사용 / 월~일, 없는 날은 새로 추출 | 월~금, 없는 날은 새로 추출 | 주말에 작업이 있으면 포함 |
| 11 | 2026-12-14 13:46:59 | plan · 상세 설계 | 제외 패턴을 어디에 둘까요? | ~/.claude/reports/config.json(추천) / 환경 변수 REPORT_EXCLUDE | ~/.claude/reports/config.json | 파일이 없으면 기본 패턴으로 만들어 둠 |
| 12 | 2026-12-14 13:46:59 | plan · 브랜치 | 작업 브랜치를 어떻게 할까요? | feat/report(추천) / feat/report-plugin / 브랜치 생성 안 함 | feat/report | main(2d377be)에서 생성 |
| 13 | 2026-12-14 14:13:12 | do · 3.2 | /code-review 지적 중 반영할 것 (1/2, 2/2) | #6 중복 기록 제거(추천) / #4 시각 미리 거르기 오판(추천) / #1 stash 커밋 섞임(추천) / #3 압축 요약 등 요청 제외(추천) / #5 git 2.31 미만 대응(추천) / #2 커밋 시각 기준(추천) | #6, #4, #1, #3, #5, #2 | #6은 오늘 기록 2개 파일에서 uuid 252건 겹침 확인 |
| 14 | 2026-12-14 14:19:56 | do · DoD-4 | /report:daily 실행 결과 확인 | 나중에 확인 ([ ] 유지)(추천) / 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 | 나중에 확인 ([ ] 유지) | 플러그인 설치 후 실행 |
| 15 | 2026-12-14 14:19:56 | do · DoD-5 | 같은 날짜 재실행 시 백업 질문·.bak 확인 | 나중에 확인 ([ ] 유지)(추천) / 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 | 나중에 확인 ([ ] 유지) | |
| 16 | 2026-12-14 14:19:56 | do · DoD-6 | /report:weekly 실행 결과 확인 | 나중에 확인 ([ ] 유지)(추천) / 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 | 나중에 확인 ([ ] 유지) | |
| 17 | 2026-12-14 14:19:56 | do · DoD-7 | push 후 scripts-test CI 세 OS 통과 확인 | 나중에 확인 ([ ] 유지)(추천) / 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 | 나중에 확인 ([ ] 유지) | 아직 push 안 함 |

### 설계안 비교
| 안 | 요약 | 변경 파일 | 장점 | 단점 / 리스크 | 작업량 | 성립 전제 |
|----|------|-----------|------|---------------|--------|-----------|
| A. Node 추출 스크립트 | `extract.mjs`가 날짜·제외 패턴으로 세션 기록을 걸러 프로젝트별 요약 JSON(요청·결과·고친 파일·커밋·계획서 진행)을 내고, 커맨드가 그 JSON으로 보고서를 쓴다 | `plugins/report/**`, `tools/report-test/*`, CI, `marketplace.json`, README | JSON을 그대로 다룸, 47MB도 수 초, 세 OS에서 같은 결과, 시험하기 쉬움 | Node.js 필요 (없으면 설치 안내 후 멈춤) | 중 | 쓰는 PC에 Node.js 18 이상이 있다 |
| B. bash + jq | 같은 일을 bash와 jq 필터로 한다 | `plugins/report/**`(`extract.sh`), 시험, CI, README | 기존 bash 스크립트 관례와 같음 | jq 별도 설치(Git Bash·macOS 기본에 없음), 필터가 jq 식에 몰려 고치기 어려움, Windows에서 큰 파일이 느림 | 중 | 쓰는 PC에 jq가 있다 |
| C. Claude가 직접 | 커맨드가 subagent에게 세션 파일을 나눠 읽혀 요약한다 | `plugins/report/**`(커맨드만), README | 스크립트·의존 없음 | 하루 15MB 안팎을 모델이 읽어 비용·시간이 큼, 날짜·제외 처리가 매번 달라질 수 있음, 시험 불가 | 하 | 비용·결과 차이를 감수한다 |

- 선택: **A** — 추출은 정해진 규칙(날짜·거르기·자르기)이라 스크립트가 맞고, Node는 Playwright MCP 때문에 이미 쓰는 환경이 많다. 이 PC에는 python이 없고 node v24가 있다. (결정 #7)
- 선택하지 않은 안: B — jq 설치가 추가로 필요하고 기존 CI 관례(macOS 기본 도구)와 맞지 않는다. Node가 없는 팀원이 많아지면 다시 검토한다. C — 비용과 결과 일관성 문제. 추출 결과 JSON이 너무 커서 커맨드가 읽지 못하는 경우에만 일부 단계로 다시 검토한다.

## 3. 작업 범위
- 포함:
  - `report` 플러그인(1.0.0): `plugin.json`, `/report:daily`, `/report:weekly`, 추출 스크립트 `extract.mjs`
  - 추출: 날짜 범위(현지 자정), 제외 패턴 설정 파일(없으면 기본값 생성), 세션 기록 거르기(메타·서브에이전트·명령 출력·도구 결과), 요청·결과 요약 자르기, 고친 파일, 세션 제목, 민감정보 형태 가리기, 프로젝트별 그날 git 커밋(본인 커밋), worktree를 원 저장소로 묶기, 그날 고친 작업계획서의 진행 상태
  - 시험 `tools/report-test/`와 `scripts-test` CI 단계
  - `marketplace.json` 등록, README `report 플러그인` 절
- 제외:
  - Redmine 연동 (결정 #5)
  - 실행한 저장소의 `ai-work`에 저장 (결정 #3)
  - 새벽 기준 하루 (결정 #8)
  - 월간보고, 자동 실행(SessionStart·스케줄) — 요구 없음
  - workflow 플러그인 버전·CHANGELOG 변경 (CHANGELOG는 workflow 전용, sysmon 추가 때와 같음)

## 4. 영향 범위 (관련 파일/모듈)
- `plugins/report/.claude-plugin/plugin.json` - 새 파일. `name: report`, `version: 1.0.0`, 설명·keywords (sysmon `plugin.json` 형식)
- `plugins/report/scripts/extract.mjs` - 새 파일. 세션 기록 추출. 출력 JSON 형식은 작업항목 1.1·1.2에 정함 (스크립트와 커맨드 사이 내부 형식)
- `plugins/report/commands/daily.md` - 새 파일. `/report:daily`. 지시문은 영어, 출력·보고서는 한국어 (README `문서 언어`). `disable-model-invocation: true` (파일을 쓰는 커맨드)
- `plugins/report/commands/weekly.md` - 새 파일. `/report:weekly`. 같은 규칙
- `tools/report-test/test.sh`, `tools/report-test/test.mjs` - 새 파일. 가짜 세션 기록·임시 git 저장소로 `extract.mjs` 시험. `test.sh`는 `ci-run.sh`가 부르는 진입점(`node test.mjs`)
- `.github/workflows/scripts-test.yml` - `push.paths`에 `plugins/report/**`·`tools/report-test/**`, 단계 `report extract.mjs`(`bash tools/ci-run.sh tools/report-test/test.sh`) 추가. 상단 주석의 시험 목록에 더함
- `.claude-plugin/marketplace.json` - `plugins`에 `report` 항목(1.0.0), `metadata.description`에 report 한 구절. `metadata.version`은 workflow 버전이라 그대로
- `README.md` - `### sysmon 플러그인` 다음에 `### report 플러그인 (Claude 세션 기반 업무보고)` 절, `스크립트 CI` 줄에 report 시험 추가
- 사용자 PC (코드 밖): `~/.claude/reports/config.json`·`daily/`·`weekly/`를 커맨드가 만든다. 세션 기록(`~/.claude/projects`)은 읽기만 한다

## 5. 작업 항목

### Phase 1. 세션 기록 추출 스크립트 — 완료 (100%)
- [V] 1.1 `extract.mjs` 세션 추출 구현, `tools/report-test/test.mjs`·`test.sh` 추가
  - 사용: `node extract.mjs --date YYYY-MM-DD [--projects-dir <경로>] [--config <경로>]`. 기본 `--projects-dir`은 `~/.claude/projects`, `--config`는 `~/.claude/reports/config.json`. 결과 JSON을 stdout에, 오류는 stderr에 `report extract: <사유>`로 낸다. 종료 코드 0 성공 / 1 실행 오류(설정 파일 깨짐, 기록 폴더 없음) / 2 인자 오류. Node 18 이상, 외부 패키지 없음
  - 날짜: `--date`가 없으면 오늘. 실제 없는 날짜(`2026-02-30`)·형식 오류 → 2. 범위는 현지 시각 그날 00:00:00 ≤ t < 다음 날 00:00:00. 기록의 `timestamp`(UTC)를 `Date`로 비교
  - 설정: 파일이 없으면 기본값 `{"exclude": ["*/AppData/Local/Temp/*", "/tmp/*", "*/var/folders/*", "*-fixtures*", "*/.claude/jobs/*"]}`으로 만들고(폴더 포함) 출력의 `config.created: true`. JSON이 깨졌거나 `exclude`가 문자열 배열이 아니면 고치지 않고 1. 패턴은 `*`(아무 글자)·`?`(한 글자) glob, 경로의 `\`를 `/`로 바꾸고 대소문자 무시, 경로 전체에 맞춘다
  - 파일 고르기: `<projects-dir>/*/*.jsonl`만 읽는다(하위 폴더의 subagent 기록 제외). 수정 시각이 그날 00:00보다 앞인 파일은 열지 않는다. 한 줄씩 스트림으로 읽고, 깨진 줄은 건너뛰고 `skipped_lines`로 센다
  - 세션 묶기: 기록의 `cwd`로 프로젝트를 정한다(폴더 이름은 한글이 지워져 쓰지 않음). 세션의 첫 `cwd`가 제외 패턴에 맞으면 그 세션을 빼고 `excluded`에 `{cwd, sessions}`로 센다. fork·resume한 세션 파일이 복사해 둔 앞 기록은 `uuid`로 한 번만 센다(먼저 만든 파일부터 읽음)
  - 요청: `type: user`, `isMeta`·`isSidechain`·`isCompactSummary`가 아님, `message.content`가 문자열이거나 `tool_result`가 아닌 `text` 항목. `<local-command-stdout>`·`<local-command-caveat>`·`<bash-input>`·`<task-notification>`·`[Request interrupted`로 시작하는 것, `/clear` 등 내용 없는 명령은 뺀다. `<command-name>/x</command-name>…<command-args>y</command-args>`는 `/x y`로 바꾼다. `<system-reminder>…</system-reminder>`는 지운다. 300자를 넘으면 299자 + `…` (서로게이트 쌍을 가르지 않음)
  - 결과: 각 요청 뒤 다음 요청 전까지의 마지막 assistant `text`를 500자로 같은 방식으로 자른다
  - 고친 파일: `Edit`·`Write`·`NotebookEdit`의 `file_path`를 중복 없이. 도구별 호출 수(`tools`)
  - 세션 정보: `id`, `title`(마지막 `custom-title`, 앞뒤 따옴표 제거), `entrypoint`, `git_branch`(그날 기록의 값들), 그날 첫·마지막 시각(현지 `HH:MM`)
  - 민감정보 가리기: 요청·결과에서 `password|passwd|pwd|secret|token|api[_-]?key` 뒤 `=`·`:` 값과 `sk-`·`ghp_`·`github_pat_`·`xox[bp]-`·`AKIA`로 시작하는 토큰을 `<민감정보>`로 바꾼다
  - 출력: `{date, range:{from,to}, config:{path,created,exclude}, totals:{sessions,prompts,skipped_lines}, excluded:[…], projects:[{cwd, sessions:[…]}]}`. 그날 기록이 없으면 `projects: []`, 종료 코드 0
  - 시험 (`TZ=Asia/Seoul`, 임시 폴더에 가짜 jsonl): `2026-12-13T15:00:00Z`(12-14 00:00) → 포함, `2026-12-13T14:59:59Z` → 제외, `2026-12-14T14:59:59Z` → 포함 / `--date 2026-02-30`·`2026-13-01`·`20261214` → 2 / `isMeta`·`isSidechain`·`tool_result`·`<local-command-stdout>`·`[Request interrupted by user]` → 요청에 없음 / `<command-name>/workflow:workflow-do</command-name>`+args → `/workflow:workflow-do @a.md` / system-reminder 지워짐 / 301자 요청 → 299자 + `…`, 경계 이모지 갈리지 않음 / 결과는 마지막 assistant 텍스트 / `C:\Users\x\AppData\Local\Temp\a` cwd → 제외(백슬래시·대소문자), `C:\work\app-fixtures-s1` → 제외, `sdk-cli` 세션 → 포함 / 설정 없음 → 기본값 파일 생성·`created: true` / 깨진 설정 → 1, 파일 그대로 / 사용자 패턴 `*/wf-*` → 제외 / 깨진 줄 → 건너뛰고 `skipped_lines: 1` / 수정 시각이 전날인 파일 → 열지 않음(그 파일에 그날 시각 기록을 넣어 두고 결과에 없음을 확인) / 하위 폴더 jsonl → 읽지 않음 / `custom-title` 두 번 → 마지막 값 / `password=abc123`·`ghp_xxxx` → `<민감정보>` / 고친 파일 중복 제거 / 기록 없음 → `projects: []`·0 / 기록 폴더 없음 → 1
- [V] 1.2 `extract.mjs`에 git 커밋·저장소 묶기·작업계획서 진행 상태 추가, 시험 추가
  - 저장소: 각 `cwd`가 있으면 `git -C <cwd> rev-parse --git-common-dir`(상대 경로면 cwd 기준으로 바꿈. `--path-format`은 git 2.31부터라 쓰지 않음)로 원 저장소를 찾아 `repo`(그 상위 폴더 경로)와 `repo_name`(폴더 이름)을 붙인다. 같은 `repo`의 worktree는 한 프로젝트로 묶고 `worktrees`에 cwd들을 둔다. git이 없거나 폴더가 없으면 `repo: null`로 cwd 단독
  - 커밋: 저장소마다 한 번 `git -C <repo> log --exclude=refs/stash --all --no-merges --since=<from> --until=<to> --author=<그 저장소의 user.email> --format=%h%x09%ct%x09%s`(커밋 시각 기준. 시각은 Node가 현지 `HH:MM`으로 바꾼다. Git for Windows는 `TZ`를 따르지 않는다). `user.email`이 없으면 커밋을 읽지 않고 `commits_note: "user.email 없음"`. git 실행 실패는 `commits_note`에 사유만 남기고 계속
  - 작업계획서: 그날 고친 파일 중 `ai-work/plans/**/*.md`(`_results.md` 제외)가 있으면 지금 파일을 읽어 `{path, title(첫 # 줄), status(작업상태), progress(전체진행률), open:[ [ ]·[~] 항목 앞 5개, 줄 그대로 120자]}`. 파일이 없으면 건너뜀
  - 시험 (임시 git 저장소, `GIT_COMMITTER_DATE`·`GIT_AUTHOR_DATE`로 시각 고정): 그날 본인 커밋 2건 → 2건, 다른 author → 없음, 전날 커밋 → 없음, 머지 커밋 → 없음 / `git worktree add`한 폴더의 세션 → 원 저장소와 한 프로젝트, `worktrees`에 둘 다 / cwd가 없는 폴더 → `repo: null`, 오류 없음 / `user.email` 없음 → `commits_note` / 계획서를 Edit한 세션 → 상태·진행률·미완료 항목, `_results.md`·없는 계획서 → 없음

### Phase 2. 커맨드와 플러그인 등록 — 완료 (100%)
- [V] 2.1 `plugin.json`, `/report:daily` 작성
  - frontmatter: `description`(한국어), `argument-hint: "[YYYY-MM-DD | 어제]"`, `disable-model-invocation: true`. `## Language`: 지시문 영어, 사용자 출력·보고서 한국어
  - 순서: 날짜 정하기(없으면 오늘, `어제`, `YYMMDD`도 받아 `YYYY-MM-DD`로) → `node --version`(없거나 18 미만이면 설치 안내 후 끝) → `node "${CLAUDE_PLUGIN_ROOT}/scripts/extract.mjs" --date <날짜>` 결과를 scratchpad 파일로 받아 읽기(종료 코드 1·2면 stderr를 보이고 끝) → 그날 기록이 없으면 파일을 만들지 않고 알리고 끝 → 대상 파일 `~/.claude/reports/daily/YYMMDD.md`가 있으면 AskUserQuestion `백업 후 새로 작성 (Recommended)`(`YYMMDD.md.bak`, 이미 있으면 덮어씀) / `중단` (질문 도구가 없으면 중단) → 작성 → 보고
  - 보고서 형식 (한국어 템플릿을 문서에 그대로 둔다): `# 일일 업무보고 — YYYY-MM-DD (요일)` / `## 1. 금일 실적`(`### <repo_name>`별, `- [완료]`·`- [진행]`·`- [조사]`·`- [지원]` 개조식 한 줄, 끝에 작은 근거 `(커밋 abc1234)`·`(세션: <제목>)`) / `## 2. 진행 중 · 미결`(작업계획서 진행률·미완료 항목, 결과가 끝나지 않은 요청) / `## 3. 명일 계획 (초안)` / `## 4. 이슈 · 협의 필요 (초안)` / `<details><summary>참고: 세션 n개 · 요청 n건 · 커밋 n건</summary>` 안에 프로젝트별 작업 시간대·커밋 목록·제외한 폴더 수
  - 쓰는 규칙: 실적은 세션·커밋에 근거가 있는 것만. 같은 작업의 여러 세션·요청은 한 줄로 묶는다. 명사형 종결(`~ 구현 완료`, `~ 원인 분석`). 요청·결과 원문을 길게 옮기지 않고, 민감정보·고객 데이터로 보이는 값은 쓰지 않는다. 3·4절은 초안이라고 표시
  - 대화창 보고: 파일 경로, 금일 실적 3~5줄, 3·4절은 초안이니 확인해 달라는 안내, 제외한 폴더 목록(많으면 앞 5개와 개수)과 `config.json` 경로, `config.created`면 기본 설정을 만들었다는 안내
- [V] 2.2 `/report:weekly` 작성
  - 날짜(없으면 오늘)가 속한 주의 월~일을 구한다. 월~금은 `daily/YYMMDD.md`가 있으면 읽고, 없으면 `extract.mjs --date`로 뽑아 쓴다(일일 파일은 만들지 않음). 토·일은 추출해서 기록이 있을 때만 포함. 결과가 모두 비면 파일을 만들지 않고 끝
  - 대상 `~/.claude/reports/weekly/YYMMDD.md`(월요일). 있으면 2.1과 같은 질문
  - 형식: `# 주간 업무보고 — YYYY-MM-DD ~ YYYY-MM-DD` / `## 1. 금주 실적`(프로젝트별, 같은 작업은 주 단위로 묶어 결과 위주) / `## 2. 진행 중 · 미결` / `## 3. 차주 계획 (초안)` / `## 4. 이슈 · 협의 필요 (초안)` / `<details>` 날짜별 출처(일일 파일·새로 추출·기록 없음)
- [V] 2.3 `marketplace.json` 등록, CI 단계, README 절
  - `marketplace.json`: `plugins`에 `{"name":"report","source":"./plugins/report","description":…,"version":"1.0.0"}`, `metadata.description` 끝에 `, Claude 세션 기록 기반 일일·주간 업무보고(report)`
  - `scripts-test.yml`: `push.paths`에 `plugins/report/**`, `tools/report-test/**`, 단계 `report extract.mjs`(`if: success() || failure()`, `bash tools/ci-run.sh tools/report-test/test.sh`), 상단 주석에 report 추출 스크립트
  - README: `### report 플러그인 (Claude 세션 기반 업무보고)` 절 — 설치(`/plugin install report@workflow-tools`), 두 커맨드, 저장 위치, 하루 기준, 제외 설정(`config.json` 예시, 기본 패턴, 이 PC의 시험 폴더처럼 사용자별 패턴을 더하는 법), Node.js 18 이상 필요, 세션 기록 보존 기간(`cleanupPeriodDays`, 기본 30일)과 일일 파일을 남겨 두는 이유, 보고서에 원문을 옮기지 않음. `스크립트 CI` 줄에 report 시험, 시험 안내 한 줄(`bash tools/report-test/test.sh`)

### Phase 3. 코드 정리 및 리뷰 — 완료 (100%)
- [V] 3.1 `/simplify`로 변경 코드 정리
- [V] 3.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영

## 6. 완료 기준 (Definition of Done)
- [V] DoD-1 `extract.mjs`가 날짜 경계·거르기·자르기·제외 패턴·설정 생성·커밋·worktree 묶기·계획서 진행 상태를 시험대로 처리한다 (확인: 명령 bash tools/report-test/test.sh)
- [V] DoD-2 플러그인 구성이 유효하다 (확인: 명령 claude plugin validate plugins/report)
- [V] DoD-3 이 PC의 실제 기록으로 하루치 추출이 30초 안에 끝나고 JSON이 읽힌다 (확인: 명령 time node plugins/report/scripts/extract.mjs --date 2026-12-12 --config "$TMPDIR/report-check.json" > /dev/null)
- [ ] DoD-4 `/report:daily`를 실행하면 `~/.claude/reports/daily/YYMMDD.md`가 4단 구성·개조식으로 생기고, 대화형과 `claude -p` 업무 세션이 함께 들어가며 Temp·fixtures 폴더 세션은 빠진다 (확인: 사용자)
- [ ] DoD-5 같은 날짜로 다시 실행하면 백업 여부를 묻고, 고르면 `.bak`이 남는다 (확인: 사용자)
- [ ] DoD-6 `/report:weekly`가 월~금을 묶고, 일일 파일이 없는 날을 세션 기록에서 채운다 (확인: 사용자)
- [ ] DoD-7 push한 뒤 `scripts-test` CI가 Ubuntu·macOS·Windows에서 통과한다 (확인: 사용자)

## 7. 리스크 및 고려사항
- **세션 기록 형식**: `~/.claude/projects/*.jsonl`은 공식 문서가 없는 내부 형식이다. 이 계획은 2026-12-14에 이 PC 기록에서 확인한 필드(`type`, `timestamp`, `cwd`, `gitBranch`, `entrypoint`, `isMeta`, `isSidechain`, `message.content`, `custom-title`)에 기댄다. Claude Code가 형식을 바꾸면 추출이 비거나 줄어든다. 모르는 필드·타입은 무시하고, 필수 필드가 없는 줄은 건너뛰어 멈추지 않게 한다. 결과가 이상하면 시험 데이터를 새 형식으로 고친다.
- **보존 기간**: 기본 `cleanupPeriodDays`(30일)가 지나면 기록이 지워진다. 주간보고는 일일 파일을 먼저 쓰고, 지난 날짜는 기록이 없을 수 있다고 README에 적는다.
- **시간대** (결정 #8): Node는 OS 시간대를 쓴다. 시험은 `TZ=Asia/Seoul`로 고정한다. Windows의 Node가 `TZ` 환경 변수를 따르지 않으면 Windows CI에서 경계 시험이 실패하므로, 그때는 시험에서 현지 시간대의 오프셋을 계산해 기대값을 만든다.
- **제외 패턴의 기본값** (결정 #4, #11): 기본값은 OS 임시 폴더와 `fixtures`·`.claude/jobs`만 뺀다. 이 PC의 `C:\intellij\wf-*`·`flowtest-*` 같은 시험 저장소는 사용자 설정에 더해야 빠진다. 첫 실행 보고에 포함·제외 폴더를 보여 사용자가 고치게 한다.
- **민감정보**: 세션 요청·결과에 토큰·고객 데이터가 있을 수 있다. 스크립트는 형태가 뚜렷한 값만 가리므로 완전하지 않다. 보고서는 `~/.claude/reports`(저장소 밖)에 두고, 커맨드는 원문을 옮기지 않고 요약만 쓴다. 추출 JSON은 scratchpad에만 두고 저장소에 쓰지 않는다.
- **추출 결과 크기**: 요청이 많은 날(이 PC 최근 3일 요청 166건)은 JSON이 수십 KB가 된다. 요청 300자·결과 500자로 잘라 커맨드가 한 번에 읽게 한다. 너무 크면(약 200KB 이상) 결과 글자 수를 줄이는 옵션을 더하는 항목을 추가한다.
- **성능**: 수정 시각으로 파일을 걸러 오래된 세션을 열지 않는다. 그래도 그날 고친 큰 세션 파일(수십 MB)은 끝까지 읽는다. DoD-3에서 확인한다.
- **git 실행**: 저장소마다 git을 두 번 실행한다. 프로젝트가 많아도 하루 수십 개 안쪽이다. 폴더가 지워진 worktree는 커밋 없이 세션만 쓴다.
- **Node 없음**: Node.js가 없으면 커맨드가 설치를 안내하고 멈춘다. (결정 #7의 전제) CI 러너에는 Node가 기본 설치되어 있다.
- **하위 호환**: workflow·sysmon 플러그인의 파일·동작은 바뀌지 않는다. `marketplace.json`에 항목만 더한다.

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-14 13:47:00 | 계획 | 작업계획서 생성 (Phase 3개, 작업항목 7개, 완료 기준 7개) · 리뷰 권장: 없음 |
| 2026-12-14 13:53:55 | do 시작 | 범위: 전체 / 브랜치: feat/report / 기준 커밋: 93519ff / 진행률 0% (0/14) / 미결 없음 / 기준 상태 시험: 새 파일만 추가하는 작업이라 생략 |
| 2026-12-14 13:57:02 | 항목 | 1.1 완료 — extract.mjs 세션 추출(날짜 경계·거르기·자르기·제외 패턴·설정 생성·민감정보 가리기)과 tools/report-test 시험 37건 통과 |
| 2026-12-14 13:59:37 | 항목 | 1.2 완료 — 원 저장소 묶기(worktree), 그날 본인 커밋, 작업계획서 진행 상태 추가. 시험 47건 통과. 커밋 시각은 %at를 Node가 현지 시각으로 바꿈(Git for Windows가 TZ를 따르지 않음) |
| 2026-12-14 13:59:37 | Phase | Phase 1 완료 (2/2) |
| 2026-12-14 14:01:53 | 항목 | 2.1 완료 — plugin.json, /report:daily(날짜·Node 확인·추출·백업 질문·4단 보고서 형식·쓰는 규칙·대화창 보고). claude plugin validate 통과 |
| 2026-12-14 14:02:36 | 항목 | 2.2 완료 — /report:weekly(주 계산, 월~금 일일 파일 또는 새로 추출, 주말은 기록 있을 때만, 백업 질문, 형식·쓰는 규칙). claude plugin validate 통과 |
| 2026-12-14 14:03:58 | 항목 | 2.3 완료 — marketplace.json report 항목(1.0.0)·설명, scripts-test.yml 경로·단계, README report 절·스크립트 CI·시험 안내. marketplace.json JSON 확인 |
| 2026-12-14 14:03:58 | Phase | Phase 2 완료 (3/3) |
| 2026-12-14 14:08:34 | 항목 | 3.1 완료 — simplify: 경로 정규화 helper(slash·pathKey), 오류 클래스 하나로, 텍스트 합치기 helper, active 상태·trim 제거, 그날 밖 줄은 JSON.parse 전에 건너뜀, 결과 텍스트는 요청마다 한 번만 가리고 자름, 시험 helper 정리, weekly.md가 daily.md를 경로로 가리킴. 시험 47건 통과. 미반영: 주간 범위 한 번 읽기·병렬 읽기·비동기 git(기능 추가, 하루 10초 안쪽), 명령 목록 대신 기록 구조로 판별·태그 제거 통합(동작 변경), 날짜 해석을 스크립트로(인터페이스 변경, 결정 #7 범위 밖), 공용 references 파일(daily.md 경로 참조로 대신) |
| 2026-12-14 14:16:56 | 항목 | 3.2 완료 — code-review: 지적 6건, 반영 6건(fork·resume 복사 기록 uuid로 한 번만, 시각 미리 거르기는 timestamp가 한 번인 줄만, stash 커밋 제외, 압축 요약·task-notification·bash-input 요청 제외, git 2.31 미만 대응, 커밋 시각은 committer 기준). 시험 50건 통과(수정 전 코드에서 새 시험 6건 실패 확인). 계획서 1.1·1.2 설명 맞춤 |
| 2026-12-14 14:16:56 | Phase | Phase 3 완료 (2/2) |
| 2026-12-14 14:18:15 | 항목 | DoD-1 확인 — bash tools/report-test/test.sh 50건 통과 |
| 2026-12-14 14:18:15 | 항목 | DoD-2 확인 — claude plugin validate plugins/report 통과(경고: author 없음, sysmon과 같음) |
| 2026-12-14 14:18:15 | 항목 | DoD-3 확인 — 2026-12-12(기록 없는 토요일) 2.2초, 실제 작업일 2026-12-14 세션 27개·57KB JSON 8.7초, JSON 읽힘 |
| 2026-12-14 14:20:13 | do 종료 | 완료 10건(1.1~3.2, DoD-1~3), 남음 4건(DoD-4~7 사용자 확인) / 변경 파일 9개 / bash tools/report-test/test.sh 50건 통과, claude plugin validate 통과 / 결정 5건 추가 / 커밋 5회 / 미커밋: 없음 |
