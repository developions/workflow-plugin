# workflow-auto 커맨드 추가 (추천안 자동 진행, 단계별 새 세션)

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-08 11:28:52 |
| 작업 브랜치 | `feat/workflow-auto` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/15) |
| 최종 갱신 | 2026-12-08 11:28:52 |

## 진행률

`[□□□□□□□□□□] 0%`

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
> 처음부터 끝까지 추천안으로 자동 진행하는 workflow-auto 커맨드 추가 (단계별 새 claude -p 세션, WORKFLOW_AUTO=recommend 모드)

- 요약
  - workflow(plan → plan-review → do → usecase-plan → usecase-do)를 사람이 답하지 않고 각 질문의 추천안으로 정해 끝까지 이어서 실행하는 `/workflow:workflow-auto` 커맨드를 더한다. 어느 정도 리스크는 감수한다.
  - 한 세션에서 이어 가면 컨텍스트가 커지므로 단계마다 새 `claude -p` 세션으로 실행한다. (`/clear`와 같은 효과. 모델·hook은 `/clear`를 실행할 수 없고, 커맨드는 모두 `disable-model-invocation: true`라 다른 커맨드를 부를 수 없다)
  - 다음 단계는 각 커맨드 완료 보고의 마지막 줄 `` 다음: `<커맨드>` ``로 정한다.
  - 자동 진행 세션에는 시스템 프롬프트 줄 `WORKFLOW_AUTO=recommend`를 붙이고, 이 줄이 있을 때만 5개 커맨드가 "질문 목록을 내고 멈춤" 대신 추천안으로 정한다. (마커가 없는 비대화형 실행은 지금과 같다)
  - 근거: `tools/flow-test/init-run.sh`로 전 과정을 `claude -p` 단계별로 돌린 측정(`ai-work/tests/261202_full_flow_speed.md`: 약 22분·$11.8, 세션 기동 단계당 약 6초). 이 세션 안에서 `claude -p`가 실행되는 것과 `--append-system-prompt` 줄이 모델에 보이는 것을 계획 단계에서 확인했다.

