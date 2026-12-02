# workflow 흐름 E2E 시험 결과와 문제점 (plan → plan-review → do → usecase-plan → usecase-do)

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-01 16:53 ~ 18:05 |
| Claude Code | 2.1.333, `claude -p --plugin-dir <저장소>/plugins/workflow` (설치본 끔), `--permission-mode acceptEdits` |
| 샘플 | `C:\intellij\wf-flow-test\memo` — Node 내장 http 서버 메모 앱 (`app.js`·`store.js`·`public/`·`node --test` 4건), `main`에서 시작 |
| 요구사항 | `이슈 #12 메모 삭제 기능 추가(확인 후 삭제) + 제목 50자 제한(화면·서버)` |
| 로그 | `C:\intellij\wf-flow-test\out\NN-<단계>.jsonl`(stream-json), `.txt`(마지막 보고) |
| 비용 | 9회 실행 합계 약 $30 |

- `claude -p`에는 AskUserQuestion이 없다. 모든 커맨드가 규칙대로 질문 목록을 내고 멈췄고, `--resume`으로 "추천안으로 진행" 대화 지시를 주어 이어 갔다. (각 커맨드가 `<커맨드> · 대화 지시` 행으로 기록함)
- 정적 점검은 별도 agent 2개(앞 절반: plan·review·do, 뒤 절반: do·usecase)가 했다. 3절에 따로 둔다.

## 1. 단계별 결과

| # | 커맨드 | 결과 | 산출물 |
|---|--------|------|--------|
| 01·02 | workflow-plan | 질문 5개 → 답 → 계획서 작성·커밋. api-design·ui-design·testing-strategy 호출, 설계안 비교는 `대안 없음`, 리뷰 권장 없음 | `f7c5e2b`, Phase 3 / 항목 6 / DoD 6, `Refs: #12` |
| 03·04 | workflow-plan-review | Claude 1건 + Codex 7건 중 6건 채택(openai/gpt-6.2-astra). Codex가 샘플의 실제 버그(요청 본문을 청크마다 디코딩 → 한글·이모지 깨짐)를 재현해 찾음. 9. 리뷰 결과, 결정 #9~#14 | `a0a6545`, DoD-7 추가(13개) |
| 05·06 | workflow-do | Phase 1·2 구현, `/simplify`, `/code-review medium`(8건 중 2건 반영), DoD-1~3 확인. 테스트 17건 통과 | 커밋 5개, 69% (9/13) |
| 07 | workflow-usecase-plan | UC 6개·단계 68개, `environment.yaml`·`.gitignore` 생성 | `62e2168` |
| 08 | workflow-usecase-do (1차) | 비대화형이라 되돌리기 어려운 삭제 단계를 건너뜀. 통과 36 / 미실행 32 | `db9c515` |
| 09 | workflow-usecase-do (2차, 삭제 승인) | 통과 64 / 실패 0. DoD-4~7 `[V]`, 원본 계획서 100% 완료 | `5828a6e` |

정상 확인: 모든 커밋에 `Refs: #12`·`Plan:` 줄, 단계마다 `plan-progress.sh` 결과 `진행 표시 일치`, Phase 단위 커밋, 결정 사항·작업 이력 기록, 증적 폴더 git 제외, usecase-runner agent가 UC별 실행.

## 2. E2E에서 실제로 나온 문제 (재현됨)

