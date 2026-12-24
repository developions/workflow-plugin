---
description: 프로젝트의 기술 스택(Java·MyBatis·JSP·eGovFrame 3.x/4.x·React·TypeScript)을 감지해 플러그인의 공통 코드·git 규칙 파일을 .claude/rules/workflow/에 깔고, CLAUDE.md에 workflow 커맨드가 읽는 명령·git 섹션을 갖춘다
argument-hint: "(인자 없음)"
disable-model-invocation: true
---

# workflow-init

Unifies the code rules of multiple projects into **the same sentences**. Copies the plugin's rule templates into the project as-is, and sets up the CLAUDE.md `## 명령`·`## git` sections that `workflow-plan`·`workflow-do` read.

Requirements: `ai-work/requirements/workflow-init-mvp.md` (M- numbers) and `ai-work/requirements/workflow-init-react.md` (FE- numbers) in the plugin repository

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: questions (AskUserQuestion question text and options), notices, and the completion report. Results of called skills (`/simplify`, `/code-review`, etc.) and agents that come back in English or another style are rewritten in Korean 합니다체 when relayed.
- **Everything written into CLAUDE.md (the `## 명령`·`## git` sections), the record file `.claude/workflow-init.yaml` and commit messages is Korean** too, following the formats below. Rule files under `.claude/rules/workflow/` are copied from the templates unchanged. Code, code comments and identifiers follow the project's own conventions.
- Strings in backticks below that contain Korean (section titles, field names, status values, markers, option labels, record and notice formats) are literal. Search for them and write them exactly as given; never translate them.

## Input

```
$ARGUMENTS
```

- Takes no arguments. If there are arguments, do not ignore them: say `이 버전의 workflow-init은 인자를 받지 않는다`, then ask with AskUserQuestion: `인자 없이 진행 (Recommended)` / `중단`. (M-02)

## Absolute rules

- **Write rule files only by shell copy.** Files under `.claude/rules/workflow/` are created only by copying the templates with Bash `cp` or PowerShell `Copy-Item`. Do not write or change rule content with the Write·Edit tools. (With the same version, the file must be identical in every project.)
- **Per-file ownership.** `.claude/rules/workflow/` is owned by this command. Other `.claude/rules/` files (made by people) are only read, never changed.
- **In CLAUDE.md, add only the two sections `## 명령`·`## git`.** Do not delete or change existing content. If a section with the same heading already exists, do not change that section either.
- Get confirmation with a preview before writing. If there is no file to change at all, do not ask; end with `변경 없음`.
- Do not write secret values (passwords, tokens, the account in connection strings) into CLAUDE.md, the record file, commit messages or reports. If a detected command contains one, replace that part with `<비밀 값>` and mention it in the completion report. (M-16)
- Do not push.
- Ask questions with AskUserQuestion. At most 4 at a time; add `(Recommended)` to the first option for the recommended choice. Bundle questions that do not depend on each other into one call.

## Paths

| Name | Path |
|------|------|
| Template | `${CLAUDE_PLUGIN_ROOT}/templates/init/rules/<이름>.md` |
| Install location | `<저장소 루트>/.claude/rules/workflow/<이름>.md` |
| Record file | `<저장소 루트>/.claude/workflow-init.yaml` |
| Target CLAUDE.md | Root `CLAUDE.md`. If it does not exist and `.claude/CLAUDE.md` does, that file. If both exist, use the root file and mention it in the completion report. If neither exists, create a new one at the root (M-03) |

- Names (stack tokens): `common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript`. `common` (common code rules) and `git` (commit rules) are always installed, regardless of stack. (FE-06)
- One rule in a template is a list line starting with `- **<ID>** <규칙 문장>`. IDs have the form `COMMON-001`, `GIT-001`, `JAVA-001`, `MYBATIS-001`, `JSP-001`, `EGOV3-001`, `EGOV4-001`, `REACT-001`, `TYPESCRIPT-001`. Count rules with `grep -cE '^- \*\*[A-Z0-9]+-[0-9]{3}\*\*'`.
- The marker line of a template file: `<!-- workflow-init: <이름> tv=<숫자> -->`. It is on the line right after the frontmatter (`paths`) (on the first line for `common.md`·`git.md`, which have no frontmatter). `tv` goes up every time the template content changes. Read the `tv` of an installed file from the same line. (`grep -m1 -o 'workflow-init: [a-z0-9]* tv=[0-9]*'`)

## Procedure

