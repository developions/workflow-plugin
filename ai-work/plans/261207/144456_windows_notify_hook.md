# Windows 11 데스크톱 알림 hook

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-07 14:44:56 |
| 작업 브랜치 | `feat/notify-hook` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 완료 |
| 전체진행률 | 100% (17/17) |
| 최종 갱신 | 2026-12-07 15:18:35 |

## 진행률

`[■■■■■■■■■■] 100%`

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
> @ai-work/requirements/workflow-notify-hook.md

- workflow 플러그인에 hook을 넣어, Claude가 AskUserQuestion으로 질문할 때·권한 승인을 기다릴 때·API 오류로 멈췄을 때·응답을 마쳤을 때 Windows 11 토스트 알림을 띄운다. (결정 #6: macOS 제외)
- 알림은 기본으로 켜져 있고, 환경 변수 `WORKFLOW_NOTIFY=off`로 전체를, `WORKFLOW_NOTIFY_EVENTS`로 이벤트별로 끈다. (결정 #3, #8)
- macOS·Linux·WSL·Git Bash 없는 Windows·Windows 11이 아닌 환경에서는 아무것도 하지 않는다. 알림이 실패해도 Claude 작업을 막지 않는다.

### 요구사항 문서
`ai-work/requirements/workflow-notify-hook.md` (2026-12-07 14:42:49에 읽음, 커밋 `3fd2419`)
- 2-A. 배포 위치: 플러그인 hook(`plugins/workflow/hooks/hooks.json`)으로 넣는다. 파일은 `{"hooks": {...}}`로 감싼다. 스크립트는 `${CLAUDE_PLUGIN_ROOT}` 기준 경로로 부른다. — 반영
- 2-B. 이벤트 대응: 질문 = `PreToolUse` matcher `AskUserQuestion`. 멈춤 = `Notification` matcher `permission_prompt`(승인 대기, 약 6초 뒤 발생)와 `StopFailure`(API 오류로 턴 종료). 완료 = `Stop`. — 반영
- 2-C. 쓰지 않는 이벤트: `SubagentStop`은 쓰지 않는다. `idle_prompt`는 `Stop`과 같은 상황을 다시 알리므로 쓰지 않는다. — 반영
- 2-D. 막지 않음: 알림 hook은 항상 exit 0으로 끝내고, `"async": true`로 실행해 Claude를 기다리게 하지 않는다. 알림 도구가 없거나 실패해도 오류를 내지 않는다. — 반영
- 2-E. 외부 의존 없음: Windows 기본 기능만 쓴다. BurntToast·`jq` 같은 별도 설치가 필요한 도구에 기대지 않는다. — 반영
- 2-F. 내장 알림: Claude Code 내장 알림은 hook과 함께 실행된다. Windows 터미널에는 내장 데스크톱 알림이 없어 hook이 유일한 알림 경로다. — 반영 (README 안내)
- NH-01. 이벤트별 알림: 2절 B의 네 경우에 Windows 11 알림을 띄운다. 제목에 프로젝트 폴더 이름과 종류(`질문` / `승인 대기` / `오류로 멈춤` / `완료`)를 넣는다. 본문은 다음에서 가져와 정해진 길이(예: 100자)로 자른다. (질문: `AskUserQuestion` 입력의 첫 질문 문장 / 승인 대기: `Notification` 입력의 `message` / 완료: `Stop` 입력의 `last_assistant_message` 첫 줄 / 오류로 멈춤: 고정 문구, 입력 필드가 확인되면 오류 요지) 확인: 각 이벤트를 일부러 일으켜 Windows 11에서 알림 1개씩 뜨는 것을 본다. — 반영 (`완료`는 응답마다, 결정 #2)
- NH-02. 중복 방지: AskUserQuestion이 `PreToolUse`와 `Notification`(`permission_prompt` 등) 양쪽에서 알림을 내는지 시험으로 확인하고, 한 상황에 알림이 하나만 뜨게 한다. `Stop`의 `stop_hook_active`가 true이면 알림을 내지 않는다. — 반영
- NH-03. Windows 구현: `"shell": "powershell"`(또는 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`)로 PowerShell 스크립트를 실행한다. (기본 shell은 Git Bash다) 입력 JSON은 `ConvertFrom-Json`으로 읽는다. 알림은 별도 설치 없이 띄우는 방식(WinRT 토스트 또는 `System.Windows.Forms` 풍선)으로 띄운다. stdin·출력의 한글이 cp949로 깨지지 않게 UTF-8로 처리한다. Windows PowerShell 5.1에서 동작해야 한다. 확인: Git Bash가 있는 환경과 없는 환경 모두에서 한글 제목·본문이 깨지지 않고 뜬다. — 일부 반영 — hook은 기본 shell(Git Bash)의 `notify.sh`에서 `powershell.exe -File`로 넘기고, Git Bash 없는 Windows는 지원하지 않음 (결정 #7) / 반영 — WinRT 토스트 (결정 #4)
- NH-04. macOS: 이번 범위에서 뺀다. macOS에서는 NH-07처럼 아무것도 하지 않고 exit 0으로 끝낸다. — 반영 (결정 #6)
- NH-05. 끄기 설정: Claude Code는 hook 하나만 끄는 방법이 없으므로 플러그인이 직접 스위치를 둔다. 환경 변수 `WORKFLOW_NOTIFY=off`이면 모든 알림을 끈다. (`WORKFLOW_CODEX=off`와 같은 방식) 이벤트별로 끌 수 있는 값(예: `WORKFLOW_NOTIFY_EVENTS=question,permission,error`)을 둘지는 4절에서 정한다. — 반영 — 이벤트별 값도 둔다 (결정 #3, #8)
- NH-06. 비대화형 실행: `claude -p` 같은 비대화형 실행에서는 알림을 내지 않는 것을 기본으로 한다. 가려내는 방법은 계획에서 정하고, 가려낼 수 없으면 README에 `WORKFLOW_NOTIFY=off`를 쓰라고 안내한다. (E2E 시험·CI에서 알림이 쌓이지 않게) — 반영 (가려내는 방법은 작업항목 1.1에서 확인)
- NH-07. 지원하지 않는 환경: macOS, Linux, WSL 안의 Claude, Windows 11이 아니거나 알림을 띄울 수 없는 환경에서는 아무것도 하지 않고 exit 0으로 끝낸다. — 반영 (WSL·클릭 이동 제외, 결정 #5)
- NH-08. 시험: 입력 JSON 읽기, 본문 자르기, escape, 끄기 설정 판단을 알림을 실제로 띄우지 않고 시험하는 스크립트를 `tools/` 아래에 둔다. 기존 `scripts-test` CI에 넣는다. (Windows에서 알림 처리, macOS·Linux에서 아무것도 하지 않는지) — 반영
- NH-09. 문서·배포: README에 알림 기능, 지원 범위(Windows 11만)와 알아 둘 것(방해 금지 모드에서는 보이지 않음), 끄는 방법을 적는다. `plugin.json`·`marketplace.json` 설명, CHANGELOG, 버전(1.25.0)을 고친다. — 반영

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-07 14:34:18 | plan · 대화 지시 | - | - | 작업 브랜치를 생성하고 작성해줘 | plan 실행 전에 `main`(fe99a0b)에서 `feat/notify-hook`을 만들어 요구사항 문서를 작성함. 브랜치 질문은 하지 않고 이 브랜치를 씀 (이번 plan만) |
| 2 | 2026-12-07 14:42:19 | plan | 응답 완료(Stop) 알림을 언제 띄울까요? | 30초 이상 걸린 응답만(추천) / 응답마다 / 60초 이상 걸린 응답만 | 응답마다 | `UserPromptSubmit` hook은 두지 않음 |
| 3 | 2026-12-07 14:42:19 | plan | 알림을 끄는 설정을 어떻게 둘까요? | 환경 변수로 전체만(추천) / 환경 변수로 전체 + 이벤트별 / 플러그인 userConfig 옵션 | 환경 변수로 전체 + 이벤트별 | `WORKFLOW_NOTIFY=off`, `WORKFLOW_NOTIFY_EVENTS=question,permission,error,done` |
| 4 | 2026-12-07 14:42:19 | plan | Windows 알림을 어떤 방식으로 띄울까요? | WinRT 토스트(추천) / 트레이 풍선 (Forms) | WinRT 토스트 | |
| 5 | 2026-12-07 14:42:19 | plan | WSL 안의 Claude 알림, 알림 클릭 시 터미널 창 이동을 이번 범위에 넣을까요? | 둘 다 뺌(추천) / WSL만 포함 / 클릭 이동만 포함 / 둘 다 포함 | 둘 다 뺌 | 사용자 질문 "Windows에서 알림을 클릭하면 powershell에 연결된 세션이 켜져?"에 원래 세션과 연결되지 않는다고 답한 뒤 다시 물음. 클릭했을 때 새 PowerShell 창이 뜨지 않고 알림만 닫히게 하는 것은 범위에 넣음 |
| 6 | 2026-12-07 14:42:19 | plan · 대화 지시 | - | - | 내용을 수정할게 MAC은 제외하고 Windows 11만 진행 | 요구사항 문서 범위·NH-04·NH-07·NH-08·NH-09를 Windows 11만으로 고친 뒤 커밋 (이후 계속) |
| 7 | 2026-12-07 14:44:56 | plan · 설계안 | 알림 hook을 어떤 구조로 만들까요? | A. bash 진입점(추천) / B. PowerShell 직접 실행 | A. bash 진입점 | 아래 설계안 비교 |
| 8 | 2026-12-07 14:47:54 | plan · 상세 설계 | 알림을 본인 PC에서만 켜려면 어떻게 할까요? | 기본 꺼짐, 개인 설정에서 켬(추천) / 기본 켜짐, 팀원이 각자 끔 / 플러그인에 넣지 않음 | 기본 켜짐, 팀원이 각자 끔 | 사용자 지시 "팀원에게 저장하지 말고 해당 PC에만 알림을 하고싶어"에 알림은 각 PC에서만 뜬다고 설명한 뒤 물음. #3의 끄기 설정은 그대로 |
| 9 | 2026-12-07 15:12:38 | do · 3.2 | code-review 지적 중 반영할 것 (1/2) | #1 stdin 비우기(추천) / #2 test.ps1 stderr 비동기(추천) / #3 대소문자 무시(추천) | #1, #2, #3 | 모두 이번 변경, nit |
| 10 | 2026-12-07 15:12:38 | do · 3.2 | code-review 지적 중 반영할 것 (2/2) | #4 마크다운 기호 정리(추천) / #5 cli에서만 알림 / #6 WSL bash 대비 | #4, #5 | #6은 계획서와 충돌(결정 #7), 발생 조건 없음(1.1에서 hook이 Git Bash로 실행됨). #5로 비대화형 판단(1.1·1.2)을 `CLAUDE_CODE_ENTRYPOINT`가 있고 `cli`가 아니면 알리지 않음으로 바꿈 |
| 11 | 2026-12-07 15:16:30 | do · DoD-3 | DoD-3 충족 여부 | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | |
| 12 | 2026-12-07 15:16:30 | do · DoD-4 | DoD-4 충족 여부 | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | |
| 13 | 2026-12-07 15:16:30 | do · DoD-5 | DoD-5 충족 여부 | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | |
| 14 | 2026-12-07 15:16:30 | do · DoD-6 | DoD-6 충족 여부 | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | |
| 15 | 2026-12-07 15:18:15 | do · DoD-7 | DoD-7 충족 여부 | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | |
| 16 | 2026-12-07 15:18:15 | do · DoD-8 | DoD-8 충족 여부 | 나중에 확인 ([ ] 유지)(추천) / 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 | 충족 — [V]로 표시 | 질문 시점에 이 실행에서는 push하지 않았음 |

### 설계안 비교
| 안 | 요약 | 변경 파일 | 장점 | 단점 / 리스크 | 작업량 | 성립 전제 |
|----|------|-----------|------|---------------|--------|-----------|
| A. bash 진입점 | hooks.json은 기본 shell로 `bash notify.sh <이벤트>`를 부른다. `notify.sh`가 OS·끄기 설정을 보고 Windows(Git Bash)면 `powershell.exe -File notify.ps1`로 넘기고, 아니면 바로 exit 0. `notify.ps1`이 JSON 읽기·토스트 | `hooks/hooks.json`, `hooks/notify.sh`, `hooks/notify.ps1`, `tools/notify-test/*`, CI, README 등 | macOS·Linux 사용자에게 오류 표시가 없음. 기존 스크립트의 Git Bash 전제(`run-bash.ps1`)와 같음. 끄기 판단을 세 OS CI에서 시험 | Windows에서 bash → powershell 두 단계 실행. Git Bash 없는 Windows는 알림 없음 | 중 | Windows에서 Claude Code hook이 Git Bash로 실행된다 |
| B. PowerShell 직접 실행 | hooks.json이 `powershell.exe -File notify.ps1 <이벤트>`를 바로 부른다 | `hooks/hooks.json`, `hooks/notify.ps1`, 시험, README 등 | 파일 하나, 한 단계 실행. Git Bash 유무와 상관없음 | macOS·Linux 사용자에게 이벤트마다 hook 실패(127)가 남고 `WORKFLOW_NOTIFY=off`로도 막지 못함 | 하 | macOS 사용자가 hook 실패를 감수한다 |

- C 없음: Node·Python 실행 — 두 OS에 기본 설치돼 있지 않아 2-E(외부 의존 없음)와 맞지 않음
- 선택: **A** — 플러그인을 macOS에서 쓰는 사람에게 오류가 남지 않고, 기존 스크립트 관례와 같다. (결정 #7)
- 선택하지 않은 안: B — macOS·Linux에서 이벤트마다 hook 실패가 남는다. Git Bash 없는 Windows 지원이 필요해지면 다시 검토한다.

## 3. 작업 범위
- 포함:
  - 플러그인 hook 설정(`hooks/hooks.json`)과 알림 스크립트(`notify.sh`, `notify.ps1`)
  - 이벤트 4개(질문·승인 대기·오류로 멈춤·완료) Windows 11 토스트, 클릭 시 새 창이 뜨지 않게 하기
  - 끄기 설정(`WORKFLOW_NOTIFY`, `WORKFLOW_NOTIFY_EVENTS`), 비대화형 실행 처리
  - 시험 스크립트와 `scripts-test` CI, E2E 시험 스크립트의 알림 끄기
  - README·CHANGELOG·버전 1.25.0
- 제외:
  - macOS 알림 (결정 #6)
  - WSL 안의 Claude 알림, 알림 클릭 시 터미널 창 이동 (결정 #5)
  - Git Bash 없는 Windows (결정 #7)
  - 응답 시간으로 완료 알림 거르기 (결정 #2)

## 4. 영향 범위 (관련 파일/모듈)
- `plugins/workflow/hooks/hooks.json` - 새 파일. `PreToolUse`(matcher `AskUserQuestion`)·`Notification`(matcher `permission_prompt`)·`StopFailure`·`Stop`에 `notify.sh`를 `async`로 건다. 플러그인 기본 위치라 `plugin.json`에 경로를 적지 않는다
- `plugins/workflow/hooks/notify.sh` - 새 파일. OS 판별, `WORKFLOW_NOTIFY`·`WORKFLOW_NOTIFY_EVENTS` 판단, `powershell.exe`로 넘기기. 항상 exit 0. LF(`.gitattributes`의 `*.sh`)
- `plugins/workflow/hooks/notify.ps1` - 새 파일. hook 입력 JSON 읽기, 제목·본문 만들기, Windows 11·비대화형 판단, WinRT 토스트. UTF-8 BOM으로 저장 (PowerShell 5.1이 한글을 읽도록. `run-bash.ps1`과 같음)
- `tools/notify-test/test.sh` - 새 파일. `notify.sh` 시험 (가짜 powershell, 세 OS)
- `tools/notify-test/test.ps1` - 새 파일. `notify.ps1`(dry-run)·`hooks.json` 시험 (Windows). UTF-8 BOM
- `.github/workflows/scripts-test.yml` - `push.paths`에 `plugins/workflow/hooks/**`·`tools/notify-test/**`를 넣고 두 시험 단계를 더한다
- `tools/flow-test/run.sh:19`, `tools/flow-test/init-run.sh:40` - `export WORKFLOW_NOTIFY=off`를 더한다. (`claude -p --plugin-dir`로 이 플러그인을 불러오므로 E2E 시험 중 알림이 뜨지 않게)
- `README.md` - 알림 hook 절 추가, `공통 파일` 표·시험 안내·`스크립트 CI` 줄 갱신
- `CHANGELOG.md` - `[1.25.0]` 절 추가
- `plugins/workflow/.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` - 버전 1.25.0, 설명에 알림 hook 추가

## 5. 작업 항목

### Phase 1. 알림 hook 구현 — 완료 (100%)
- [V] 1.1 hook 입력·환경 확인 (코드 변경 없음): 저장소 밖 임시 디렉터리에 입력 기록용 임시 플러그인을 만든다. (`UserPromptSubmit`·`Stop`·`StopFailure`·`Notification`·`PreToolUse` matcher `AskUserQuestion`마다 stdin JSON과 `CLAUDE_`로 시작하는 환경 변수를 파일로 남기는 hook) `claude -p --plugin-dir <임시 플러그인> "한 줄로 답해"`를 실행해 `Stop`이 비대화형에서도 발생하는지, `Stop` 입력의 `cwd`·`last_assistant_message`·`stop_hook_active`, 비대화형을 가릴 값(`CLAUDE_CODE_ENTRYPOINT` 등 환경 변수나 입력 필드)을 확인한다. 결과로 1.2의 비대화형 판단 방식을 정하고 `8. 작업 이력`에 남긴다. 임시 파일은 확인 뒤 지운다
- [V] 1.2 `notify.ps1` 구현, `tools/notify-test/test.ps1` 추가
  - 인자는 이벤트 이름(`question`·`permission`·`error`·`done`). stdin을 UTF-8로 읽어(`[Console]::OpenStandardInput()` + UTF-8 StreamReader) `ConvertFrom-Json`. 모든 예외를 잡아 exit 0
  - 아무것도 하지 않고 끝내는 경우: 모르는 이벤트 / JSON이 깨짐 / Windows 빌드 22000 미만(Windows 11 아님. 시험용 `WORKFLOW_NOTIFY_BUILD`로 바꿀 수 있음) / `done`에서 `stop_hook_active`가 true / 1.1에서 정한 비대화형 실행
  - 제목: `<폴더 이름> · <종류>`. 폴더는 입력 `cwd`의 마지막 이름, 없으면 `CLAUDE_PROJECT_DIR`, 둘 다 없으면 `Claude Code`. 종류는 `질문`·`승인 대기`·`오류로 멈춤`·`완료`
  - 본문: `question` → `tool_input.questions[0].question` / `permission` → `message` / `done` → `last_assistant_message`의 첫 번째 빈 줄 아닌 줄 / `error` → `API 오류로 응답이 멈췄습니다` (1.1·구현 중 오류 필드가 확인되면 `: <요지>`). 값이 없으면 종류별 기본 문구(`Claude가 질문했습니다`·`승인을 기다립니다`·`응답을 마쳤습니다`). 줄바꿈·연속 공백은 한 칸으로 바꾸고, 100자를 넘으면 99자 + `…`. 서로게이트 쌍을 가르지 않는다
  - 토스트: WinRT `ToastNotificationManager`, Windows PowerShell의 AppUserModelID. 제목·본문은 XML 텍스트 노드로 넣어(문자열로 XML을 조립하지 않음) `<`·`&`·`"`가 그대로 보이게 한다. 클릭해도 새 PowerShell 창이 뜨지 않게 활성화 방식을 둔다
  - `WORKFLOW_NOTIFY_DRYRUN=1`이면 토스트 대신 `제목<TAB>본문` 한 줄을 UTF-8로 출력한다 (시험용)
  - 시험 (`WORKFLOW_NOTIFY_DRYRUN=1`): 네 이벤트 정상 입력 → 제목·본문 / 한글·`"`·`<`·`&`·줄바꿈이 든 본문 → 깨지지 않고 한 줄 / 본문 100자 → 그대로, 101자 → 99자 + `…` / 100자 경계에 이모지(서로게이트 쌍) → 쌍이 갈리지 않음 / 필드 없음 → 기본 문구 / `cwd` 없음 → `CLAUDE_PROJECT_DIR` → `Claude Code` / JSON 깨짐·빈 입력·모르는 이벤트 → 출력 없음, 종료 코드 0 / `stop_hook_active: true` → 출력 없음 / `WORKFLOW_NOTIFY_BUILD=19045` → 출력 없음, `22000` → 출력 / 1.1에서 정한 비대화형 값 → 출력 없음
- [V] 1.3 `notify.sh` 구현, `tools/notify-test/test.sh` 추가
  - `uname -s`(시험용 `WORKFLOW_NOTIFY_OS`)가 `MINGW*`·`MSYS*`·`CYGWIN*`이 아니면 exit 0 (macOS·Linux·WSL)
  - `WORKFLOW_NOTIFY`가 `off`면 exit 0. `WORKFLOW_NOTIFY_EVENTS`가 비어 있지 않고 쉼표 목록(앞뒤 공백 무시)에 이벤트가 없으면 exit 0. 빈 값이면 전체. 이벤트 인자가 없거나 네 값이 아니면 exit 0
  - powershell 명령(시험용 `WORKFLOW_NOTIFY_POWERSHELL`, 기본 `powershell.exe`)이 없으면 exit 0. 있으면 `-NoProfile -NonInteractive -ExecutionPolicy Bypass -File <notify.ps1 Windows 경로(cygpath -w, 없으면 그대로)> <이벤트>`로 stdin을 그대로 넘겨 실행하고, 종료 코드와 상관없이 exit 0
  - macOS 기본 bash 3.2·BSD 도구에서 동작 (README `공통 파일`의 규칙)
  - 시험 (가짜 powershell이 인자·stdin을 파일에 남김): `WORKFLOW_NOTIFY_OS=Darwin`·`Linux` → 가짜가 불리지 않고 종료 코드 0 / `MINGW64_NT-10.0` → 불림, 인자 `-File … question`, 한글 stdin이 그대로 / `WORKFLOW_NOTIFY=off` → 안 불림 / `WORKFLOW_NOTIFY_EVENTS=question,done`에서 `permission` → 안 불림, `done` → 불림 / `WORKFLOW_NOTIFY_EVENTS=' question , done '`에서 `done` → 불림 / `WORKFLOW_NOTIFY_EVENTS=` (빈 값) → 불림 / 이벤트 `foo`·없음 → 안 불림 / 가짜가 종료 코드 3 → `notify.sh`는 0 / powershell 명령 없음 → 0
- [V] 1.4 `hooks/hooks.json` 작성: `{"hooks": {...}}`로 감싸고 네 이벤트에 `bash "${CLAUDE_PLUGIN_ROOT}/hooks/notify.sh" <이벤트>`, `"async": true`, `"timeout": 30`. (`PreToolUse` matcher `AskUserQuestion` → `question`, `Notification` matcher `permission_prompt` → `permission`, `StopFailure` → `error`, `Stop` → `done`) `test.ps1`에 hooks.json 시험을 더한다: JSON으로 읽힘, 최상위 `hooks`, 네 이벤트와 matcher, 각 명령의 이벤트 이름, `async`가 true

### Phase 2. 시험 연결과 배포 문서 — 완료 (100%)
- [V] 2.1 `scripts-test.yml`에 `push.paths`(`plugins/workflow/hooks/**`, `tools/notify-test/**`)와 단계 `notify.sh`(세 OS, `bash tools/ci-run.sh tools/notify-test/test.sh`)·`notify.ps1 (Windows)`(`powershell -NoProfile -ExecutionPolicy Bypass -File tools/notify-test/test.ps1`)를 더한다. `tools/flow-test/run.sh`·`init-run.sh`에 `export WORKFLOW_NOTIFY=off`를 더한다
- [V] 2.2 README에 알림 hook 절(이벤트 4개와 제목·본문, Windows 11·Git Bash 필요, 기본 켜짐, 끄는 방법: `~/.claude/settings.json`(개인)·프로젝트 `.claude/settings.json`의 `env`에 `WORKFLOW_NOTIFY=off`·`WORKFLOW_NOTIFY_EVENTS`, 비대화형 실행, 방해 금지 모드·Windows 알림 설정에서 Windows PowerShell 알림이 꺼져 있으면 보이지 않음)을 넣고 `공통 파일` 표·시험 안내·`스크립트 CI` 줄을 고친다. `plugin.json`·`marketplace.json`(두 곳) 버전 1.25.0과 설명, CHANGELOG `[1.25.0]` 절(기본 켜짐과 끄는 방법 포함)

### Phase 3. 코드 정리 및 리뷰 — 완료 (100%)
- [V] 3.1 `/simplify`로 변경 코드 정리
- [V] 3.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영

## 6. 완료 기준 (Definition of Done)
- [V] DoD-1 `notify.sh`가 macOS·Linux에서 powershell을 부르지 않고 0으로 끝나고, `WORKFLOW_NOTIFY=off`·`WORKFLOW_NOTIFY_EVENTS`에 따라 넘기거나 넘기지 않으며, 항상 0으로 끝난다 (확인: 명령 bash tools/notify-test/test.sh)
- [V] DoD-2 `notify.ps1`이 네 이벤트의 제목·본문을 만들고 자르기·특수문자·빈 값·깨진 입력·Windows 11 판단·`stop_hook_active`·비대화형을 처리하며, `hooks.json`이 네 이벤트를 `async`로 건다 (확인: 명령 powershell -NoProfile -ExecutionPolicy Bypass -File tools/notify-test/test.ps1)
- [V] DoD-3 Windows 11에서 플러그인을 로컬 경로로 설치하고(`/plugin marketplace add <저장소 경로>`, `/reload-plugins`) AskUserQuestion 질문·권한 승인 대기·응답 완료마다 토스트가 뜨고, 제목에 폴더 이름과 종류가 있으며 한글이 깨지지 않는다 (확인: 사용자)
- [V] DoD-4 AskUserQuestion 질문 한 번에 토스트가 하나만 뜬다 (NH-02) (확인: 사용자)
- [V] DoD-5 토스트를 클릭해도 새 PowerShell 창이 뜨지 않는다 (확인: 사용자)
- [V] DoD-6 `~/.claude/settings.json`의 `env`에 `WORKFLOW_NOTIFY=off`를 넣고 재시작하면 토스트가 뜨지 않고, `WORKFLOW_NOTIFY_EVENTS=question`이면 질문 토스트만 뜬다 (확인: 사용자)
- [V] DoD-7 1.1에서 비대화형을 가릴 값을 찾았으면 `claude -p` 실행에서 토스트가 뜨지 않고, 찾지 못했으면 README에 `claude -p`에서는 `WORKFLOW_NOTIFY=off`를 쓰라는 안내가 있다 (확인: 사용자)
- [V] DoD-8 push한 뒤 `scripts-test` CI가 Ubuntu·macOS·Windows에서 통과한다 (확인: 사용자)
- [V] DoD-9 버전 1.25.0이 `plugin.json`·`marketplace.json`(두 곳)·CHANGELOG에 같게 있다 (확인: 명령 grep -n "1.25.0" plugins/workflow/.claude-plugin/plugin.json .claude-plugin/marketplace.json CHANGELOG.md)

## 7. 리스크 및 고려사항
- **AskUserQuestion 중복**: AskUserQuestion이 `Notification`(`permission_prompt` 등)도 내는지 공식 문서로 확인하지 못했다. 내지 않는다는 전제로 `PreToolUse`에만 건다. DoD-4에서 두 개가 뜨면 `notify.ps1`의 `permission`에서 AskUserQuestion 관련 메시지를 건너뛰는 항목을 더한다.
- **비대화형 구분 (1.1)**: 전제는 hook 환경 변수나 입력으로 `claude -p`를 가릴 수 있다는 것이다. 가릴 수 없으면 `notify.ps1`의 비대화형 처리를 빼고 README 안내(NH-06)와 E2E 스크립트의 `WORKFLOW_NOTIFY=off`(2.1)로 대신한다. `Stop`이 `claude -p`에서 발생하지 않으면 비대화형 처리는 필요 없다.
- **`StopFailure` 입력**: 오류 요지를 담은 필드를 확인하지 못했다. 고정 문구를 기본으로 하고, 확인되면 요지를 붙인다. API 오류를 일부러 일으키기 어려워 실제 토스트 확인은 DoD-3에서 빼고 DoD-2 시험으로 갈음한다.
- **Git Bash 없는 Windows** (결정 #7): hook이 PowerShell에서 실행되어 `bash`를 찾지 못하거나 WSL의 `bash`(System32)가 잡힌다. Windows 경로를 읽지 못해 hook 실패로 끝나고 작업은 막히지 않는다. README에 Git Bash가 필요하다고 적는다.
- **기본 켜짐** (결정 #8): 이 버전으로 업데이트한 팀원 PC에도 그 팀원 자신의 작업 알림이 뜨기 시작한다. 알림은 각 PC에서만 뜨고 다른 PC로 가지 않는다. CHANGELOG·README에 끄는 방법을 눈에 띄게 적는다.
- **완료 알림 빈도** (결정 #2): `Stop`은 응답마다 발생해 짧은 답에도 알림이 온다. `WORKFLOW_NOTIFY_EVENTS`에서 `done`을 빼 끌 수 있다.
- **알림 본문 노출**: 응답 첫 줄·질문 문장이 화면 구석에 보인다. 화면 공유 중에는 노출될 수 있다. README에 적는다.
- **보낸 곳 표시**: Windows PowerShell의 AppUserModelID를 쓰므로 토스트의 보낸 곳이 `Windows PowerShell`로 보이고, Windows 설정에서 그 앱의 알림이 꺼져 있으면 보이지 않는다. 클릭 시 동작은 활성화 방식에 따라 다를 수 있어 DoD-5에서 확인한다. 새 창이 뜨면 1.2에서 다른 활성화 방식을 시험한다.
- **실행 비용**: Windows에서 이벤트마다 bash와 PowerShell 프로세스가 하나씩 뜬다. `async`라 Claude는 기다리지 않는다.
- **하위 호환**: 기존 커맨드·스크립트·계획서 형식은 바뀌지 않는다. 계획서 템플릿 변경 없음.
- **대화형 CLI에서만 알림** (결정 #10): `CLAUDE_CODE_ENTRYPOINT`가 `cli`가 아니면(VS Code 확장·데스크톱 앱·`claude -p`·SDK) 알리지 않는다. 그 실행은 자체 알림을 쓴다. 이 값이 없는 예전 버전은 알린다. Claude Code가 터미널 실행의 진입점 값을 바꾸면 알림이 멈추므로 DoD-3에서 확인한다.

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-07 14:44:56 | 계획 | 작업계획서 생성 (Phase 3개, 작업항목 8개, 완료 기준 9개) · 리뷰 권장: 없음 |
| 2026-12-07 14:51:21 | do 시작 | 범위: 전체 / 브랜치: feat/notify-hook / 기준 커밋: 87bc19f / 진행률 0% (0/17) / 시작 전 미커밋 변경 1개(ai-work/tests/261203_usecase_input_run_findings.md, 커밋에서 뺌) / 미결 없음 / 기준 상태: 대상 시험(tools/notify-test)은 이번에 새로 만듦 |
| 2026-12-07 14:52:03 | 항목 | 1.1 완료 — claude -p에서도 Stop 발생(입력: cwd·last_assistant_message·stop_hook_active=false 확인). 비대화형 판단: CLAUDE_CODE_ENTRYPOINT가 sdk로 시작(claude -p는 sdk-cli, 대화형은 cli). CLAUDE_CODE_SESSION_ATTENDED는 부모 값을 물려받아 쓰지 않음. hook은 Git Bash(MINGW64)로 실행됨. 임시 파일 삭제 |
| 2026-12-07 14:55:36 | 항목 | 1.2 완료 — notify.ps1(비대화형: CLAUDE_CODE_ENTRYPOINT가 sdk*, 클릭: activationType=background, error 이벤트는 입력에 error 문자열이 있으면 요지로 붙임 — 필드는 미확인이라 없으면 고정 문구)과 test.ps1 추가. 검증: test.ps1 통과 28건, 이 PC(빌드 26300)에서 실제 토스트 호출 오류 없음 |
| 2026-12-07 14:56:44 | 항목 | 1.3 완료 — notify.sh와 test.sh 추가. 검증: test.sh 통과 18건, Windows 경로로 부른 notify.sh → 실제 powershell 실행 종료 코드 0 |
| 2026-12-07 14:57:37 | 항목 | 1.4 완료 — hooks.json(네 이벤트, async, timeout 30)과 test.ps1 hooks.json 시험 추가. 검증: test.ps1 통과 35건, claude plugin validate 통과(경고는 라이선스 파일 없음뿐) |
| 2026-12-07 14:57:37 | Phase | Phase 1 완료 (4/4) |
| 2026-12-07 14:58:09 | 항목 | 2.1 완료 — scripts-test.yml에 push.paths 2개와 notify.sh(세 OS)·notify.ps1(Windows) 단계 추가, flow-test run.sh·init-run.sh에 WORKFLOW_NOTIFY=off. 검증: bash -n, ci-run.sh로 test.sh 통과 18건 |
| 2026-12-07 14:59:16 | 항목 | 2.2 완료 — README 알림 hook 절(이벤트 표, 지원 범위, 비대화형, 보이지 않을 때, 끄기)·공통 파일 표·시험 안내·스크립트 CI 줄, plugin.json·marketplace.json 1.25.0과 설명, CHANGELOG [1.25.0]. 검증: JSON 읽기, claude plugin validate 통과 |
| 2026-12-07 14:59:16 | Phase | Phase 2 완료 (2/2) |
| 2026-12-07 15:01:42 | 항목 | 3.1 완료 — simplify: notify.sh 값싼 확인(WORKFLOW_NOTIFY·비대화형·이벤트 목록)을 uname 앞으로, 비대화형 판단을 notify.sh에도 두어 powershell 실행 전에 끝냄, 이벤트 목록 판단을 trim·배열 대신 쉼표 case로, 경로 계산에서 cd·dirname 제거(Windows 경로면 cygpath 생략), test.sh run()·called/notcalled 중복 제거와 비대화형 시험 2건 추가. 미반영: flow-test의 WORKFLOW_NOTIFY=off 제거(작업항목 2.1이 정한 것), Get-FolderName의 Split-Path(경로 문자 오류 위험, 효과 작음), uname 대신 OSTYPE(시험용 WORKFLOW_NOTIFY_OS와 맞추기 위해 유지). 검증: test.sh 20건·test.ps1 35건 통과 |
| 2026-12-07 15:13:04 | 계획 변경 | 결정 #10(code-review #5)으로 비대화형 판단을 대화형 CLI(CLAUDE_CODE_ENTRYPOINT=cli 또는 값 없음)에서만 알림으로 바꿈. 7. 리스크에 1줄 추가 |
| 2026-12-07 15:13:04 | 항목 | 3.2 완료 — code-review: 지적 6건, 반영 5건(#1 일찍 끝낼 때 stdin 비우기, #2 test.ps1 stdout·stderr 비동기 읽기, #3 WORKFLOW_NOTIFY·EVENTS 대소문자 무시, #4 완료 본문 마크다운 기호 정리, #5 대화형 CLI에서만 알림) (미반영: #6 hooks.json WSL bash — 결정 #7, 1.1에서 Git Bash 실행 확인). README·CHANGELOG 문구 갱신. 검증: test.sh 27건·test.ps1 40건 통과(stdin 시험은 비우기를 빼면 실패함을 확인), 실제 토스트 호출 종료 코드 0 |
| 2026-12-07 15:13:04 | Phase | Phase 3 완료 (2/2) |
| 2026-12-07 15:14:02 | 항목 | DoD-1 확인 — bash tools/notify-test/test.sh 통과 27건 |
| 2026-12-07 15:14:02 | 항목 | DoD-2 확인 — test.ps1 통과 40건 |
| 2026-12-07 15:14:02 | 항목 | DoD-9 확인 — plugin.json·marketplace.json 두 곳·CHANGELOG에 1.25.0 |
| 2026-12-07 15:18:35 | 항목 | DoD-3 확인 — 사용자 확인 |
| 2026-12-07 15:18:35 | 항목 | DoD-4 확인 — 사용자 확인 |
| 2026-12-07 15:18:35 | 항목 | DoD-5 확인 — 사용자 확인 |
| 2026-12-07 15:18:35 | 항목 | DoD-6 확인 — 사용자 확인 |
| 2026-12-07 15:18:35 | 항목 | DoD-7 확인 — 사용자 확인 |
| 2026-12-07 15:18:35 | 항목 | DoD-8 확인 — 사용자 확인 |
| 2026-12-07 15:18:36 | do 종료 | 완료 8건(1.1~3.2), 남음 0건, 완료 기준 9/9 / 변경 파일 12개 / test.sh 27건·test.ps1 40건 통과, claude plugin validate 통과 / 계획 변경 1건, 결정 8건 추가(#9~#16) / 커밋 5회 / 미커밋: 없음 |
