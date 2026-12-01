# workflow 커맨드 사이 넘겨주기 보완

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-01 23:11:22 |
| 작업 브랜치 | `fix/flow-handoff` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/26) |
| 최종 갱신 | 2026-12-01 23:11:22 |

## 진행률

`[□□□□□□□□□□] 0%`

> **진행 관리 규칙** — 이 계획서로 작업하는 사람과 AI는 아래를 지킨다.
> - 표기: `[ ]` 작업항목(대기) · `[~]` 진행중 · `[V]` 작업완료
> - 항목에 착수하면 즉시 `[ ]` → `[~]`, 끝나면 즉시 `[~]` → `[V]`로 바꾼다. 여러 항목을 몰아서 한꺼번에 갱신하지 않는다. (예외: 아래 병렬 그룹은 함께 착수할 때 한 번에 `[~]`로 바꾼다. `[V]`는 항목마다 따로 바꾼다)
> - 같은 Phase에서 끝에 `(병렬 A)`처럼 같은 표시가 붙은 항목은 서로의 결과를 쓰지 않고, 고칠 파일(항목 아래 `파일:` 줄)이 겹치지 않으며, 복잡도(`복잡도:` 줄)가 `중` 이상이어서 동시에 구현한다. 표시가 없는 항목은 순서대로 한다. 항목을 추가·분할·병합·취소하거나 고칠 파일·복잡도가 바뀌면 표시와 두 줄을 다시 맞추고, 그룹에 항목이 하나만 남거나 복잡도가 `하`가 되면 표시를 뗀다.
> - 항목 상태를 바꿀 때마다 상단 표의 작업상태·전체진행률·최종 갱신, 진행률 바, 해당 Phase 제목의 상태/진행률을 함께 고친다.
> - 전체진행률 = `[V]` 수 ÷ 체크 항목 수(5. 작업 항목 + 6. 완료 기준) × 100, 소수점 버림. 진행률 바는 10%당 `■` 1칸.
> - 작업상태: 대기(`[V]`·`[~]` 모두 0개) / 완료(모든 항목 `[V]`) / 진행(그 외)
> - 이 계획서로 하는 모든 작업(리뷰, 구현, usecase 작성·실행)은 상단 표의 `작업 브랜치`에서 한다. 작업 브랜치를 바꾸면 표의 값을 고치고 `8. 작업 이력`에 구분 `계획 변경`으로 남긴다.
> - 커밋은 상단 표의 `커밋 방식`을 따른다. `자동`은 정해진 시점에 묻지 않고 커밋하고, `확인`은 시점마다 묻고, `끝에 한꺼번에`는 각 커맨드가 끝날 때만 묻는다. 값이 없으면 `확인`으로 본다. push는 하지 않는다.
> - 상단 표의 `이슈`는 이 작업의 이슈 트래커 키(`#1234`, `PROJ-123`)와 URL이다. 없으면 `-`(행이 없는 예전 계획서도 `-`로 본다). 키가 있으면 이 계획서로 하는 모든 커밋의 메시지 본문 끝 `Plan:` 줄 바로 앞에 `Refs: <키>` 줄을 넣는다. (Redmine은 `refs #번호`, Jira는 키로 커밋을 이슈에 잇는다)
> - `자동`은 작업 브랜치에서 예외 상황도 묻지 않고 처리한 뒤 한 줄로 알린다: 검증이 끝나지 않은(`[~]`) 변경이나 남은 테스트 실패가 섞이면 커밋을 다음 시점으로 미루고, 작업 시작 전부터 미커밋 변경이 있던 파일과 비밀값 파일(`.env`, 키·인증서 파일 등)은 각 커맨드가 정한 대로 빼거나 넣고, 커밋 훅이 실패하면 고칠 수 있을 때 고쳐 한 번 다시 커밋한다. 작업 브랜치가 기본 브랜치이거나 usecase를 작업 브랜치가 아닌 브랜치에서 실행했으면 커밋 전에 묻는다.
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
> - 결정이 바뀌면 새 행을 추가하고 `비고`에 `#n 변경`을 쓴다. 이전 행은 그대로 둔다.
> - 기록이 잘못됐으면(질문·선택을 잘못 옮김 등) 그 행을 고치지 말고 새 행을 추가한다. `단계`는 원래 행과 같게, `선택`에 바른 내용을, `비고`에 `#n 정정`을 쓴다.
> - 여러 개를 고르는 질문은 `선택`에 고른 것을 모두 `, `로 이어 쓰고(예: `#1, #3`), 하나도 고르지 않았으면 `없음`으로 쓴다.
> - 지금 정하지 못한 사항은 추측으로 채우지 말고 그 자리(결정 사항의 `선택` 칸, 작업항목·리스크 줄 끝 등)에 `(미결)`을 붙인다. `workflow-do`는 시작 전에 이것을 찾아 확정한다. 확정되면 본문의 `(미결)`은 확정 내용으로 바꾸고, 결정 사항은 기존 행을 두고 새 행(`비고`에 `#n 확정`)을 추가한다.
> - 표 칸 안의 `|`는 `\|`로 쓴다. (그대로 쓰면 표가 깨진다)
> - **민감정보**: 이 문서 어디에도(요구사항 원문, 결정·이력 표 포함) 비밀번호·API 키·토큰·개인 키, 계정이 든 접속 문자열, 실제 개인정보(주민등록번호·전화번호·이메일·주소 등), 실제 고객·운영 데이터를 쓰지 않는다. 원문을 옮길 때도 그 값만 `<민감정보: 종류>`로 바꾸고 나머지는 그대로 둔다. (예: `관리자 비밀번호를 <민감정보: 비밀번호>로 초기화`) 지어낸 예시 값, 역할 이름, 형식 설명(`010-XXXX-XXXX`)은 해당하지 않는다.
> - `8. 작업 이력`: 구분은 `계획` · `리뷰` · `do 시작` · `항목` · `Phase` · `계획 변경` · `do 중단` · `do 종료` · `usecase` 중 하나를 쓴다. 항목이 `[V]`가 될 때마다 `항목` 행을 추가한다.

