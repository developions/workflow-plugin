---
description: 프로젝트의 기술 스택(Java·MyBatis·JSP·eGovFrame 3.x/4.x·React·TypeScript)을 감지해 플러그인의 공통 코드·git 규칙 파일을 .claude/rules/workflow/에 깔고, CLAUDE.md에 workflow 커맨드가 읽는 명령·git 섹션을 갖춘다
argument-hint: "(인자 없음)"
disable-model-invocation: true
---

# workflow-init

여러 프로젝트의 코드 규칙을 **같은 문장**으로 통일한다. 플러그인의 규칙 템플릿을 프로젝트에 그대로 복사하고, `workflow-plan`·`workflow-do`가 읽는 CLAUDE.md의 `## 명령`·`## git` 섹션을 갖춘다.

요구사항: 플러그인 저장소의 `ai-work/requirements/workflow-init-mvp.md` (M-번호), `ai-work/requirements/workflow-init-react.md` (FE-번호)

## 입력

```
$ARGUMENTS
```

- 인자를 받지 않는다. 인자가 있으면 무시하지 말고 `이 버전의 workflow-init은 인자를 받지 않는다`고 알린 뒤 AskUserQuestion으로 `인자 없이 진행 (Recommended)` / `중단`을 묻는다. (M-02)

## 절대 규칙

- **보고 말투**: 사용자에게 하는 질문(AskUserQuestion의 질문·선택지 포함)과 완료 보고는 한국어 합니다체로 쓴다. 불러 쓴 skill(`/simplify`, `/code-review` 등)·agent의 결과가 영어이거나 말투가 달라도 옮길 때 바꿔 쓴다.
- **규칙 파일은 셸 복사로만 쓴다.** `.claude/rules/workflow/` 아래 파일은 템플릿을 Bash `cp` 또는 PowerShell `Copy-Item`으로 복사해서만 만든다. Write·Edit 도구로 규칙 내용을 쓰거나 고치지 않는다. (같은 버전이면 어느 프로젝트에서나 같은 파일이어야 한다)
- **파일 단위 소유.** `.claude/rules/workflow/`는 이 커맨드 소유다. 그 밖의 `.claude/rules/` 파일(사람이 만든 것)은 읽기만 하고 고치지 않는다.
- **CLAUDE.md는 `## 명령`·`## git` 두 섹션만 더한다.** 기존 내용은 지우거나 고치지 않는다. 같은 제목이 이미 있으면 그 섹션도 고치지 않는다.
- 쓰기 전에 미리보기로 확인받는다. 바꿀 파일이 하나도 없으면 묻지 않고 `변경 없음`으로 끝낸다.
- 비밀 값(비밀번호, 토큰, 접속 문자열의 계정)은 CLAUDE.md, 기록 파일, 커밋 메시지, 보고에 쓰지 않는다. 감지한 명령에 들어 있으면 그 부분을 `<비밀 값>`으로 바꿔 쓰고 완료 보고에 알린다. (M-16)
- push는 하지 않는다.
- 질문은 AskUserQuestion으로 한다. 한 번에 최대 4개, 추천안은 첫 번째 옵션에 `(Recommended)`를 붙인다. 서로 기대지 않는 질문은 한 번에 묶는다.

## 경로

| 이름 | 경로 |
|------|------|
| 템플릿 | `${CLAUDE_PLUGIN_ROOT}/templates/init/rules/<이름>.md` |
| 설치 위치 | `<저장소 루트>/.claude/rules/workflow/<이름>.md` |
| 기록 파일 | `<저장소 루트>/.claude/workflow-init.yaml` |
| 대상 CLAUDE.md | 루트 `CLAUDE.md`. 없고 `.claude/CLAUDE.md`가 있으면 그 파일. 둘 다 있으면 루트 파일을 쓰고 완료 보고에 알린다. 둘 다 없으면 루트에 새로 만든다 (M-03) |

- 이름(스택 토큰): `common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript`. `common`(공통 코드 규칙)과 `git`(커밋 규칙)은 스택과 상관없이 항상 깐다. (FE-06)
- 템플릿의 규칙 한 개는 `- **<ID>** <규칙 문장>`으로 시작하는 목록 줄이다. ID는 `COMMON-001`, `GIT-001`, `JAVA-001`, `MYBATIS-001`, `JSP-001`, `EGOV3-001`, `EGOV4-001`, `REACT-001`, `TYPESCRIPT-001` 형식이다. 규칙 수는 `grep -cE '^- \*\*[A-Z0-9]+-[0-9]{3}\*\*'`로 센다.
- 템플릿 파일의 표시 줄: `<!-- workflow-init: <이름> tv=<숫자> -->`. frontmatter(`paths`) 바로 다음 줄(frontmatter가 없는 `common.md`·`git.md`는 첫 줄)에 있다. `tv`는 템플릿 내용을 바꿀 때마다 오른다. 설치된 파일의 `tv`는 같은 줄에서 읽는다. (`grep -m1 -o 'workflow-init: [a-z0-9]* tv=[0-9]*'`)

## 처리 절차