### 1. Preparation
1. If this is not a git repository (`git rev-parse --show-toplevel` fails), stop. Say that git is used for copy comparison and commits. (M-04) All later paths are relative to the repository root.
2. Note the current branch (`git branch --show-current`), the default branch (`git symbolic-ref --short refs/remotes/origin/HEAD` with `origin/` removed; if that is missing, the first that exists among local branches in the order `main` → `master` → `develop`; if `develop` exists, it is also a default branch; the same criterion as the other workflow commands), and the uncommitted changes of the target files (CLAUDE.md, `.claude/rules/workflow/`, the record file) (`git status --short -- <경로...>`).
3. If the record file exists, read it. Stacks in `stacks.off` are not asked about even if detected this time. (M-19) If the record file's `version` is higher than the current plugin version (`version` in `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`), change no files, report `플러그인 업데이트 필요 — /plugin marketplace update workflow-tools`, and end.

### 2. Detection
Detect only by the rules below. Running twice in the same repository must give the same result. Keep a `path:line` for each piece of evidence, for use in the preview.

**Stacks** (M-12, FE-05)

| Stack | Evidence (detected if any one exists) |
|------|-----------------------------|
| `java` | `pom.xml`·`build.gradle`·`build.gradle.kts` at the root or below, or `**/*.java` |
| `mybatis` | A dependency with groupId `org.mybatis` in a build file (`mybatis`, `mybatis-spring`, `mybatis-spring-boot-starter`), or an XML that declares `mybatis-3-mapper.dtd` |
| `jsp` | `**/*.jsp`, or a `tomcat-embed-jasper`·`jstl` dependency |
| `egov3` | An eGovFrame runtime dependency with groupId `egovframework.rte` and a version starting with `3.`, or (when the dependency version cannot be known) `import egovframework.rte.` in source |
| `egov4` | An eGovFrame runtime dependency with groupId `org.egovframe.rte`, a dotted artifactId (`org.egovframe.rte.ptl.mvc`, etc.) and a version starting with `4.`, or (when the dependency version cannot be known) `import org.egovframe.rte.` in source |
| `react` | A dependency whose key is exactly `react` in `dependencies`·`devDependencies`·`peerDependencies` of a `package.json` at the root or below (other names such as `react-dom`, `@types/react` are not evidence) |
| `typescript` | At least one app source file `*.ts`·`*.tsx` under a directory that has `tsconfig.json` (or `tsconfig.*.json`). App source excludes `*.d.ts` and the build config files `*.config.ts`·`*.config.mts`·`*.config.cts` (`vite.config.ts`, etc.). If only these two kinds exist, do not detect. Evidence is the tsconfig file and one app source file |

- Exclude `.git/`, `node_modules/`, `target/`, `build/`, `out/`, `.gradle/`, `.idea/` from the search.
- If a dependency version is a property (the official 4.x sample uses `${org.egovframe.rte.version}`, 3.x commonly `${egovframework.rte.version}`), find its value in the same build file (and in the parent POM too, if it is in the repository).
- For projects that keep jars without a build tool, treat the file names of `**/WEB-INF/lib/*.jar` (`egovframework.rte.fdl.cmmn-3.10.0.jar`, `org.egovframe.rte.fdl.cmmn-4.3.0.jar`, `egovframe-rte-fdl-cmmn-5.1.0.jar`, etc.) as dependency evidence and use the version in the name.
- If the version cannot be known from dependencies and imports are the only evidence: treat `import egovframework.rte.` as `egov3`. (2.x uses the same package, but 2.x projects are rare, so recommend 3.x and write `버전 확인 못함` in the option description.) `import org.egovframe.rte.` cannot tell 4.x from 5.x, so write `버전 확인 못함 — 5.x면 고르지 않는다` in the `egov4` option description and leave it out of the recommended set.
- A project's own package starting with `egovframework.` (e.g. `egovframework.example.sample`) is not eGovFrame evidence. That convention is used regardless of version. Only runtime (`rte`) imports and dependencies are evidence.
- **eGovFrame 2.x and below**: if the groupId is `egovframework.rte` and the version is `2.` or lower, detect neither `egov3` nor `egov4`, and put `eGovFrame 2.x는 다루지 않는다` in the notices.
- **eGovFrame 5.x and above**: if the groupId is `org.egovframe.rte` and the version is `5.` or higher, or the artifactId is hyphenated (`egovframe-rte-*`), do not detect `egov4`, and put `eGovFrame 5.x 전용 규칙은 아직 없다 (4.x와 패키지는 같지만 Java 17·jakarta 기반)` in the notices.
- **If both 3.x and 4.x appear** (mid-migration), ask which one in step 3. Recommend the side of the runtime dependency version in the build file (or the `WEB-INF/lib` jars). If both are build-file evidence (multi-module, etc.), recommend 4.x. (the migration target) Install only one.
- **Next.js**: if any `package.json` has a dependency with key `next` in the same three dependency sections as `react`, put `Next.js·Server Components 전용 규칙은 없다 (<package.json path:line>)` in the notices. `react` detection and its question stay as they are. Even if `깔지 않음` is chosen in the React question, report it, since it is a detected fact. (Same way as the eGovFrame 5.x notice, FE-05)
- **iBATIS**: if there is only an `ibatis` dependency or `sql-map-2.dtd`·`sqlMap` XML and no MyBatis evidence, do not detect `mybatis`, and put `iBATIS 규칙 템플릿은 없다` in the notices.
- **Monorepo·multi-module**: if two or more non-root subdirectories have build files (`pom.xml`, `build.gradle(.kts)`, `package.json`), ask `루트 기준으로 진행 (Recommended)` / `중단` in step 3. Write the build file locations in the question text. Submodules grouped by `<modules>` of the root `pom.xml` or by `include` of `settings.gradle` count the same. If the record file already exists (an earlier run proceeded from the root), do not ask; only put it in the notices. (M-05) A structure with only root build files (`pom.xml`·`build.gradle(.kts)`) and one sub-`package.json` (e.g. Spring Boot + `frontend/`) has only one subdirectory, so it does not trigger this question. (FE-05)

