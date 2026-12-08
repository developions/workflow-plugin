# workflow-auto E2E 확인 결과 (4.1)

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-08 12:04 ~ 12:17 |
| 플러그인 | 1.26.0 (`b9038b5`, 이 저장소 소스를 `--plugin-dir`로 씀, 설치본 끔) |
| 샘플 | `tools/flow-test/init-fixture.sh`의 `s7-todo-init` (`C:/intellij/wf-auto-e2e`, 회귀는 `C:/intellij/wf-auto-e2e-reg`) |
| 실행 | `bash plugins/workflow/scripts/auto-run.sh --plugin-dir <이 저장소>/plugins/workflow --budget 40 "/workflow:workflow-plan @ai-work/requirements/todo-due-date.md"` |
| 로그 | `/tmp/workflow-auto/s7-todo-init-261208_120445/` (임시 폴더라 지워질 수 있어 요약을 아래에 옮김) |

## 1. 드라이버 요약 (summary.txt)

| 단계 | 프롬프트 | 결과 | 시간(초) | 비용(USD) | 세션 |
|---|---|---|---|---|---|
| 1 | /workflow:workflow-plan @ai-work/requirements/todo-due-date.md | 다음: workflow-do | 155 | 1.36 | 5e8e593d… |
| 2 | /workflow:workflow-do @ai-work/plans/261208/120553_todo_due_date.md | 다음: workflow-usecase-plan | 242 | 2.52 | c98001d4… |
| 3 | /workflow:workflow-usecase-plan @…/120553_todo_due_date.md | 다음: workflow-usecase-do | 93 | 0.86 | 26b55bf3… |
| 4 | /workflow:workflow-usecase-do @ai-work/usecases/261208/121204_todo_due_date.md | 다음 줄 없음 (계획서 완료) | 214 | 1.89 | 6bcd7035… |

- 종료: `완료` (종료 코드 0), 비용 합계 $6.63, 약 12분. plan이 리뷰를 권장하지 않아 plan-review는 체인에 들어가지 않았다.

## 2. 확인 항목

| 확인 | 결과 |
|------|------|
| 단계마다 세션 ID가 다름 | 4단계 모두 다름 (위 표) |
| 질문 없이 끝까지 또는 멈춤 사유로 멈춤 | 끝까지 감. 샘플에 usecase 환경 파일이 없었지만 usecase-plan이 `package.json`(`npm start`)·서버 코드에서 URL·기동 방법·health를 정해 `ai-work/usecase-env/environment.yaml`을 만들었다 (추천이 있는 질문이라 멈추지 않음. 계획 단계 예상 "멈추는 것이 맞음"과 다르지만 auto-mode 규칙대로다). 계정이 필요 없는 앱이라 `accounts.yaml` 질문도 없었다 |
| 계획서 `2. 결정 사항`에 `(사용자 답 아님 — 자동 추천)` 행 | 9행 (plan 6: 애매한 사항 5·브랜치 1, do 2: code-review 지적 반영, usecase-do 2: 서버 `기동`·DoD-4 `[V]`로 반영). 서버 끄기는 대체 동작 표대로 `(사용자 답 아님 — 비대화형)` 1행 |
| AskUserQuestion 호출 | 0회 (`claude -p`라 도구 없음) |
| 완료 보고의 자동 추천 목록 | 단계마다 `자동 추천 (N건)` / `자동 추천: 없음` 절이 있음 |
| 계획서 결과 | 작업상태 `완료`, 100% (8/8), DoD-1~4 `[V]` (DoD-4는 usecase 통과 26/26으로 반영) |
| 커밋·push | 작업 브랜치 `feature/todo-due-date`에 커밋 7개(`커밋 방식` 자동). 샘플에 원격이 없어 `git log --branches --not --remotes`는 전체 커밋을 보이고, push 시도 흔적 없음. 작업 트리 깨끗함 |
| Codex 실행 흔적 | 없음 (`codex-review/run.sh`·`codex exec` 0회. 세션 jsonl의 `codex` 글자는 init 이벤트의 skill 목록) |
| 다음 줄 없음 → 계획서 완료 확인 | 4단계에서 다음 줄이 없고 `plan-progress.sh`가 작업상태 `완료`를 내 종료 0 (결정 #13) |

## 3. 회귀 (마커 없는 비대화형 실행)

- 새 샘플 사본에서 `claude -p "/workflow:workflow-plan 할 일 화면을 좀 더 쓰기 좋게 개선"` (`--append-system-prompt` 없음, 같은 `--plugin-dir`·권한)
- 결과: `AskUserQuestion을 쓸 수 없는 비대화형 환경이라 계획서를 만들지 않고 여기서 멈췄습니다.`와 질문 목록. 계획서·브랜치·커밋 없음(`main`, 작업 트리 깨끗함), $0.62. 전과 같다.

## 4. 남은 확인

- DoD-5 (대화형 세션에서 `/workflow:workflow-auto <요구사항>`이 시작 확인 뒤 드라이버를 백그라운드로 띄우고 끝나면 보고하는 것)는 `(확인: 사용자)`라 사람이 대화형 세션에서 확인한다. 이번 E2E는 드라이버를 직접 실행했다.

## 5. 사용자 판정 기준이 남는 자동 진행 (6.1)

- 일시: 2026-12-08 13:00 ~ 13:01, 플러그인 `727593a` (code-review 반영 뒤)
- 준비: 4.1 샘플의 완료된 계획서(`ai-work/plans/261208/120553_todo_due_date.md`)에 `- [ ] DoD-5 … (확인: 사용자)`를 더해 커밋 (작업상태 `진행`, 88%)
- 실행: `auto-run.sh --plugin-dir <이 저장소>/plugins/workflow --budget 10 "/workflow:workflow-status @ai-work/plans/261208/120553_todo_due_date.md"` (재개)

| 단계 | 프롬프트 | 결과 | 시간(초) | 비용(USD) |
|---|---|---|---|---|
| 1 | workflow-status @계획서 | 다음: workflow-do @계획서 | 29 | 0.39 |
| 2 | workflow-do @계획서 | 자동 진행 멈춤: 사용자 확인 필요 (DoD-5) | 53 | 0.72 |

- 종료: `멈춤 — 사용자 확인 필요 (DoD-5)`, 종료 코드 3, 비용 합계 $1.11
- do는 DoD-5 판정 질문을 `나중에 확인 ([ ] 유지) (사용자 답 아님 — 자동 추천)`으로 기록하고(결정 #12 행), `다음:` 줄 없이 마지막 줄에 `자동 진행 멈춤: 사용자 확인 필요 (DoD-5)`를 썼다. 완료 보고에 `자동 추천 (1건)` 절이 있다.
- 커밋은 작업 브랜치에 계획서 기록 1개(`docs(plan): workflow-do 종료 기록 …`), push·Codex 실행 흔적 없음, 작업 트리 깨끗함
- 드라이버의 `로그:`·`요약:` 경로가 `C:/Users/…/Temp/workflow-auto/…` 형식으로 나와 Read 도구로 열 수 있다 (리뷰 지적 #5 반영 확인)