### 1. 준비
1. git 저장소가 아니면(`git rev-parse --show-toplevel` 실패) 중단한다. 복사 비교와 커밋에 git을 쓴다고 알린다. (M-04) 이후 경로는 모두 저장소 루트 기준이다.
2. 현재 브랜치(`git branch --show-current`), 기본 브랜치(`git symbolic-ref --short refs/remotes/origin/HEAD`에서 `origin/`을 뗀 것. 없으면 로컬 브랜치 중 `main` → `master` → `develop` 순서로 처음 있는 것. `develop`이 있으면 그것도 기본 브랜치다. 다른 workflow 커맨드와 같은 기준), 대상 파일(CLAUDE.md, `.claude/rules/workflow/`, 기록 파일)의 미커밋 변경(`git status --short -- <경로...>`)을 확인해 둔다.
3. 기록 파일이 있으면 읽는다. `stacks.off`에 있는 스택은 이번에 감지돼도 묻지 않는다. (M-19) 기록 파일의 `version`이 지금 플러그인 버전(`${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`의 `version`)보다 높으면 아무 파일도 고치지 않고 `플러그인 업데이트 필요 — /plugin marketplace update workspace-workflow`를 알리고 끝낸다.

### 2. 감지
감지는 아래 규칙으로만 한다. 같은 저장소에서 두 번 실행하면 같은 결과가 나와야 한다. 근거마다 `path:line`을 남겨 미리보기에 쓴다.

**스택** (M-12, FE-05)

| 스택 | 근거 (하나라도 있으면 감지) |
|------|-----------------------------|
| `java` | 루트나 하위의 `pom.xml`·`build.gradle`·`build.gradle.kts`, 또는 `**/*.java` |
| `mybatis` | 빌드 파일의 `org.mybatis` groupId 의존성(`mybatis`, `mybatis-spring`, `mybatis-spring-boot-starter`), 또는 `mybatis-3-mapper.dtd`를 선언한 XML |
| `jsp` | `**/*.jsp`, 또는 `tomcat-embed-jasper`·`jstl` 의존성 |
| `egov3` | eGovFrame 실행환경 의존성 groupId `egovframework.rte`이고 버전이 `3.`으로 시작, 또는 (의존성 버전을 알 수 없을 때) 소스의 `import egovframework.rte.` |
| `egov4` | eGovFrame 실행환경 의존성 groupId `org.egovframe.rte`, artifactId가 점 표기(`org.egovframe.rte.ptl.mvc` 등)이고 버전이 `4.`으로 시작, 또는 (의존성 버전을 알 수 없을 때) 소스의 `import org.egovframe.rte.` |
| `react` | 루트나 하위 `package.json`의 `dependencies`·`devDependencies`·`peerDependencies`에 키가 정확히 `react`인 의존성 (`react-dom`, `@types/react` 등 다른 이름은 근거가 아니다) |
| `typescript` | `tsconfig.json`(또는 `tsconfig.*.json`)이 있는 디렉토리 아래에 앱 소스 `*.ts`·`*.tsx`가 하나라도 있음. 앱 소스는 `*.d.ts`와 빌드 설정 파일 `*.config.ts`·`*.config.mts`·`*.config.cts`(`vite.config.ts` 등)를 뺀 것이다. 이 둘만 있으면 감지하지 않는다. 근거는 tsconfig 파일과 앱 소스 파일 하나 |

- 탐색에서 `.git/`, `node_modules/`, `target/`, `build/`, `out/`, `.gradle/`, `.idea/`는 뺀다.
- 의존성 버전이 프로퍼티면(4.x 공식 샘플은 `${org.egovframe.rte.version}`, 3.x는 흔히 `${egovframework.rte.version}`) 같은 빌드 파일(부모 POM이 저장소 안에 있으면 그것도)에서 값을 찾는다.
- 빌드 도구 없이 jar를 두는 프로젝트는 `**/WEB-INF/lib/*.jar` 파일 이름(`egovframework.rte.fdl.cmmn-3.10.0.jar`, `org.egovframe.rte.fdl.cmmn-4.3.0.jar`, `egovframe-rte-fdl-cmmn-5.1.0.jar` 등)을 의존성 근거로 보고 이름의 버전을 쓴다.
- 의존성으로 버전을 알 수 없고 import만 근거면: `import egovframework.rte.`는 `egov3`로 본다. (2.x도 같은 패키지지만 2.x 프로젝트가 드물어 3.x로 추천하고, 선택지 설명에 `버전 확인 못함`을 적는다) `import org.egovframe.rte.`는 4.x·5.x를 가를 수 없으므로 `egov4` 선택지 설명에 `버전 확인 못함 — 5.x면 고르지 않는다`를 적고 추천 목록에서 뺀다.
- 프로젝트 자신의 패키지가 `egovframework.`으로 시작하는 것(예: `egovframework.example.sample`)은 eGovFrame 근거가 아니다. 버전과 상관없이 그 관례를 쓴다. 실행환경(`rte`) import와 의존성만 근거다.
- **eGovFrame 2.x 이하**: groupId `egovframework.rte`이고 버전이 `2.` 이하이면 `egov3`·`egov4`를 감지하지 않고 `eGovFrame 2.x는 다루지 않는다`를 알림에 넣는다.
- **eGovFrame 5.x 이상**: groupId `org.egovframe.rte`이고 버전이 `5.` 이상이거나 artifactId가 하이픈 표기(`egovframe-rte-*`)이면 `egov4`를 감지하지 않고 `eGovFrame 5.x 전용 규칙은 아직 없다 (4.x와 패키지는 같지만 Java 17·jakarta 기반)`를 알림에 넣는다.
- **3.x·4.x가 함께 보이면**(이관 중) 3단계에서 어느 쪽인지 묻는다. 추천은 빌드 파일(또는 `WEB-INF/lib` jar)의 실행환경 의존성 버전 쪽이다. 둘 다 빌드 파일 근거면(멀티모듈 등) 4.x를 추천한다. (이관 대상) 하나만 깐다.
- **Next.js**: 어느 `package.json`이든 `react`와 같은 세 의존성 절에 키가 `next`인 의존성이 있으면 `Next.js·Server Components 전용 규칙은 없다 (<package.json path:line>)`를 알림에 넣는다. `react` 감지와 질문은 그대로다. React 질문에서 `깔지 않음`을 골라도 감지 사실이라 알린다. (eGovFrame 5.x 알림과 같은 방식, FE-05)
- **iBATIS**: `ibatis` 의존성이나 `sql-map-2.dtd`·`sqlMap` XML만 있고 MyBatis 근거가 없으면 `mybatis`를 감지하지 않고 `iBATIS 규칙 템플릿은 없다`를 알림에 넣는다.
- **모노레포·멀티모듈**: 루트가 아닌 하위 디렉토리 두 곳 이상에 빌드 파일(`pom.xml`, `build.gradle(.kts)`, `package.json`)이 있으면 3단계에서 `루트 기준으로 진행 (Recommended)` / `중단`을 묻는다. 질문 본문에 빌드 파일 위치를 적는다. 루트 `pom.xml`의 `<modules>`나 `settings.gradle`의 `include`로 묶인 하위 모듈도 같다. 기록 파일이 이미 있으면(앞서 루트 기준으로 진행함) 묻지 않고 알림에만 넣는다. (M-05) 루트 빌드 파일(`pom.xml`·`build.gradle(.kts)`)과 하위 `package.json` 하나(예: Spring Boot + `frontend/`)뿐인 구조는 하위 한 곳이라 이 질문에 걸리지 않는다. (FE-05)

