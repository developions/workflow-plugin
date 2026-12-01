---
paths:
  - "**/*.{js,jsx,ts,tsx}"
---
<!-- workflow-init: react tv=1 -->
# React 규칙

출처: react.dev(Components and Hooks must be pure, React calls Components and Hooks, Rules of Hooks, use, useRef, useState, useEffect, Rendering Lists, Preserving and Resetting State, Queueing a Series of State Updates, You Might Not Need an Effect, Choosing the State Structure, Removing Effect Dependencies, Synchronizing with Effects, react-dom Common components, eslint-plugin-react-hooks), MDN(Response.ok), axios(Request config), Vite(Env Variables and Modes), Create React App(Adding Custom Environment Variables), Spring Security Reference(CSRF: JavaScript Applications), OWASP Cheat Sheet Series(Cross Site Scripting Prevention, Mass Assignment, HTML5 Security, Session Management, Logging), WCAG 2.2, KWCAG 2.2(웹 접근성 품질인증 표준심사 지침의 검사 항목), eslint-plugin-jsx-a11y, workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

React를 의존성으로 선언한 앱 패키지의 소스에 적용한다. JSP 화면용 스크립트, 빌드·도구 설정 파일에는 적용하지 않는다.

React 16.8부터 19까지 모두 맞는 규칙만 둔다. 특정 버전 전용 기능(`use`, `ref` prop, `useActionState` 등)을 쓰라고 요구하지 않고, Server Components와 React Compiler를 전제로 한 규칙은 두지 않는다.

## 렌더링

- **REACT-001** 컴포넌트와 Hook의 렌더 중에는 요청 시작, DOM 변경, 구독·타이머 등록, 브라우저 저장소 쓰기 같은 부작용을 하지 않는다. 이런 일은 이벤트 핸들러나 Effect에서 한다. 렌더 안에서 새로 만든 지역 값의 변경, 비어 있는 ref의 지연 초기화(`if (ref.current === null)`), 이전 렌더와 값이 달라졌을 때 조건 안에서 state를 조정하는 것은 허용한다. (Components and Hooks must be pure, useRef, useState, react-hooks purity·refs)
- **REACT-002** 전달받은 props·state·Hook 인자를 직접 바꾸지 않고, 새 객체·배열을 만들어 set 함수로 갱신한다. 연속 갱신이나 비동기 콜백처럼 직전 state가 필요하면 updater 함수(`setX(prev => …)`)를 쓴다. (Props and state are immutable, Queueing a Series of State Updates, react-hooks immutability)
  - 좋은 예: `setItems(prev => [...prev, item])` / 나쁜 예: `items.push(item); setItems(items)`
- **REACT-003** 컴포넌트는 JSX(`<Row />`)로 렌더하고 함수(`Row()`)로 직접 부르지 않는다. Hook을 변수·인자로 넘기지 않고 항상 직접 호출한다. (React calls Components and Hooks)
- **REACT-004** 컴포넌트 함수 안에서 다른 컴포넌트를 정의해 JSX로 쓰지 않는다. 컴포넌트는 모듈 최상위에 정의한다. (Preserving and Resetting State, react-hooks static-components)
- **REACT-005** 목록의 `key`는 형제 사이에서 유일하고 렌더가 바뀌어도 그대로인 값(데이터 ID 등)을 쓴다. 삽입·삭제·정렬·필터가 있는 목록에 배열 index를 쓰지 않고, 렌더 중에 난수로 만들지 않는다. 순서가 바뀌지 않는 고정 목록의 index는 허용한다. (Rendering Lists)

## Hooks·Effect

