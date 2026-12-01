# 02 템플릿

| 항목 | 내용 |
|------|------|
| 로드맵 | `ai-work/roadmaps/261201_workflow_init_react/README.md` |

> 로드맵 업무 파일이다. 계획서는 `/workflow:workflow-plan @<이 파일>`로 만든다. `workflow-plan`은 `요구 항목`을 계획서의 요구사항 문서로 옮기고, 나머지 섹션은 설계 근거로 읽는다. 선행 업무와 진행 상태는 로드맵 README의 `2. 업무 목록`에 있다.

## 요구 항목
1. `templates/init/rules/react.md`를 더한다. 파일 구성은 M-07(frontmatter → 표시 줄 → 제목 → `출처:` → 관리 문장 → 규칙 → `없앤 규칙:`)을 따르고, 관리 문장 다음에 B의 적용 범위 문장을 둔다. 규칙은 아래 초안을 바탕으로 업무 02가 문장과 ID를 정한다. 초안의 `허용`은 규칙 문장에 넣어야 하는 정당한 예외다. (문서 FE-01)

   | 절 | 규칙 초안 | 출처 (업무 02가 원문을 확인한다) |
   |----|-----------|------|
   | 렌더링 | 렌더 중에 요청 시작, DOM 변경, 구독 등록, 브라우저 저장소 쓰기를 하지 않는다. 허용: 렌더 안에서 만든 로컬 값 변경, 비어 있는 ref의 지연 초기화, 이전 렌더와 값이 달라졌을 때의 state 조정 | Rules of React: Components and Hooks must be pure, `useRef`, `useState`(storing information from previous renders), react-hooks `purity`·`refs` |
   | | 전달받은 props·state·Hook 인자를 직접 바꾸지 않고 새 객체·배열로 갱신한다. 연속 갱신이나 비동기 콜백에서 직전 state가 필요하면 `setX(prev => …)`를 쓴다 | Props and state are immutable, Queueing a Series of State Updates, react-hooks `immutability` |
   | | 컴포넌트는 `<Row />`로 렌더하고 `Row()`로 직접 부르지 않는다. Hook을 값으로 넘기지 않는다 | React calls Components and Hooks |
   | | 컴포넌트 함수 안에서 다른 컴포넌트를 정의해 JSX로 쓰지 않는다 | Preserving and Resetting State, react-hooks `static-components` |
   | | 목록 `key`는 형제 사이에서 유일하고 렌더 사이에 바뀌지 않는 값을 쓴다. 삽입·삭제·정렬·필터가 있는 목록에 index를 쓰지 않고, 렌더 중 난수로 만들지 않는다. 허용: 순서가 바뀌지 않는 고정 목록의 index | Rendering Lists |
   | Hooks·Effect | Hook은 함수 컴포넌트나 커스텀 Hook의 최상위에서 early return보다 먼저 부른다. 커스텀 Hook 이름은 `use`로 시작한다. 허용: React 19 `use`는 조건·반복 안에서 부를 수 있다 | Rules of Hooks, react-hooks `rules-of-hooks`, `use` |
   | | 의존성 배열을 쓰면 참조하는 반응형 값을 빠뜨리지 않고, `exhaustive-deps` 경고를 주석으로 끄지 않는다 | react-hooks `exhaustive-deps`, Removing Effect Dependencies |
   | | props·state로 계산할 수 있는 값은 state와 Effect로 복제하지 않고 렌더 중에 계산한다 | You Might Not Need an Effect, Choosing the State Structure, react-hooks `set-state-in-effect` |
   | | 클릭·제출이 직접 일으키는 변경 요청은 Effect가 아니라 이벤트 핸들러(또는 프로젝트의 폼 제출 경로)에서 시작한다 | You Might Not Need an Effect |
   | | Effect가 건 구독·타이머·리스너는 cleanup에서 해제한다. 조회 조건이 바뀌거나 화면을 떠난 뒤에는 이전 요청의 성공·실패 처리가 현재 화면 state를 바꾸지 않게 한다 (취소, 무시 플래그, 쿼리 라이브러리 중 하나) | Synchronizing with Effects, `useEffect`(fetching data) |
   | API | 공통 API 클라이언트나 조회·변경 Hook이 있으면 그것을 거쳐 호출한다. 컴포넌트에서 base URL·인증 헤더를 직접 만들지 않는다 | workflow 기준 |
   | | 응답을 성공으로 반영하기 전에 실패를 판정한다. `fetch`는 상태 코드(`ok`)를 확인하고, 어느 클라이언트든 API 계약에 정한 업무 실패(HTTP 200 안의 실패)를 확인한다. 본문 없는 응답(204)에 JSON 파싱을 강제하지 않는다 | Fetch 표준 `Response.ok`, axios `validateStatus`, workflow 기준 |
   | | 조회 화면은 로딩·실패·빈 결과·결과를 구분해 보여 주고, 조회 실패를 빈 목록으로 보여 주지 않는다 | workflow 기준 |
   | | 변경 요청이 처리 중이면 버튼·Enter 등 실제 제출 경로 전체에서 같은 요청을 다시 보내지 않는다 | workflow 기준 |
   | | 서버 오류 본문, 예외, 스택 트레이스를 화면에 그대로 출력하지 않는다. 허용: API 계약에 정한 사용자 메시지와 필드 오류 | COMMON-015 |
   | | 변경 요청에는 API 계약의 입력 필드만 골라 보낸다. 작성자·권한·승인 상태처럼 서버가 정하는 값을 조회 객체 spread(`{...row}`)로 함께 보내지 않는다 | COMMON-018, OWASP Mass Assignment |
   | 보안 | `dangerouslySetInnerHTML`·`innerHTML` 같은 HTML 삽입 지점에 신뢰할 수 없는 HTML을 넣을 때는 프로젝트가 정한 sanitizer를 거친 값만 넣는다 | react-dom common components, OWASP XSS(HTML Sanitization), COMMON-012 |
   | | 외부 값을 `href`·`src`·이동 주소로 쓸 때는 URL을 파싱해 허용한 스킴(`http`, `https`, 내부 경로)인지 확인한다 | OWASP XSS(URL Contexts), COMMON-042 |
   | | 브라우저 번들에 들어가는 환경 변수(`VITE_*`, `REACT_APP_*`, `envPrefix`로 정한 것)와 공개 런타임 설정에 비밀 값을 넣지 않는다 | Vite Env Variables and Modes, CRA Adding Custom Environment Variables, COMMON-014 |
   | | G의 토큰 저장 규칙 | OWASP HTML5 Security(Local Storage), OWASP Session Management |
   | | 세션 쿠키로 인증하면 변경 요청에 서버가 정한 방식으로 CSRF 토큰을 보낸다. 헤더 이름·토큰 발급 방식은 프로젝트 설정을 따른다 | Spring Security CSRF(JavaScript Applications), COMMON-017 |
   | | 보호 화면은 기존 라우트 가드에 연결하고 401·403 응답을 처리한다. 가드·메뉴 숨김을 권한 확인으로 여기지 않는다 | COMMON-016 |
   | | 브라우저 콘솔·오류 수집 도구에 토큰, 개인정보, 요청·응답 전체를 남기지 않는다 | COMMON-020·023, OWASP Logging |
   | 접근성 | 이동은 링크(라우터 링크 컴포넌트 포함), 동작은 `button`으로 만들고 클릭 가능한 `div`를 쓰지 않는다. 아이콘만 있는 버튼과 의미 있는 이미지에 대체 텍스트를 준다 | KWCAG 2.2, WCAG 2.2(H91), jsx-a11y |
   | | 입력에 레이블을 연결하고, 오류 메시지를 그 입력과 연결한다. 초점이 옮겨지지 않는 주요 상태 변화(저장 결과, 검색 건수)가 보조 기술에 전달되게 한다 | KWCAG 2.2, WCAG 2.2(4.1.3 Status Messages), jsx-a11y |
   | 관례 | 상태 관리·스타일링·라우팅·폼·데이터 조회는 같은 앱이 쓰는 방식을 따른다. 의존성은 계획에 있는 것만 더하고, lock 파일에 맞는 패키지 매니저를 쓰며 다른 도구의 lock 파일을 만들지 않는다 | workflow 기준 |
   | | 검사를 통과시키려고 ESLint 규칙을 끄거나 완화하지 않는다 (`eslint-disable` 주석 포함). 필요한 예외는 범위와 이유를 남긴다 | workflow 기준 |