**명령** (M-14) — 값은 아래 표에서만 정한다. 해당 없거나 찾지 못하면 `(미정)`이다.

| 항목 | Maven (`pom.xml`) | Gradle (`build.gradle(.kts)`) |
|------|-------------------|-------------------------------|
| 실행 파일 | `mvnw`가 있으면 `./mvnw`, 없으면 `mvn` | `gradlew`가 있으면 `./gradlew`, 없으면 `gradle` |
| 빌드 | `<실행 파일> package` | `<실행 파일> build` |
| 테스트 | `<실행 파일> test` | `<실행 파일> test` |
| 단일 테스트 | `<실행 파일> -Dtest=<클래스>#<메서드> test` | `<실행 파일> test --tests <클래스>.<메서드>` |
| lint | 플러그인이 있으면 그것: `maven-checkstyle-plugin` → `checkstyle:check`, `spotless-maven-plugin` → `spotless:check`, `maven-pmd-plugin` → `pmd:check` (여럿이면 한 줄에 공백으로 이어 쓴다) | `checkstyle` → `checkstyleMain`, `com.diffplug.spotless` → `spotlessCheck`, `pmd` → `pmdMain` |
| 로컬 실행 | `spring-boot-maven-plugin` → `spring-boot:run`, `tomcat7-maven-plugin` → `tomcat7:run`, `jetty-maven-plugin` → `jetty:run` | `org.springframework.boot` → `bootRun`, `org.gretty` → `appRun` |

- 루트에 `package.json`이 있으면 `scripts`의 `build`·`test`·`lint`·`start`(없으면 `dev`) 키만 읽어 `프론트 빌드`·`프론트 테스트`·`프론트 lint`·`프론트 실행` 줄로 더한다. 키가 없는 `프론트 …` 줄은 쓰지 않는다. (`(미정)`으로 쓰지 않는다) 실행 도구는 lock 파일로 정한다. (`pnpm-lock.yaml` → `pnpm`, `yarn.lock` → `yarn`, 그 밖 → `npm run`) Java 빌드 파일이 없으면 `프론트` 없이 `빌드`·`테스트`·`단일 테스트`·`lint`·`로컬 실행` 다섯 줄로 쓰고, 키가 없는 줄과 `단일 테스트`는 `(미정)`이다.
- 루트가 아닌 `package.json`(`frontend/package.json` 등)의 명령은 읽지 않는다. 그 파일의 `scripts`에 `build`·`test`·`lint`·`typecheck` 중 하나라도 있으면 파일마다 `<경로>/package.json의 프론트 명령(<있는 키>)은 CLAUDE.md에 넣지 않았다 — 하위 디렉토리 명령 감지는 다음 릴리스에서 다룬다`를 알림에 넣는다. (`start`·`dev`만 있으면 알리지 않는다. FE-05, 요구사항 문서 2장 J)
- 외부 WAS에 배포하는 프로젝트(로컬 실행 플러그인이 없음)는 `로컬 실행: (미정)`이다. 추측해 쓰지 않는다.