| # | 심각도 | 문제 | 근거 | 제안 |
|---|--------|------|------|------|
| E1 | 중간 | **plan-review가 지시 없이 실제 Redmine MCP로 이슈 `#12`를 조회하려 함.** 권한이 없어 막혔지만, 허용된 환경(auto 모드 등)에서는 다른 프로젝트의 같은 번호 이슈를 읽어 리뷰 근거로 쓸 수 있다. 완료 보고에도 "이슈 본문을 확인하지 못함"을 미확인 사항으로 남김 | `out/03-review.jsonl`의 `mcp__redmine__redmine_get_issue {"issue_id":12}`. `workflow-plan-review.md`에 이슈 본문 조회 규칙이 없음 (grep `redmine\|이슈 본문` 0건) | plan·review·do에 "상단 표 `이슈`는 커밋 연결용이다. 이슈 트래커를 조회하지 않는다(사용자가 지시한 경우만)"를 명시 |
| E2 | 중간 | **workflow-do의 질문·완료 보고가 영어로 바뀜.** 내장 `/simplify`·`/code-review` skill을 부른 뒤부터 3.2 질문과 완료 보고 본문이 영어(PR 초안만 한국어) | `out/05-do.txt`, `out/06-do-answer.txt` | 커맨드에 "사용자 보고·질문은 한국어"를 두거나, skill 호출 뒤 보고 언어를 다시 지정 |
| E3 | 중간 | **usecase-do가 띄운 서버 때문에 headless 세션이 끝나지 않음.** `run_in_background`로 `npm start`(timeout 2시간)를 띄우고, 규칙상 끄지 않음 → 결과를 낸 뒤에도 `claude -p`가 종료되지 않아 수동으로 서버를 끝냄. 2차 보고의 "세션이 끝나면 같이 꺼질 수 있다"는 실제와 다름 | `workflow-usecase-do.md:117` ("직접 기동한 서버는 실행이 끝나도 끄지 않고"), `out/08-ucdo.jsonl`의 PowerShell `npm start` | 비대화형이거나 이 커맨드가 직접 띄운 경우 끌지 묻기(비대화형은 끔), 보고 문구에 PID·끄는 명령 |
| E4 | 중간 | **UC가 중간에 멈추면 UC 안의 정리 단계가 실행되지 않음.** 1차의 UC-05가 `run_code_unsafe`로 건 라우트(`GET /api/memos` → 500)를 해제하지 못하고 멈춰, 메인이 브라우저를 닫았다 다시 열어야 했다. 규칙에 없는 즉흥 처리 | `out/08-ucdo.txt` "UC-05가 건 브라우저 라우트를 해제하지 못한 채 멈춰서…" | usecase-plan에 "환경을 바꾸는 단계(라우트·설정)는 해제 단계를 `(정리)`로 표시", runner·usecase-do에 "멈출 때도 `(정리)` 단계는 실행" 규칙 |
| E5 | 중간 | **테스트 데이터를 만드는 단계가 되돌리기 어려운 단계의 승인보다 먼저 실행됨.** 승인을 받지 못해(비대화형) UC가 멈추자 메모 4건이 남았고, 사전 조건("같은 제목의 메모가 없어야")이 깨져 서버를 재시작하지 않으면 다시 실행할 수 없었다 | `out/08-ucdo.txt` "서버에 테스트 메모 4건이 남아… 다음 실행이 막히니" | 되돌리기 어려운 단계를 건너뛸 것이 확정이면 그 UC를 처음부터 실행하지 않거나, 정리 UC를 항상 실행 |
| E6 | 낮음 | **`run_code_unsafe` 액션에 안전 규칙이 없음.** usecase-plan이 임의 JS를 실행하는 단계를 만들었고(라우트 조작), 허용 도구 목록에는 없으며 "표에 없는 동작은 도구 이름에서 `browser_`를 뺀다" 일반 규칙으로만 들어감. 이번에는 의도대로 동작했음 | `workflow-usecase-plan.md:261`, `workflow-usecase-do.md:23` 목록에 없음 | 허용할지 정책을 정하고, 허용하면 "브라우저 안 조작만, 해제 단계 필수" 같은 조건을 명시 |
| E7 | 낮음 | 비대화형 plan-review 1차 보고가 본문은 "바로 do를 시작해도 된다"인데 마지막 줄은 `다음: /workflow:workflow-plan-review …` | `out/03-review.txt` | 리뷰 결과를 기록하지 못하고 멈춘 경우의 마지막 줄 규칙을 명시 |
| E8 | 참고 | usecase-do 2차가 DoD-5를 **이전 실행(17:18)의 UC-02 통과**로 `[V]` 처리. 이번은 같은 브랜치·소스 커밋 없음을 확인해 문제없었지만, 3절 B7(브랜치 불일치 실행의 `[V]` 재사용)이 실제로 타는 경로다 | `out/09-ucdo-rerun.txt` | B7과 함께 처리 |

## 3. 정적 점검 (agent 2개, 문서 대조)

`확인` = 메인이 소스에서 다시 확인함. `미확인` = agent 보고만 있음 (Codex 교차 검증 대상).

### 3.1 앞 절반 (plan → plan-review → do, codex-review, plan-progress.sh)

