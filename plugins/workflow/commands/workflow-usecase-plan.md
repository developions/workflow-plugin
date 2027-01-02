---
description: workflow-plan 작업계획서를 기반으로 Playwright MCP에서 실행 가능한 usecase 계획서(ai-work/usecases)를 생성하거나 갱신한다. 사용자가 작업계획서의 usecase(화면 테스트 시나리오) 계획서를 만들어 달라고 하거나 기존 usecase 계획서에 시나리오·단계를 추가·수정해 달라고 하면 Claude도 문서를 직접 고치지 않고 이 커맨드를 부른다. 단위 테스트 작성이나 화면을 바로 확인해 달라는 요청에는 부르지 않는다.
argument-hint: "@ai-work/plans/YYMMDD/HHMISS_xxx.md [추가 요청사항] | @ai-work/usecases/YYMMDD/HHMISS_xxx.md <추가·수정할 시나리오>"
---

# workflow-usecase-plan

Takes a work plan (작업계획서) created by `workflow-plan` by mention, and creates a **usecase plan that Playwright MCP can run**.

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: questions (AskUserQuestion question text and options), notices, and the completion report. Results of called skills (`/simplify`, `/code-review`, etc.) and agents that come back in English or another style are rewritten in Korean 합니다체 when relayed.
- **Everything written into the usecase document, `environment.yaml` comments, `.gitignore` entries, the source work plan's records and commit messages is Korean** too, following the formats below. Code, code comments and identifiers follow the project's own conventions.
- Strings in backticks below that contain Korean (section titles, field names, status values, markers, option labels, record and notice formats) are literal. Search for them and write them exactly as given; never translate them.

## Input

```
$ARGUMENTS
```

- The target is the work plan specified by mention (`@경로`) or by path. Read the file at the path without the `@` directly. (Do not rely on auto-attachment.)
- If the path is a usecase plan (under `ai-work/usecases/`), the target work plan is the one in its header table's `원본 작업계획서`, and the request is to update that usecase plan: do not ask `기존 문서 갱신` / `새로 작성` in step 1 unless the case there that recommends `새로 작성` applies. The other checks of step 1 (branch, etc.) apply as is. If the header has no readable work plan path, say so and ask the user to run again with the work plan path, and stop.
- **Target chosen by Claude** (`Claude가 고른 대상`): if you called this command yourself with the Skill tool, the path in the arguments counts as specified only when the user pointed to that one document: they wrote its path, their words (title, feature) match only that document, it is the document this conversation just created or worked on, or it is the only work plan whose 작업상태 is not `완료`. Otherwise (e.g. `계획서대로 구현해줘` with two unfinished plans) treat it as nothing specified and follow the next rule, offering the candidates as options. Matching the current branch or being the latest is a reason to recommend a candidate, not to skip the question. If you cannot ask, list the candidates with their paths and stop before changing anything. (`자동 추천 모드` takes the recommendation as usual.)
- If nothing is specified, find the latest plan under `ai-work/plans/` and confirm with AskUserQuestion that it is the right target.
  - In a git repository, search the working tree and also each local·remote branch (`git for-each-ref --format='%(refname:short)' refs/heads refs/remotes`) with `git ls-tree -r --name-only <ref> -- ai-work/plans`. As in step 1 of the Procedure, count a local branch and its remote-tracking branch as one and drop `<원격>/HEAD`. Plans are committed only to the work branch, so when run from another branch (main, etc.) they are often missing from the working tree. A work branch pushed by someone else may also exist only on the remote.
  - If the chosen plan is not in the working tree, write the branch that has the plan in that option. (E.g. `<경로와 제목> — feature/xxx로 전환`) In that case, list the uncommitted changes in the question text (`git status --short`; if many, the first 5 and the count), and write that if you switch, those changes come along to that branch unless there is a conflict. (This choice doubles as the switch answer, so the notice of the separate branch question is given here.)
    - If that plan is on only one branch, treat choosing this option as the switch answer and do not ask the branch question of `When the work plan is not in the working tree` in step 1 of the Procedure. Switch by that section's switch method. (Do not ask for the same answer twice.)
    - If it is on several branches, set it as the target, then continue to `When the work plan is not in the working tree` in step 1 of the Procedure.
  - If none is found, tell the user to create a plan first with `/workflow:workflow-plan`, and stop.
- Any text besides the path is reflected as an additional request when writing the usecase.

## Absolute rules

- **No chaining** (`다음 커맨드 직접 호출 금지`): never start another `workflow:workflow-*` command with the Skill tool, even when the conversation asks for the whole flow. Only name it in the completion report (the `다음:` line); the user starts it.
- **Do not decide ambiguous matters yourself.** If information like the following is not settled in the plan/code, confirm it with AskUserQuestion.
  - When the execution environment settings file (`Execution environment setup` below) is missing or lacks values: web·api URL, how to start the server and its health URL, the common login procedure
  - Preconditions such as the account role (permissions) to use
  - Test data, and the scenario scope to include (normal/exception/permission), where the plan·code does not settle them. The scenario scope is set by the source plan's `(확인: usecase)` completion criteria and the `화면 변경` definition rows (success·failure messages, per-permission visibility). Ask only when whether to include a scenario is still open given those alone.
  - Do not ask about the resolution. If the requirements·plan·code set a value (responsive breakpoint width, etc.), use it; if an existing usecase plan of the same source plan has a value, use that; otherwise use `1920x1080`. Ask only when the plan targets a specific device, like a mobile screen, and there is no value.
  - Which side to write when the implemented screen·API source differs from the plan's `화면 변경`·`API 변경` definitions (`When the source differs from the definition` in step 2 of the Procedure)
  - Whether to continue when the plan has no items to verify on screen
  - In an environment where AskUserQuestion cannot be used (non-interactive run, etc.), do not proceed on guesses; print the list of questions and stop.
    - **Auto-recommend mode** (`자동 추천 모드`): if AskUserQuestion is unavailable and the system prompt has the line `WORKFLOW_AUTO=recommend` (`workflow-auto` runs), Read `${CLAUDE_PLUGIN_ROOT}/references/auto-mode.md` and follow it. It overrides this document's non-interactive rules; its `5. Per command` says what changes here. Without that line, nothing here changes.
