---
description: 요구사항부터 plan → plan-review → do → usecase-plan → usecase-do를 질문마다 추천안으로 정해 끝까지 자동으로 진행한다. 단계마다 새 claude -p 세션으로 실행하며, 시작 전에 한 번 확인한다.
argument-hint: "[--budget <USD>] [--max-steps <N>] [--fix-rounds <N>] [--model <모델>] <요구사항 설명> | @<요구사항 문서> | @ai-work/roadmaps/<로드맵>/<업무 파일> | @ai-work/plans/<계획서>(이어 가기)"
disable-model-invocation: true
---

# workflow-auto

Runs the whole workflow — `workflow-plan` → (`workflow-plan-review`) → `workflow-do` → `workflow-usecase-plan` → `workflow-usecase-do` — without asking the user, deciding every question by its recommended option (`자동 추천 모드`, `${CLAUDE_PLUGIN_ROOT}/references/auto-mode.md`). Each step runs in a new `claude -p` session (the same effect as `/clear` between steps), started by the driver `${CLAUDE_PLUGIN_ROOT}/scripts/auto-run.sh` in the background of this session. The driver follows each step's last line `` 다음: `<커맨드>` `` and stops on the conditions in its header comment.

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: the confirmation question and its options, notices, and the completion report.
- Strings in backticks below that contain Korean (option labels, summary lines, markers) are literal. Search for them and print them exactly as written; never translate them.

## Input

```
$ARGUMENTS
```

- **Options**: leading `--budget <USD>` (default 100), `--max-steps <N>` (default 12), `--fix-rounds <N>` (default 2), `--model <모델>` (default: the model the first step starts with, kept for every later step) are passed to the driver as is. Everything after them is the input below. A value of the first three that is not a number: report it and end.
- **Decide the first prompt** from the input:
  - Empty: ask the user to give the requirement as a sentence or `@<요구사항 문서>`, and end.
  - `@ai-work/plans/<…>.md` (a work plan; resume): the file must exist and be in `workflow-plan` format (`5. 작업 항목` and `6. 완료 기준` headings). If its 작업상태 is already `완료` and nothing is left (no `[X]`·`[~]`·`[ ]` step in a usecase plan whose `원본 작업계획서` is this plan, and no `(미결` in the plan body outside `>` quote lines and tables of records), say so and end. (A `완료` plan with a failed or unrun usecase is not finished; `workflow-status` gives its next command.) The first prompt is `/workflow:workflow-status @<계획서>`. Text after the plan path is not passed on: say that an additional instruction must be given with `/workflow:workflow-do @<계획서> <지시>` in an interactive session, and end.
  - `@ai-work/usecases/<…>.md`: say to give the source plan (`@ai-work/plans/…`) instead, and end.
  - `@ai-work/roadmaps/<로드맵>/README.md`: one task at a time only. Say to pick a task file (`@ai-work/roadmaps/<로드맵>/NN_*.md`, the next one shown by `/workflow:workflow-roadmap @<README>`), and end.
  - `@ai-work/roadmaps/<로드맵>/NN_*.md` (a roadmap task file) or any other `@<경로>` (a requirements document): the file must exist. The first prompt is `/workflow:workflow-plan <입력 그대로>`.
  - Anything else (a requirement sentence): the first prompt is `/workflow:workflow-plan <입력 그대로>`.

## Absolute rules

- This command only starts the driver and reports its result. Do not run the workflow steps in this session, and do not edit the plan or code yourself.
- Ask **once** before starting (below). Do not record that answer in any plan. (There may be no plan yet; the plan records the decisions of each step itself.)
- If AskUserQuestion is unavailable (non-interactive run), do not start: the driver runs in the background of an interactive session. Say that `bash "${CLAUDE_PLUGIN_ROOT}/scripts/auto-run.sh" [옵션] "<첫 프롬프트>"` can be run directly from a terminal instead, and end.
- Never push, open a PR, or send anything outside. The steps follow the same rule.

## Procedure