**Commands** (M-14) — values are decided only from the table below. If not applicable or not found, the value is `(미정)`.

| Item | Maven (`pom.xml`) | Gradle (`build.gradle(.kts)`) |
|------|-------------------|-------------------------------|
| Executable | `./mvnw` if `mvnw` exists, otherwise `mvn` | `./gradlew` if `gradlew` exists, otherwise `gradle` |
| `빌드` (build) | `<실행 파일> package` | `<실행 파일> build` |
| `테스트` (test) | `<실행 파일> test` | `<실행 파일> test` |
| `단일 테스트` (single test) | `<실행 파일> -Dtest=<클래스>#<메서드> test` | `<실행 파일> test --tests <클래스>.<메서드>` |
| lint | The plugin, if present: `maven-checkstyle-plugin` → `checkstyle:check`, `spotless-maven-plugin` → `spotless:check`, `maven-pmd-plugin` → `pmd:check` (if several, join them on one line with spaces) | `checkstyle` → `checkstyleMain`, `com.diffplug.spotless` → `spotlessCheck`, `pmd` → `pmdMain` |
| `로컬 실행` (local run) | `spring-boot-maven-plugin` → `spring-boot:run`, `tomcat7-maven-plugin` → `tomcat7:run`, `jetty-maven-plugin` → `jetty:run` | `org.springframework.boot` → `bootRun`, `org.gretty` → `appRun` |

- If there is a `package.json` at the root, read only the `build`·`test`·`lint`·`start` (`dev` if absent) keys of `scripts`, and add them as `프론트 빌드`·`프론트 테스트`·`프론트 lint`·`프론트 실행` lines. Do not write a `프론트 …` line whose key is missing. (Do not write it as `(미정)`.) The runner is decided by the lock file. (`pnpm-lock.yaml` → `pnpm`, `yarn.lock` → `yarn`, otherwise → `npm run`) If there is no Java build file, write the five lines `빌드`·`테스트`·`단일 테스트`·`lint`·`로컬 실행` without `프론트`; lines whose key is missing, and `단일 테스트`, are `(미정)`.
- Do not read the commands of a non-root `package.json` (`frontend/package.json`, etc.). If that file's `scripts` has any of `build`·`test`·`lint`·`typecheck`, put `<경로>/package.json의 프론트 명령(<있는 키>)은 CLAUDE.md에 넣지 않았다 — 하위 디렉토리 명령 감지는 다음 릴리스에서 다룬다` in the notices, once per such file. (Do not report it if it has only `start`·`dev`. FE-05, chapter 2 J of the requirements document)
- A project deployed to an external WAS (no local-run plugin) gets `로컬 실행: (미정)`. Do not guess.

