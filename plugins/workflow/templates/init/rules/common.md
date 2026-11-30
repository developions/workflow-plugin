<!-- workflow-init: common tv=1 -->
# 공통 코드 규칙

출처: OWASP Cheat Sheet Series(SQL Injection Prevention, Cross Site Scripting Prevention, Error Handling, Logging, Secrets Management), OWASP Top 10 2025, Spring Framework Reference(Using @Transactional), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 이 규칙의 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

## 적용 범위

- **COMMON-001** 이 규칙들은 새로 쓰거나 고치는 코드에 적용한다. 기존 코드를 규칙에 맞추려고 요청 범위 밖의 코드를 고치지 않는다.
- **COMMON-002** 파일을 새로 만들거나 고치기 전에, 그 파일 종류에 해당하는 `.claude/rules/workflow/` 규칙 파일(`java.md`, `mybatis.md`, `jsp.md`, `egov3.md`, `egov4.md` 중 있는 것)을 먼저 읽는다.
- **COMMON-003** `(새 파일)`이 붙은 규칙은 새로 만드는 파일에만 적용한다. 기존 파일을 고칠 때는 그 파일이 이미 쓰는 방식을 따른다. 표시가 없는 규칙은 새로 쓰거나 고치는 메서드·SQL 문·화면 블록 단위로 적용한다.

## 보안

- **COMMON-010** SQL에 사용자 입력을 문자열로 이어 붙이지 않는다. 값은 바인딩 파라미터(PreparedStatement, MyBatis `#{}`, JPA 파라미터)로 넘긴다.
- **COMMON-011** 바인딩할 수 없는 부분(테이블·컬럼 이름, 정렬 방향)은 코드에 정해 둔 허용 목록의 값으로만 바꿔 넣고, 목록에 없는 값은 거부한다. 입력을 직접 이스케이프해서 쓰지 않는다.
- **COMMON-012** 화면에 출력하는 신뢰할 수 없는 값은 출력 위치(HTML 본문, HTML 속성, JavaScript, URL)에 맞는 방식으로 인코딩한다. 프레임워크·태그가 기본으로 하는 이스케이프를 끄지 않는다.
- **COMMON-013** `<script>` 블록 안에 신뢰할 수 없는 값을 그대로 넣지 않는다. 넣어야 하면 JavaScript 문자열용 인코딩을 거친 값만 따옴표 안에 넣는다.
- **COMMON-014** 비밀번호·API 키·토큰·인증서 같은 비밀 값을 소스 코드와 커밋되는 설정 파일에 쓰지 않는다. 환경 변수, 서버 설정, 비밀 저장소에서 읽는다.
- **COMMON-015** 사용자에게 돌려주는 오류 응답·오류 화면에 스택 트레이스, SQL, 내부 클래스 이름, 서버 경로를 넣지 않는다. 상세 내용은 서버 로그에 남기고, 오류는 프로젝트의 전역 처리기(`@ControllerAdvice`, `SimpleMappingExceptionResolver`, `web.xml` error-page 등)에서 처리한다.
- **COMMON-016** 권한이 필요한 기능은 서버에서 권한을 확인한다. 화면에서 버튼·메뉴를 숨기는 것만으로 막지 않는다.

## 로깅

- **COMMON-020** 로그에 비밀번호, 세션 ID, 액세스 토큰, 개인정보, DB 접속 문자열, 암호화 키를 남기지 않는다. 꼭 필요하면 가리거나 일부만 남긴다.
- **COMMON-021** 로그 메시지를 문자열 연결로 만들지 않고 로거의 자리표시자를 쓴다. (`log.info("id={}", id)`) 사용자 입력을 로그에 남길 때는 줄바꿈 문자(CR·LF)를 지우거나 인코딩한다.
- **COMMON-022** 예외를 잡아서 아무것도 하지 않고 버리지 않는다. 처리하지 않을 예외는 원인 예외를 담아 다시 던진다. 같은 예외를 여러 계층에서 반복해 로그로 남기지 않는다.

## 계층과 트랜잭션

- **COMMON-030** 호출 방향은 Controller → Service → DAO/Mapper다. Controller가 DAO/Mapper를 직접 부르지 않고, 아래 계층이 위 계층을 부르지 않는다.
- **COMMON-031** Controller는 요청 값 검증과 응답·화면 데이터 변환만 하고, 업무 규칙은 Service에 둔다.
- **COMMON-032** 트랜잭션 경계는 Service 계층에 둔다. Controller와 DAO/Mapper에 트랜잭션을 걸지 않는다. 프로젝트가 AOP 설정(`tx:advice`와 pointcut)으로 트랜잭션을 걸면, 새 Service 클래스·메서드 이름이 그 pointcut에 걸리는지 확인한다.
- **COMMON-033** `@Transactional`을 쓰는 프로젝트에서는 같은 클래스 안에서 부른 메서드에 트랜잭션 설정이 적용되지 않는다(프록시 방식). 트랜잭션이 따로 필요한 메서드는 다른 Bean을 거쳐 부른다.
- **COMMON-034** `@Transactional`의 기본 롤백은 RuntimeException·Error에만 일어난다. checked 예외에도 롤백이 필요하면 `rollbackFor`를 지정하거나 프로젝트의 트랜잭션 설정(`rollback-for`)을 따른다.

없앤 규칙: 없음
