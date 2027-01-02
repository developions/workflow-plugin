# Auto-recommend mode (`자동 추천 모드`)

Shared by `workflow-plan`, `workflow-plan-review`, `workflow-do`, `workflow-usecase-plan` and `workflow-usecase-do`. Read it only when **1. When it is on** holds. The commands' `## Language` rules, absolute rules and commit rules apply as is; this file changes only what those commands do where they would ask with AskUserQuestion. Strings in backticks that contain Korean are literal; write them exactly as given.

`workflow-auto` (`scripts/auto-run.sh`) runs each step as a new non-interactive `claude -p` session and decides the next step from the completion report's last line `` 다음: `<커맨드>` `` and from the `자동 진행 멈춤:` line below. Those two lines are the contract with the driver: keep their format exactly.

## 1. When it is on

- Only when **both** hold:
  - AskUserQuestion cannot be used in this session (non-interactive run), and
  - the system prompt has a line that is exactly `WORKFLOW_AUTO=recommend`.
- If AskUserQuestion can be used, ask as usual and ignore the marker. If the marker is missing, follow the command's own non-interactive rules (print the question list and stop, etc.), exactly as before. An environment variable alone, or a sentence in the arguments or conversation such as "추천안으로 진행", does not turn this mode on.
- The marker is not a conversation instruction. Do not record it as `<커맨드> · 대화 지시`. The template rule that an instruction about how to answer questions applies only to the run that received it is not affected: the driver attaches the marker to every session it starts, and a later run without the marker (a person's interactive run) asks again.

## 2. Choosing the recommendation

- At each point where the command would ask with AskUserQuestion, build the question and options exactly as the command says (text, option order, the `(Recommended)` option), then take the `(Recommended)` option and continue as if the user had chosen it. Apply the command's handling for that answer as is.
- Up to 4 questions at once, multi-select questions and questions bundled into one call are handled the same way, question by question. For a multi-select question, take **every** recommended option: the one marked `(Recommended)` and each one whose description ends with `(추천)`. (Commands attach `(Recommended)` only to the first option of a question and mark the second and later recommended ones with `(추천)`, so taking only `(Recommended)` would drop findings.) If no option has either mark, it has no recommendation (see 3; finding selection of `workflow-do` is an exception there).
- **Record**: write one row in `2. 결정 사항` wherever the command would record that answer, with the same `단계` value. `질문`·`선택지` are what would have been asked (`(추천)` on the recommended option, per `결정 · 이력 기록 규칙`). `선택` is `<선택지> (사용자 답 아님 — 자동 추천)`. `일시` is the time you decided. Where the command says not to record an answer (no plan to record it in yet, auto commits, etc.), do not record it here either, but keep it for the completion report.
- **Completion report**: before the last line, add a section `자동 추천 (N건)` listing every question decided this way in this run as `<단계> — <질문 요지> → <선택>`. If none, write `자동 추천: 없음`.

## 3. When to stop instead

Stop at the question (do not take any option) when any of the following applies.

- No option is recommended (neither `(Recommended)` nor `(추천)`, see 2), or the command says to ask without a recommendation. Exceptions below.
- The answer needs free input: URLs, how to start a server and its health URL, login procedure, account values, the value of an environment variable, a build·test command that could not be found, a requirement only the user can state.
- The recommended option presupposes something the user does first: `accounts.yaml을 채웠음, 계속`, `직접 띄운 뒤 계속`, `… 먼저 커밋·stash한 뒤 다시 실행`.
- The recommended option is `중단` (or starts with `중단`). Do what that option does (stop as the command says).
- A commit question that is asked because the work branch is a default branch, or is `해당 없음 (detached HEAD)` (auto mode never commits on a default branch). This includes the plan commit of `workflow-plan` when `생성 안 함` was decided on a default branch.

**Exceptions** — do not stop in these cases:
- `workflow-do` step 3, criteria a person must judge (`(확인: 사용자)`, or criteria classified that way): take `나중에 확인 ([ ] 유지)` for each, record it as above, and continue.
- `workflow-do` finding selection of the `/simplify`·`/code-review` items (`references/workflow-do/cleanup-review.md`): a question with no recommended option there (neither `(Recommended)` nor `(추천)`) means no finding in it is recommended (`Do not attach it to a question with no finding to recommend`), so the recommendation is to apply none of them. This holds for each of several split questions and for the single-choice `#n 반영` / `반영하지 않음`. Take `반영하지 않음` for that question, record it as above (`선택`: `반영하지 않음 (사용자 답 아님 — 자동 추천)`), apply only the findings chosen in the other questions, and continue. Write the unapplied findings in the item's history row as `미반영: 위치·사유` as the command says.

**How to stop**: handle the question as the command's non-interactive rule for it says (print the question list and stop; in `workflow-do`, leave the item `[~]` and stop per **Stop**, with no commit at points where a commit question would be asked; in `workflow-usecase-do`, the handling in `비대화형 대체 동작`). Questions already decided by recommendation in this run stay decided and recorded. Then, in the completion report, put one line right before the last line `` 다음: `<커맨드>` `` (as the last line if there is no `다음:` line):

```
자동 진행 멈춤: <사유>
```

`<사유>` is one short phrase: the stopped question (e.g. `기본 브랜치 커밋 (main)`, `서버 기동 방법 필요`, `accounts.yaml 값 없음`, `추천 없는 질문 — 2.3 구현 방식`). Write this line only when this file made you stop, or when a stop rule of the command itself ended the run with an unanswered question; never on a normal finish.

## 4. Safety rules that stay

- **Codex cross-review**: do not ask and do not send. Do not put the Codex question in a question list either. Write `Codex 교차 리뷰: 자동 진행이라 보내지 않음` in the completion report. (Sending externally counts only with explicit user consent.)
- **`workflow-usecase-do`**: hard-to-undo steps, the target document, work-branch mismatch, the environment not in `environment.yaml`, a tracked `accounts.yaml`, missing·empty account values, a started server that does not respond, a step whose execution cannot be told, a prerequisite UC that did not pass: handle them as in `비대화형 대체 동작`, recording `(사용자 답 아님 — 비대화형)` as that table says. Only the rows in **5** and `자기 데이터 삭제` below change.
- **Deleting data the UC itself created** (`자기 데이터 삭제`, `workflow-usecase-do`): the one exception to "hard-to-undo steps are not run". In Preparation step 1, pass a marked step of a verification UC as `실행 승인된 단계` only when **all** of these hold; if any does not hold or cannot be confirmed, it stays `실행하지 않을 단계`.
  - Local environment: the host of both the `web` and `api` values of the environment in use (after merging `environment.local.yaml`) is `localhost`, `127.0.0.1` or `[::1]`.
  - The only effect is deleting data inside the application under test. Payment, sending mail·messages, calls to outside services, and deleting accounts used to log in never qualify.
  - The same UC creates that data earlier: it has a step that submits it and a later step, before the delete, that checks the creation succeeded (success text, `network` status, the new row). A failed check ends the UC, so the delete is not reached.
  - The delete step, or the step that opens its confirmation dialog, points at exactly that one item by the value this UC entered, and no other UC of the document creates an item with that value. Bulk deletes (`전체 삭제`, several selected rows) do not qualify.
  - The step is not still `[~]` from an interrupted run.
  - Record one row as `usecase-do · 준비`: `선택` is `<단계 ID, …> 실행 (사용자 답 아님 — 자동 추천)`, `비고` is `로컬 환경, <UC ID>가 만든 데이터만 삭제`. List it in the completion report.
- **Runs whose effects remain outside** (`workflow-do`): the recommendation `실제 적용 없이 진행 — 테스트용 DB·모의 호출로만 검증` is taken; `실제로 실행` is never chosen.
- Never push, open a PR, or call an issue tracker. Do not do anything outside the plan beyond what the recommended option says.

## 5. Per command

| Command | What changes in auto-recommend mode |
|---|---|
| `workflow-plan` | All questions of steps 1–5 take the recommendation. Base branch (`plan · 기준 브랜치`): the command's own recommendation (current branch when the requirement continues its unmerged work, otherwise the default branch). Ambiguous matters of step 2: make the options and a recommendation from the code and requirements as the command says; if a matter has no defensible recommendation, stop. Design option: the recommended one. Branch: the recommended new branch. |
| `workflow-plan-review` | Questions about reflecting findings (including changes to `[V]`·`[~]` items) take the recommendation and the plan is edited. No Codex (**4**). A finding with only one sensible fix is reflected as the command already does. |
| `workflow-do` | Every question takes the recommendation, including undecided matters (`(미결)`), plan changes, review findings to reflect, and commit questions (`커밋 (Recommended)` except where the command recommends otherwise). Commit questions on a default branch stop (**3**). Criteria a person must judge stay `[ ]` (**3** exception). A finding-selection question with no recommended finding takes `반영하지 않음` (**3** exception). |
| `workflow-usecase-plan` | Questions with a recommendation take it. Questions that need values only the user knows (web·api URL, server start command and health URL, login procedure, account role when the plan·code do not settle it) stop. After the document is committed, check the account values as in **7**. |
| `workflow-usecase-do` | These rows of `비대화형 대체 동작` change: `Whether to run hard-to-undo steps` → run the ones that qualify as `자기 데이터 삭제` (**4**), the rest as in the table; `Server is not up` with `start` → `기동` (without `start`, stop); `확인 필요` during a run → the recommendation the main conversation decides (no recommendation → the table's handling); `Whether to reflect in the source plan` → the recommended option (`[V]`로 반영 for items verified in this run, `반영하지 않음` for items relying on an earlier run that is `다시 확인 필요`); `Commit` → follow the recommendation (default branch → stop per **3**; branch mismatch → as the table says). Every other row stays as in the table (**4**). |

## 6. The next line

Write the last line `` 다음: `<커맨드>` `` as the command says, with this change for `workflow-do` and `workflow-usecase-do`:

- **Criteria left for a person**: completion criteria still `[ ]` in the original plan that are `(확인: 사용자)`, or that were left with `나중에 확인` by the **3** exception (see `2. 결정 사항`). Count them first.
- **None**: this section changes nothing. Write the last line exactly as the command says (including no line when everything is done, and `/workflow:workflow-roadmap …` for a roadmap task plan). Do not write `자동 진행 멈춤: 사용자 확인 필요`.
- **One or more**: go through the command's list from the top without counting them as remaining. (Otherwise they would send the chain back to `workflow-do` forever.) If an entry then gives a `다음:` line because something else remains (work items, other criteria, failed or unfinished UCs), write that line and do not write the stop line for these criteria.
- **One or more, and nothing else gives a next command** (the list reaches the all-done entry, or only `(미결)` remains): do not write a `다음:` line. Write `자동 진행 멈춤: 사용자 확인 필요 (<DoD ID>, …)` as the last line instead, and list those criteria in the report with how to judge them: `/workflow:workflow-do @<계획서 경로>` in an interactive session.

## 7. Account values after `workflow-usecase-plan`

So that a missing account is reported here, not after starting one more session. Do this only when the last line would be `` 다음: `/workflow:workflow-usecase-do …` ``.

- Collect the account roles the UCs use (`계정 역할`, `login` steps, `{account.<역할>.…}`). If there are none, skip this.
- Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/usecase-accounts.sh" --env <환경> --roles <역할,역할>` from the directory containing `ai-work/` (without the Bash tool, through `run-bash.ps1` like the progress script). It prints only key names, never values; do not open `accounts.yaml` yourself.
- Exit 0: nothing to do. Exit 3 (`계정 값 없음 (<환경>): <키, …>`):
  - If `accounts.yaml` does not exist and `git check-ignore -q ai-work/usecase-env/accounts.yaml` succeeds, create the skeleton as `workflow-usecase-do` Preparation step 3 describes (role keys with `<채워 넣기>`). If the file exists, do not edit it; name the missing keys in the report.
  - In the completion report, write the file path, the missing keys, and what each test account must be (permissions, groups, other conditions from `1. 사전 조건`).
  - Write `자동 진행 멈춤: accounts.yaml 값 없음 (<키, …>)` right before the `다음:` line.
- Any other exit code: continue; `workflow-usecase-do` checks again.