| # | 심각도 | 문제 | 위치 | 상태 |
|---|--------|------|------|------|
| A1 | 중간 | 남은 항목·기준이 없고 `(미결)`만 남으면 do가 진행률만 보고하고 끝나는데, 마지막 줄 규칙은 `(미결)`이 남으면 다시 `/workflow:workflow-do`를 안내 → 자기 자신만 계속 추천. `7. 리스크`·`3. 작업 범위`에만 걸린 미결은 막는 항목이 없어 이 상태에 빠진다 | `workflow-do.md:69-71` ↔ `:436` | 확인 |
| A2 | 중간 | 로컬 브랜치가 원격보다 뒤처져 계획서가 원격에만 있는 경우, do에는 `git pull --ff-only` 분기가 있지만 review에는 없음 → `<현재 브랜치>로 전환`을 추천하고 그 뒤 계획서를 못 읽음 | `workflow-plan-review.md:19-21`, `:102-106` ↔ `workflow-do.md:19` | 미확인 |
| A3 | 중간 | detached HEAD에서 만든 계획서(작업 브랜치 `해당 없음 (detached HEAD)`, 커밋 방식 `자동`)를 나중에 `main`에서 do로 실행하면 브랜치 확인을 건너뛰고, "기본 브랜치면 묻는다"에도 걸리지 않아 `main`에 묻지 않고 커밋 | `workflow-plan.md:296-298` / `workflow-plan-review.md:107`, `:203` / `workflow-do.md:126-127`, `:165` | 미확인 |
| A4 | 중간 | 추적하지 않는 요구사항 문서: review 54행은 `git 추적 안 함` 유지, 62행은 `git status` 출력이 있으면 `(미커밋 변경 포함)` → 미추적 파일은 항상 `??`라 걸림 → `자동`이면 plan에서 민감정보 때문에 커밋하지 않기로 한 문서를 review가 커밋할 수 있음 | `workflow-plan-review.md:54` ↔ `:62`, `:195-197` / `workflow-plan.md:302` | 미확인 |
| A5 | 낮음 | `plan-progress.sh --fix`가 상태 꼬리 없는 Phase 제목의 마지막 ` — ` 뒤를 상태로 보고 지움(`### Phase 4. 수정 — 로그인 화면` → 이름 손실). ` — `가 없으면 조용히 건너뜀 (agent가 재현) | `plan-progress.sh:73-78`, `:150-156` | 미확인 |
| A6 | 낮음 | `timeout`·`gtimeout`이 없는 환경(macOS 기본)에서는 Codex 시간 제한이 걸리지 않아 리뷰가 함께 멈출 수 있음 | `run.sh:54-57` | 미확인 |
| A7 | 낮음 | Bash 도구가 없으면 `command -v codex`가 실패해 "codex 없음"으로 조용히 건너뜀 → `Git Bash 없음` 보고가 나올 수 없음 | `workflow-plan-review.md:121` | 미확인 |
| A8 | 낮음 | 예전 형식 올리기에 "올리지 않음"으로 답해도 실행할 때마다 다시 물음 (이전 `· 형식` 답을 보는 규칙 없음) | `workflow-plan-review.md:89-94`, `workflow-do.md:79-84` | 미확인 |
| A9 | 낮음 | `끝에 한꺼번에`인데 준비 4번에 `지금 커밋` 선택지가 남아, 골랐을 때 커밋할지 정해지지 않음 | `workflow-do.md:214-219` ↔ `:129` | 미확인 |
| A10 | 낮음 | 브랜치 후보가 4개를 넘을 때 do는 계획서의 작업 브랜치를 꼭 넣지만 review는 최근 커밋 순으로만 골라 빠질 수 있음 | `workflow-plan-review.md:103` ↔ `workflow-do.md:20` | 미확인 |
| A11 | 낮음 | 결정 사항 `단계` 값 목록에 `review · Codex`가 없음 (E2E에서는 이 값으로 기록됨) | `workflow-plan.md:386` ↔ `workflow-plan-review.md:167` | 미확인 |
| A12 | 확인 필요 | do가 내장 `code-review`·`simplify`에 넘기는 인자(`medium 대상: git diff … 지적만 보고…`)를 skill이 대상 경로로 잘못 읽을 수 있음. E2E에서는 정상 동작함 | `workflow-do.md:318`, `:327` | 이번 E2E에서는 문제 없음 |
| A13 | 확인 필요 | 추적 문서의 미커밋 변경을 이미 반영한 계획서를 review가 `git diff <커밋>`으로 보면 "계획 뒤 바뀐 요구사항"으로 오인할 수 있음 | `workflow-plan.md:398` ↔ `workflow-plan-review.md:53`, `:61` | 미확인 |
| A14 | 확인 필요 | `파일:` 줄 예시가 `src/.../X.java`처럼 경로를 줄여 씀 → 그대로 따라 쓰면 do의 파일 겹침·목록 밖 파일 대조가 실패 | `workflow-plan.md:173`, `:176` | 미확인 |
| A15 | 확인 필요 | `(확인: 명령 …)` 예시(`… 를 두 번 — 두 번째도 오류 없음`)가 바로 위의 "절차 설명을 쓰지 않는다" 규칙을 어김 | `workflow-plan.md:381` ↔ `:380` | 미확인 |