### 1. Preconditions
Check these in one turn; if any fails, report it and end.
- Git repository: `git rev-parse --show-toplevel`.
- The `claude` command: Bash `command -v claude` (PowerShell `Get-Command claude -ErrorAction SilentlyContinue`).
- Git Bash: with the Bash tool, nothing more. Without it, run `[Console]::OutputEncoding = [Text.Encoding]::UTF8; powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/run-bash.ps1" --find`; exit 127 means no Git Bash. (If the path is an unexpanded variable, use `$env:CLAUDE_PLUGIN_ROOT`, or the plugin path containing this document.)
- Test accounts: run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/usecase-accounts.sh"` from the directory containing `ai-work/` (without the Bash tool, through `run-bash.ps1` as in step 3). It prints key names only; never open `accounts.yaml`. This check does not end the command: keep the first line for the question in step 2. Exit 0: nothing to say. 3: values are missing. 4: no environment file yet, so the needed accounts are not known. Any other code: ignore it.
- Look up the start commit with `git rev-parse --short HEAD` and keep it for the report.

### 2. Confirm once
Ask with AskUserQuestion. In the question text, write:
- the first prompt and the steps it will go through (`plan → (plan-review) → do → usecase-plan → usecase-do`; for a resume, from the next command `workflow-status` gives)
- that every question is decided by its recommendation without asking, and each decision is written in the plan's `2. 결정 사항` as `(사용자 답 아님 — 자동 추천)`; questions without a recommendation, commits on a default branch, and usecase preparation that is missing (`environment.yaml`·`accounts.yaml`, how to start the server) stop the run; hard-to-undo usecase steps are not run, except deleting data that the same UC created, on a local environment
- that each step's session runs shell commands and edits files without approval (`--permission-mode acceptEdits` + Bash·PowerShell·Playwright allowed), so use it only in a trusted repository; commits follow the plan's `커밋 방식` (new plans: `자동`); no push (`git push`·`gh pr create` are also denied by permission); no Codex cross-review
- reference time·cost: about 22 minutes and $12 for a small sample, all steps; the cost limit (`--budget`, default $100): no step starts beyond it, and a running step is cut off when it reaches the remaining amount (finished items stay recorded in the plan, and the run can be resumed)
- that a temporary API error is retried up to 3 times, and that when the usage limit is hit the run waits for the reset (up to 6 hours) and continues by itself
- test accounts, from step 1: for exit 3, that `ai-work/usecase-env/accounts.yaml` lacks `<키, …>` and the run stops before the usecases unless they are filled in by then; for exit 4, that if the screens need a login, test accounts must be filled in when the run reports it. (Nothing for exit 0)
- that this session must stay open until it ends (closing it stops the driver; resume with `/workflow:workflow-auto @<계획서>`)

Options: `시작 (Recommended)` / `중단`. If step 1 gave exit 3, use `시작 — 실행되는 동안 accounts.yaml을 채움 (Recommended)` / `채운 뒤 시작` / `중단` instead. (The usecases are the last step, so there is time to fill it in.) For `채운 뒤 시작`, say which file and keys to fill and give this same command to run again, and end. If `중단`, end.

### 3. Start the driver
- Run it in the background (`run_in_background: true`), from the repository root:
  - Bash tool: `bash "${CLAUDE_PLUGIN_ROOT}/scripts/auto-run.sh" --plugin-dir "${CLAUDE_PLUGIN_ROOT}" [옵션] '<첫 프롬프트>'`. Put the first prompt in single quotes; write a `'` inside it as `'\''`.
  - Without the Bash tool, PowerShell: `[Console]::OutputEncoding = [Text.Encoding]::UTF8; powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/run-bash.ps1" "${CLAUDE_PLUGIN_ROOT}/scripts/auto-run.sh" --plugin-dir "${CLAUDE_PLUGIN_ROOT}" [옵션] '<첫 프롬프트>'`. Write a `'` inside the prompt as `''`, and a `"` as `\"` (PowerShell 5.1 drops unescaped double quotes in arguments to programs; `\"` reaches the driver as `"`, so the requirement is passed unchanged).