- **REACT-010** Hook은 함수 컴포넌트나 커스텀 Hook의 최상위에서 early return보다 먼저 부른다. 조건문·반복문·중첩 함수·`try` 블록 안에서 부르지 않는다. 커스텀 Hook 이름은 `use`로 시작한다. React 19의 `use` API는 Hook이 아니어서 조건·반복 안에서 부를 수 있다. (Rules of Hooks, use, react-hooks rules-of-hooks)
- **REACT-011** Effect·`useMemo`·`useCallback`의 의존성 배열에는 그 안에서 읽는 반응형 값(props, state, 그것으로 계산한 값)을 빠뜨리지 않는다. `exhaustive-deps` 경고를 주석으로 끄지 않고, 의존성을 줄여야 하면 코드를 바꾼다. (Removing Effect Dependencies, react-hooks exhaustive-deps)
- **REACT-012** props·state로 계산할 수 있는 값은 state에 복제해 Effect로 맞추지 않고 렌더 중에 계산한다. (You Might Not Need an Effect, Choosing the State Structure, react-hooks set-state-in-effect)
  - 좋은 예: `const fullName = first + ' ' + last;` / 나쁜 예: `useEffect(() => setFullName(first + ' ' + last), [first, last])`
- **REACT-013** 클릭·제출처럼 사용자 동작이 직접 일으키는 변경 요청은 Effect가 아니라 이벤트 핸들러(또는 프로젝트의 폼 제출 경로)에서 시작한다. (You Might Not Need an Effect)
- **REACT-014** Effect가 건 구독·타이머·이벤트 리스너는 cleanup 함수에서 해제한다. 조회 조건이 바뀌거나 화면을 떠난 뒤에는 이전 요청의 성공·실패 처리가 현재 화면 state를 바꾸지 않게 한다. (요청 취소, 무시 플래그, 프로젝트의 쿼리 라이브러리 중 하나) (Synchronizing with Effects, useEffect)

## API 호출

- **REACT-020** 앱에 공통 API 클라이언트나 조회·변경 Hook이 있으면 그것을 거쳐 호출한다. 컴포넌트에서 base URL이나 인증 헤더를 직접 만들지 않는다. (workflow 기준)
- **REACT-021** 응답을 성공으로 화면에 반영하기 전에 실패를 판정한다. `fetch`는 HTTP 오류 상태에도 reject하지 않으므로 `response.ok`를 확인하고, 어느 클라이언트든 API 계약에 정한 업무 실패(HTTP 200 안의 실패 코드)를 확인한다. 본문 없는 응답(204)에 JSON 파싱을 강제하지 않는다. (MDN Response.ok, axios validateStatus, workflow 기준)
- **REACT-022** 조회 화면은 로딩·실패·빈 결과·결과를 구분해 보여 주고, 조회 실패를 빈 목록으로 보여 주지 않는다. (workflow 기준)
- **REACT-023** 변경 요청이 처리 중이면 버튼 클릭·Enter 제출 등 실제 제출 경로 전체에서 같은 요청을 다시 보내지 않는다. (workflow 기준)
- **REACT-024** 서버 오류 본문, 예외 메시지, 스택 트레이스를 화면에 그대로 출력하지 않는다. API 계약에 정한 사용자 메시지와 필드 오류는 출력할 수 있다. (COMMON-015)
- **REACT-025** 변경 요청 본문에는 API 계약의 입력 필드만 골라 넣는다. 작성자·권한·승인 상태처럼 서버가 정하는 값이 든 조회 객체를 펼쳐(`{...row}`) 그대로 보내지 않는다. (OWASP Mass Assignment, COMMON-018)

## 보안

