---
paths:
  - "**/*.java"
---
<!-- workflow-init: java tv=4 -->
# Java 코딩 규칙

출처: 네이버 캠퍼스 핵데이 Java 코딩 컨벤션 v1.2.0(괄호 안 번호는 그 문서의 절. 문장은 직접 썼다), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다. 포맷은 `포맷` 절의 규칙만 두고, 그 밖의 공백·빈 줄·import 순서는 프로젝트의 포매터 설정과 IDE 자동 정리에 맡긴다. 특정 Java 버전에서만 쓸 수 있는 기능을 요구하는 규칙은 두지 않는다.

## 이름

- **JAVA-001** 식별자에는 영문 대소문자, 숫자, 밑줄(`_`)만 쓴다. (2.1)
- **JAVA-002** 한국어 발음을 영문으로 옮긴 이름을 쓰지 않는다. 고유명사와 프로젝트가 정한 업무 용어는 예외다. (2.2)
  - 좋은 예: `moneyAmount` / 나쁜 예: `donAek`
- **JAVA-003** 패키지 이름은 소문자로만 쓰고 밑줄과 대문자를 쓰지 않는다. (2.4)
- **JAVA-004** 클래스·인터페이스 이름은 UpperCamelCase로 쓴다. 클래스는 명사, 인터페이스는 명사나 형용사로 짓는다. (2.5, 2.6, 2.7)
- **JAVA-005** 약어는 첫 글자만 대문자로 쓰고, lowerCamelCase 이름의 첫 단어이면 모두 소문자로 쓴다. 모두 대문자로 쓸 약어는 프로젝트가 정한 목록에 있는 것과, 프로젝트 클래스 이름에 이미 쓰는 접미어(`VO`, `DAO` 등)만이다. (2.3)
  - 좋은 예: `HttpApiUrl`, `httpClient` / 나쁜 예: `HTTPAPIURL`, `HttpClient`(변수 이름)
- **JAVA-006** 테스트 클래스 이름은 `Test`로 끝낸다. (2.8)
- **JAVA-007** 메서드 이름은 lowerCamelCase로 쓰고 동사로 시작한다. 변환 메서드(`toString`)와 빌더 메서드(`withName`)는 전치사로 시작할 수 있다. 테스트 메서드 이름에는 밑줄을 쓸 수 있다. (2.9, 2.10)
- **JAVA-008** 상수(값이 바뀌지 않는 `static final` 필드)는 대문자와 밑줄로 쓴다. (2.11)
  - 좋은 예: `MAX_RETRY_COUNT`
- **JAVA-009** 상수가 아닌 필드, 지역 변수, 파라미터는 lowerCamelCase로 쓴다. (2.12)
- **JAVA-010** 메서드 블록보다 범위가 넓은 변수에 한 글자 이름을 쓰지 않는다. 짧은 반복문의 인덱스는 예외다. (2.13)

## 파일과 선언

- **JAVA-020** 소스 파일은 UTF-8로 저장한다. (1.1)
- **JAVA-021** 소스 파일 하나에는 최상위 클래스를 하나만 둔다. (3.1)
- **JAVA-022** import에 와일드카드(`*`)를 쓰지 않는다. static import는 예외다. (3.2)
- **JAVA-023** 제한자는 `public protected private abstract static final transient volatile synchronized native strictfp` 순서로 쓴다. (3.3)
- **JAVA-024** 선언문 하나에 변수를 하나만 선언한다. (3.6)
  - 좋은 예: `int base;` `int weight;` / 나쁜 예: `int base, weight;`
- **JAVA-025** 배열 대괄호는 변수 이름이 아니라 타입 뒤에 쓴다. (3.7)
  - 좋은 예: `String[] names` / 나쁜 예: `String names[]`
- **JAVA-026** `long` 리터럴에는 대문자 `L`을 붙인다. (3.8)
- **JAVA-027** 줄바꿈·탭 같은 특수 문자는 8진수·유니코드 이스케이프 대신 `\n`, `\t` 같은 전용 이스케이프로 쓴다. (3.9)
- **JAVA-028** `if`·`for`·`while`·`do` 본문이 한 줄이어도 중괄호를 쓴다. (5.4)

