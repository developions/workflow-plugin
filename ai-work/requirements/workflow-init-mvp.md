# workflow-init 최소 기능(MVP) 요구사항

- 작성: 2026-11-30
- 대상 버전: workflow 플러그인 1.10.0
- 사용: `/workflow:workflow-roadmap @ai-work/requirements/workflow-init-mvp.md` (7장의 업무 나누기를 따른다)
- 관계: 최종 목표는 [workflow-init.md](workflow-init.md)다. 이 문서는 그중 먼저 만들 최소 기능만 정한다. 뺀 요구 항목이 언제 들어오는지는 8장에 있다.

## 1. 목적

프로젝트에 **같은 문장의 코드 규칙 파일**을 깔아, 여러 프로젝트의 코드 규칙을 통일한다. 1.10.0은 여섯 가지 템플릿(`common`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`)을 그대로 복사하는 것과, workflow 커맨드가 읽는 CLAUDE.md의 `명령`·`git` 섹션을 갖추는 것까지만 한다.

## 2. 정해진 방향

| # | 사항 | 결정 |
|---|------|------|
| A | 통일 방법 | **복사.** 플러그인의 규칙 파일을 바이트 그대로 프로젝트에 복사한다. 선택값·조건·자리표시자가 없으므로 같은 버전이면 어느 프로젝트에서나 같은 파일이다. 모델은 규칙 파일의 내용을 직접 쓰지 않는다. (셸 복사 명령으로만 쓴다) |
| B | 소유 단위 | **파일 단위.** `.claude/rules/workflow/` 아래 파일은 플러그인 소유다. 커맨드가 통째로 덮어쓰고, 사람은 고치지 않는다. 프로젝트만의 규칙과 예외는 사람이 `.claude/rules/` 아래 다른 파일(예: `.claude/rules/project.md`)에 쓴다. 관리 블록·해시를 두지 않는다. |
| C | 규칙 내용의 출처 | 규칙 문장은 플러그인 템플릿 원문뿐이다. 기존 코드와 팀 문서는 규칙 문장의 출처가 아니다. |
| D | 기존 코드 적용 범위 | 규칙은 **새로 쓰거나 고치는 코드에만** 적용한다. 기존 코드를 규칙에 맞추려고 요청 범위 밖까지 고치지 않는다. 이 문장을 `common.md`에 둔다. |
| E | CLAUDE.md 범위 | `## 명령`·`## git` 두 섹션만 다룬다. 없으면 넣고, 있으면 고치지 않는다. 나머지 내용은 읽지도 고치지도 않는다. |
| F | eGovFrame | **3.x와 4.x**를 다룬다. 두 버전은 실행환경 패키지(3.x `egovframework.rte`, 4.x `org.egovframe.rte`)와 기반 Spring·Java 버전이 달라 규칙 문장의 클래스 이름이 다르다. 조건 렌더링이 없으므로 `egov3.md`·`egov4.md` 두 파일로 나누고, 감지한 버전의 파일 하나만 깐다. 2.x 이하가 감지되면 알리고 eGovFrame 규칙을 깔지 않는다. (`java`·`mybatis`·`jsp`·`common`은 그대로 깐다) |
| G | 범위 밖 | 선택값에 따라 문장이 달라져야 하는 규칙(javax/jakarta, 패키지 구조별 `paths` 등)은 1.10.0 템플릿에 넣지 않는다. 필요해지면 8장의 단계에서 렌더링과 함께 넣는다. |
| H | Java 버전 | `java.md`는 eGovFrame 3.x 프로젝트(Java 6~8)와 최신 프로젝트에 같은 파일로 깔린다. 그래서 특정 Java 버전 기능을 요구하는 규칙(`Optional`, 람다, try-with-resources, `var`, `record` 등을 쓰라는 규칙)은 넣지 않는다. 버전별 규칙은 8장의 선택값 단계에서 넣는다. |

## 3. 요구 항목

### 3.1 실행·입력

- M-01. 커맨드 파일은 `commands/workflow-init.md`다. frontmatter에 다른 커맨드와 같이 `description`, `argument-hint`, `disable-model-invocation: true`를 둔다. 실행은 `/workflow:workflow-init` (인자 없음)이다. 사용자만 실행한다.
- M-02. 인자가 있으면 무시하지 않고, 1.10.0은 인자를 받지 않는다고 알린 뒤 인자 없이 진행할지 묻는다.
- M-03. 대상 CLAUDE.md는 루트 `CLAUDE.md`다. 루트에 없고 `.claude/CLAUDE.md`가 있으면 그 파일을 쓴다. 둘 다 있으면 루트 파일을 쓰고 완료 보고에 알린다.
- M-04. git 저장소가 아니면 중단한다. (복사 비교와 커밋에 git을 쓴다)
- M-05. 모노레포·멀티모듈(하위 디렉토리마다 빌드 파일이 따로 있음)이 감지되면 1.10.0은 루트 기준으로만 한다고 알리고, `루트 기준으로 진행 (Recommended)` / `중단`을 묻는다.

### 3.2 템플릿

- M-06. 템플릿 위치는 `templates/init/rules/<이름>.md`다. 1.10.0 템플릿은 아래 여섯 개다. 설치 위치는 `.claude/rules/workflow/<이름>.md`다.

  | 템플릿 | 깔 조건 | 내용 | `paths` |
  |--------|---------|------|---------|
  | `common.md` | 항상 | D의 적용 범위 문장, 보안(SQL injection·XSS·비밀 값 하드코딩 금지·오류 응답에 내부 정보 노출 금지), 로깅, 계층 방향(Controller → Service → DAO/Mapper), 트랜잭션 경계는 Service, "새 파일을 만들기 전에 해당 rules 파일을 읽는다" | 없음 (항상 읽힘) |
  | `java.md` | Java 감지 | 네이버 캠퍼스 핵데이 Java 코딩 컨벤션 중 포맷 도구가 맡지 않는 것(명명, import 와일드카드 금지, 예외 처리, 로깅 placeholder 등. 1.14.0에서 포매터 설정이 없을 때의 포맷 기준 JAVA-050~052를 더함) | `**/*.java` |
  | `mybatis.md` | MyBatis 감지 | `${}` 금지(정렬 컬럼은 허용 목록), namespace는 Mapper FQCN, `<where>`·`<if>`·`<foreach>`, `SELECT *` 금지, resultMap 기준 | `**/*Mapper.xml`, `**/mapper/**/*.xml`, `**/*{Mapper,Dao,DAO}.java`, `**/mybatis-config.xml` |
  | `jsp.md` | JSP 감지 | 스크립틀릿 금지, 출력은 `<c:out>`·`fn:escapeXml`, 공통 레이아웃 include, inline script 대신 JS 파일 | `**/*.{jsp,jspf,tag,tagx,tld}` |
  | `egov3.md` | eGovFrame 3.x 감지 | eGovFrame 3.x 패키지 구조, ServiceImpl 공통 상위 클래스(`egovframework.rte` 계열), DAO 작성 방식(MyBatis `EgovAbstractMapper` / iBATIS `EgovAbstractDAO` 중 프로젝트가 쓰는 쪽을 따른다), 예외 처리 방식, ID 생성 서비스 | 업무 04가 3.x 프로젝트 구조로 정한다 |
  | `egov4.md` | eGovFrame 4.x 감지 | eGovFrame 4.x 패키지 구조, ServiceImpl 공통 상위 클래스(`org.egovframe.rte` 계열), Mapper/DAO 작성 방식, 예외 처리 방식, ID 생성 서비스 | 업무 04가 4.x 프로젝트 구조로 정한다 |

  - (1.12.0에서 더함) `git.md` — 깔 조건: 항상. 내용: 빌드·테스트가 깨진 상태로 커밋하지 않음, push된 커밋을 amend·rebase·force push 하지 않음(사용자가 커밋을 지정해 직접 지시하면 그 커밋만 예외), 커밋 제목 50자 안팎·마침표 없음·과거형 아님. 제목 형식 자체는 CLAUDE.md `git` 섹션이 정한다. AI 작성 표기(Co-Authored-By 등)는 다루지 않는다. `paths`: 없음 (항상 읽힘)
  - `egov3.md`와 `egov4.md`는 함께 깔리지 않는다. 같은 규칙은 두 파일에 같은 문장으로 쓰고, 클래스·패키지 이름만 버전에 맞게 쓴다. 두 파일에서 같은 내용의 규칙은 같은 번호를 쓴다. (`EGOV3-004`와 `EGOV4-004`가 같은 규칙. 버전을 올린 프로젝트의 예외 기록을 옮기기 쉽게 하기 위해서다)

- M-07. **파일 구성**: frontmatter(`paths`. `common.md`는 frontmatter 없음) → 표시 줄 `<!-- workflow-init: <이름> tv=<n> -->` → `# <제목>` → `출처:` 한 줄 → 규칙. 표시 줄은 템플릿 파일 안에 있어 복사로 그대로 들어간다. `tv`는 템플릿 내용을 바꿀 때마다 올린다.
- M-08. **규칙 ID**: 규칙마다 `COMMON-001`, `GIT-001`, `JAVA-001`, `MYBATIS-001`, `JSP-001`, `EGOV3-001`, `EGOV4-001` 형식의 ID를 붙인다. 한 번 쓴 ID는 다른 규칙에 다시 쓰지 않는다. 규칙을 없애면 템플릿 끝 `없앤 규칙:` 줄에 ID를 남긴다. 예외·리뷰 지적에서 규칙을 ID로 가리킨다.
- M-09. **적용 단위 표시**: 클래스 구조 전체에 걸리는 규칙(상속 구조, 주입 방식 등)에는 `(새 파일)`을 붙인다. 새로 만드는 파일에만 적용하고, 기존 파일을 고칠 때는 그 파일의 방식을 따른다.
- M-10. **템플릿 작성 기준**
  - 규칙 문장은 확인할 수 있는 문장으로 쓴다. ("필드 주입 대신 생성자 주입을 쓴다"는 되고, "깔끔하게 작성한다"는 안 된다)
  - 필요한 규칙에만 짧은 좋은 예·나쁜 예를 붙인다. 파일 하나는 100줄 이내다.
  - 한국어로 쓴다.
  - 들여쓰기·줄 길이 같은 포맷 규칙은 넣지 않는다. (포맷은 도구 설정의 몫이다) 예외: 1.14.0의 `java.md` JAVA-050~052 — 포매터 설정이 없는 프로젝트에서 포맷 기준이 비지 않게 한다
  - 참고 문서의 원문을 복사하지 않고 직접 쓴 문장으로 쓴다. 출처 없이 넣는 규칙은 출처를 `workflow 기준`으로 한다.
  - 6장의 참고 문서는 원문을 열어 확인하고, 확인 결과(URL, 버전·날짜, 라이선스, 근거가 된 절)를 규칙 ID별로 README 출처 표에 남긴다. 확인되지 않은 문서는 쓰지 않는다.
- M-11. 템플릿은 `.gitattributes`로 LF로 고정한다.

### 3.3 감지

- M-12. 빌드 파일과 파일 분포로 스택을 감지한다. 근거(`path:line`)를 함께 보여 준다.

  | 스택 | 감지 근거 |
  |------|-----------|
  | Java | `pom.xml`, `build.gradle(.kts)`, `**/*.java` |
  | MyBatis | `mybatis`·`mybatis-spring(-boot-starter)` 의존성, MyBatis DTD(`mybatis-3-mapper.dtd`)를 쓰는 `*Mapper.xml`. iBATIS(`ibatis`, `sqlMap` DTD)만 쓰면 MyBatis로 보지 않는다 |
  | JSP | `**/*.jsp`, `tomcat-embed-jasper`·`jstl` 의존성 |
  | eGovFrame 3.x | eGovFrame 3.x 실행환경 의존성(groupId·버전), `egovframework.rte` 패키지 |
  | eGovFrame 4.x | eGovFrame 4.x 실행환경 의존성(groupId·버전), `org.egovframe.rte` 패키지 |

  - eGovFrame 버전을 가르는 방법(groupId·artifactId·버전, 패키지)은 업무 01이 공식 문서로 확인한다. 2.x 이하는 다루지 않는다고 알린다.
  - 3.x와 4.x 근거가 함께 보이면(이관 중인 프로젝트) 둘 중 하나를 고르게 묻는다. 추천은 빌드 파일의 실행환경 의존성 버전이다.
  - iBATIS만 쓰는 프로젝트는 완료 보고에 "iBATIS 규칙 템플릿은 없다"고 알린다.
  - (구현하며 더함) eGovFrame 5.x 이상(`org.egovframe.rte` groupId에 하이픈 artifactId `egovframe-rte-*`, 버전 5.x)은 4.x와 import 패키지가 같아 import만으로는 가를 수 없다. 의존성 버전으로 가르고 5.x는 알림만 한다. 빌드 도구 없이 `WEB-INF/lib`에 jar를 두는 프로젝트는 jar 파일 이름의 버전을 근거로 쓴다.

- M-13. 감지된 스택을 AskUserQuestion(multiSelect)으로 확인받는다. 선택지는 감지된 것만이고(eGovFrame은 한 버전만 선택지에 오르므로 최대 4개라 질문 하나로 된다), 질문 본문에 모두 고르기를 추천한다고 적는다. 감지된 스택이 하나뿐이면 선택지가 2개 이상이어야 하므로 `<스택> 규칙 깔기 (Recommended)` / `깔지 않음`으로 묻는다. `common`은 묻지 않고 항상 깐다. (1.12.0부터 `git`도 같다) 감지된 스택이 하나도 없으면 `common.md`만 깔지 묻는다.
  - (1.16.0) React·TypeScript가 더해져 감지 스택이 최대 6개가 되므로 “최대 4개라 질문 하나로 된다”가 맞지 않게 됐다. 백엔드·프론트엔드 두 질문으로 나눈다. `ai-work/requirements/workflow-init-react.md` FE-07
- M-14. **명령 감지**: 빌드 도구별로 정한 규칙으로 빌드·테스트·단일 테스트·lint·로컬 실행 명령을 찾는다. (Maven Wrapper/Maven, Gradle Wrapper/Gradle, `package.json` scripts의 `build`·`test`·`lint`·`start`/`dev`) 감지 규칙 표는 업무 01이 정한다. 찾지 못한 것은 `(미정)`이다.
- M-15. **git 형식 감지**: `git log --format=%s -30`으로 커밋 제목 형식을, 브랜치 목록으로 브랜치 명명을 짐작한다. 짐작한 형식을 추천으로, 기본값(Conventional Commits, `<type>/<summary>`)을 다른 선택지로 묻는다. 관례가 보이지 않으면 묻지 않고 기본값을 쓴다.
- M-16. 명령에 비밀 값(비밀번호, 토큰, 접속 문자열의 계정)이 들어 있으면 그 부분을 `<비밀 값>`으로 바꿔 쓰고 알린다.

### 3.4 쓰기

- M-17. **규칙 파일 쓰기**: 셸 복사 명령으로 쓴다. (Bash `cp`, PowerShell `Copy-Item`) 모델이 Write 도구로 내용을 다시 쓰지 않는다. 이미 있는 파일은 템플릿과 비교해 아래 표대로 한다. 비교는 `git diff --no-index`로 하고 줄바꿈(CR) 차이만 있으면 같은 것으로 본다.

  | 설치된 파일 | 할 일 |
  |-------------|-------|
  | 없음 | 복사한다 |
  | 템플릿과 같음 | 아무것도 하지 않는다 |
  | 표시 줄 `tv`가 템플릿보다 낮음 (플러그인이 규칙을 고침) | diff를 보여 주고 `업데이트 (Recommended)` / `그대로 둠`을 묻는다 |
  | `tv`가 같은데 내용이 다름 (사람이 고침) | diff를 보여 주고 `템플릿으로 되돌림 (Recommended)` / `그대로 둠`을 묻는다. 고친 내용을 지키려면 `.claude/rules/project.md`로 옮기라고 안내한다 |
  | `tv`가 템플릿보다 높음 | 고치지 않고 "플러그인 업데이트 필요"로 알린다 |
  | 표시 줄이 없음 | 사람이 만든 파일로 보고 고치지 않고 알린다 |

- M-18. **스택이 꺼진 파일**: 감지되지 않거나 사용자가 고르지 않은 스택의 파일이 `.claude/rules/workflow/`에 있으면 `삭제` / `유지 (Recommended)`를 묻는다.
  - 예외: eGovFrame 버전이 바뀌어(3.x → 4.x) 새 버전 파일을 깔면, 옛 버전 파일은 `삭제 (Recommended)` / `유지`로 묻는다. 두 파일이 함께 있으면 같은 번호의 규칙이 다른 클래스 이름을 가리킨다.
- M-19. **기록 파일**: `.claude/workflow-init.yaml`에 켠 스택과 끈 스택만 남긴다. (`.claude/rules/` 아래에 두지 않는다. 그 아래 `.md`는 규칙으로 읽힌다) 다시 실행할 때 끈 스택은 다시 묻지 않고, 새로 감지된 스택만 묻는다. 형식은 업무 01이 정한다. 그 밖의 값(명령, 선택값)은 남기지 않는다.
- M-20. **CLAUDE.md `명령`·`git` 섹션**
  - 섹션이 없으면 파일 끝에 넣는다. CLAUDE.md가 없으면 이 두 섹션만으로 만든다. 섹션 형식은 업무 01이 정하되, `workflow-do`가 명령(`workflow-do.md`의 빌드·테스트·lint 찾기)과 커밋 형식(`메시지`)을 그대로 읽을 수 있어야 한다.
  - 같은 제목(`## 명령`·`## git`)이 있으면 고치지 않는다. 다른 제목 아래 같은 내용이 있으면(예: `## Commands`, `## Build`) 새로 넣지 않고 완료 보고에 알린다.
  - 기존 내용은 지우거나 고치지 않는다.
- M-21. **AGENTS.md**: CLAUDE.md가 없고 `AGENTS.md`가 있으면, CLAUDE.md를 만들면 Claude Code가 AGENTS.md를 읽지 않게 된다는 것을 알리고 CLAUDE.md 맨 위에 `@AGENTS.md` import를 넣을지 묻는다. (`넣는다 (Recommended)` / `넣지 않는다`)
- M-22. **미리보기와 확인**: 쓰기 전에 만들거나 바꿀 파일 목록, 규칙 파일별 규칙 수와 `tv`, CLAUDE.md에 넣을 섹션 내용을 보여 주고 질문 하나로 확인받는다. 선택지는 `적용하고 커밋 (Recommended)` / `적용만 (커밋하지 않음)` / `중단`이다. 바꿀 파일이 하나도 없으면 묻지 않고 `변경 없음`으로 끝낸다.

### 3.5 커밋

- M-23. README `git 처리`의 공통 규칙을 따른다. 현재 브랜치가 기본 브랜치이면 미리보기 질문 전에 새 브랜치(`chore/workflow-init` 또는 감지한 명명)를 만들지 묻는다.
- M-24. 이 커맨드가 만들거나 고친 파일만 스테이징한다. (`git add -A` 쓰지 않음) 대상 파일에 실행 전부터 미커밋 변경이 있었으면 미리보기에 적고 함께 커밋한다.
- M-25. 커밋 제목은 방금 정한 `git` 섹션의 형식을 따른다. 분류 자리는 문서 변경 값(정해진 값이 없으면 `docs`), 설명은 `workflow-init 규칙 적용`이다. 계획서가 없으므로 `Plan:` 줄은 붙이지 않는다. 훅이 실패하면 `--no-verify`로 우회하지 않고 스테이징을 되돌린 뒤 원인과 직접 커밋하는 명령을 완료 보고에 적는다. push는 하지 않는다.
- M-26. 커밋한 뒤 규칙 파일을 템플릿과 다시 비교해, 훅(포매터 등)이 바꿨으면 완료 보고에 경고하고 `.claude/rules/workflow/`를 포매터 제외 목록에 넣으라고 안내한다.

### 3.6 완료 보고

- M-27. 만든·바꾼·그대로 둔 파일, 스택별 규칙 수와 `tv`, CLAUDE.md에 넣은 섹션과 `(미정)` 값, 알림(모노레포, eGovFrame 2.x 이하, iBATIS만 사용, 사람이 고친 파일, 사람이 만든 파일, 같은 내용의 다른 제목 섹션, 비밀 값 가림, 포매터 변경), 커밋 결과. 마지막에 프로젝트만의 규칙·예외를 쓰는 방법(M-29) 한 줄.

### 3.7 기존 커맨드 연동

- M-28. 연동은 최소로 한다.
  - `workflow-plan`: 1단계 탐색에서 `.claude/rules/`도 읽고, Plan agent 프롬프트의 프로젝트 규칙 요약에 `common.md` 규칙과 영향 범위 파일에 걸리는 rules의 규칙(ID와 함께)을 넣는다. (내장 Plan agent는 CLAUDE.md·rules를 받지 않는다)
  - `workflow-do`: CLAUDE.md에 `(미정)`으로 적힌 명령은 찾지 못한 것으로 보고 지금처럼 찾거나 묻는다. 절대 규칙에 "`.claude/rules/workflow/`는 고치지 않는다. 프로젝트 규칙은 다른 파일에 쓴다"를 넣는다. (`agents/item-implementer.md`도 같다)
- M-29. **프로젝트 규칙·예외 쓰는 법** (README와 완료 보고): 프로젝트만의 규칙이나 기준 규칙의 예외는 `.claude/rules/project.md` 같은 사람이 만든 파일에 규칙 ID를 들어 쓴다. (예: `- JAVA-005는 legacy/** 아래 파일에 적용하지 않는다 (이유: 2015년 이관 코드)`) 플러그인 파일을 고치면 다음 실행에서 되돌리라고 권한다.

### 3.8 배포

- M-30. 버전을 1.10.0으로 올린다. (`plugin.json`, marketplace 두 곳) CHANGELOG에 절을 추가한다.
- M-31. README를 갱신한다: 커맨드 표, 공통 파일 표(`templates/init/`), `## 흐름`에 init을 언제 실행하는지, 내장 `/init`과의 차이(내장은 코드를 분석해 CLAUDE.md를 쓰고, 이 커맨드는 같은 규칙 파일을 깐다), 파일 단위 소유(B), 프로젝트 규칙·예외 쓰는 법(M-29), 규칙 ID별 출처 표(M-10).
- M-32. `plugin.json`의 description·keywords와 marketplace의 plugin description에 init을 넣는다.

## 4. 확인된 전제 (Claude Code 공식 문서)

- rules의 경로 지정은 frontmatter `paths:`이다. `**/*.{jsp,tag}` 같은 중괄호 묶음도 된다. YAML이 깨지면 `paths`가 없는 것처럼 항상 읽힌다.
- `paths` 규칙은 맞는 파일을 Read·Write·Edit할 때 읽힌다. `paths` 없는 규칙은 시작할 때 항상 읽힌다.
- `.claude/rules/`의 하위 폴더도 재귀로 읽힌다. 그래서 `.claude/rules/workflow/`와 사람이 만든 `.claude/rules/project.md`가 함께 적용된다.
- 플러그인은 rules나 CLAUDE.md를 배포할 수 없다. 그래서 커맨드가 프로젝트에 복사한다.
- 개인 규칙(`~/.claude/rules/`)과 프로젝트 규칙이 충돌하면 어느 쪽도 우선하지 않는다. 그래서 예외는 규칙 ID를 들어 명시적으로 쓴다. (M-29)
- CLAUDE.md·`.claude/CLAUDE.md`가 있으면 Claude Code는 기본적으로 AGENTS.md를 읽지 않는다.

업무 01이 맨 먼저 실제 Claude Code로 두 가지를 확인하고 README `Claude Code 확인 결과` 절에 남긴다.
- Write 도구로 **새 파일**을 만들 때도 `paths` 규칙이 읽히는지. (읽히지 않아도 `common.md`의 "새 파일을 만들기 전에 해당 rules 파일을 읽는다"로 보완된다)
- 플러그인 agent(`item-implementer`)가 `.claude/rules/`를 받는지. 받지 않으면 M-28에 "agent 프롬프트에 그 항목 `파일:`에 걸리는 rules를 넣는다"를 더한다.

## 5. 참고 문서

| 템플릿 | 참고 문서 |
|--------|-----------|
| `common.md` | OWASP Top 10, OWASP Cheat Sheet Series, Spring Framework Reference(트랜잭션) |
| CLAUDE.md `git` 기본값 | Conventional Commits 1.0.0 |
| `git.md` (1.12.0) | Pro Git 2판(Commit Guidelines, The Perils of Rebasing), git-commit 문서(`--amend`) |
| `java.md` | **네이버 캠퍼스 핵데이 Java 코딩 컨벤션**, Effective Java 3판 |
| `mybatis.md` | MyBatis 3 공식 문서, MyBatis-Spring 문서 |
| `jsp.md` | Jakarta Standard Tag Library 명세, OWASP XSS Prevention Cheat Sheet |
| `egov3.md` | 전자정부 표준프레임워크 3.x 개발 가이드·공통컴포넌트 가이드. 클래스·패키지 이름은 3.x 문서에서 확인한다 |
| `egov4.md` | 전자정부 표준프레임워크 4.x 개발 가이드·공통컴포넌트 가이드. 클래스·패키지 이름은 4.x 문서에서 확인한다 |

## 6. 테스트

- 샘플 저장소 (업무 01이 만들고 뒤 업무가 쓴다)
  - 레거시 Spring Framework + JSP + MyBatis (Maven, `WEB-INF`)
  - eGovFrame 4.x + JSP + MyBatis
  - eGovFrame 3.x + JSP + MyBatis
  - eGovFrame 3.x + iBATIS (작게)
  - eGovFrame 2.x, 멀티모듈 (알림 시험용, 작게)
- 감지: 스택·명령·git 형식의 근거, 같은 저장소에서 두 번 감지해도 같은 결과, eGovFrame 3.x·4.x 구분(3.x·4.x 근거가 함께 있는 경우 포함), iBATIS를 MyBatis로 보지 않음, eGovFrame 2.x·멀티모듈 알림, 비밀 값 가림.
- 쓰기: 처음 실행(CLAUDE.md 없음 / 있음 / `## Commands`만 있음 / AGENTS.md만 있음), 바로 다시 실행(변경 없음, 질문 없음), eGovFrame 3.x 샘플을 4.x로 바꾼 뒤 실행(`egov3.md` 삭제를 추천), 템플릿 `tv`를 올린 뒤 실행, 설치된 파일을 사람이 고친 뒤 실행, 표시 줄 없는 같은 이름 파일, `tv`가 더 높은 파일, 스택을 끈 뒤 다시 실행(다시 묻지 않음), CRLF로 받은 저장소(줄바꿈만 다르면 같음).
- 커밋: 기본 브랜치 / 작업 브랜치, 훅 실패, 포매터가 규칙 파일을 바꾸는 저장소.
- 템플릿: 파일마다 100줄 이내, frontmatter가 YAML로 읽힘, 규칙 ID 중복 없음, `egov3.md`·`egov4.md`의 같은 번호 규칙이 클래스·패키지 이름 말고는 같은 문장, `java.md`에 Java 버전 기능을 요구하는 규칙이 없음.
- 연동: 샘플 저장소에서 `workflow-plan`의 Plan agent 프롬프트에 규칙이 들어가는지, `workflow-do`가 `(미정)` 명령을 찾거나 묻는지.

## 7. 업무 나누기 (로드맵)

| 업무 | 내용 | 요구 항목 | 선행 |
|------|------|-----------|------|
| 01 커맨드·감지·쓰기 | 4장 확인, 커맨드 파일, 감지(스택·명령·git 형식), 기록 파일, 복사·비교, CLAUDE.md 섹션, AGENTS.md, 미리보기, 커밋, 완료 보고, 샘플 저장소. 시험용으로 최소한의 `common.md` 초안을 둔다 | M-01~M-05, M-07, M-11~M-27, 4장, 6장 감지·쓰기·커밋 | 없음 |
| 02 common·java 템플릿 | `common.md`(01의 초안을 바꾼다), `java.md`와 출처 확인 | M-06의 두 행, M-08~M-10, 5장의 해당 행, 6장 템플릿 | 01 |
| 03 mybatis·jsp 템플릿 | `mybatis.md`, `jsp.md`와 출처 확인 | M-06의 두 행, M-08~M-10, 5장의 해당 행, 6장 템플릿 | 01 |
| 04 egov 템플릿 | `egov3.md`, `egov4.md`(버전별 프로젝트 구조로 `paths` 정함)와 출처 확인 | M-06의 두 행과 그 아래 줄, M-08~M-10, 5장의 해당 행, 6장 템플릿 | 01 |
| 05 연동·배포 | `workflow-plan`·`workflow-do`·`item-implementer` 연동, README(출처 표 포함), 1.10.0 배포 | M-28~M-32, 6장 연동 | 02, 03, 04 |

- 02, 03, 04는 서로 기대지 않는다. 01 뒤에 어느 순서로 해도 된다.
- 업무 간 약속
  - 01 → 02·03·04: 템플릿 파일 구성(M-07의 표시 줄·`출처:` 줄 형식, `없앤 규칙:` 줄 자리), 샘플 저장소
  - 01 → 04: eGovFrame 3.x·4.x 감지에 쓴 groupId·artifactId·패키지 이름과 그 근거 문서
  - 02·03·04 → 05: 템플릿마다의 출처 확인 결과(URL, 버전·날짜, 라이선스, 근거 절)를 규칙 ID별로
- 업무 계획에서 정할 것
  - 01: 명령 감지 규칙 표, git 형식 짐작 기준, 기록 파일 형식, CLAUDE.md 섹션 형식, 미리보기 형식, eGovFrame 2.x·3.x·4.x를 가르는 방법
  - 02·03·04: 규칙 목록과 ID. 04는 `egov3.md`·`egov4.md`의 `paths`와, 3.x에서 MyBatis·iBATIS DAO 규칙을 한 문장으로 쓰는 방법

## 8. 뺀 것과 나중 단계

[workflow-init.md](workflow-init.md)의 요구 항목 중 이 문서에서 뺀 것이다. 버전은 예정이며 시범 적용 결과를 보고 바꾼다.

| 단계 | 넣을 것 | 원래 요구 항목 |
|------|---------|----------------|
| 1.11 | 템플릿 추가(`spring-boot`, `spring-framework`, `jpa`, `typescript`(→ 1.16.0에서 `react`와 함께 `ai-work/requirements/workflow-init-react.md`로 옮김)). `workflow-plan-review`에 `프로젝트 규칙` 관점(지적에 규칙 ID) | R-37 나머지 행, R-55 |
| 1.12 | 예외 등록을 커맨드로(규칙 ID·범위·이유), 기존 코드 다수 위반이면 "새 코드부터 적용" 안내 | R-13, R-34, R-43 |
| 1.13 | 필수 검사 게이트: `명령` 섹션에 필수 표시, `workflow-do`가 통과를 확인한 뒤에만 `[V]` | (AX 검토 지적 #7), R-14 일부 |
| 필요할 때 | 선택값과 조건 렌더링, 관리 블록·해시·`kept`, 수정 모드 지시 | R-07~R-11, R-16~R-26, R-48~R-53, R-03 |
| 필요할 때 | CLAUDE.md 전체 섹션 관리, 기존 지침(AGENTS.md·`.cursorrules` 등) 흡수, `paths` 추가 패턴 제안 | R-27, R-35, R-36, R-42, R-44 |
| 필요할 때 | 모노레포·멀티모듈, iBATIS 템플릿, Java 버전별 규칙 | R-06, 원래 8장 후속 후보 |

- eGovFrame 3.x는 원래 문서에서 후속 후보였으나 이 문서에서 1.10.0에 넣었다. (F)

- 바뀐 것: 원래 R-05(bash 필수)는 없앤다. 렌더링 스크립트가 없어 PowerShell로도 복사·비교할 수 있다.
- 금지 (원래 문서와 같다): 규칙을 강제하는 hook을 만들지 않는다. push·PR 단계를 넣지 않는다. 개인 파일(`~/.claude/`, `CLAUDE.local.md`)을 만들거나 고치지 않는다. checkstyle·eslint 같은 도구 설정 파일을 만들지 않는다.
