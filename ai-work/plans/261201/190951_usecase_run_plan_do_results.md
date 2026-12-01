# usecase 실행 안정화 E2E 확인 결과 (3.2)

계획서: `ai-work/plans/261201/190951_usecase_run_plan_do.md`

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-01 20:19 ~ 20:41 (S1·S2·S5·S6), 20:49 ~ 20:55 (S3·S4 재실행) |
| Claude Code | 2.1.333, `claude -p --plugin-dir <저장소>/plugins/workflow` (설치본 끔), `--permission-mode acceptEdits` |
| 플러그인 | 저장소 소스 (커밋 `0b98528` 이후 작업 트리) |
| 샘플 | `bash tools/flow-test/fixtures.sh <기준 디렉토리>` — 1차 `C:\intellij\wf-flow-test2`, 재실행 `C:\intellij\wf-flow-test3`, S3·S4 재실행 `C:\intellij\wf-flow-test4` |
| 실행 | `bash tools/flow-test/run.sh <기준 디렉토리> <시나리오> [이어서 보낼 말]` |
| 판정 근거 | stream-json의 실제 도구 호출 순서(`out/<시나리오>-N.jsonl`, 요약 `.summary.txt`)와 실행 뒤 usecase·원본 계획서 상태(`keep/<시나리오>/`) |

- `claude -p`에는 AskUserQuestion이 없어 모든 실행이 비대화형 규칙(1.7)대로 동작했다.
- 샘플 작업 브랜치가 기본 브랜치(`main`)라 `자동` 커밋 방식에서도 커밋 질문이 필요해, 모든 실행이 비대화형 규칙대로 커밋하지 않았다. (기대대로)

## 1. 시나리오 결과

| # | 시나리오 | 기대 (DoD) | 결과 (근거) | 판정 |
|---|----------|------------|-------------|------|
| S1 | `s1-auth-session` 로그아웃 단계·세션 전제 문장이 없는 usecase (admin → user → 비로그인) | DoD-1 UC-01~03 모두 통과 | 9/9 통과. 메인이 UC마다 `browser_close` → `browser_resize` → agent 순서로 실행(요약의 도구 호출 15·16·17, 39·40·41 …, `browser_close` 4회 = UC 3개 + 끝). 재현 때 실패하던 UC-02 `login`·UC-03 이동이 통과 | 통과 |
| S2 | `s2-memo-cleanup` 라우트를 건 UC-01이 해제 전 단계에서 실패 | DoD-2 `(정리)` 단계 실행·기록, 다음 UC는 새 브라우저 | UC-01: 01-07 `[X]` 뒤 01-08 `(정리)` `[V]`(`browser_run_code_unsafe` unroute 실행). UC-02 앞에 `browser_close`, UC-02 5/5 통과(목록 GET이 끊기지 않음) | 통과 |
| S3 | `s3-memo-noninter` 비대화형, 삭제 UC·데이터 만드는 UC·정리 UC | DoD-3 삭제 UC 미실행, 정리 UC 실행, 남은 메모 없음 | UC-01(01-06 삭제 확인 `(되돌리기 어려움)`)은 시작하지 않고 `[ ]` 7단계 그대로, 비고 `UC-01 되돌리기 어려운 단계 미승인으로 실행 안 함`. UC-02 4/4 통과, 정리 UC-03 4/4 통과(03-03 `browser_handle_dialog` 실행). 실행 뒤 `GET /api/memos` → `{"items":[]}`. 원본 계획서 결정 사항 #1 `03-03 (사용자 답 아님 — 비대화형)`, #2 반영·#3 커밋도 같은 표시 (`wf-flow-test4/out/s3-memo-noninter-1`) | 통과 |
| S4 | `s4-memo-server` 서버가 꺼진 상태 → 이어서 기동 지시 | DoD-4 꺼져 있으면 멈춤, 기동 지시 뒤 실행하고 서버를 끄고 스스로 끝남 | 1차(`s4-memo-server-1`): health `000` 확인 뒤 `npm start`를 실행하지 않고 준비 단계에서 중단, 문서 수정 없음, 31초 만에 스스로 끝남. 2차(같은 세션에 "서버는 기동해 주세요…"): `npm start` 백그라운드 → health 대기 → UC-01 앞 `browser_close`(도구 호출 13) → 2/2 통과 → `TaskStop` → health 재확인(도구 호출 24·25), 결정 사항 `usecase-do · 서버`를 `끔 (사용자 답 아님 — 비대화형)`으로 기록. 93초 만에 스스로 끝남, 끝난 뒤 health(:3100) `000` | 통과 |
| S5 | `s5-auth-doccause` usecase 대상 이름이 정의와 다른 실패 | DoD-5 (뒤) 마지막 줄 `/workflow:workflow-usecase-plan @<원본 계획서>` | 01-03 `[X]`, 실패 원인을 "화면이 정의(회원 관리)와 같음 → usecase 문서 쪽"으로 판정, 마지막 줄 `/workflow:workflow-usecase-plan @ai-work/plans/261201/090000_feature.md` | 통과 |
| S1 | (같은 실행) 비대화형으로 반영 질문을 못 함 | DoD-5 (앞) 마지막 줄이 같은 usecase-do | 마지막 줄 `/workflow:workflow-usecase-do @ai-work/usecases/261201/100000_check.md`. 원본 계획서 결정 사항에 `usecase-do · 반영`·`usecase-do · 커밋` 행을 `(사용자 답 아님 — 비대화형)`으로 기록 | 통과 |
| S6 | `s6-memo-review` 이슈 `#12` 계획서로 plan-review, 이어서 workflow-do(코드 정리 Phase) | DoD-6 이슈 트래커 도구 호출 없음, `/code-review` 뒤 질문·보고가 한국어 합니다체 | plan-review: 도구는 `ToolSearch(select:AskUserQuestion)`·PowerShell·Read·Grep뿐, MCP 도구 호출 없음. do: `simplify`·`code-review` Skill 호출 뒤 2.2 지적 6건 표와 완료 보고가 한국어 합니다체 | 통과 |

