---
paths:
  - "**/*.java"
  - "**/egovframework/**/*.xml"
  - "**/WEB-INF/config/**/*.xml"
---
<!-- workflow-init: egov4 tv=3 -->
# 전자정부 표준프레임워크 4.x 규칙

출처: eGovFrame 실행환경 소스 v4.3.2-Final(github.com/eGovFramework/egovframe-runtime), 공식 웹 샘플 v4.3.0(github.com/eGovFramework/egovframe-web-sample), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다. 실행환경 패키지는 `org.egovframe.rte`다. (3.x의 `egovframework.rte`가 4.0에서 바뀌었다) 프로젝트 자신의 패키지(`egovframework.<프로젝트>` 등)와 구별한다. 규칙 번호는 `egov3.md`와 같은 내용이면 같은 번호다.

## 구조와 이름

- **EGOV4-001** 업무 기능은 `<기능>.web`(Controller), `<기능>.service`(Service 인터페이스, VO), `<기능>.service.impl`(ServiceImpl, Mapper·DAO) 패키지로 나눈다. (새 파일) (공식 샘플 `egovframework.example.sample`)
- **EGOV4-002** 새 클래스 이름은 프로젝트에 이미 있는 관례(`Egov` 접두어 여부 등)를 따른다. 관례가 없으면 `<기능>Controller`, `<기능>Service`, `<기능>ServiceImpl`, `<기능>Mapper`, `<기능>VO`로 짓는다. (새 파일) (공식 샘플, workflow 기준)
- **EGOV4-003** ServiceImpl은 `org.egovframe.rte.fdl.cmmn.EgovAbstractServiceImpl`을 상속하고 Service 인터페이스를 구현한다. (새 파일) (실행환경 소스, 공식 샘플)
- **EGOV4-004** 새 Service를 만들기 전에 프로젝트가 트랜잭션을 거는 방식을 확인한다. `context-transaction.xml` 같은 설정의 이름·패키지 기반 pointcut(`execution(* <패키지>..impl.*Impl.*(..))` 같은 식)으로 걸면, ServiceImpl 클래스 이름은 `Impl`로 끝내고 `service.impl` 패키지처럼 그 pointcut에 걸리는 곳에 둔다. `@Transactional`이나 다른 pointcut으로 걸면 그 방식에 맞추고, 이름과 패키지는 EGOV4-001·002를 따른다. (공식 샘플 context-transaction.xml, COMMON-032)

## 데이터 접근

- **EGOV4-010** MyBatis Mapper는 `org.egovframe.rte.psl.dataaccess.mapper.Mapper` 애너테이션(`@Mapper`)을 붙인 인터페이스로 만들고, `context-mapper.xml`의 `MapperConfigurer` `basePackage` 안에 둔다. 프로젝트가 DAO 클래스 방식(`org.egovframe.rte.psl.dataaccess.EgovAbstractMapper` 상속)을 쓰면 그 방식을 따른다. (새 파일) (공식 샘플 SampleMapper, context-mapper.xml)
- **EGOV4-011** iBATIS를 쓰는 프로젝트의 DAO는 `org.egovframe.rte.psl.dataaccess.EgovAbstractDAO`를 상속한다. (새 파일) (실행환경 소스)
- **EGOV4-012** Mapper XML은 `context-mapper.xml`의 `mapperLocations` 패턴(예: `egovframework/sqlmap/<모듈>/mappers/*.xml`)에 맞는 위치에 둔다. 패턴 밖에 두면 읽히지 않는다. (공식 샘플 context-mapper.xml)
- **EGOV4-013** 프로젝트가 ID 생성 서비스(`org.egovframe.rte.fdl.idgnr.EgovIdGnrService`)를 쓰면 새 ID는 ServiceImpl에서 그 서비스로 만들어 VO에 넣은 뒤 Mapper·DAO를 부른다. (공식 샘플 EgovSampleServiceImpl)

## 예외와 검증

- **EGOV4-020** 업무 오류는 ServiceImpl에서 `throw processException("<메시지 키>")`로 던진다. `processException`은 예외를 돌려주기만 하므로 `throw`를 붙인다. 문구는 메시지 프로퍼티에 키로 두고 코드에 쓰지 않는다. 이 예외(`EgovBizException`)는 checked 예외라서, 트랜잭션 설정에 `rollback-for`(`Exception` 등)가 없거나 `@Transactional`에 `rollbackFor`가 없으면 롤백되지 않는다. 새 Service 메서드에 적용되는 롤백 설정을 확인한다. (COMMON-034) (실행환경 소스 EgovAbstractServiceImpl, 공식 샘플)
- **EGOV4-021** Controller에서 예외를 잡아 오류 문구를 직접 만들지 않는다. 프로젝트의 예외 화면 매핑(`SimpleMappingExceptionResolver`의 `EgovBizException`, `DataAccessException` 매핑 등)에 맡긴다. (공식 샘플 dispatcher-servlet.xml, COMMON-015)
- **EGOV4-022** 요청 값 검증은 프로젝트가 쓰는 검증기(`DefaultBeanValidator`와 `validator.xml` 등)로 Controller에서 하고, 오류가 있으면 입력 화면을 다시 보여 준다. (공식 샘플 EgovSampleController)

## 실행환경

- **EGOV4-030** 의존성 주입은 그 파일이 이미 쓰는 방식을 따른다. 새 파일은 프로젝트에서 많이 쓰는 방식(생성자 주입 또는 `@Resource(name = "...")`)을 따른다. (새 파일) (workflow 기준)
- **EGOV4-031** 실행환경(`org.egovframe.rte.*`)과 공통컴포넌트 소스를 고치지 않는다. 동작을 바꿔야 하면 프로젝트 패키지에 상속·구현 클래스를 만든다. (workflow 기준)
- **EGOV4-032** 3.x 실행환경 패키지(`egovframework.rte.*`)를 import하지 않는다. (workflow 기준)

없앤 규칙: 없음
