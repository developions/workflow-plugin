# workflow 흐름 E2E 시험 결과 2 (init → plan → plan-review → do → usecase-plan → usecase-do → status)

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-01 21:50 ~ 22:50 |
| Claude Code | 2.1.333, `claude -p --plugin-dir <저장소>/plugins/workflow` (설치본 끔), `--permission-mode acceptEdits`. 이 환경의 `claude -p`에는 Bash 도구가 없고 PowerShell만 있다 |
| 플러그인 | 1.18.0 (`f88b1fc`) |
| 샘플 | `C:\intellij\wf-flow-test5\todo` — Node 내장 http 할 일 앱, CLAUDE.md·`.claude/` 없음, conventional 커밋 13개, `main`만 있음 |
| 요구사항 | 할 일 마감일(선택, YYYY-MM-DD) 입력·서버 검증(400 `마감일 형식이 올바르지 않습니다.`)·목록 표시·`지연` 표시 |
| 로그 | `C:\intellij\wf-flow-test5\out\NN-<단계>.jsonl`(stream-json), `.txt`(마지막 보고·도구 호출 순서·실행 뒤 git 상태) |
| 교차 검증 | Codex(gpt-6.2-astra, 읽기 전용) 2회: ① 지시문 독립 정적 점검(Claude 결론을 주지 않음) ② Claude의 E2E 지적을 로그·소스로 판정 |
| 비용 | `claude -p` 약 $22 (12회 집계, 메모리 부족으로 끊긴 1회 제외) |

- 질문에서 멈추면 `--resume`으로 "추천안대로"를 답했다. 사용자가 추천을 그대로 따르는 흐름이다.
- 07 단계는 메모리 부족으로 끊겨 07b로 다시 실행했다. 07b에는 "서버·브라우저는 띄우지 말 것" 지시를 넣었다.

## 1. 단계별 결과

| # | 커맨드 | 결과 |
|---|--------|------|
| 01·02 | workflow-init | 스택 없음 → `common`·`git`, conventional, CLAUDE.md 새로 만듦(`빌드`·`단일 테스트`·`lint` `(미정)`). 새 브랜치 `chore/workflow-init`에 `ff591ac` 커밋. 완료 보고에 `다음:` 줄 없음 |
| 03·04 | workflow-plan | 기준 브랜치 `기본 브랜치(main) 기준 (Recommended)` → `main`에서 `feature/add-todo-due-date` 생성. **작업 브랜치에 CLAUDE.md·`.claude/rules/workflow/` 없음** (plan이 질문 본문과 리스크에 스스로 적음). 결정 10건, DoD 5개, `541db1b` |
| 05~07b | workflow-plan-review | Claude 2건 + Codex 7건 중 6건 채택, `d5849dd`. 07에서 Codex 지적 확인을 위해 서버(3391)·Playwright를 띄우다 메모리 부족으로 끊김 |
| 08·09 | workflow-do | 1.1~3.2 구현, Phase 커밋 4개 + 리뷰 반영·DoD 확인 커밋, `npm run test` 11건 통과, DoD-1·2·3·5 `[V]`, PR 초안(`남은 기준: DoD-4`, `usecase: 없음`) |
| 10 | workflow-usecase-plan | UC 4개(정리 UC-04가 UC-01~03을 `선행`), 단계 47개, `environment.yaml`, `e693053` |
| 11·12 | workflow-usecase-do | 서버 꺼짐 → 기동하지 않고 중단(정상). 기동 지시 뒤 UC마다 새 브라우저, 47/47 통과, 서버 끄고 세션 스스로 종료, DoD-4 반영으로 계획서 100% `완료`, `47273e9`. PR 초안 다시 내지 않음 |
| 13 | workflow-status all | `완료`, 다음 없음. `chore/workflow-init`이 합쳐지지 않은 것은 알리지 않음 |

## 2. 문제 (E2E·교차 검증)

`재현` = E2E에서 실제로 일어남. `양쪽 확인` = Claude·Codex가 모두 소스·로그로 확인. `소스 확인` = 지시문 대조로만 확인.