**git format** (M-15)
- Commits: if 70% or more of the subjects of `git log --no-merges --format=%s -30` are Conventional Commits (`^[a-z]+(\([^)]+\))?!?: `), it is `conventional`. If 70% or more have one other shape (starting with `[<값>] `, `<KEY-번호> `, `#<번호> `, etc.), it is `project`; turn that shape into a format string. Keep characters that are the same in all subjects as they are, write changing numbers as `<번호>`, changing category values as `<모듈>`, and the remaining text as `<설명>`. (E.g. `[<모듈>] <설명>`, `PROJ-<번호> <설명>`, `#<번호> <설명>`) Write the branch format the same way, with the name part as `<이름>`. (E.g. `feature/PROJ-<번호>-<이름>`) If there are fewer than 10 commits, or it is neither, it is `conventional`.
- Branches: take the names from `git for-each-ref --format='%(refname:short)' refs/heads refs/remotes` excluding the default branch·`HEAD` (strip remote names like `origin/` and count identical names once), and check them in the order below. If there are fewer than 5 branches, it is `default`.
  1. If 70% or more start with the same key shape (`<KEY-번호>-`, `#<번호>-`, `<번호>-`) after the same prefix, it is `project`. (E.g. `feature/<KEY-번호>-<이름>`) It is `project` even if the prefix is in the list below.
  2. Otherwise, if 70% or more are `<접두어>/<이름>` and the prefix is one of `feature`·`fix`·`hotfix`·`refactor`·`docs`·`chore`·`release`, it is `default`.
  3. Otherwise, if 70% or more have one other shape, it is `project`; if neither, `default`.
- Ask in step 3 only about what was guessed as `project`. (Recommended: the guessed format / other option: the default format)

**CLAUDE.md** (M-20, M-21)
- Look for the `## 명령`·`## git` headings in the target CLAUDE.md. If one is present, do not add that section.
- If there is a section with a different heading that covers the same content (`## Commands`, `## Build`, `## 빌드`, `## Git`, `## 커밋`, etc. — one whose heading or first few lines have build·test commands or a commit format), do not add that section either, and put `CLAUDE.md의 <제목>이 같은 내용을 다룬다 — 섹션을 더하지 않음` in the notices.
- If there is no CLAUDE.md and the root has `AGENTS.md`, ask in step 3 whether to add an `@AGENTS.md` import.

### 3. Confirmation questions
Ask only the applicable ones below, all at once. (If there are more than 4, split them into groups of 4 from the top.)

1. **Monorepo** (if applicable in step 2): `루트 기준으로 진행 (Recommended)` / `중단`
2. **Stacks** (M-13, FE-07): `common`·`git` are not asked about; they are always installed. Ask only about detected stacks that are not in `stacks.off`. Split the stacks to ask about into two: the **backend question** (`java`·`mybatis`·`jsp`·`egov3`/`egov4`) and the **frontend question** (`react`·`typescript`). (A question holds at most 4 options, and up to 6 stacks may be detected, so one question cannot hold them all.)
   - Ask each question by the same rule. If there are 2 or more stacks, use multiSelect. One option per stack: `<표시 이름> 규칙` (one or two evidence `path:line` in the description). Write `모두 고르는 것을 추천합니다` in the question text. Display names: `java` Java, `mybatis` MyBatis, `jsp` JSP, `egov3` eGovFrame 3.x, `egov4` eGovFrame 4.x, `react` React, `typescript` TypeScript.
   - If there is 1: `<표시 이름> 규칙 깔기 (Recommended)` / `깔지 않음`.
   - **Not recommended**: `egov4` found only by imports (`버전 확인 못함 — 5.x면 고르지 않는다` in step 2). If it is the only stack in the question, reverse the order: `깔지 않음 (Recommended)` / `eGovFrame 4.x 규칙 깔기`. In a multiSelect question, put it last and write `eGovFrame 4.x를 뺀 나머지를 모두 고르는 것을 추천합니다` instead of `모두 고르는 것을 추천합니다`.
   - Stacks in `stacks.on` or already installed are turned on without asking if detected again this time. Ones no longer detected are not turned on; `Disabled stacks` in step 4 handles them. However, stacks in `stacks.keep` (`유지` was chosen earlier in `Disabled stacks`) are turned on without asking even if not detected.
   - Drop a question that has no stacks to ask about. If neither question has any, do not ask.
   - **Enabled stacks** (`켠 스택`) = `common` + `git` + those chosen in the stack questions (including the eGovFrame version question below) + those turned on above without asking (including `stacks.keep`) + those for which `유지` was chosen in `Disabled stacks` in step 4.
   - If both 3.x and 4.x appear, ask a separate **eGovFrame version question**: `eGovFrame <빌드 파일 버전> (Recommended)` / `eGovFrame <다른 버전>` / `eGovFrame 규칙 깔지 않음`. Write both pieces of evidence in the question text. This question replaces the eGovFrame option of the backend question. Ask the backend question with the remaining backend stacks (those of `java`·`mybatis`·`jsp` to ask about) by the rules above, and ask the frontend question unchanged.
   - Put the stack questions (eGovFrame version·backend·frontend, at most 3) together in one AskUserQuestion call. Even when splitting into groups of 4 in the order above, the first call is the monorepo question + at most 3 stack questions, so the stack questions are never split across calls.
