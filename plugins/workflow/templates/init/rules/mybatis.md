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
<!-- workflow-init: mybatis tv=1 -->
# MyBatis 규칙

출처: MyBatis 3 문서 3.5.19(Mapper XML Files, Dynamic SQL, Getting Started), MyBatis-Spring 문서(Transactions), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

## 파라미터

- **MYBATIS-001** 값은 `#{}`로 넘긴다. `${}`는 값을 그대로 SQL에 끼워 넣으므로 사용자 입력을 넣지 않는다. (Mapper XML: String Substitution)
  - 좋은 예: `WHERE USER_ID = #{userId}` / 나쁜 예: `WHERE USER_ID = '${userId}'`
- **MYBATIS-002** 정렬 컬럼·정렬 방향·테이블 이름처럼 `${}`가 꼭 필요한 곳에는 Java 코드에서 허용 목록으로 고른 값만 넘긴다. 그 SQL 옆에 허용 목록이 있는 위치를 주석으로 남긴다. (String Substitution, COMMON-011)

## Mapper 구성

- **MYBATIS-003** Mapper 인터페이스 방식이면 XML의 `namespace`는 Mapper 인터페이스의 전체 이름(패키지 포함)으로 쓰고, statement `id`는 인터페이스 메서드 이름과 같게 한다. DAO 클래스에서 문자열 id로 부르는 방식이면 기존 XML의 namespace 규칙을 따른다. (새 파일) (Getting Started: A note about namespaces)
- **MYBATIS-004** 한 statement에 `resultType`과 `resultMap`을 함께 쓰지 않는다. 컬럼과 프로퍼티 이름이 같거나 별칭(`AS`)으로 맞출 수 있으면 `resultType`, 이름이 다르거나 중첩 객체(association·collection)가 있으면 `resultMap`을 쓴다. (Mapper XML: select, Result Maps)
- **MYBATIS-005** Mapper·DAO에서 커밋·롤백하지 않는다. 트랜잭션은 Service 계층에서 Spring이 관리한다. (MyBatis-Spring: Transactions, COMMON-032)

## SQL 작성

- **MYBATIS-010** 조건이 바뀌는 SQL은 `<where>`·`<set>`·`<if>`·`<choose>`로 만든다. `WHERE 1=1` 뒤에 조건을 이어 붙이거나 Java에서 조건 문자열을 만들어 넘기지 않는다. (Dynamic SQL: if, choose, trim/where/set)
- **MYBATIS-011** `IN` 조건은 `<foreach>`로 만든다. 목록이 비면 SQL 오류가 나거나 조건이 빠지므로, 호출하기 전에 비었는지 확인하거나 `<if>`로 막는다. (Dynamic SQL: foreach. 빈 목록 처리는 workflow 기준)
- **MYBATIS-012** `UPDATE`·`DELETE`에는 반드시 조건을 둔다. 조건이 `<if>`로 만들어지면 조건이 모두 빠졌을 때 전체 행이 바뀌지 않게 필수 조건을 `<if>` 밖에 둔다. (workflow 기준)
- **MYBATIS-013** `SELECT *`를 쓰지 않고 필요한 컬럼을 적는다. (workflow 기준)
- **MYBATIS-014** SQL 안의 `<`, `>`, `&`는 `<![CDATA[ ]]>`로 감싸거나 `&lt;`, `&gt;`, `&amp;`로 쓴다. (workflow 기준)
- **MYBATIS-015** 자동 증가 키는 `useGeneratedKeys`와 `keyProperty`로, 시퀀스 같은 키는 `<selectKey>`로 받는다. 프로젝트가 ID 생성 서비스를 쓰면 그것을 따른다. (Mapper XML: insert, update and delete)

없앤 규칙: 없음