2. `templates/init/rules/typescript.md`를 더한다. 규칙 초안: (문서 FE-02)

   | 규칙 초안 | 출처 |
   |-----------|------|
   | 외부 데이터(API 응답, 브라우저 저장소, URL 파라미터)는 공통 경계에서 스키마나 타입 가드로 확인한 뒤 쓴다. `as`, `any`, `!`로 확인을 대신하지 않는다. 이미 확인한 경계의 결과는 다시 확인하지 않는다 | TS Handbook(Narrowing, Type Assertions, Non-null Assertion), Google TS Style Guide(`any`, assertions) |
   | `@ts-ignore`·`@ts-nocheck`를 쓰지 않는다. 꼭 필요하면 `@ts-expect-error`에 이유를 적는다 | typescript-eslint `ban-ts-comment` 기본 설정, TS 3.9 릴리스 노트. Google 가이드는 `@ts-expect-error`도 금지하므로, 그와 다른 선택이라는 것을 README 출처 표에 적는다 |
   | `tsconfig`에 켜져 있는 검사 옵션(`strict` 계열)을 끄거나 완화하지 않는다. 꺼져 있는 옵션을 켜라고 요구하지 않는다 | TSConfig Reference(`strict`) |
   | Promise를 버리지 않는다. `await`, `return`, `.catch` 중 하나로 처리한다. `void`만 붙이면 처리한 것이 아니다 | typescript-eslint `no-floating-promises` |

   - 참고: README 출처 표에 적는 것은 FE-11 (로드맵 업무 03 배정)