## 1. 요구사항
> @ai-work/requirements/workflow-flow-handoff-fixes.md

- init부터 usecase-do·status까지의 E2E와 Codex 교차 검증에서 드러난 **커맨드 사이 넘겨주기** 문제(P1~P13)를 고친다. init 결과가 실제 작업 브랜치까지 이어지게 하고(HF-01), Bash 도구가 없는 Windows 세션에서도 스크립트를 한 가지 방법으로 실행하며(HF-02, 래퍼 `scripts/run-bash.ps1`, 결정 #4), 계획이 끝났을 때 PR 초안·다음 커맨드·회귀·미결 판정이 실제 상태와 맞게 한다(HF-03~HF-12).

### 요구사항 문서
`ai-work/requirements/workflow-flow-handoff-fixes.md` (2026-12-01 23:01:44에 읽음, 커밋 `fd67a8b`)
- HF-01. **init → plan 넘겨주기** (P1) — 반영
  - init 완료 보고 끝에 마지막 줄 규칙을 둔다. 새 브랜치에 커밋했으면 본문에 "기본 브랜치에 합친 뒤 plan을 시작한다"를 적는다. 다음 커맨드는 `/workflow:workflow-plan <요구사항>`이다.
  - plan 1단계 기준 브랜치 질문: 현재 브랜치에만 있고 기본 브랜치에 합쳐지지 않은 커밋이 init 산출물(`.claude/workflow-init.yaml`, `.claude/rules/workflow/`, CLAUDE.md `## 명령`·`## git`)만 바꾼 것이면, `기본 브랜치 기준`을 고를 때 그 파일이 작업 브랜치에서 빠진다는 것을 질문 본문에 적는다. 추천은 `현재 브랜치 기준`으로 바꾼다. (init 커밋이 PR에 함께 들어간다는 것도 적는다)
  - status: 기록 파일 `.claude/workflow-init.yaml`이 현재 브랜치에 없고 다른 로컬 브랜치에만 있으면 알림 한 줄을 적는다. — 반영 (결정 #2)
  - 확인: init 직후 plan을 추천안대로 실행하면 작업 브랜치에 CLAUDE.md와 규칙 파일이 있다.
- HF-02. **Bash 도구가 없을 때** (P2) — 반영 — 공통 절차는 래퍼 스크립트 `scripts/run-bash.ps1`로 둔다 (결정 #4)
  - `plan-progress.sh`·`run.sh`를 부르는 모든 커맨드가 같은 절차를 가리키게 한다. 절차: Bash 도구가 있으면 그것. 없으면 PowerShell에서 `git --exec-path` 기준 Git 설치 경로의 `bin\bash.exe`(또는 `usr\bin\bash.exe`)를 찾고, 없으면 `Get-Command bash -All` 중 `System32`·`WindowsApps`가 아닌 것을 쓴다. 모두 없으면 지금처럼 `bash 없음` 처리.
  - review의 Codex 단계는 Bash 도구가 없다는 이유만으로 건너뛰지 않는다. 위 절차로도 bash를 찾지 못했을 때만 `Git Bash 없음`으로 건너뛴다.
  - 확인: Bash 도구가 없는 `claude -p` 세션에서 plan·do가 한 번에 스크립트를 실행한다.
- HF-03. **완료 후 PR 초안** (P3): usecase-do가 원본 계획서의 마지막 완료 기준을 반영해 작업상태가 `완료`가 되면, `workflow-do`의 PR 본문 초안 형식으로 초안을 다시 보여 준다. (usecase 결과 줄과 완료 기준 수를 채운다) — 반영
- HF-04. **review의 동적 확인** (P4, P6) — 반영 (결정 #1)
  - review는 지적 근거를 소스·문서로 확인한다. 서버·브라우저를 띄우는 동적 확인은 하지 않는다. 소스로 확인할 수 없는 동작은 지적에 `(동작 미확인)`을 붙이고 질문 본문에도 적는다.
  - 확인되지 않은 동작을 전제로 사용자에게 선택을 요구하지 않는다. 전제가 확인되지 않았으면 그 사실을 선택지 설명에 적는다.
- HF-05. **비대화형 review의 Codex** (P5): 비대화형으로 질문 목록을 내고 멈출 때, Codex를 보낼 수 있는 환경(codex 명령 있음, `WORKFLOW_CODEX`가 `off` 아님)이면 질문 목록에 `Codex 교차 리뷰도 보낼지(외부 전송)`를 넣는다. 대화로 명시적 동의를 받으면 그 리뷰에서 보낸다. "추천안대로" 같은 일반 답은 동의로 보지 않는다. — 반영
- HF-06. **정리 UC 구조** (P7) — 반영
  - usecase-plan: 테스트 데이터 정리는 데이터를 만든 UC별로 정리할 수 있게 쓴다. (UC 끝 `(정리)` 단계, 또는 정리 UC의 단계마다 대상 UC를 적어 그 UC가 실제로 만든 데이터만 지움) 완료 보고의 선행 관계 설명은 문서의 `선행:`과 같게 쓴다.
  - usecase-do: 유형 `정리` UC는 선행 UC가 일부 미통과여도 실행한다. 지울 대상이 화면에 없으면 그 단계는 `[V]`(`→ 실제: 대상 없음`)로 둔다.
- HF-07. **일회성 지시의 범위** (P8): 결정 사항에 대화 지시를 기록할 때 `비고`에 적용 범위(`이번 <커맨드>만` / `이후 계속`)를 적는다. 뒤 커맨드는 `이번 … 만`인 지시를 제약으로 읽지 않는다. 범위를 알 수 없으면 `이번 <커맨드>만`으로 본다. — 반영
- HF-08. **usecase 실행 견고성** (P9) — 반영
  - runner가 확인 창을 연 채 `확인 필요`로 돌려주면 메인은 console 조회를 답을 받아 창을 닫은 뒤로 미룬다.
  - agent가 결과 없이 끊겨 `[~]` 단계가 남았을 때, 그 단계가 상태를 바꾸는 동작(click·type 제출·dialog accept·upload)이면 다시 실행하기 전에 화면·network로 실행 여부를 확인하고, 구별할 수 없으면 묻는다. (비대화형이면 실행하지 않고 `[ ]`로 둔다)
  - 준비 5번에서 서비스를 띄운 뒤 준비 중 중단하면(다른 서비스 시간 초과 포함) 종료 처리 2의 서버 끄기 규칙을 거친다.
- HF-09. **roadmap·status 판정** (P10) — 반영
  - roadmap 현황: `상태`가 `취소`로 시작하는 업무는 계획서 찾기·상태 바로잡기·다음 커맨드 판정에서 뺀다.
  - status·roadmap 회귀: 같은 원본 계획서의 usecase 문서가 여럿이면, 다른 문서의 `5. 작업 이력`에 `이전 문서: <경로>`로 가리켜진 문서는 회귀·다음 커맨드 판정에서 뺀다.
- HF-10. **기준 맞추기** (P11) — 반영
  - status의 미결 세기를 do 준비 3번과 같은 표현·섹션으로 맞춘다. (`미정`·`TBD`·`확인 필요`·`결정 필요`·`추후 결정`, 리뷰 조치 `미결`·`보류`)
  - roadmap 다음 커맨드의 usecase 분기를 status와 같은 매핑 대조로 바꾼다.
  - status의 회귀 판정에서 그 UC의 마지막 실행이 `브랜치 불일치`이면 세지 않는다.
  - usecase-do 반영 직전에 원본 DoD의 `(확인: …)`가 아직 `usecase`인지 확인한다. 아니면 반영하지 않고 완료 보고에 알린다.
- HF-11. **`plan-progress.sh` 상태 꼬리 판정** (P12): 마지막 ` — ` 뒤가 정확히 `<상태>( <한 단어 이상의 설명>)? (<n>%)` 형식이고 상태 단어 뒤가 공백이나 `(`일 때만 꼬리로 본다. `완료율 계산 (100%)`처럼 상태 단어로 시작하는 이름은 꼬리가 아니다. `tools/plan-progress-test/test.sh`에 이 사례를 더한다. — 반영
- HF-12. **그 밖의 정합성** (P13) — 반영
  - plan 브랜치 후보: CLAUDE.md `## git`의 브랜치 형식이 있으면 그것을 먼저 따르고, 없으면 기존 브랜치 관례, 그다음 기본 형식.
  - review의 요구사항 문서 커밋 분기에도 detached HEAD 예외(커밋 전에 묻기)를 적용한다.
  - status 브랜치 목록: 원격 추적 브랜치가 같은 이름의 로컬 브랜치보다 앞서 있으면(`git rev-list --count <로컬>..<원격>` > 0) 원격도 검색하고, 같은 경로는 하나로 합친다.

### 현재 동작 → 변경 후 동작
| # | 현재 동작 | 변경 후 동작 | 근거 |
|---|-----------|--------------|------|
| 1 | init 완료 보고는 `project.md` 안내 한 줄로 끝나고 다음 커맨드·init 브랜치 합치기 안내가 없다 | 새 브랜치에 커밋했으면 합친 뒤 plan을 시작하라고 적고, `다음: /workflow:workflow-plan` 줄로 끝낸다 | `plugins/workflow/commands/workflow-init.md:251-258` |
| 2 | plan 기준 브랜치 추천은 "요구사항이 현재 브랜치 작업을 이어 가면 현재, 아니면 기본" 하나뿐이라 init 커밋만 있는 브랜치에서 기본 브랜치를 추천한다 | 합쳐지지 않은 커밋이 init 산출물만 바꿨으면 `현재 브랜치 기준`을 추천하고, 기본 브랜치를 고르면 규칙 파일·CLAUDE.md가 빠진다는 것을 본문에 적는다 | `plugins/workflow/commands/workflow-plan.md:193` |
| 3 | 진행 표시 스크립트는 "Bash 도구로" 실행하라고만 해서 Bash 도구가 없으면 모델이 bash 경로를 추측한다 | Bash 도구가 없으면 `scripts/run-bash.ps1`로 실행한다 (WSL bash 제외) | `plugins/workflow/commands/workflow-plan.md:359-361` 외 7곳 |
| 4 | review는 Bash 도구가 없으면 Codex 교차 리뷰를 건너뛴다 | `run-bash.ps1`로 `run.sh`를 실행하고, Git Bash를 찾지 못했을 때만 `Git Bash 없음`으로 건너뛴다 | `plugins/workflow/commands/workflow-plan-review.md:124-125` |
| 5 | 비대화형 review는 Codex를 보내지 않고 질문 목록에도 전송 여부가 없다 | 질문 목록에 Codex 전송 여부를 넣고, 대화로 명시적 동의를 받으면 보낸다 | `plugins/workflow/commands/workflow-plan-review.md:32` |
| 6 | review는 근거를 `path:line`으로 요구하지만 서버·브라우저 동적 확인을 막지 않는다 | 동적 확인을 하지 않고, 소스로 확인할 수 없는 동작은 `(동작 미확인)`으로 적는다 | `plugins/workflow/commands/workflow-plan-review.md:48-49` |
| 7 | 대화 지시 기록에 적용 범위가 없어 뒤 커맨드가 일회성 지시를 계속 지킨다 | `비고`에 `이번 <커맨드>만` / `이후 계속`을 적고, 뒤 커맨드는 `이번 … 만`을 제약으로 읽지 않는다 | `plugins/workflow/templates/plan-template.md:37` |
| 8 | 테스트 데이터 삭제를 정리 UC 하나에 모으고, 선행 UC가 미통과면 딸린 UC(정리 UC 포함)를 건너뛴다 | 정리 단계마다 대상 UC를 적고, 유형 `정리` UC는 선행 일부 미통과여도 실행하며 대상이 없으면 `[V]`(`대상 없음`)로 둔다 | `plugins/workflow/commands/workflow-usecase-plan.md:276-280`, `plugins/workflow/commands/workflow-usecase-do.md:169-172` |
| 9 | 확인 창이 열린 채 `확인 필요`가 오면 메인이 묻기 전에 `browser_console_messages`를 부른다 | console 조회를 답을 받아 창을 닫은 뒤로 미룬다 | `plugins/workflow/commands/workflow-usecase-do.md:179`, `plugins/workflow/agents/usecase-runner.md:36` |
| 10 | agent가 결과 없이 끊기면 `[~]` 단계부터 직접 다시 실행한다 | 상태를 바꾸는 `[~]` 단계는 실행 여부를 화면·network로 확인한 뒤 이어 가고, 구별할 수 없으면 묻는다(비대화형이면 `[ ]`) | `plugins/workflow/commands/workflow-usecase-do.md:194`, `plugins/workflow/agents/usecase-runner.md:53` |
| 11 | 준비 중 중단은 종료 처리 8(커밋)만 하고, 서버 끄기는 종료 처리 2에만 있다 | 준비 중 중단에도 이번 실행이 띄운 서버 끄기 규칙을 거친다 | `plugins/workflow/commands/workflow-usecase-do.md:95-98`, `:198-201` |
| 12 | usecase-do가 계획을 `완료`로 닫아도 PR 초안을 다시 내지 않는다 | 마지막 완료 기준을 반영해 `완료`가 되면 `workflow-do` 형식의 PR 초안을 보여 준다 | `plugins/workflow/commands/workflow-usecase-do.md:230-236`, `plugins/workflow/commands/workflow-do.md:414` |
| 13 | usecase-do 반영은 매핑 칸의 ID만 보고 DoD의 현재 `(확인: …)` 방법을 다시 보지 않는다 | 반영 직전에 그 DoD가 아직 `(확인: usecase)`인지 확인한다 | `plugins/workflow/commands/workflow-usecase-do.md:224` |
| 14 | roadmap 현황은 `취소` 업무도 계획서가 없으면 `대기`로 바로잡는다 | `취소`로 시작하는 업무는 계획서 찾기·바로잡기·다음 커맨드에서 뺀다 | `plugins/workflow/commands/workflow-roadmap.md:195`, `:199` |
| 15 | status·roadmap 회귀 판정은 연결된 모든 usecase의 `[X]`를 보고, `이전 문서`로 교체된 문서와 `브랜치 불일치` 실행도 센다 | 교체된 문서와 마지막 실행이 `브랜치 불일치`인 UC는 세지 않는다 | `plugins/workflow/commands/workflow-status.md:55-56`, `plugins/workflow/commands/workflow-roadmap.md:198` |
| 16 | status 미결은 `(미결)` 표시만 세고, do는 `미정`·`TBD`·`확인 필요`·리뷰 `보류`도 미결로 본다 | status가 do 준비 3번과 같은 표현·섹션으로 센다 | `plugins/workflow/commands/workflow-status.md:50`, `plugins/workflow/commands/workflow-do.md:191-194` |
| 17 | roadmap 다음 커맨드는 usecase 문서가 있으면 usecase-do를 고른다 | status처럼 남은 DoD와 매핑을 대조해 usecase-plan / usecase-do를 고른다 | `plugins/workflow/commands/workflow-roadmap.md:210`, `plugins/workflow/commands/workflow-status.md:67` |
| 18 | status는 같은 이름의 로컬 브랜치가 있으면 원격 추적 브랜치를 목록에서 뺀다 | 원격이 로컬보다 앞서 있으면 원격도 검색하고 같은 경로는 합친다 | `plugins/workflow/commands/workflow-status.md:33` |
| 19 | status는 합쳐지지 않은 init 브랜치를 알리지 않는다 | 기록 파일이 현재 브랜치에 없고 다른 로컬 브랜치에만 있으면 알림 한 줄을 적는다 (결정 #2) | `plugins/workflow/commands/workflow-status.md` 1단계 (init 판정 없음) |
| 20 | plan 브랜치 후보는 기존 브랜치 관례를 먼저 따른다 | CLAUDE.md `## git`의 브랜치 형식 → 기존 관례 → 기본 형식 순서 | `plugins/workflow/commands/workflow-plan.md:290` |
| 21 | review의 요구사항 문서 커밋 분기는 `자동`이고 기본 브랜치가 아니면 detached HEAD여도 묻지 않고 커밋한다 | detached HEAD 예외(커밋 전에 묻기)를 같이 적용한다 | `plugins/workflow/commands/workflow-plan-review.md:200` |
| 22 | `plan-progress.sh --fix`가 상태 단어 뒤 `[^(]*`를 허용해 `통계 — 완료율 계산 (100%)`의 이름을 지운다 | 상태 단어 뒤가 공백이나 `(`일 때만 꼬리로 본다 | `plugins/workflow/scripts/plan-progress.sh:157` |

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-01 23:11:22 | plan | HF-04: plan-review가 지적의 근거를 확인할 때 서버나 브라우저를 띄워 동작을 확인해도 될까요? | 금지(추천) / 허용하고 정리 규칙을 둠 | 금지 | 요구사항 문서 4장 `정하지 않은 것`. 작업항목 2.4 |
| 2 | 2026-12-01 23:11:22 | plan | HF-01: init 브랜치가 기본 브랜치에 아직 합쳐지지 않았다는 것을 어디에서 알릴까요? | init·plan에서만(추천) / status에서도 알림 | status에서도 알림 | 요구사항 문서 4장 `정하지 않은 것`. 작업항목 4.1 |
| 3 | 2026-12-01 23:11:22 | plan | HF-01·HF-02를 어떻게 확인할까요? | tools/flow-test에 넣고 E2E로 확인(추천) / 스크립트 시험만 | tools/flow-test에 넣고 E2E로 확인 | Phase 5 |
| 4 | 2026-12-01 23:11:22 | plan · 설계안 | HF-02: Bash 도구가 없는 세션에서 `plan-progress.sh`와 `run.sh`를 어떻게 실행하게 할까요? | B. 래퍼 스크립트(추천) / A. 커맨드마다 절차 문장 | B. 래퍼 스크립트 | 아래 설계안 비교 |
| 5 | 2026-12-01 23:11:22 | plan · 브랜치 | 작업 브랜치를 어떻게 할까요? | fix/flow-handoff(추천) / fix/workflow-flow-handoff / 생성 안 함(main 유지) | fix/flow-handoff | |

### 설계안 비교
| 안 | 요약 | 변경 파일 | 장점 | 단점 / 리스크 | 작업량 | 성립 전제 |
|----|------|-----------|------|---------------|--------|-----------|
| A. 최소 변경 | 스크립트를 실행하는 커맨드 문장마다 Git Bash 찾는 절차(`git --exec-path` → `Get-Command bash -All`에서 WSL 제외)를 같은 문장으로 넣는다 | 커맨드 7개, agent 1개 | 새 파일 없음, 지금 구조 유지 | 같은 절차가 8곳에 복제돼 어긋날 수 있음, 모델이 매번 절차를 해석함, 시험할 수 없음 | 하 | 모델이 문장대로 PowerShell 명령을 조합한다 |
| B. 구조 개선 | `scripts/run-bash.ps1 <스크립트> <인자...>`가 Git Bash를 찾아 실행하고 종료 코드를 돌려준다. 커맨드는 "Bash 도구가 없으면 이 래퍼로" 한 줄만 적는다 | `scripts/run-bash.ps1`(신규), 시험 스크립트(신규), 커맨드 7개·agent 1개의 실행 문장 | 찾는 규칙이 한 곳, 시험 가능, 모델 추측 없음 | 파일 하나 추가, PowerShell 5.1 호환·실행 정책(`-ExecutionPolicy Bypass`) 고려 | 중 | `powershell -File`로 스크립트를 실행할 수 있다 |

- 선택: **B** — 찾는 규칙을 한 곳에 두고 시험할 수 있다. E2E에서 모델이 경로를 3번 추측한 문제를 문장이 아니라 코드로 없앤다. (결정 #4)
- 선택하지 않은 안: A — 같은 절차가 8곳에 복제되고, 모델이 매번 해석해 실행마다 결과가 달라질 수 있다.
- C 없음: 스크립트를 PowerShell로 다시 쓰는 축 — `plan-progress.sh`(awk)와 `run.sh`를 두 벌로 유지해야 해서 뺐다. (요구사항 문서 2장 B: 스크립트는 bash로 둔다)

## 3. 작업 범위
- 포함: 요구사항 문서 HF-01~HF-12, Bash 도구가 없을 때 쓰는 래퍼 `scripts/run-bash.ps1`과 그 시험, init부터 시작하는 E2E 시험 도구(`tools/flow-test/`)와 E2E 확인, README·CHANGELOG·버전 1.19.0
- 제외: E2E 시험 결과 2절 아래 "재현되지 않거나 낮게 본 Codex 지적"(N3·N4·N5·N6·N11·N14, R2·R7·R8·R10·R11·R12), 이전 시험 결과의 남은 항목 F16~F24 (요구사항 문서 2장 C)

## 4. 영향 범위 (관련 파일/모듈)
- `plugins/workflow/scripts/run-bash.ps1` - 신규. Git Bash 찾기(`git --exec-path`에서 Git 루트를 거슬러 `bin\bash.exe` → `usr\bin\bash.exe`, 없으면 `Get-Command bash -All` 중 `System32`·`WindowsApps` 제외), 스크립트 실행, 종료 코드 전달, 못 찾으면 `bash 없음`·종료 코드 127
- `tools/run-bash-test/test.ps1` - 신규. run-bash.ps1 시험
- `plugins/workflow/scripts/plan-progress.sh` - 상태 꼬리 판정(157행) 좁히기
- `tools/plan-progress-test/test.sh` - 상태 단어로 시작하는 이름 사례 추가
- `plugins/workflow/commands/workflow-init.md` - 완료 보고 마지막 줄·합치기 안내
- `plugins/workflow/commands/workflow-plan.md` - 기준 브랜치 추천(init 산출물), 브랜치 후보 순서, 진행 표시 확인 실행 문장, 결정 사항 기록의 대화 지시 범위
- `plugins/workflow/commands/workflow-plan-review.md` - 동적 확인 금지·`(동작 미확인)`, 비대화형 Codex 질문·대화 동의, Codex·진행 표시 실행 문장, 요구사항 문서 커밋의 detached HEAD 예외
- `plugins/workflow/commands/workflow-do.md` - 진행 표시 실행 문장, 대화 지시 범위 읽기
- `plugins/workflow/commands/workflow-usecase-plan.md` - 정리 단계의 대상 UC 표시, 완료 보고 선행 설명, 진행 표시 실행 문장
- `plugins/workflow/commands/workflow-usecase-do.md` - 정리 UC 실행 조건, console 조회 순서, `[~]` 재실행 확인, 준비 중 중단의 서버 끄기, 반영 직전 확인 방법 대조, 완료 시 PR 초안, 진행 표시 실행 문장
- `plugins/workflow/agents/usecase-runner.md` - 정리 UC에서 대상이 없을 때 `[V]`(`대상 없음`), 확인 창을 연 채 돌려줄 때 알림, 진행 표시 실행 문장
- `plugins/workflow/commands/workflow-status.md` - init 미병합 알림, 미결 세기, 회귀 판정(이전 문서·브랜치 불일치 제외), 원격이 앞선 브랜치 검색, 진행 표시 실행 문장
- `plugins/workflow/commands/workflow-roadmap.md` - 취소 업무 제외, 회귀 판정, usecase 분기 매핑 대조, 진행 표시 실행 문장
- `plugins/workflow/templates/plan-template.md` - `결정 · 이력 기록 규칙`의 대화 지시 범위 (계획서 형식: 규칙 블록 문구)
- `plugins/workflow/skills/codex-review/SKILL.md` - `run.sh` 실행 방법이 적혀 있으면 래퍼 문장과 맞춤
- `tools/flow-test/` - init부터 시작하는 할 일 앱 샘플 생성 스크립트와 단계 실행 스크립트(새 세션·이어서, 결과 요약) 추가
- `README.md`, `CHANGELOG.md`, `plugins/workflow/.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` - 1.19.0

## 5. 작업 항목

### Phase 1. 스크립트 실행 — 대기 (0%)
- [ ] 1.1 `scripts/run-bash.ps1` 작성(Git Bash 찾기, WSL 제외, 실행·종료 코드 전달, 못 찾으면 `bash 없음`·127, PowerShell 5.1 호환)과 `tools/run-bash-test/test.ps1` 시험 추가(정상 실행, 인자·종료 코드 전달, `System32`·`WindowsApps` 후보 제외, 못 찾음)
- [ ] 1.2 스크립트를 부르는 커맨드 7개·agent 1개의 실행 문장을 "Bash 도구, 없으면 `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/run-bash.ps1" <스크립트> <인자>`"로 맞춘다. review의 Codex 단계는 Bash 도구가 없다는 이유로 건너뛰지 않고 래퍼가 127일 때만 `Git Bash 없음`. `codex-review/SKILL.md`도 맞춤 (HF-02)
- [ ] 1.3 `plan-progress.sh` 상태 꼬리 판정을 상태 단어 뒤가 공백이나 `(`일 때만으로 좁히고, `tools/plan-progress-test/test.sh`에 `### Phase 1. 통계 — 완료율 계산 (100%)` 사례 추가 (HF-11)

### Phase 2. init·plan·review 넘겨주기 — 대기 (0%)
- [ ] 2.1 init 완료 보고: 새 브랜치에 커밋했으면 "기본 브랜치에 합친 뒤 plan을 시작한다"와 브랜치 이름을 적고, 마지막 줄 규칙(`다음: /workflow:workflow-plan`, 커밋하지 않았거나 `변경 없음`일 때도 같은 줄)을 더한다 (HF-01)
- [ ] 2.2 plan: 1단계 기준 브랜치 추천에 "합쳐지지 않은 커밋이 init 산출물만 바꿨으면 `현재 브랜치 기준` 추천, 기본 브랜치를 고르면 규칙 파일·CLAUDE.md가 빠진다는 것과 init 커밋이 PR에 함께 들어간다는 것을 본문에" 규칙. 5단계 브랜치 후보 순서를 CLAUDE.md `## git` 형식 → 기존 관례 → 기본 형식으로 (HF-01, HF-12)
- [ ] 2.3 대화 지시 적용 범위: `plan-template.md` `결정 · 이력 기록 규칙`의 대화 지시 줄에 `비고`의 `이번 <커맨드>만` / `이후 계속`과 "범위를 알 수 없으면 `이번 <커맨드>만`, 뒤 커맨드는 `이번 … 만`을 제약으로 읽지 않는다"를 더하고, plan `결정 사항 기록` 예시를 맞춘다 (HF-07)
- [ ] 2.4 review: 동적 확인 금지와 `(동작 미확인)` 표시, 확인되지 않은 전제로 선택을 요구하지 않음(결정 #1). 비대화형 질문 목록에 Codex 전송 여부를 넣고 대화로 명시적 동의를 받으면 보냄("추천안대로"는 동의 아님). 요구사항 문서 커밋 분기에 detached HEAD 예외 (HF-04, HF-05, HF-12)

### Phase 3. usecase 작성·실행 — 대기 (0%)
- [ ] 3.1 usecase-plan: 정리 UC의 삭제 단계마다 대상 UC를 적어(`값 / 기대결과` 끝 `(UC-01 데이터)` 등) 그 UC가 만든 데이터만 지우게 쓰는 규칙, 완료 보고의 선행 관계 설명을 문서 `선행:`과 같게 (HF-06)
- [ ] 3.2 usecase-do·runner: 유형 `정리` UC는 선행 UC가 일부 미통과여도 실행하고(비대화형 대체 동작 표 포함), 지울 대상이 화면에 없으면 그 단계를 `[V]`(`→ 실제: 대상 없음`)로 둔다 (HF-06)
- [ ] 3.3 usecase-do·runner 견고성: 확인 창이 열린 `확인 필요`면 console 조회를 답을 받아 창을 닫은 뒤로 미룸. agent가 끊겨 남은 `[~]`가 상태를 바꾸는 동작이면 화면·network로 실행 여부를 확인한 뒤 이어 가고 구별할 수 없으면 묻기(비대화형은 `[ ]`). 준비 중 중단에도 이번 실행이 띄운 서버 끄기 (HF-08)
- [ ] 3.4 usecase-do 종료 처리: 반영 직전에 원본 DoD가 아직 `(확인: usecase)`인지 확인(아니면 반영하지 않고 보고). 원본 계획서가 `완료`가 되면 `workflow-do` 형식의 PR 본문 초안을 보여 줌 (HF-03, HF-10)

### Phase 4. status·roadmap 판정 — 대기 (0%)
- [ ] 4.1 status: init 기록 파일이 현재 브랜치에 없고 다른 로컬 브랜치에만 있으면 알림 한 줄(결정 #2). 미결 세기를 do 준비 3번과 같은 표현·섹션으로. 회귀 판정에서 `이전 문서`로 교체된 usecase와 마지막 실행이 `브랜치 불일치`인 UC 제외. 원격 추적 브랜치가 같은 이름 로컬보다 앞서 있으면 원격도 검색하고 같은 경로는 합침 (HF-01, HF-09, HF-10, HF-12)
- [ ] 4.2 roadmap: 현황에서 `취소`로 시작하는 업무는 계획서 찾기·상태 바로잡기·다음 커맨드에서 뺌. 회귀 판정을 4.1과 같게. 다음 커맨드의 usecase 분기를 status와 같은 매핑 대조로 (HF-09, HF-10)

### Phase 5. 시험 도구와 E2E 확인 — 대기 (0%)
- [ ] 5.1 `tools/flow-test/`에 init 흐름 샘플(CLAUDE.md·`.claude/` 없는 Node 할 일 앱, conventional 커밋 13개) 생성 스크립트와 단계 실행 스크립트(새 세션·이어서, 결과 줄 뒤 대기 시간 지정, Windows 경로로 요약) 추가
- [ ] 5.2 E2E 확인: `claude -p`(Bash 도구 없음)로 init → plan(추천안) → do 첫 Phase까지 실행해, 작업 브랜치에 CLAUDE.md·`.claude/rules/workflow/`·`.claude/workflow-init.yaml`이 있고 init 완료 보고가 `다음:` 줄로 끝나며 plan·do가 진행 표시 스크립트를 첫 시도에 `run-bash.ps1`로 실행하는지 확인. 결과를 `ai-work/plans/261201/231122_flow_handoff_fixes_results.md`에 기록

### Phase 6. 문서와 버전 — 대기 (0%)
- [ ] 6.1 README: 흐름(init 뒤 합치기), 공통 파일(`scripts/run-bash.ps1`, `tools/run-bash-test/`, `tools/flow-test/` 추가분), plan-review(동적 확인 하지 않음, 비대화형 Codex 동의), usecase(정리 UC, PR 초안)
- [ ] 6.2 버전 1.19.0: `plugin.json`·`marketplace.json`, CHANGELOG 절(변경·수정, `계획서 형식: 결정 · 이력 기록 규칙의 대화 지시 범위`)

### Phase 7. 코드 정리 및 리뷰 — 대기 (0%)
- [ ] 7.1 `/simplify`로 변경 코드 정리
- [ ] 7.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영

## 6. 완료 기준 (Definition of Done)
- [ ] DoD-1 `run-bash.ps1`이 Git Bash를 찾아 스크립트를 실행하고 인자와 종료 코드를 그대로 전달하며, `System32`·`WindowsApps`의 bash는 고르지 않고, 찾지 못하면 `bash 없음`과 종료 코드 127을 낸다 (확인: 명령 powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-bash-test/test.ps1)
- [ ] DoD-2 `plan-progress.sh --fix`가 `### Phase 1. 통계 — 완료율 계산 (100%)` 같은 제목의 이름을 지우지 않고 상태를 붙이며, 기존 진행 표시 계산은 그대로다 (확인: 명령 bash tools/plan-progress-test/test.sh)
- [ ] DoD-3 init 직후 추천안대로 plan을 실행하면 작업 브랜치에 CLAUDE.md, `.claude/rules/workflow/`, `.claude/workflow-init.yaml`이 있고, init 완료 보고가 `다음:` 줄로 끝난다 (확인: 테스트 5.2)
- [ ] DoD-4 Bash 도구가 없는 `claude -p` 세션에서 plan·do가 진행 표시 스크립트를 첫 시도에 `run-bash.ps1`로 실행한다 (확인: 테스트 5.2)
- [ ] DoD-5 기존 시험이 통과한다 (확인: 명령 bash tools/codex-test/test-run.sh && bash tools/init-test/test-templates.sh)
- [ ] DoD-6 HF-03~HF-10, HF-12의 규칙이 해당 커맨드·agent·템플릿에 들어갔다 (확인: 사용자)
- [ ] DoD-7 같은 계획서 상태에서 status, roadmap, do, usecase-do의 다음 커맨드·미결·회귀 판정이 같은 기준을 쓴다 (확인: 사용자)

## 7. 리스크 및 고려사항
- 이 세션이 실행하는 커맨드는 설치된 플러그인(1.16.0)이다. 이 계획의 변경은 저장소 소스(1.18.0 → 1.19.0)에 하고, 설치본에는 플러그인을 업데이트해야 반영된다. E2E(5.2)는 `--plugin-dir`로 저장소 소스를 쓴다.
- `run-bash.ps1`은 그룹 정책으로 `-ExecutionPolicy Bypass`가 막힌 환경에서 실행되지 않는다. 그때 커맨드 문장은 지금처럼 `bash 없음` 처리로 넘어가고 직접 센다(진행 표시) / Codex를 건너뛴다. (1.2에 적는다)
- PortableGit은 `git --exec-path`가 `<루트>\mingw64\libexec\git-core`라 상위 두 단계(`mingw64`)에는 `bin\bash.exe`가 없다. E2E에서 모델이 이 경로에서 실패했다(시험 결과 P2). 래퍼는 `libexec\git-core`에서 Git 루트까지 거슬러 올라가 찾는다. (1.1 시험에 넣는다)
- HF-04(결정 #1)로 review는 브라우저 동작(폼 제출 차단 등)을 확인할 수 없다. 이런 지적은 `(동작 미확인)`으로 남고, 확인은 usecase로 넘어간다.
- HF-07은 템플릿 규칙 블록 문구를 바꾼다. 진행 중인 계획서는 다음 `workflow-do`·`workflow-plan-review` 실행 때 묻지 않고 새 문구로 올라간다. (CHANGELOG `계획서 형식` 줄)
- HF-06으로 정리 UC가 선행 미통과여도 실행되면, 선행 UC가 데이터를 만들지 못한 경우 삭제 대상이 없을 수 있다. 그 단계는 실패가 아니라 `대상 없음`으로 통과시킨다. 대상 UC 표시가 없는 예전 usecase 문서는 지금처럼 동작한다.
- status의 init 알림(결정 #2)은 사용자가 init 브랜치를 일부러 버린 경우에도 나온다. 알림 한 줄이고 다음 커맨드 판정에는 쓰지 않는다.
- E2E(5.2)는 `claude -p` 비용(약 $5~8)과 메모리가 든다. 지난 E2E는 서버·브라우저·Codex가 겹쳐 메모리 부족으로 한 번 끊겼다. 단계를 하나씩 실행하고 Codex를 함께 돌리지 않는다.
- 요구사항 문서가 근거로 링크한 `ai-work/tests/261201_flow_e2e_init_findings.md`는 git이 추적하지 않는다. (이전 시험 결과 `ai-work/tests/261201_flow_e2e_findings.md`와 같다)

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-01 23:11:22 | 계획 | 작업계획서 생성 (Phase 7개, 작업항목 19개, 완료 기준 7개) · 리뷰 권장: Phase 3개 이상, 작업항목 10개 이상 |