## 예외와 로깅

- **JAVA-030** `System.out`·`System.err`와 `printStackTrace()`로 출력하지 않는다. 프로젝트의 로거를 쓴다. (workflow 기준)
- **JAVA-031** 컬렉션을 돌려주는 메서드는 결과가 없을 때 `null` 대신 빈 컬렉션을 돌려준다. (workflow 기준)
- **JAVA-032** 문자열 상수와 비교할 때는 상수 쪽에서 `equals`를 부른다. (workflow 기준)
  - 좋은 예: `"Y".equals(useAt)` / 나쁜 예: `useAt.equals("Y")`

## 상태와 자원

- **JAVA-040** Controller·Service·DAO처럼 Spring이 하나만 만들어 여러 요청이 함께 쓰는 Bean의 인스턴스 필드와 `static` 필드에 요청별 값(사용자 정보, 검색 VO, 중간 결과)을 두지 않는다. 메서드 인자와 지역 변수로 넘긴다. `SimpleDateFormat`처럼 스레드에 안전하지 않은 객체를 공유 필드에 두지 않는다. (workflow 기준)
- **JAVA-041** 코드에서 직접 연 파일·네트워크 스트림과 JDBC 자원은 예외가 나도 닫히게 한다. (`finally` 또는 프로젝트의 자원 해제 유틸) 프레임워크가 관리하는 자원은 직접 닫지 않는다. (workflow 기준)
- **JAVA-042** 금액처럼 10진 값이 정확해야 하는 계산에 `float`·`double`을 쓰지 않고 `BigDecimal`이나 정수 최소 단위를 쓴다. `BigDecimal`은 문자열이나 정수로 만들고 `new BigDecimal(double)`을 쓰지 않는다. 나눗셈에는 자릿수와 반올림 방식을 지정한다. (workflow 기준)
- **JAVA-043** 문자열 내용을 `==`·`!=`로 비교하지 않고 `equals`로 비교한다. (workflow 기준)

## 포맷

- **JAVA-050** 들여쓰기·줄 너비·중괄호 위치는 항목마다 정한다. 프로젝트의 Java 포맷 설정(Checkstyle 설정, IDE 포매터 설정 파일, `.editorconfig`)이 그 항목을 정했으면 설정을 따른다. 설정끼리 다르면 빌드에서 검사하는 Checkstyle, IDE 포매터 설정 파일, `.editorconfig` 순으로 따른다. 어느 설정도 정하지 않은 항목은, 기존 파일을 고칠 때는 그 파일이 쓰는 방식을 따라 고친 줄만 다른 포맷이 되지 않게 하고, 새 파일은 하드탭(탭 크기 4), 줄 너비 120자, K&R 중괄호로 쓴다. K&R 중괄호는 여는 중괄호를 줄 끝에 두고, `else`·`catch`·`finally`와 `do-while`의 `while`을 닫는 중괄호와 같은 줄에 쓰는 방식이다. JAVA-051·052도 포맷 설정이 다르게 정했으면 설정을 따른다. (4.1, 4.2, 5.1, 5.2, 6.1. 항목별 판단, 설정 간 순서, 기존 파일을 따르는 부분은 workflow 기준)
- **JAVA-051** 한 줄에는 문장을 하나만 쓴다. (3.5)
  - 좋은 예: `count++;` 다음 줄에 `total += price;` / 나쁜 예: `count++; total += price;`
- **JAVA-052** 클래스·인터페이스·메서드·생성자에 붙는 애너테이션은 하나마다 줄을 바꿔 쓴다. 파라미터가 없는 애너테이션 하나만 붙을 때는 선언과 같은 줄에 둘 수 있다. (3.4)
  - 좋은 예: `@Override public String toString()` / 나쁜 예: `@Transactional(readOnly = true) @Override public List<UserVO> selectUserList(...)`

없앤 규칙: 없음