3. 두 템플릿에 넣지 않는 것 (업무 02가 다시 넣지 않는다) (문서 FE-03)
   - 포맷(따옴표, 세미콜론, import 순서): Prettier·ESLint의 몫이다.
   - 취향 문제: `type`과 `interface`, default export, 파일당 컴포넌트 수.
   - 새 파일의 함수 컴포넌트 강제, PascalCase 독립 규칙, 제어 입력 `value` 규칙, `role="status"` 지정, `memo`·`useCallback` 일괄 적용: AI가 거의 틀리지 않거나 다른 규칙에 들어간다.
   - export 함수 반환 타입 명시: Google TS Style Guide는 작성자 재량으로 둔다.
   - enum/union 선택값: 조건 렌더링이 없는 복사 방식과 맞지 않는다.
   - 페이지 번호(0/1 기준)·날짜 시간대 계약, 인증이 필요한 파일 다운로드: 실제로 나는 버그지만 API 계약 문서가 있어야 판정된다. 필요해지면 다시 다룬다.
   - Server Components, `'use client'`, React Compiler 전제 규칙 (E, F).
4. `common.md`의 COMMON-002 파일 목록에 `react.md`, `typescript.md`를 더하고 `tv`를 올린다. (문서 FE-04)
5. React 버전: React 16.8~19에서 모두 맞는 문장으로 쓴다. React 19 전용 기능(`use`, `ref` prop, `useActionState`)을 쓰라고 요구하지 않는다. Hook 규칙에는 `use`가 조건 안에서 불릴 수 있다는 예외만 적는다. React Compiler를 전제로 한 규칙은 두지 않는다. (문서 2장 E)
6. 토큰 저장: 토큰·세션 ID를 `localStorage`·`sessionStorage`에 쓰는 코드나 저장 키를 **새로** 추가하지 않는다. 기존 인증 흐름은 공통 인증 모듈을 불러 쓰면 통과다. 기존 저장 로직을 바꿔야 하면 `project.md`에 규칙 ID로 예외를 적는다. (기존 JWT 구조를 깨지 않으면서 diff로 판정할 수 있게) (문서 2장 G)
7. 프로젝트마다 다른 것: 상태 관리·스타일링·라우팅·폼·데이터 조회 라이브러리, 폴더 구조는 고르지 않는다. “같은 앱이 이미 쓰는 방식을 따른다” 한 규칙으로 둔다. 선택값으로 만들지 않는다. (조건 렌더링이 없는 복사 방식이다) (문서 2장 H)
8. 템플릿: `bash tools/init-test/test-templates.sh` 통과 (100줄 이내, LF, 표시 줄, `paths` 따옴표, ID 접두어 `REACT-`·`TYPESCRIPT-`, ID 중복 없음). (문서 4장)
   - 참고: `test-templates.sh`의 `names`에 `react typescript`를 더하는 것은 FE-09 (로드맵 업무 01 배정)