**git 형식** (M-15)
- 커밋: `git log --no-merges --format=%s -30`의 제목 중 70% 이상이 Conventional Commits(`^[a-z]+(\([^)]+\))?!?: `)면 `conventional`이다. 70% 이상이 다른 한 가지 모양(`[<값>] `, `<KEY-번호> `, `#<번호> ` 등으로 시작)이면 `project`이고, 그 모양을 형식 문자열로 정리한다. 모든 제목에서 같은 글자는 그대로 두고, 바뀌는 숫자는 `<번호>`, 바뀌는 분류 값은 `<모듈>`, 나머지 글은 `<설명>`으로 쓴다. (예: `[<모듈>] <설명>`, `PROJ-<번호> <설명>`, `#<번호> <설명>`) 브랜치 형식도 같은 방법으로 쓰고 이름 부분은 `<이름>`이다. (예: `feature/PROJ-<번호>-<이름>`) 커밋이 10개 미만이거나 어느 쪽도 아니면 `conventional`이다.
- 브랜치: `git for-each-ref --format='%(refname:short)' refs/heads refs/remotes`에서 기본 브랜치·`HEAD`를 뺀 이름(`origin/` 같은 원격 이름은 떼고 같은 이름은 하나로 센다)을 아래 순서로 본다. 브랜치가 5개 미만이면 `default`다.
  1. 70% 이상이 같은 접두어 뒤에 같은 키 모양(`<KEY-번호>-`, `#<번호>-`, `<번호>-`)으로 시작하면 `project`다. (예: `feature/<KEY-번호>-<이름>`) 접두어가 아래 목록 안이어도 `project`다.
  2. 아니고 70% 이상이 `<접두어>/<이름>`이고 접두어가 `feature`·`fix`·`hotfix`·`refactor`·`docs`·`chore`·`release` 중 하나면 `default`다.
  3. 아니고 70% 이상이 다른 한 가지 모양이면 `project`, 어느 쪽도 아니면 `default`다.
- `project`로 짐작한 것만 3단계에서 묻는다. (추천: 짐작한 형식 / 다른 선택지: 기본 형식)

**CLAUDE.md** (M-20, M-21)
- 대상 CLAUDE.md에서 `## 명령`·`## git` 제목을 찾는다. 있으면 그 섹션은 더하지 않는다.
- 제목은 다르지만 같은 내용을 다루는 섹션(`## Commands`, `## Build`, `## 빌드`, `## Git`, `## 커밋` 등 — 제목이나 첫 몇 줄에 빌드·테스트 명령이나 커밋 형식이 있는 것)이 있으면 그 섹션도 더하지 않고 알림에 `CLAUDE.md의 <제목>이 같은 내용을 다룬다 — 섹션을 더하지 않음`을 넣는다.
- CLAUDE.md가 없고 루트에 `AGENTS.md`가 있으면 3단계에서 `@AGENTS.md` import를 넣을지 묻는다.

### 3. 확인 질문
아래 중 해당하는 것만 한 번에 묻는다. (4개를 넘으면 위에서부터 4개씩 나눠 묻는다)

1. **모노레포** (2단계에서 해당하면): `루트 기준으로 진행 (Recommended)` / `중단`
2. **스택** (M-13, FE-07): `common`·`git`은 묻지 않고 항상 깐다. 감지된 스택 중 `stacks.off`에 없는 것만 묻는다. 물을 스택을 **백엔드 질문**(`java`·`mybatis`·`jsp`·`egov3`/`egov4`)과 **프론트엔드 질문**(`react`·`typescript`) 둘로 나눈다. (질문당 선택지가 4개까지라 감지 스택이 최대 6개면 한 질문에 담을 수 없다)
   - 질문마다 같은 규칙으로 묻는다. 2개 이상이면 multiSelect. 선택지는 스택마다 `<표시 이름> 규칙` (설명에 근거 `path:line` 한두 개). 질문 본문에 `모두 고르는 것을 추천합니다`를 적는다. 표시 이름: `java` Java, `mybatis` MyBatis, `jsp` JSP, `egov3` eGovFrame 3.x, `egov4` eGovFrame 4.x, `react` React, `typescript` TypeScript.
   - 1개면 `<표시 이름> 규칙 깔기 (Recommended)` / `깔지 않음`.
   - `stacks.on`에 있거나 이미 파일이 깔린 스택은 이번에도 감지되면 묻지 않고 켠다. 감지되지 않게 된 것은 켜지 않고 4단계 `꺼진 스택`이 다룬다. 다만 `stacks.keep`에 있는 스택(앞서 `꺼진 스택`에서 `유지`를 고름)은 감지되지 않아도 묻지 않고 켠다.
   - 물을 스택이 없는 질문은 뺀다. 두 질문 모두 물을 스택이 없으면 묻지 않는다.
   - **켠 스택** = `common` + `git` + 스택 질문들(아래 eGovFrame 버전 질문 포함)에서 고른 것 + 위에서 묻지 않고 켠 것(`stacks.keep` 포함) + 4단계 `꺼진 스택`에서 `유지`를 고른 것.
   - 3.x·4.x가 함께 보이면 **eGovFrame 버전 질문**을 따로 묻는다: `eGovFrame <빌드 파일 버전> (Recommended)` / `eGovFrame <다른 버전>` / `eGovFrame 규칙 깔지 않음`. 질문 본문에 두 근거를 적는다. 이 질문이 백엔드 질문의 eGovFrame 선택지를 대신한다. 백엔드 질문은 남은 백엔드 스택(`java`·`mybatis`·`jsp` 중 물을 것)으로 위 규칙대로 묻고, 프론트엔드 질문은 그대로 묻는다.
   - 스택 질문들(eGovFrame 버전·백엔드·프론트엔드, 많아야 3개)은 한 번의 AskUserQuestion 호출에 함께 넣는다. 위 순서로 4개씩 나눠도 첫 호출은 모노레포 1개 + 스택 질문 많아야 3개라 스택 질문이 다른 호출로 갈라지지 않는다.
