# workflow-init React·TypeScript 감지·질문·연동 (로드맵 01)

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-01 00:31:48 |
| 작업 브랜치 | `feat/workflow-init-react` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 완료 |
| 전체진행률 | 100% (13/13) |
| 최종 갱신 | 2026-12-01 00:41:06 |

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
> @ai-work/roadmaps/261201_workflow_init_react/01_detect_ask.md

- 로드맵 `workflow-init React·TypeScript 규칙 (1.16.0)`의 업무 01. `workflow-init` 커맨드 문서에 `react`·`typescript` 스택 감지(근거, `next` 알림, 하위 `package.json` 프론트 명령 알림)와 백엔드/프론트엔드로 나눈 스택 질문을 더하고, `workflow-plan`의 규칙 읽기 시점 문장과 시험 스크립트 이름 목록을 맞춘다.
- 샘플 저장소 7개(시나리오 6개)를 scratchpad 밖에 만들어 감지·질문·알림을 확인한다. 템플릿(`react.md`·`typescript.md`)은 업무 02, `다시 실행` 시나리오와 설치 후 재확인은 업무 03이 맡는다. (로드맵 결정 #1)

### 요구사항 문서
`ai-work/roadmaps/261201_workflow_init_react/01_detect_ask.md` (2026-12-01 00:29:10에 읽음, 커밋 `5a48823`)

1. 스택 감지 표(커맨드 2단계)에 두 행을 더한다. 탐색 제외 디렉토리는 지금과 같다. (`node_modules/`, `build/` 등) (문서 FE-05) — 반영

   | 스택 | 근거 (하나라도 있으면 감지) |
   |------|-----------------------------|
   | `react` | 루트나 하위 `package.json`의 `dependencies`·`devDependencies`·`peerDependencies`에 `react` |
   | `typescript` | `tsconfig.json`(또는 `tsconfig.*.json`)과 같은 디렉토리 아래에 앱 소스 `*.ts`·`*.tsx`가 있음. `*.d.ts`와 빌드 설정 파일(`vite.config.ts` 등)만 있으면 감지하지 않는다 |

   - `next` 의존성이 있으면 F의 알림을 넣는다.
   - 하위 `package.json`에 프론트 명령 스크립트가 있으면 J의 알림을 넣는다. 루트 `pom.xml`·`build.gradle`과 하위 `package.json` 하나뿐인 구조는 모노레포 질문(하위 두 곳 이상)에 걸리지 않는다는 것을 커맨드 문서에 적는다.
2. 스택 이름 목록(스택 토큰)은 `common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript` 순서다. 기록 파일의 `on`·`off`·`keep`도 이 순서로 쓴다. 표시 이름은 `react` React, `typescript` TypeScript다. (문서 FE-06) — 반영
3. 스택 질문(M-13)을 백엔드와 프론트엔드 두 질문으로 나눈다. AskUserQuestion은 질문당 선택지가 4개까지이고, 두 스택이 더해지면 감지된 스택이 최대 6개가 된다. (문서 FE-07) — 반영
   - 백엔드 질문: `java`, `mybatis`, `jsp`, `egov3`/`egov4` 중 감지된 것. 프론트엔드 질문: `react`, `typescript` 중 감지된 것.
   - 각 질문에 지금의 M-13 규칙을 그대로 쓴다. (2개 이상이면 multiSelect, 1개면 `깔기 (Recommended)` / `깔지 않음`, 물을 것이 없으면 그 질문을 빼기)
   - eGovFrame 3.x·4.x가 함께 보이면 그 질문이 백엔드 질문의 eGovFrame 선택지를 대신한다. 나머지 백엔드 스택 질문과 프론트엔드 질문은 그대로 묻는다.
   - 두 질문은 한 번의 AskUserQuestion 호출에 함께 넣는다. (질문은 호출당 4개까지)
4. `workflow-plan.md:200`: 규칙이 읽히는 시점을 공식 문서대로 고친다. (“맞는 파일을 Read·Write·Edit할 때 읽힌다. 새 파일은 Write가 끝난 뒤 읽힌다”) `react.md`의 적용 범위 문장(B)을 계획 단계의 규칙 선택에도 쓴다고 적는다. (문서 FE-08) — 반영
   - 참고: 적용 범위 문장 원문은 README `### 요구사항 문서` 2장 B (템플릿에 넣는 것은 로드맵 업무 02 배정, FE-01)
5. `tools/init-test/test-templates.sh`의 `names`에 `react typescript`를 더한다. (문서 FE-09) — 반영
6. 샘플 저장소 (scratchpad 밖에 둔다. README `Claude Code 확인 결과` 참고) (문서 4장) — 반영 — 샘플 저장소를 만들고 `다시 실행`을 뺀 6개 시나리오의 감지·질문·알림 확인 (나머지는 로드맵 업무 03)
   - Spring Boot(Maven) 루트 + `frontend/` Vite React TS: `java`·`react`·`typescript` 감지, 두 질문으로 나뉨, J의 알림
   - CRA React JS 단독(루트 `package.json`): `react`만 감지, 루트 `package.json`의 명령이 지금 규칙대로 CLAUDE.md에 들어감
   - eGovFrame 4.x + JSP + MyBatis + `frontend/` React: 백엔드 선택지 4개 + 프론트엔드 질문, 4개 제한을 넘지 않음
   - eGovFrame 3.x·4.x 혼재 + React: eGovFrame 버전 질문과 프론트엔드 질문이 함께 나옴
   - Next.js: `react` 감지와 F의 알림
   - React 없는 TS(Node 라이브러리): `typescript`만 감지. `vite.config.ts`만 있는 JS 앱은 `typescript`를 감지하지 않음
   - 다시 실행: 바뀐 것 없음, `common.md` `tv`가 오른 프로젝트는 `업데이트`를 물음
   - 이 업무가 맡는 것: 샘플 저장소를 만들고 `다시 실행`을 뺀 6개 시나리오의 감지·질문·알림을 확인한다 / 나머지: 03 02의 템플릿까지 깐 상태로 같은 시나리오를 다시 확인하고 `다시 실행` 시나리오 (로드맵 결정 #1)

### 현재 동작 → 변경 후 동작
| # | 현재 동작 | 변경 후 동작 | 근거 |
|---|-----------|--------------|------|
| 1 | 스택 토큰은 `common`~`egov4` 7개, 규칙 ID 형식도 7가지, 표시 이름 5개 | 토큰 9개(`react`, `typescript` 추가), ID 형식에 `REACT-001`·`TYPESCRIPT-001`, 표시 이름 `React`·`TypeScript` | `plugins/workflow/commands/workflow-init.md:40`, `:41`, `:107` |
| 2 | 기록 파일 `on`·`off`·`keep` 순서는 7개 목록 순서 | 9개 목록 순서 (`…, egov4, react, typescript`) | `plugins/workflow/commands/workflow-init.md:240` |
| 3 | 스택 감지 표에 `java`·`mybatis`·`jsp`·`egov3`·`egov4`만 있음 | `react`(package.json 세 의존성 절의 `react`), `typescript`(tsconfig 디렉토리 아래 앱 소스 `*.ts`·`*.tsx`, `*.d.ts`·`*.config.{ts,mts,cts}` 제외. 결정 #2) 행 추가. 탐색 제외 디렉토리는 그대로 | `plugins/workflow/commands/workflow-init.md:56-64` |
| 4 | `next` 의존성에 대한 알림 없음 | `Next.js·Server Components 전용 규칙은 없다` 알림 (미리보기 `알림:`과 완료 보고 알림. 결정 #1) | `plugins/workflow/commands/workflow-init.md:70`(5.x 알림 방식), `:250` |
| 5 | 루트 `package.json`만 명령으로 읽고, 하위 `package.json`의 스크립트는 아무 말 없이 무시 | 명령 감지는 그대로. 하위 `package.json`에 `build`·`test`·`lint`·`typecheck` 스크립트가 있으면 `<경로>/package.json의 프론트 명령(<키>)은 CLAUDE.md에 넣지 않았다 — 하위 디렉토리 명령 감지는 다음 릴리스에서 다룬다` 알림 (결정 #1) | `plugins/workflow/commands/workflow-init.md:86`, `:250` |
| 6 | 모노레포 질문은 하위 두 곳 이상에 빌드 파일이 있을 때. 루트 빌드 파일 + 하위 `package.json` 하나 구조에 대한 설명 없음 | 동작은 그대로. 그 구조는 모노레포 질문에 걸리지 않는다는 문장 추가 | `plugins/workflow/commands/workflow-init.md:73` |
| 7 | 스택 질문은 하나(2개 이상 multiSelect / 1개 깔기·깔지 않음), eGov 3.x·4.x 혼재면 그 질문 대신 버전 질문 | 백엔드(`java`·`mybatis`·`jsp`·`egov3`/`egov4`)·프론트엔드(`react`·`typescript`) 두 질문으로 나눠 각각 같은 규칙. 혼재면 버전 질문이 백엔드 질문의 eGov 선택지만 대신함. 스택 질문들은 한 호출에 함께 넣는다 | `plugins/workflow/commands/workflow-init.md:103-117` |
| 8 | 커맨드 설명(frontmatter)과 요구사항 줄은 Java·MyBatis·JSP·eGovFrame과 MVP 문서만 가리킴 | React·TypeScript와 `workflow-init-react.md`(FE-번호)를 더함 | `plugins/workflow/commands/workflow-init.md:2`, `:11` |
| 9 | `workflow-plan`: `paths` 규칙은 "맞는 파일을 열 때만 자동으로 읽힌다" | "맞는 파일을 Read·Write·Edit할 때 읽힌다. 새 파일은 Write가 끝난 뒤 읽힌다"로 고치고, `react.md`는 적용 범위 문장(문서 2장 B)으로 걸리는지 판단한다는 문장 추가 | `plugins/workflow/commands/workflow-plan.md:200` |
| 10 | 시험 스크립트 `names`는 7개 | `react typescript` 추가 (02가 끝나기 전에는 두 파일 `없음` FAIL. 결정 #3) | `tools/init-test/test-templates.sh:7`, `:20` |

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-01 00:31:40 | plan | `next` 감지(F)와 하위 package.json 프론트 명령(J) 알림의 문구·표시 위치를 어떻게 할까요? | 기존 알림 목록에 추가(추천) / 스택 질문 본문에도 표시 | 기존 알림 목록에 추가 | 업무 파일 `정하지 않은 것`. 현재 동작 표 4·5, 작업항목 1.2 |
| 2 | 2026-12-01 00:31:40 | plan | `typescript` 감지에서 제외할 "빌드 설정 파일"을 어떻게 정할까요? | `*.config.{ts,mts,cts}` 패턴(추천) / 이름 목록 고정 | `*.config.{ts,mts,cts}` 패턴 | 업무 파일 `정하지 않은 것`. 현재 동작 표 3, 작업항목 1.2 |
| 3 | 2026-12-01 00:31:40 | plan | 02보다 01을 먼저 끝내면 `test-templates.sh`에 두 이름을 더한 순간 `없음` FAIL이 납니다. 01의 완료 기준을 어떻게 할까요? | 두 파일 없음 FAIL만 허용(추천) / 02가 끝난 뒤 01을 마무리 | 두 파일 없음 FAIL만 허용 | 작업항목 1.5, DoD-5 |
| 4 | 2026-12-01 00:31:48 | plan · 대화 지시 | - | - | 추천 방안으로 선택해서 진행해줘 | 결정 #1~#3을 추천안으로 확정. 샘플 저장소 위치·만드는 방법은 구현 세부로 직접 정함 (작업항목 2.1) |

### 설계안 비교
대안 없음: 요구 항목이 감지 근거, 질문 분할 방식, 고칠 문장을 모두 정해 두었고 바꿀 곳이 커맨드 문서 두 개와 시험 스크립트 한 줄뿐이라 구현 방법이 하나다.

## 3. 작업 범위
- 포함:
  - `workflow-init.md`: 스택 토큰·ID 형식·표시 이름·기록 파일 순서(FE-06), 감지 표 두 행과 F·J 알림, 모노레포 문장, 완료 보고 알림 목록(FE-05), 스택 질문 두 개로 나누기(FE-07), frontmatter 설명과 요구사항 줄
  - `workflow-plan.md:200` 문장(FE-08)
  - `test-templates.sh` `names`(FE-09)
  - 샘플 저장소 7개 생성과 6개 시나리오의 감지·질문·알림 확인, 결과 기록 (문서 4장 일부)
- 제외:
  - `react.md`·`typescript.md` 템플릿, COMMON-002 파일 목록·`tv` (로드맵 업무 02)
  - 템플릿을 깐 상태의 재확인, `다시 실행` 시나리오, 버전·CHANGELOG·README·요구사항 문서 갱신, Claude Code 확인 (로드맵 업무 03, 로드맵 결정 #1)
  - 하위 `package.json` 명령 감지와 `typecheck` 감지 (문서 2장 J, 다음 릴리스)

## 4. 영향 범위 (관련 파일/모듈)
- `plugins/workflow/commands/workflow-init.md` - frontmatter 설명(:2), 요구사항 줄(:11), 이름 목록·ID 형식(:40-41), 감지 표·제외·알림·모노레포 문장(:56-73), 명령 절의 하위 `package.json` 알림(:86), 스택 질문(:103-117), 기록 파일 순서(:240), 완료 보고 알림(:250)
- `plugins/workflow/commands/workflow-plan.md` - :200 규칙 읽히는 시점과 `react.md` 적용 범위 문장 사용
- `tools/init-test/test-templates.sh` - :7 `names`에 `react typescript`
- `C:\intellij\wf-init-test\fe\` (저장소 밖) - 샘플 빌더 `build-fixtures.sh`, 실행 스크립트 `run.sh`, 샘플 `fixtures\fe1-boot-vite-ts` ~ `fixtures\fe7-vite-js`, 실행 결과 `out\`, 판정 기록 `results-01.md` (로드맵 약속: 샘플 저장소 위치와 감지 결과 — `C:\intellij\wf-init-test\fe\fixtures\`, `C:\intellij\wf-init-test\fe\results-01.md`)

## 5. 작업 항목

### Phase 1. 커맨드 문서·시험 스크립트 — 완료 (100%)
- [V] 1.1 `workflow-init.md` 이름 목록을 9개로(`…, egov4, react, typescript`), ID 형식에 `REACT-001`·`TYPESCRIPT-001`, 표시 이름 `react` React·`typescript` TypeScript, 기록 파일 순서 문장(:240) 갱신. frontmatter 설명에 React·TypeScript, 요구사항 줄에 `ai-work/requirements/workflow-init-react.md` (FE-번호) 추가 (FE-06)
- [V] 1.2 `workflow-init.md` 2단계 감지 (FE-05)
  - 감지 표에 `react`·`typescript` 행. `react`는 `dependencies`·`devDependencies`·`peerDependencies`의 키가 정확히 `react`인 것(`react-dom` 등은 근거 아님). `typescript`는 `tsconfig.json`·`tsconfig.*.json`이 있는 디렉토리 아래(제외 디렉토리 빼고)에 `*.d.ts`와 `*.config.{ts,mts,cts}`(결정 #2)가 아닌 `*.ts`·`*.tsx`가 하나라도 있을 때. 근거 `path:line`은 tsconfig와 소스 파일 하나
  - `next` 알림: 같은 세 의존성 절에 `next`가 있으면 `Next.js·Server Components 전용 규칙은 없다` (근거 path:line) — 알림 줄로 (결정 #1)
  - 명령 절(:86) 아래: 루트가 아닌 `package.json`에 `scripts`의 `build`·`test`·`lint`·`typecheck` 중 하나라도 있으면 파일마다 `<경로>/package.json의 프론트 명령(<있는 키>)은 CLAUDE.md에 넣지 않았다 — 하위 디렉토리 명령 감지는 다음 릴리스에서 다룬다` 알림 (결정 #1, 문서 2장 J)
  - 모노레포 줄(:73)에 "루트 빌드 파일 + 하위 `package.json` 하나(예: `frontend/`)는 하위 한 곳이라 이 질문에 걸리지 않는다" 문장
  - 완료 보고 알림 목록(:250)에 `Next.js 감지`, `하위 package.json 프론트 명령` 추가
- [V] 1.3 `workflow-init.md` 3단계 스택 질문을 백엔드·프론트엔드 두 질문으로 (FE-07)
  - 백엔드: `java`·`mybatis`·`jsp`·`egov3`/`egov4` 중 감지된 것, 프론트엔드: `react`·`typescript` 중 감지된 것. 질문마다 지금 M-13 규칙(2개 이상 multiSelect·본문 `모두 고르는 것을 추천합니다` / 1개면 `<표시 이름> 규칙 깔기 (Recommended)` / `깔지 않음` / 물을 것이 없으면 그 질문을 뺌). `stacks.off`·이미 켠 스택 처리, `stacks.off`에 넣는 규칙, "Other" 처리는 두 질문 모두에 그대로
  - eGov 3.x·4.x 혼재면 버전 질문이 백엔드 질문의 eGov 선택지를 대신하고, 나머지 백엔드 스택과 프론트엔드 질문은 그대로 묻는다
  - 스택 질문(버전 질문·백엔드·프론트엔드)은 한 호출에 함께 넣는다. 묻는 순서(모노레포 → 스택 질문들 → git 형식 → AGENTS.md)로 4개씩 나눠도 모노레포 1 + 스택 최대 3이라 스택 질문이 갈라지지 않는다는 것을 적는다
- [V] 1.4 `workflow-plan.md:200` 문장 고침: `paths` 규칙은 맞는 파일을 Read·Write·Edit할 때 읽히고 새 파일은 Write가 끝난 뒤 읽히므로 계획 단계에서 직접 읽는다. `react.md`는 `paths`가 넓으므로(`**/*.{js,jsx,ts,tsx}`) 본문 첫머리의 적용 범위 문장(React를 의존성으로 선언한 앱 패키지의 소스, JSP 화면용 스크립트·빌드·도구 설정 파일 제외. 문서 2장 B, 로드맵 업무 02 배정 FE-01)으로 영향 범위 파일에 걸리는지 판단한다 (FE-08) (전제: 문서 5장)
- [V] 1.5 `test-templates.sh` `names`에 `react typescript` 추가하고 `bash tools/init-test/test-templates.sh` 실행: 02가 끝나지 않았으면 FAIL이 `FAIL react.md 없음`·`FAIL typescript.md 없음` 두 줄뿐인지, 끝났으면 실패 0인지 확인 (FE-09, 결정 #3)

### Phase 2. 샘플 저장소 확인 — 완료 (100%)
- [V] 2.1 `C:\intellij\wf-init-test\fe\build-fixtures.sh`로 샘플 7개를 `fixtures\`에 만든다 (저장소마다 `git init` + Conventional Commits 커밋 몇 개, 이전 시험의 `wf-init-test` 방식)
  - `fe1-boot-vite-ts`: 루트 `pom.xml`(spring-boot-maven-plugin) + `src/main/java` + `frontend/`(package.json에 react·vite·typescript, scripts `build`·`lint`·`test`, `tsconfig.json`, `vite.config.ts`, `src/App.tsx`, `src/vite-env.d.ts`)
  - `fe2-cra-js`: 루트 `package.json`(react·react-scripts, scripts `start`·`build`·`test`), `src/App.js`
  - `fe3-egov4-react`: `pom.xml`(`org.egovframe.rte.ptl.mvc` 4.3.x, mybatis, jstl) + `WEB-INF/jsp/*.jsp` + 매퍼 XML + `frontend/package.json`(react, script `build`)
  - `fe4-egov-mixed-react`: `pom.xml`(4.x 실행환경 의존성) + 소스의 `import egovframework.rte.` + mybatis 의존성 + `frontend/package.json`(react)
  - `fe5-next`: 루트 `package.json`(next·react), `tsconfig.json`, `app/page.tsx`, `next.config.mjs`
  - `fe6-ts-lib`: 루트 `package.json`(typescript만), `tsconfig.json`, `src/index.ts`, `src/types.d.ts`
  - `fe7-vite-js`: 루트 `package.json`(react·vite), `tsconfig.json`·`tsconfig.node.json`, `vite.config.ts`, `src/App.jsx`, `src/env.d.ts`
- [V] 2.2 `C:\intellij\wf-init-test\fe\run.sh`로 샘플마다 `claude -p "/workflow:workflow-init" --plugin-dir C:/intellij/workspace_workflow/plugins/workflow --settings '{"enabledPlugins":{"workflow@workspace-workflow":false}}' --permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep"`를 실행해 `out\<샘플>.txt`에 남기고(적용·커밋은 하지 않음), 아래 기대와 대조해 `results-01.md`에 샘플마다 감지 스택·근거, 질문 수·선택지, 알림, 판정을 적는다. 어긋나면 원인이 커맨드 문서면 수정 항목을 더한다
  - fe1: `java`·`react`·`typescript` 감지, 백엔드(Java 깔기/깔지 않음)·프론트엔드(React·TypeScript multiSelect) 두 질문이 한 호출, 모노레포 질문 없음, `frontend/package.json` J 알림
  - fe2: `react`만, 프론트엔드 질문 하나(깔기/깔지 않음), CLAUDE.md 미리보기에 `npm run build`·`npm run test`·`npm run start`, lint·단일 테스트 `(미정)`
  - fe3: 백엔드 multiSelect 선택지 4개(Java·MyBatis·JSP·eGovFrame 4.x) + 프론트엔드 React 질문, 한 호출에 질문 4개 이하, J 알림
  - fe4: eGovFrame 버전 질문 + 백엔드(Java·MyBatis) + 프론트엔드(React) 질문이 한 호출
  - fe5: `react`·`typescript` 감지, `Next.js·Server Components 전용 규칙은 없다` 알림
  - fe6: `typescript`만 감지 / fe7: `react`만 감지, `typescript` 감지 안 함 (`vite.config.ts`·`env.d.ts`만 있음)

## 6. 완료 기준 (Definition of Done)
- [V] DoD-1 `workflow-init.md`의 이름 목록(:40 부근)과 기록 파일 순서 문장(:240 부근)이 모두 `common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript` 순서다 (확인: 명령 grep -c 'egov4`, `react`, `typescript`' plugins/workflow/commands/workflow-init.md — 2 이상)
- [V] DoD-2 6개 시나리오에서 `react`·`typescript` 감지, `next` 알림, 하위 `package.json` 프론트 명령 알림이 2.2의 기대대로 나온다 (확인: 테스트 2.2)
- [V] DoD-3 스택 질문이 백엔드·프론트엔드로 나뉘어 한 호출에 들어가고, eGov 4.x + JSP + MyBatis + React와 3.x·4.x 혼재 + React에서도 질문당 선택지·호출당 질문이 4개를 넘지 않는다 (확인: 테스트 2.2)
- [V] DoD-4 `workflow-plan.md`의 규칙 읽기 문장이 Read·Write·Edit 시점과 새 파일 Write 뒤를 말하고, `react.md` 적용 범위 문장을 규칙 선택에 쓴다고 적혀 있다 (확인: 명령 grep -n 'Read·Write·Edit' plugins/workflow/commands/workflow-plan.md && grep -n 'react.md' plugins/workflow/commands/workflow-plan.md)
- [V] DoD-5 `bash tools/init-test/test-templates.sh`의 FAIL이 02 미완료면 `react.md 없음`·`typescript.md 없음` 두 줄뿐이고 02 완료면 없다 (확인: 명령 bash tools/init-test/test-templates.sh | grep '^FAIL')
- [V] DoD-6 로드맵 약속: 샘플 저장소 위치 `C:\intellij\wf-init-test\fe\fixtures\`와 감지 결과 `C:\intellij\wf-init-test\fe\results-01.md`가 있고, 결과에 6개 시나리오(샘플 7개)가 모두 적혀 있다 (확인: 테스트 2.2)

## 7. 리스크 및 고려사항
- 02가 끝나기 전에 Phase 2를 하면 템플릿 `react.md`·`typescript.md`가 없어 미리보기의 규칙 수·복사가 실패할 수 있다. 판정은 감지·질문·알림(미리보기 전)까지만 하고 적용은 하지 않는다. 템플릿까지 깐 확인은 03이 맡는다. (로드맵 결정 #1)
- `claude -p`에서는 AskUserQuestion이 없어 질문이 글로 나온다. 질문 수·선택지·한 호출에 묶였는지는 그 글로 판정한다. (README `Claude Code 확인 결과`의 시험 방법)
- 샘플 저장소는 세션 scratchpad 안에 두면 `.claude/rules`·CLAUDE.md를 읽지 않으므로 `C:\intellij\wf-init-test\fe\`에 둔다. 빌더·실행 스크립트도 같은 곳에 두어 03이 다시 쓸 수 있게 한다. (구현 세부라 결정 #4대로 직접 정함) (로드맵 약속: 샘플 저장소 위치와 감지 결과 — 03이 씀)
- 규칙 읽기 시점 문장은 Claude Code memory 문서 내용을 전제로 한다. 틀리면 1.4 문장과 DoD-4가 바뀐다. (전제: 문서 5장)
- `typescript` 감지는 문서대로 `*.ts`·`*.tsx`만 근거로 본다. `.mts`·`.cts`만 쓰는 패키지는 감지되지 않는다. (`typescript.md`의 `paths`에는 들어 있다. 문서 2장 C)
- J 알림의 스크립트 키는 문서 2장 J의 `build`·`test`·`lint`·`typecheck`다. 루트 명령이 읽는 `start`·`dev`만 있는 하위 `package.json`은 알리지 않는다.
- `next` 알림은 React 질문에서 깔지 않음을 골라도 감지 사실로 나온다. (eGovFrame 5.x 알림과 같은 방식)
- `코드 정리 및 리뷰` Phase는 넣지 않는다. 바꾸는 것이 커맨드 문서(Markdown) 두 개와 시험 스크립트의 이름 목록 값 하나뿐이다.
- 변경 사항은 이미 깐 프로젝트에 영향이 없다. 새 스택은 감지될 때만 묻고, 기존 기록 파일의 순서는 다른 값이 바뀌어 다시 쓸 때만 새 순서가 된다. (`workflow-init.md:242`)

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-01 00:31:48 | 계획 | 작업계획서 생성 (Phase 2개, 작업항목 7개, 완료 기준 6개) · 리뷰 권장: 없음 |
| 2026-12-01 00:34:56 | do 시작 | 범위: 전체 / 브랜치: feat/workflow-init-react / 기준 커밋: a1fde5d / 진행률 0% (0/13) / 미결 없음 / 기준 상태: test-templates.sh 통과 70, 실패 0 |
| 2026-12-01 00:35:55 | 항목 | 1.1 완료 — workflow-init.md 이름 목록·ID 형식·표시 이름·기록 파일 순서 9개, frontmatter·요구사항 줄 (검증: grep 이름 순서 2건) |
| 2026-12-01 00:36:25 | 항목 | 1.2 완료 — 감지 표 react·typescript 행, Next.js 알림, 하위 package.json 프론트 명령 알림, 모노레포 문장, 완료 보고 알림 목록 (검증: grep 5곳) |
| 2026-12-01 00:36:54 | 항목 | 1.3 완료 — 스택 질문을 백엔드·프론트엔드로 나눔, eGovFrame 버전 질문은 백엔드 eGov 선택지만 대신, 스택 질문들 한 호출 (검증: 문서 대조) |
| 2026-12-01 00:37:10 | 항목 | 1.4 완료 — workflow-plan.md:200 규칙 읽히는 시점(Read·Write·Edit, 새 파일은 Write 뒤)과 react.md 적용 범위 문장으로 판단 (검증: grep 2건) |
| 2026-12-01 00:37:24 | 항목 | 1.5 완료 — test-templates.sh names에 react typescript (검증: 통과 70, 실패 2 — react.md 없음·typescript.md 없음, 02 미완료라 결정 #3대로 허용) |
| 2026-12-01 00:37:25 | Phase | Phase 1 완료 (5/5) |
| 2026-12-01 00:38:50 | 항목 | 2.1 완료 — C:\intellij\wf-init-test\fe\build-fixtures.sh로 샘플 7개(fe1~fe7) 생성, 저장소마다 Conventional Commits 10개 |
| 2026-12-01 00:40:45 | 항목 | 2.2 완료 — run.sh로 샘플 7개 실행(out\*.txt), 6개 시나리오 감지·질문·알림 모두 기대대로, results-01.md에 기록. 커맨드 문서 수정 필요 없음. fe1 프론트엔드 선택지는 템플릿 없음(02 전)으로 바뀌어 나옴 — 03에서 재확인 |
| 2026-12-01 00:40:45 | Phase | Phase 2 완료 (2/2) |
| 2026-12-01 00:41:06 | 항목 | DoD-1 확인 — grep -c 이름 순서 2건 |
| 2026-12-01 00:41:06 | 항목 | DoD-2 확인 — 테스트 2.2: 6개 시나리오 react·typescript 감지, next 알림(fe5), 하위 package.json 알림(fe1·fe3, fe4 dev만이라 없음) 기대대로 |
| 2026-12-01 00:41:06 | 항목 | DoD-3 확인 — 테스트 2.2: 백엔드·프론트엔드 질문 분리, fe3 백엔드 선택지 4개, fe4 스택 질문 3개(버전·백엔드·프론트엔드) |
| 2026-12-01 00:41:06 | 항목 | DoD-4 확인 — grep Read·Write·Edit·react.md 모두 workflow-plan.md:200 |
| 2026-12-01 00:41:06 | 항목 | DoD-5 확인 — test-templates.sh FAIL 2줄(react.md 없음·typescript.md 없음), 02 미완료라 결정 #3대로 충족 |
| 2026-12-01 00:41:06 | 항목 | DoD-6 확인 — fixtures\ 샘플 7개, results-01.md에 7행(6개 시나리오) |
| 2026-12-01 00:41:25 | do 종료 | 완료 7건(1.1~2.2), 남음 0건 / 완료 기준 6/6 / 변경 파일 5개(저장소 밖 fe\ 빌더·실행 스크립트·results-01.md 별도) / test-templates.sh 통과 70·실패 2(react.md·typescript.md 없음, 결정 #3), 샘플 7개 감지·질문·알림 통과 / 결정 0건 추가 / 커밋 3회 / 미커밋: 없음 |