- **REACT-030** `dangerouslySetInnerHTML`·`innerHTML` 같은 HTML 삽입 지점에 신뢰할 수 없는 HTML을 넣을 때는 프로젝트가 정한 sanitizer를 거친 값만 넣는다. 일반 텍스트는 JSX 텍스트로 출력한다. (react-dom Common components, OWASP XSS: HTML Sanitization, COMMON-012)
- **REACT-031** 외부 값(API 응답, URL 파라미터, 사용자 입력)을 `href`·`src`·이동 주소로 쓸 때는 URL을 파싱해 허용한 스킴(`http`, `https`)이나 내부 경로인지 확인하고, 아니면 쓰지 않는다. (OWASP XSS: URL 스킴 허용, COMMON-042)
- **REACT-032** 브라우저 번들에 들어가는 환경 변수(`VITE_*`, `REACT_APP_*`, `envPrefix`로 정한 접두어)와 공개 런타임 설정 파일에 비밀 값(API 키, 비밀번호, 서명 키 등)을 넣지 않는다. (Vite Env Variables and Modes, CRA Adding Custom Environment Variables, COMMON-014)
- **REACT-033** 토큰·세션 ID를 `localStorage`·`sessionStorage`에 쓰는 코드나 저장 키를 새로 추가하지 않는다. 기존 인증 흐름은 공통 인증 모듈을 불러 쓴다. 기존 저장 로직을 바꿔야 하면 `project.md`에 이 규칙 ID로 예외를 적는다. (OWASP Session Management: HTML5 Web Storage API, OWASP HTML5 Security: Local Storage)
- **REACT-034** 세션 쿠키로 인증하는 앱은 변경 요청에 서버가 정한 방식으로 CSRF 토큰을 보낸다. 헤더 이름과 토큰을 받는 방식은 프로젝트 설정(공통 API 클라이언트, Spring Security 설정)을 따른다. (Spring Security CSRF: JavaScript Applications, COMMON-017)
- **REACT-035** 로그인이 필요한 화면은 앱의 기존 라우트 가드에 연결하고, API의 401·403 응답을 앱이 정한 방식(로그인 이동, 권한 없음 안내)으로 처리한다. 라우트 가드와 메뉴 숨김을 권한 확인으로 여기지 않는다. 권한은 서버가 확인한다. (COMMON-016)
- **REACT-036** 브라우저 콘솔과 오류 수집 도구에 토큰, 개인정보, 요청·응답 본문 전체를 남기지 않는다. (OWASP Logging, COMMON-020·023)

## 접근성

- **REACT-040** 페이지 이동은 링크(`a`나 라우터의 링크 컴포넌트), 동작은 `button`으로 만들고, 클릭 핸들러를 단 `div`·`span`을 쓰지 않는다. 아이콘만 있는 버튼과 의미 있는 이미지에는 대체 텍스트를 주고, 꾸밈 이미지에는 빈 `alt`를 준다. (KWCAG 2.2 검사 항목 1·10·11, WCAG 2.2 1.1.1·4.1.2·H91, jsx-a11y alt-text·anchor-is-valid·click-events-have-key-events·no-static-element-interactions)
- **REACT-041** 입력 요소에 레이블을 연결하고, 오류 메시지를 그 입력과 연결한다. (`aria-describedby` 등) 저장 결과·검색 건수처럼 초점이 옮겨지지 않는 주요 상태 변화는 보조 기술에 전달되게 한다. (라이브 영역 등) (KWCAG 2.2 검사 항목 28·29, WCAG 2.2 1.3.1·3.3.1·3.3.2·4.1.3, jsx-a11y label-has-associated-control)

## 관례

- **REACT-050** 상태 관리·스타일링·라우팅·폼·데이터 조회는 같은 앱이 이미 쓰는 방식과 라이브러리를 따른다. 의존성은 계획에 있는 것만 더하고, lock 파일에 맞는 패키지 매니저(`package-lock.json`이면 npm, `pnpm-lock.yaml`이면 pnpm, `yarn.lock`이면 yarn)를 쓰며 다른 도구의 lock 파일을 만들지 않는다. (workflow 기준)
- **REACT-051** 검사를 통과시키려고 ESLint 규칙을 끄거나 완화하지 않는다. (`eslint-disable` 주석과 설정 변경 포함) 꼭 필요한 예외는 가장 좁은 범위에 두고 이유를 주석으로 남긴다. (workflow 기준)

없앤 규칙: 없음
