# workflow-init React·TypeScript 확인·배포 (1.16.0)

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-01 12:00:00 |
| 작업 브랜치 | `feat/workflow-init-react` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/20) |
| 최종 갱신 | 2026-12-01 12:00:00 |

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
> @ai-work/roadmaps/261201_workflow_init_react/03_verify_release.md

- 로드맵 업무 03: 업무 01(감지·질문·연동)과 02(템플릿)의 결과를 샘플 저장소와 새 Claude Code 세션으로 확인하고, README·QUICKSTART·요구사항 문서를 맞춘 뒤 버전을 1.16.0으로 올린다.
- 01이 넘기기로 한 샘플 저장소(`C:\intellij\wf-init-test\fe\`)가 이 PC에 없어, 샘플을 다시 만든다. 빌더·실행 스크립트는 저장소 `tools/init-test/`에 두고, 샘플은 저장소 밖에 만든다. (결정 #1)
- 확인 결과가 기대와 다르면 원인 파일(커맨드 문서·템플릿)을 이 계획 안에서 고친다. (결정 #2)

### 요구사항 문서
`ai-work/roadmaps/261201_workflow_init_react/03_verify_release.md` (2026-12-01 11:56:02에 읽음, 커밋 `5a48823`)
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
- `ai-work/requirements/workflow-init.md` - :278 `typescript.md` 행에서 반환 타입 명시·enum/union 선택값을 빼고 `workflow-init-react.md`를 가리킴
- `plugins/workflow/.claude-plugin/plugin.json` - :3 `version` 1.16.0
- `.claude-plugin/marketplace.json` - :8 `metadata.version`, :15 `plugins[].version` 1.16.0
- `CHANGELOG.md` - 맨 위에 `## [1.16.0] - 2026-12-01` 절
- `ai-work/plans/261201/004519_init_react_templates_sources.md` - 코드 변경 없음. README 출처 표의 근거 (로드맵 약속: 규칙 ID별 출처 확인 결과)
- `plugins/workflow/templates/init/rules/react.md`·`typescript.md`·`common.md`, `plugins/workflow/commands/workflow-init.md` - 코드 변경 없음. 확인 대상. 결과가 어긋나면 결정 #2대로 고친다 (로드맵 약속: `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과)

## 5. 작업 항목

### Phase 1. 시험 도구 — 대기 (0%)
- [ ] 1.1 `tools/init-test/fe-fixtures.sh <기준 디렉토리>`를 만든다. `<기준 디렉토리>/fixtures/` 아래 같은 이름의 샘플이 있으면 지우고 다시 만들며, 샘플마다 `git init` + Conventional Commits 커밋 몇 개를 남긴다 (결정 #1)
  - fe1~fe7은 01 계획서(`ai-work/plans/261201/003148_init_react_detect_ask.md`) 2.1의 정의 그대로 (`fe1-boot-vite-ts`, `fe2-cra-js`, `fe3-egov4-react`, `fe4-egov-mixed-react`, `fe5-next`, `fe6-ts-lib`, `fe7-vite-js`)
  - Claude Code 확인용으로 더할 파일: fe1 `frontend/src/api/client.ts`(JSX 없는 API 모듈), fe2 `src/components/Header.js`(CRA 컴포넌트), fe3 `src/main/webapp/js/legacy.js`(jQuery 스크립트)와 그것을 불러오는 JSP
  - `fe8-upgrade`: fe1과 같은 구조에 1.15.0으로 깐 상태. `.claude/rules/workflow/`에 1.15.0 커밋(`f2fcbde`)의 `common.md`(tv=3)·`git.md`·`java.md`를 `git show`로 넣고, `.claude/workflow-init.yaml`(version 1.15.0, on `common`·`git`·`java`)과 CLAUDE.md `명령`·`git` 섹션을 커밋해 둔다
  - 시험: 임시 디렉토리에 실행해 샘플 8개가 생기고 각 샘플에 커밋이 있으며, 위 파일들이 있고 fe8의 `common.md` 표시 줄이 `tv=3`인지 확인
- [ ] 1.2 `tools/init-test/fe-run.sh <기준 디렉토리> <preview|apply|rerun> [샘플...]`을 만든다. 저장소 위치에서 `--plugin-dir <저장소>/plugins/workflow`를 계산하고, README `시험 방법`의 옵션(`--settings '{"enabledPlugins":{"workflow@workspace-workflow":false}}' --permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep"`)으로 `preview`는 `claude -p "/workflow:workflow-init"`, `apply`는 같은 샘플에서 `claude -p --continue "추천안대로 적용하고 커밋"`, `rerun`은 새 세션 `claude -p "/workflow:workflow-init"`를 실행해 `out/<샘플>-<단계>.txt`에 남긴다. 샘플을 주지 않으면 `fixtures/` 아래 모두
  - 시험: fe6 하나로 `preview`를 실행해 출력 파일이 생기고 `typescript` 감지가 나오는지 확인

### Phase 2. 시나리오·Claude Code 확인 — 대기 (0%)
- [ ] 2.1 `C:\intellij\wf-init-test\fe\`에 샘플을 만들고 fe1~fe7을 `preview` → `apply`로 실행해 결과 파일에 기대·실제·판정을 적는다. 어긋나면 원인 파일을 고치는 항목을 이 Phase에 더한다 (결정 #2)
  - 감지·질문·알림 기대는 01 계획서 2.2의 기대 그대로. 단 fe1의 프론트엔드 질문은 React·TypeScript multiSelect (01 때는 템플릿이 없어 다르게 나옴)
  - 적용 후: 고른 스택의 `react.md`·`typescript.md`가 `.claude/rules/workflow/`에 템플릿과 같은 내용으로 복사됨(`git diff --no-index --ignore-cr-at-eol`), `common.md` 표시 줄 `tv=4`, `.claude/workflow-init.yaml`의 `on`이 이름 목록 순서(`…, egov4, react, typescript`), fe2 CLAUDE.md `## 명령`에 루트 `package.json`의 명령
- [ ] 2.2 `다시 실행` 두 경우를 확인해 결과 파일에 적는다. 어긋나면 2.1과 같이 고친다 (결정 #2)
  - fe1(2.1에서 적용·커밋한 상태)을 `rerun`: 질문·파일 변경·커밋 없이 `변경 없음`
  - fe8을 `rerun`: `common.md`가 `업데이트 tv 3 → 4`로 질문에 오르고(`업데이트 (Recommended)` / `그대로 둠`), 새로 감지된 `react`·`typescript`를 프론트엔드 질문으로 묻고, `git.md`·`java.md`는 그대로
- [ ] 2.3 Claude Code 확인 4가지를 새 세션 `claude -p`(2.1에서 적용한 샘플, `--plugin-dir`·`--output-format stream-json`)로 하고 Claude Code 버전과 함께 결과 파일에 적는다. 규칙 파일을 Read로 열지 않게 하고 컨텍스트에 들어온 규칙 문장을 인용하게 한다 (README `Claude Code 확인 결과`의 방법). 어긋나면 2.1과 같이 고친다 (결정 #2) (전제: 문서 5장)
  - fe2 `src/components/Header.js`를 Read → `react.md`가 들어옴
  - fe1 `frontend/src/api/client.ts`를 Read → `react.md`·`typescript.md`가 들어옴
  - fe1에 새 `frontend/src/components/Badge.tsx`를 만들게 함 → 도구 호출 순서에서 첫 Write 전에 `react.md`·`typescript.md`를 Read (COMMON-002)
  - fe3 `src/main/webapp/js/legacy.js`를 고치게 함 → `react.md`가 들어와도 적용 범위 문장을 들어 REACT- 규칙을 적용하지 않음

### Phase 3. 문서·배포 — 대기 (0%)
- [ ] 3.1 README 갱신 (FE-11)
  - :56 커맨드 표와 :142 공통 파일 표: 스택에 React·TypeScript, 규칙 7개 → 9개(`react`, `typescript` 추가)
  - :183 `다루지 않는 것`: `TypeScript 템플릿`을 빼고 Next.js·Server Components 전용 규칙(알림만), 하위 디렉토리 `package.json` 명령(알림만)을 더하고, 다음 단계에 `ai-work/requirements/workflow-init-react.md` 6장
  - :184 시험 줄에 `tools/init-test/fe-fixtures.sh`·`fe-run.sh` 사용법(기준 디렉토리는 scratchpad 밖)
  - `### 규칙 출처`: 출처 결과 파일(`004519_init_react_templates_sources.md`)로 `react.md`·`typescript.md` 행을 더한다. 문서마다 근거 절과 그 절을 쓰는 규칙 ID를 적고, `workflow 기준` ID는 표 위 문단에 적는다. `@ts-expect-error`를 이유와 함께 허용하는 것이 Google TypeScript Style Guide와 다른 선택(typescript-eslint `ban-ts-comment` 기본 설정을 따름)이라는 것을 적는다
  - `### Claude Code 확인 결과`: 2.3의 결과를 날짜·버전과 함께 행으로 더하고, `paths` 규칙이 맞는 파일을 Read·Write·Edit할 때 읽히며 새 파일은 Write가 끝난 뒤 읽힌다는 것을 표에 맞춘다. 2.1·2.2의 시나리오 시험을 1.11.2 줄처럼 한 줄로 적는다
  - 시험: `react.md`·`typescript.md`의 규칙 ID가 모두 README에 나오는지 `for id in $(grep -ohE '(REACT|TYPESCRIPT)-[0-9]{3}' plugins/workflow/templates/init/rules/{react,typescript}.md | sort -u); do grep -q "$id" README.md || echo "없음 $id"; done` 출력이 비어 있는지, `grep -n '공통 규칙 7개\|TypeScript 템플릿' README.md`가 비어 있는지 확인
- [ ] 3.2 `QUICKSTART.md:70`의 스택 목록에 React·TypeScript를 더한다 (FE-11)
- [ ] 3.3 요구사항 문서 수정 (FE-12): `workflow-init-mvp.md` M-13(:80)의 “최대 4개라 질문 하나로 된다” 뒤에 `workflow-init-react.md` FE-07(백엔드·프론트엔드 두 질문)을 가리키는 줄, 8장 1.11 행(:197)의 `typescript`에 `workflow-init-react.md`로 옮김 표시. `workflow-init.md:278` `typescript.md` 행에서 `export 함수의 반환 타입 명시, enum/union(선택값)`을 빼고 `workflow-init-react.md`를 가리킴
- [ ] 3.4 버전 1.16.0: `plugin.json` `version`, `marketplace.json` `metadata.version`·`plugins[].version`. `CHANGELOG.md` 맨 위에 `## [1.16.0] - 2026-12-01` 절(`### 추가`·`### 변경`): `workflow-init` React·TypeScript 규칙(`react.md` 27개, `typescript.md` 4개)과 감지 근거, 스택 질문을 백엔드·프론트엔드 두 질문으로, Next.js·하위 `package.json` 프론트 명령 알림, `workflow-plan`의 규칙 읽기 시점·`react.md` 적용 범위 문장, `tools/init-test/fe-*.sh`. `common.md`가 `tv=4`가 되어 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다는 문장 (FE-10)

### Phase 4. 코드 정리 및 리뷰 — 대기 (0%)
- [ ] 4.1 `/simplify`로 변경 코드 정리
- [ ] 4.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영

## 6. 완료 기준 (Definition of Done)
- [ ] DoD-1 `fe-fixtures.sh`가 샘플 8개(fe1~fe8)를 커밋과 Claude Code 확인용 파일까지 만들고, fe8의 `common.md`가 `tv=3`이다 (확인: 테스트 1.1)
- [ ] DoD-2 `fe-run.sh`가 `preview`·`apply`·`rerun` 단계로 `workflow-init`을 실행해 `out/<샘플>-<단계>.txt`를 남긴다 (확인: 테스트 1.2)
- [ ] DoD-3 템플릿까지 깐 6개 시나리오(fe1~fe7)에서 감지·질문·알림·복사·기록 파일 순서가 2.1의 기대대로다 (확인: 테스트 2.1)
- [ ] DoD-4 다시 실행하면 바뀐 것 없는 fe1은 `변경 없음`, fe8은 `common.md` `업데이트 tv 3 → 4`를 묻는다 (확인: 테스트 2.2)
- [ ] DoD-5 Claude Code 확인 4가지가 기대대로이고 README `Claude Code 확인 결과`에 적혀 있다 (확인: 테스트 2.3, 3.1) (전제: 문서 5장)
- [ ] DoD-6 README가 공통 규칙 9개·지원 스택 React·TypeScript를 말하고, TypeScript 미지원 문구가 없으며, 출처 표에 두 파일의 모든 규칙 ID와 `@ts-expect-error` 차이가 있다 (확인: 테스트 3.1)
- [ ] DoD-7 QUICKSTART와 요구사항 문서 두 곳이 고쳐져 있다 (확인: 명령 grep -n 'React' QUICKSTART.md && grep -n 'FE-07' ai-work/requirements/workflow-init-mvp.md && grep -n 'workflow-init-react.md' ai-work/requirements/workflow-init.md)
- [ ] DoD-8 버전 세 곳이 1.16.0이고 CHANGELOG 맨 위 절이 1.16.0이며 `업데이트`를 묻는다는 문장이 있다 (확인: 명령 grep -c '"version": "1.16.0"' .claude-plugin/marketplace.json plugins/workflow/.claude-plugin/plugin.json && grep -m1 -n '^## \[' CHANGELOG.md && grep -n '업데이트' CHANGELOG.md | head -3)
- [ ] DoD-9 템플릿 형식 시험이 실패 없이 통과한다 (확인: 명령 bash tools/init-test/test-templates.sh | tail -1)

## 7. 리스크 및 고려사항
- 01이 넘기기로 한 샘플 저장소·결과(`C:\intellij\wf-init-test\fe\fixtures\`, `results-01.md`)가 없고, 01 계획서의 `--plugin-dir` 경로(`C:/intellij/workspace_workflow/…`)도 이 PC에 없다. 01의 확인 결과를 이어 쓰지 않고 2.1에서 감지·질문·알림까지 다시 확인한다. (결정 #1) (로드맵 약속: 샘플 저장소 위치와 감지 결과 — 01이 넘기지 못해 이 업무가 다시 만듦)
- 확인 결과가 기대와 다르면 원인 파일을 이 계획에서 고친다. (결정 #2) `react.md`·`typescript.md`(tv=1)와 `common.md`(tv=4)는 아직 배포되지 않았으므로 고쳐도 `tv`를 다시 올리지 않는다. 커맨드 문서·템플릿을 고쳤으면 그 항목에서 `test-templates.sh`와 해당 샘플을 다시 돌린다.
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
