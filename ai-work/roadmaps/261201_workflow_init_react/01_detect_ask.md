# 01 감지·질문·연동

| 항목 | 내용 |
|------|------|
| 로드맵 | `ai-work/roadmaps/261201_workflow_init_react/README.md` |

> 로드맵 업무 파일이다. 계획서는 `/workflow:workflow-plan @<이 파일>`로 만든다. `workflow-plan`은 `요구 항목`을 계획서의 요구사항 문서로 옮기고, 나머지 섹션은 설계 근거로 읽는다. 선행 업무와 진행 상태는 로드맵 README의 `2. 업무 목록`에 있다.

## 요구 항목
1. 스택 감지 표(커맨드 2단계)에 두 행을 더한다. 탐색 제외 디렉토리는 지금과 같다. (`node_modules/`, `build/` 등) (문서 FE-05)

   | 스택 | 근거 (하나라도 있으면 감지) |
   |------|-----------------------------|
   | `react` | 루트나 하위 `package.json`의 `dependencies`·`devDependencies`·`peerDependencies`에 `react` |
   | `typescript` | `tsconfig.json`(또는 `tsconfig.*.json`)과 같은 디렉토리 아래에 앱 소스 `*.ts`·`*.tsx`가 있음. `*.d.ts`와 빌드 설정 파일(`vite.config.ts` 등)만 있으면 감지하지 않는다 |

   - `next` 의존성이 있으면 F의 알림을 넣는다.
   - 하위 `package.json`에 프론트 명령 스크립트가 있으면 J의 알림을 넣는다. 루트 `pom.xml`·`build.gradle`과 하위 `package.json` 하나뿐인 구조는 모노레포 질문(하위 두 곳 이상)에 걸리지 않는다는 것을 커맨드 문서에 적는다.
2. 스택 이름 목록(스택 토큰)은 `common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript` 순서다. 기록 파일의 `on`·`off`·`keep`도 이 순서로 쓴다. 표시 이름은 `react` React, `typescript` TypeScript다. (문서 FE-06)
3. 스택 질문(M-13)을 백엔드와 프론트엔드 두 질문으로 나눈다. AskUserQuestion은 질문당 선택지가 4개까지이고, 두 스택이 더해지면 감지된 스택이 최대 6개가 된다. (문서 FE-07)
   - 백엔드 질문: `java`, `mybatis`, `jsp`, `egov3`/`egov4` 중 감지된 것. 프론트엔드 질문: `react`, `typescript` 중 감지된 것.
   - 각 질문에 지금의 M-13 규칙을 그대로 쓴다. (2개 이상이면 multiSelect, 1개면 `깔기 (Recommended)` / `깔지 않음`, 물을 것이 없으면 그 질문을 빼기)
   - eGovFrame 3.x·4.x가 함께 보이면 그 질문이 백엔드 질문의 eGovFrame 선택지를 대신한다. 나머지 백엔드 스택 질문과 프론트엔드 질문은 그대로 묻는다.
   - 두 질문은 한 번의 AskUserQuestion 호출에 함께 넣는다. (질문은 호출당 4개까지)
4. `workflow-plan.md:200`: 규칙이 읽히는 시점을 공식 문서대로 고친다. (“맞는 파일을 Read·Write·Edit할 때 읽힌다. 새 파일은 Write가 끝난 뒤 읽힌다”) `react.md`의 적용 범위 문장(B)을 계획 단계의 규칙 선택에도 쓴다고 적는다. (문서 FE-08)
   - 참고: 적용 범위 문장 원문은 README `### 요구사항 문서` 2장 B (템플릿에 넣는 것은 로드맵 업무 02 배정, FE-01)
5. `tools/init-test/test-templates.sh`의 `names`에 `react typescript`를 더한다. (문서 FE-09)
6. 샘플 저장소 (scratchpad 밖에 둔다. README `Claude Code 확인 결과` 참고) (문서 4장)
   - Spring Boot(Maven) 루트 + `frontend/` Vite React TS: `java`·`react`·`typescript` 감지, 두 질문으로 나뉨, J의 알림
   - CRA React JS 단독(루트 `package.json`): `react`만 감지, 루트 `package.json`의 명령이 지금 규칙대로 CLAUDE.md에 들어감
   - eGovFrame 4.x + JSP + MyBatis + `frontend/` React: 백엔드 선택지 4개 + 프론트엔드 질문, 4개 제한을 넘지 않음
   - eGovFrame 3.x·4.x 혼재 + React: eGovFrame 버전 질문과 프론트엔드 질문이 함께 나옴
   - Next.js: `react` 감지와 F의 알림
   - React 없는 TS(Node 라이브러리): `typescript`만 감지. `vite.config.ts`만 있는 JS 앱은 `typescript`를 감지하지 않음
   - 다시 실행: 바뀐 것 없음, `common.md` `tv`가 오른 프로젝트는 `업데이트`를 물음
   - 이 업무가 맡는 것: 샘플 저장소를 만들고 `다시 실행`을 뺀 6개 시나리오의 감지·질문·알림을 확인한다 / 나머지: 03 02의 템플릿까지 깐 상태로 같은 시나리오를 다시 확인하고 `다시 실행` 시나리오 (로드맵 결정 #1)

## 이 업무가 기대는 것
- 공통 결정: 모든 업무가 따르는 README 공통 결정 (문서 머리 줄 `관계`, 2장 A·B·F)
  - 공통 결정: 파일 구성과 스택 이름 `react`·`typescript` (문서 2장 A) — 요구 항목 FE-06, FE-09
  - 공통 결정: `react.md` 적용 범위 문장을 계획 단계 규칙 선택에도 쓴다 (문서 2장 B) — 요구 항목 FE-08
  - 공통 결정: `next` 감지 시 Server Components 규칙이 없다는 알림 (문서 2장 F) — 요구 항목 FE-05
- 공통 결정: 명령 감지는 넓히지 않고 하위 `package.json` 프론트 명령은 알리기만 한다 (문서 2장 J) — 요구 항목 FE-05
- 전제: Claude Code memory 문서 — `paths` 중괄호 확장 지원, 맞는 파일을 Read·Write·Edit할 때 읽힘, 하위 폴더 재귀 탐색 (문서 5장)

## 다른 업무에 넘길 것
- 샘플 저장소 위치와 감지 결과 (문서 7장) — 03

## 정하지 않은 것
- `next` 알림(F)과 하위 `package.json` 프론트 명령 알림(J)의 문구와 표시 위치
- 감지 표의 `typescript` 근거에서 "빌드 설정 파일"로 볼 파일 목록
- 샘플 저장소를 둘 위치와 만드는 방법 (scratchpad 밖)