3. **git format** (only what was guessed as `project`): for commits and branches each, `이 저장소 형식: <형식> (Recommended)` / `기본 형식: <Conventional Commits | <type>/<summary>>`. Write the 3 most recent subjects·branches in the question text as evidence.
4. **AGENTS.md**: write `CLAUDE.md를 만들면 Claude Code가 AGENTS.md를 더 이상 읽지 않습니다` in the question text, with `CLAUDE.md 맨 위에 @AGENTS.md 넣기 (Recommended)` / `넣지 않음`.

- Detected stacks not chosen in the stack questions go into `stacks.off`. (They are not asked about again on the next run.)
- If "Other" in the backend·frontend questions asks for a stack that was not detected, turn that stack on too. Its evidence is `사용자 지정`.

### 4. Decide what to change
For each enabled stack (including `common`·`git`), compare the template with the installed file. (M-17)

- Comparison: if there is no installed file, `없음`. If there is, judge by the exit code of `git diff --no-index --ignore-cr-at-eol --quiet <템플릿> <설치된 파일>`. 0 means `같음` (same), 1 means different. (Files that differ only in line endings are `같음`.)
- If they differ, compare the `tv` of the two files' marker lines.

| Installed file | Decision |
|-------------|---------|
| None | `복사` |
| Same | none (`그대로`) |
| Installed `tv` < template `tv` (the plugin changed the rules) | Ask: `업데이트 (Recommended)` / `그대로 둠` |
| Same `tv` but different content (a person edited it) | Ask: `템플릿으로 되돌림 (Recommended)` / `그대로 둠`. Write `프로젝트만의 규칙·예외는 .claude/rules/project.md 같은 다른 파일에 규칙 ID를 들어 씁니다` in the question text |
| Installed `tv` > template `tv` | Do not change it. Notice: `<이름>.md는 더 새 플러그인으로 깔렸다 — 플러그인 업데이트 필요` |
| No marker line | Treat it as a file made by a person and do not change it. Notice: `<이름>.md는 workflow-init이 만든 파일이 아니다 — 고치지 않음` |

