# 03 확인·배포

| 항목 | 내용 |
|------|------|
| 로드맵 | `ai-work/roadmaps/261201_workflow_init_react/README.md` |

> 로드맵 업무 파일이다. 계획서는 `/workflow:workflow-plan @<이 파일>`로 만든다. `workflow-plan`은 `요구 항목`을 계획서의 요구사항 문서로 옮기고, 나머지 섹션은 설계 근거로 읽는다. 선행 업무와 진행 상태는 로드맵 README의 `2. 업무 목록`에 있다.

## 요구 항목
1. 버전을 1.16.0으로 올린다. (`plugin.json`, marketplace 두 곳) CHANGELOG에 절을 추가한다. `common.md`의 `tv`가 오르므로 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다는 것을 적는다. (문서 FE-10)
2. README를 갱신한다: 지원 스택과 공통 규칙 파일 수(7 → 9), TypeScript 미지원 문구, 규칙 ID별 출처 표(두 파일), `paths` 규칙이 읽히는 시점. `QUICKSTART.md:70`도 확인한다. (문서 FE-11)
   - 참고: FE-02 표의 `@ts-expect-error` 행 — Google 가이드와 다른 선택이라는 것을 README 출처 표에 적는다 (로드맵 업무 02 배정)
3. 요구사항 문서를 이 결정에 맞춘다. (문서 FE-12)
   - `workflow-init-mvp.md` M-13의 “최대 4개라 질문 하나로 된다”에 이 문서의 FE-07을 가리키는 줄을 더한다. 8장 1.11 행의 `typescript`를 이 문서로 옮겼다고 적는다.
   - `workflow-init.md:278`의 `typescript.md` 행에서 반환 타입 명시와 enum/union 선택값을 빼고 이 문서를 가리킨다.
4. 샘플 저장소 (scratchpad 밖에 둔다. README `Claude Code 확인 결과` 참고) (문서 4장)
   - Spring Boot(Maven) 루트 + `frontend/` Vite React TS: `java`·`react`·`typescript` 감지, 두 질문으로 나뉨, J의 알림
   - CRA React JS 단독(루트 `package.json`): `react`만 감지, 루트 `package.json`의 명령이 지금 규칙대로 CLAUDE.md에 들어감
   - eGovFrame 4.x + JSP + MyBatis + `frontend/` React: 백엔드 선택지 4개 + 프론트엔드 질문, 4개 제한을 넘지 않음
   - eGovFrame 3.x·4.x 혼재 + React: eGovFrame 버전 질문과 프론트엔드 질문이 함께 나옴
   - Next.js: `react` 감지와 F의 알림
   - React 없는 TS(Node 라이브러리): `typescript`만 감지. `vite.config.ts`만 있는 JS 앱은 `typescript`를 감지하지 않음
   - 다시 실행: 바뀐 것 없음, `common.md` `tv`가 오른 프로젝트는 `업데이트`를 물음
   - 이 업무가 맡는 것: 02의 템플릿까지 깐 상태로 6개 시나리오를 다시 확인하고 `다시 실행` 시나리오를 확인한다 / 나머지: 01 샘플 저장소를 만들고 `다시 실행`을 뺀 6개 시나리오의 감지·질문·알림 확인 (로드맵 결정 #1)
5. Claude Code 확인 (새 세션, README 표에 결과 추가): CRA `.js` 컴포넌트를 Read하면 `react.md`가 들어옴, JSX 없는 `.ts` API 모듈을 Read하면 `react.md`·`typescript.md`가 들어옴, 새 `.tsx`의 첫 Write 전에 COMMON-002로 두 파일을 읽음, JSP·jQuery `.js`가 섞인 저장소에서 `react.md`가 들어와도 적용 범위 문장대로 그 파일에 React 규칙을 적용하지 않음. (문서 4장)

## 이 업무가 기대는 것
- 01: 샘플 저장소 위치와 감지 결과 (문서 7장)
- 02: 규칙 ID별 출처 확인 결과(URL, 확인 날짜, 근거 절) (문서 7장)
- 02: `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과 (다시 실행 시나리오와 Claude Code 확인에 씀) (로드맵 결정 #1)
- 공통 결정: 모든 업무가 따르는 README 공통 결정 (문서 머리 줄 `관계`, 2장 A·B·F)
  - 공통 결정: `workflow-init.md`의 `typescript.md` 계획(R-37)을 이 문서로 바꾼다 (문서 머리 줄 `관계`) — 요구 항목 FE-12
  - 공통 결정: 공통 규칙 파일이 `react.md`·`typescript.md`로 2개 늘어난다 (문서 2장 A) — 요구 항목 FE-11
  - 공통 결정: `react.md` 적용 범위 문장 (문서 2장 B) — 요구 항목 Claude Code 확인(4장)
  - 공통 결정: `next` 감지 시 알림 (문서 2장 F) — 요구 항목 4장 샘플 저장소의 Next.js 시나리오
- 공통 결정: `typescript.md` `paths`는 `**/*.{ts,tsx,mts,cts}` (문서 2장 C) — 요구 항목 Claude Code 확인(4장)
- 공통 결정: 린트가 검사하는 규칙도 두고 출처 괄호에 린트 규칙 이름을 적는다 (문서 2장 D) — 요구 항목 FE-11
- 공통 결정: 접근성 출처는 KWCAG 2.2·WCAG 2.2 (문서 2장 I) — 요구 항목 FE-11
- 공통 결정: 명령 감지는 넓히지 않고 하위 `package.json` 프론트 명령은 알리기만 한다 (문서 2장 J) — 요구 항목 4장 샘플 저장소의 첫 시나리오
- 전제: Claude Code memory 문서 — `paths` 중괄호 확장 지원, 맞는 파일을 Read·Write·Edit할 때 읽힘, 하위 폴더 재귀 탐색 (문서 5장)

## 다른 업무에 넘길 것
없음

## 정하지 않은 것
- CHANGELOG 1.16.0 절과 README `Claude Code 확인 결과` 표에 쓸 문구
- `QUICKSTART.md:70`을 고칠지와 문구
- 샘플 시나리오·Claude Code 확인 결과가 기대와 다를 때 01·02로 되돌릴 범위