- **Confirm that it started** (`시작 확인`) before saying so. The start call returns before the driver has checked the lock. In the next message, read the background task's output file (the path the start call returned); if neither line below is there yet, wait 2 seconds and read once more, up to 5 times.
  - `로그: <경로>` and `[1] 시작: …`: it started.
  - `실행 오류: …`·usage text, or the task already ended: it did **not** start. Report that line and end. For `이미 실행 중이다 (PID <n> …)`, say that an earlier run on this repository is still going (interrupting or clearing a conversation does not stop it), show its command with `ps -o pid,etime,args -p <n>`, and give the two choices: leave it, or end it with `kill <n>` and run this command again. Do not kill it yourself unless the user asks.
- Once confirmed, tell the user: it has started; the log path (outside the repository: `step-N.jsonl`, `step-N.txt`, `summary.txt`); that a progress line `[N] 진행 <경과> · <진행률> · 진행 중 <항목>` is written every 5 minutes to the background task's output, which can be opened with `/tasks`; that asking `진행 상황` here answers from it, so no `/loop` is needed; and that you will report when it ends. Do not poll or wait in a loop; the completion notification wakes you up.
- If the user asks about progress while it runs, read only the last few lines of that output and answer in one or two sentences (step, elapsed time, progress, items in progress). Do not run `workflow-status` for it.

### 4. When it ends
On the completion notification, read the task output. Its last lines are `종료: <…>` and `요약: <summary.txt 경로>` (on Windows the driver prints the paths as `C:/…`, so the Read tool can open them). Exit code 0 = done, 3 = stopped, 1 = run error (another run holds the lock, `claude` missing, signal), 2 = argument error. For 1·2, report the output and end.

Read `summary.txt` and the plan it names (`계획서:`; if `없음`, it stopped before a plan existed, so skip the items below that read the plan), and check `git log --format='%h %s' <시작 커밋>..HEAD` and `git status --short`. Then report:
- Step table from the summary: step, command, result, time, cost; and the total cost
- End reason (`종료:` line). If stopped, what to do about it (e.g. fill `ai-work/usecase-env/accounts.yaml`, answer the question in an interactive run of the stopped command, raise `--budget`; for `사용량 한도`, resume after the reset; for `다음 줄이 마지막 줄이 아님`·`다른 계획서를 가리킴`, check that step's `step-<N>.txt` before resuming)
- **Auto-recommended decisions**: the rows of the plan's `2. 결정 사항` whose `선택` contains `자동 추천`, as `#<n> <단계> — <질문 요지> → <선택>`. Recommend reviewing them; a wrong one is fixed with `/workflow:workflow-do @<계획서> <정정 지시>`.
- Completion criteria still `[ ]` with `(확인: 사용자)`: a person judges them with `/workflow:workflow-do @<계획서>` in an interactive session.
- Remaining work (작업상태, progress), commits made during the run, uncommitted changes, the usecase result if any
- How to resume after a stop: `/workflow:workflow-auto @<계획서>` once the cause is fixed. Exception: a stop that needs a person's answer (`되돌리기 어려운 단계 승인 필요`, `사용자 확인 필요`, `추천 없는 질문`) stops at the same place again under `workflow-auto`. For those, give the stopped step's `다음:` command (for `사용자 확인 필요`, `/workflow:workflow-do @<계획서>`) to run in an interactive session first, and say that `/workflow:workflow-auto @<계획서>` continues whatever is left after that. If `계획서: 없음`, give `/workflow:workflow-auto <원래 입력>` instead, together with the questions the step printed (`<로그>/step-<N>.txt`), so the user can add the answers to the requirement.
- **Last line**: if stopped, the `` 다음: `<커맨드>` `` line of the step where it stopped (the last such line in `<로그>/step-<N>.txt` of the last step), written as is. If done as a roadmap task (`종료: 완료 (로드맵 업무 — 다음: <커맨드>)`), write that `/workflow:workflow-roadmap …` command as `` 다음: `<커맨드>` `` (put a `/clear` suggestion in the body above it). If otherwise done, or that step had no `다음:` line, do not write this line.
