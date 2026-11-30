---
paths:
  - "**/*.{jsp,jspf,jspx,tag,tagx,tld}"
---
<!-- workflow-init: jsp tv=3 -->
# JSP 규칙

출처: Jakarta Standard Tag Library 3.0 명세(4.2 c:out, 7.5 c:url, 15.5 fn:escapeXml), Jakarta Server Pages 4.0 명세(1.1 Page Authors, 3.3.3 Disabling Scripting Elements), Spring Framework JSP 태그 라이브러리(escapeBody), OWASP Cross Site Scripting Prevention·DOM based XSS Prevention·CSRF Prevention Cheat Sheet, workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

## 출력과 XSS

- **JSP-001** 화면에 출력하는 값은 `<c:out value="${...}"/>`로 쓴다. 템플릿 텍스트에 EL(`${...}`)을 그대로 쓰면 이스케이프되지 않는다. (JSTL 4.2 c:out, COMMON-012)
  - 좋은 예: `<td><c:out value="${result.nttSj}"/></td>` / 나쁜 예: `<td>${result.nttSj}</td>`
- **JSP-002** HTML 속성 값은 따옴표로 감싸고, 그 안에서는 `${fn:escapeXml(...)}`를 쓴다. `<c:out>`에 `escapeXml="false"`를 쓰지 않는다. `href`·`src`·`action`처럼 주소가 들어가는 속성은 JSP-013도 함께 지킨다. (JSTL 4.2, 15.5)
  - 좋은 예: `<input type="text" name="searchWrd" value="${fn:escapeXml(searchVO.searchWrd)}"/>`
- **JSP-003** 서버 값을 JavaScript에 넘길 때는 `data-*` 속성에 `fn:escapeXml`로 넣고 JS에서 읽는다. 기존 화면에서 `<script>` 안에 꼭 넣어야 하면 `<spring:escapeBody javaScriptEscape="true">`로 인코딩한 값만 따옴표 안에 넣는다. HTML용 이스케이프(`c:out`, `fn:escapeXml`)는 JavaScript 문맥을 막지 못한다. 신뢰할 수 없는 값을 인라인 이벤트 속성(`onclick` 등)에 넣지 않고, JS에서 화면에 넣을 때는 `innerHTML`·`.html()` 대신 `textContent`·`.text()`를 쓴다. (OWASP XSS: JavaScript Contexts, DOM based XSS, COMMON-013)
- **JSP-004** 새 화면에서는 `onclick` 같은 인라인 이벤트 속성 대신 별도 JS 파일에서 이벤트를 연결한다. (새 파일) (OWASP XSS: HTML Attribute Contexts)

## 구조

- **JSP-010** 새로 쓰거나 고치는 부분에 스크립틀릿(`<% %>`, `<%= %>`, `<%! %>`)을 쓰지 않는다. JSTL, EL, 커스텀 태그를 쓴다. (JSP 1.1 Page Authors, 3.3.3)
- **JSP-011** JSP에서 DB 조회나 업무 처리를 하지 않는다. Controller가 Model에 담은 값만 출력한다. (workflow 기준, COMMON-031)
- **JSP-012** 공통 헤더·메뉴·푸터·스크립트 로드는 프로젝트의 공통 include나 레이아웃(Tiles, SiteMesh 등)을 쓰고 화면마다 복사하지 않는다. (workflow 기준)
- **JSP-013** 링크·폼 주소는 `<c:url>`로 만들어 컨텍스트 경로를 하드코딩하지 않고, 쿼리 값은 `<c:param>`으로 넣는다. 사용자 입력이나 DB 값이 주소 자체(`<c:url value>`나 속성 값)에 들어가면, 먼저 내부 경로이거나 `http`·`https` 주소인지 확인하고(HTML 이스케이프는 `javascript:` 주소를 막지 못한다), 확인한 주소를 따옴표로 감싼 속성에 `fn:escapeXml`로 넣는다. `<c:url>`은 `<c:param>` 값만 URL 인코딩하고 결과를 HTML 이스케이프하지 않으므로, 이때는 `var`로 받아 `fn:escapeXml`을 거쳐 출력한다. (JSTL 7.5, OWASP XSS: URL Contexts, JSP-002)
  - 좋은 예: `<c:url var="linkUrl" value="${checkedUrl}"/>` 뒤에 `<a href="${fn:escapeXml(linkUrl)}">` / 나쁜 예: `<a href="<c:url value='${result.linkUrl}'/>">`
- **JSP-014** 데이터를 바꾸는 요청(등록·수정·삭제)은 폼 POST로 보내고 GET 링크로 만들지 않는다. 프로젝트가 CSRF 토큰을 쓰면 그 폼과 AJAX 요청에 토큰을 넣는다. (workflow 기준, COMMON-017)
- **JSP-015** 화면 문구 중 메시지로 관리하는 것(오류·안내 문구)은 프로젝트의 메시지 태그(`<spring:message>` 등)로 출력하고 JSP에 직접 쓰지 않는다. (workflow 기준)

없앤 규칙: 없음
