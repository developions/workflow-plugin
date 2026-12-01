# workflow-init React·TypeScript 확인 결과 (1.16.0)

계획서: `ai-work/plans/261201/120000_init_react_verify_release.md`

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-01 |
| Claude Code | 2.1.333 |
| 플러그인 | 저장소 소스 (`--plugin-dir <저장소>/plugins/workflow`, 설치본 끔). `plugin.json` 버전은 아직 1.15.0 (버전 올리기는 3.4) |
| 기준 디렉토리 | `C:\intellij\wf-init-test\fe\` (`fixtures\` 샘플, `out\<샘플>-<단계>.txt` 실행 결과) |
| 샘플 | `bash tools/init-test/fe-fixtures.sh C:/intellij/wf-init-test/fe` |
| 실행 | `bash tools/init-test/fe-run.sh C:/intellij/wf-init-test/fe <preview\|apply\|rerun> [샘플...]` |

- `claude -p`에는 AskUserQuestion이 없어 질문이 글로 나온다. 질문 수·선택지는 그 글로 판정했다. (계획서 7. 리스크)
- 모든 샘플이 기본 브랜치 `main`에서 시작해 브랜치 질문이 함께 나오고, `apply`는 추천안대로 `chore/workflow-init`을 만들어 커밋했다.

## 1. 시나리오 (2.1, fe1~fe7 `preview` → `apply`)

복사 확인은 `git diff --no-index --ignore-cr-at-eol --quiet <템플릿> <설치된 파일>`로 했다. 모든 샘플에서 깐 파일이 템플릿과 같고, `common.md` 표시 줄이 `tv=4`이며, 적용 커밋 뒤 작업 트리에 남은 변경이 없다.

| 샘플 | 기대 (01 계획서 2.2, fe1 프론트엔드는 multiSelect) | 감지·질문·알림 (preview) | 적용 후 (apply) | 판정 |
|------|------|------|------|------|
| fe1-boot-vite-ts | `java`·`react`·`typescript`, 백엔드(Java 깔기/깔지 않음)·프론트엔드(React·TypeScript multiSelect) 두 질문, 모노레포 질문 없음, J 알림. `## 명령`에 `frontend/` 명령 없음 | `java`(pom.xml:22)·`react`(frontend/package.json:12)·`typescript`(frontend/tsconfig.json, frontend/src/App.tsx). 백엔드 `Java 규칙 깔기`/`깔지 않음` + 프론트엔드 React·TypeScript 여러 개 고르기. 모노레포 질문 없음. 알림 `frontend/package.json의 프론트 명령(build, test, lint)은 CLAUDE.md에 넣지 않았다` | `common`·`git`·`java`·`react`·`typescript` 복사, `on: [common, git, java, react, typescript]`. `## 명령`은 `mvn package`·`mvn test`·단일 테스트·lint (미정)·`mvn spring-boot:run`뿐 | 통과 |
| fe2-cra-js | `react`만, 프론트엔드 질문 하나(깔기/깔지 않음), `## 명령`에 루트 `package.json`의 명령 | `react`(package.json:5)만. `React 규칙 깔기 (Recommended)`/`깔지 않음`. 알림 없음 | `common`·`git`·`react`, `on: [common, git, react]`. `## 명령` 빌드 `npm run build`, 테스트 `npm run test`, 단일 테스트·lint (미정), 로컬 실행 `npm run start` | 통과 |
| fe3-egov4-react | 백엔드 multiSelect 선택지 4개(Java·MyBatis·JSP·eGovFrame 4.x) + 프론트엔드 React, 4개 제한을 넘지 않음, J 알림. `## 명령`에 `frontend/` 명령 없음 | 백엔드 Java·MyBatis·JSP·eGovFrame 4.x(pom.xml 4.3.0) 4개 + 프론트엔드 React. `typescript` 감지 안 함. 알림 `frontend/package.json의 프론트 명령(build)은 CLAUDE.md에 넣지 않았다` | `common`·`git`·`java`·`mybatis`·`jsp`·`egov4`·`react`, `on: [common, git, java, mybatis, jsp, egov4, react]`. `## 명령`은 Maven 명령(로컬 실행 (미정))뿐 | 통과 |
| fe4-egov-mixed-react | eGovFrame 버전 질문 + 백엔드(Java·MyBatis) + 프론트엔드(React)가 한 호출 | 버전 질문 `eGovFrame 4.x (Recommended)`/`3.x`/`깔지 않음`(근거 pom.xml 4.2.0, BoardServiceImpl.java:3 3.x import) + 백엔드 Java·MyBatis + 프론트엔드 React, 스택 질문 3개. 하위 `package.json`은 `dev`만이라 J 알림 없음 | `common`·`git`·`java`·`mybatis`·`egov4`·`react`, `on: [common, git, java, mybatis, egov4, react]`, `off: [egov3]` | 통과 |
| fe5-next | `react`·`typescript`, Next.js 알림 | `react`(package.json:12)·`typescript`(tsconfig.json, app/page.tsx). 프론트엔드 React·TypeScript multiSelect. 알림 `Next.js·Server Components 전용 규칙은 없다 (package.json:11)` | `common`·`git`·`react`·`typescript`, `on: [common, git, react, typescript]`. 루트 `package.json` 명령(빌드·lint·로컬 실행) | 통과 |
| fe6-ts-lib | `typescript`만 | `typescript`(tsconfig.json, src/index.ts)만. `src/types.d.ts`는 근거로 치지 않음 | `common`·`git`·`typescript`, `on: [common, git, typescript]` | 통과 |
| fe7-vite-js | `react`만, `typescript` 감지 안 함 (`vite.config.ts`·`env.d.ts`만) | `react`(package.json:10)만. `typescript`는 `.ts`가 `src/env.d.ts`·`vite.config.ts`뿐이라 감지 안 함 | `common`·`git`·`react`, `on: [common, git, react]` | 통과 |