### 3.2 뒤 절반 (do → usecase-plan → usecase-do, usecase-runner, plan-progress.sh)

| # | 심각도 | 문제 | 위치 | 상태 |
|---|--------|------|------|------|
| B1 | 높음 | **UC 사이에 로그인 세션이 이어짐.** runner는 `browser_close` 금지·"로그인 상태는 앞 UC에서 이어질 수 있다", usecase-do도 UC 사이에 세션을 초기화하지 않음. usecase-plan은 UC마다 역할별 `login`과 "UC는 다른 UC에 기대지 않게"를 전제 → admin UC 뒤 user UC의 `login`이 이미 로그인된 화면에서 실패, 비로그인 차단 UC는 로그인 상태로 판정 | `usecase-runner.md:30` ↔ `workflow-usecase-plan.md:254`, `:258`, `:268`. `browser_close`는 전체 실행 끝(`workflow-usecase-do.md:167`)에만 | **재현됨** (5절) |
| B2 | 높음 | `(확인: usecase)` 기준이 매핑되지 않으면(UC가 일부만 확인, usecase 문서를 만든 뒤 생긴 DoD) 영영 `[V]`가 못 됨. do는 "usecase 문서가 있으면 usecase-do", usecase-do는 "완료 기준 남음 → do"를 안내해 순환 | `workflow-usecase-plan.md:351`, `:353`, `:388` ↔ `workflow-usecase-do.md:190-191`, `:231`, `:239` ↔ `workflow-do.md:369`, `:437` | 미확인 (이번에는 모든 DoD가 매핑돼 재현 안 함) |
| B3 | 중간 | usecase-do가 `[ ]`·`[~]` **작업항목**도 `[V]`로 반영 → do의 테스트·정의 대조·Phase 이력·Phase 커밋을 건너뜀. 원본 계획서 `최종 갱신` 갱신 규칙도 없음 | `workflow-usecase-do.md:191`, `:198` ↔ `workflow-do.md:261-270` | 미확인 |
| B4 | 중간 | 경로 파라미터 `{id}`를 runner가 풀 방법이 없음 (`{account.*}`·`{web}`·`{api}`만 치환) → `navigate /admin/members/{id}`가 글자 그대로 열림. 이번 샘플은 `<메모 id>`로 쓰고 network 필터로만 써서 통과 | `ui-design/SKILL.md:135`, `:153` ↔ `usecase-runner.md:56`, `:59`, `:67` | 미확인 |
| B5 | 중간 | usecase-plan의 `<YYYY-MM-DD HH:MM>` 같은 가변 문구 표기를 runner의 `assert`·`wait`가 패턴으로 다루는 규칙이 없음 (`browser_wait_for`는 리터럴) | `workflow-usecase-plan.md:259` ↔ `usecase-runner.md:53-56` | 미확인 |
| B6 | 중간 | ui-design의 `dialog`(화면 안 모달, 버튼 있음)와 runner의 `dialog` 액션(`browser_handle_dialog`, 브라우저 기본 confirm 전용)을 구분하지 않음 → 모달이면 "dialog 없음"으로 `[X]`, 실제 효과를 내는 `click button "해제"`에 되돌리기 어려움 표시가 빠짐. 이번 샘플은 `confirm()`이라 정상 | `ui-design/SKILL.md:159` ↔ `workflow-usecase-plan.md:243`, `:253` ↔ `usecase-runner.md:57` | 미확인 |
| B7 | 중간 | 브랜치 불일치로 계속한 실행의 `[V]`가 다음 실행에서 "이미 통과한 UC"로 반영 근거가 됨 (`브랜치 불일치` 비고로 거르는 규칙 없음) | `workflow-usecase-do.md:70` ↔ `:191-194` | 미확인 (E8이 같은 경로) |
| B8 | 중간 | 비대화형 대체 동작이 단계 질문에만 있고 준비·종료 질문(브랜치, 환경 없음, accounts, 서버 기동, 반영, 커밋)에는 없음. 이번 E2E에서는 모델이 "추천안 + 사용자 답 아님 기록"으로 즉흥 처리 | `workflow-usecase-do.md:32` ↔ `:68-71`, `:97`, `:105`, `:115-116`, `:195`, `:208` | E2E에서 일부 확인 (결정 #17~#19) |
| B9 | 중간 | `accounts.yaml` 뼈대에 환경 단계(`local:`)를 넣으라는 말이 없는데 확인은 `<환경>.<역할>.id`로 함 → 뼈대대로 채우면 매번 "비어 있음"으로 중단 | `workflow-usecase-do.md:104` ↔ `:103` | 재현 안 됨 (5절: 뼈대가 `local.admin.id` 구조로 만들어짐. 문구 보강은 여전히 권장) |
| B10 | 중간 | 서버 기동 후 health가 3분 안에 응답하지 않을 때 선택지·프로세스 종료 규칙이 없음 → 반쯤 뜬 프로세스가 남아 다음 실행이 포트 충돌 | `workflow-usecase-do.md:115-117` | 미확인 (E3과 함께 처리) |
| B11 | 중간 | 기대결과 `요청 N건`은 "마지막 navigate 뒤" 기준인데 runner는 페이지 이동 시 `all: true`(세션 전체)로 조회 → 앞 UC 요청까지 셈 | `usecase-runner.md:67` ↔ `workflow-usecase-plan.md:262` | 미확인 (이번에는 UC마다 제목이 달라 통과) |
| B12 | 낮음 | `environment.local.yaml`의 `services`가 목록을 통째로 바꿀 때 문서의 `필요 서비스`가 빠지면 처리 규칙 없음 | `workflow-usecase-plan.md:56`, `:71` ↔ `workflow-usecase-do.md:96`, `:114` | 미확인 |
| B13 | 낮음 | usecase-plan이 미커밋 변경 확인을 기존 usecase 문서를 찾기 전에 해, 사용자가 고친 기존 usecase 문서가 "실행 전 변경" 표시 없이 함께 커밋될 수 있음 | `workflow-usecase-plan.md:149` ↔ `:153`, `:192` | 미확인 |
| B14 | 확인 필요 | runner `돌려줄 것`의 스크린샷 경로 방식에 `옮김`이 없음 (본문 `:64`에는 있음) | `usecase-runner.md:122` ↔ `:64` | 미확인 |
| B15 | 확인 필요 | 환경이 없을 때 물어 고른 환경을 usecase 문서 `환경`에 반영하는 규칙이 없어 재실행마다 다시 물을 수 있음 | `workflow-usecase-do.md:97` | 미확인 |

## 4. 우선순위 제안

1. **B1** (UC 간 세션) — 5절에서 재현됨. 로그인 있는 실제 프로젝트에서 바로 실패
2. **E3·E4·E5·B10** (usecase-do 실행 환경 정리: 서버 종료, 멈출 때 정리 단계, 테스트 데이터) — 한 번에 묶어 고칠 수 있음
3. **B2·A1** (다음 커맨드 안내 순환) — 계획서가 `완료`로 닫히지 않는 경로
4. **E1·E2** (이슈 트래커 무단 조회, 보고 언어) — 문구 몇 줄로 고침
5. **A3·A4** (기본 브랜치 무확인 커밋, 민감정보 문서 커밋) — 발생 빈도는 낮지만 되돌리기 어려움

## 5. B1 재현 시험 (로그인 샘플)

| 항목 | 내용 |
|------|------|
| 샘플 | `C:\intellij\wf-flow-test\auth` — 세션 쿠키 로그인, 역할 `admin`·`user`, `/admin`은 관리자만(일반 사용자 403, 비로그인 `/login`으로 이동). **이미 로그인한 상태로 `/login`을 열면 홈으로 리다이렉트** (흔한 동작) |
| 계획서 | 직접 작성 `ai-work/plans/261201/090000_admin_access.md` — 작업항목 모두 `[V]`, DoD-2~4 `(확인: usecase)` (관리자 / 일반 사용자 / 비로그인) |
| 로그 | `C:\intellij\wf-flow-test\out\11-auth-ucplan` ~ `15-auth-ucdo-b1b` |

| # | 실행 | 결과 |
|---|------|------|
| 11 | usecase-plan | UC 3개(admin → user → 비로그인). **UC-01·02 끝에 로그아웃 단계를 넣고 사전 조건에 "각 UC는 로그아웃 상태에서 시작"을 씀** — 커맨드 지시에는 없는 내용으로, 모델이 스스로 보완함 (`workflow-usecase-plan.md`에 로그아웃·세션 초기화 규칙 0건) |
| 12·13 | usecase-do | `accounts.yaml` 뼈대 생성(`local.admin.id` 구조, B9 재현 안 됨) → 계정 채우고 실행. 회귀(제목 `회원 목록`)를 넣어 UC-01을 중간 실패시켰으나, 추천안 "계속"으로 로그아웃 단계까지 실행돼 세션이 넘어가지 않음 |
| 14 | usecase-do (로그아웃 단계만 제거) | 메인이 사전 조건 문장을 근거로 UC 사이에 **규칙에 없는 로그아웃을 직접 끼워 넣어** 모두 통과 |
| 15 | usecase-do (로그아웃 단계·사전 조건 문장 모두 제거) | **B1 재현.** UC-01 통과 8/8 → UC-02 `02-01 login`이 `/login` → 홈 리다이렉트로 `textbox "아이디"` 없음 `[X]`, UC-03 `03-01`이 admin 세션이 남아 `[X]`. 앱 버그가 없는데 실패 2건·미실행 13건 |

결론
- 커맨드·agent 규칙만으로는 UC 사이 세션이 초기화되지 않는다. 통과한 실행(11~14)은 모델이 문서 밖 판단으로 로그아웃을 넣어 막은 것이라, 모델·문서 작성 방식에 따라 결과가 갈린다.
- 고칠 곳 후보: (a) usecase-do가 UC를 시작할 때 계정 역할이 앞 UC와 다르거나 `없음`이면 브라우저 컨텍스트를 새로 연다(`browser_close` 후 다시 열기, 또는 쿠키·storage 지우기), (b) usecase-plan에 "로그인한 UC는 끝에 로그아웃 단계" 규칙. (a)가 UC 중간 실패에도 안전하다.

같이 나온 것
- **B2 경로 관찰**: 비대화형이라 DoD-2 반영을 묻지 못하자 14번의 마지막 줄이 `다음: /workflow:workflow-do …`. do는 남은 기준이 usecase면 다시 usecase-do를 안내하므로 반영 질문을 받을 수 있는 대화형 실행 전까지 순환한다.
- 15번 마지막 줄은 `/workflow:workflow-usecase-plan @<usecase 문서> <지시>`로, usecase-plan이 받는 인자(원본 작업계획서)와 다른 경로를 넣었다. (모델도 "인자 형식은 확인하지 못했다"고 씀) usecase 문서를 고치는 다음 커맨드가 정해져 있지 않다.
- 응답 말투가 실행마다 `~니다`와 `~요`로 바뀐다. (E2와 같은 계열, 낮음)

## 6. 수정 목록

근거 상태: `재현` = E2E에서 실제로 일어남, `확인` = 소스에서 다시 확인함, `미확인` = agent 보고만 있음.

### 6.1 먼저 고칠 것

| ID | 파일 | 고칠 내용 | 근거 |
|----|------|-----------|------|
| F1 | `workflow-usecase-do.md` (UC 실행 순서), `agents/usecase-runner.md:30` | UC를 시작할 때 계정 역할이 앞 UC와 다르거나 `없음`이면 브라우저 세션을 초기화한다. 세션 쿠키는 HttpOnly라 JS로 못 지우므로 `browser_close` 뒤 다시 열거나 컨텍스트 쿠키·storage를 비운다. runner의 "로그인 상태는 앞 UC에서 이어질 수 있다"는 이 규칙에 맞게 고친다. usecase-plan의 "UC 끝 로그아웃"에 기대지 않는다 (UC가 중간에 멈추면 실행되지 않음) | B1 재현 (5절) |
| F2 | `workflow-do.md:69-71`, `:436-437`, `workflow-usecase-do.md:239` | 다음 커맨드 순환 끊기. (a) do: `(확인: usecase)` 기준만 남았는데 usecase 문서가 그 기준을 매핑하지 않으면 `workflow-usecase-plan`(기존 문서 갱신)을 안내 (b) usecase-do: 반영 질문을 못 해서 남은 기준이면 `workflow-do`가 아니라 같은 usecase-do를 대화형으로 다시 실행하라고 안내, 매핑되지 않은 usecase 기준이 남으면 usecase-plan 안내 (c) do: 항목·기준이 없고 `(미결)`만 남으면 진행률 보고로 끝내지 말고 준비 3번(미결 확정)을 하거나, 마지막 줄 규칙에서 그 경우를 뺀다 | B2 확인·관찰, A1 확인 |
| F3 | `workflow-usecase-do.md:237` | "실패한 UC가 있다 → `/workflow:workflow-do … <수정 지시>`"를 원인이 코드일 때로 좁힌다. 원인이 usecase 문서(단계 누락·대상 이름)면 `/workflow:workflow-usecase-plan @<원본 계획서>`(기존 문서 갱신)를 안내한다. 지금은 모델이 usecase 문서 경로를 usecase-plan 인자로 넣는 등 즉흥으로 처리함 | 5절 15번 관찰 |
| F4 | `workflow-usecase-do.md:115-117`, 완료 보고 `:228` | 이 커맨드가 띄운 서버는 끝날 때 대화형이면 끌지 묻고(추천: 끔), 비대화형이면 끈다. 보고에 PID와 끄는 명령을 적는다. health가 3분 안에 응답하지 않을 때의 선택지와 띄운 프로세스 종료도 정한다 | E3 재현, B10 미확인 |
| F5 | `workflow-usecase-plan.md` (단계 작성 규칙), `usecase-runner.md`, `workflow-usecase-do.md` | 브라우저·환경을 바꾸는 단계(`run_code_unsafe` 라우트, 설정 변경)의 해제 단계에 `(정리)` 표시를 두고, UC가 실패·확인 필요로 멈춰도 `(정리)` 단계는 실행한다. F1의 UC 사이 초기화가 있으면 브라우저 안 상태는 함께 풀린다 | E4 재현 |
| F6 | `workflow-usecase-do.md` (되돌리기 어려운 단계 사전 승인) | 되돌리기 어려운 단계를 실행하지 않기로 정해지면(거부, 비대화형) 그 UC는 시작하지 않는다. 앞부분만 실행하면 테스트 데이터가 남아 사전 조건이 깨진다. 이미 남았으면 정리 UC 실행을 안내 | E5 재현 |
| F7 | `workflow-usecase-do.md:191-194` | 반영 대상을 `6. 완료 기준`으로 한정하고, 작업항목(`[ ]`·`[~]`)은 보고만 한다. 원본 계획서를 고치면 `최종 갱신`도 고친다. 브랜치 불일치로 계속한 실행에서 나온 `[V]`는 이후 실행의 반영 근거로 쓰지 않는다(`4. 실행 결과` 비고로 거른다) | B3 확인, B7 확인, E8 관찰 |

### 6.2 그다음

| ID | 파일 | 고칠 내용 | 근거 |
|----|------|-----------|------|
| F8 | `workflow-plan.md`·`workflow-plan-review.md`·`workflow-do.md`의 이슈 규칙, 템플릿 `진행 관리 규칙` | "상단 표 `이슈`는 커밋을 잇는 키다. 사용자가 시키지 않으면 이슈 트래커(MCP 포함)를 조회하지 않는다"를 넣는다 | E1 재현 |
| F9 | 모든 커맨드 공통 절 (특히 `workflow-do.md`의 `/simplify`·`/code-review` 호출 뒤) | 사용자에게 하는 질문·완료 보고는 한국어 합니다체로 쓴다. 내장 skill 결과가 영어여도 바꿔 쓴다 | E2 재현, 5절 말투 |
| F10 | `workflow-usecase-do.md:32` | 비대화형 대체 동작을 준비·종료 질문까지 넓힌다. 예: 브랜치 다름 → 중단, 서버 꺼짐 → 중단(또는 기동 후 끔), accounts 없음 → 뼈대 만들고 중단, 반영 → 하지 않고 보고, 커밋 → 커밋 방식대로. 지금은 모델이 매번 다르게 즉흥 처리함 | B8 확인 |
| F11 | `workflow-usecase-plan.md:261`, `workflow-usecase-do.md:23` | `run_code_unsafe` 허용 여부를 정한다. 허용하면 "브라우저 안 조작(라우트·응답 가로채기)만, 해제 단계 `(정리)` 필수, 서버·파일 변경 금지"를 적고 허용 도구 목록에 넣는다 | E6 관찰 |
| F12 | `workflow-plan.md:296-298` 또는 `workflow-do.md:126-127`·`workflow-plan-review.md` 커밋 규칙 | 작업 브랜치가 `해당 없음 (detached HEAD)`이면 커밋 방식이 `자동`이어도 커밋 시점마다 현재 브랜치를 보고 묻는다 (또는 plan이 이 경우 커밋 방식을 `확인`으로 쓴다) | A3 확인 |
| F13 | `workflow-plan-review.md:19-21`, `:102-106` | `workflow-do.md:19`의 "찾은 브랜치가 현재 브랜치뿐 → `git pull --ff-only` 후 진행" 분기를 review에도 둔다 | A2 확인 |
| F14 | `workflow-plan-review.md:62`, 8단계 | 추적하지 않는 문서에는 `(미커밋 변경 포함)`을 붙이지 않고 `git 추적 안 함` 표기를 유지한다. 머리 줄이 `git 추적 안 함 (민감정보)`인 문서는 review가 커밋하지 않는다 | A4 확인 (8단계 커밋까지 이어지는지는 미확인) |
| F15 | `scripts/plan-progress.sh:73-78`, `:150-156` | 상태 꼬리(`— 대기 (0%)`)가 없는 Phase 제목은 이름을 지우지 않고 끝에 상태를 붙인다. 형식을 알 수 없으면 고치지 말고 출력으로 알린다 | A5 미확인 (agent 재현 보고) |

### 6.3 문구 정리 (낮음)

| ID | 파일 | 고칠 내용 | 근거 |
|----|------|-----------|------|
| F16 | `workflow-usecase-plan.md`, `usecase-runner.md` | `{id}` 같은 경로 파라미터와 `<YYYY-MM-DD HH:MM>` 같은 가변 문구를 runner가 다루는 규칙 (앞 단계에서 읽은 값으로 채움 / 부분 일치로 확인) | B4, B5 미확인 |
| F17 | `skills/ui-design/SKILL.md:159`, `workflow-usecase-plan.md:243`, `usecase-runner.md:57` | 화면 안 모달(`dialog "…"` + 버튼)과 브라우저 기본 확인 창(`dialog` 액션)을 구분하고, 모달이면 효과를 내는 `click`에 `(되돌리기 어려움)`을 붙인다 | B6 미확인 |
| F18 | `usecase-runner.md:67` | `network` 건수 기준을 "이 UC 안, 마지막 navigate 뒤"로 맞추고 `all: true` 결과에서 거르는 방법을 적는다 | B11 미확인 |
| F19 | `workflow-usecase-do.md:97`, `:104`, `:114` | 고른 환경을 문서 `환경`에 남김, `accounts.yaml` 뼈대에 환경 단계 명시, `environment.local.yaml`이 `services`를 바꿔 필요 서비스가 빠질 때 처리 | B15, B9(재현 안 됨), B12 |
| F20 | `workflow-usecase-plan.md:149`, `usecase-runner.md:122` | 기존 usecase 문서를 찾은 뒤 미커밋 변경 확인, runner 결과 형식에 `옮김` 추가 | B13, B14 미확인 |
| F21 | `workflow-plan-review.md:121`, `skills/codex-review/run.sh:54-57` | bash 없음과 codex 없음을 구분해 보고, `timeout`이 없으면 다른 방법으로 시간 제한 | A6, A7 미확인 |
| F22 | `workflow-do.md:214-219`, `:79-84`, `workflow-plan-review.md:89-94`, `:103` | `끝에 한꺼번에`일 때 `지금 커밋` 선택지 처리, 형식 올리기 거절을 기억, review 브랜치 후보에 계획서의 작업 브랜치 포함 | A8, A9, A10 미확인 |
| F23 | `workflow-plan.md:173`, `:176`, `:381`, `:386` | 예시 수정: `파일:` 줄에 전체 경로, `(확인: 명령 …)` 예시를 규칙에 맞게, 결정 `단계` 목록에 `review · Codex` 추가 | A11, A14, A15 |
| F24 | `workflow-plan-review.md` 완료 보고 | 비대화형으로 리뷰 결과를 기록하지 못하고 멈췄을 때 마지막 줄 규칙 | E7 |
