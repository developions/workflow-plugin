# workflow-init React·TypeScript 규칙 (1.16.0)

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-01 00:24:41 |
| 작업 브랜치 | `feat/workflow-init-react` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 완료 |
| 전체진행률 | 100% (3/3) |
| 최종 갱신 | 2026-12-01 14:06:08 |

> **로드맵 관리 규칙** — 이 로드맵으로 작업하는 사람과 AI는 아래를 지킨다.
> - 업무 하나가 업무 파일 하나, 작업계획서 하나다. 업무 계획서는 `/workflow:workflow-plan @<업무 파일>`로 만든다. 로드맵은 요구사항과 업무 순서만 다루고, 설계(설계안 비교, DB·API·화면 정의, 작업항목)는 업무 계획서에서 한다.
> - 상단 표의 `이슈`는 이 로드맵 전체에 해당하는 이슈 트래커 키와 URL이다. 없으면 `-`. 업무 계획서는 자기 이슈를 따로 받지 않았으면 이 값을 이어받는다. 키가 있으면 로드맵 파일 커밋의 메시지 본문 끝 `Roadmap:` 줄 바로 앞에 `Refs: <키>` 줄을 넣는다.
> - 이 로드맵의 업무 계획서는 모두 상단 표의 `작업 브랜치`에서 진행하고 `커밋 방식`을 따른다. 작업 브랜치를 바꾸면 표의 값을 고치고 `5. 작업 이력`에 구분 `변경`으로 남긴다.
> - `2. 업무 목록`의 `상태`는 `대기`(계획서 없음) / `진행`(계획서가 있고 완료가 아님) / `완료`(계획서 작업상태가 `완료`) / `취소 (<사유>)` 중 하나다.
>   - `workflow-plan`이 업무 파일로 계획서를 만들면 그 행의 `계획서` 칸에 경로를 쓰고 `진행`으로 바꾼다.
>   - 계획서 작업상태가 `완료`가 되면(`workflow-do` 종료 처리, `workflow-usecase-do`의 원본 계획서 반영) `완료`로 바꾼다. `완료`였던 계획서에 항목이 추가되어 `완료`가 아니게 되면 `진행`으로 되돌린다.
>   - 상태를 바꾸면 `5. 작업 이력`에 구분 `업무 진행` 또는 `업무 완료`로 한 행을 남긴다. (예: `02 진행 — ai-work/plans/261125/091500_login.md`)
> - 상태를 바꿀 때마다 상단 표의 작업상태·전체진행률·최종 갱신을 함께 고친다. 전체진행률 = `완료` 업무 수 ÷ `취소`를 뺀 업무 수 × 100, 소수점 버림. `40% (2/5)`처럼 개수를 함께 쓴다. 작업상태: 대기(`진행`·`완료` 업무 0개) / 완료(`취소`를 뺀 모든 업무가 `완료`) / 진행(그 외).
> - 업무 번호(`01`)는 계획서와 커밋이 가리키므로 바꾸지 않는다. 새 업무는 취소된 것을 포함한 가장 큰 번호의 다음 번호를 쓴다. 진행 순서는 번호가 아니라 표의 행 순서와 `선행`이다.
> - 업무를 취소할 때는 행과 파일을 지우지 않고 `상태`를 `취소 (<사유>)`로 바꾼다. 병합은 남길 업무의 번호를 유지하고 나머지를 `취소 (→ 02로 병합)`으로 바꾼다. 분할은 원래 번호를 가장 가까운 부분에 남기고 나머지에 새 번호를 붙인다. `진행`·`완료` 업무는 분할·병합·취소하지 않는다. (그 계획서가 이미 그 범위로 진행되고 있다) 바꿀 내용은 새 업무로 추가한다.
> - 계획서가 있는 업무의 업무 파일을 고쳐도 계획서는 따라 바뀌지 않는다. `/workflow:workflow-do @<계획서> 업무 파일 반영: <변경 요약>`으로 계획서에 반영한다. (`업무 파일 반영:`은 고정 문구다. `workflow-do`가 이 문구를 보고 업무 파일의 바뀐 내용 전체를 읽어 계획서와 맞춘다)
> - `3. 공통 결정 · 업무 간 약속`은 업무 계획서가 따르는 기준이다. 업무 계획서에서 다르게 하기로 했으면 `/workflow:workflow-roadmap @<이 파일> <변경 내용>`으로 이 로드맵을 고친다.
>
> **결정 · 이력 기록 규칙** — 두 표 모두 행을 추가만 하고, 기존 행은 고치거나 지우지 않는다.
> - `4. 결정 사항`: `workflow-roadmap`이 사용자에게 물어 답을 받을 때마다 한 행을 추가한다. (업무 계획서를 만들거나 구현하면서 받은 답은 그 계획서에 남긴다) `선택지`에는 제시한 선택지를 모두 쓰고 추천안에 `(추천)`을 붙인다. 사용자가 직접 입력한 답은 `선택`에 원문 그대로 쓴다.
> - 질문의 답이 아니라 사용자가 대화창에 직접 준 지시·정정, 커맨드 인자로 준 수정 지시도 한 행으로 남긴다. `단계`는 `roadmap · 대화 지시`, `질문`·`선택지`는 `-`, `선택`에는 지시 원문(길면 요약하고 `(요약)` 표시), `비고`에는 반영한 곳을 쓴다.
> - 결정이 바뀌면 새 행을 추가하고 `비고`에 `#n 변경`을 쓴다. 기록이 잘못됐으면 새 행을 추가하고 `비고`에 `#n 정정`을 쓴다.
> - 지금 정하지 못한 사항 중 한 업무 안에서 끝나는 것은 그 업무 파일의 `정하지 않은 것`에 쓴다. (업무 계획서를 만들 때 묻는다) 여러 업무에 걸치는 것은 그 자리에 `(미결)`을 붙인다. `workflow-roadmap`을 수정 지시와 함께 실행하면(`/workflow:workflow-roadmap @<이 파일> 미결 확정`) 묻는다. 현황만 볼 때는 묻지 않고 건수와 위치만 알린다.
> - 표 칸 안의 `|`는 `\|`로 쓴다. (그대로 쓰면 표가 깨진다)
> - **민감정보**: 이 문서와 업무 파일 어디에도(요구사항 원문, 결정·이력 표 포함) 비밀번호·API 키·토큰·개인 키, 계정이 든 접속 문자열, 실제 개인정보(주민등록번호·전화번호·이메일·주소 등), 실제 고객·운영 데이터를 쓰지 않는다. 원문을 옮길 때도 그 값만 `<민감정보: 종류>`로 바꾸고 나머지는 그대로 둔다. (예: `관리자 비밀번호를 <민감정보: 비밀번호>로 초기화`) 지어낸 예시 값, 역할 이름, 형식 설명(`010-XXXX-XXXX`)은 해당하지 않는다.
> - `5. 작업 이력`: 구분은 `로드맵` · `변경` · `업무 진행` · `업무 완료` 중 하나를 쓴다.