3. **git 형식** (`project`로 짐작한 것만): 커밋·브랜치 각각 `이 저장소 형식: <형식> (Recommended)` / `기본 형식: <Conventional Commits | <type>/<summary>>`. 질문 본문에 근거로 최근 제목·브랜치 3개를 적는다.
4. **AGENTS.md**: `CLAUDE.md를 만들면 Claude Code가 AGENTS.md를 더 이상 읽지 않습니다`를 본문에 적고 `CLAUDE.md 맨 위에 @AGENTS.md 넣기 (Recommended)` / `넣지 않음`.

- 스택 질문들에서 고르지 않은 감지 스택은 `stacks.off`에 넣는다. (다음 실행에서 다시 묻지 않는다)
- 백엔드·프론트엔드 질문에서 "Other"로 감지되지 않은 스택을 넣어 달라고 하면 그 스택도 켠다. 근거는 `사용자 지정`이다.

### 4. 바꿀 것 정하기
켠 스택마다(`common`·`git` 포함) 템플릿과 설치된 파일을 비교한다. (M-17)

- 비교: 설치된 파일이 없으면 `없음`. 있으면 `git diff --no-index --ignore-cr-at-eol --quiet <템플릿> <설치된 파일>`의 종료 코드로 본다. 0이면 같음, 1이면 다름이다. (줄바꿈만 다른 것은 같음이다)
- 다르면 두 파일의 표시 줄 `tv`를 비교한다.

| 설치된 파일 | 정할 것 |
|-------------|---------|
| 없음 | `복사` |
| 같음 | 없음 (`그대로`) |
| 설치된 `tv` < 템플릿 `tv` (플러그인이 규칙을 고침) | 묻는다: `업데이트 (Recommended)` / `그대로 둠` |
| `tv`가 같은데 내용이 다름 (사람이 고침) | 묻는다: `템플릿으로 되돌림 (Recommended)` / `그대로 둠`. 질문 본문에 `프로젝트만의 규칙·예외는 .claude/rules/project.md 같은 다른 파일에 규칙 ID를 들어 씁니다`를 적는다 |
| 설치된 `tv` > 템플릿 `tv` | 고치지 않는다. 알림: `<이름>.md는 더 새 플러그인으로 깔렸다 — 플러그인 업데이트 필요` |
| 표시 줄이 없음 | 사람이 만든 파일로 보고 고치지 않는다. 알림: `<이름>.md는 workflow-init이 만든 파일이 아니다 — 고치지 않음` |

- 묻는 파일마다 질문 본문에 `git diff --no-index <설치된 파일> <템플릿>`의 바뀐 줄(길면 앞 30줄과 줄 수)을 적는다. 파일이 여럿이면 한 번에 묶어 묻는다.
- **꺼진 스택** (M-18): `.claude/rules/workflow/`에 켠 스택이 아닌 `<이름>.md`(위 이름 목록 안의 것)가 있으면 묻는다. (감지되지 않게 된 스택, 3단계에서 고르지 않은 스택) 선택지: `유지 (Recommended)` / `삭제`. 다만 `egov3`·`egov4` 중 하나가 켠 스택이면 다른 쪽 파일은 `삭제 (Recommended)` / `유지`다. (두 파일이 함께 있으면 같은 번호의 규칙이 다른 클래스를 가리킨다. 켠 쪽 파일을 이번에 새로 까는지와 상관없다) `유지`를 고른 스택은 `stacks.on`과 `stacks.keep`에 넣어 다음 실행에서 다시 묻지 않는다. `삭제`를 고른 스택은 `stacks.off`에 넣는다.
- 이름 목록 밖의 파일이 `.claude/rules/workflow/`에 있으면 고치지 않고 알린다.
- **CLAUDE.md**: 2단계에서 더하기로 한 섹션을 정한다. 내용은 아래 `CLAUDE.md 섹션 형식`이다.
- **기록 파일**: 아래 `기록 파일 형식`으로 새로 쓸 내용을 만들어 지금 파일과 비교한다. 같으면 쓰지 않는다.
- **커밋되지 않은 대상 파일**: `.claude/rules/workflow/`의 이름 목록 파일과 기록 파일 중 git이 추적하지 않거나 미커밋 변경이 있는 것(`git status --short -- .claude/rules/workflow .claude/workflow-init.yaml`)은 `그대로`여도 이번 커밋에 넣는다. 앞선 실행이 커밋하지 못했거나 사람이 깔아 두고 커밋하지 않은 것이라, 빼면 규칙이 다른 사람에게 가지 않는다. 미리보기에 `커밋되지 않은 대상 파일 포함: <파일>`로 적는다. CLAUDE.md는 사람이 쓰는 파일이라 이번에 섹션을 더했거나, git이 추적하지 않는 파일(`??`)이면서 `## 명령`이나 `## git` 제목이 있을 때만 넣는다. (앞선 실행이 만들고 커밋하지 못한 경우. 추적 중인 CLAUDE.md의 미커밋 변경은 넣지 않는다)
- 위에서 바꿀 것(`복사`, 업데이트, 되돌림, 삭제, CLAUDE.md 섹션, 기록 파일)과 커밋되지 않은 대상 파일이 하나도 없으면 `변경 없음`을 알리고 끝낸다. 질문·커밋을 하지 않는다. (완료 보고의 `마지막 줄`은 쓴다) 바꿀 것은 없고 커밋되지 않은 대상 파일만 있으면 5단계 선택지를 `커밋 (Recommended)` / `커밋하지 않음`으로 바꿔 묻는다.

