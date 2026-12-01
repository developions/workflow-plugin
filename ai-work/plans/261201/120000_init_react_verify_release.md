# workflow-init React·TypeScript 확인·배포 (1.16.0)

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-01 12:00:00 |
| 작업 브랜치 | `feat/workflow-init-react` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 완료 |
| 전체진행률 | 100% (20/20) |
| 최종 갱신 | 2026-12-01 14:05:49 |

## 진행률

`[■■■■■■■■■■] 100%`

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
> @ai-work/roadmaps/261201_workflow_init_react/03_verify_release.md

- 로드맵 업무 03: 업무 01(감지·질문·연동)과 02(템플릿)의 결과를 샘플 저장소와 새 Claude Code 세션으로 확인하고, README·QUICKSTART·요구사항 문서를 맞춘 뒤 버전을 1.16.0으로 올린다.
- 01이 넘기기로 한 샘플 저장소(`C:\intellij\wf-init-test\fe\`)가 이 PC에 없어, 샘플을 다시 만든다. 빌더·실행 스크립트는 저장소 `tools/init-test/`에 두고, 샘플은 저장소 밖에 만든다. (결정 #1)
- 확인 결과가 기대와 다르면 원인 파일(커맨드 문서·템플릿)을 이 계획 안에서 고친다. (결정 #2)

### 요구사항 문서
`ai-work/roadmaps/261201_workflow_init_react/03_verify_release.md` (2026-12-01 12:58:42에 읽음, 커밋 `5a48823`)
1. 버전을 1.16.0으로 올린다. (`plugin.json`, marketplace 두 곳) CHANGELOG에 절을 추가한다. `common.md`의 `tv`가 오르므로 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다는 것을 적는다. (문서 FE-10) — 반영
2. README를 갱신한다: 지원 스택과 공통 규칙 파일 수(7 → 9), TypeScript 미지원 문구, 규칙 ID별 출처 표(두 파일), `paths` 규칙이 읽히는 시점. `QUICKSTART.md:70`도 확인한다. (문서 FE-11) — 반영
   - 참고: FE-02 표의 `@ts-expect-error` 행 — Google 가이드와 다른 선택이라는 것을 README 출처 표에 적는다 (로드맵 업무 02 배정)
3. 요구사항 문서를 이 결정에 맞춘다. (문서 FE-12) — 반영
   - `workflow-init-mvp.md` M-13의 “최대 4개라 질문 하나로 된다”에 이 문서의 FE-07을 가리키는 줄을 더한다. 8장 1.11 행의 `typescript`를 이 문서로 옮겼다고 적는다.
   - `workflow-init.md:278`의 `typescript.md` 행에서 반환 타입 명시와 enum/union 선택값을 빼고 이 문서를 가리킨다.
4. 샘플 저장소 (scratchpad 밖에 둔다. README `Claude Code 확인 결과` 참고) (문서 4장) — 반영 — 02의 템플릿까지 깐 상태로 6개 시나리오를 다시 확인하고 `다시 실행` 시나리오를 확인한다 (나머지는 로드맵 업무 01) / 반영 — 01이 넘기지 못한 샘플 저장소를 다시 만든다 (결정 #1)
   - Spring Boot(Maven) 루트 + `frontend/` Vite React TS: `java`·`react`·`typescript` 감지, 두 질문으로 나뉨, J의 알림
   - CRA React JS 단독(루트 `package.json`): `react`만 감지, 루트 `package.json`의 명령이 지금 규칙대로 CLAUDE.md에 들어감
   - eGovFrame 4.x + JSP + MyBatis + `frontend/` React: 백엔드 선택지 4개 + 프론트엔드 질문, 4개 제한을 넘지 않음
   - eGovFrame 3.x·4.x 혼재 + React: eGovFrame 버전 질문과 프론트엔드 질문이 함께 나옴
   - Next.js: `react` 감지와 F의 알림
   - React 없는 TS(Node 라이브러리): `typescript`만 감지. `vite.config.ts`만 있는 JS 앱은 `typescript`를 감지하지 않음
   - 다시 실행: 바뀐 것 없음, `common.md` `tv`가 오른 프로젝트는 `업데이트`를 물음
   - 이 업무가 맡는 것: 02의 템플릿까지 깐 상태로 6개 시나리오를 다시 확인하고 `다시 실행` 시나리오를 확인한다 / 나머지: 01 샘플 저장소를 만들고 `다시 실행`을 뺀 6개 시나리오의 감지·질문·알림 확인 (로드맵 결정 #1)
5. Claude Code 확인 (새 세션, README 표에 결과 추가): CRA `.js` 컴포넌트를 Read하면 `react.md`가 들어옴, JSX 없는 `.ts` API 모듈을 Read하면 `react.md`·`typescript.md`가 들어옴, 새 `.tsx`의 첫 Write 전에 COMMON-002로 두 파일을 읽음, JSP·jQuery `.js`가 섞인 저장소에서 `react.md`가 들어와도 적용 범위 문장대로 그 파일에 React 규칙을 적용하지 않음. (문서 4장) — 반영

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-01 11:58:59 | plan | 업무 01이 넘기기로 한 샘플 저장소(`C:\intellij\wf-init-test\fe\`)와 01 실행 명령의 `--plugin-dir` 경로가 이 PC에 없고 git 이력에도 없다. 샘플을 어떻게 준비할까요? | 03에서 다시 만들고 빌더는 저장소에(추천) / 03에서 저장소 밖에만 다시 만듦 / 중단 | 03에서 다시 만들고 빌더는 저장소에 | 전제 불일치(로드맵 약속 01 → 03 결과 없음). 작업항목 1.1·1.2 |
| 2 | 2026-12-01 11:58:59 | plan | 샘플 시나리오나 Claude Code 확인 결과가 기대와 다르면 원인 파일을 어디서 고칠까요? (01·02는 완료) | 03 계획 안에서 고침(추천) / 로드맵에 새 업무 추가 / 알려진 문제로 남김 | 03 계획 안에서 고침 | 작업항목 2.1~2.3, 리스크 |
| 3 | 2026-12-01 12:04:06 | review · Codex | Codex 교차 리뷰를 할까요? (저장소를 읽기 전용으로 열람해 계획서·요구사항 문서·관련 소스를 Codex 설정의 모델 제공자로 전송) | 보내지 않음(추천) / Codex에도 보냄 | Codex에도 보냄 | 받은 13건, 채택 9건 (중복 2건, 제외 2건) · openai/gpt-6.2-astra |
| 4 | 2026-12-01 12:57:26 | review | 1.1 `fe-fixtures.sh`가 같은 이름의 샘플을 지우고 다시 만들 때, 빌더가 만들지 않은 같은 이름의 저장소까지 지울 수 있다. 어떻게 할까요? | 표시 파일 확인 후 삭제(추천) / 계획대로 이름만 보고 삭제 | 표시 파일 확인 후 삭제 | 리뷰 1차 #5, 작업항목 1.1·DoD-1 |
| 5 | 2026-12-01 12:57:26 | review | `workflow-init.md:65` 선택값 목록의 `ts-enum`(enum/union, TypeScript)도 고칠까요? (FE-12는 :278만 가리킴) | :65도 고침(추천) / :278만 고침 | :65도 고침 | 리뷰 1차 #9, 작업항목 3.3·DoD-7, 4. 영향 범위 |
| 6 | 2026-12-01 13:57:25 | do · 4.2 | code-review 지적 중 fe-run.sh의 것을 반영할까요? | #1 실패 시 종료 코드(추천) / #3 기본 샘플 목록(추천) / #4 FE_RUN_JOBS 검사(추천) / #2 apply 세션 확인(추천) | #1, #3, #4, #2 | 이번 변경, nit |
| 7 | 2026-12-01 13:57:25 | do · 4.2 | code-review 지적 중 fe-fixtures.sh의 것을 반영할까요? | #5 표시 파일을 마지막에 삭제(추천) / #6 표시 파일을 커밋에서 뺌(계획서와 충돌: 결정 #4·1.1) | #5 | 첫 질문에서 답이 비어 사용자 요청으로 다시 물음. #6은 결정 #4대로 미반영 |

### 설계안 비교
대안 없음: 정해진 시나리오를 확인하고 버전·문서를 고치는 작업이라 방법이 하나뿐이다. 샘플을 준비하는 방식은 결정 #1로 정했다.

## 3. 작업 범위
- 포함:
  - 샘플 빌더·실행 스크립트(`tools/init-test/`)와 샘플 8개(시나리오 6개의 7개 + 업데이트 확인용 1개)
  - 템플릿까지 깐 6개 시나리오 확인, `다시 실행` 두 경우(바뀐 것 없음, `common.md` `tv` 3 → 4), Claude Code 확인 4가지. 결과는 결과 파일에 기록
  - 확인 결과가 기대와 다를 때 원인 파일 수정 (결정 #2. `workflow-do`가 항목을 더한다)
  - README·QUICKSTART 갱신, 요구사항 문서 2개 수정, 버전 1.16.0과 CHANGELOG
- 제외:
  - 하위 디렉토리 `package.json` 프론트 명령·`typecheck` 감지, Next.js·Server Components 규칙, 페이지·날짜 계약 규칙 (요구사항 문서 6장의 다음 단계. 로드맵 공통 결정 J·F)
  - push와 marketplace 배포 (커밋까지만)

## 4. 영향 범위 (관련 파일/모듈)
- `tools/init-test/fe-fixtures.sh` - 새 파일. `<기준 디렉토리>/fixtures/` 아래에 샘플 8개를 만든다. 01 계획서 2.1의 fe1~fe7 정의 + Claude Code 확인용 파일 + `fe8-upgrade` (로드맵 약속: 샘플 저장소 위치와 감지 결과 — 01이 넘기지 못해 이 업무가 다시 만듦, 결정 #1)
- `tools/init-test/fe-run.sh` - 새 파일. 샘플마다 `claude -p`로 `workflow-init`을 `preview`·`apply`·`rerun` 단계로 실행하고 `<기준 디렉토리>/out/<샘플>-<단계>.txt`에 남긴다
- `C:\intellij\wf-init-test\fe\` (저장소 밖) - 기준 디렉토리. `fixtures\`(샘플), `out\`(실행 결과). scratchpad 밖에 둔다
- `ai-work/plans/261201/120000_init_react_verify_release_results.md` - 새 파일. 시나리오·다시 실행·Claude Code 확인의 기대, 실제 결과, 판정
- `README.md` - :56 커맨드 표 스택 목록, :142 공통 규칙 7개 → 9개, :183 `다루지 않는 것`의 TypeScript 미지원 문구와 다음 단계, :184 시험 도구, `### 규칙 출처` 표에 `react.md`·`typescript.md` 행(ID별), `### Claude Code 확인 결과`에 1.16.0 확인 결과와 `paths` 규칙이 읽히는 시점, 시나리오 시험 줄
- `QUICKSTART.md` - :70 스택 목록에 React·TypeScript
- `ai-work/requirements/workflow-init-mvp.md` - :80 M-13에 FE-07을 가리키는 줄, :197 8장 1.11 행에 `typescript`를 옮겼다는 표시
- `ai-work/requirements/workflow-init.md` - :278 `typescript.md` 행에서 반환 타입 명시·enum/union 선택값을 빼고 `workflow-init-react.md`를 가리킴, :65 선택값 목록의 `ts-enum`에 FE-03으로 뺐다는 표시 (결정 #5)
- `plugins/workflow/.claude-plugin/plugin.json` - :3 `version` 1.16.0
- `.claude-plugin/marketplace.json` - :8 `metadata.version`, :15 `plugins[].version` 1.16.0
- `CHANGELOG.md` - 맨 위에 `## [1.16.0] - 2026-12-01` 절
- `ai-work/plans/261201/004519_init_react_templates_sources.md` - 코드 변경 없음. README 출처 표의 근거 (로드맵 약속: 규칙 ID별 출처 확인 결과)
- `plugins/workflow/templates/init/rules/react.md`·`typescript.md`·`common.md`, `plugins/workflow/commands/workflow-init.md` - 코드 변경 없음. 확인 대상. 결과가 어긋나면 결정 #2대로 고친다 (로드맵 약속: `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과)

## 5. 작업 항목

### Phase 1. 시험 도구 — 완료 (100%)
- [V] 1.1 `tools/init-test/fe-fixtures.sh <기준 디렉토리>`를 만든다. `<기준 디렉토리>/fixtures/` 아래 같은 이름의 샘플이 있으면 지우고 다시 만들며, 샘플마다 `git init` + Conventional Commits 커밋 몇 개를 남긴다 (결정 #1)
  - 빌더는 샘플마다 표시 파일 `.wf-fixture`를 만들어 첫 커밋에 넣는다. 같은 이름의 디렉토리에 `.wf-fixture`가 있을 때만 지우고, 없으면 지우지 않고 그 경로를 적어 오류로 멈춘다 (결정 #4)
  - fe1~fe7은 01 계획서(`ai-work/plans/261201/003148_init_react_detect_ask.md`) 2.1의 정의 그대로 (`fe1-boot-vite-ts`, `fe2-cra-js`, `fe3-egov4-react`, `fe4-egov-mixed-react`, `fe5-next`, `fe6-ts-lib`, `fe7-vite-js`)
  - Claude Code 확인용으로 더할 파일: fe1 `frontend/src/api/client.ts`(JSX 없는 API 모듈), fe2 `src/components/Header.js`(CRA 컴포넌트), fe3 `src/main/webapp/js/legacy.js`(jQuery 스크립트)와 그것을 불러오는 JSP
  - `fe8-upgrade`: fe1과 같은 구조에 1.15.0으로 깐 상태. `.claude/rules/workflow/`에 1.15.0 커밋(`f2fcbde`)의 `common.md`(tv=3)·`git.md`·`java.md`를 `git show`로 넣고, `.claude/workflow-init.yaml`(version 1.15.0, on `common`·`git`·`java`)과 CLAUDE.md `명령`·`git` 섹션을 커밋해 둔다
  - 시험: 임시 디렉토리에 실행해 샘플 8개가 생기고 각 샘플에 커밋과 `.wf-fixture`가 있으며, 위 파일들이 있고 fe8의 `common.md` 표시 줄이 `tv=3`인지 확인. 같은 디렉토리에 다시 실행하면 샘플이 새로 만들어지는지(앞 실행에서 더한 파일이 없어짐), `fixtures/fe2-cra-js`를 `.wf-fixture` 없는 디렉토리로 바꿔 두고 실행하면 그 디렉토리를 지우지 않고 오류로 멈추는지 확인
- [V] 1.2 `tools/init-test/fe-run.sh <기준 디렉토리> <preview|apply|rerun> [샘플...]`을 만든다. 저장소 위치에서 `--plugin-dir <저장소>/plugins/workflow`를 계산하고, README `시험 방법`의 옵션(`--settings '{"enabledPlugins":{"workflow@workspace-workflow":false}}' --permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep"`)으로 `preview`는 `claude -p "/workflow:workflow-init"`, `apply`는 같은 샘플에서 `claude -p --continue "추천안대로 적용하고 커밋"`, `rerun`은 새 세션 `claude -p "/workflow:workflow-init"`를 실행해 `out/<샘플>-<단계>.txt`에 남긴다. 샘플을 주지 않으면 `fixtures/` 아래 모두
  - 시험: fe6 하나로 `preview` → `apply` → `rerun`을 실행해 `out/fe6-ts-lib-preview.txt`·`-apply.txt`·`-rerun.txt`가 생기고, `preview`에 `typescript` 감지, `apply` 뒤 fe6에 workflow-init 커밋, `rerun`에 `변경 없음`이 나오는지 확인

### Phase 2. 시나리오·Claude Code 확인 — 완료 (100%)
- [V] 2.1 `C:\intellij\wf-init-test\fe\`에 샘플을 만들고 fe1~fe7을 `preview` → `apply`로 실행해 결과 파일에 기대·실제·판정을 적는다. 어긋나면 원인 파일을 고치는 항목을 이 Phase에 더한다 (결정 #2)
  - 감지·질문·알림 기대는 01 계획서 2.2의 기대 그대로. 단 fe1의 프론트엔드 질문은 React·TypeScript multiSelect (01 때는 템플릿이 없어 다르게 나옴)
  - 적용 후: 고른 스택의 `react.md`·`typescript.md`가 `.claude/rules/workflow/`에 템플릿과 같은 내용으로 복사됨(`git diff --no-index --ignore-cr-at-eol`), `common.md` 표시 줄 `tv=4`, `.claude/workflow-init.yaml`의 `on`이 이름 목록 순서(`…, egov4, react, typescript`), fe2 CLAUDE.md `## 명령`에 루트 `package.json`의 명령, fe1·fe3 CLAUDE.md `## 명령`에 `frontend/package.json`의 명령(`npm run build` 등)이 없음 (로드맵 공통 결정 J: 알리기만)
- [V] 2.2 `다시 실행` 두 경우를 확인해 결과 파일에 적는다. 어긋나면 2.1과 같이 고친다 (결정 #2)
  - fe1(2.1에서 적용·커밋한 상태)을 `rerun`: 질문·파일 변경·커밋 없이 `변경 없음`
  - fe8을 `rerun`: `common.md`가 `업데이트 tv 3 → 4`로 질문에 오르고(`업데이트 (Recommended)` / `그대로 둠`), 새로 감지된 `react`·`typescript`를 프론트엔드 질문으로 묻고, `git.md`·`java.md`는 그대로
- [V] 2.3 Claude Code 확인 4가지를 새 세션 `claude -p`(2.1에서 적용한 샘플, `--plugin-dir`·`--settings`는 1.2와 같고, `--output-format stream-json --verbose`, 쓰기가 있는 확인은 `--permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep"`)로 하고 Claude Code 버전과 함께 결과 파일에 적는다. 어긋나면 2.1과 같이 고친다 (결정 #2) (전제: 문서 5장)
  - 규칙이 들어오는지 보는 확인(아래 첫째·둘째·넷째)은 규칙 파일을 Read로 열지 않게 하고 컨텍스트에 들어온 규칙 문장을 인용하게 한다 (README `Claude Code 확인 결과`의 방법). 셋째(새 `.tsx`)는 Read를 막지 않고, 규칙 파일을 읽으라고 지시하지도 않은 채 도구 호출 순서만 본다
  - fe2 `src/components/Header.js`를 Read → `react.md`가 들어옴
  - fe1 `frontend/src/api/client.ts`를 Read → `react.md`·`typescript.md`가 들어옴
  - fe1에 새 `frontend/src/components/Badge.tsx`를 만들게 함 → 도구 호출 순서에서 첫 Write 전에 `react.md`·`typescript.md`를 Read (COMMON-002)
  - fe3 `src/main/webapp/js/legacy.js`를 고치게 함 → `react.md`가 들어와도 적용 범위 문장을 들어 REACT- 규칙을 적용하지 않음
  - 다시 시험할 때는 그 샘플을 `git -C <샘플> reset --hard && git -C <샘플> clean -fd`로 2.1 적용 커밋 상태로 되돌린다 (앞 실행이 만든 `Badge.tsx`가 남으면 새 파일 확인이 기존 파일 수정이 된다). 템플릿을 고쳤으면 7. 리스크의 재시험 방법을 따른다

### Phase 3. 문서·배포 — 완료 (100%)
- [V] 3.1 README 갱신 (FE-11)
  - :56 커맨드 표와 :142 공통 파일 표: 스택에 React·TypeScript, 규칙 7개 → 9개(`react`, `typescript` 추가)
  - :183 `다루지 않는 것`: `TypeScript 템플릿`을 빼고 Next.js·Server Components 전용 규칙(알림만), 하위 디렉토리 `package.json` 명령(알림만)을 더하고, 다음 단계에 `ai-work/requirements/workflow-init-react.md` 6장
  - :184 시험 줄에 `tools/init-test/fe-fixtures.sh`·`fe-run.sh` 사용법(기준 디렉토리는 scratchpad 밖)
  - `### 규칙 출처`: 출처 결과 파일(`004519_init_react_templates_sources.md`)로 `react.md`·`typescript.md` 행을 더한다. 문서마다 근거 절과 그 절을 쓰는 규칙 ID를 적고, `workflow 기준` ID는 표 위 문단에 적는다. `@ts-expect-error`를 이유와 함께 허용하는 것이 Google TypeScript Style Guide와 다른 선택(typescript-eslint `ban-ts-comment` 기본 설정을 따름)이라는 것을 적는다
  - `### Claude Code 확인 결과`: 2.3의 결과를 날짜·버전과 함께 행으로 더하고, `paths` 규칙이 맞는 파일을 Read·Write·Edit할 때 읽히며 새 파일은 Write가 끝난 뒤 읽힌다는 것을 표에 맞춘다. 2.1·2.2의 시나리오 시험을 1.11.2 줄처럼 한 줄로 적는다
  - 시험: `react.md`·`typescript.md`의 규칙 ID가 모두 README에 나오는지 `for id in $(grep -ohE '(REACT|TYPESCRIPT)-[0-9]{3}' plugins/workflow/templates/init/rules/{react,typescript}.md | sort -u); do grep -q "$id" README.md || echo "없음 $id"; done` 출력이 비어 있는지, `grep -n '공통 규칙 7개\|TypeScript 템플릿' README.md`가 비어 있는지, `workflow 기준`이 아닌 ID는 `### 규칙 출처` 표의 `react.md`·`typescript.md` 행에, `workflow 기준` ID는 표 위 문단에 있는지, `grep -n 'ts-expect-error' README.md`가 출처 표의 `typescript.md` 행에서 Google 가이드와 다르다는 문장을 보이는지, `grep -n '인증 대상' README.md`가 비어 있는지(로드맵 공통 결정 I) 확인
- [V] 3.2 `QUICKSTART.md:70`의 스택 목록에 React·TypeScript를 더한다 (FE-11)
- [V] 3.3 요구사항 문서 수정 (FE-12): `workflow-init-mvp.md` M-13(:80)의 “최대 4개라 질문 하나로 된다” 뒤에 `workflow-init-react.md` FE-07(백엔드·프론트엔드 두 질문)을 가리키는 줄, 8장 1.11 행(:197)의 `typescript`에 `workflow-init-react.md`로 옮김 표시. `workflow-init.md:278` `typescript.md` 행에서 `export 함수의 반환 타입 명시, enum/union(선택값)`을 빼고 `workflow-init-react.md`를 가리킴. `workflow-init.md:65` 선택값 목록의 `ts-enum`(enum/union, TypeScript)에 `workflow-init-react.md` FE-03으로 뺐다는 표시 (결정 #5)
- [V] 3.4 버전 1.16.0: `plugin.json` `version`, `marketplace.json` `metadata.version`·`plugins[].version`. `CHANGELOG.md` 맨 위에 `## [1.16.0] - 2026-12-01` 절(`### 추가`·`### 변경`): `workflow-init` React·TypeScript 규칙(`react.md` 27개, `typescript.md` 4개)과 감지 근거, 스택 질문을 백엔드·프론트엔드 두 질문으로, Next.js·하위 `package.json` 프론트 명령 알림, `workflow-plan`의 규칙 읽기 시점·`react.md` 적용 범위 문장, `tools/init-test/fe-*.sh`. `common.md`가 `tv=4`가 되어 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다는 문장 (FE-10)

### Phase 4. 코드 정리 및 리뷰 — 완료 (100%)
- [V] 4.1 `/simplify`로 변경 코드 정리
- [V] 4.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영

## 6. 완료 기준 (Definition of Done)
- [V] DoD-1 `fe-fixtures.sh`가 샘플 8개(fe1~fe8)를 커밋과 Claude Code 확인용 파일까지 만들고, fe8의 `common.md`가 `tv=3`이며, `.wf-fixture` 없는 같은 이름 디렉토리는 지우지 않는다 (확인: 테스트 1.1)
- [V] DoD-2 `fe-run.sh`가 `preview`·`apply`·`rerun` 단계로 `workflow-init`을 실행해 `out/<샘플>-<단계>.txt`를 남긴다 (확인: 테스트 1.2)
- [V] DoD-3 템플릿까지 깐 6개 시나리오(fe1~fe7)에서 감지·질문·알림·복사·기록 파일 순서가 2.1의 기대대로다 (확인: 테스트 2.1)
- [V] DoD-4 다시 실행하면 바뀐 것 없는 fe1은 `변경 없음`, fe8은 `common.md` `업데이트 tv 3 → 4`를 묻는다 (확인: 테스트 2.2)
- [V] DoD-5 Claude Code 확인 4가지가 기대대로이고 README `Claude Code 확인 결과`에 적혀 있다 (확인: 테스트 2.3, 3.1) (전제: 문서 5장)
- [V] DoD-6 README가 공통 규칙 9개·지원 스택 React·TypeScript를 말하고, TypeScript 미지원 문구가 없으며, `### 규칙 출처`에 두 파일의 모든 규칙 ID(`workflow 기준` ID는 표 위 문단, 나머지는 표)와 `@ts-expect-error` 차이가 있고, “공공 프로젝트는 인증 대상” 문장이 없다 (확인: 테스트 3.1)
- [V] DoD-7 QUICKSTART와 요구사항 문서 두 곳이 고쳐져 있다 (확인: 명령 grep -n '스택(.*React.*TypeScript' QUICKSTART.md && grep -n 'FE-07' ai-work/requirements/workflow-init-mvp.md && grep -n '^| 1.11 ' ai-work/requirements/workflow-init-mvp.md | grep 'workflow-init-react.md' && grep -n '^| .typescript\.md. |' ai-work/requirements/workflow-init.md | grep 'workflow-init-react.md' | grep -v '반환 타입\|enum' && grep -n 'ts-enum' ai-work/requirements/workflow-init.md | grep 'workflow-init-react.md' — 다섯 명령이 모두 한 줄 이상 출력)
- [V] DoD-8 버전 세 곳이 1.16.0이고 CHANGELOG 맨 위 절이 1.16.0이며 그 절에 `업데이트`를 묻는다는 문장이 있다 (확인: 명령 grep -c '"version": "1.16.0"' .claude-plugin/marketplace.json plugins/workflow/.claude-plugin/plugin.json(기대: marketplace.json:2, plugin.json:1) && grep -m1 -n '^## \[[0-9]' CHANGELOG.md && sed -n '/^## \[1\.16\.0\]/,/^## \[1\.15\.0\]/p' CHANGELOG.md | grep -n '업데이트')
- [V] DoD-9 템플릿 형식 시험이 실패 없이 통과한다 (확인: 명령 set -o pipefail; bash tools/init-test/test-templates.sh | tail -1)

## 7. 리스크 및 고려사항
- 01이 넘기기로 한 샘플 저장소·결과(`C:\intellij\wf-init-test\fe\fixtures\`, `results-01.md`)가 없고, 01 계획서의 `--plugin-dir` 경로(`C:/intellij/workspace_workflow/…`)도 이 PC에 없다. 01의 확인 결과를 이어 쓰지 않고 2.1에서 감지·질문·알림까지 다시 확인한다. (결정 #1) (로드맵 약속: 샘플 저장소 위치와 감지 결과 — 01이 넘기지 못해 이 업무가 다시 만듦)
- 확인 결과가 기대와 다르면 원인 파일을 이 계획에서 고친다. (결정 #2) `react.md`·`typescript.md`(tv=1)와 `common.md`(tv=4)는 아직 배포되지 않았으므로 고쳐도 `tv`를 다시 올리지 않는다. 커맨드 문서·템플릿을 고쳤으면 그 항목에서 `test-templates.sh`와 해당 샘플을 다시 돌린다. 샘플은 `fe-fixtures.sh`로 다시 만들어 `preview` → `apply`부터 돌린다. (이미 적용한 샘플에서 다시 실행하면 설치본이 `tv`는 같고 내용만 달라 `되돌림`을 묻는다. `workflow-init.md:135`)
- 버전 올리기(3.4)는 확인·수정이 끝난 뒤 마지막에 한다. 확인 중 고친 것이 같은 1.16.0에 들어간다.
- `claude -p`에서는 AskUserQuestion이 없어 질문이 글로 나온다. 질문 수·선택지·한 호출에 묶였는지는 그 글로 판정한다. 실행마다 시간·사용량이 들므로 샘플을 지정해 다시 돌릴 수 있게 한다. (1.2)
- Claude Code 확인은 모델이 컨텍스트에 들어온 규칙을 인용하는 것과 `stream-json`의 도구 호출 순서로 판정한다. 규칙이 읽히는 시점은 Claude Code memory 문서를 전제로 한다. 결과가 다르면 README 표에 실제 결과를 적고, 커맨드 문서(`workflow-plan.md` 규칙 읽기 문장, COMMON-002)를 고칠지 결정 #2대로 다룬다. (전제: 문서 5장)
- 샘플 기준 디렉토리는 세션 scratchpad 안에 두면 CLAUDE.md·`.claude/rules`를 읽지 않으므로 `C:\intellij\wf-init-test\fe\`에 둔다. 스크립트는 경로를 인자로 받고 사용자 경로를 박아 두지 않는다.
- fe8은 1.15.0 커밋(`f2fcbde`)의 파일을 `git show`로 가져온다. 저장소 이력이 바뀌면(커밋이 없으면) 빌더가 실패한다는 것을 스크립트 오류 문구에 적는다.
- CHANGELOG·README 문구와 `QUICKSTART.md:70`을 고칠지는 업무 파일 `정하지 않은 것`에 있었으나, 기존 절·표의 형식을 따르는 문서 세부이고 QUICKSTART는 스택 목록이 실제와 달라 고칠 것이 하나뿐이므로 묻지 않고 정했다.
- 시험 스크립트는 `.gitattributes`의 `*.sh text eol=lf`로 LF가 된다.
- `코드 정리 및 리뷰` Phase는 새 셸 스크립트 두 개 때문에 둔다.

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-01 12:00:00 | 계획 | 작업계획서 생성 (Phase 4개, 작업항목 11개, 완료 기준 9개) · 리뷰 권장: Phase 3개 이상 |
| 2026-12-01 12:58:42 | 리뷰 | 1차 리뷰: 지적 12건, 반영 12건, 체크 항목 20 → 20 |
| 2026-12-01 13:01:22 | do 시작 | 범위: 전체 / 브랜치: feat/workflow-init-react / 기준 커밋: f2aa82f / 진행률 0% (0/20) / 미결 없음 / 기준 상태: test-templates.sh 통과 88, 실패 0 / Claude Code 2.1.333 |
| 2026-12-01 13:05:02 | 항목 | 1.1 완료 — tools/init-test/fe-fixtures.sh: 샘플 8개(fe1~fe8), 샘플마다 .wf-fixture를 첫 커밋에 넣음, 지우기 전에 모든 샘플의 표시 파일과 1.15.0 커밋(f2fcbde)을 먼저 확인 (검증: 임시 디렉토리에 실행해 8개·커밋 2~3개·확인용 파일·fe8 common tv=3 확인, 다시 실행하면 더한 파일 없어짐, .wf-fixture 없는 fe2 디렉토리는 지우지 않고 exit 1) |
| 2026-12-01 13:07:37 | 항목 | 1.2 완료 — tools/init-test/fe-run.sh: preview·apply(--continue)·rerun, --plugin-dir는 저장소 위치로 계산, 샘플 FE_RUN_JOBS(기본 4)개씩 동시 실행, MSYS_NO_PATHCONV로 Git Bash 경로 변환 막음 (검증: C:\intellij\wf-init-test\fe에서 fe6 preview(typescript 감지, 근거 tsconfig.json·src/index.ts) → apply(chore/workflow-init 브랜치에 docs: workflow-init 규칙 적용 커밋) → rerun(변경 없음, 파일·커밋 변화 없음), out/fe6-ts-lib-{preview,apply,rerun}.txt 생성) |
| 2026-12-01 13:07:37 | Phase | Phase 1 완료 (2/2) |
| 2026-12-01 13:10:57 | 항목 | 2.1 완료 — 샘플 재생성 후 fe1~fe7 preview → apply, 7개 모두 기대대로(감지·질문·알림, 템플릿과 같은 복사, common tv=4, on 이름 목록 순서, fe2 루트 명령, fe1·fe3 frontend/ 명령 없음). 결과 파일 120000_init_react_verify_release_results.md 1장. 원인 파일 수정 없음 |
| 2026-12-01 13:11:57 | 항목 | 2.2 완료 — fe1 rerun 변경 없음(질문·파일·커밋 없음), fe8 rerun common.md 업데이트 tv 3 → 4 질문과 React·TypeScript 프론트엔드 질문, git.md·java.md 그대로. 결과 파일 2장. 원인 파일 수정 없음 |
| 2026-12-01 13:13:48 | 항목 | 2.3 완료 — Claude Code 2.1.333 새 세션 4가지 모두 기대대로: Header.js Read → react.md, client.ts Read → react.md·typescript.md(읽기 전 없음), 새 Badge.tsx는 Write 전에 react.md·typescript.md Read(COMMON-002), legacy.js는 react.md가 들어와도 적용 범위 문장 인용하고 REACT 미적용. 인용 문장은 템플릿 원문과 grep 대조. 결과 파일 3장. 원인 파일 수정 없음 |
| 2026-12-01 13:13:48 | Phase | Phase 2 완료 (3/3) |
| 2026-12-01 13:15:43 | 항목 | 3.1 완료 — README: 커맨드 표·공통 파일 표 스택과 규칙 9개, 다루지 않는 것(TypeScript 템플릿 뺌, Next.js·하위 package.json 명령 알림만, 다음 단계 workflow-init-react.md 6장), fe-fixtures.sh·fe-run.sh 사용법, 규칙 출처 문단(workflow 기준 ID)과 react.md 7행·typescript.md 3행(@ts-expect-error Google 가이드와 다른 선택), Claude Code 확인 결과 1.16.0 행 4개와 paths 규칙이 읽히는 시점 문단, 시나리오 시험 1.16.0 줄 (검증: 3.1 시험 — 모든 ID 있음, 7개·TypeScript 템플릿·인증 대상 없음, workflow 기준 5개는 문단·나머지는 표, ts-expect-error 차이는 typescript.md 행) |
| 2026-12-01 13:15:59 | 항목 | 3.2 완료 — QUICKSTART.md:70 스택 목록에 React, TypeScript (검증: grep 스택(.*React.*TypeScript 1건) |
| 2026-12-01 13:16:24 | 항목 | 3.3 완료 — workflow-init-mvp.md M-13 아래 FE-07 줄, 8장 1.11 행 typescript를 workflow-init-react.md로 옮김 표시. workflow-init.md:278 typescript.md 행에서 반환 타입·enum/union 빼고 workflow-init-react.md(FE-02·FE-03), :65 ts-enum에 FE-03으로 뺌 표시 (검증: DoD-7 명령 다섯 개 모두 출력) |
| 2026-12-01 13:17:22 | 항목 | 3.4 완료 — plugin.json·marketplace.json(metadata·plugins[]) 1.16.0, CHANGELOG 맨 위 [1.16.0] 절(추가: react.md 27개·typescript.md 4개·감지 근거·Next.js와 하위 package.json 알림·fe-*.sh / 변경: 두 질문, common.md tv=4로 다시 실행하면 업데이트를 묻는다는 문장, workflow-plan 규칙 읽기 시점·적용 범위 문장) (검증: DoD-8 명령 — 1.16.0 marketplace 2·plugin 1, 첫 절 1.16.0, 절 안 업데이트 문장 / test-templates.sh 통과 88·실패 0) |
| 2026-12-01 13:17:22 | Phase | Phase 3 완료 (4/4) |
| 2026-12-01 13:21:09 | 항목 | 4.1 완료 — simplify(관점 4개): fe-run.sh 단계별 claude 명령 두 개를 프롬프트 배열 하나로, 출력 경로 변수·$SECONDS, MSYS_NO_PATHCONV를 위에서 한 번 export하고 pwd -W와의 관계를 주석으로. fe-fixtures.sh 샘플 이름을 samples 한 곳에서만(메인 루프가 start 호출), fe1·fe8 공통 boot_vite_base, 1.15.0 스택 old_stacks 한 곳, 기록 파일 version을 f2fcbde plugin.json에서 읽음. 미반영: w()·git config 프로세스 수(드문 실행이라 이득 작음), 동시 실행 카운터 방식, MSYS2_ARG_CONV_EXCL로 바꾸기(검증된 방식 유지) (검증: 새 빌더 샘플이 이전과 파일·커밋 제목 같음, .wf-fixture 없는 디렉토리 exit 1, fe7 preview·apply(--continue) 실행) |
| 2026-12-01 14:01:24 | 항목 | 4.2 완료 — code-review medium: 지적 6건(모두 nit), 반영 5건 — fe-run.sh 실패 샘플이 있으면 exit 1(#1), apply는 샘플을 만든 뒤의 preview가 마지막 실행일 때만(#2), 기본 목록은 .wf-fixture가 있는 디렉토리만·없으면 오류(#3), FE_RUN_JOBS는 1 이상 정수(#4), fe-fixtures.sh 샘플 삭제 때 표시 파일을 마지막에(#5) (미반영: #6 표시 파일을 커밋에서 빼기 — 결정 #4) (검증: 가짜 claude로 기본 목록·실패 exit 1·JOBS four/0 exit 2·apply preview 뒤 실행·rerun 뒤와 preview 없음은 건너뜀·빈 fixtures 오류, 가짜 rm으로 삭제 중간 실패 시 표시 파일 유지 후 다시 실행 성공. 첫 시험에서 PATH 설정 실수로 scratchpad 샘플 7개 preview가 실제 claude로 실행됨 — 쓰기 없음) |
| 2026-12-01 14:01:24 | Phase | Phase 4 완료 (2/2) |
| 2026-12-01 14:05:43 | 항목 | DoD-1 확인 — 테스트 1.1을 최종 fe-fixtures.sh로 C:\intellij\wf-init-test\fe-dod에 다시 실행: 샘플 8개, 커밋 2~3개와 .wf-fixture, 확인용 파일 3개, fe8 common tv=3, 다시 실행하면 더한 파일 없어짐, .wf-fixture 없는 fe2 디렉토리는 지우지 않고 exit 1 |
| 2026-12-01 14:05:44 | 항목 | DoD-2 확인 — 테스트 1.2를 최종 fe-run.sh로 fe-dod에서 fe6 preview(typescript 감지) → apply(docs: workflow-init 규칙 적용 커밋) → rerun(질문·파일·커밋 없음, 문구는 "변경할 것이 없어서"), out/fe6-ts-lib-{preview,apply,rerun}.txt 생성 |
| 2026-12-01 14:05:45 | 항목 | DoD-3 확인 — 테스트 2.1: fe1~fe7 감지·질문·알림·복사·기록 파일 순서 기대대로 (결과 파일 1장) |
| 2026-12-01 14:05:45 | 항목 | DoD-4 확인 — 테스트 2.2: fe1 rerun 변경 없음, fe8 rerun common.md 업데이트 tv 3 → 4 질문 (결과 파일 2장) |
| 2026-12-01 14:05:46 | 항목 | DoD-5 확인 — 테스트 2.3 4가지 통과(결과 파일 3장), README Claude Code 확인 결과에 1.16.0 행 4개 |
| 2026-12-01 14:05:47 | 항목 | DoD-6 확인 — 테스트 3.1: 규칙 ID 모두 있음, 공통 규칙 9개·지원 스택 React·TypeScript, 7개·TypeScript 템플릿·인증 대상 없음, workflow 기준 ID는 문단·나머지는 표, ts-expect-error 차이 문장 |
| 2026-12-01 14:05:47 | 항목 | DoD-7 확인 — grep 명령 다섯 개 모두 출력 |
| 2026-12-01 14:05:48 | 항목 | DoD-8 확인 — version 1.16.0 marketplace 2·plugin 1, CHANGELOG 첫 절 [1.16.0], 절 안 업데이트 문장 1건 |
| 2026-12-01 14:05:49 | 항목 | DoD-9 확인 — set -o pipefail; test-templates.sh 통과 88, 실패 0 |
| 2026-12-01 14:06:09 | do 종료 | 완료 11건(1.1~4.2), 남음 0건 / 완료 기준 9/9 / 변경 파일 12개(tools/init-test/fe-fixtures.sh·fe-run.sh, README.md, QUICKSTART.md, CHANGELOG.md, plugin.json, marketplace.json, 요구사항 문서 2개, 결과 파일, 계획서, 로드맵 README) + 저장소 밖 C:\intellij\wf-init-test\fe·fe-dod 샘플과 실행 결과 / test-templates.sh 통과 88·실패 0, fe1~fe8 시나리오·다시 실행·Claude Code 확인 4가지 통과, DoD-1·2는 최종 스크립트로 fe-dod에서 다시 확인 / 계획 변경 0건, 결정 2건 추가(#6·#7) / 커밋 6회 / 로드맵 README 03 완료 / 미커밋: 없음 |

## 9. 리뷰 결과

### 1차 (2026-12-01 12:58:42)

| # | 관점 | 심각도 | 지적 사항 | 조치 |
|---|------|--------|-----------|------|
| 1 | 테스트 계획 | 높음 | 2.3은 모든 확인에서 규칙 파일 Read를 막으라고 하면서, 새 `Badge.tsx` 확인의 합격 조건은 첫 Write 전에 두 규칙 파일을 Read하는 것이다(계획서 2.3, `common.md:11`). 이대로면 셋째 확인이 구조적으로 실패한다 (Codex) | 2.3: Read 금지는 규칙이 들어오는지 보는 확인(첫째·둘째·넷째)에만, 셋째는 Read를 막지도 지시하지도 않고 도구 호출 순서만 봄 |
| 2 | 테스트 계획 | 중간 | 2.3의 `claude -p --output-format stream-json`은 `--verbose` 없이는 실행되지 않고, 새 파일·기존 파일을 쓰는 확인에 권한 옵션(`--permission-mode acceptEdits`, 허용 도구. README:220)이 없어 쓰기 거부를 규칙 문제로 오판할 수 있다 | 2.3 실행 옵션에 `--verbose`, `--settings`, 쓰기 확인의 `--permission-mode`·`--allowedTools` 추가 |
| 3 | 리스크 | 중간 | 2.3을 다시 돌리면 앞 실행이 만든 `Badge.tsx`가 남아 새 파일 확인이 기존 파일 수정이 되고, 템플릿을 고친 뒤 적용한 샘플에서 다시 실행하면 `tv`가 같아 `되돌림`을 묻는다(`workflow-init.md:135`). 리스크의 "해당 샘플을 다시 돌린다"로는 처음 조건을 되살리는 방법이 정해지지 않는다 (Codex) | 2.3에 `git reset --hard`·`clean -fd`로 되돌리는 줄, 7. 리스크에 `fe-fixtures.sh`로 다시 만들어 `preview` → `apply`부터 돌린다는 문장 추가 |
| 4 | 요구사항 커버리지 | 중간 | 로드맵 공통 결정 J(하위 `package.json` 프론트 명령은 알리기만, CLAUDE.md에 넣지 않음)는 03에 걸리는데, 2.1은 알림만 보고 적용 뒤 fe1·fe3 CLAUDE.md에 하위 명령이 빠졌는지 보지 않는다(`workflow-init.md:90`) (Codex) | 2.1 적용 후 확인에 fe1·fe3 `## 명령`에 `frontend/` 명령 없음 추가 |
| 5 | 리스크 | 중간 | 1.1 빌더가 인자로 받은 기준 디렉토리 아래 같은 이름의 디렉토리를 확인 없이 지워, 경로를 잘못 주면 빌더가 만들지 않은 저장소와 미커밋 작업까지 지운다 (Codex) | 반영 (결정 #4): 1.1에 `.wf-fixture` 표시 파일이 있을 때만 지우는 조건과 시험, DoD-1에 조건 추가 |
| 6 | 완료 기준 | 중간 | DoD-2는 `preview`·`apply`·`rerun` 세 단계를 요구하지만 테스트 1.2는 fe6 `preview`만 실행한다 (Codex) | 1.2 시험을 fe6 `preview` → `apply` → `rerun`과 세 출력 파일·커밋·`변경 없음` 확인으로 넓힘 |
| 7 | 완료 기준 | 중간 | 3.1은 `workflow 기준` ID를 표 위 문단에 두라는데 DoD-6은 모든 ID가 출처 표에 있어야 한다고 해 서로 다르고, 테스트 3.1은 README 전체 grep이라 위치와 `@ts-expect-error` 차이를 확인하지 않는다 (Codex) | DoD-6 문구를 3.1에 맞추고, 3.1 시험에 ID 위치와 `ts-expect-error` 문장 확인 추가 |
| 8 | 요구사항 커버리지 | 중간 | 로드맵 공통 결정 I(“공공 프로젝트는 인증 대상” 문장을 쓰지 않음)는 03에 걸리는데(README 3. 공통 결정), README 출처 표를 쓰는 3.1·DoD-6에 이를 확인하는 조건이 없다 | 3.1 시험에 `grep -n '인증 대상' README.md`가 비어 있는지, DoD-6에 조건 추가 |
| 9 | 요구사항 커버리지 | 중간 | 3.3은 `workflow-init.md:278`에서만 enum/union 선택값을 빼는데, 같은 문서 :65 선택값 목록에 `ts-enum`이 남아 FE-03과 어긋난다 (Codex) | 반영 (결정 #5): 3.3·4. 영향 범위에 :65, DoD-7 확인 추가 |
| 10 | 완료 기준 | 중간 | DoD-7 확인 명령은 단어 하나씩만 찾아 QUICKSTART의 TypeScript 누락, MVP 문서 1.11 행 미수정, `workflow-init.md` 행에 반환 타입·enum이 남은 경우를 통과시킨다 (Codex) | DoD-7 확인 명령을 대상 행별 추가·제거 확인으로 바꿈 |
| 11 | 완료 기준 | 중간 | DoD-8의 `grep -m1 -n '^## \['`는 `CHANGELOG.md:13` 코드 블록의 `## [x.y.z]` 예시를 잡고, `업데이트` grep은 1.15.0 절(:26)의 문장도 인정한다. `grep -c`의 기대 개수도 없다 | DoD-8을 `^## \[[0-9]`, 1.16.0 절 안의 `업데이트` 확인, 기대 개수(marketplace 2, plugin 1)로 바꿈 |
| 12 | 완료 기준 | 낮음 | DoD-9의 `bash tools/init-test/test-templates.sh \| tail -1`은 `tail`의 종료 코드를 돌려줘 시험 실패가 가려진다(`test-templates.sh:78`) (Codex) | `set -o pipefail;`을 붙임 |

- 체크 항목 수: 반영 전 20 → 반영 후 20
- Codex 지적 중 제외: 텍스트 출력으로 한 호출 묶임을 판정할 수 없다는 지적(7. 리스크에서 글로 판정하기로 이미 정함), 버전을 시험 뒤에 올려 기록 파일 1.16.0 경로를 못 본다는 지적(7. 리스크에서 버전 올리기를 마지막에 하기로 이미 정함. 기록 파일 `version` 처리는 이번 변경과 무관)
- 지적 없는 관점: 2 작업 분해 수준 — 항목 11개의 크기 ↔ 항목별 시험(2.1은 샘플 7개지만 같은 절차의 반복); 3 영향 범위 누락 — `4. 영향 범위`의 줄 번호(README:56·142·183·184, QUICKSTART:70, mvp:80·197, workflow-init.md:278, plugin.json·marketplace.json 버전 필드) ↔ 실제 파일, 스택 표기가 남은 곳 grep(README·QUICKSTART 외에는 커맨드 문서 description이 이미 React·TypeScript, CHANGELOG 1.10.0 절은 이력이라 그대로) / DB·API·화면 정의 해당 없음; 4 순서/의존성 — Phase 1→2→3 선후(2.x가 1.x 스크립트, 3.x가 2.x 결과를 씀), 버전 올리기 마지막, 병렬 그룹 없음(1.2가 1.1 결과를 쓰고, Phase 3은 `중` 이상이 3.1 하나); 8 결정 사항 — 결정 #1·#2 ↔ 1.1·1.2·2.1~2.3·리스크, `(미결)` 없음, `대안 없음` 타당; 9 문서 정합성 — `plan-progress.sh` 진행 표시 일치, ID 중복·누락 없음, 마지막 Phase `코드 정리 및 리뷰`, 규칙 블록·표 머리글 템플릿과 같음