- For each file asked about, write the changed lines of `git diff --no-index <설치된 파일> <템플릿>` in the question text (if long, the first 30 lines and the line count). If there are several files, ask about them together.
- **Disabled stacks** (`꺼진 스택`) (M-18): if `.claude/rules/workflow/` has a `<이름>.md` (one in the name list above) that is not an enabled stack, ask. (Stacks no longer detected, stacks not chosen in step 3) Options: `유지 (Recommended)` / `삭제`. However, if one of `egov3`·`egov4` is an enabled stack, the other one's file gets `삭제 (Recommended)` / `유지`. (If both files exist, rules with the same number point to different classes. This holds whether or not the enabled side's file is newly installed this time.) Stacks for which `유지` is chosen go into `stacks.on` and `stacks.keep`, so they are not asked about again on the next run. Stacks for which `삭제` is chosen go into `stacks.off`.
- If `.claude/rules/workflow/` has files outside the name list, do not change them; report them.
- **CLAUDE.md**: settle the sections that step 2 decided to add. The content follows `CLAUDE.md section format` below.
- **Record file**: build the new content per `Record file format` below and compare it with the current file. If it is the same, do not write it.
- **Uncommitted target files** (`커밋되지 않은 대상 파일`): among the name-list files in `.claude/rules/workflow/` and the record file, those untracked by git or with uncommitted changes (`git status --short -- .claude/rules/workflow .claude/workflow-init.yaml`) go into this commit even if they are `그대로`. They were left by an earlier run that could not commit, or installed by a person and not committed; leaving them out means the rules never reach other people. Write `커밋되지 않은 대상 파일 포함: <파일>` in the preview. CLAUDE.md is a file people write, so include it only if sections were added this time, or if it is untracked by git (`??`) and has a `## 명령` or `## git` heading. (The case where an earlier run created it and could not commit. Uncommitted changes of a tracked CLAUDE.md are not included.)
- If there is nothing to change above (`복사`, update, revert, delete, CLAUDE.md sections, record file) and no uncommitted target files, report `변경 없음` and end. Ask no questions and make no commit. (Still write the completion report's `Last line`.) If there is nothing to change but there are uncommitted target files, change the step 5 options to `커밋 (Recommended)` / `커밋하지 않음` and ask.

### 5. Preview and confirmation (M-22)
Get confirmation with one AskUserQuestion call. If the current branch is a default branch, put a **Branch** question in the same call: `새 브랜치 <이름>에서 진행 (Recommended)` / `현재 브랜치(<이름>)에서 진행`. Name the new branch by the decided branch format. (`chore/workflow-init` for the default format) On the preview's `브랜치:` line, write `<새 브랜치 이름> (아래 브랜치 질문에 따름)`.

Apply question text:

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

- Count the rules from the templates by the method in `Paths`.
- If a target file had uncommitted changes from before the run, write `실행 전 변경 포함: <파일>`. (They are committed together.)
- Check **each** target file (rule files, record file, CLAUDE.md) with `git check-ignore -- <파일...>`: it prints only the ignored ones. (One file does not speak for the others: the ignore rules may cover only `.claude/*.yaml`, or have an exception for some files. A file git already tracks is not printed and can be committed.) Leave only the printed files out of the commit, and write them in the preview: `커밋할 수 없음 — git이 무시함: <파일>`. If all rule files are ignored, `규칙 파일은 커밋할 수 없음 — .claude/가 무시됨`.
- **Symbolic links** (`심볼릭 링크`): check whether `.claude`, `.claude/rules`, `.claude/rules/workflow`, any target file or the target CLAUDE.md is a symbolic link (Bash `[ -L <경로> ]` and `readlink`; PowerShell `(Get-Item -Force <경로>).LinkType` and `.Target`). Writing goes through the link and changes the real file.
  - If the real location is inside this repository (e.g. CLAUDE.md → AGENTS.md), write `<경로> → <실제 경로> (링크): 실제 파일이 바뀜` in the preview, and commit the real path. (git refuses a path beyond a linked folder.) Do not replace the link with a regular file.
  - If it is outside the repository, other projects may share that file. Write `<경로>는 저장소 밖 <실제 경로>를 가리킴 — 적용하면 그 위치의 파일이 바뀌고, 이 저장소에는 커밋되지 않음` in the preview, change the options to `중단 (Recommended)` / `그대로 적용`, and leave those files out of the commit. If the link is broken, stop and report it.
- Write a `커밋 제목: <7단계 제목>` line.
- Options: `적용하고 커밋 (Recommended)` / `적용만 (커밋하지 않음)` / `중단`. If no files are left to commit after leaving out the ignored files, drop the first and use `적용 (Recommended)` / `중단`. If only CLAUDE.md can be committed, write the first as `적용하고 CLAUDE.md만 커밋 (Recommended)`.
- At the end of the question text, write `적용하면 .claude/ 쓰기 명령의 승인 창이 한 번 뜰 수 있습니다`. (sub-step 2 of step 6)

### 6. Write
1. If a new branch was chosen in step 5, create it with `git switch -c <이름>`. (Uncommitted changes come along.)
2. **Write under `.claude/` with a single shell command.** Depending on permission settings, each shell command asks for approval, so splitting the commands opens as many approval prompts as there are files. Bundle folder creation, copying, deletion and record-file writing into one command so approval is asked at most once. (This also prevents a partial write when it is rejected midway.) If approval is not obtained (rejected, non-interactive run), do not work around it with another command; stop without writing anything, and write `.claude/ 쓰기 승인을 받지 못해 적용하지 않음 — 대화형 세션에서 다시 실행` in the completion report. Do not write CLAUDE.md (sub-step 3) either. (So nothing is half-applied)
   - Bash (`<P>` is `${CLAUDE_PLUGIN_ROOT}/templates/init/rules`):
     ```bash
     mkdir -p .claude/rules/workflow \
       && cp "<P>/common.md" "<P>/git.md" "<P>/java.md" .claude/rules/workflow/ \
       && rm -f .claude/rules/workflow/egov3.md \
       && printf '%s\n' '# workflow-init이 쓴다. …' 'version: "<플러그인 버전>"' 'stacks:' '  on: [common, git, java]' '  off: []' > .claude/workflow-init.yaml
     ```
   - PowerShell (if `CLAUDE_PLUGIN_ROOT` is not available as an environment variable, use the plugin path containing this command file):
     ```powershell
     $ErrorActionPreference = 'Stop'; $p = "$env:CLAUDE_PLUGIN_ROOT/templates/init/rules"; New-Item -ItemType Directory -Force .claude/rules/workflow | Out-Null; 'common','git','java' | ForEach-Object { Copy-Item -LiteralPath "$p/$_.md" -Destination ".claude/rules/workflow/$_.md" -Force }; '.claude/rules/workflow/egov3.md' | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { Remove-Item -LiteralPath $_ -Force }; Set-Content -Encoding utf8NoBOM .claude/workflow-init.yaml -Value @('# workflow-init이 쓴다. …','version: "<플러그인 버전>"','stacks:','  on: [common, git, java]','  off: []')
     ```
     (`$ErrorActionPreference = 'Stop'` stops at the first failure, as `&&` does in Bash, so the record file is not written when a copy or deletion failed. A file already gone is not a failure.) (Windows PowerShell 5.1 has no `utf8NoBOM`, so write without a BOM with `[IO.File]::WriteAllLines((Resolve-Path .claude).Path + '\workflow-init.yaml', $lines)`)
   - Include only the applicable parts among copying·deletion·record-file writing. (E.g. if the record file is unchanged, drop the `printf` part.)
   - When the command finishes, run the step 4 comparison again and check that all copied files are `같음` and that the files to delete no longer exist. If not (the command failed, or a file is locked), stop without committing and report which files are not as intended.
3. CLAUDE.md: if it does not exist, create it. (If the AGENTS.md import was chosen, `@AGENTS.md` on the first line, then a blank line) If it exists, leave one blank line at the end of the file and append the sections. Follow the existing line endings (CRLF/LF). Write the root `CLAUDE.md` with the Edit·Write tools. (It is not a rule file.)
   - If the target is `.claude/CLAUDE.md`, do not write it with the Edit·Write tools; add an append at the end of the shell command of sub-step 2. (It is under `.claude/`, so writing it separately needs one more approval, and if that is rejected only the rule files are applied.) Bash: `&& cat >> .claude/CLAUDE.md <<'EOF' … EOF` (for a CRLF file, passed through `| sed 's/$/\r/'`); PowerShell: append without a BOM with `[IO.File]::AppendAllText(<경로>, <내용>, (New-Object Text.UTF8Encoding $false))`. After writing, check that both headings are in the file.
   - If CLAUDE.md cannot be written (rejected, failed), do not commit. Write `CLAUDE.md를 쓰지 못함 — 규칙 파일만 적용됨, 커밋하지 않음` and the sections that were to be added in the completion report.

### 7. Commit (M-23~M-26)
Only when `적용하고 커밋` or `적용하고 CLAUDE.md만 커밋` was chosen in step 5. (Also for `그대로 적용` of **Symbolic links**, if files that can be committed remain: commit only those.) For the latter, commit only CLAUDE.md: the rule files and the record file are ignored by git. (Do not add them with `git add -f`.)

- Commit only the files created, changed or deleted this time (rule files, CLAUDE.md, record file) and the uncommitted target files of step 4, with `git commit -- <경로...>` (deleted files are included by path). Run `git add` only for files git does not track yet (`git ls-files --error-unmatch -- <파일>` fails); name tracked files (including deleted ones) only in `git commit -- <경로...>`, which commits their working-tree content without staging them first. (So a failed commit leaves the parts the user staged beforehand as they were.) Do not use `git add -A`·`git add .` without paths.
- The subject follows the decided `git` format. The category slot takes the documentation-change value (`docs` if no value is defined); the description is `workflow-init 규칙 적용` the first time, and `workflow-init 규칙 갱신` when changing what is already installed. (E.g. `docs: workflow-init 규칙 적용`, `[docs] workflow-init 규칙 갱신`) Write no body. There is no plan, so there is no `Plan:` line either.
  - If the format's slot is an issue key (`<KEY-번호>`, `#<번호>`) rather than a category, find a key of the same shape in the current branch name and use it. (E.g. branch `feature/PROJ-106-rules` → `PROJ-106 workflow-init 규칙 적용`) If the branch has no key, put a `커밋 이슈 키` question into the step 5 apply question: `키 없이 'workflow-init 규칙 적용' (Recommended)` / `커밋하지 않음` (the key is entered via Other). Do not guess the key from recent commits.
- After committing, report it in one line: `커밋 <해시> <제목>`. If pre-run changes were included, append `(실행 전 변경 포함: <파일>)`. (The same notice line as the other workflow commands)
- If a hook fails, do not bypass it with `--no-verify`. Do not change the rule files. Unstage only the files newly added with `git add` this time, with `git restore --staged -- <경로...>`; do not run it on tracked files, whose staged parts are the user's. Write the cause and the command to commit directly (`git add -A -- <경로...> && git commit -m "<제목>" -- <경로...>`) in the completion report.
- After committing, compare the rule files with the templates again. (the step 4 comparison) If a hook (formatter, etc.) changed them, write `커밋 훅이 <파일>을 바꿨다 — .claude/rules/workflow/를 포매터 제외 목록(.prettierignore, lint-staged 설정 등)에 넣으세요` in the completion report.

## CLAUDE.md section format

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

- Write commands that were not found as `(미정)`, without backticks. `workflow-do` treats `(미정)` as not found and searches again or asks.
- Add the `package.json` lines as `프론트 …` lines per the step 2 rules.
- For a `project` format, write the corresponding lines as `- 커밋 메시지: \`<형식>\` (이 저장소의 관례. 예: \`<최근 제목 하나>\`)` and `- 브랜치: \`<형식>\` (이 저장소의 관례. 예: \`<최근 브랜치 하나>\`)`. The example is, for commits, the subject of `git log --no-merges --format=%s -1` (if it does not fit the format, the most recent subject that does), and for branches, the current branch (if it does not fit the format, the lexicographically first name that does). (So every run gives the same example)
- People may edit these two sections. On a re-run, if the same heading exists, do not change it.

## Record file format

```yaml
# workflow-init이 쓴다. 끈 스택을 다시 켜려면 off에서 지운 뒤 /workflow:workflow-init을 실행한다.
version: "<플러그인 버전>"
stacks:
  on: [common, git, java, mybatis]
  off: [jsp]
```

- Write `on`·`off`·`keep` in the order of the name list above (`common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript`). Empty is `[]`. `common`·`git` are always in `on`. (A record file from 1.11.x or below without `git` gets `git` added and is rewritten on the next run.)
- `keep` holds stacks that are not detected but for which `유지` was chosen in `Disabled stacks`. If there are any, write it on the line after `off`, like `  keep: [egov3]`; if empty, do not write the line. (A missing line is read as empty.) If a stack is detected again, remove it from `keep`. (It stays in `on`.)
- Change `version` to the current plugin version only when the file is written because another value changed. (If only the version differs, do not write the file.)
- Keep no other values (commands, git format). Those are in CLAUDE.md.

## Completion report (M-27)

- Rule files: per file, `복사` / `업데이트 tv a → b` / `되돌림` / `그대로` / `삭제` / `그대로 둠 (사용자 선택)` and the rule count
- CLAUDE.md: path, sections added (if none, `더하지 않음 — <이유>`), commands left as `(미정)`
- Enabled stacks / disabled stacks
- Notices: whichever apply of: monorepo root basis, eGovFrame 2.x or below·5.x or above·version unknown, Next.js detected, front commands of a sub-package.json, iBATIS only, a person-edited file left as is, a same-named file made by a person, a file installed by a newer plugin, a differently titled section with the same content, CLAUDE.md in two places, secret values masked, `.claude/` ignored, formatter changes
- Commit result (commit line / `커밋 안 함 — <사유>` / hook-failure guidance). State that nothing was pushed.
- **Merging the init branch**: if a new branch was chosen in step 5 and the commit was made on it, write `init 결과는 <브랜치 이름> 브랜치에 있습니다. 기본 브랜치(<이름>)에 합친 뒤 plan을 시작합니다. (합치지 않고 plan을 시작해도 됩니다. 그때는 plan이 이 브랜치에서 작업 브랜치를 갈라 만들어 규칙 파일과 CLAUDE.md 섹션이 따라가고, init 커밋이 그 작업의 PR에 함께 들어갑니다)`. If it proceeded on the current branch or did not commit, do not write it.
- One line: `프로젝트만의 규칙이나 기준 규칙의 예외는 .claude/rules/project.md 같은 파일에 규칙 ID를 들어 씁니다. (예: - JAVA-005는 legacy/** 아래 파일에 적용하지 않는다 — 이유) .claude/rules/workflow/ 파일은 고치지 않습니다.`
- **Last line**: end the completion report with the single line `` 다음: `/workflow:workflow-plan <요구사항>` ``. It is the same line when nothing was committed, when the run ended with `변경 없음` in step 4, and when `.claude/` write approval was not obtained. (Leave `<요구사항>` as is; the user replaces it with a requirements document path or sentence.) Add no explanation to it, and write nothing after this line. (Same as the last-line rule of the other workflow commands. It lets Claude Code's prompt suggestion offer this line as the next prompt.)
