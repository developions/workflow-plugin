---
paths:
  - "**/*.java"
---
<!-- workflow-init: java tv=1 -->
# Java 코딩 규칙

출처: 네이버 캠퍼스 핵데이 Java 코딩 컨벤션 v1.2.0(괄호 안 번호는 그 문서의 절. 문장은 직접 썼다), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다. 들여쓰기·줄 길이·공백 같은 포맷은 프로젝트의 포매터 설정을 따르고 여기서 다루지 않는다. 특정 Java 버전에서만 쓸 수 있는 기능을 요구하는 규칙은 두지 않는다.

## 이름

- **JAVA-001** 식별자에는 영문 대소문자, 숫자, 밑줄(`_`)만 쓴다. (2.1)
- **JAVA-002** 한국어 발음을 영문으로 옮긴 이름을 쓰지 않는다. 고유명사와 프로젝트가 정한 업무 용어는 예외다. (2.2)
  - 좋은 예: `moneyAmount` / 나쁜 예: `donAek`
- **JAVA-003** 패키지 이름은 소문자로만 쓰고 밑줄과 대문자를 쓰지 않는다. (2.4)
- **JAVA-004** 클래스·인터페이스 이름은 UpperCamelCase로 쓴다. 클래스는 명사, 인터페이스는 명사나 형용사로 짓는다. (2.5, 2.6, 2.7)
- **JAVA-005** 약어는 첫 글자만 대문자로 쓴다. 모두 대문자로 쓸 약어는 프로젝트가 정한 목록에 있는 것만이다. (2.3)
  - 좋은 예: `HttpApiUrl` / 나쁜 예: `HTTPAPIURL`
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

없앤 규칙: 없음