| # | 심각도 | 문제 | 근거 | 상태 |
|---|--------|------|------|------|
| P1 | 높음 | init 직후 plan이 `기본 브랜치 기준`을 추천해 작업 브랜치에 CLAUDE.md·규칙 파일·기록 파일이 빠진다. init 완료 보고에 `다음:` 줄과 init 브랜치를 합치라는 안내가 없고, status도 합쳐지지 않은 init 브랜치를 알리지 않는다 | `workflow-init.md:251-258`(마지막 줄 규칙 없음), `workflow-plan.md:193`(이어 가는 작업이 아니면 기본 브랜치 추천), `out/03-plan.txt`, `out/04-plan-answer.txt`, `git log --all` | 재현, 양쪽 확인 (Codex N1·E1) |
| P2 | 중간 | Bash 도구가 없는 세션(Windows `claude -p`)에서 `plan-progress.sh`·`codex-review/run.sh`를 실행할 방법이 정해져 있지 않다. 모델이 bash 경로를 3번 추측했다. review는 Bash *도구* 부재를 Git Bash *설치* 부재와 같게 다룬다. PowerShell `bash`는 PATH에 따라 WSL(`C:\Windows\System32\bash.exe`)을 잡을 수 있다 | `workflow-plan.md:359-361`, `workflow-plan-review.md:124-125`, `out/04-plan-answer.jsonl`(호출 10~12), `out/*.jsonl` 첫 줄 tools | 재현, 양쪽 확인 (E2) |
| P3 | 중간 | usecase-do가 마지막 완료 기준을 반영해 계획을 `완료`로 닫아도 PR 본문 초안을 다시 내지 않는다. 사용자에게 남은 마지막 초안은 do 때 것(`남은 기준: DoD-4`, `usecase: 없음`)이다 | `workflow-do.md:414`, `workflow-usecase-do.md` PR 규칙 없음, `out/09-do-answer.txt`, `out/12-ucdo-start.txt` | 재현, 양쪽 확인 (E6) |
| P4 | 중간 | plan-review가 지적을 확인하려고 앱 서버·Playwright를 직접 띄웠다. review 지시문에 동적 확인을 허용할지, 허용하면 띄운 것을 어떻게 정리할지 규칙이 없다. (서버가 남았다는 처음 판단은 Codex가 반박: 세션이 `Stop-Process`로 끔) | `out/07-review-codex.jsonl`(호출 3·5·12·13) | 재현, 일부 반박 (E3) |
| P5 | 중간 | 비대화형 review는 Codex를 보내지 않는데 질문 목록에 전송 동의 항목이 없고, 대화로 동의를 주면 보내도 되는지 규칙에 없다 | `workflow-plan-review.md:32`, `out/05-review.txt`, `out/06-review-answer.jsonl` | 재현, 양쪽 확인 (E4) |
| P6 | 중간 | review가 확인하지 않은 전제("날짜를 일부만 입력하면 `''`로 저장된다")로 사용자 선택을 요구했다. 실제로는 브라우저가 제출을 막는다(07에서 확인, 07b에서 스스로 정정) | `out/05-review.txt` 지적 2, `out/07b-review-codex.txt` | 재현 (Codex가 로그에서 새로 찾음) |
| P7 | 중간 | 공용 정리 UC 하나가 모든 UC를 `선행`으로 둔다. 비대화형에서 UC 하나만 실패해도 정리 UC 전체가 건너뛰어져 성공한 UC의 데이터도 남는다. usecase-plan 완료 보고는 "UC 사이 선행 관계는 없습니다"로 문서와 다르게 썼다 | `workflow-usecase-plan.md:276-280`, `workflow-usecase-do.md:169-172`, `out/10-ucplan.txt`, usecase 문서 116-120행 | 양쪽 확인 (Codex R4·E7). 이번 실행은 모두 통과해 잔류 없음 |
| P8 | 낮음 | 한 커맨드에서 준 일회성 대화 지시가 `2. 결정 사항`에 남아 뒤 커맨드가 계속 지킬 제약으로 읽는다 | 계획서 결정 #11, `out/09-do-answer.txt` "앞서 … 지시가 있어 이번에도 실행하지 않았습니다" | 재현, 양쪽 확인 (E5) |
| P9 | 높음 | usecase 실행 견고성: ① runner가 확인 창을 연 채 `확인 필요`로 돌려주면 메인이 묻기 전에 `browser_console_messages`를 불러 막힌다 ② runner가 `[~]`를 도구 실행 전에 쓰므로 agent가 끊기면 메인이 이미 효과가 난 단계를 다시 실행할 수 있다 ③ 서비스 여러 개 준비 중 중단하면 먼저 띄운 서버가 남는다(서버 끄기가 종료 처리 2에만 있음) | ① `usecase-runner.md:36`·`workflow-usecase-do.md:179` ② `usecase-runner.md:53`·`workflow-usecase-do.md:194` ③ `workflow-usecase-do.md:95-98`·`:139`·`:198` | 소스 확인 (Codex R3·N9·R1) |
| P10 | 높음 | 다음 커맨드 판정: ① roadmap 현황이 `취소` 업무를 계획서가 없다는 이유로 `대기`로 되돌린다 ② usecase-plan `새로 작성`으로 교체된 옛 문서의 `[X]`가 status·roadmap에서 계속 `회귀`로 잡힌다 | ① `workflow-roadmap.md:195`·`:199`(취소 제외 없음) ② `workflow-usecase-plan.md:157`·`workflow-status.md:56`·`workflow-roadmap.md:198` | 소스 확인 (Codex N7·N8) |
| P11 | 중간 | 커맨드 사이 기준 불일치: ① do는 `미정`·`TBD`·`확인 필요`·리뷰 `보류`도 미결로 보지만 status는 `(미결)` 표시만 센다 ② roadmap만 usecase 문서 존재 여부로 다음 커맨드를 고른다(status·usecase-do는 매핑 대조) ③ status의 회귀 판정이 `브랜치 불일치` 실행을 거르지 않는다 ④ usecase-do 반영이 매핑 ID만 보고 DoD의 현재 `(확인: …)` 방법을 다시 대조하지 않는다 | ① `workflow-do.md:191-194` ↔ `workflow-status.md:50` ② `workflow-roadmap.md:210` ↔ `workflow-status.md:67` ③ `workflow-status.md:55` ↔ `workflow-usecase-do.md:93` ④ `workflow-usecase-do.md:224` | 소스 확인 (Codex N12·R6·R9·N10) |
| P12 | 낮음 | `plan-progress.sh --fix`가 상태 꼬리 없는 제목 `### Phase 1. 통계 — 완료율 계산 (100%)`을 상태 꼬리로 보고 `통계 — 대기 (0%)`로 바꿔 이름을 지운다 (상태 단어 뒤 `[^(]*` 허용) | `scripts/plan-progress.sh:157`, 임시 계획서로 재현 | 재현 (Codex R13) |
| P13 | 낮음 | ① plan 브랜치 후보가 init이 CLAUDE.md `## git`에 쓴 형식보다 기존 브랜치 관례를 먼저 따른다 ② review의 요구사항 문서 선행 커밋 분기에 detached HEAD 예외가 없다 ③ status가 같은 이름 로컬 브랜치가 있으면 원격 추적 브랜치를 목록에서 빼 원격에만 있는 계획서를 놓친다 | ① `workflow-plan.md:290` ② `workflow-plan-review.md:200` ③ `workflow-status.md:33` | 소스 확인 (Codex N2·R5·N13) |