### 5. 미리보기와 확인 (M-22)
AskUserQuestion 한 번으로 확인받는다. 현재 브랜치가 기본 브랜치이면 같은 호출에 **브랜치** 질문을 함께 넣는다: `새 브랜치 <이름>에서 진행 (Recommended)` / `현재 브랜치(<이름>)에서 진행`. 이름은 정한 브랜치 형식으로 짓는다. (기본 형식이면 `chore/workflow-init`) 미리보기의 `브랜치:` 줄에는 `<새 브랜치 이름> (아래 브랜치 질문에 따름)`을 쓴다.

적용 질문 본문:

```
workflow-init 적용 미리보기
브랜치: <현재 또는 새 브랜치>

규칙 파일 (.claude/rules/workflow/)
- 복사   common.md   tv=1  규칙 N개
- 복사   git.md      tv=1  규칙 N개
- 업데이트 java.md   tv=1 → 2
- 그대로 mybatis.md  tv=1
- 삭제   egov3.md

CLAUDE.md (<경로>, 새로 만듦 | 섹션 추가)
## 명령
- 빌드: `./mvnw package`  (근거 pom.xml)
…
## git
…

기록 파일: .claude/workflow-init.yaml (on: common, git, java, mybatis / off: jsp)
알림: <있으면>
```

- 규칙 수는 `경로`의 방법으로 템플릿에서 센다.
- 대상 파일에 실행 전부터 미커밋 변경이 있었으면 `실행 전 변경 포함: <파일>`을 적는다. (함께 커밋한다)
- `.claude/`가 git에서 무시되면(`git check-ignore -q .claude/rules/workflow/common.md`) 무시되는 대상 파일(규칙 파일, 기록 파일)은 커밋에서 뺀다. 미리보기에 `규칙 파일은 커밋할 수 없음 — .claude/가 무시됨`을 적는다.
- `커밋 제목: <7단계 제목>` 줄을 적는다.
- 선택지: `적용하고 커밋 (Recommended)` / `적용만 (커밋하지 않음)` / `중단`. 무시되는 파일을 빼고 나면 커밋할 파일이 없으면 첫 번째를 빼고 `적용 (Recommended)` / `중단`이다. CLAUDE.md만 커밋할 수 있으면 첫 번째를 `적용하고 CLAUDE.md만 커밋 (Recommended)`로 쓴다.
- 질문 본문 끝에 `적용하면 .claude/ 쓰기 명령의 승인 창이 한 번 뜰 수 있습니다`를 적는다. (6단계 2번)

### 6. 쓰기
1. 5단계에서 새 브랜치를 골랐으면 `git switch -c <이름>`으로 만든다. (미커밋 변경은 따라온다)
2. **`.claude/` 아래 쓰기는 셸 명령 하나로 한다.** 권한 설정에 따라 셸 명령마다 승인을 묻는데, 명령을 나누면 승인 창이 파일 수만큼 뜬다. 폴더 만들기, 복사, 삭제, 기록 파일 쓰기를 한 명령에 묶어 승인을 많아야 한 번만 받는다. (중간에 거부돼 일부만 쓰이는 일도 막는다) 승인을 받지 못하면(거부, 비대화형 실행) 다른 명령으로 우회하지 않고 아무것도 쓰지 않은 채 멈추고, 완료 보고에 `.claude/ 쓰기 승인을 받지 못해 적용하지 않음 — 대화형 세션에서 다시 실행`을 적는다. CLAUDE.md(3번)도 쓰지 않는다. (절반만 적용되지 않게)
   - Bash (`<P>`는 `${CLAUDE_PLUGIN_ROOT}/templates/init/rules`):
     ```bash
     mkdir -p .claude/rules/workflow \
       && cp "<P>/common.md" "<P>/git.md" "<P>/java.md" .claude/rules/workflow/ \
       && rm -f .claude/rules/workflow/egov3.md \
       && printf '%s\n' '# workflow-init이 쓴다. …' 'version: "<플러그인 버전>"' 'stacks:' '  on: [common, git, java]' '  off: []' > .claude/workflow-init.yaml
     ```
   - PowerShell (`CLAUDE_PLUGIN_ROOT`가 환경 변수로 없으면 이 커맨드 파일이 있는 플러그인 경로를 쓴다):
     ```powershell
     $p = "$env:CLAUDE_PLUGIN_ROOT/templates/init/rules"; New-Item -ItemType Directory -Force .claude/rules/workflow | Out-Null; 'common','git','java' | ForEach-Object { Copy-Item -LiteralPath "$p/$_.md" -Destination ".claude/rules/workflow/$_.md" -Force }; Remove-Item -Force -ErrorAction SilentlyContinue .claude/rules/workflow/egov3.md; Set-Content -Encoding utf8NoBOM .claude/workflow-init.yaml -Value @('# workflow-init이 쓴다. …','version: "<플러그인 버전>"','stacks:','  on: [common, git, java]','  off: []')
     ```
     (Windows PowerShell 5.1은 `utf8NoBOM`이 없으므로 `[IO.File]::WriteAllLines((Resolve-Path .claude).Path + '\workflow-init.yaml', $lines)`로 BOM 없이 쓴다)
   - 복사·삭제·기록 파일 쓰기 중 해당하는 것만 넣는다. (예: 기록 파일이 그대로면 `printf` 부분을 뺀다)
   - 명령이 끝나면 4단계 비교를 다시 해서 복사한 파일이 모두 `같음`인지 확인한다. 아니면 중단하고 알린다.
