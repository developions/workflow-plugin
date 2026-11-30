---
paths:
  - "**/*.{jsp,jspf,tag,tagx,tld}"
---
<!-- workflow-init: jsp tv=1 -->
# JSP 규칙

출처: Jakarta Standard Tag Library 3.0 명세(4.2 c:out, 15.5 fn:escapeXml), Jakarta Server Pages 4.0 명세(1.1 Page Authors, 3.3.3 Disabling Scripting Elements), OWASP Cross Site Scripting Prevention Cheat Sheet, workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

## 출력과 XSS

- **JSP-001** 화면에 출력하는 값은 `<c:out value="${...}"/>`로 쓴다. 템플릿 텍스트에 EL(`${...}`)을 그대로 쓰면 이스케이프되지 않는다. (JSTL 4.2 c:out, COMMON-012)
  - 좋은 예: `<td><c:out value="${result.nttSj}"/></td>` / 나쁜 예: `<td>${result.nttSj}</td>`
- **JSP-002** HTML 속성 값 안에서는 `${fn:escapeXml(...)}`를 쓴다. `<c:out>`에 `escapeXml="false"`를 쓰지 않는다. (JSTL 4.2, 15.5)
  - 좋은 예: `<input type="text" name="searchWrd" value="${fn:escapeXml(searchVO.searchWrd)}"/>`
- **JSP-003** `<script>` 안에 서버 값을 넣어야 하면 JavaScript 문자열용으로 인코딩한 값만 따옴표 안에 넣는다. HTML용 이스케이프(`c:out`, `fn:escapeXml`)는 JavaScript 문맥을 막지 못한다. (OWASP XSS: Dangerous Contexts, JavaScript Contexts, COMMON-013)
- **JSP-004** 새 화면에서는 `onclick` 같은 인라인 이벤트 속성 대신 별도 JS 파일에서 이벤트를 연결한다. (새 파일) (OWASP XSS: HTML Attribute Contexts)

## 구조

- **JSP-010** 새로 쓰거나 고치는 부분에 스크립틀릿(`<% %>`, `<%= %>`, `<%! %>`)을 쓰지 않는다. JSTL, EL, 커스텀 태그를 쓴다. (JSP 1.1 Page Authors, 3.3.3)
- **JSP-011** JSP에서 DB 조회나 업무 처리를 하지 않는다. Controller가 Model에 담은 값만 출력한다. (workflow 기준, COMMON-031)
- **JSP-012** 공통 헤더·메뉴·푸터·스크립트 로드는 프로젝트의 공통 include나 레이아웃(Tiles, SiteMesh 등)을 쓰고 화면마다 복사하지 않는다. (workflow 기준)
- **JSP-013** 링크·폼 주소는 `<c:url>`로 만들어 컨텍스트 경로를 하드코딩하지 않는다. (workflow 기준)
- **JSP-014** 데이터를 바꾸는 요청(등록·수정·삭제)은 폼 POST로 보내고 GET 링크로 만들지 않는다. (workflow 기준)
- **JSP-015** 화면 문구 중 메시지로 관리하는 것(오류·안내 문구)은 프로젝트의 메시지 태그(`<spring:message>` 등)로 출력하고 JSP에 직접 쓰지 않는다. (workflow 기준)

없앤 규칙: 없음
