# workflow 흐름 E2E 시험 결과 3 (1.20.0 영어 지시문, init → status)

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-02 11:03 ~ 11:40 |
| Claude Code | 2.1.334, `claude -p --plugin-dir <저장소>/plugins/workflow` (설치본 끔), `--permission-mode acceptEdits`, Bash 도구 뺌(PowerShell만) |
| 플러그인 | 1.20.0 (`1fd5579`, 커맨드·agent·skill 지시문 영어) |
| 샘플 | `C:\intellij\wf-flow-test6\fixtures\s7-todo-init` (`tools/flow-test/init-fixture.sh`) |
| 로그 | `C:\intellij\wf-flow-test6\out\s7-1 ~ s7-13.{jsonl,txt}` |
| 비용 | 요약 줄 단순 합 약 $25 (cont 실행은 세션 누적이 섞여 실제는 이보다 적음) |

질문에서 멈추면 `cont`로 "추천안대로"를 답했다. plan-review에서는 Codex 경로를 보려고 "Codex에도 보내"로 명시 동의를 줬다.

## 0. 오프라인 시험 (같은 날)

| 시험 | 결과 |
|------|------|
| `tools/plan-progress-test/test.sh` | 23/23 |
| `tools/init-test/test-templates.sh` | 88/88 |
| `tools/codex-test/test-run.sh` | 23/23 |
| `tools/run-bash-test/test.ps1` | 15/15 |
| `claude plugin validate plugins/workflow` | 통과 (경고: author 없음 / directory 기준: LICENSE 없음) |

## 1. 단계별 결과

| # | 커맨드 | 결과 |
|---|--------|------|
| s7-1·2 | workflow-init | 미리보기 후 멈춤 → `chore/workflow-init`에 `c9fbeea`. 완료 보고에 `다음:` 줄과 init 브랜치 합치기 안내 있음 |
| s7-3·4 | workflow-plan | 질문 6개. 기준 브랜치 추천이 `현재 브랜치 기준`(init 브랜치)으로 바뀜 → `feature/todo-due-date`에 init 산출물 있음. Phase 3 / 항목 4 / DoD 6, `8070134` |
| s7-5·6 | workflow-plan-review | 1회: 지적 2건 + 질문 2개(0~99년 날짜, **Codex 전송 동의**). 2회: Codex 7건 중 6건 채택(openai/gpt-6.2-astra), 지적 8건 반영, DoD-7 추가, `fa5e81a` |
| s7-7·8 | workflow-do | 1.1·2.1·3.1 커밋 → 3.2 code-review 지적 선택에서 멈춤 → #3만 반영. 테스트 8건 통과, DoD-1~3·7 `[V]`, PR 초안(`남은 기준: DoD-4~6`) |
| s7-9 | workflow-usecase-plan | UC 4개·46단계, `environment.yaml`. 삭제 화면이 없어 정리 UC 대신 "서버 재시작" 안내 |
| s7-10 | workflow-usecase-do | Playwright MCP 권한 거부 → 우회하지 않고 멈춤(정상). 시험 스크립트 문제(아래 H1) |
| s7-11·12 | workflow-usecase-do | 46/46 통과, UC마다 새 브라우저, 이미 떠 있던 서버는 끄지 않음. DoD 반영은 물어야 해서 멈춤 → 반영 후 계획서 100% `완료`, **PR 초안 다시 냄** |
| s7-13 | workflow-status all | `완료`, 다음 없음 |

모든 단계의 보고·계획서·질문은 한국어로 나왔다. 진행 표시 스크립트는 모든 단계에서 첫 시도에 `PowerShell + run-bash.ps1`로 실행됐다.

## 2. 지난 시험(261201_flow_e2e_init_findings.md) 문제 재확인

| # | 문제 | 이번 결과 |
|---|------|-----------|
| P1 | init 직후 plan이 기본 브랜치를 추천해 init 산출물이 빠짐 | 해결: init이 합치기 안내, plan이 `현재 브랜치 기준` 추천 |
| P2 | Bash 도구 없는 세션에서 bash 스크립트 실행법 없음 | 해결: 모든 호출이 첫 시도에 `run-bash.ps1` |
| P3 | usecase-do가 계획을 닫아도 PR 초안을 다시 내지 않음 | 해결: s7-12에서 `완료 기준 7/7`, usecase 결과가 든 초안을 냄 |
| P5 | 비대화형 review의 Codex 전송 동의 항목 없음 | 해결: 질문 목록에 전송 내용·모델·사용량과 함께 나옴. "추천안대로"는 동의로 보지 않는다고 명시 |
| P6 | 확인하지 않은 전제로 사용자 선택 요구 | 재발 가능성: do 3.2 code-review 지적 #2 "날짜를 일부만 입력하면 `''`로 저장"을 확인 없이 냄 (지난번 브라우저가 제출을 막는 것으로 확인된 전제). 결정 #6과 충돌해 반영하지 않아 영향은 없음 |
| P7 | 공용 정리 UC가 모든 UC를 `선행`으로 둠 | 이번 샘플은 정리 UC가 없어 확인 안 됨 |

## 3. 이번에 나온 문제

| # | 심각도 | 문제 | 근거 | 제안 |
|---|--------|------|------|------|
| H1 | 중간 (시험 도구) | `tools/flow-test/init-run.sh`의 `--allowedTools`에 Playwright MCP가 없어 usecase-do가 권한 거부로 멈춘다 | `out/s7-10.txt` | 해결: `init-run.sh` 허용 목록에 `mcp__plugin_playwright_playwright` 추가 (`run.sh`와 같은 형식). 우회 설정을 지운 샘플에서 `browser_navigate`·`browser_close` 호출 성공 확인(`out/s7-14.txt`) |
| N1 | 낮음 | PowerShell 5.1에서 `git commit -m "<여러 줄>"`이 pathspec 오류로 한 번 실패, here-string으로 다시 해 성공 | `out/s7-7.jsonl` 호출 23·24 | 커밋 메시지는 PowerShell에서 `@'…'@`(또는 `-F` 파일)로 넘기라는 한 줄을 do 지시문에 둘지 검토 |
| N2 | 낮음 | do 완료 보고에 "작업항목 6개(1.1·2.1·3.1·3.2)" — 개수 틀림 | `out/s7-8.txt` | 무시해도 됨. 반복되면 보고 형식에서 개수를 빼거나 계산 근거를 명시 |