### 현재 동작 → 변경 후 동작
| # | 현재 동작 | 변경 후 동작 | 근거 |
|---|-----------|--------------|------|
| 1 | `workflow-plan`은 AskUserQuestion이 없으면 질문 목록을 내고 멈춘다 | 마커가 없으면 같다. 마커가 있으면 `references/auto-mode.md`대로 추천안으로 정하고 계속한다 | `plugins/workflow/commands/workflow-plan.md:40` |
| 2 | `workflow-plan-review`는 AskUserQuestion이 없으면 계획서를 고치지 않고 지적·질문 목록을 내고 멈추며, Codex는 보내지 않는다 | 마커가 있으면 지적 반영 질문을 추천안으로 정해 반영한다. Codex는 여전히 보내지 않고 묻지도 않는다 | `plugins/workflow/commands/workflow-plan-review.md:37-39` |
| 3 | `workflow-do`는 AskUserQuestion이 없으면 질문이 생긴 항목을 `[~]`로 두고 멈추고, 커밋 질문 시점에는 커밋하지 않으며, 미결 사항이 있으면 목록을 내고 멈춘다 | 마커가 있으면 추천안으로 정해 계속하고 커밋 질문도 추천(커밋)을 따른다. 단 작업 브랜치가 기본 브랜치여서 생긴 커밋 질문이면 멈춘다 (결정 #9) | `plugins/workflow/commands/workflow-do.md:65`, `:69`, `:133`, `:173` |
| 4 | `workflow-usecase-plan`은 AskUserQuestion이 없으면 질문 목록을 내고 멈춘다 | 마커가 있으면 추천안이 있는 질문은 추천안으로 정한다. URL·서버 기동 방법처럼 추천안이 없는 질문이 남으면 멈춘다 | `plugins/workflow/commands/workflow-usecase-plan.md:41` |
| 5 | `workflow-usecase-do`는 `비대화형 대체 동작` 표대로 처리한다 (서버가 꺼져 있으면 멈춤, 원본 계획서 반영 안 함 등) | 마커가 있으면 그 표에서 추천안이 있는 질문(서버 `기동`, `[V]`로 반영, 커밋 등)은 추천안으로 바꾸고, 되돌리기 어려운 단계·계정·브랜치 불일치는 표대로 둔다 | `plugins/workflow/commands/workflow-usecase-do.md:39-61` |

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-08 11:19:31 | plan · 기준 브랜치 | 어느 브랜치 코드를 기준으로 계획을 세울까요? (현재 fix/notify-toast-duration, main에 머지되지 않은 커밋 1개) | 기본 브랜치(main) 기준(추천) / 현재 브랜치 기준 / 중단 | 신규인 경우 1번으로 하지만 기존에 작업하던게 있다면 2번으로 진행할 수 있어 | 이번 작업은 신규라 main 기준으로 전환. 자동 진행의 기준 브랜치 질문도 같은 기준(새 작업은 기본 브랜치, 이어 가는 작업은 현재 브랜치)인 기존 추천을 따른다 — `references/auto-mode.md`에 적음 |
| 2 | 2026-12-08 11:23:13 | plan | workflow-auto가 어디까지 자동으로 이어서 실행할까요? | usecase까지 전체(추천) / do까지만 | usecase까지 전체 | usecase 준비(environment.yaml·accounts.yaml)가 안 돼 있으면 그 단계에서 멈춤 |
| 3 | 2026-12-08 11:23:13 | plan | usecase 코드 쪽 실패를 자동으로 workflow-do로 고친 뒤 다시 실행할까요? | 최대 2회 수정 후 멈춤(추천) / 최대 1회 / 수정하지 않고 멈춤 | 최대 2회 수정 후 멈춤 | 드라이버 `--fix-rounds` 기본 2 |
| 4 | 2026-12-08 11:23:13 | plan | 각 단계 claude -p 세션의 권한을 어떻게 줄까요? | 편집 자동 승인 + 셸·Playwright 허용(추천) / 프로젝트 권한 설정만 따름 | 편집 자동 승인 + 셸·Playwright 허용 | `--permission-mode acceptEdits` + `--allowedTools` (flow-test와 같은 조건) |
| 5 | 2026-12-08 11:23:13 | plan | 로드맵 업무 파일을 입력으로 받을까요? | 업무 하나만(추천) / 로드맵 전체 업무를 차례로 / 받지 않음 | 업무 하나만 | README를 주면 받지 않고 업무 파일을 고르라고 안내 |
| 6 | 2026-12-08 11:28:19 | plan · 설계안 | 드라이버를 어떻게 띄울까요? | A. 세션 안 백그라운드(추천) / B. 분리 프로세스 + 상태 파일 | A. 세션 안 백그라운드 | 아래 설계안 비교 |
| 7 | 2026-12-08 11:28:19 | plan · 상세 설계 | 드라이버를 띄우기 전에 한 번 확인을 받을까요? | 한 번 확인 후 시작(추천) / 묻지 않고 바로 시작 | 한 번 확인 후 시작 | |
| 8 | 2026-12-08 11:28:19 | plan · 상세 설계 | 자동 진행 한 번의 비용 한도 기본값? | $30(추천) / $15 / 제한 없음 | $100 | 드라이버 `--budget` 기본 100 |
| 9 | 2026-12-08 11:28:19 | plan · 상세 설계 | 작업 브랜치가 기본 브랜치일 때 커밋 질문이 나오면? | 자동 진행을 멈춤(추천) / 추천대로 커밋 | 자동 진행을 멈춤 | |
| 10 | 2026-12-08 11:28:52 | plan · 브랜치 | 작업 브랜치를 어떻게 할까요? | feat/workflow-auto(추천) / feat/workflow-auto-command / 생성 안 함 | feat/workflow-auto | main에서 생성. 추적 안 하는 `ai-work/tests/261203_usecase_input_run_findings.md`는 작업 트리에 그대로 남음 |

### 설계안 비교
| 안 | 요약 | 변경 파일 | 장점 | 단점 / 리스크 | 작업량 | 성립 전제 |
|----|------|-----------|------|---------------|--------|-----------|
| A. 세션 안 백그라운드 | `workflow-auto` 커맨드가 `scripts/auto-run.sh`를 Bash(없으면 PowerShell + `run-bash.ps1`) `run_in_background`로 띄우고, 드라이버가 단계마다 새 `claude -p`를 실행해 `다음:` 줄로 잇는다. 끝나면 완료 알림을 받아 요약을 보고한다 | `commands/workflow-auto.md`, `scripts/auto-run.sh`, `references/auto-mode.md`, 커맨드 5개, 문서·버전, `tools/auto-test/` | 상태 파일·프로세스 관리가 없다. flow-test에서 검증한 실행 방식 그대로. 끊겨도 계획서가 상태를 들고 있어 `@<계획서>`로 재실행하면 이어진다 | Claude Code 세션을 열어 두어야 한다 (닫으면 드라이버도 멈춤) | 중 | Claude Code 세션 안에서 `claude -p` 실행 가능 (확인함), `--append-system-prompt`가 모델에 보임 (확인함), 백그라운드 작업 완료 알림 |
| B. 분리 프로세스 + 상태 파일 | 드라이버를 세션과 무관한 프로세스로 띄우고 상태 파일(단계·PID·비용)을 남겨 `workflow-auto status`·`stop`으로 확인·중단 | A의 파일 + 상태 파일 형식, status/stop 분기, Windows 분리 실행·프로세스 트리 종료 | 세션을 닫아도 계속된다 | 상태 파일·고아 프로세스·중복 실행 관리가 늘고 Git Bash에서 분리 실행·종료가 까다롭다. 완료 알림을 따로 만들어야 한다 | 상 | nohup/Start-Process로 분리한 자식이 세션 종료 뒤에도 사는 것 |

- 선택: **A** — 단순하고 이미 검증된 실행 방식이며, 계획서가 진행 상태를 들고 있어 세션이 끊겨도 재실행으로 이어진다. (결정 #6)
- 선택하지 않은 안: B — 세션 독립성 하나를 얻는 대가로 상태·프로세스 관리가 크게 는다. 세션을 닫고 긴 작업을 돌려야 하는 요구가 생기면 다시 검토한다.
- C 없음: 단계마다 subagent로 실행 — subagent는 다시 agent를 띄울 수 없어 `usecase-runner`, 병렬 구현(`item-implementer`), `/code-review`가 깨진다.

## 3. 작업 범위
- 포함:
  - 자동 추천 규칙 문서 `references/auto-mode.md`와, 이를 읽게 하는 5개 커맨드(plan·plan-review·do·usecase-plan·usecase-do)의 절대 규칙 분기
  - 드라이버 `scripts/auto-run.sh` (단계 연결, 멈춤 조건, 비용 합계, 잠금, 로그·요약)와 시험 `tools/auto-test/test.sh`(가짜 claude), CI 등록
  - 커맨드 `commands/workflow-auto.md` (입력 판정, 시작 확인, 백그라운드 실행, 완료 보고)
  - 입력: 요구사항 문장·`@요구사항 문서` → plan부터 / `@계획서` → `workflow-status @<계획서>`의 다음 커맨드부터(재개) / `@로드맵 업무 파일` 하나 → plan부터 (결정 #5)
  - README·QUICKSTART·CHANGELOG, `plugin.json`·`marketplace.json` 버전 1.26.0과 description
  - E2E 확인 (flow-test S7 샘플)과 결과 기록
- 제외:
  - `workflow-init`·`workflow-roadmap`의 자동 진행, 로드맵 README를 받아 여러 업무를 차례로 진행 (결정 #5)
  - 세션과 무관한 분리 실행, status/stop 하위 명령 (결정 #6, 안 B)
  - Codex 교차 리뷰 자동 전송 (외부 전송은 명시 동의만 인정하는 기존 규칙 유지)
  - usecase의 되돌리기 어려운 단계 실행, 계정 값 채우기, push·PR
  - 계획서 템플릿·규칙 블록 변경 (계획서 형식은 그대로)

## 4. 영향 범위 (관련 파일/모듈)
- `plugins/workflow/references/auto-mode.md` - 새 파일. 자동 추천 모드가 켜지는 조건, 추천 선택·기록 형식, 멈추는 경우, 지키는 안전 규칙, 커맨드별 처리, 완료 보고의 `자동 진행 멈춤:` 줄 (드라이버와의 계약)
- `plugins/workflow/commands/workflow-plan.md` - 절대 규칙(40행) 비대화형 줄에 자동 추천 모드 분기
- `plugins/workflow/commands/workflow-plan-review.md` - 절대 규칙(37~39행)에 분기, Codex는 자동 진행에서 묻지도 보내지도 않음
- `plugins/workflow/commands/workflow-do.md` - 절대 규칙(65·69행)에 분기, 133행(질문 답하는 방법 지시)·173행(미결 확정)과 어긋나지 않게 맞춤
- `plugins/workflow/commands/workflow-usecase-plan.md` - 절대 규칙(41행)에 분기
- `plugins/workflow/commands/workflow-usecase-do.md` - `비대화형 대체 동작`(40행) 앞에 자동 추천 모드에서 바뀌는 행을 `auto-mode.md`로 안내
- `plugins/workflow/scripts/auto-run.sh` - 새 파일. 드라이버
- `plugins/workflow/commands/workflow-auto.md` - 새 커맨드
- `tools/auto-test/test.sh` - 새 파일. 가짜 claude로 드라이버 시험
- `.github/workflows/scripts-test.yml` - `tools/auto-test/**` 경로와 시험 단계 추가
- `README.md` - 커맨드 표, `자동 진행 (workflow-auto)` 절, 공통 파일 표(`auto-run.sh`, `references/auto-mode.md`), 시험 안내
- `QUICKSTART.md` - 자동 진행 짧은 절
- `CHANGELOG.md` - `[1.26.0]` 절
- `plugins/workflow/.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` - 버전 1.26.0, description에 workflow-auto
- 코드 변경 없음, 동작 그대로: `workflow-status`(재개 때 드라이버가 첫 단계로 부름. 읽기 전용이라 고치지 않음), `hooks/notify.sh`(자식 세션은 `CLAUDE_CODE_ENTRYPOINT=sdk-cli`라 원래 알리지 않고, 드라이버도 `WORKFLOW_NOTIFY=off`를 둠)

## 5. 작업 항목

### Phase 1. 자동 추천 규칙 — 대기 (0%)
- [ ] 1.1 `references/auto-mode.md` 작성: (1) 켜지는 조건 — AskUserQuestion이 없고 시스템 프롬프트에 `WORKFLOW_AUTO=recommend` 줄이 있을 때만. (2) 추천 선택 — 물을 질문마다 `(Recommended)` 선택지를 고르고 `2. 결정 사항`에 원래 묻던 질문·선택지와 `선택` = `<선택지> (사용자 답 아님 — 자동 추천)`으로 기록. (3) 멈추는 경우 — 추천이 없거나 자유 입력이 필요한 질문, 추천 선택지가 사용자 행동을 전제(`accounts.yaml을 채웠음, 계속`, `직접 띄운 뒤 계속`), 추천이 `중단`, 작업 브랜치가 기본 브랜치여서 생긴 커밋 질문(결정 #9). 멈출 때는 비대화형 규칙대로 질문 목록을 내고, 완료 보고의 `다음:` 줄 바로 앞에 `자동 진행 멈춤: <사유>` 한 줄. (4) 지키는 안전 규칙 — Codex는 묻지도 보내지도 않음, usecase 되돌리기 어려운 단계·계정·브랜치 불일치는 `비대화형 대체 동작` 그대로, push 없음. (5) 커맨드별 처리 표 (기준 브랜치 질문은 기존 추천 기준 = 결정 #1). (6) 완료 보고에 이번 실행의 자동 추천 목록(`질문 → 선택`)
- [ ] 1.2 커맨드 5개 절대 규칙에 분기 추가: "AskUserQuestion이 없고 자동 추천 모드(`자동 추천 모드`)면 `${CLAUDE_PLUGIN_ROOT}/references/auto-mode.md`를 Read해 따른다. 이 문서의 비대화형 멈춤·건너뜀 규칙보다 우선한다." plan-review는 Codex 줄, usecase-do는 `비대화형 대체 동작` 표 앞, do는 65·69·133·173행이 이 분기와 어긋나지 않게 문구를 맞춘다. 마커가 없으면 기존 동작 그대로임을 같은 문장에 적는다

### Phase 2. 드라이버 스크립트 — 대기 (0%)
- [ ] 2.1 `scripts/auto-run.sh`와 `tools/auto-test/test.sh` 작성. 사용: `auto-run.sh [--budget USD] [--max-steps N] [--fix-rounds N] [--plugin-dir DIR] <첫 프롬프트>`. 단계마다 `claude -p --permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep Skill Agent TodoWrite mcp__plugin_playwright_playwright" --append-system-prompt "WORKFLOW_AUTO=recommend …" --output-format stream-json --verbose`를 env `WORKFLOW_AUTO=recommend`·`WORKFLOW_NOTIFY=off`·`MSYS_NO_PATHCONV=1`로 실행하고, `--plugin-dir`를 받으면 그 디렉토리를 넘기고 설치본(`workflow@workflow-tools`)은 `--settings`로 끈다. 결과 줄(`"type":"result"`)에서 마지막 `` 다음: `/workflow:…` ``·`자동 진행 멈춤:`·`total_cost_usd`·`is_error`를 jq·node 없이 grep/sed/awk로 읽는다. 멈춤: 다음 줄 없음(완료) / 멈춤 줄 / 결과 없음·`is_error` / 체인 밖 커맨드(plan·plan-review·do·usecase-plan·usecase-do·status 외) / 직전과 같은 프롬프트 / usecase-do → do 전환이 `--fix-rounds`(기본 2) 초과 / `--max-steps`(기본 12) 초과 / 누적 비용 ≥ `--budget`(기본 100, 결정 #8). 결과 줄 뒤 `WORKFLOW_AUTO_WAIT_S`(기본 60)초 안에 끝나지 않으면 종료시키고 결과는 쓴다. 단계 최대 시간 `WORKFLOW_AUTO_STEP_MAX_S`(기본 7200). 로그는 저장소 밖 `${TMPDIR:-/tmp}/workflow-auto/<저장소 이름>-<YYMMDD_HHMMSS>/`(`step-N.jsonl`, `summary.txt`). 잠금은 `$(git rev-parse --git-dir)/workflow-auto.lock`(PID). INT·TERM이면 자식 claude를 끝내고 잠금을 지운다. 종료 코드 0 완료 / 3 멈춤 / 1 실행 오류 / 2 인자 오류. macOS bash 3.2·BSD 도구 규칙(README `공통 파일`)을 지킨다. 시험(가짜 claude를 PATH 앞에, 인자·env를 파일로 남김):
  - 연결: 1단계 결과 `` 다음: `/workflow:workflow-do @p.md` ``, 2단계 결과 다음 줄 없음 → 2단계 실행, 종료 0, `summary.txt`에 `종료: 완료`
  - 본문 중간의 다른 `다음:`은 무시하고 마지막 줄만 씀, `\"` 이스케이프 풀림, 한글 수정 지시(`UC-02 잠금 해제 후 로그인 실패 — 해제 API 수정`) 그대로 다음 프롬프트로
  - `자동 진행 멈춤: 기본 브랜치 커밋` → 종료 3, 요약에 사유
  - 결과 줄 없이 가짜 claude 종료 1 → 3 `결과 없음`, `"is_error":true` → 3
  - 다음이 `/workflow:workflow-roadmap @r/README.md` → 3, 그 커맨드를 요약에 적음
  - 같은 프롬프트 연속 → 3 `진행 없음`
  - usecase-do → do 전환 3번째 → 3 `수정 2회 초과`, `--fix-rounds 0`이면 첫 전환에서 3
  - `--max-steps 3`에서 4번째 단계 전 → 3
  - 비용 0.6 + 0.6, `--budget 1` → 2단계 뒤 3, 요약 합계 `1.20`
  - 넘긴 인자·env: `--append-system-prompt`에 `WORKFLOW_AUTO=recommend`, `--permission-mode acceptEdits`, allowedTools에 `mcp__plugin_playwright_playwright`, env `WORKFLOW_AUTO=recommend`·`WORKFLOW_NOTIFY=off`. `--plugin-dir X` → `--plugin-dir X`와 `"workflow@workflow-tools":false`
  - 첫 프롬프트 `/workflow:workflow-status @p.md`(재개)도 체인 시작으로 받음
  - 잠금: 살아 있는 PID 잠금 → 1, 죽은 PID 잠금 → 이어받음, 끝나면 잠금 없음
  - 결과 뒤 끝나지 않는 가짜 claude, `WORKFLOW_AUTO_WAIT_S=2` → 종료시키고 그 단계 결과로 계속
  - 인자 없음·`--budget abc` → 2, `claude` 없음 → 1, git 저장소 밖 → 1
- [ ] 2.2 `.github/workflows/scripts-test.yml`에 `tools/auto-test/**` 경로와 `auto-run.sh` 시험 단계(`bash tools/ci-run.sh tools/auto-test/test.sh`) 추가 (`plugins/workflow/scripts/**`는 이미 경로에 있음)

### Phase 3. 커맨드와 문서 — 대기 (0%)
- [ ] 3.1 `commands/workflow-auto.md` 작성 (`disable-model-invocation: true`, 지시문 영어·출력 한국어, frontmatter `description`·`argument-hint` 한국어): 입력 판정(빈 입력 → 요구사항을 문장으로 달라고 하고 끝 / `@ai-work/plans/…` → 첫 프롬프트 `/workflow:workflow-status @<계획서>` / `@ai-work/roadmaps/…/NN_*.md` → plan / 로드맵 `README.md` → 업무 파일을 고르라고 안내하고 끝 / 그 밖 → `/workflow:workflow-plan <입력>`, 앞의 `--budget <USD>` 등 옵션 분리), 사전 확인(git 저장소, `claude` 명령, Git Bash — Bash 도구 또는 `run-bash.ps1 --find`), 시작 확인 한 번(결정 #7: 실행할 단계, 예상 시간·비용, 셸 전체 허용·자동 커밋·push 없음, 비용 한도; `시작 (Recommended)` / `중단`. 대화 기록할 계획서가 아직 없으므로 결정에 남기지 않음), 드라이버를 `--plugin-dir ${CLAUDE_PLUGIN_ROOT}`로 `run_in_background` 실행(Bash 도구가 없으면 PowerShell + `run-bash.ps1`), 시작 직후 로그·요약 경로 안내, 완료 알림을 받으면 `summary.txt`로 단계별 표(커맨드·결과·시간·비용), 종료 사유, 계획서 `2. 결정 사항`의 `자동 추천` 행 목록, 남은 일을 보고하고 마지막 줄은 드라이버가 멈춘 단계의 `다음:` 줄(완료면 쓰지 않음)
- [ ] 3.2 문서·버전: README(커맨드 표 행, `## 자동 진행 (workflow-auto)` 절 — 흐름·입력·멈춤 조건·권한·비용·로그 위치·재개·리스크, `공통 파일` 표에 `scripts/auto-run.sh`·`references/auto-mode.md`, 드라이버 시험 안내, `문서 언어` 절의 `disable-model-invocation` 설명에 새 커맨드 포함), QUICKSTART(짧은 `자동으로 끝까지` 절), CHANGELOG `[1.26.0] - 2026-12-08`, `plugin.json`·`marketplace.json`(`metadata.version`·`plugins[].version`) 1.26.0과 description에 workflow-auto

### Phase 4. E2E 확인 — 대기 (0%)
- [ ] 4.1 `bash tools/flow-test/init-fixture.sh <저장소 밖 기준 디렉토리>`로 S7 샘플을 만들고, 그 샘플에서 `bash plugins/workflow/scripts/auto-run.sh --plugin-dir <이 저장소>/plugins/workflow --budget 40 "/workflow:workflow-plan @ai-work/requirements/<샘플 요구사항 문서>"`를 실행한다. 확인: 단계마다 세션 ID가 다름, 질문 없이 끝까지 가거나 `자동 진행 멈춤:` 사유로 멈춤(usecase 환경 파일이 없으면 usecase-plan에서 멈추는 것이 맞음), 계획서 `2. 결정 사항`에 `(사용자 답 아님 — 자동 추천)` 행, push 없음(`git log --branches --not --remotes`만 있음), Codex 실행 흔적 없음, 요약의 비용 합계. 회귀: 같은 샘플의 새 사본에서 마커 없이 `claude -p "/workflow:workflow-plan <애매한 요구사항>"` → 전처럼 질문 목록을 내고 멈춤. 결과를 `ai-work/plans/261208/112852_add_workflow_auto_results.md`에 기록

### Phase 5. 코드 정리 및 리뷰 — 대기 (0%)
- [ ] 5.1 `/simplify`로 변경 코드 정리
- [ ] 5.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영

## 6. 완료 기준 (Definition of Done)
- [ ] DoD-1 드라이버 시험이 통과한다 (확인: 명령 bash tools/auto-test/test.sh)
- [ ] DoD-2 드라이버가 `다음:` 줄로 단계를 새 세션에서 잇고, 멈춤 조건(멈춤 줄, 결과 없음·오류, 체인 밖 커맨드, 같은 프롬프트, 수정 횟수, 단계 수, 비용 한도)에서 다음 단계를 시작하지 않으며 `summary.txt`에 사유를 남긴다 (확인: 테스트 2.1)
- [ ] DoD-3 자동 진행 세션에서 질문이 추천안으로 정해져 계획서 `2. 결정 사항`에 `(사용자 답 아님 — 자동 추천)` 행으로 남고, 단계마다 세션이 새로 시작되며, push·Codex 전송이 없다 (확인: 테스트 4.1)
- [ ] DoD-4 마커 없는 `claude -p` 실행은 전처럼 질문 목록을 내고 멈춘다 (확인: 테스트 4.1)
- [ ] DoD-5 대화형 세션에서 `/workflow:workflow-auto <요구사항>`이 시작 확인 뒤 드라이버를 백그라운드로 띄우고, 끝나면 단계별 요약과 자동 추천 결정 목록을 보고한다 (확인: 사용자)
- [ ] DoD-6 `plugin.json`·`marketplace.json`(두 곳)·CHANGELOG 맨 위 절의 버전이 1.26.0으로 같다 (확인: 명령 grep -h '"version"' plugins/workflow/.claude-plugin/plugin.json .claude-plugin/marketplace.json && grep -m1 '^## \[' CHANGELOG.md)

## 7. 리스크 및 고려사항
- **잘못된 추천이 뒤 단계에 쌓인다.** 요구사항이 애매하면 plan의 추천이 틀릴 수 있고 do·usecase가 그 위에서 진행된다. 완료 보고에 자동 추천 목록을 내 사후 검토하게 하고, plan-review가 권장되면 체인에 포함된다. 자동 결정은 계획서에 `자동 추천`으로 남아 사람의 답과 구분된다.
- **셸 명령 전체 허용** (결정 #4): 자식 세션은 승인 없이 임의 셸 명령을 실행한다. 자동 진행은 신뢰하는 저장소에서만 쓰라고 README·시작 확인에 적는다. push는 커맨드 규칙상 하지 않는다.
- **세션을 닫으면 멈춘다** (안 A): 드라이버는 Claude Code 세션의 백그라운드 작업이다. 계획서가 상태를 들고 있으므로 `/workflow:workflow-auto @<계획서>`로 이어 간다. 멈춘 시점의 자식 claude가 남기지 않도록 드라이버는 INT·TERM에서 자식을 끝낸다.
- **추천의 근거가 실행 결과에 기대는 질문** (usecase `확인 필요`, do의 설계 전제 깨짐): 추천이 있으면 그대로 따른다. 사용자가 감수하기로 한 리스크다. 되돌리기 어려운 usecase 단계는 예외로 실행하지 않는다.
- **자식 세션의 플러그인 버전**: 커맨드가 자기 `${CLAUDE_PLUGIN_ROOT}`를 `--plugin-dir`로 넘기고 설치본 `workflow@workflow-tools`를 끈다. 다른 marketplace 이름으로 설치했으면 두 벌이 함께 적재될 수 있다. 결과가 이상하면 README에 그 경우를 적는다.
- **`다음:` 줄은 드라이버와의 계약이 된다.** 커맨드의 마지막 줄 형식(`` 다음: `<커맨드>` ``)을 바꾸면 드라이버도 함께 고쳐야 한다. README `흐름`의 다음 줄 설명 옆에 이 의존을 적는다.
- **비용**: 기본 한도 $100 (결정 #8). 단계 안에서는 막지 않으므로 마지막 단계에서 한도를 넘을 수 있다. (한도는 다음 단계를 시작하지 않는 기준) 시작 확인에 작은 샘플 기준 약 22분·$12를 참고값으로 보인다.
- **기본 브랜치 보호** (결정 #9): 자동 진행에서 기본 브랜치 커밋 질문은 멈춤으로 처리한다. plan은 보통 새 브랜치를 추천하므로 새 작업에서는 드물다.
- **질문에 답하는 방법에 관한 템플릿 규칙과의 관계**: 규칙 블록은 "추천안으로 정해 진행" 같은 대화 지시를 그 실행에만 적용하게 한다. 자동 추천 모드는 대화 지시가 아니라 세션마다 드라이버가 붙이는 마커라 이 규칙과 충돌하지 않는다. 마커가 없는 뒤 실행(사람의 대화형 실행)은 전처럼 묻는다. 템플릿은 바꾸지 않는다.
- **버전 충돌**: `fix/notify-toast-duration`(1.25.2)이 아직 main에 머지되지 않았다. 이 작업은 1.26.0으로 올리므로, 두 브랜치를 머지하는 순서에 따라 CHANGELOG 절 순서와 버전 파일 충돌을 정리해야 한다.
- **로그 위치**: 로그를 저장소 안에 두면 각 커맨드가 미커밋 변경으로 잡으므로 저장소 밖 임시 폴더에 둔다. 임시 폴더 정리로 지워질 수 있어 완료 보고에 경로와 요약을 남긴다.
- **E2E 비용**: 4.1은 실제 모델을 돌려 $10~40가 든다. `--budget 40`으로 막는다.

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-08 11:28:52 | 계획 | 작업계획서 생성 (Phase 5개, 작업항목 9개, 완료 기준 6개) · 리뷰 권장: Phase 3개 이상 |
