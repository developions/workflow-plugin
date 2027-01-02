---
description: ai-work의 로드맵·작업계획서·usecase 계획서 진행 현황(브랜치, 진행률, 진행중·미결 항목, 다음 커맨드)을 한눈에 보여 준다 (읽기 전용). 사용자가 workflow 작업(로드맵·계획서·usecase)의 진행 상황, 남은 항목, 다음에 실행할 커맨드를 물으면 Claude도 이 커맨드를 부른다. 파일·브랜치·git 상태를 바꾸지 않는다.
argument-hint: "[@ai-work/plans/YYMMDD/HHMISS_xxx.md | all]"
---

# workflow-status

Shows the **progress** of roadmaps, work plans (작업계획서) and usecase plans, and tells the next command to run for each plan.

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: tables, notices, the report, and any question. Translate results of called skills·agents that come back in English or another style.
- Strings in backticks below that contain Korean (status values, column names, section titles, markers, notice texts) are literal. Search for them and print them exactly as written; never translate them.

## Input

```
$ARGUMENTS
```

- Empty: show roadmaps·plans that are not finished (작업상태 is not `완료`), and, whatever their 작업상태, the plans whose work branch is the current branch. (A current-branch plan goes in the table even if `완료`. Its next cell still comes from the table of step 3: `없음 (완료)` only when no earlier row applies, so a `회귀` plan or one with `(미결)` gets that row's command.) Also show plans whose 작업상태 is `완료` but are `회귀` (step 2 below), and roadmaps that have such a task.
- `all`: show everything, including finished roadmaps·plans.
- `@path` or a path: show that one plan or usecase plan in detail (see `Detail view` below). Read the file at the path without the `@` directly.
  - If it is a roadmap README (`ai-work/roadmaps/*/README.md`), show all task rows of that roadmap (number, task, prerequisites, status, plan and its progress), the remaining `(미결)`, the last 3 rows of `5. 작업 이력`, and the next command.

## Absolute rules

- **Read-only.** Do not create or edit files. Do not switch branches and do not run commands that change git state (commit, stash, etc.). If a plan's progress display is wrong, report it; do not fix it.
- Plans of other branches are not in the working tree (`workflow-plan` creates and commits a plan on the work branch). Do not switch branches; read them with `git grep` and `git show <branch>:<path>`.
- Do not read whole plans. Extract only the lines you need with the commands below. (`Detail view` is the exception.)
- Do not ask the user anything, and therefore record no decisions.

## Procedure

### 1. Find plans
- Not a git repository: look only at the working tree: `ai-work/plans/**/*.md`, `ai-work/usecases/**/*.md` (excluding anything under `*_evidence/`) and the roadmaps `ai-work/roadmaps/*/README.md`. Run the same commands as below as `git grep --no-index …` without branch names (it works outside a repository); if git itself is missing, use the Grep tool with the same patterns. Omit what needs git: branch comparison, `반영 필요`, the unmerged-init notice, `git switch` guidance. Write `-` in the work-branch cell if the plan has none.
- A git repository: get the current branch (`git branch --show-current`) and the branch list (`git for-each-ref --format='%(refname:short)' refs/heads refs/remotes`). Keep a remote-tracking branch only if no local branch has the same name, or if it is ahead of the same-named local branch (`git rev-list --count <local>..<remote>/<local>` is greater than 0 — a plan pushed by someone else may exist only on the remote). Otherwise count a local branch and its remote-tracking branch as one and read the local one. Drop `<remote>/HEAD` (a ref whose short name is just the remote name, like `origin`); it is an alias for another branch. This is the same search scope (local·remote branches) the other commands use to find plans.
- Extract only the needed header-table lines from all of those branches in one go. Output is `<branch>:<path>:<line>:<content>`.
  ```bash
  git -c core.quotepath=false grep -n --no-color -e '^# ' -e '^| 작업 브랜치 |' -e '^| 작업상태 |' -e '^| 전체진행률 |' -e '^| 최종 갱신 |' -e '^| 원본 작업계획서 |' -e '^| [0-9-]* [0-9:]* | 계획 |' -e '^| [0-9-]* [0-9:]* | 리뷰 |' -e '^### Phase [0-9]*\. 코드 정리 및 리뷰' <branches...> -- 'ai-work/plans/**.md' 'ai-work/usecases/**.md'
  ```
  - Uncommitted changes exist only in the working tree. Re-read the current branch's plans from the working tree by running the same command without branch names and with `--untracked`. (Without `--untracked` you miss new plans that are not committed yet.)
  - For the title use only the `# ` line at line 1. (Body `# ` lines also match.)
- If a plan with the same path exists on several branches (a plan inherited from before a branch split), use the copy on the branch equal to the plan's `작업 브랜치` value. If there is no such branch, use the copy with the most recent commit and mark it `(사본)`.
- If a local branch and a remote-tracking branch ahead of it have a plan with the same path, merge them into one: read the local copy and append `(원격이 앞섬)` to the work-branch cell. (The remote copy may have newer progress.)
- A plan found only on a remote-tracking branch gets `(원격)` in the work-branch cell. Remote-tracking branches reflect the last `git fetch`, and this command does not fetch (read-only). If there are remote plans, add one line under the table: `원격 브랜치는 마지막 fetch 기준`.
- **Roadmaps** (`ai-work/roadmaps/*/README.md`, created by `/workflow:workflow-roadmap`) are found the same way. Use the same `-e` patterns as the command above plus `-e '^## '` and `-e '^| [0-9]'`, but run it separately with only the pathspec `'ai-work/roadmaps/*/README.md'`. (Mixed into the same command, `^| [0-9]` would also pull decision·definition table rows from plans.)
  - Task rows are the table rows in the `## 2. 업무 목록` section (from that heading up to the next `## ` heading). Do not use rows like `| 1 |` from other sections (decision rows).
  - Task row cells: `# | 업무 | 파일 | 선행 | 상태 | 계획서`
  - If the same roadmap exists on several branches, use the copy on the branch equal to the README's `작업 브랜치`. (Same rule as plans.)
- **Unmerged-init notice**: in a git repository, if the `workflow-init` record file `.claude/workflow-init.yaml` is not on the current branch (not in the working tree, and `git cat-file -e HEAD:.claude/workflow-init.yaml` fails) but exists on another local branch (`git cat-file -e <branch>:.claude/workflow-init.yaml`, only branches in `refs/heads`), add one line under the output tables: `workflow-init 결과가 <브랜치>에만 있습니다 — 기본 브랜치에 합친 뒤 plan을 시작하세요.` (If several branches qualify, list up to 3 in order of most recent commit.) The notice also appears when an init branch was abandoned on purpose, so do not use it to decide the next command.

### 2. Collect the state of each plan
- **Where to search**: the `git grep` commands of this step (in-progress items, undecided, failures, regression, usecase link) read the same copy that step 1 chose. For a plan·usecase read from the working tree, run them without a branch name and with `--untracked` (`--no-index` outside a git repository), put before the `-e` options; for one read from another branch, add the branch name. (Without `--untracked`, an uncommitted new plan or usecase silently shows 0 in progress and 0 failures.)
- **Progress display**: for files in the working tree, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/plan-progress.sh" "<path>"` with the Bash tool and use the real counts and progress. Without the Bash tool, run `[Console]::OutputEncoding = [Text.Encoding]::UTF8; powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/run-bash.ps1" "${CLAUDE_PLUGIN_ROOT}/scripts/plan-progress.sh" "<path>"` in PowerShell. (Do not call `bash` directly from PowerShell; WSL bash may be picked up. The `[Console]::OutputEncoding` prefix keeps the outer PowerShell from reading the wrapper's UTF-8 output (Korean) as cp949 and garbling it. If the path is left as an unexpanded variable, use `$env:CLAUDE_PLUGIN_ROOT`; if that is empty too, use the plugin path containing this document.) If the wrapper exits with 127 (`bash 없음`) or cannot be run (execution policy blocked, etc.; write `run-bash.ps1 실행 불가 — <오류 요지>` in the output), treat the script as unavailable. If the script reports a mismatch, only mark `진행 표시 불일치`; do not fix it. For plans of other branches, use the values written in the header table and append `(적힌 값)`. If the script is unavailable, use the written values.
- **In-progress items**: `[~]` lines (`git grep -n -e '^\s*- \[~\]'`; for usecases `-e '^| \[~\] |'`)
- **Undecided (미결)**: the number of undecided matters. Count with the same expressions·sections as `찾는 대상` in step 3 of `workflow-do` preparation. (If you change one, change the other.) `workflow-do` asks about them when it starts. Extract candidate lines in one go: `git grep -n -E '(' -e '미결|미정|TBD|확인 필요|결정 필요|추후 결정|보류' -e '^## ' -e '^### ' -e '^- 선택:' -e '^\| [0-9]' ')' --and --not -e '^[[:space:]]*>' --and --not -e '~~'`. (`--and` binds tighter than the implicit `--or` between `-e`, so wrap them in parentheses. The parentheses are quoted so they pass to git unchanged in both bash and PowerShell; `\(` errors in PowerShell.) Do not count quote blocks (the explanation text of the top rule block, the original text of `1. 요구사항`) or strikethrough lines. (The rule block explains `(미결)`, so counting it would give every plan 1 undecided.) Section ranges come from the line numbers of `## `·`### ` heading lines (from that heading to the next heading of the same level). Per section, count:
  - `(미결)`·`(미결: 결정 #n)`: everywhere not excluded by the section rules below (including ones attached to the reflection marker of item lines in `### 요구사항 문서`). Ones written inside backticks (`` `(미결)` ``) mention the word rather than mark something, so do not count them. Same for the other expressions.
  - `미정`·`TBD`·`확인 필요`·`결정 필요`·`추후 결정`: only lines inside `## 3. 작업 범위`·`## 4. 영향 범위`·`## 5. 작업 항목`·`## 6. 완료 기준`·`## 7. 리스크 및 고려사항`. (Do not count the same words in other sections, such as the explanation text of `## 1. 요구사항`.)
  - Decision rows of `## 2. 결정 사항`: see the decision-row rule below. In `### 설계안 비교`, count a `- 선택:` line if the chosen option is empty or `미정`.
  - `## 9. 리뷰 결과`: count a finding row if its `조치` (last cell) starts with `미결`·`보류`·`추후 결정`. However, do not count it if the row in `2. 결정 사항` whose `비고` contains `리뷰 N차 #n` (that round·number) is settled (that row's `선택` is a settled value, or a later row settled it per the decision-row rule below). Do not count wording outside the action cell.
  - Do not count lines of `## 8. 작업 이력`. (A history line quoting `(미결)` is not undecided.)
  - Count the same matter once. Group `(미결: 결정 #n)` with decision row `#n` by number; each unnumbered `(미결)` is one per line. (One decision attached to a definition, work items and risks is still `미결 1`.)
  - Table rows inside the `## 2. 결정 사항` section are decision rows, judged separately. Count one only if its `선택` cell (6th cell) is empty, has `(미결)`, or is `미정`·`보류`·`추후 결정`·`TBD`. (Do not count words quoted in the `질문`·`비고` cells. An empty `선택` cell does not match the undecided expressions, so the `-e '^\| [0-9]'` in the command above pulls the decision section's rows too.) Decision rows are not edited but settled by new rows, so if the same section has a `#n 확정`·`#n 변경`·`#n 정정` row pointing at that row's number `n`, do not count it. But if the `선택` of the last row pointing at it is still undecided, count it. A row with `#n 보류` in `비고` (the same matter deferred again) is grouped with row `#n` as one; do not count it separately, and if `#n` is settled, do not count it either. (Same as the undecided judgment in step 3 of `workflow-do` preparation.)
  - Without this, settled decisions stay undecided forever and the next command below wrongly becomes `workflow-do`.
- **Failures**: the number of `[X]` steps in a usecase plan (`git grep -c -e '^| \[X\] |'`)
- **Regression (회귀)**: a work plan whose 작업상태 is `완료` is `회귀` if a linked usecase (see `usecase link` below) has `[X]` steps. A usecase re-run after completion has failed. (`workflow-usecase-do` does not revert items already `[V]`; it only leaves `회귀: <항목 ID>` in the history.) Write `완료 · 회귀` in the status cell. When the same UC passes again, the `[X]` goes away and the regression clears by itself.
  - For each UC of an `[X]` step (step ID `02-03` → `UC-02`), if the `비고` of that UC's last run (the last row in `4. 실행 결과` whose `대상` is `전체` or includes that UC; `git grep -n -e '^| [0-9-]* [0-9:]* |' -- <usecase>`; read each usecase file once and pick per UC) contains `브랜치 불일치`, do not count that UC's `[X]`. (It is a result obtained with code other than the work branch; `workflow-usecase-do` does not apply it either.)
- **Last history**: the last row of the work plan's `8. 작업 이력` table. Read only in the detail view.
- **usecase link**: pair usecase plans with work plans by the usecase plan's `원본 작업계획서` value. But exclude a document pointed to by `이전 문서: <경로>` in another usecase document's `5. 작업 이력` (a document replaced via `새로 작성` in `workflow-usecase-plan`). Ignore it for both regression and the next-command decision below. (`git grep -h -o -E -e '이전 문서: [^ |)]+' <branch> -- 'ai-work/usecases/**.md'`)

### 3. Decide the next command
Use the first row that applies, from the top.

| State | Next command |
|-------|--------------|
| The work plan has a `[~]` item (interrupted work) | `/workflow:workflow-do @<계획서>` (continue) |
| There is `(미결)` or `[ ]` work items remain | `/workflow:workflow-do @<계획서>` |
| All work items are `[V]` but `(확인: usecase)` completion criteria remain, and there is no linked usecase or the linked usecase's `2. 작업계획서 매핑` lacks that criterion | `/workflow:workflow-usecase-plan @<계획서>` (create one if none, otherwise update the existing document) |
| The linked usecase has `[X]`·`[ ]`·`[~]` steps | `/workflow:workflow-usecase-do @<usecase>` (with the remaining UC IDs when `남은 UC만` below applies; if there are failures, first, depending on the cause, `/workflow:workflow-do @<계획서> <수정 지시>` (code side) or `/workflow:workflow-usecase-plan @<계획서>` (usecase document side)) |
| All steps of the linked usecase are `[V]`, but a mapped completion criterion that is currently `(확인: usecase)` in the source plan (including older criteria without a verification-method marker) is not `[V]` (the reflection question could not be asked) | `/workflow:workflow-usecase-do @<usecase>` (re-running interactively asks about reflecting it) |
| All work items are `[V]` but other completion criteria (`테스트`·`명령`·`사용자`, including mapped ones whose verification method changed from `usecase`) remain | `/workflow:workflow-do @<계획서>` (check completion criteria) |
| All items are `[V]` and no row above applies (not `회귀`) | 없음 (완료) |

- **Only the remaining UCs** (`남은 UC만`): for the `linked usecase` row, append the IDs of the UCs with `[ ]`·`[~]` steps (`… @<usecase> UC-07,UC-09`) only when all of these hold; otherwise write the path alone (everything is run again).
  - The usecase has no `[X]` step, and at least one UC is all `[V]`.
  - For every UC that is all `[V]`, its last run (the last row in `4. 실행 결과` whose `대상` is `전체` or includes that UC) has `실행 기준: <커밋>, 미커밋 없음, …`, and `git diff --quiet <커밋> -- . ':(exclude)ai-work' ':(exclude).gitignore'` succeeds in the directory containing `ai-work/` (the code has not changed since; this also covers uncommitted edits of tracked files).
  - The plan is on the current branch. (Plans read from other branches: path alone.)
- A `회귀` plan falls on the `linked usecase has [X]` row above. Use that row's next cell as is, prefixed only with `회귀 — `.

- If the plan's work branch differs from the current branch, say to run the next command after `git switch <작업 브랜치>`. (The commands also ask about switching branches when they start.) For a plan found only on a remote, if there is no same-named local branch, say to run it after `git switch --track <원격>/<작업 브랜치>`. If a same-named local branch exists (found because the remote is ahead), `--track` fails, so say to run it after `git switch <작업 브랜치>` and merging the remote with `git merge --ff-only <원격>/<작업 브랜치>`. If there are also local-only commits (`git rev-list --count <원격>/<작업 브랜치>..<작업 브랜치>` is greater than 0), a fast-forward is impossible, so write `로컬과 원격이 갈라짐 (로컬 <n>커밋, 원격 <m>커밋) — 합치는 방법을 정한 뒤 실행`. If the current branch is that work branch, omit `git switch` and give only the merge command.
- If the 작업상태 is `대기` and the plan is one where review is recommended, also recommend `/workflow:workflow-plan-review`: prefix the next cell's command with `` `/workflow:workflow-plan-review @<계획서>` 권장 → ``. (Only the commands are in code. E.g. `` `/workflow:workflow-plan-review @ai-work/plans/261129/170212_x.md` 권장 → `/workflow:workflow-do @ai-work/plans/261129/170212_x.md` ``) (If a review history row (`리뷰` row) already exists, do not recommend it.)
  - Review recommendation is decided by the `리뷰 권장:` marker in the first row of `8. 작업 이력`. `workflow-plan` judges it when creating the plan, using the review-recommendation conditions of its report (3+ Phases, 10+ work items, DB·API·화면 changes all present, requirements reduced due to a premise mismatch) and records it. If it is `없음`, do not recommend. (A premise mismatch cannot be re-judged from the plan alone, so read the marker.)
  - For plans without the marker (made before 1.8.0), check from the counts in the first row whether there are 3+ Phases or 10+ work items. If there is a `### Phase N. 코드 정리 및 리뷰` heading, subtract 1 Phase and 2 work items (the template items of that Phase) from the first row's counts. (Same criteria as `workflow-plan`'s review recommendation.)
  - The first row, `리뷰` rows and the code-cleanup Phase heading are pulled together by the `git grep` in step 1 (`계획`·`리뷰`·`### Phase` patterns). (Plans of other branches are read only via this command. The first cell is narrowed to a timestamp shape so `계획`·`리뷰` cells of other tables are not caught.) If there are several `계획` rows, use only the first.

### 4. Collect the state of each roadmap
- **Task status**: use the task row's `상태`. If the plan in the `계획서` cell was read in step 2, compare with its 작업상태: if the plan is `완료` while the task is `진행`, or vice versa, only mark `상태 불일치`. Plan `대기`·`진행` matches task `진행`. (`/workflow:workflow-roadmap @<README>` fixes it.) If the task is `완료` but its plan is `회귀` (step 2), show `완료 · 회귀`. The task row's status stays as is, so prerequisite judgments for later tasks do not change; therefore add one line under the table: `업무 <번호> 회귀 — 이 업무를 선행으로 둔 업무(<번호>, …)도 영향을 받을 수 있다`.
- **Needs reflection (반영 필요)**: for a roadmap in the working tree, for `진행`·`완료` tasks, read `커밋 <해시>` under the `### 요구사항 문서` heading of the task's plan, and mark `반영 필요` when `git log --oneline <해시>..HEAD -- <업무 파일>` is not empty. If the plan has no commit marker, or the task file has uncommitted changes (`git status --short -- <업무 파일>` is not empty), it cannot be judged: mark `반영 확인 못 함` and add one line under the table, `업무 <번호> 반영 확인 못 함 — <커밋 표시 없음 | 업무 파일에 미커밋 변경>`. It does not change the next command. (Same judgment as the status mode of `workflow-roadmap`. Do not judge for roadmaps on other branches.) The next step for this task is the reflection command given by `/workflow:workflow-roadmap @<README>`.
- **Progress**: use the README header table's `전체진행률`. If it differs from the value counted from task rows (`완료` count ÷ count excluding `취소`), use the counted value and mark `진행 표시 불일치`.
- **Next**: the first that applies, from the top.
  - A `반영 필요` task exists: `업무 <번호> 반영 필요 — /workflow:workflow-roadmap @<README>` (the status mode builds the reflection command)
  - A `완료 · 회귀` task exists: for the first such task in row order, `업무 <번호> 회귀 — 아래 계획서 표`. (Placed first so new tasks are not stacked on a broken finished task.)
  - A `진행` task whose `선행` are all `완료` (including `선행` = `-`) exists: for the first in row order, `업무 <번호> — 아래 계획서 표`. (That plan's next command is in the plan table. If several tasks are `진행`, pick one whose prerequisites are done first. Same order as `workflow-roadmap` status mode.)
  - A `대기` task whose `선행` are all `완료` exists: for the first in row order, `/workflow:workflow-plan @<업무 파일 경로>` (task file path = README directory + `파일` cell)
  - `진행`·`대기` tasks remain but none has finished prerequisites: `선행 <번호> 대기 중`
  - All `완료`·`취소`: 없음 (완료). If every task is `취소`, write the progress as `0% (0/0)` and the next cell as `없음 (모든 업무 취소)`.
- If the roadmap's `작업 브랜치` differs from the current branch, say to run the next command after `git switch <작업 브랜치>`. For a roadmap found only on a remote, or whose remote branch is ahead, use the same marks (`(원격)`, `(원격이 앞섬)`) and the same `git switch --track …`·`git merge --ff-only …` guidance as for plans in step 3. (`git switch <작업 브랜치>` alone fails or shows old content.)
- In the plan table, a roadmap task's plan (the plan in a task row's `계획서` cell) gets `· 로드맵 <번호>` after the title in the plan cell.

## Output format

```markdown
현재 브랜치: `feature/order-service-v1`

| 로드맵 | 작업 브랜치 | 상태 | 진행률 | 업무 (완료/진행/대기) | 다음 |
|--------|-------------|------|--------|------------------------|------|
| `261123_order_service_v1` 주문 관리 서비스 1차 | `feature/order-service-v1` (현재) | 진행 | 20% (1/5) | 1 / 1 / 3 | 업무 02 — 아래 계획서 표 |

| 계획서 | 작업 브랜치 | 상태 | 진행률 | 진행중 | 미결 | usecase | 다음 |
|--------|-------------|------|--------|--------|------|---------|------|
| `261121/153000_add_login_page` 로그인 페이지 | `feature/add-login` (현재) | 진행 | 40% (4/10) | 2.1 | 1 | 실패 1 / 미실행 2 | `/workflow:workflow-do @ai-work/plans/261121/153000_add_login_page.md` |
| `261120/100000_fix_export` 엑셀 다운로드 오류 | `fix/export` | 대기 | 0% (0/6) (적힌 값) | - | 0 | 없음 | `git switch fix/export` 후 `/workflow:workflow-do @...` |
```

- Without roadmaps, omit the roadmap table. The roadmap cell holds the directory name without `ai-work/roadmaps/` and the title.
- The plan cell holds the path without `ai-work/plans/` (no extension) and the title. The next cell holds the full path.
- Anything to report — progress-display mismatch, `(사본)`, `(원격이 앞섬)`, `회귀`, the unmerged-init notice (step 1) — goes one line each under the table. Write the unmerged-init notice even when there is no plan to show. Write regression as `회귀: <계획서> — 완료 뒤 usecase 실패 <N>단계 (<usecase 경로>)`.
- If there is no plan to show, write only `진행 중인 작업계획서 없음` and a pointer that work starts with `/workflow:workflow-plan <요구사항>`. (If a roadmap is in progress, still show the roadmap table and its next command.) Add one line that big work can be split into tasks with `/workflow:workflow-roadmap <요구사항>`.
- If the default view left out finished plans, write `완료 N건은 /workflow:workflow-status all로 볼 수 있다` under the table.
- **Last line**: end the output with the single line `` 다음: `<커맨드>` ``. If there is a roadmap whose work branch is the current branch, use that roadmap row's next. (So it matches the `workflow-roadmap` status mode.) For `업무 <번호> — 아래 계획서 표`·`업무 <번호> 회귀 — 아래 계획서 표`, use that task plan's next command; for `업무 <번호> 반영 필요 — <커맨드>`, use that command. Without a roadmap, use the next command of one plan whose work branch is the current branch and whose next cell is not `없음`. If several, pick `완료 · 회귀` first, then 작업상태 `진행` before `대기`, then the later path (the most recent plan). Drop `회귀 — `. If `plan-review 권장 →` is attached, write only `/workflow:workflow-plan-review @<계획서>`. (Leave the table's next cell as is.)
  - Write only one command, with real paths, so it can be run as is. Add no explanation after it and write nothing after this line. (So Claude Code's prompt suggestion proposes this line as the next prompt. Not guaranteed.)
  - If nothing applies to the current branch (`git switch` is needed first), the next command is `없음`, or it has a placeholder the user must fill like `<요구사항>`, do not write this line. Same for the detail view.

## Detail view

Only when a path is given. If the plan is not in the working tree, find it on other branches as in step 1 and read it with `git show <branch>:<path>`. If still not found, report the branches that have it via `git log --all --format=%h -1 -- <path>` and `git branch -a --contains <commit>`.

- The plan's row of the table above
- Status/progress per Phase (Phase heading lines)
- `[~]` items and `[ ]` items (item ID and content; if many, only the first 3 per Phase)
- Where undecided items were counted (section and content; same expressions·sections as `미결` above, excluding quote blocks and strikethrough lines)
- Remaining completion criteria
- The last 3 rows of `8. 작업 이력`
- For each linked usecase plan: path, progress, `[X]` step IDs, the last row of `4. 실행 결과`
- Next command

If the path is a **usecase plan** (`ai-work/usecases/…`), show this instead. (Find it on other branches the same way.)

- Path, title, `원본 작업계획서` (path and 작업상태; `읽지 못함` if it cannot be read), work branch, 작업상태, progress
- One row per UC: `| UC | 제목 | 통과 | 실패 | 미실행 | 마지막 실행 |` (step counts by mark; `[~]` counts as 미실행 with `(중단됨)`; the time of the last `4. 실행 결과` row that covers that UC, `-` if none)
- `[X]` steps: step ID, expected result, and the reason in `6. 실패 상세` in one line each
- Completion criteria in `2. 작업계획서 매핑` and whether each is `[V]` in the original plan
- The last 3 rows of `4. 실행 결과`
- If another usecase document names this one in `이전 문서: <경로>`, one line `대체된 문서 — <새 문서 경로>`; then use the new document for the next command
- Next command: the row of step 3 for the original plan. If the original plan cannot be read, `/workflow:workflow-usecase-do @<usecase>` when `[X]`·`[ ]`·`[~]` steps remain, otherwise `없음`