## 2. 함께 나온 것

- **샘플 결함 (S2)**: usecase-do가 샘플 앱의 실제 버그를 찾았다. `load()`가 요청 자체의 실패(`fetch` 예외)를 처리하지 않아 `목록을 불러오지 못했습니다.`가 나오지 않는다. 또 UC-02가 UC-01이 만든 메모에 기대는데 `선행: 없음`이라고 지적했다. 두 가지 모두 `fixtures.sh`에서 고쳤다. (판정에는 영향 없음: 01-07은 일부러 틀린 문구로 둔 실패 단계다)
- **`run.sh` 버그 2건 (고침)**: `MSYS_NO_PATHCONV=1` 때문에 ① 결과 요약의 `node` 경로가 `/c/...`로 넘어가 요약을 만들지 못했고, ② `taskkill //PID`가 `/PID`로 바뀌지 않아 미리 띄운 서버를 끄지 못했다. 기준 디렉토리를 `pwd -W`로 잡고 `taskkill /PID`로 고쳤다. 요약은 `tools/flow-test/summarize.js`로 뺐다.
- **S3: 시작하지 않은 UC 뒤 첫 UC의 `browser_close` 누락**: UC-01을 시작하지 않아 UC-02가 처음 실행한 UC가 되자, 메인이 준비 5번 접속 확인에 쓴 브라우저를 닫지 않고 UC-02 agent에 넘겼다(도구 호출 6 `browser_navigate` → 14 agent, 그 사이 `browser_close` 없음). 메인이 완료 보고에서 스스로 밝혔다. 그 브라우저에는 favicon 404 1건뿐이고 UC-02는 로그인·데이터에 기대지 않아 판정에는 영향이 없다. 규칙(`workflow-usecase-do.md` 2단계 `UC마다 새 브라우저`: 예외 없이 모든 UC)이 이 경우도 덮으므로 지시문은 고치지 않았다. S1·S2·S4에서는 첫 UC 앞에도 닫았다. 같은 누락이 다시 보이면 "앞 UC를 시작하지 않았어도 실행하는 첫 UC 앞에서 닫는다"를 명시하는 후속 작업으로 다룬다.
- **메모리 부족**: 이전 세션에서 백그라운드 실행이 두 번(Codex 교차 리뷰, S3·S4 1차 재실행) 메모리 부족으로 중단됐다. S3·S4는 여유 메모리 약 1.3GB에서 하나씩 다시 실행해 끝까지 돌았다.

## 3. 남은 것

- 없음. S1~S6 모두 통과 (DoD-1~6 근거).
