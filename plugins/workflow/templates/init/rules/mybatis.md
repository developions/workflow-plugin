---
paths:
  - "**/*Mapper.xml"
  - "**/mapper/**/*.xml"
  - "**/mappers/**/*.xml"
  - "**/sqlmap/**/*.xml"
  - "**/*{Mapper,Dao,DAO}.java"
  - "**/mybatis-config.xml"
  - "**/sql-mapper-config.xml"
---
<!-- workflow-init: mybatis tv=2 -->
# MyBatis 규칙

출처: MyBatis 3 문서 3.5.19(Mapper XML Files, Dynamic SQL, Java API, Getting Started), MyBatis-Spring 문서(Transactions), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

## 파라미터

- **MYBATIS-001** 값은 `#{}`로 넘긴다. `${}`는 값을 그대로 SQL에 끼워 넣으므로 사용자 입력을 넣지 않는다. LIKE 검색도 `#{}`와 DB의 문자열 연결로 만든다. (Mapper XML: String Substitution)
  - 좋은 예: `WHERE USER_ID = #{userId}`, `LIKE '%' || #{keyword} || '%'`(Oracle·PostgreSQL), `LIKE CONCAT('%', #{keyword}, '%')`(MySQL) / 나쁜 예: `WHERE USER_ID = '${userId}'`, `LIKE '%${keyword}%'`
- **MYBATIS-002** 정렬 컬럼·정렬 방향·테이블 이름처럼 `${}`가 꼭 필요한 곳에는 Java 코드에서 허용 목록으로 고른 값만 넘긴다. 그 SQL 옆에 허용 목록이 있는 위치를 주석으로 남긴다. (String Substitution, COMMON-011)

## Mapper 구성

- **MYBATIS-003** Mapper 인터페이스 방식이면 XML의 `namespace`는 Mapper 인터페이스의 전체 이름(패키지 포함)으로 쓴다. DAO 클래스에서 문자열 id로 부르는 방식이면 기존 XML의 namespace 규칙을 따른다. (새 파일) (Getting Started: A note about namespaces)
- **MYBATIS-004** 한 statement에 `resultType`과 `resultMap`을 함께 쓰지 않는다. 컬럼과 프로퍼티 이름이 같거나 별칭(`AS`)으로 맞출 수 있으면 `resultType`, 이름이 다르거나 중첩 객체(association·collection)가 있으면 `resultMap`을 쓴다. (Mapper XML: select, Result Maps)
- **MYBATIS-005** Mapper·DAO에서 커밋·롤백하지 않는다. 트랜잭션은 Service 계층에서 Spring이 관리한다. 주입받은 Mapper나 `SqlSessionTemplate`으로 실행하고 `openSession()`으로 세션을 따로 열지 않는다. 데이터소스가 여럿이면 Mapper의 세션 팩토리와 Service의 트랜잭션 매니저가 같은 데이터소스를 쓰는지 확인한다. (MyBatis-Spring: Transactions, COMMON-032)
- **MYBATIS-006** 새로 쓰거나 이름을 바꾸는 Mapper 메서드는 XML statement의 `id`와 이름을 같게 한다. 같은 이름의 오버로드 메서드에 서로 다른 SQL을 두지 않는다. DAO에서 문자열 id로 부르면 `namespace.id`가 실제 XML과 맞는지 확인한다. (Getting Started)
- **MYBATIS-007** Mapper 메서드가 인자를 둘 이상 받으면 `@Param`으로 이름을 붙이거나 VO 하나로 묶어 넘기고, XML의 `#{}`·`<if test>`·`<foreach collection>`에는 그 이름을 쓴다. (Java API: @Param)

## SQL 작성

- **MYBATIS-010** 조건이 바뀌는 SQL은 `<where>`·`<set>`·`<if>`·`<choose>`로 만든다. `WHERE 1=1` 뒤에 조건을 이어 붙이거나 Java에서 조건 문자열을 만들어 넘기지 않는다. (Dynamic SQL: if, choose, trim/where/set)
- **MYBATIS-011** `IN` 조건은 `<foreach>`로 만든다. 목록이 비면 SQL 오류가 나거나 조건이 빠진다. 수정·삭제·조회할 대상 ID 목록이 비면 SQL을 부르지 않거나 0건으로 처리하고, `IN` 조건을 `<if>`로 통째로 빼서 대상이 넓어지게 하지 않는다. 검색 필터처럼 빈 목록이 "조건 없음"인 경우에만 `<if>`로 뺀다. (Dynamic SQL: foreach. 빈 목록 처리는 workflow 기준)
- **MYBATIS-012** `UPDATE`·`DELETE`에는 반드시 조건을 둔다. 조건이 `<if>`로 만들어지면 조건이 모두 빠졌을 때 전체 행이 바뀌지 않게 필수 조건을 `<if>` 밖에 둔다. (workflow 기준)
- **MYBATIS-013** `SELECT *`를 쓰지 않고 필요한 컬럼을 적는다. (workflow 기준)
- **MYBATIS-014** SQL 안의 `<`, `>`, `&`는 `<![CDATA[ ]]>`로 감싸거나 `&lt;`, `&gt;`, `&amp;`로 쓴다. (workflow 기준)
- **MYBATIS-015** 자동 증가 키는 `useGeneratedKeys`와 `keyProperty`로, 시퀀스 같은 키는 `<selectKey>`로 받는다. 프로젝트가 ID 생성 서비스를 쓰면 그것을 따른다. (Mapper XML: insert, update and delete)
- **MYBATIS-016** `<if test>`에서 문자열을 한 글자 문자와 비교할 때 작은따옴표로 쓰지 않는다. `'A'`는 문자(char)로 읽혀 비교가 틀리거나 `NumberFormatException`이 난다. (workflow 기준)
  - 좋은 예: `<if test='type == "A"'>` / 나쁜 예: `<if test="type == 'A'">`
- **MYBATIS-017** `<set>`으로 만드는 부분 수정은 바꿀 컬럼이 하나 이상일 때만 실행한다. 값을 지울 수 있는 컬럼은 "입력하지 않음"과 "NULL로 지움"을 구분해 처리한다. (Dynamic SQL: trim/where/set, workflow 기준)
- **MYBATIS-018** 이전 값에 따라 결과가 달라지는 변경(재고 차감, 상태 전이 등)은 조건을 `UPDATE`의 `WHERE`에 넣고 바뀐 행 수를 확인하거나, 같은 트랜잭션에서 행을 잠근(`SELECT ... FOR UPDATE`) 뒤 검사하고 바꾼다. 바뀐 행 수가 기대와 다르면 성공으로 처리하지 않는다. (workflow 기준)
- **MYBATIS-019** 목록 페이징은 DB에서 그 범위만 읽고, 전체를 읽어 Java에서 자르지 않는다. 페이지 크기에는 서버에서 상한을 둔다. `ORDER BY`에는 순서를 하나로 정하는 고유 키를 넣는다. 전체 건수 SQL에는 목록과 같은 검색·권한 조건을 쓴다. (workflow 기준)

없앤 규칙: 없음