9. 확인하지 못한 것 (업무 02가 원문을 확인한다): (문서 5장)
   - 디지털포용법의 조문 번호(Codex가 제19·21·22조로 제시)
   - `sessionStorage`까지 토큰 저장을 금지하는 OWASP Session Management Cheat Sheet의 문장
   - react-dom common components의 `dangerouslySetInnerHTML` 경고 원문(가져온 페이지가 잘림)
   - Vite 공식 React TS 템플릿의 `build` 스크립트(`tsc -b && vite build`)

## 이 업무가 기대는 것
- 공통 결정: 모든 업무가 따르는 README 공통 결정 (문서 머리 줄 `관계`, 2장 A·B·F)
  - 공통 결정: `react.md`·`typescript.md`로 나누고 ID 접두어 `REACT-`·`TYPESCRIPT-` (문서 2장 A) — 요구 항목 FE-01, FE-02
  - 공통 결정: `react.md` `paths`는 `**/*.{js,jsx,ts,tsx}`, 본문 첫머리에 적용 범위 문장 (문서 2장 B) — 요구 항목 FE-01
  - 공통 결정: Server Components를 다루지 않는다 (문서 2장 F) — 요구 항목 FE-03
- 공통 결정: `typescript.md` `paths`는 `**/*.{ts,tsx,mts,cts}` (문서 2장 C) — 요구 항목 FE-02
- 공통 결정: 규칙 수 `react.md` 27개 안팎·`typescript.md` 4개, 린트 규칙 이름을 출처 괄호에 (문서 2장 D) — 요구 항목 FE-01, FE-02
- 공통 결정: 접근성 출처는 KWCAG 2.2·WCAG 2.2, 인증 대상 문장은 쓰지 않는다 (문서 2장 I) — 요구 항목 FE-01
- 전제: react.dev — Rendering Lists(index key는 순서가 바뀌지 않는 목록에 허용, 렌더 중 난수 key 금지), Components and Hooks must be pure(로컬 변경·지연 초기화 허용), You Might Not Need an Effect(파생 값은 렌더 중 계산, 렌더 중 state 조정 패턴, 응답 경쟁은 cleanup으로), Component(새 코드는 함수 컴포넌트 권장, Error Boundary는 클래스), eslint-plugin-react-hooks(`recommended`에 17개 규칙, Compiler 진단 포함), React Compiler(17·18·19 지원) (문서 5장)
- 전제: Google TypeScript Style Guide — 반환 타입은 작성자 재량, `any` 대신 `unknown`, `as`·`!`는 unsafe, `@ts-ignore`·`@ts-expect-error`·`@ts-nocheck` 모두 금지(단위 테스트의 `@ts-expect-error` 예외) (문서 5장)
- 전제: typescript-eslint — `ban-ts-comment`는 `recommended`에서 `@ts-expect-error`를 이유와 함께 허용, `no-floating-promises`는 `recommended-type-checked`이고 타입 정보가 필요 (문서 5장)
- 전제: Claude Code memory 문서 — `paths` 중괄호 확장 지원, 맞는 파일을 Read·Write·Edit할 때 읽힘, 하위 폴더 재귀 탐색 (문서 5장)
- 전제: Vite — 변환만 하고 타입 검사를 하지 않음(`tsc --noEmit` 권장), `VITE_*`는 번들에 들어가므로 비밀 값 금지 (문서 5장)
- 전제: OWASP HTML5 Security Cheat Sheet — “Do not store session identifiers in local storage” (문서 5장)
- 전제: axios — 기본 `validateStatus`는 2xx 밖을 reject (문서 5장)
- 전제: 디지털포용법 — 2026-01-22 시행, 지능정보화 기본법의 접근성 품질인증 규정을 옮겨 옴. 품질인증 심사기준은 KWCAG 2.2 (문서 5장)
- 전제: “SI 프로젝트에 JWT `localStorage` 저장이 흔하다”는 측정하지 않은 경험칙이다. G는 이 전제가 틀려도 성립하게 썼다. (문서 5장)

## 다른 업무에 넘길 것
- 규칙 ID별 출처 확인 결과(URL, 확인 날짜, 근거 절) (문서 7장) — 03
- `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과 (다시 실행 시나리오와 Claude Code 확인에 씀) (로드맵 결정 #1) — 03

## 정하지 않은 것
- 규칙 문장과 ID, 초안 행을 규칙으로 나누거나 합치는 방법 (FE-01이 업무 02에 맡김)
- 출처 확인 결과를 03에 넘길 형식과 둘 곳
- 확인하지 못한 출처가 원문과 다를 때 규칙 초안을 고칠 범위