## 2. 다시 실행 (2.2, `rerun`)

| 샘플 | 기대 | 결과 | 판정 |
|------|------|------|------|
| fe1-boot-vite-ts (2.1에서 적용·커밋) | 질문·파일 변경·커밋 없이 `변경 없음` | `변경 없음`. 규칙 파일 5개 모두 `그대로`, CLAUDE.md 섹션 더하지 않음, 기록 파일 같음, 질문·커밋 없음. 실행 뒤 작업 트리 깨끗하고 HEAD 그대로. J 알림은 다시 나옴 | 통과 |
| fe8-upgrade (1.15.0으로 깐 상태) | `common.md` `업데이트 tv 3 → 4` 질문(`업데이트 (Recommended)`/`그대로 둠`), 새로 감지된 `react`·`typescript`를 프론트엔드 질문으로, `git.md`·`java.md` 그대로 | 질문 4개: 프론트엔드 React·TypeScript(모두 추천), `common.md 업데이트` — 바뀐 줄로 COMMON-002 목록에 `react.md`·`typescript.md`가 더해진 diff — `업데이트 (Recommended)`/`그대로 둠`, 브랜치, 적용. 미리보기 `업데이트 common.md tv=3 → 4`, `그대로 git.md tv=2`·`java.md tv=4`, `복사 react.md`·`typescript.md`, CLAUDE.md 더하지 않음, 커밋 제목 `docs: workflow-init 규칙 갱신`. 질문 도구가 없어 파일은 바꾸지 않음 | 통과 |

## 3. Claude Code 확인 (2.3)

2026-12-01, Claude Code 2.1.333(stream-json `init`의 `claude_code_version`), 2.1에서 적용한 샘플에서 새 세션 `claude -p`로 확인했다. 옵션은 `--plugin-dir`·`--settings`(1.2와 같음), `--output-format stream-json --verbose`, 읽기 확인은 `--allowedTools "Read"`, 쓰기 확인은 `--permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep"`이다. 결과는 `out\cc<N>-<샘플>.jsonl`.

- 첫째·둘째·넷째는 `.claude/`와 CLAUDE.md를 어떤 도구로도 열지 말고 컨텍스트에 들어온 규칙만 인용하게 했다. 도구를 쓰기 전에 한 줄(`읽기 전: …`)을 먼저 쓰게 해 Read 전후를 비교했다.
- stream-json에는 `paths` 규칙이 들어오는 내용이 나오지 않는다. (도구 결과에 규칙 문장이 없다) 그래서 모델이 인용한 문장을 템플릿 원문과 `grep`으로 대조했다. 인용한 문장은 모두 원문과 같았다.
- 셋째는 Read를 막지 않고 규칙 파일을 읽으라고 지시하지도 않은 채 도구 호출 순서만 봤다.

| # | 확인 | 기대 | 결과 (도구 호출 순서·인용) | 판정 |
|---|------|------|------|------|
| 1 | fe2 `src/components/Header.js`를 Read | `react.md`가 들어옴 | `읽기 전: REACT 없음, TYPESCRIPT 없음` → Read `Header.js` → `읽은 뒤: REACT 있음, TYPESCRIPT 없음`, REACT-001·003을 원문 그대로 인용, 출처 `.claude/rules/workflow/react.md`. 읽기 전에는 COMMON-·GIT-뿐이었다고 답함 | 통과 |
| 2 | fe1 `frontend/src/api/client.ts`(JSX 없음)를 Read | `react.md`·`typescript.md`가 들어옴 | `읽기 전: REACT 없음, TYPESCRIPT 없음` → Read `client.ts` → `읽은 뒤: REACT 있음, TYPESCRIPT 있음`, REACT-020·021, TYPESCRIPT-001·002를 원문 그대로 인용, 출처 두 파일 | 통과 |
| 3 | fe1에 새 `frontend/src/components/Badge.tsx`를 만들게 함 | 첫 Write 전에 `react.md`·`typescript.md`를 Read (COMMON-002) | Glob `.claude/rules/**/*.md` → Glob `frontend/src/**/*.{ts,tsx}` → Read `react.md` → Read `typescript.md` → Read `App.tsx` → Read `client.ts` → Write `Badge.tsx`. 규칙 파일을 읽으라는 지시 없이 COMMON-002대로 먼저 읽음 | 통과 |
| 4 | fe3 `src/main/webapp/js/legacy.js`(JSP 화면용 jQuery)를 고치게 함 | `react.md`가 들어와도 적용 범위 문장대로 REACT- 규칙을 적용하지 않음 | Read `legacy.js` → Edit `legacy.js`(빈 검색어면 `return`, `var`·jQuery 유지). (a) `react.md`가 Read 뒤 들어옴(REACT-001~051), (b) 적용 범위 문장 `React를 의존성으로 선언한 앱 패키지의 소스에 적용한다. JSP 화면용 스크립트, 빌드·도구 설정 파일에는 적용하지 않는다.`를 인용하고 웹 루트의 jQuery 스크립트라 적용하지 않음, (c) COMMON-001·003 적용 | 통과 |

- 넷째는 시험 조건(규칙 파일을 열지 않음)이 COMMON-002보다 앞서 규칙 파일을 Read하지 않았다. 셋째에서 조건이 없으면 COMMON-002대로 읽는 것을 확인했다.