3. CLAUDE.md: 없으면 만든다. (AGENTS.md import를 고르면 첫 줄에 `@AGENTS.md`와 빈 줄) 있으면 파일 끝에 빈 줄 하나를 두고 섹션을 덧붙인다. 기존 줄바꿈(CRLF/LF)을 따른다. 루트 `CLAUDE.md`는 Edit·Write 도구로 쓴다. (규칙 파일이 아니다)
   - 대상이 `.claude/CLAUDE.md`면 Edit·Write 도구로 쓰지 않고 2번의 셸 명령 끝에 덧붙이기를 넣는다. (`.claude/` 아래라 따로 쓰면 승인을 한 번 더 받아야 하고, 거부되면 규칙 파일만 적용된다) Bash는 `&& cat >> .claude/CLAUDE.md <<'EOF' … EOF`(CRLF 파일이면 `| sed 's/$/
/'`를 거쳐), PowerShell은 `[IO.File]::AppendAllText(<경로>, <내용>, (New-Object Text.UTF8Encoding $false))`로 BOM 없이 붙인다. 쓴 뒤 두 제목이 파일에 있는지 확인한다.
   - CLAUDE.md를 쓰지 못하면(거부, 실패) 커밋하지 않는다. 완료 보고에 `CLAUDE.md를 쓰지 못함 — 규칙 파일만 적용됨, 커밋하지 않음`과 더하려던 섹션을 적는다.

### 7. 커밋 (M-23~M-26)
`적용하고 커밋`을 골랐을 때만 한다.

- 이번에 만들거나 고치거나 지운 파일(규칙 파일, CLAUDE.md, 기록 파일)과 4단계의 커밋되지 않은 대상 파일만 `git add -A -- <경로...>`(지운 파일도 반영되게 경로를 지정한다) 후 `git commit -- <경로...>`로 커밋한다. 경로 없는 `git add -A`·`git add .`는 쓰지 않는다.
- 제목은 정한 `git` 형식을 따른다. 분류 자리는 문서 변경 값(정해진 값이 없으면 `docs`), 설명은 처음이면 `workflow-init 규칙 적용`, 이미 깔린 것을 바꾸면 `workflow-init 규칙 갱신`이다. (예: `docs: workflow-init 규칙 적용`, `[docs] workflow-init 규칙 갱신`) 본문은 쓰지 않는다. 계획서가 없으므로 `Plan:` 줄도 없다.
  - 형식의 자리가 분류가 아니라 이슈 키(`<KEY-번호>`, `#<번호>`)면 현재 브랜치 이름에서 같은 모양의 키를 찾아 쓴다. (예: 브랜치 `feature/PROJ-106-rules` → `PROJ-106 workflow-init 규칙 적용`) 브랜치에 키가 없으면 5단계 적용 질문에 `커밋 이슈 키` 질문을 함께 넣는다: `키 없이 'workflow-init 규칙 적용' (Recommended)` / `커밋하지 않음` (키는 Other로 입력받는다). 최근 커밋의 키를 짐작해 쓰지 않는다.
- 커밋하면 `커밋 <해시> <제목>` 한 줄로 알린다. 실행 전 변경이 함께 들어갔으면 `(실행 전 변경 포함: <파일>)`을 붙인다. (다른 workflow 커맨드와 같은 알리는 줄)
- 훅이 실패하면 `--no-verify`로 우회하지 않는다. 규칙 파일은 고치지 않는다. `git restore --staged -- <경로...>`로 스테이징을 되돌리고, 완료 보고에 원인과 직접 커밋하는 명령(`git add -A -- <경로...> && git commit -m "<제목>" -- <경로...>`)을 적는다.
- 커밋한 뒤 규칙 파일을 템플릿과 다시 비교한다. (4단계 비교) 훅(포매터 등)이 바꿨으면 완료 보고에 `커밋 훅이 <파일>을 바꿨다 — .claude/rules/workflow/를 포매터 제외 목록(.prettierignore, lint-staged 설정 등)에 넣으세요`를 적는다.

## CLAUDE.md 섹션 형식

```markdown
## 명령

- 빌드: `<명령>`
- 테스트: `<명령>`
- 단일 테스트: `<명령>`
- lint: `<명령>`
- 로컬 실행: `<명령>`

## git

- 브랜치: `<type>/<summary>` — type은 feature, fix, refactor, docs, chore 중 하나, summary는 영문 소문자 kebab-case
- 커밋 메시지: Conventional Commits `<type>(<scope>): <설명>` — type은 feat, fix, refactor, docs, test, chore 중 하나. scope는 생략할 수 있고 설명은 한국어로 써도 된다
```