## 1. 요구사항
> @ai-work/requirements/workflow-init-react.md

- workflow 플러그인 1.16.0: `workflow-init`에 `react.md`·`typescript.md` 규칙 템플릿을 더하고, 스택 감지·질문·`workflow-plan` 연동을 거기에 맞춘 뒤 배포한다.
- 문서 7장의 분할(01 감지·질문·연동, 02 템플릿, 03 확인·배포)을 따른다. 업무 번호는 문서와 같다. 4장 샘플 저장소의 `다시 실행` 시나리오는 02가 올리는 `tv`에 기대므로 01이 아니라 03이 맡는다. (결정 #1)
- 01과 02는 서로 기대지 않아 어느 순서로 해도 된다. 03은 01, 02가 끝난 뒤 한다. (문서 7장)
- 문서 머리 줄과 2장 J가 가리키는 `8장`은 문서에 없다. 다음 단계는 6장 `뺀 것과 다음 단계`에 있다.

### 요구사항 문서
`ai-work/requirements/workflow-init-react.md` (2026-12-01 00:23:08에 읽음, 커밋 `765716b`)

- 관계: [workflow-init-mvp.md](workflow-init-mvp.md)의 복사 방식(A~E)을 그대로 따른다. 최종 목표 문서 [workflow-init.md](workflow-init.md)의 `typescript.md` 계획(R-37)을 이 문서로 바꾼다. (8장) — 공통 결정 (01, 02, 03), 계획 교체는 03 (FE-12)

**1. 목적**
— 배경 (옮기지 않음)

**2. 정해진 방향**

| # | 사항 | 결정 |
|---|------|------|
| A | 파일 구성 | `react.md`와 `typescript.md`로 나눈다. React 규칙은 JS로 쓴 React에도, TS 규칙은 React 없는 TS에도 적용되기 때문이다. 규칙 ID 접두어는 파일 이름을 따라 `REACT-`, `TYPESCRIPT-`다. (`test-templates.sh`가 파일 이름으로 접두어를 검사한다) — 공통 결정 (01, 02, 03) |
| B | `react.md`의 `paths` | `**/*.{js,jsx,ts,tsx}`로 넓게 둔다. CRA는 `.js`에 JSX를 쓰고, API 클라이언트·커스텀 Hook은 JSX 없는 `.js`·`.ts`에 있다. 확장자만으로 React 소스를 가를 수 없으므로, 본문 첫머리에 적용 범위 문장(“React를 의존성으로 선언한 앱 패키지의 소스에 적용한다. JSP 화면용 스크립트, 빌드·도구 설정 파일에는 적용하지 않는다”)을 둔다. 좁은 glob과 COMMON-002의 명시적 읽기를 쓰는 안은 CRA `.js`와 JSX 없는 모듈이 빠져 버렸다. — 공통 결정 (01, 02, 03), 구현 01, 02 |
| C | `typescript.md`의 `paths` | `**/*.{ts,tsx,mts,cts}` (최종 목표 문서 `workflow-init.md:168`과 같다) — 공통 결정 (02, 03), 구현 02 |
| D | 규칙 수 | `react.md` 27개 안팎, `typescript.md` 4개. 100줄 제한(M-10) 안에 든다. 린트가 검사하는 규칙도 빼지 않고 출처 괄호에 린트 규칙 이름을 적는다. (최종 목표 문서 R-14와 같다. 린트가 없는 프로젝트에서도 기준이 남는다) — 공통 결정 (02, 03), 구현 02 |
| E | React 버전 | React 16.8~19에서 모두 맞는 문장으로 쓴다. React 19 전용 기능(`use`, `ref` prop, `useActionState`)을 쓰라고 요구하지 않는다. Hook 규칙에는 `use`가 조건 안에서 불릴 수 있다는 예외만 적는다. React Compiler를 전제로 한 규칙은 두지 않는다. — 02 |
| F | Server Components | 다루지 않는다. `next` 의존성이 감지되면 `react.md`는 깔되 `Next.js·Server Components 전용 규칙은 없다`를 알린다. (eGovFrame 5.x 알림과 같은 방식) — 공통 결정 (01, 02, 03), 구현 01 |
| G | 토큰 저장 | 토큰·세션 ID를 `localStorage`·`sessionStorage`에 쓰는 코드나 저장 키를 **새로** 추가하지 않는다. 기존 인증 흐름은 공통 인증 모듈을 불러 쓰면 통과다. 기존 저장 로직을 바꿔야 하면 `project.md`에 규칙 ID로 예외를 적는다. (기존 JWT 구조를 깨지 않으면서 diff로 판정할 수 있게) — 02 |
| H | 프로젝트마다 다른 것 | 상태 관리·스타일링·라우팅·폼·데이터 조회 라이브러리, 폴더 구조는 고르지 않는다. “같은 앱이 이미 쓰는 방식을 따른다” 한 규칙으로 둔다. 선택값으로 만들지 않는다. (조건 렌더링이 없는 복사 방식이다) — 02 |
| I | 접근성 출처 | KWCAG 2.2와 WCAG 2.2를 출처로 쓴다. “공공 프로젝트는 인증 대상”이라는 문장은 규칙에 쓰지 않는다. 법이 요구하는 것은 접근성 보장이고, 인증 취득은 사업별 제안요청서·계약이 정한다. — 공통 결정 (02, 03), 구현 02 |
| J | 명령 감지 | **이번에 넓히지 않는다.** 루트 `package.json`만 읽는 지금 방식을 유지한다. 하위 디렉토리(`frontend/` 등)의 `package.json`에 `build`·`test`·`lint`·`typecheck` 스크립트가 있으면 CLAUDE.md에 넣지 않고 알리기만 한다. 하위 프론트 명령과 `typecheck` 감지는 다음 릴리스에서 다룬다. (8장) — 공통 결정 (01, 03), 구현 01 |

**3. 요구 항목**

**3.1 템플릿**

- FE-01. `templates/init/rules/react.md`를 더한다. 파일 구성은 M-07(frontmatter → 표시 줄 → 제목 → `출처:` → 관리 문장 → 규칙 → `없앤 규칙:`)을 따르고, 관리 문장 다음에 B의 적용 범위 문장을 둔다. 규칙은 아래 초안을 바탕으로 업무 02가 문장과 ID를 정한다. 초안의 `허용`은 규칙 문장에 넣어야 하는 정당한 예외다. — 02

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

- FE-02. `templates/init/rules/typescript.md`를 더한다. 규칙 초안: — 02

  | 규칙 초안 | 출처 |
  |-----------|------|
  | 외부 데이터(API 응답, 브라우저 저장소, URL 파라미터)는 공통 경계에서 스키마나 타입 가드로 확인한 뒤 쓴다. `as`, `any`, `!`로 확인을 대신하지 않는다. 이미 확인한 경계의 결과는 다시 확인하지 않는다 | TS Handbook(Narrowing, Type Assertions, Non-null Assertion), Google TS Style Guide(`any`, assertions) |
  | `@ts-ignore`·`@ts-nocheck`를 쓰지 않는다. 꼭 필요하면 `@ts-expect-error`에 이유를 적는다 | typescript-eslint `ban-ts-comment` 기본 설정, TS 3.9 릴리스 노트. Google 가이드는 `@ts-expect-error`도 금지하므로, 그와 다른 선택이라는 것을 README 출처 표에 적는다 |
  | `tsconfig`에 켜져 있는 검사 옵션(`strict` 계열)을 끄거나 완화하지 않는다. 꺼져 있는 옵션을 켜라고 요구하지 않는다 | TSConfig Reference(`strict`) |
  | Promise를 버리지 않는다. `await`, `return`, `.catch` 중 하나로 처리한다. `void`만 붙이면 처리한 것이 아니다 | typescript-eslint `no-floating-promises` |

- FE-03. 두 템플릿에 넣지 않는 것 (업무 02가 다시 넣지 않는다) — 02
  - 포맷(따옴표, 세미콜론, import 순서): Prettier·ESLint의 몫이다.
  - 취향 문제: `type`과 `interface`, default export, 파일당 컴포넌트 수.
  - 새 파일의 함수 컴포넌트 강제, PascalCase 독립 규칙, 제어 입력 `value` 규칙, `role="status"` 지정, `memo`·`useCallback` 일괄 적용: AI가 거의 틀리지 않거나 다른 규칙에 들어간다.
  - export 함수 반환 타입 명시: Google TS Style Guide는 작성자 재량으로 둔다.
  - enum/union 선택값: 조건 렌더링이 없는 복사 방식과 맞지 않는다.
  - 페이지 번호(0/1 기준)·날짜 시간대 계약, 인증이 필요한 파일 다운로드: 실제로 나는 버그지만 API 계약 문서가 있어야 판정된다. 필요해지면 다시 다룬다.
  - Server Components, `'use client'`, React Compiler 전제 규칙 (E, F).
- FE-04. `common.md`의 COMMON-002 파일 목록에 `react.md`, `typescript.md`를 더하고 `tv`를 올린다. — 02

**3.2 감지**

- FE-05. 스택 감지 표(커맨드 2단계)에 두 행을 더한다. 탐색 제외 디렉토리는 지금과 같다. (`node_modules/`, `build/` 등) — 01

  | 스택 | 근거 (하나라도 있으면 감지) |
  |------|-----------------------------|
  | `react` | 루트나 하위 `package.json`의 `dependencies`·`devDependencies`·`peerDependencies`에 `react` |
  | `typescript` | `tsconfig.json`(또는 `tsconfig.*.json`)과 같은 디렉토리 아래에 앱 소스 `*.ts`·`*.tsx`가 있음. `*.d.ts`와 빌드 설정 파일(`vite.config.ts` 등)만 있으면 감지하지 않는다 |

  - `next` 의존성이 있으면 F의 알림을 넣는다.
  - 하위 `package.json`에 프론트 명령 스크립트가 있으면 J의 알림을 넣는다. 루트 `pom.xml`·`build.gradle`과 하위 `package.json` 하나뿐인 구조는 모노레포 질문(하위 두 곳 이상)에 걸리지 않는다는 것을 커맨드 문서에 적는다.
- FE-06. 스택 이름 목록(스택 토큰)은 `common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript` 순서다. 기록 파일의 `on`·`off`·`keep`도 이 순서로 쓴다. 표시 이름은 `react` React, `typescript` TypeScript다. — 01

**3.3 질문**

- FE-07. 스택 질문(M-13)을 백엔드와 프론트엔드 두 질문으로 나눈다. AskUserQuestion은 질문당 선택지가 4개까지이고, 두 스택이 더해지면 감지된 스택이 최대 6개가 된다. — 01
  - 백엔드 질문: `java`, `mybatis`, `jsp`, `egov3`/`egov4` 중 감지된 것. 프론트엔드 질문: `react`, `typescript` 중 감지된 것.
  - 각 질문에 지금의 M-13 규칙을 그대로 쓴다. (2개 이상이면 multiSelect, 1개면 `깔기 (Recommended)` / `깔지 않음`, 물을 것이 없으면 그 질문을 빼기)
  - eGovFrame 3.x·4.x가 함께 보이면 그 질문이 백엔드 질문의 eGovFrame 선택지를 대신한다. 나머지 백엔드 스택 질문과 프론트엔드 질문은 그대로 묻는다.
  - 두 질문은 한 번의 AskUserQuestion 호출에 함께 넣는다. (질문은 호출당 4개까지)

**3.4 연동**

- FE-08. `workflow-plan.md:200`: 규칙이 읽히는 시점을 공식 문서대로 고친다. (“맞는 파일을 Read·Write·Edit할 때 읽힌다. 새 파일은 Write가 끝난 뒤 읽힌다”) `react.md`의 적용 범위 문장(B)을 계획 단계의 규칙 선택에도 쓴다고 적는다. — 01
- FE-09. `tools/init-test/test-templates.sh`의 `names`에 `react typescript`를 더한다. — 01

**3.5 배포**

- FE-10. 버전을 1.16.0으로 올린다. (`plugin.json`, marketplace 두 곳) CHANGELOG에 절을 추가한다. `common.md`의 `tv`가 오르므로 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다는 것을 적는다. — 03
- FE-11. README를 갱신한다: 지원 스택과 공통 규칙 파일 수(7 → 9), TypeScript 미지원 문구, 규칙 ID별 출처 표(두 파일), `paths` 규칙이 읽히는 시점. `QUICKSTART.md:70`도 확인한다. — 03
- FE-12. 요구사항 문서를 이 결정에 맞춘다. — 03
  - `workflow-init-mvp.md` M-13의 “최대 4개라 질문 하나로 된다”에 이 문서의 FE-07을 가리키는 줄을 더한다. 8장 1.11 행의 `typescript`를 이 문서로 옮겼다고 적는다.
  - `workflow-init.md:278`의 `typescript.md` 행에서 반환 타입 명시와 enum/union 선택값을 빼고 이 문서를 가리킨다.

**4. 테스트**

- 템플릿: `bash tools/init-test/test-templates.sh` 통과 (100줄 이내, LF, 표시 줄, `paths` 따옴표, ID 접두어 `REACT-`·`TYPESCRIPT-`, ID 중복 없음). — 02
- 샘플 저장소 (scratchpad 밖에 둔다. README `Claude Code 확인 결과` 참고) — 01, 03 (나눔, 결정 #1)
  - Spring Boot(Maven) 루트 + `frontend/` Vite React TS: `java`·`react`·`typescript` 감지, 두 질문으로 나뉨, J의 알림
  - CRA React JS 단독(루트 `package.json`): `react`만 감지, 루트 `package.json`의 명령이 지금 규칙대로 CLAUDE.md에 들어감
  - eGovFrame 4.x + JSP + MyBatis + `frontend/` React: 백엔드 선택지 4개 + 프론트엔드 질문, 4개 제한을 넘지 않음
  - eGovFrame 3.x·4.x 혼재 + React: eGovFrame 버전 질문과 프론트엔드 질문이 함께 나옴
  - Next.js: `react` 감지와 F의 알림
  - React 없는 TS(Node 라이브러리): `typescript`만 감지. `vite.config.ts`만 있는 JS 앱은 `typescript`를 감지하지 않음
  - 다시 실행: 바뀐 것 없음, `common.md` `tv`가 오른 프로젝트는 `업데이트`를 물음
- Claude Code 확인 (새 세션, README 표에 결과 추가): CRA `.js` 컴포넌트를 Read하면 `react.md`가 들어옴, JSX 없는 `.ts` API 모듈을 Read하면 `react.md`·`typescript.md`가 들어옴, 새 `.tsx`의 첫 Write 전에 COMMON-002로 두 파일을 읽음, JSP·jQuery `.js`가 섞인 저장소에서 `react.md`가 들어와도 적용 범위 문장대로 그 파일에 React 규칙을 적용하지 않음. — 03

**5. 근거**

2026-12-01에 원문으로 확인한 것:
- react.dev: Rendering Lists(index key는 순서가 바뀌지 않는 목록에 허용, 렌더 중 난수 key 금지), Components and Hooks must be pure(로컬 변경·지연 초기화 허용), You Might Not Need an Effect(파생 값은 렌더 중 계산, 렌더 중 state 조정 패턴, 응답 경쟁은 cleanup으로), Component(새 코드는 함수 컴포넌트 권장, Error Boundary는 클래스), eslint-plugin-react-hooks(`recommended`에 17개 규칙, Compiler 진단 포함), React Compiler(17·18·19 지원) — 전제 (02)
- Google TypeScript Style Guide: 반환 타입은 작성자 재량, `any` 대신 `unknown`, `as`·`!`는 unsafe, `@ts-ignore`·`@ts-expect-error`·`@ts-nocheck` 모두 금지(단위 테스트의 `@ts-expect-error` 예외) — 전제 (02)
- typescript-eslint: `ban-ts-comment`는 `recommended`에서 `@ts-expect-error`를 이유와 함께 허용, `no-floating-promises`는 `recommended-type-checked`이고 타입 정보가 필요 — 전제 (02)
- Claude Code memory 문서: `paths` 중괄호 확장 지원, 맞는 파일을 Read·Write·Edit할 때 읽힘, 하위 폴더 재귀 탐색 — 전제 (01, 02, 03)
- Vite: 변환만 하고 타입 검사를 하지 않음(`tsc --noEmit` 권장), `VITE_*`는 번들에 들어가므로 비밀 값 금지 — 전제 (02)
- OWASP HTML5 Security Cheat Sheet: “Do not store session identifiers in local storage” — 전제 (02)
- axios: 기본 `validateStatus`는 2xx 밖을 reject — 전제 (02)
- 디지털포용법: 2026-01-22 시행, 지능정보화 기본법의 접근성 품질인증 규정을 옮겨 옴. 품질인증 심사기준은 KWCAG 2.2 — 전제 (02)

확인하지 못한 것 (업무 02가 원문을 확인한다): — 02
- 디지털포용법의 조문 번호(Codex가 제19·21·22조로 제시) — 02
- `sessionStorage`까지 토큰 저장을 금지하는 OWASP Session Management Cheat Sheet의 문장 — 02
- react-dom common components의 `dangerouslySetInnerHTML` 경고 원문(가져온 페이지가 잘림) — 02
- Vite 공식 React TS 템플릿의 `build` 스크립트(`tsc -b && vite build`) — 02
- “SI 프로젝트에 JWT `localStorage` 저장이 흔하다”는 측정하지 않은 경험칙이다. G는 이 전제가 틀려도 성립하게 썼다. — 전제 (02)

**6. 뺀 것과 다음 단계**

| 단계 | 넣을 것 |
|------|---------|
| 다음 릴리스 | 하위 디렉토리 `package.json`의 프론트 명령(`프론트 빌드`·`프론트 테스트`·`프론트 lint`·`프론트 실행`)과 `typecheck` 스크립트 감지, 실행 디렉토리 표기. 이미 깐 프로젝트의 `## 명령` 섹션은 다시 실행해도 고쳐지지 않으므로(MVP 문서 2장 E) 갱신 방법을 함께 정한다. `workflow-do`가 `typecheck`를 검증에 쓰는지도 이때 정한다 — 제외 — 다음 릴리스에서 다룬다 (문서 6장) |
| 필요할 때 | 페이지·날짜 계약, 인증이 필요한 파일 다운로드 규칙 (FE-03) — 제외 — 필요해지면 다룬다 (문서 6장) |
| 필요할 때 | Next.js·Server Components 규칙 (F) — 제외 — 필요해지면 다룬다 (문서 6장) |

**7. 업무 나누기 (로드맵)**
— 분할 지정 (2. 업무 목록·3. 공통 결정 · 업무 간 약속에 반영)

## 2. 업무 목록
| # | 업무 | 파일 | 선행 | 상태 | 계획서 |
|---|------|------|------|------|--------|
| 01 | 감지·질문·연동 | `01_detect_ask.md` | - | 완료 | `ai-work/plans/261201/003148_init_react_detect_ask.md` |
| 02 | 템플릿 | `02_templates.md` | - | 완료 | `ai-work/plans/261201/004519_init_react_templates.md` |
| 03 | 확인·배포 | `03_verify_release.md` | 01, 02 | 완료 | `ai-work/plans/261201/120000_init_react_verify_release.md` |

## 3. 공통 결정 · 업무 간 약속

### 공통 결정
- `workflow-init-mvp.md`의 복사 방식(A~E)을 그대로 따른다. 조건 렌더링 없이 같은 플러그인 버전이면 같은 규칙이 깔린다 (문서 머리 줄 `관계`) — 01, 02, 03
- 파일 구성: `react.md`와 `typescript.md`로 나누고, 규칙 ID 접두어는 `REACT-`, `TYPESCRIPT-`다 (문서 2장 A) — 01, 02, 03
- `react.md`의 `paths`는 `**/*.{js,jsx,ts,tsx}`이고, 본문 첫머리의 적용 범위 문장으로 React 소스를 가린다. 계획 단계의 규칙 선택에도 이 문장을 쓴다 (문서 2장 B) — 01, 02, 03
- `typescript.md`의 `paths`는 `**/*.{ts,tsx,mts,cts}`다 (문서 2장 C) — 02, 03
- 규칙 수는 `react.md` 27개 안팎, `typescript.md` 4개. 린트가 검사하는 규칙도 두고 출처 괄호에 린트 규칙 이름을 적는다 (문서 2장 D) — 02, 03
- Server Components는 다루지 않는다. `next`가 감지되면 `react.md`는 깔고 `Next.js·Server Components 전용 규칙은 없다`를 알린다 (문서 2장 F) — 01, 02, 03
- 접근성 출처는 KWCAG 2.2와 WCAG 2.2이고, “공공 프로젝트는 인증 대상” 문장은 쓰지 않는다 (문서 2장 I) — 02, 03
- 명령 감지는 넓히지 않는다. 루트 `package.json`만 읽고, 하위 `package.json`의 프론트 명령 스크립트는 알리기만 한다 (문서 2장 J) — 01, 03

### 업무 간 약속
| 제공 | 내용 | 쓰는 업무 |
|------|------|-----------|
| 01 | 샘플 저장소 위치와 감지 결과 (문서 7장) | 03 |
| 02 | 규칙 ID별 출처 확인 결과(URL, 확인 날짜, 근거 절) (문서 7장) | 03 |
| 02 | `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과 (다시 실행 시나리오와 Claude Code 확인에 씀) (결정 #1) | 03 |

## 4. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-01 00:24:41 | roadmap · 분할 | 업무를 어떻게 나눌까요? (문서 7장 분할을 따르되 4장 `다시 실행` 시나리오를 03으로 옮기는 안) | 고친 분할(추천) / 문서 분할 그대로 | 고친 분할 | 2. 업무 목록, 4장 샘플 저장소 나눔, 02→03 템플릿 결과 약속 |
| 2 | 2026-12-01 00:24:41 | roadmap · 브랜치 | 로드맵 브랜치를 무엇으로 할까요? | feat/workflow-init-react(추천) / feat/init-react-typescript / 생성 안 함 (main 유지) | feat/workflow-init-react | 상단 표 작업 브랜치 |

## 5. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-01 00:24:41 | 로드맵 | 로드맵 생성 (업무 3개, 업무 간 약속 3개) |
| 2026-12-01 00:31:48 | 업무 진행 | 01 진행 — ai-work/plans/261201/003148_init_react_detect_ask.md |
| 2026-12-01 00:41:15 | 업무 완료 | 01 완료 — ai-work/plans/261201/003148_init_react_detect_ask.md |
| 2026-12-01 00:45:19 | 업무 진행 | 02 진행 — ai-work/plans/261201/004519_init_react_templates.md |
| 2026-12-01 11:07:13 | 업무 완료 | 02 완료 — ai-work/plans/261201/004519_init_react_templates.md |
| 2026-12-01 12:00:00 | 업무 진행 | 03 진행 — ai-work/plans/261201/120000_init_react_verify_release.md |
| 2026-12-01 14:06:08 | 업무 완료 | 03 완료 — ai-work/plans/261201/120000_init_react_verify_release.md |
