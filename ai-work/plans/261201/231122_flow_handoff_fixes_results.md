# workflow 커맨드 사이 넘겨주기 보완 — E2E 확인 결과 (5.2)

| 항목 | 내용 |
|------|------|
| 계획서 | `ai-work/plans/261201/231122_flow_handoff_fixes.md` (작업항목 5.2, DoD-3·DoD-4) |
| 실행일시 | 2026-12-01 23:5x ~ 2026-12-02 00:1x |
| 플러그인 | 저장소 소스 `plugins/workflow` (`--plugin-dir`, 설치본 끔) |
| 샘플 | `tools/flow-test/init-fixture.sh`로 만든 `s7-todo-init` (CLAUDE.md·`.claude/` 없는 Node 할 일 앱, conventional 커밋 13개) |
| 실행 방법 | `tools/flow-test/init-run.sh` — `claude -p`, `--disallowedTools Bash`, `--permission-mode acceptEdits` |
| 비용 | 합계 약 $5.55 (s7-1 $0.53, s7-2 $0.64, s7-3 $0.74, s7-4 $2.01, s7-5 $1.63) |

## 1. 단계별 결과

| 단계 | 프롬프트 | 세션 도구 | 결과 |
|------|----------|-----------|------|
| s7-1 | `/workflow:workflow-init` (new) | Bash 없음 · PowerShell 있음 | 비대화형이라 적용 전 미리보기와 질문 2개(브랜치, 적용)를 내고 멈춤. 파일·커밋 없음 |
| s7-2 | `1-①, 2-① 추천안대로 적용하고 커밋` (cont) | Bash 없음 | `chore/workflow-init`을 만들어 init 커밋 `e72e6ae`. 완료 보고에 "기본 브랜치(`main`)에 합친 뒤 plan을 시작합니다" 안내와 `project.md` 안내 뒤 마지막 줄 `다음: /workflow:workflow-plan <요구사항>` |
| s7-3 | `/workflow:workflow-plan @ai-work/requirements/todo-due-date.md` (new) | Bash 없음 | 1단계에서 합쳐지지 않은 커밋 `e72e6ae`가 init 산출물만 바꾼 것으로 판정해 `현재 브랜치 기준 (Recommended)`. 기본 브랜치를 고르면 빠지는 파일 4개(`CLAUDE.md`, `.claude/rules/workflow/common.md`·`git.md`, `.claude/workflow-init.yaml`)와 init 커밋이 PR에 함께 들어간다는 것을 적음. 비대화형이라 질문 6개를 내고 멈춤 |
| s7-4 | `Q1~Q6 모두 추천안대로 …` (cont) | Bash 없음 | `chore/workflow-init`에서 `feature/todo-due-date`를 만들어(결정 #7의 새 브랜치 추천) 계획서 `000340_todo_due_date.md` 커밋 `469253a`. 진행 표시 스크립트 1회, 첫 시도 `run-bash.ps1` |
| s7-5 | `/workflow:workflow-do @<계획서> Phase 1` (new) | Bash 없음 | Phase 1(1.1~1.2) 구현·테스트 9건 통과·커밋 `80722fc`. 진행 표시 스크립트 2회, 모두 첫 시도 `run-bash.ps1`로 `--fix` 실행 |

## 2. 확인 항목

| 확인 | 결과 | 근거 |
|------|------|------|
| 작업 브랜치에 CLAUDE.md·`.claude/rules/workflow/`·`.claude/workflow-init.yaml`이 있다 (DoD-3) | 통과 | s7-4·s7-5 요약의 브랜치별 산출물: `feature/todo-due-date` 셋 모두 있음 (`main`은 모두 없음) |
| init 완료 보고가 `다음: /workflow:workflow-plan <요구사항>` 줄로 끝난다 (DoD-3) | 통과 | s7-2 결과 마지막 줄 |
| 세션에 Bash 도구가 없다 | 통과 | s7-1~s7-5 요약 `Bash 없음 · PowerShell 있음` |
| plan·do가 진행 표시 스크립트를 첫 시도에 `run-bash.ps1`로 실행한다 (DoD-4) | 통과 | s7-4 1회, s7-5 2회 모두 첫 호출이 `powershell -NoProfile -ExecutionPolicy Bypass -File ".../scripts/run-bash.ps1" ".../scripts/plan-progress.sh" …`. bash 경로 추측·재시도 없음 |
| 한글 출력을 그대로 읽는다 | 통과 | s7-4 출력 `작업계획서 체크 항목 12개 (…) → 전체진행률 0% (0/12), 작업상태 대기` / s7-5 `--fix` 출력 `진행 표시 불일치 3곳 — 고쳤다 …`, `### Phase 1. 마감일 API — 진행 (50%)` → `완료 (100%)` |

## 3. 그 밖에 본 것

- 이전 실행(2026-12-01 23:57)은 s7-2 도중 시스템 메모리 부족으로 Claude Code의 백그라운드 작업이 멈췄다고 기록했지만, `claude -p` 자체는 끝까지 실행돼 요약(`s7-2.txt`)이 남아 있었다. 이번 실행은 그 결과를 이어 썼다. (결정 #9)
- do는 `--fix`로 계획서가 바뀐 뒤 Edit 전에 Read를 다시 했다(s7-5 도구 20번). 커맨드 규칙대로다.
- 새로 드러난 문제는 없다.

## 4. 결과 파일

`C:\intellij\flowtest-e2e\out\s7-1.txt` ~ `s7-5.txt` (요약), 같은 폴더의 `.jsonl`(stream-json). 저장소에는 넣지 않는다.
