# workflow-init React·TypeScript 규칙 템플릿

| 항목 | 내용 |
|------|------|
| 작성일시 | 2026-12-01 00:45:19 |
| 작업 브랜치 | `feat/workflow-init-react` |
| 커밋 방식 | 자동 |
| 이슈 | - |
| 작업상태 | 완료 |
| 전체진행률 | 100% (13/13) |
| 최종 갱신 | 2026-12-01 11:07:13 |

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
> @ai-work/roadmaps/261201_workflow_init_react/02_templates.md

- 로드맵 `workflow-init React·TypeScript 규칙 (1.16.0)`의 업무 02. `templates/init/rules/react.md`(27개 안팎)와 `typescript.md`(4개)를 새로 만들고, `common.md` COMMON-002 파일 목록에 두 파일을 더해 `tv`를 올린다.
- 초안의 출처는 원문을 열어 확인하고, 규칙 ID별 확인 결과(URL, 확인 날짜, 근거 절)를 계획서 옆 별도 파일에 남겨 업무 03에 넘긴다. (결정 #2) 원문이 초안과 다르면 출처 표기만 고치고, 규칙의 뜻을 바꿔야 하면 그 규칙마다 묻는다. (결정 #1)
- 규칙 문장과 ID는 이 계획에서 정한다. (업무 파일 `정하지 않은 것`) 초안 한 행을 규칙 하나로 쓰고(27개), ID는 절마다 10 단위로 띄운다. (`common.md`·`java.md` 관례)

### 요구사항 문서
`ai-work/roadmaps/261201_workflow_init_react/02_templates.md` (2026-12-01 00:43:02에 읽음, 커밋 `5a48823`)
1. `templates/init/rules/react.md`를 더한다. 파일 구성은 M-07(frontmatter → 표시 줄 → 제목 → `출처:` → 관리 문장 → 규칙 → `없앤 규칙:`)을 따르고, 관리 문장 다음에 B의 적용 범위 문장을 둔다. 규칙은 아래 초안을 바탕으로 업무 02가 문장과 ID를 정한다. 초안의 `허용`은 규칙 문장에 넣어야 하는 정당한 예외다. (문서 FE-01) — 반영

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

2. `templates/init/rules/typescript.md`를 더한다. 규칙 초안: (문서 FE-02) — 반영

   | 규칙 초안 | 출처 |
   |-----------|------|
   | 외부 데이터(API 응답, 브라우저 저장소, URL 파라미터)는 공통 경계에서 스키마나 타입 가드로 확인한 뒤 쓴다. `as`, `any`, `!`로 확인을 대신하지 않는다. 이미 확인한 경계의 결과는 다시 확인하지 않는다 | TS Handbook(Narrowing, Type Assertions, Non-null Assertion), Google TS Style Guide(`any`, assertions) |
   | `@ts-ignore`·`@ts-nocheck`를 쓰지 않는다. 꼭 필요하면 `@ts-expect-error`에 이유를 적는다 | typescript-eslint `ban-ts-comment` 기본 설정, TS 3.9 릴리스 노트. Google 가이드는 `@ts-expect-error`도 금지하므로, 그와 다른 선택이라는 것을 README 출처 표에 적는다 |
   | `tsconfig`에 켜져 있는 검사 옵션(`strict` 계열)을 끄거나 완화하지 않는다. 꺼져 있는 옵션을 켜라고 요구하지 않는다 | TSConfig Reference(`strict`) |
   | Promise를 버리지 않는다. `await`, `return`, `.catch` 중 하나로 처리한다. `void`만 붙이면 처리한 것이 아니다 | typescript-eslint `no-floating-promises` |

   - 참고: README 출처 표에 적는 것은 FE-11 (로드맵 업무 03 배정)
3. 두 템플릿에 넣지 않는 것 (업무 02가 다시 넣지 않는다) (문서 FE-03) — 반영
   - 포맷(따옴표, 세미콜론, import 순서): Prettier·ESLint의 몫이다.
   - 취향 문제: `type`과 `interface`, default export, 파일당 컴포넌트 수.
   - 새 파일의 함수 컴포넌트 강제, PascalCase 독립 규칙, 제어 입력 `value` 규칙, `role="status"` 지정, `memo`·`useCallback` 일괄 적용: AI가 거의 틀리지 않거나 다른 규칙에 들어간다.
   - export 함수 반환 타입 명시: Google TS Style Guide는 작성자 재량으로 둔다.
   - enum/union 선택값: 조건 렌더링이 없는 복사 방식과 맞지 않는다.
   - 페이지 번호(0/1 기준)·날짜 시간대 계약, 인증이 필요한 파일 다운로드: 실제로 나는 버그지만 API 계약 문서가 있어야 판정된다. 필요해지면 다시 다룬다.
   - Server Components, `'use client'`, React Compiler 전제 규칙 (E, F).
4. `common.md`의 COMMON-002 파일 목록에 `react.md`, `typescript.md`를 더하고 `tv`를 올린다. (문서 FE-04) — 반영
5. React 버전: React 16.8~19에서 모두 맞는 문장으로 쓴다. React 19 전용 기능(`use`, `ref` prop, `useActionState`)을 쓰라고 요구하지 않는다. Hook 규칙에는 `use`가 조건 안에서 불릴 수 있다는 예외만 적는다. React Compiler를 전제로 한 규칙은 두지 않는다. (문서 2장 E) — 반영
6. 토큰 저장: 토큰·세션 ID를 `localStorage`·`sessionStorage`에 쓰는 코드나 저장 키를 **새로** 추가하지 않는다. 기존 인증 흐름은 공통 인증 모듈을 불러 쓰면 통과다. 기존 저장 로직을 바꿔야 하면 `project.md`에 규칙 ID로 예외를 적는다. (기존 JWT 구조를 깨지 않으면서 diff로 판정할 수 있게) (문서 2장 G) — 반영
7. 프로젝트마다 다른 것: 상태 관리·스타일링·라우팅·폼·데이터 조회 라이브러리, 폴더 구조는 고르지 않는다. “같은 앱이 이미 쓰는 방식을 따른다” 한 규칙으로 둔다. 선택값으로 만들지 않는다. (조건 렌더링이 없는 복사 방식이다) (문서 2장 H) — 반영
8. 템플릿: `bash tools/init-test/test-templates.sh` 통과 (100줄 이내, LF, 표시 줄, `paths` 따옴표, ID 접두어 `REACT-`·`TYPESCRIPT-`, ID 중복 없음). (문서 4장) — 반영
   - 참고: `test-templates.sh`의 `names`에 `react typescript`를 더하는 것은 FE-09 (로드맵 업무 01 배정)
9. 확인하지 못한 것 (업무 02가 원문을 확인한다): (문서 5장) — 반영
   - 디지털포용법의 조문 번호(Codex가 제19·21·22조로 제시)
   - `sessionStorage`까지 토큰 저장을 금지하는 OWASP Session Management Cheat Sheet의 문장
   - react-dom common components의 `dangerouslySetInnerHTML` 경고 원문(가져온 페이지가 잘림)
   - Vite 공식 React TS 템플릿의 `build` 스크립트(`tsc -b && vite build`)

### 현재 동작 → 변경 후 동작
| # | 현재 동작 | 변경 후 동작 | 근거 |
|---|-----------|--------------|------|
| 1 | COMMON-002가 먼저 읽을 규칙 파일로 `java.md`, `mybatis.md`, `jsp.md`, `egov3.md`, `egov4.md`만 든다 | `react.md`, `typescript.md`도 든다. (새 `.tsx`를 Write하기 전에 두 파일을 읽게 한다) | `plugins/workflow/templates/init/rules/common.md:11` |
| 2 | `common.md` 표시 줄이 `tv=3` | `tv=4`. 이미 깐 프로젝트는 `workflow-init`을 다시 실행하면 `업데이트`를 묻는다 (확인은 로드맵 업무 03) | `plugins/workflow/templates/init/rules/common.md:1`, `plugins/workflow/commands/workflow-init.md:134` |
| 3 | `test-templates.sh`의 `names`에 `react typescript`가 있으나(업무 01) 파일이 없어 `react.md 없음`·`typescript.md 없음`으로 실패 | 두 파일의 형식 검사가 모두 통과 | `tools/init-test/test-templates.sh:7`, `:20` |

## 2. 결정 사항
| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |
|---|------|------|------|--------|------|------|
| 1 | 2026-12-01 00:44:41 | plan | 출처 원문을 확인했더니 규칙 초안과 다를 때 초안을 어디까지 고칠까요? | 출처만 고침, 뜻이 바뀌면 물음(추천) / 원문에 맞게 규칙 문장도 고침 / 근거 없는 규칙은 뺌 | 출처만 고침, 뜻이 바뀌면 물음 | 업무 파일 `정하지 않은 것` 3번. 작업항목 1.1·1.2, 리스크 |
| 2 | 2026-12-01 00:44:41 | plan | 업무 03에 넘길 규칙 ID별 출처 확인 결과를 어디에 둘까요? | 계획서 옆 별도 파일(추천) / 02가 README 출처 표에 직접 씀 / 저장소 밖 파일 | 계획서 옆 별도 파일 | 업무 파일 `정하지 않은 것` 2번. `ai-work/plans/261201/004519_init_react_templates_sources.md` |
| 3 | 2026-12-01 10:53:53 | do · 1.1 | KWCAG 2.2 원문을 WebFetch로 열지 못했습니다(wa.or.kr 등 연결 끊김). 어떻게 할까요? | Chrome으로 원문 확인(추천) / 이름만 남김 (2차 출처 확인) / 출처에서 뺌 | Chrome으로 원문 확인 | Chrome 확장이 연결되지 않아 로컬 Playwright 브라우저로 kwacc.or.kr 인증 안내를 엶. 결과 파일 `KWCAG 2.2` |
| 4 | 2026-12-01 10:57:58 | do · 1.1 | 지침 본문은 kwacc.or.kr의 PDF(`WA_품질인증심사_세부지표(KWCAG2.2).pdf`)로만 볼 수 있습니다. 내려받아 검사 항목을 확인할까요? | 받지 않고 이름만 출처로(추천) / PDF를 내려받아 확인 | PDF를 내려받아 확인 | scratchpad에 받음(약 408KB, 29쪽). 검사 항목 1·10·11·28·29를 REACT-040·041 근거로 씀 |
| 5 | 2026-12-01 11:07:04 | do · DoD-6 | DoD-6: react.md·typescript.md가 초안의 모든 행과 허용 예외를 담고 문서 2장 E·G·H·I와 FE-03을 지키나요? | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | DoD-6 |
| 6 | 2026-12-01 11:07:04 | do · DoD-7 | DoD-7: 결과 파일에 다른 곳 D1~D17과 처리, 5장 확인하지 못한 것 4건 결과가 있고 규칙 뜻을 바꾼 곳이 없나요? | 충족 — [V]로 표시 / 미충족 — 수정 작업항목 추가 / 나중에 확인 ([ ] 유지) | 충족 — [V]로 표시 | DoD-7 |

### 설계안 비교
대안 없음: 파일 구성(M-07, 문서 FE-01), `paths`(문서 2장 B·C), 규칙 초안(FE-01·02)과 넣지 않을 것(FE-03)이 요구사항에 정해져 있고, 규칙 줄 형식·ID 번호·출처 괄호는 기존 템플릿(`java.md`, `jsp.md`, `common.md`) 관례를 따르므로 구현 방법이 하나다.

## 3. 작업 범위
- 포함:
  - 초안 출처의 원문 확인과 확인 결과 파일 작성 (react.md 27행, typescript.md 4행, 문서 5장 `확인하지 못한 것` 4건)
  - `react.md`(새 파일, `tv=1`), `typescript.md`(새 파일, `tv=1`)
  - `common.md` COMMON-002 파일 목록과 `tv` 3 → 4
  - `test-templates.sh` 통과 확인
- 제외:
  - README 출처 표·지원 스택 문구, CHANGELOG, 버전 (FE-10·11, 로드맵 업무 03)
  - 샘플 저장소 `다시 실행`·Claude Code 확인 (문서 4장, 로드맵 업무 03, 로드맵 결정 #1)
  - 감지·질문·`workflow-plan` 연동, `test-templates.sh`의 `names` (로드맵 업무 01, 완료)
  - FE-03의 넣지 않는 것 전부

## 4. 영향 범위 (관련 파일/모듈)
- `plugins/workflow/templates/init/rules/react.md` - 새 파일. frontmatter `paths: "**/*.{js,jsx,ts,tsx}"` → `<!-- workflow-init: react tv=1 -->` → `# React 규칙` → `출처:` → 관리 문장 → 적용 범위 문장(문서 2장 B 원문: `React를 의존성으로 선언한 앱 패키지의 소스에 적용한다. JSP 화면용 스크립트, 빌드·도구 설정 파일에는 적용하지 않는다.`) → 절 `렌더링`(REACT-001~005) · `Hooks·Effect`(010~014) · `API 호출`(020~025) · `보안`(030~036) · `접근성`(040~041) · `관례`(050~051) → `없앤 규칙: 없음` (로드맵 약속: `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과 — `react.md` `tv=1`)
- `plugins/workflow/templates/init/rules/typescript.md` - 새 파일. frontmatter `paths: "**/*.{ts,tsx,mts,cts}"` → `<!-- workflow-init: typescript tv=1 -->` → `# TypeScript 규칙` → `출처:` → 관리 문장 → TYPESCRIPT-001~004 → `없앤 규칙: 없음` (로드맵 약속: 같은 약속 — `typescript.md` `tv=1`)
- `plugins/workflow/templates/init/rules/common.md` - :11 COMMON-002 파일 목록에 `react.md`, `typescript.md`, :1 `tv=3` → `tv=4` (로드맵 약속: 같은 약속 — COMMON-002 파일 목록, `common.md` `tv=4`)
- `ai-work/plans/261201/004519_init_react_templates_sources.md` - 새 파일. 규칙 ID별 출처 확인 결과 표(규칙 ID, 초안 행, 문서 이름, URL, 확인 날짜, 근거 절, 버전·라이선스, 초안과 다른 점·처리), `확인하지 못한 것` 4건의 결과 (로드맵 약속: 규칙 ID별 출처 확인 결과(URL, 확인 날짜, 근거 절) — 이 파일, 결정 #2)
- `tools/init-test/test-templates.sh` - 코드 변경 없음. 두 파일의 형식을 검사한다 (`names`는 업무 01이 더함)
- `.gitattributes` - 코드 변경 없음. `plugins/workflow/templates/init/** text eol=lf`로 새 파일도 LF
- `plugins/workflow/commands/workflow-plan.md:200` - 코드 변경 없음. 적용 범위 문장을 요약해 인용하므로 react.md의 문장은 문서 2장 B 원문 그대로 둔다

## 5. 작업 항목

### Phase 1. 출처 원문 확인 — 완료 (100%)
- [V] 1.1 `react.md` 초안 27행의 출처를 원문으로 확인하고 결과 파일 `ai-work/plans/261201/004519_init_react_templates_sources.md`를 만든다. 초안 행마다 문서 이름, URL, 확인 날짜, 근거 절, 버전·라이선스를 적는다. 대상: react.dev(Components and Hooks must be pure, React calls Components and Hooks, Rules of Hooks, `useRef`, `useState`, `use`, Rendering Lists, Preserving and Resetting State, Queueing a Series of State Updates, You Might Not Need an Effect, Choosing the State Structure, Removing Effect Dependencies, Synchronizing with Effects, `useEffect`, react-dom common components), eslint-plugin-react-hooks 규칙 이름(`purity`·`refs`·`immutability`·`static-components`·`rules-of-hooks`·`exhaustive-deps`·`set-state-in-effect`), Fetch 표준 `Response.ok`, axios `validateStatus`, OWASP(XSS Prevention, Mass Assignment, HTML5 Security, Session Management, Logging), Vite Env Variables and Modes, CRA Adding Custom Environment Variables, Spring Security CSRF(JavaScript Applications), WCAG 2.2(H91, 4.1.3), KWCAG 2.2, eslint-plugin-jsx-a11y. 문서 5장 `확인하지 못한 것` 4건(디지털포용법 조문, OWASP Session Management의 `sessionStorage` 문장, `dangerouslySetInnerHTML` 경고 원문, Vite React TS 템플릿 `build` 스크립트)의 결과도 적는다. 원문이 초안과 다르면 결과 파일에 다른 점을 적고, 출처 표기만 고칠 것인지 규칙 뜻을 바꿔야 하는지 나눈다. 뜻을 바꿔야 하면 그 규칙마다 사용자에게 묻는다. 확인되지 않은 문서는 출처에서 빼고, 근거가 남지 않는 규칙은 `workflow 기준`으로 둔다. (결정 #1) (전제: 문서 5장)
- [V] 1.2 `typescript.md` 초안 4행의 출처를 원문으로 확인하고 같은 결과 파일에 더한다. 대상: TS Handbook(Narrowing, Type Assertions, Non-null Assertion), TS 3.9 릴리스 노트(`@ts-expect-error`), TSConfig Reference(`strict`), Google TypeScript Style Guide(`any`, assertions, `@ts-ignore`·`@ts-expect-error`·`@ts-nocheck`), typescript-eslint `ban-ts-comment`·`no-floating-promises`(기본 옵션 포함). Google 가이드와 다르게 `@ts-expect-error`를 허용한다는 것을 업무 03이 README 출처 표에 옮길 수 있게 결과 파일에 적는다. 다른 점의 처리는 1.1과 같다. (결정 #1) (전제: 문서 5장)

### Phase 2. 템플릿 작성 — 완료 (100%)
- [V] 2.1 `react.md`를 만든다. (`4. 영향 범위`의 구성) 초안 한 행을 규칙 하나로 쓰고 `허용`은 규칙 문장 안의 예외로 쓴다. 규칙 끝 괄호에 1.1에서 확인한 출처의 짧은 이름과 린트 규칙 이름(예: `(Rendering Lists)`, `(Rules of Hooks, react-hooks rules-of-hooks)`, `(workflow 기준)`, 관련 COMMON 규칙 ID)을 적는다. (`jsp.md` 관례) `출처:` 줄에는 1.1에서 확인한 문서만 쓴다. 문서 2장 E(16.8~19 공통 문장, `use` 예외만), G(토큰·세션 ID 새 저장 금지, 공통 인증 모듈은 통과, 기존 저장 로직 변경은 `project.md`에 예외), H(같은 앱이 쓰는 방식, 선택값 없음), I(KWCAG 2.2·WCAG 2.2, `인증 대상` 문장 없음)와 FE-03의 넣지 않는 것을 지킨다. 좋은 예·나쁜 예는 필요한 규칙에만 짧게 붙인다. (M-10) `bash tools/init-test/test-templates.sh`에서 `react.md` 검사(100줄 이내, LF, frontmatter `paths`, 따옴표, 표시 줄, `tv`, 출처 줄, 없앤 규칙 줄, 접두어 `REACT`)가 모두 PASS인지 본다. (`typescript.md 없음` 실패는 2.2에서 풀린다)
- [V] 2.2 `typescript.md`를 만든다. (`4. 영향 범위`의 구성) 초안 4행을 TYPESCRIPT-001~004로 쓰고, 끝 괄호에 1.2에서 확인한 출처와 린트 규칙 이름(`typescript-eslint ban-ts-comment`, `no-floating-promises`)을 적는다. 반환 타입 명시·enum/union·`type`/`interface` 규칙은 넣지 않는다. (FE-03) `bash tools/init-test/test-templates.sh`가 모두 통과하는지 본다.
- [V] 2.3 `common.md` COMMON-002의 파일 목록을 `java.md`, `mybatis.md`, `jsp.md`, `egov3.md`, `egov4.md`, `react.md`, `typescript.md`로 바꾸고 표시 줄을 `tv=4`로 올린다. 다른 줄은 바꾸지 않는다. `bash tools/init-test/test-templates.sh`(`common.md` 표시 줄·`tv` 검사)가 통과하는지 본다.
- [V] 2.4 결과 파일에 규칙 ID 열을 채워 초안 행과 2.1·2.2에서 정한 ID를 잇고, 확인 결과가 템플릿의 출처 괄호·`출처:` 줄과 맞는지 맞춘다. 템플릿의 모든 `REACT-`·`TYPESCRIPT-` ID가 결과 파일에 있고 결과 파일에 템플릿에 없는 ID가 없는지 DoD-5의 명령으로 확인한다. (로드맵 약속: 규칙 ID별 출처 확인 결과)

## 6. 완료 기준 (Definition of Done)
- [V] DoD-1 템플릿 형식 검사가 모두 통과한다. (100줄 이내, LF, 표시 줄, `paths` 따옴표, ID 접두어 `REACT-`·`TYPESCRIPT-`, ID 중복 없음) (확인: 명령 bash tools/init-test/test-templates.sh)
- [V] DoD-2 로드맵 약속의 `react.md`: `paths`가 `"**/*.{js,jsx,ts,tsx}"`, 표시 줄 `<!-- workflow-init: react tv=1 -->`, 관리 문장 다음에 문서 2장 B의 적용 범위 문장이 원문 그대로 있고, 규칙 25~29개, 마지막 줄 `없앤 규칙: 없음` (확인: 명령 sed -n 1,12p plugins/workflow/templates/init/rules/react.md && grep -cE '^- \*\*REACT-[0-9]{3}\*\*' plugins/workflow/templates/init/rules/react.md && tail -1 plugins/workflow/templates/init/rules/react.md)
- [V] DoD-3 로드맵 약속의 `typescript.md`: `paths`가 `"**/*.{ts,tsx,mts,cts}"`, 표시 줄 `<!-- workflow-init: typescript tv=1 -->`, 규칙 4개, 마지막 줄 `없앤 규칙: 없음` (확인: 명령 sed -n 1,6p plugins/workflow/templates/init/rules/typescript.md && grep -cE '^- \*\*TYPESCRIPT-[0-9]{3}\*\*' plugins/workflow/templates/init/rules/typescript.md && tail -1 plugins/workflow/templates/init/rules/typescript.md)
- [V] DoD-4 로드맵 약속의 COMMON-002 파일 목록에 `react.md`·`typescript.md`가 있고 `common.md`가 `tv=4`다 (확인: 명령 grep -n 'workflow-init: common tv=4\|COMMON-002.*react.md.*typescript.md' plugins/workflow/templates/init/rules/common.md)
- [V] DoD-5 로드맵 약속의 규칙 ID별 출처 확인 결과(URL, 확인 날짜, 근거 절)가 `ai-work/plans/261201/004519_init_react_templates_sources.md`에 템플릿의 모든 `REACT-`·`TYPESCRIPT-` ID에 대해 있다 (확인: 명령 diff <(grep -ohE '^- \*\*(REACT|TYPESCRIPT)-[0-9]{3}' plugins/workflow/templates/init/rules/react.md plugins/workflow/templates/init/rules/typescript.md | sed 's/^- \*\*//' | sort) <(grep -oE '(REACT|TYPESCRIPT)-[0-9]{3}' ai-work/plans/261201/004519_init_react_templates_sources.md | sort -u))
- [V] DoD-6 `react.md`·`typescript.md`가 초안의 모든 행과 `허용` 예외를 담고, 문서 2장 E·G·H·I와 FE-03(넣지 않는 것)을 지킨다 (React 19 전용 기능·Server Components·React Compiler 전제 규칙, `인증 대상` 문장, 반환 타입·enum/union 규칙이 없다) (확인: 사용자)
- [V] DoD-7 결과 파일에 초안과 원문이 다른 곳과 그 처리(출처 수정 또는 사용자 확인), 문서 5장 `확인하지 못한 것` 4건의 결과가 있고, 규칙 뜻을 바꾼 곳은 모두 사용자 확인을 거쳤다 (결정 #1) (확인: 사용자)

## 7. 리스크 및 고려사항
- 출처 원문은 웹에서 가져와 확인한다. (`workflow-do`에서 web-fetch agent 등) 사이트가 자동 접근을 막거나(법령 사이트, KWCAG PDF 등) 페이지가 잘리면 확인되지 않은 것으로 보고 출처에서 뺀다. 그 규칙에 남는 근거가 없으면 `workflow 기준`으로 둔다. (M-10 `확인되지 않은 문서는 쓰지 않는다`, 결정 #1) (전제: 문서 5장)
- 초안과 원문이 어긋날 수 있는 곳 (결정 #1대로 처리. 규칙 뜻을 바꿔야 하면 묻는다):
  - typescript-eslint `no-floating-promises`는 기본 옵션(`ignoreVoid`)으로 `void`를 붙인 Promise를 허용할 수 있다. 초안의 "`void`만 붙이면 처리한 것이 아니다"는 린트 기본값보다 엄격한 선택이므로, 원문이 이를 확인하면 규칙 뜻은 두고 결과 파일에 차이를 적는다. (전제: 문서 5장 typescript-eslint)
  - OWASP HTML5 Security는 지속 저장이 필요 없으면 `localStorage` 대신 `sessionStorage`를 쓰라고 권할 수 있다. 문서 2장 G(`sessionStorage`도 새 저장 금지)는 요구사항이 정한 방향이므로 규칙 뜻은 두고, `sessionStorage`에 대한 근거는 Session Management 원문 확인 결과에 따라 출처 표기만 맞춘다. (전제: 문서 5장 OWASP HTML5)
  - eslint-plugin-react-hooks 규칙 이름(`purity`, `refs`, `immutability`, `static-components`, `set-state-in-effect`)은 플러그인 버전에 따라 없을 수 있다. 확인한 버전과 이름만 출처 괄호에 적는다. (전제: 문서 5장 react.dev eslint-plugin-react-hooks)
- `workflow-plan.md:200`(업무 01)이 적용 범위 문장을 요약 인용한다. `react.md`의 문장을 문서 2장 B 원문과 다르게 쓰면 두 곳이 어긋나므로 원문 그대로 쓴다.
- `common.md` `tv`가 오르면 이미 깐 프로젝트는 다시 실행할 때 `업데이트`를 묻는다. 이 시나리오의 확인과 CHANGELOG 기재는 로드맵 업무 03이 한다. (로드맵 약속: `react.md`·`typescript.md`와 COMMON-002 파일 목록·`tv` 갱신 결과)
- `react.md`는 `paths`가 넓어 JSP·jQuery `.js`를 열어도 읽힌다. 적용 범위 문장으로 가리는 동작의 확인은 로드맵 업무 03(Claude Code 확인)이 한다. (전제: 문서 5장 Claude Code memory 문서)
- 규칙 줄이 길어도 줄 수 제한(100줄)과는 관계없다. 27개 규칙과 절 제목·빈 줄을 합쳐 60줄 안팎으로 예상한다.
- 결과 파일은 계획서와 같은 디렉토리에 두고 Phase 커밋에 함께 넣는다. 업무 03의 `workflow-plan`은 이 계획서 `4. 영향 범위`에서 경로를 읽는다. (결정 #2)

## 8. 작업 이력
| 일시 | 구분 | 내용 |
|------|------|------|
| 2026-12-01 00:45:19 | 계획 | 작업계획서 생성 (Phase 2개, 작업항목 6개, 완료 기준 7개) · 리뷰 권장: 없음 |
| 2026-12-01 10:47:42 | do 시작 | 범위: 전체 / 브랜치: feat/workflow-init-react / 기준 커밋: aa42317 / 진행률 0% (0/13) / 기준 상태: test-templates.sh 통과 70, 실패 2 (`react.md 없음`·`typescript.md 없음` — 2.1·2.2가 만들 파일, 기존 실패로 둠) |
| 2026-12-01 10:59:47 | 항목 | 1.1 완료 — react.md 초안 27행 출처를 원문으로 확인, 결과 파일 작성 (문서 41개, 다른 점 D1~D17, 규칙 뜻 바꿀 곳 없음 — D1 Fetch 표준→MDN `Response.ok`, D2 axios 문서 이전 등 출처만 고침). 5장 `확인하지 못한 것` 4건 확인 (디지털포용법 제19·21·22조 맞음 — 조문은 follaw.co.kr 본). KWCAG 2.2는 kwacc.or.kr 심사 세부지표 PDF로 검사 항목 확인 (결정 #3·#4). 검증: 결과 파일의 규칙 ID 27개 |
| 2026-12-01 10:59:47 | 항목 | 1.2 완료 — typescript.md 초안 4행 출처 확인, 결과 파일에 더함 (TS Handbook Narrowing·Everyday Types, TS 3.9 릴리스 노트, TSConfig `strict`, Google TS Style Guide, typescript-eslint `ban-ts-comment`·`no-floating-promises` v8.74.0). Google 가이드와 다른 `@ts-expect-error` 허용은 D11, `ignoreVoid` 기본값 `true`보다 엄격한 선택은 D10 — 규칙 뜻 유지 (결정 #1) |
| 2026-12-01 10:59:47 | Phase | Phase 1 완료 (2/2) |
| 2026-12-01 11:02:05 | 항목 | 2.1 완료 — `react.md` 작성 (63줄, 규칙 27개: 렌더링 001~005, Hooks·Effect 010~014, API 호출 020~025, 보안 030~036, 접근성 040~041, 관례 050~051, `tv=1`). 관리 문장 다음에 문서 2장 B 적용 범위 문장 원문, 그 다음에 React 16.8~19·Server Components·React Compiler 범위 문장. 검증: test-templates.sh에서 react.md 9개 검사 PASS (남은 실패 `typescript.md 없음`은 2.2). 약속 대조: `react.md` `tv=1` 일치 |
| 2026-12-01 11:02:41 | 항목 | 2.2 완료 — `typescript.md` 작성 (20줄, TYPESCRIPT-001~004, `tv=1`). 반환 타입·enum/union·`type`/`interface` 규칙 없음 (관리 문장에 기존 코드를 따른다고만 적음). 검증: test-templates.sh 통과 88, 실패 0 (기존 실패 2건 해소). 약속 대조: `typescript.md` `tv=1` 일치 |
| 2026-12-01 11:03:10 | 항목 | 2.3 완료 — `common.md` COMMON-002 파일 목록에 `react.md`·`typescript.md`를 더하고 표시 줄 `tv=3` → `tv=4` (다른 줄 변경 없음, 2줄). 검증: test-templates.sh 통과 88, 실패 0, DoD-4 명령으로 두 줄 확인. 약속 대조: COMMON-002 파일 목록·`common.md` `tv=4` 일치 |
| 2026-12-01 11:03:22 | 항목 | 2.4 완료 — 결과 파일의 규칙 ID 열(REACT 27개, TYPESCRIPT 4개)을 템플릿 ID와 대조, 출처 괄호·`출처:` 줄의 문서가 결과 파일 문서 목록에 있음을 확인 (TYPESCRIPT-002 행의 Google 가이드는 다른 선택의 비교 대상, D11). 검증: DoD-5 명령 diff 차이 없음. 약속 대조: 규칙 ID별 출처 확인 결과 파일 경로 일치 |
| 2026-12-01 11:03:22 | Phase | Phase 2 완료 (4/4) |
| 2026-12-01 11:03:57 | 항목 | DoD-1 확인 — test-templates.sh 통과 88, 실패 0 |
| 2026-12-01 11:03:57 | 항목 | DoD-2 확인 — react.md paths·표시 줄·적용 범위 문장(관리 문장 다음), 규칙 27개, 마지막 줄 `없앤 규칙: 없음` |
| 2026-12-01 11:03:57 | 항목 | DoD-3 확인 — typescript.md paths·표시 줄, 규칙 4개, 마지막 줄 `없앤 규칙: 없음` |
| 2026-12-01 11:03:57 | 항목 | DoD-4 확인 — common.md 표시 줄 `tv=4`, COMMON-002 줄에 react.md·typescript.md (2줄 일치) |
| 2026-12-01 11:03:57 | 항목 | DoD-5 확인 — 템플릿 ID 31개와 결과 파일 ID diff 차이 없음 |
| 2026-12-01 11:07:04 | 항목 | DoD-6 확인 — 사용자 확인 |
| 2026-12-01 11:07:04 | 항목 | DoD-7 확인 — 사용자 확인 |
| 2026-12-01 11:07:13 | do 종료 | 완료 13건(1.1~2.4, DoD-1~7), 남음 0건 / 변경 파일 6개 (react.md·typescript.md·common.md, 출처 결과 파일, 계획서, 로드맵 README) / test-templates.sh 통과 88, 실패 0 (기존 실패 2건 해소) / 결정 4건 추가(#3~#6) / 커밋 3회 / 미커밋: 없음 |