- For each answer received with AskUserQuestion in this command, add one row with the question·options·choice to `2. 결정 사항` of the **source work plan**. `단계` is `usecase-plan`. Instructions·corrections the user gives directly in conversation, rather than as an answer to a question, are also recorded in the same table as `usecase-plan · 대화 지시`. (Format: the plan's `결정 · 이력 기록 규칙`) At the end of a conversation-instruction row's `비고`, write the scope `(이번 usecase-plan만)` / `(이후 계속)`. Write it even if the source plan's rule block is an older wording without the scope line. (This command does not update the whole rule block.) `일시` is when the answer was received. Do not edit or delete existing rows.
  - If the source plan's table is in an older format (3-column decisions, 2-column history, etc.), do not upgrade the format; write rows matching that table's header. Format upgrades are done by `workflow-plan-review` or `workflow-do`.
  - If the source plan has no decision table, record it in `5. 작업 이력` of the usecase plan in the single-cell format `결정: <질문> → <선택> (선택지: …)`.
  - If the user gives an account ID·password as an answer, write `(입력됨, 기록 안 함)` in the decision's `선택`. Do not write that value in any document; in the completion report, tell the user to put it into `accounts.yaml` directly.
- Never write account IDs·passwords in the usecase document or the shared settings file. The document holds only the account role (e.g. `admin`) and placeholders (`{account.id}`, `{account.password}`). This command does not read `accounts.yaml`.
  - An account means a login account that exists in that environment before the run. Single-use test data that a UC creates and uses on screen by itself (the email·password of a member registered during the test, etc.) is test data, not an account. Make up the values, write them in the test data of `1. 사전 조건`, and use them as is in the steps. (E.g. `uc-lock-01@example.com`) Do not use values that look like a real person's. Do not create account roles for such data.
- Do not repeat URLs·ports·server start commands·login procedures in the usecase document. Keep them once in the execution environment settings file; the document holds only the environment name and the web-relative path (`/login`).
- Write each usecase step concretely enough that it **can be run as is** with Playwright MCP tools. (Instead of vague wording like "확인한다" (check), state what is checked and against which value.)
- This command **only goes as far as writing the plan**. It does not launch a browser. Commits follow the source work plan's `커밋 방식` (step 7 of the Procedure); do not push.

## Execution environment setup

The test execution environment lives in the project's `ai-work/usecase-env/`. This is so URLs·accounts are not asked again every time a usecase document is made.

| File | git | Contents | Created by |
|------|-----|------|-------------|
| `environment.yaml` | commit | Per-environment web·api URL, service start commands and health URLs, common login procedure, account roles (name and description only) | This command (once at first; afterwards it adds roles·services and, after asking, fixes login·start values that do not fit) |
| `environment.local.yaml` | excluded | Values that differ only on a personal PC (port, etc.). Overrides only values written with the same keys as the shared file | The user (only when needed) |
| `accounts.yaml` | excluded | Real IDs·passwords per environment·role. **Test-only accounts only** | `workflow-usecase-do` creates the skeleton and the user fills it in |

- Merge rule: a value in `environment.local.yaml` overrides the shared value with the same key. Lists (`services`, `login.steps`, `evidence.mask`) are replaced whole, not merged per item.
- **Evidence settings** (`증적 설정`, `evidence`): set per environment. For environments where real customer·production data is visible (shared dev·staging, etc.), cover those areas with `mask` or turn capture off with `screenshot: off`. Masking blurs the elements right before the shot and restores them after. If masking fails (selector error, iframe), do not take the shot. Screen text of elements inside `mask` is not copied into run results (`→ 실제:`, failure details) either. (`usecase-runner`'s `증적 캡처` (evidence capture)) On first creation, do not ask; leave it only as a comment.
- It lives under this plugin's work folder (`ai-work/`) so it does not mix with other plugins that use personal files of the same name.

### environment.yaml format
```yaml
# workflow-usecase-plan / workflow-usecase-do 가 쓰는 테스트 실행 환경 (공용, 커밋한다)
# 비밀값은 쓰지 않는다. 계정 실제 값은 accounts.yaml(커밋 금지)에 둔다.
# 개인 PC에서만 다른 값은 environment.local.yaml(커밋 금지)에 같은 키로 덮어쓴다.
default: local

environments:
  local:
    web: http://localhost:8080        # 화면 기준 URL. usecase의 navigate 경로는 이 URL 기준이다
    api: http://localhost:8080        # API 기준 URL (network 단계 확인용)
    services:                         # usecase의 "필요 서비스" 이름과 같아야 한다
      - name: app
        health: http://localhost:8080/actuator/health   # 전용 health URL이 없으면 200을 돌려주는 화면 URL을 쓴다 (예: http://localhost:8080/login). 생략하면 web URL로 확인한다
        start: ./gradlew bootRun      # 저장소 루트 기준. Claude가 띄우면 안 되는 서비스는 start를 생략한다
    # evidence:                       # 증적 스크린샷 설정. 생략하면 screenshot: on, 가림 없음
    #   screenshot: on                # off면 실패 캡처와 screenshot 단계 모두 찍지 않는다
    #   mask:                         # 찍기 전에 흐리게 가릴 요소(CSS 선택자). 실제 고객 데이터가 보이는 곳
    #     - 'table.member-list td'
  # dev:                              # 공용 서버는 start 없이 health만 적는다
  #   web: https://dev.example.com
  #   api: https://dev.example.com
  #   services:
  #     - name: app
  #       health: https://dev.example.com/actuator/health
  #   evidence:                       # 실제 고객 데이터가 있는 서버는 가리거나 끈다
  #     screenshot: off

# 공통 로그인 절차. usecase의 login 단계가 이 절차를 그 역할의 계정으로 실행한다.
# 형식: "액션 | 대상 | 값 / 기대결과" (usecase 단계 표기와 같다)
# 로그인해야 볼 수 있는 화면이 없으면 enabled: false (로그인 화면이 없거나, 있어도 다른 화면이 로그인을 요구하지 않는 경우). 이때 steps는 생략해도 된다
# 접근 가능한 이름이 없는 입력은 'type | textbox css=input[name="email"] | {account.id}'처럼 쓴다
login:
  enabled: true
  steps:
    - 'navigate | /login | -'
    - 'type | textbox "아이디" | {account.id}'
    - 'type | textbox "비밀번호" | {account.password}'
    - 'click | button "로그인" | -'
    - 'wait | text "로그아웃" | 나타남'

# 계정 역할. 실제 값은 accounts.yaml에 같은 역할 키로 둔다.
accounts:
  admin: 관리자
  user: 일반 사용자
```

### First-time creation
Only when `environment.yaml` does not exist.
1. Find in the code (settings files, README, `application.yml`, `package.json`, etc.) the web·api URL, start command, health URL and login screen elements.
2. Put values that were not found or have several candidates into the step 3 question to confirm them. Decide the following without asking.
   - If there is no dedicated health endpoint, write in `health` a screen URL confirmed in the source that returns 200 without login (login screen, static first screen, etc.), and write `전용 health 없음` in the comment. Ask only if no such screen is found.
   - `login.enabled`: if the source has no screen that requires login to view (there is no login screen, or there is one but no session·auth check, so other screens do not require login), write `false` and put the basis (`path:line`) in the comment. Omit `steps`. The login screen itself is verified in UCs written out as `navigate`·`type`·`click`.
3. Create `environment.yaml` in the format above. Attach a `# TODO 확인 필요` comment to values that could not be confirmed.
4. Check whether the two personal files are ignored by git with `git check-ignore -q ai-work/usecase-env/accounts.yaml` (`environment.local.yaml` the same way). If not ignored (exit code 1), add whichever of the two lines below is missing to `ai-work/usecase-env/.gitignore` (an ignore file only for this command). (Create it if missing.) Do not edit the `.gitignore` at the repository root. The root `.gitignore` often has the user's uncommitted edits, and if they mix, the ignore lines cannot be committed. Put this dedicated file in the step 7 commit if it was created or had lines added this time, or if it is in a state a previous run left without committing (untracked or modified). (Step 7 staging)
   ```
   environment.local.yaml
   accounts.yaml
   ```
   - **Files already tracked by git** (`이미 git이 추적하는 파일`): for each of the two files, if `git ls-files --error-unmatch -- <파일>` succeeds, the file is already tracked. Ignore lines have no effect on tracked files, so filled-in values go straight into the next `git commit -a` etc. Add the ignore lines as above, but do not untrack it (`git rm --cached`). (If that is committed, the file of anyone who pulls it is deleted.) Write the following in the completion report.
     - `<파일>이 이미 git에 추적되고 있어 무시되지 않는다` and the untrack command `git rm --cached -- <파일>` followed by a commit. Tell teammates to back up their own file before pulling.
     - If `accounts.yaml` was tracked, tell the user to check with `git log --oneline -- <파일>` whether real account values were ever committed. If they were, change those accounts' passwords. (Even if removed from history, copies already fetched keep them.)
- If it already exists, do not ask for URLs·start method·login procedure. Only when an account role or service this usecase needs is missing from `environment.yaml`, confirm it in step 3 and add it. (Roles get only a name and description.)
- **Existing values that do not fit this usecase** (`이 usecase에 맞지 않는 기존 값`): if this usecase cannot run with the existing values, ask in step 3 whether to fix that key. Screens·start conditions that did not exist at first creation appear in later tasks. There are two such cases.
  - Login: this usecase verifies a screen that requires login to view (admin screen, etc.), but `login.enabled` is `false` or `login.steps` is missing. Ask whether to build `steps` from the source's login screen elements and change it to `enabled: true`.
  - Start: the source plan (risks, decisions) or CLAUDE.md requires a different start method for running usecases. (E.g. the admin-assignment script only affects the file DB, so the app must be started with `DB_PATH`) Ask whether to fix that service's `start` (and, if needed, the comment for a preparation command).
  - In the question text, write the current value, the new value and its basis (`path:line`), and that other usecase plans in the same repository also use this value. Options: `environment.yaml을 고친다 (Recommended)` / `고치지 않는다 (이 usecase의 해당 단계는 실행할 때 확인이 필요하다)`. If the value differs only on one PC (local port, etc.), tell the user to write it in `environment.local.yaml` and do not fix it. Record the answer as `usecase-plan`.
  - If fixing, change only that key and write the reason and basis in a comment. Delete comments that no longer hold, like the basis comment of `login.enabled: false`. Put the changed `environment.yaml` in the step 7 commit.

## Procedure

1. Read the target work plan and grasp the requirements, work items, completion criteria and impact scope (including the `API 변경`·`화면 변경` definition tables if present).
   - **Work branch check** (`작업 브랜치 확인`) — so that the command runs on the work plan's `작업 브랜치`, do this first, before looking at code or editing documents.
     - **When the work plan is not in the working tree** (`작업계획서가 작업 트리에 없을 때`) — check this before the checks below. `workflow-plan` creates and commits the plan on the work branch, so this often happens when run from another branch (main, etc.).
       - If this is not a git repository, tell the user to check the path and stop.
       - For each local·remote branch (`git for-each-ref --format='%(refname:short)' refs/heads refs/remotes`), find the branches that have a work plan at that path with `git cat-file -e <브랜치>:<경로>`. Count a local branch and its remote-tracking branch as one. Drop `<원격>/HEAD` (a ref whose short name is just the remote name, like `origin`); it is an alias for another branch. If it is on no branch, tell the user to check the path and stop.
       - For each branch found, read the copy's header-table `작업 브랜치` with `git show <브랜치>:<경로>`, and ask with AskUserQuestion which branch to switch to. In the question text, write that the work plan is not on the current branch, the branches found with each copy's `작업 브랜치`, and whether there are uncommitted changes (`git status --short`). Up to 4 options, including `중단`. (If there are more, pick in order of most recent commit.)
         - `<브랜치>로 전환`: one per branch found. Add `(Recommended)` to the one whose copy's `작업 브랜치` equals that branch. If there is no such branch and only one branch was found, add it to that branch. (E.g. when the work branch was renamed. After switching, it continues to the `If different` question below.)
         - `중단`
       - Switch with `git switch <브랜치>` if the branch is local, or `git switch --track <원격>/<브랜치>` if it is only on the remote. If it fails, follow `If switching fails` below. After switching, read the work plan in the working tree and continue with the checks below. Record the answer as `usecase-plan · 브랜치`.
     - If this is not a git repository, or `작업 브랜치` starts with `해당 없음` (including `해당 없음 (detached HEAD)`), skip.
     - If the current branch (`git branch --show-current`) equals `작업 브랜치`, proceed as is. If the output is empty (detached HEAD), treat it as different.
     - If different, ask with AskUserQuestion. In the question text, write the current branch, the work branch, and whether there are uncommitted changes (`git status --short`). Options:
       - `작업 브랜치로 전환 (Recommended)`: `git switch <작업 브랜치>` if it is local, `git switch --track <원격>/<작업 브랜치>` if it is only on the remote. If it is on neither, change this option to `현재 위치에서 작업 브랜치를 새로 만들어 전환` (`git switch -c <작업 브랜치>`) without a recommendation, and recommend `중단` instead. (This is when the work branch was renamed or deleted. This command does not change the plan's work branch to the current branch.)
       - `중단`
       - Tell the user that changing the work branch itself is done in `workflow-do` or `workflow-plan-review`. (Those two commands recommend `현재 브랜치에서 진행` in this case.)
     - If switching fails (conflict with uncommitted changes, etc.), do not stash or force the switch. Report the failure and stop.
     - If you switched, read the work plan again. (Its content may differ per branch.)
     - Record the answer in the work plan's `2. 결정 사항` as `usecase-plan · 브랜치`.
   - **Pre-run uncommitted-change check** (`실행 전 미커밋 변경 확인`) — in a git repository, right after the branch check and before this command edits any file, run the `git status --short` check of step 7 and keep the result. (It is used in the step 7 commit.)
   - Strikethrough lines (cancelled·merged items) are not verification targets. Do not use cancelled IDs in the mapping; map merged items to the remaining ID.
   - Items marked `(미결)` are not settled here. (Editing the plan body is done by `workflow-do`·`workflow-plan-review`.) Do not write undecided content (whether to display, wording, etc.) into UCs by making up targets or expected results. If that item has a part that is already settled, write only that part as a UC; otherwise make no UC. Either way, do not put that item ID in the mapping, and mention it in the completion report. (Once it is settled, run this command again to add UCs by updating the existing document. A made-up UC stops at every run, and the document can never become `완료`.)
   - Read `ai-work/usecase-env/environment.yaml`. (Do not read `environment.local.yaml`·`accounts.yaml`.) If it is missing, follow `First-time creation` under `Execution environment setup`. If it exists, decide which environment to use (the `default` value by default), and if there are several environments, confirm in step 3.
   - Look in `ai-work/usecases` for a usecase plan whose `원본 작업계획서` is this plan. If one exists, ask **first** whether to write a new one or update the existing document. (Other questions depend on this answer, so do not put them in the same batch. See `Updating an existing document` below.) Record the answer as `usecase-plan`.
     - If there are several such documents, take the one with the latest `작성일시` as the update target, and write the other document paths in the question text.
     - If that document is not tracked by git (a previous run created it and could not commit it) and has no run history, do not ask; choose updating the existing document. (Do not record an answer.) If there is then nothing to change, follow the `변경 없음` (no changes) handling of `Updating an existing document`.
     - Options: `기존 문서 갱신 (Recommended)` / `새로 작성`. If the existing document is in an older format, or it has run history (rows in `4. 실행 결과`) and existing steps must be removed or reordered, put `(Recommended)` on `새로 작성`.
     - Even if `새로 작성` is chosen, do not delete or edit the existing document. Append `이전 문서: <경로>` to the first row of the new document's `5. 작업 이력`, and mention it in the completion report.
     - Compare additional-request scenarios received as command arguments with the existing UCs. If a step already checks the same thing, write that UC·step in the question text and ask `별도 UC로 추가` / `추가하지 않음`. (Do not silently add the same verification twice.)
2. Explore the related screen sources (routes, templates/components, form fields, button labels, API endpoints) and confirm the real URL paths and screen elements (label/text/role).
   - For screens not yet implemented, write based on the plan's content and add `(가정)` to the target cell. If the work plan has a `화면 변경` table, take the path, elements (`role "이름"`), wording and navigation paths from that table as is. (Do not make up names by guessing.)
   - If the screen is implemented, use the names confirmed in the source and do not add `(가정)`.
   - Write the endpoints and expected responses of `network` steps based on the work plan's `API 변경` table.
   - **When the source differs from the definition** (`소스가 정의와 다를 때`) — if the implemented screen·API source differs from the work plan's `화면 변경`·`API 변경` tables (element names, wording, paths, response codes, etc.), do not decide yourself which side to write; ask in step 3. Writing it as the source has it would make an implementation bug the expected result, and running it would cement it as a pass.
     - In the question text, write for each difference the definition-table value and the source value (`path:line`). If there are several differences, gather them in one question. (An answer that treats each place differently is taken as direct input.) Options:
       - `정의대로 쓴다 (Recommended)`: write targets·expected results per the definition table. The screen is implemented, so do not add `(가정)`. If the implementation stays as is, that step shows up as a failure in `workflow-usecase-do`.
       - `소스대로 쓴다`: the definition table is outdated. Write the values confirmed in the source. This command does not edit the plan, so in the completion report tell the user to fix the definition table with `workflow-do` or `workflow-plan-review`.
     - Either way, leave one row `정의와 다른 곳: <단계 ID> <정의 값> ↔ <소스 값> — 정의대로(또는 소스대로) (결정 #n)` in the usecase plan's `5. 작업 이력` and write it in the completion report. (Do not edit the plan's definition table.)
     - When updating an existing document, if the usecase plan's `5. 작업 이력` already has a `정의와 다른 곳` row for the same step and the definition value and source value are unchanged since then, do not ask again; follow that answer. (Do not leave the row again.) Ask only about places whose values changed.
   - The message·state·per-permission visibility rows of the `화면 변경` table are the basis for exception·permission scenario UCs. Cover the error wording and per-permission visibility in the table with UCs, or, if not covered, write them in the completion report.
   - First gauge the scope with a few Glob/Grep calls. If there are several screens to verify (roughly 3 or more), or the screen source and API source are in different modules, split the exploration across Explore agents; otherwise explore directly. (When the scope is small, launching agents is actually slower.)
   - Run **2–3** Agent tool calls with `subagent_type: "Explore"`, split without overlap (e.g. per screen, or screen / API), **at the same time in one message**. Write the search breadth (`medium` or `very thorough`) in the prompt.
   - Put the following in each agent prompt.
     - The assigned screen and related work items (state explicitly that other screens are not to be looked at)
     - Request: report the URL path, the labels/text/role of form fields·buttons, and the API endpoints and methods called, with `path:line`
     - Mark elements not confirmed in the source as "미확인" (unconfirmed)
   - Agents cannot use AskUserQuestion, so receive ambiguous points as results and ask about them in step 3.
   - Open the relevant source directly to confirm the labels/text used as usecase step targets. Add `(가정)` to elements that could not be confirmed.
   - If the Agent tool is unavailable, explore directly.
3. Confirm ambiguous matters with AskUserQuestion. For each answer (each AskUserQuestion call), look up the current time and keep it for the decision row's `일시`. (Bash: `date '+%Y-%m-%d %H:%M:%S'` / PowerShell: `Get-Date -Format 'yyyy-MM-dd HH:mm:ss'`)
   - **Stopping on an answer** (`답을 받고 중단`): if an answer in this step ends the command without creating or editing a usecase plan (e.g. not continuing because there is nothing to verify on screen), record the decision row, then commit only the source work plan by the commit rules of step 7, with the default subject `docs(plan): <작업 제목> usecase 계획서 작성 중단 기록`. Commit only where step 7 commits without asking (`자동` on a non-default work branch); otherwise do not ask just for this row, and say in the completion report that it is left uncommitted. Do not run steps 4–6.
4. Decide the file path
   - If you decided to update the existing document, skip this step and step 5 and follow `Updating an existing document`.
   - Look up the current time and write the same value in the file path, the document's `작성일시`·`최종 갱신`, and the first row of `5. 작업 이력`.
     - Bash: `date '+%y%m%d %H%M%S %Y-%m-%d %H:%M:%S'`
     - PowerShell: `Get-Date -Format 'yyMMdd HHmmss yyyy-MM-dd HH:mm:ss'`
   - Path: `ai-work/usecases/YYMMDD/HHMISS_[summary_snake_case].md` (relative to the project root. For summary, reuse the summary of the source plan's file name first)
   - Create the directory if it does not exist.
5. Write the usecase plan with the rules and template below. At creation all steps are `[ ]`. After writing, run `Progress display check` once to confirm that the total step count (`N`) and the progress display match.
6. Update the source work plan.
   - If there is an `8. 작업 이력` table, add one row with category `usecase` recording the usecase plan creation (or update) and its path. (Not in the `변경 없음` case of `Updating an existing document`.)
   - Whether or not there is an `8. 작업 이력` table, if the source work plan's `진행 관리 규칙` has the pre-1.5.0 commit-exception line (the line starting with ``> - `자동`이어도 다음 경우에는 커밋 전에 묻는다:``), replace only that line with the line in the same place in the template (`${CLAUDE_PLUGIN_ROOT}/templates/plan-template.md`) (the line starting with ``> - `자동`은 작업 브랜치에서``), and record `규칙 블록의 커밋 예외 줄 갱신 (1.5.0 — 작업 브랜치에서는 예외도 묻지 않음)` in `8. 작업 이력` with category `계획 변경`. The step 7 commit follows the new line, so this keeps the old line left in the plan from contradicting the behavior. If there is no `8. 작업 이력` table, write it in the completion report instead of the history. Do not edit other lines of the rule block. (Updating the whole block is done by `workflow-do`·`workflow-plan-review`.)
7. Commit. Skip if this is not a git repository or the source work plan's `커밋 방식` is `해당 없음`. The default branches for this step are the branch that `git symbolic-ref --short refs/remotes/origin/HEAD` points to (drop the leading `origin/`; if there is none, the first of the local branches `main` → `master` → `develop` that exists), plus `develop` if it exists. (Same criterion as step 1 of `workflow-plan`.)
   - Whether the committable files had uncommitted changes from before this command ran is judged from the result of `git status --short -- <원본 작업계획서> ai-work/usecase-env/environment.yaml ai-work/usecase-env/.gitignore` taken right after the branch check in step 1. (The `Pre-run uncommitted-change check` of step 1. If there is an existing usecase plan of the same source, include that file too. Files this command edits are staged per file, so the user's edits in them go in as well.)
     - In this result, a usecase plan, `environment.yaml` or the dedicated ignore file that is untracked or only newly added (`??`·`A `) was created by a previous run (this command or `workflow-usecase-do`) that could not commit it. (Previous-run changes: commit hook failure, `커밋하지 않음` on the default branch, etc.) Do not treat it as a user change; include it like a file created this time. If left out, no command will commit that file again, and the committed usecase plan depends on settings that exist only in the working tree.
     - Only modifications (`M`) of tracked files are candidates for pre-run user changes. For the source work plan, if the diff has `8. 작업 이력` rows left by workflow commands, treat the changes those rows point to as previous-run changes, and treat it as a user change only if anything else remains. Decision rows whose 단계 is a workflow command (`usecase-plan …`·`review …`, etc.) are also previous-run changes, even if no history row points to them. Changes that a row recorded by a previous run (`리뷰 전 미커밋 변경 있음 — …`, etc.) lists as `사용자 변경` are user changes. (Same method as `workflow-do` Preparation step 2.) If the source work plan has both, summarize them in one line as `이전 실행분: … / 사용자 변경: …` in the completion report, and add both marks to the notice line.
   - Follow `커밋 방식` in the source work plan's header table. If it has no value or the source plan cannot be read, treat it as `확인`.
     - `자동`: commit without asking, then announce it in one line `커밋 <해시> <제목>`. Even if the files to stage had uncommitted changes from before the run, do not ask; handle them per the recommendation of the question below. If it is a user change to a tracked `environment.yaml`, leave that file out of the commit, and commit the other files (the source work plan, the existing usecase plan, `ai-work/usecase-env/.gitignore`) and previous-run changes together. The notice line has the same format in all workflow commands: append to `커밋 <해시> <제목>` whichever applies of `(제외: <파일>)`·`(실행 전 변경 포함: <파일>)` (user changes)·`(이전 실행분 포함: <파일>)`. (If it cannot commit, `커밋 안 함 — <사유>`) Write it in the completion report too. Only when the work branch is the default branch, write that reason (`작업 브랜치가 기본 브랜치(<이름>)라 커밋마다 확인합니다`) as the first line of the question text, and ask with the same question·options·record as `확인` below. If the work branch is `해당 없음 (detached HEAD)` (a plan with no set branch to commit to), ask at every commit point as for the default branch, and write `작업 브랜치가 detached HEAD로 기록돼 있어 커밋마다 확인합니다 (현재 브랜치: <이름, 없으면 detached HEAD>)` as the first line of the question text.
     - `확인`·`끝에 한꺼번에`: ask with AskUserQuestion.
   - Question: show the commit message draft; options are `커밋 (Recommended)` / `커밋하지 않음`
     - If the files to stage had uncommitted changes from before the run, write in the question text those files and that those changes will be committed too. (Because staging is per file.) If that file is a tracked `environment.yaml` and the change is a user change, put `environment.yaml은 빼고 커밋 (Recommended)` first. For previous-run changes, write in the question text that a previous run left them without committing, and include them. (The edits made this time stay in the working tree and take effect as is.)
     - Record the answer in the source work plan's `2. 결정 사항` as `usecase-plan · 커밋`, then commit. (That row goes into the same commit.) Even when committed after asking, announce it after committing with the same notice line as `자동`. (If `커밋하지 않음`, `커밋 안 함 — 사용자 선택`)
   - If `environment.yaml` was left out of the commit but roles·services were added to it this time, the committed usecase plan depends on uncommitted settings. In the completion report, write the added roles·services, and that for others to run on this branch, the user must check that file and commit it themselves.
   - Commit only the usecase plan created or edited in this run, the source work plan, `ai-work/usecase-env/environment.yaml`, and `ai-work/usecase-env/.gitignore`, with `git commit -- <경로...>`. (Without the paths, other files the user had staged go in too.) Run `git add` only for files git does not track yet (`git ls-files --error-unmatch -- <파일>` fails); name tracked files (including deleted ones) only in `git commit -- <경로...>`, which commits their working-tree content without staging them first. (So a failed commit leaves the parts the user staged beforehand as they were.) Include the dedicated ignore file if it is untracked or modified, even if it was not edited this time. (These are ignore lines a previous run left without committing. Left as is, `check-ignore` passes via the working-tree file and no command will commit it again.) (Do not use `git add -A`.) Never include `environment.local.yaml`·`accounts.yaml`.
   - Message: for the subject, follow the commit format of the project rules (CLAUDE.md, etc.) if there is one; otherwise write `docs(usecase): <작업 제목> usecase 계획서 작성` (`갱신` when updating an existing document, but `작성` in the `변경 없음` case of `Updating an existing document`). If the project format has a category slot such as type·module, use the value that project uses for documentation changes (`docs`, `[docs]`, etc.; `docs` if none is set), and for the description use the description part of the default subject above. Append the last body line `Plan: <원본 작업계획서 경로>` even when a project format exists. (Omit it only when the project rules define a body format that rules it out.)
     - If the header table's `이슈` has a key, put a `Refs: <키>` line right before the `Plan:` line at the end of the body. (Several keys: `Refs: #12, #13`. Include it even when following the project's commit format.) The issue key is used only to link commits; do not query the issue tracker (including MCP tools) unless the user asks.
   - If the commit fails (hook failure, etc.), do not bypass it with `--no-verify`; report the cause. Unstage only the files newly added with `git add` this time, with `git restore --staged -- <경로...>`; do not run it on tracked files, whose staged parts are the user's. (The working tree stays as is. If left staged, files you said would be left out could be committed in the next run.) If `자동` and the work branch is not the default branch, fix problems fixable in the documents (format flagged by a hook, etc.) and commit once more; if it fails again, do not commit.
     - If it could not commit, write in the completion report the cause and the command to commit directly after fixing the cause (`git add -- <파일...> && git commit -m "<제목>" -m "Plan: <원본 작업계획서 경로>" -- <파일...>`, with exactly the files meant to be staged this time), and recommend this command first. If those files include pre-run user changes, write that too. (Rerunning this command also commits the leftover files as previous-run changes, but leaves more update records.)
   - Do not push.

## Status marks · progress rules

| Mark | Meaning |
|------|------|
| `[ ]` | Work item (waiting / not run) |
| `[~]` | In progress |
| `[V]` | Done (verification passed) |
| `[X]` | Failed (recorded only when `workflow-usecase-do` runs) |

- **`전체진행률`** (overall progress) = number of `[V]` steps ÷ total number of steps × 100 (rounded down). Write the counts with it, like `0% (0/N)`.
- **Progress bar** = 10 cells. One `■` cell per 10% (rounded down), the rest `□`.
- **`작업상태`** (work status) is judged by counts, not by the percentage.
  - `대기`: `[V]`·`[~]`·`[X]` are all 0
  - `완료`: every step is `[V]`
  - `진행`: otherwise
- UC titles also show that UC's status and progress by the same rules. (The denominator is that UC's number of steps.)
- **Progress display check**: do not recount progress, the progress bar, `작업상태` or the status in UC titles by hand. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/plan-progress.sh" "<usecase 계획서 경로>"` with the Bash tool. Without the Bash tool, run `[Console]::OutputEncoding = [Text.Encoding]::UTF8; powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/run-bash.ps1" "${CLAUDE_PLUGIN_ROOT}/scripts/plan-progress.sh" "<usecase 계획서 경로>"` in PowerShell. (Do not call `bash` directly from PowerShell; WSL bash may be picked up. The `[Console]::OutputEncoding` prefix keeps the outer PowerShell from reading the wrapper's UTF-8 output (Korean) as cp949 and garbling it. If the path is left as an unexpanded variable, use `$env:CLAUDE_PLUGIN_ROOT`; if that is empty too, use the plugin path containing this document.) If the wrapper exits with 127 (`bash 없음`) or cannot be run (execution policy blocked, etc.; write `run-bash.ps1 실행 불가 — <오류 요지>` in the completion report), treat the script as unavailable. If the script prints only the places that differ from the written values, as `적힌 값 → 맞는 값`, leave the check marks as they are and fix those values. (`진행 표시 일치` means nothing to fix.) If the script is unavailable, count by hand per the rules above.

## Playwright MCP action notation

Write each step as `액션` (action) + `대상` (target) + `값 / 기대결과` (value / expected result). Each action maps to one Playwright MCP tool.

| Action | MCP tool | Notation example |
|------|----------|---------|
| login | (common login procedure) | Target: account role `admin`. Runs `login.steps` of `environment.yaml` with that role's account |
| navigate | browser_navigate | Target: `/login` (path relative to the environment's web URL) |
| back | browser_navigate_back | Target: `-` |
| click | browser_click | Target: button "로그인" |
| hover | browser_hover | Target: menuitem "설정" |
| type | browser_type | Target: textbox "아이디", Value: `testuser` |
| fill_form | browser_fill_form | Value: `아이디=testuser, 이름=홍길동` (enters several fields at once) |
| select | browser_select_option | Target: combobox "구분", Value: `전체` |
| press | browser_press_key | Value: `Enter` |
| wait | browser_wait_for | Target: text "저장되었습니다" 나타남/사라짐 (appears/disappears; up to 30 seconds) |
| dialog | browser_handle_dialog | Value: `accept` or `dismiss`. Place it **right after** the step that opens the dialog |
| upload | browser_file_upload | Value: the file path. Place it **right after** the click that opens the file chooser |
| assert | browser_find / browser_snapshot / browser_evaluate | Target: text "홍길동", Expected: `표시됨` or `표시되지 않음`. For the current address, Target: `URL`, Expected: `경로 /members.html` |
| network | browser_network_requests | Target: `POST /api/xxx`, Expected: `응답 200` |
| console | browser_console_messages | Expected: `error 없음` (ignoring the expected responses of `1. 사전 조건` and automatic browser requests (`/favicon.ico` 404)) |
| screenshot | browser_take_screenshot | Value: `01-06.png` (file name only) |
| run_code_unsafe | browser_run_code_unsafe | Value: `async (page) => { await page.route('**/api/memos/*', (r) => r.abort()); }`, Expected: `오류 없이 실행됨`. See the `run_code_unsafe` conditions below |

- Specify the target by **role + accessible name (label/text)** whenever possible. (E.g. button "저장", textbox "이메일")
  - For an element with no accessible name (an input with no `<label>`·`placeholder`·`aria-label`, etc.), do not make up a name; write `css=<선택자>` after the role. (E.g. `textbox css=input[name="email"]`) Use only selectors confirmed in the source, and pick one that points to that element alone, such as the `id`·`name` attribute. `fill_form` points to fields by name, so use `type` for such inputs.
  - If several elements share the same name (a button on every list row, etc.), write the scope first: `<범위> 안의 <요소>`. (E.g. `row "홍길동" 안의 button "삭제"`) Point to the scope with text found only in that row.
  - For the target of a `dialog` step, write the confirmation dialog's text. (E.g. `확인 창 "삭제할까요?"`) If the text is unknown, `-`.
- A UC that needs login has `login` as its first step. Unless the UC verifies the login screen itself, do not spell out the login steps. If `login.enabled` is `false`, do not write `login` steps.
- Write account values only as `{account.id}`, `{account.password}`. The same applies when a UC that verifies the login screen directly uses them as `type` values.
  - Placeholders can be used not only in the value cell but also in the target and expected-result cells. (E.g. `row "{account.id}" 안의 button "잠금 해제"`, `text "{account.id}"` 사라짐) At run time they are replaced with the values of that UC's account role.
  - If an account of a role other than the UC's account role is needed, write `{account.<역할>.id}`·`{account.<역할>.password}`. (E.g. log in as admin and search for the regular user `{account.user.id}`)
  - A UC that uses no account has `계정 역할` set to `없음`. If every UC is like that, the account role in `1. 사전 조건` is also `없음`. (`workflow-usecase-do` does not require `accounts.yaml`.)
  - If wording in the `화면 변경` table has parts that change on every run (time, counts, etc.), do not use `{…}`; write the format with `<…>`. (E.g. `계정이 잠겼습니다. <YYYY-MM-DD HH:MM> 이후에 다시 시도하세요.`) `{…}` is only for placeholders.
- If a full URL is needed rather than a path (entering a URL as a value, comparing a URL in an expected result, etc.), use `{web}`·`{api}`. At run time they are replaced with the environment's web·api URLs. Do not write the real host·port.
- For actions not in the table (drag, tab switching, etc.), use the Playwright MCP tool name without `browser_` as the action. (E.g. `drag`, `tabs`)
- **`run_code_unsafe`**: use it only to check situations that cannot be produced through the screen alone (request failure, server error response). Conditions:
  - Only manipulate things inside the browser: cut a request (`abort`) or replace a response (`fulfill`) with `page.route`. Do not write code that changes the server·files·database or sends requests outside.
  - Put a step in the same UC that undoes the manipulation (`page.unroute`, etc.), and append `(정리)` to the end of its `값 / 기대결과`. (See `(정리)` below.)
  - Do not use methods that actually stop or change the server.
- **`(정리)`**: append `(정리)` to the end of the `값 / 기대결과` cell of a step that undoes a step changing the browser·environment (the route of `run_code_unsafe` above, a setting change, etc.). `workflow-usecase-do` and `usecase-runner` run that UC's `(정리)` steps even when the UC stops on failure or needing confirmation. This is different from deleting test data in a cleanup UC (type `정리`); that is `(되돌리기 어려움)`.
- Write the expected result of a `network` step as one of: `응답 200` / `요청 없음` / `요청 N건, 모두 응답 401` / `요청 N건, 마지막 응답 423`. Count the requests after entering that screen (the last `navigate`). If there is a change on screen that reveals the response (wording, list refresh), put a `wait` step waiting for it before `network`. (Without one, the run waits briefly and queries once more.)
- If the same action must be done several times (e.g. 5 failed logins in a row), write that many rows and put `(n번째)` in the value cell. Do not write something like `5회 반복` in one row. (One row is one tool call.)
- Number step IDs as `UC번호-순번` (`01-01`), unique across the whole document. Status is fixed per row during a run, so rows with the same content in several UCs must still be distinguishable.
- Write screenshot file names as `단계ID.png`. The save directory is decided at run time. (See the notation rules of the template.)
- Append `(되돌리기 어려움)` to the end of the `값 / 기대결과` cell of a step with effects that are hard to undo, such as deleting data, payment or sending mail. Attach it to the step where the effect actually happens. (The `dialog accept` step if there is a confirmation dialog, otherwise that `click` step.) `workflow-usecase-do` collects these steps before running and asks once whether to run them. If the marker is missing, the run stops at that step and asks.
  - Place a marked `dialog` step **right after** the step that opens the confirmation dialog (click, etc.). If the user chooses not to run it, `workflow-usecase-do` skips from the earlier step that opens the dialog. (So that the run does not end with the dialog left open.)
- Each UC starts in a new browser (logged out, no cookies·storage·other tabs). `workflow-usecase-do` opens a new browser for each UC. So a UC that needs login has `login` as its first step regardless of other UCs, and has no steps that rely on an earlier UC's session·tabs·storage. Do not write a logout step at the end of a UC for the next UC either. (Except a UC that verifies logout itself.)
- Write UCs so they rely on other UCs as little as possible. (Create the needed data within that UC. Deleting the one-off data created is done by the cleanup UC per `Test data cleanup` below.) If a UC must continue from a state left by an earlier UC (registered data, a lock, etc.), write the prerequisite UC and the needed state on that UC's `선행:` line. (E.g. `UC-01 (테스트 회원이 잠긴 상태, 잠근 지 30분 이내)`) Only UCs that appear earlier in the document can be prerequisites. (`workflow-usecase-do` runs in the order the UCs appear in the document.) If the UC relies on no UC, write `없음`. `workflow-usecase-do` reads this line: when running only some UCs it asks whether to run the prerequisite UCs too, and if a prerequisite UC does not pass it asks whether to skip the later UC.
- **Test data cleanup** (`테스트 데이터 정리`): steps that delete one-off test data created by UCs (cleanup for re-running, not a feature to verify) do not go in verification UCs; collect them in one **cleanup UC** at the very end of the document. Its type is `정리`, its `2. 작업계획서 매핑` is `-`, and its `선행:` is the UCs that created that data and the needed state. Append `(되돌리기 어려움)` to delete steps as with any other step.
  - **Target UC marker** (`대상 UC 표시`): for each group of steps that deletes one piece of data (e.g. check present → delete click → confirmation dialog accept → check gone), write the UC that created that data, like `(UC-01 데이터)`, at the end of the `값 / 기대결과` cell of **every** step in the group. Put it before `(되돌리기 어려움)` on steps that have it. (E.g. `- (UC-02 데이터) (되돌리기 어려움)`) Write the target (the element in the `대상` cell, the value of the presence check) with the value that UC's steps actually entered, so that only data created by that UC is deleted. (So as not to delete other data on the same screen.)
  - `workflow-usecase-do` runs the cleanup UC even if some prerequisite UCs did not pass. If the target to delete is not on screen at the first step of a group (the prerequisite UC failed to create the data), it passes the whole group as `대상 없음` and moves on to the next group. An older cleanup UC without markers behaves as before. (If a prerequisite does not pass, it asks whether to skip.)
  - If placed at the end of a verification UC, when the user chooses before the run not to execute that delete, the verification UC does not pass (`[ ]` remains) and is not reflected in the original plan's items. Split into a cleanup UC, only the cleanup stays unrun.
  - If deletion itself is the feature to verify (a UC of a member-delete feature, etc.), it is a step of a verification UC, not cleanup.
  - For data that cannot be re-run without cleanup (re-registering with the same email fails, etc.), write in the test data of `1. 사전 조건` that the cleanup UC deletes it, and how to restore it if it was not deleted.

## Usecase plan template

```markdown
# [Usecase 제목]

| 항목 | 내용 |
|------|------|
| 작성일시 | YYYY-MM-DD HH:MI:SS |
| 원본 작업계획서 | `ai-work/plans/YYMMDD/HHMISS_xxx.md` |
| 작업 브랜치 | `feature/xxx` |
| 환경 | local |
| 해상도 | 1920x1080 |
| 작업상태 | 대기 |
| 전체진행률 | 0% (0/N) |
| 최종 갱신 | YYYY-MM-DD HH:MI:SS |

## 진행률

`[□□□□□□□□□□] 0%`

> **표기 규칙**
> - `[ ]` 작업항목(대기/미실행) · `[~]` 진행중 · `[V]` 작업완료(검증 통과) · `[X]` 실패
> - 전체진행률 = `[V]` 단계 수 ÷ 전체 단계 수 × 100, 소수점 버림. 진행률 바는 10%당 `■` 1칸.
> - 작업상태: 대기(`[V]`·`[~]`·`[X]` 모두 0개) / 완료(모든 단계 `[V]`) / 진행(그 외)
> - 표 칸 안의 `|`는 `\|`로 쓴다. (그대로 쓰면 표가 깨진다)
> - URL·서버 기동·로그인 절차는 `ai-work/usecase-env/environment.yaml`의 `환경` 값을 따른다. 이 문서에는 web 기준 경로와 계정 역할만 쓰고, 계정 실제 값은 쓰지 않는다.
> - 실행은 `/workflow:workflow-usecase-do @<이 파일>`로 한다. 증적은 이 파일 경로에서 `.md`를 뺀 `..._evidence/<실행 YYMMDD_HHMISS>/`에 저장된다.

## 1. 사전 조건
- 실행 환경: `ai-work/usecase-env/environment.yaml`의 `local` (URL·서버 기동·로그인 절차는 이 파일을 따른다)
- 필요 서비스: app (`environment.yaml`의 `services` 이름 중 이 usecase에 필요한 것)
- 계정 역할: admin (실제 값은 `ai-work/usecase-env/accounts.yaml`)
- 테스트 데이터: ...
- 기대한 응답: 없음 (화면이 상태 확인용으로 보내 일부러 4xx를 받는 요청. 예: `GET /api/auth/me 401 — 로그인 전 회원 목록 화면의 로그인 상태 확인`)

## 2. 작업계획서 매핑
| UC | 검증 대상 (작업계획서 항목 ID) |
|----|-------------------------------|
| UC-01 | 1.2, DoD-1 |

## 3. Usecase

### UC-01. [시나리오명] — 대기 (0%)
<!-- 아래 단계는 (예시)다. 실제 시나리오로 바꾼다 -->
- 목적: ...
- 유형: 정상 / 예외 / 권한 / 정리 (정리는 문서 끝의 테스트 데이터 정리 UC만)
- 계정 역할: admin
- 선행: 없음

| 상태 | 단계 | 액션 | 대상 | 값 / 기대결과 |
|------|------|------|------|---------------|
| [ ] | 01-01 | login | admin | 공통 로그인 절차 성공 |
| [ ] | 01-02 | navigate | `/members` | 회원 목록 화면 표시 |
| [ ] | 01-03 | click | button "등록" | - |
| [ ] | 01-04 | assert | text "회원 등록" | 표시됨 |
| [ ] | 01-05 | screenshot | - | `01-05.png` |

- 기대 결과 요약: ...

### UC-02. [시나리오명] — 대기 (0%)
...

## 4. 실행 결과
| 실행일시 | 대상 | 통과 | 실패 | 미실행 | 증적 / 비고 |
|----------|------|------|------|--------|-------------|

## 5. 작업 이력
| 일시 | 내용 |
|------|------|
| YYYY-MM-DD HH:MI:SS | usecase 계획서 생성 |
```

### Template writing guidelines
- **N**: total number of steps (the sum of the steps of all UCs)
- **`작업 브랜치`**: copy the value from the original work plan as is.
- **`2. 작업계획서 매핑`**: write it with the original plan's item IDs (`1.2`, `DoD-1`). This table is used when reflecting pass results in the original plan after a run. (`workflow-usecase-do` proposes changing a completion criterion (`DoD-n`) to `[V]` when all UCs mapped to it pass. It does not reflect work items; it only writes them in the completion report. Work items are finished by `workflow-do`.)
  - In the cell, write only IDs joined with `, `. Do not add descriptions or parentheses. For a UC with no item to point to (a scenario added by an extra request, etc.), write `-`.
  - Map an item only when, if all UCs mapped to it pass, the whole item can be said to be confirmed. If the UCs confirm only part of the item (a criterion whose rest is confirmed by tests·commands, etc.), do not map it; report it in the completion report as `일부만 확인: <ID> — <UC>`.
  - Even if a work item is already `[V]` (a screen item that `workflow-do` finished by tests·source comparison, etc.), map it if a UC checks the screen behavior that item produced. `workflow-usecase-do` does not change the status of an item that is already `[V]`, and reports a regression if that UC fails. (Without the mapping, a breakage on screen would not show which item it belongs to.)
  - Map completion criteria whose end-of-line marker is `(확인: usecase)`. Do not map criteria marked `(확인: 테스트 …)`·`(확인: 명령 …)`·`(확인: 사용자)`, even if a UC checks the same thing on screen. (`workflow-do` checks those criteria by the method written.) For an older plan without markers, map only criteria that can be fully checked on screen.
- **The `표기 규칙` block** (notation rules): include it as is; never leave it out.
- **`환경`**: write the environment name from `environment.yaml`. (The default is the `default` value.)
- **Example**: the UC-01 steps of the template and the `UC-01 | 1.2, DoD-1` mapping are examples. Replace them with the real scenarios and item IDs.
- **`선행`** (prerequisite): write it for every UC. If the UC continues from an earlier UC's state, `UC-01 (필요한 상태)`; otherwise `없음`. (The prerequisite rule of `Playwright MCP action notation`.)
- **`테스트 데이터`** (test data, in `1. 사전 조건`): write the state that must exist when the run starts, and what must be restored to run again. (E.g. `UC-02가 테스트 회원을 등록하고 정리 UC-07이 삭제한다. 삭제되지 않았으면 UC-07만 실행하거나 서버를 다시 띄운 뒤 실행한다`)
- **`기대한 응답`** (expected responses, in `1. 사전 조건`): among the requests the screen sends by itself when it opens or acts, write those designed to get 4xx·5xx in the states the UCs pass through. (E.g. the 401 of `GET /api/auth/me`, with which a pre-login screen checks the login status.) Find them in the original plan's `### API 변경`·`### 화면 변경` definitions and in the screen source (`fetch` calls and their response handling). The browser logs such responses as console errors too, so if they are not written, `workflow-usecase-do` counts normal behavior as console errors. Write them as `<METHOD> <경로> <상태 코드> — <언제 받는지>`; if there are none, `없음`. Responses already checked by a step's expected result (a `network` step, etc.) need not be written. Do not write errors received contrary to the design. (That would hide bugs.)

## Updating an existing document
Applies only when a usecase plan for the same original plan already exists and it was decided to update it. Edit only within the following bounds, so that `workflow-usecase-do` can run it as is.
- **A document with no run history** (no rows in `4. 실행 결과` and every step `[ ]`) may be edited without the limits below. UCs·steps may be deleted or renumbered. (No evidence or failure record references step IDs yet.) Record what changed in `5. 작업 이력`.
- If there is a cleanup UC (type `정리`) at the end of the document, put new UCs before it. If a new UC creates one-off test data, append its delete steps to the end of the cleanup UC (the step-adding rule below) and add that UC to the cleanup UC's `선행:`. If there is no cleanup UC and a new UC creates such data, create a new cleanup UC at the end of the document.
- A new UC takes the largest UC number in the whole document plus 1 (not the number after the UC at the end: a cleanup UC stays last with a smaller number), and its step IDs are numbered fresh with that number. Choose its position in the document to fit the run order. If it continues from a state left by an existing UC, or a later UC removes that state (a delete UC, etc.), put it between them. (`workflow-usecase-do` runs in the order the UCs appear in the document, not by number.) If there is no place for it and it must create the state anew, put it last.
- When adding steps to an existing UC, append them at the end, with sequence numbers following that UC's last step. Do not insert them in the middle.
- Fix `1. 사전 조건` (required services, account role, test data, expected responses) and the UCs' purpose·expected-result summary to fit the changed UC set. (`workflow-usecase-do` reads the required services and account role from this document.)
- Fix `2. 작업계획서 매핑` to the original plan's current IDs. (Drop cancelled IDs; map merged items to the remaining ID.)
- For a target marked `(가정)`, if it is confirmed in the source and matches the definition table, replace it with the real name and remove `(가정)`. If the source differs from the definition table, ask per `When the source differs from the definition` (`소스가 정의와 다를 때`) in step 2 of Procedure. (With `정의대로`, keep the definition value and remove only `(가정)`; with `소스대로`, replace it with the source value.)
- A UC's `선행:` line may be added or fixed. If a new UC continues from an existing UC's state, write a `선행:` line on the new UC.
- Steps that are not `[V]` may have their target·value·expected result fixed. Do not fix `[V]` steps.
- Do not delete or renumber steps. Evidence file names and `6. 실패 상세` reference step IDs.
- Leave `4. 실행 결과` and `6. 실패 상세` as they are.
- Correct the header table's `전체진행률`·`작업상태`, the progress bar, and the status/progress in UC titles with the `Progress display check`, and update `최종 갱신`.
- Leave one row describing the update in `5. 작업 이력`. (E.g. `갱신: UC-03 추가, 매핑 2건 수정, (가정) 4건 해소`) The time of `최종 갱신` and of this row is the current time looked up when the update started. (Bash: `date '+%Y-%m-%d %H:%M:%S'`)
- **No change** (`변경 없음`): if the document to update is a file git does not track (an earlier run failed to commit it) and there is nothing to change, leave no update record (the `5. 작업 이력` row, `최종 갱신`, the original plan's `usecase` row) in the usecase plan or the original work plan, and commit only the remaining files. The commit title uses `작성`, not `갱신`. (That commit is the first one that adds the usecase plan.) If a tracked document has nothing to change, finish without any record and report `변경 없음` in the completion report.
- If the existing document is in an older format (a `Base URL` row in the header table, accounts written as `${환경변수}`·`(실행 시 입력)`), leave that format as is. (`workflow-usecase-do` runs the older format too.) To switch to the new format, suggest writing a new document.
- If a change beyond these bounds is needed, such as removing existing steps, suggest writing a new document and confirm with the user.

## Completion report
- Path of the created usecase plan
- Number of UCs, total number of steps
- Environment to use, required services, account roles
- If the execution environment setup files were newly created or edited, their content (including `# TODO 확인 필요` items) and whether the dedicated ignore file (`ai-work/usecase-env/.gitignore`) was added. That each person must fill in `accounts.yaml` (and `environment.local.yaml` too if ports etc. differ), and that only test-only accounts should be used
- Whether a new document was written or an existing one was updated (if updated, what changed)
- If any elements were written as `(가정)`, their list, and that they must be fixed against the real screen after implementation
- Items not written as UCs because of `(미결)` in the original plan (including items for which only the settled part was written), and guidance to re-run this command after they are settled to add them by updating the existing document
- Work items·completion criteria that must be verified on screen but have no UC, and items not mapped because UCs confirm only part of them
- If account values were received as answers, which role key of `accounts.yaml` they go under (do not write the values)
- If one-off test data was made up, its values and which UC creates and deletes it
- If the branch was switched, that fact and the current branch (and the uncommitted changes, if they came along)
- Where the implemented API·screen differs from the `API 변경`·`화면 변경` tables of the work plan, and which side was written. If written `정의대로`, that the step will fail at run time until the implementation is fixed; if written `소스대로`, guidance to fix the definition table with `workflow-do` or `workflow-plan-review`
- If there are prerequisite relations between UCs, their list (written the same as the document's `선행:` lines; do not add relations that are not in the document or drop ones that are), and that running only some UCs will ask whether to run the prerequisite UCs too
- Messages·per-permission visibility in the `화면 변경` table that no UC covers
- Whether a commit was made (if so, the committed files; if not, the documents left uncommitted)
- How to run: with the implementation done and the server started, `/workflow:workflow-usecase-do @<usecase 경로>`
- **Last line**: end the completion report with the single line `` 다음: `<커맨드>` ``. If `[ ]`·`[~]` work items remain in the original work plan, it is `/workflow:workflow-do @<원본 계획서 경로>` (implementation comes first); otherwise `/workflow:workflow-usecase-do @<usecase 경로>`.
  - Write only one command, with the real path filled in so it can be run as is. Add no explanation after it, and write nothing after this line. (This lets Claude Code's prompt suggestion offer this line as the next prompt. Not guaranteed.)
  - If you stopped without creating a usecase plan, do not write this line.