### 재현되지 않거나 낮게 본 Codex 지적

- N4(init lint·로컬 실행 명령에 실행 파일이 빠짐): 표 문구는 그렇지만 이전 init 시험 출력은 `mvn spring-boot:run`처럼 실행 파일을 붙였다. 재현 안 됨.
- N3·N5·N6·N11·N14, R2·R7·R8·R10·R11·R12: 문구상 맞지만 경계 사례. 이번 범위에서 뺀다. (Codex 원문: 세션 scratchpad `codex-static.md`)

## 3. 정상 확인

- 이슈 트래커 조회 없음, 질문·보고 한국어 합니다체(`/simplify`·`/code-review` 뒤 포함), Phase 단위 자동 커밋과 `Plan:` 줄, 단계마다 `진행 표시 일치`.
- usecase-do: 서버 꺼짐 → 비대화형 중단, 기동 지시 뒤 UC마다 `browser_close` → `browser_resize` → agent, 정리 UC의 `(되돌리기 어려움)` 단계 실행, 직접 띄운 서버 끄고 health 확인, 세션 스스로 종료, 증적 폴더 git 제외.
- 마지막 줄 규칙: do → `usecase-plan`, usecase-plan → `usecase-do`, 완료 후 줄 없음, status `없음 (완료)`로 서로 일치.