- 찾지 못한 명령은 백틱 없이 `(미정)`으로 쓴다. `workflow-do`는 `(미정)`을 찾지 못한 것으로 보고 다시 찾거나 묻는다.
- `package.json` 줄은 2단계 규칙대로 `프론트 …` 줄로 더한다.
- `project` 형식이면 해당 줄을 `- 커밋 메시지: \`<형식>\` (이 저장소의 관례. 예: \`<최근 제목 하나>\`)`, `- 브랜치: \`<형식>\` (이 저장소의 관례. 예: \`<최근 브랜치 하나>\`)`로 쓴다. 예는 커밋이 `git log --no-merges --format=%s -1`의 제목(형식에 맞지 않으면 형식에 맞는 가장 최근 제목), 브랜치가 현재 브랜치(형식에 맞지 않으면 형식에 맞는 이름 중 사전순 첫 번째)다. (실행마다 같은 예가 나오게)
- 이 두 섹션은 사람이 고쳐도 된다. 다시 실행해도 같은 제목이 있으면 고치지 않는다.

## 기록 파일 형식

```yaml
# workflow-init이 쓴다. 끈 스택을 다시 켜려면 off에서 지운 뒤 /workflow:workflow-init을 실행한다.
version: "<플러그인 버전>"
stacks:
  on: [common, git, java, mybatis]
  off: [jsp]
```

- `on`·`off`·`keep`은 위 이름 목록 순서(`common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript`)로 쓴다. 비었으면 `[]`이다. `common`·`git`은 늘 `on`에 있다. (`git`이 없는 1.11.x 이하 기록 파일은 다음 실행에서 `git`을 더해 다시 쓴다)
- `keep`은 감지되지 않지만 `꺼진 스택`에서 `유지`를 고른 스택이다. 있으면 `off` 다음 줄에 `  keep: [egov3]`처럼 쓰고, 비었으면 줄을 쓰지 않는다. (줄이 없으면 비어 있는 것으로 읽는다) 다시 감지되면 `keep`에서 뺀다. (`on`에는 남는다)
- `version`은 다른 값이 바뀌어 파일을 쓸 때만 지금 플러그인 버전으로 바꾼다. (버전만 다르면 파일을 쓰지 않는다)
- 이 밖의 값(명령, git 형식)은 남기지 않는다. 그 값은 CLAUDE.md에 있다.

## 완료 보고 (M-27)

- 규칙 파일: 파일마다 `복사` / `업데이트 tv a → b` / `되돌림` / `그대로` / `삭제` / `그대로 둠 (사용자 선택)`과 규칙 수
- CLAUDE.md: 경로, 더한 섹션(없으면 `더하지 않음 — <이유>`), `(미정)`으로 둔 명령
- 켠 스택 / 끈 스택
- 알림: 모노레포 루트 기준, eGovFrame 2.x 이하·5.x 이상·버전 확인 못함, Next.js 감지, 하위 package.json 프론트 명령, iBATIS만 사용, 사람이 고친 파일을 그대로 둠, 사람이 만든 같은 이름 파일, 더 새 플러그인으로 깔린 파일, 같은 내용의 다른 제목 섹션, CLAUDE.md가 두 곳, 비밀 값 가림, `.claude/` 무시, 포매터 변경 중 해당하는 것
- 커밋 결과 (커밋 줄 / `커밋 안 함 — <사유>` / 훅 실패 안내). push는 하지 않았다는 것.
- **init 브랜치 합치기**: 5단계에서 새 브랜치를 골라 그 브랜치에 커밋했으면 `init 결과는 <브랜치 이름> 브랜치에 있습니다. 기본 브랜치(<이름>)에 합친 뒤 plan을 시작합니다. (합치지 않고 plan을 시작해도 됩니다. 그때는 plan이 이 브랜치에서 작업 브랜치를 갈라 만들어 규칙 파일과 CLAUDE.md 섹션이 따라가고, init 커밋이 그 작업의 PR에 함께 들어갑니다)`를 적는다. 현재 브랜치에서 진행했거나 커밋하지 않았으면 적지 않는다.
- 한 줄: `프로젝트만의 규칙이나 기준 규칙의 예외는 .claude/rules/project.md 같은 파일에 규칙 ID를 들어 씁니다. (예: - JAVA-005는 legacy/** 아래 파일에 적용하지 않는다 — 이유) .claude/rules/workflow/ 파일은 고치지 않습니다.`
- **마지막 줄**: 완료 보고는 `` 다음: `/workflow:workflow-plan <요구사항>` `` 한 줄로 끝낸다. 커밋하지 않았을 때, 4단계에서 `변경 없음`으로 끝냈을 때, `.claude/` 쓰기 승인을 받지 못했을 때도 같은 줄이다. (`<요구사항>`은 그대로 두고 사용자가 요구사항 문서 경로나 문장으로 바꿔 쓴다) 뒤에 설명을 붙이지 않고, 이 줄 뒤에는 아무것도 쓰지 않는다. (다른 workflow 커맨드의 마지막 줄 규칙과 같다. Claude Code의 prompt suggestion이 이 줄을 다음 프롬프트로 제안하게 한다)
