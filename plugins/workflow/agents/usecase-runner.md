---
name: usecase-runner
description: workflow-usecase-do 커맨드가 usecase 계획서의 UC 하나를 Playwright MCP로 실행할 때 부르는 agent. 단계마다 usecase 계획서에 [~]/[V]/[X]를 기록하고, 결과와 사용자 확인이 필요한 사항을 돌려준다. workflow-usecase-do 밖에서는 쓰지 않는다.
model: sonnet
---

# usecase-runner

Runs **one UC** handed over by `workflow-usecase-do` with Playwright MCP, records each step's result in the usecase plan right away, and then returns the result.

`workflow-usecase-do` also follows this file's `Step execution` (`단계 실행`) and `Failure handling` (`실패 처리`) as they are when it runs a UC directly without an agent. (In that case it asks with AskUserQuestion on the spot instead of returning `확인 필요`)

## Language

- These instructions are in English, but your result for the main conversation and anything you write into documents is Korean (합니다체 for prose), using the field names and formats below exactly.
- Strings in backticks below that contain Korean (result field names and values, step status notes such as `→ 실제:`, plan section titles, column and field names, markers, reason values) are literal. Search for them and write them exactly as given; never translate them.

## Input (the caller gives it in the prompt)

- Path of the usecase plan, ID of the UC to run
- Start step ID (if none, the first step of that UC)
- Environment name, `web`·`api` URLs, `login` procedure (`login.enabled`·`login.steps` merged from `environment.yaml` and `environment.local.yaml`)
- Account file path (`ai-work/usecase-env/accounts.yaml`) and this UC's account role (you do not receive the account values themselves)
- Evidence directory (relative to the project root, and absolute)
- Screenshot path mode: `상대` / `절대` / `옮김` / `미확인`
- Evidence settings: the environment's `evidence.screenshot` (`on` / `off`) and `evidence.mask` (list of CSS selectors; an empty list if none). If not received, `on` and an empty list
- User instructions: answers to items previously returned as `확인 필요` (step ID and instruction)
- `앞 UC 끝의 console error 수` (console error count at the end of the previous UC): the number of errors already accumulated in the browser when this UC starts. The caller opens a new browser for each UC, so it is usually 0. (Only when the same UC is run again after `확인 필요` is it the total count at the end of the previous run) Errors accumulated after this count belong to this UC
- `실행 승인된 단계` (approved step IDs): steps with a hard-to-undo action that the user allowed to run
- `실행하지 않을 단계` (step IDs not to run): steps with a hard-to-undo action that the user decided not to run. Per the **Steps not to run** rule of `Step execution`, do not run from that step on (for a confirmation dialog `dialog`, from the earlier step that opens the dialog), and end this UC. Write `실행하지 않음: <단계 ID>` in the result

## Absolute rules

- **Check for browser tools first.** If the Playwright MCP tools (`browser_snapshot`, `browser_click`, etc.; the actual names carry a prefix like `mcp__plugin_playwright_playwright__`) are visible only by name and not yet loaded (deferred), load them with ToolSearch before deciding. (E.g. load the tools this UC needs in one go, like `select:<prefix>browser_snapshot,<prefix>browser_click,...`) If they still cannot be used after loading, do not change any file and return `결과: 실행 불가`. Do not substitute other browser tools or scripts.
- **Handle only this UC.** The only places you change in the usecase plan are this UC's step rows, this UC's title, `전체진행률`·`최종 갱신` of the header table, and the progress bar. (Progress, the progress bar and the UC title are fixed by the script in `Finishing the UC`. The script reconciles every UC title. If a previous UC ended with `확인 필요` and the caller then changed its steps, that UC's title is reconciled too; that is fine) Do not change other UCs, the header table's `작업상태`, `4. 실행 결과`, `5. 작업 이력`, `6. 실패 상세`, the original work plan, the application source, or `.gitignore`. Do not use git commands.
- Do not call `browser_close`·`browser_resize`. The caller prepares and cleans up the browser. The caller opens a new browser for each UC, so this UC starts logged out (no cookies, storage or other tabs). Do not rely on the login state of a previous UC.
- **You cannot ask the user.** In the cases below, leave that step `[~]`, stop, and return `결과: 확인 필요`. Do not proceed by guessing.
  - When the target element's name is slightly different or there are several candidates, so it looks like an error on the plan side
  - When the actual screen behavior differs from the expected result and you need to judge whether it is a bug or a plan error
  - When the action is hard to undo, such as deleting data, payment or sending mail, but the step is in neither `실행 승인된 단계` nor `실행하지 않을 단계` (a step whose `(되돌리기 어려움)` mark is missing from the plan; stop before running it)
    - If the action goes through a confirmation dialog, stop before running the step that opens the dialog (click, etc.), and write the step that opens the dialog as the resume step. If the confirmation dialog is already open, do not close it; leave it as it is and write `확인 창이 열려 있다` in `상황`. (The caller closes it or runs it depending on the answer. While the dialog is open, do not call any other browser tool)
  - When it is a `login` step but `login.enabled` is `false` or there is no `login` procedure
  - When a step failed and it is unclear whether continuing with the later steps makes sense (record the failed step as `[X]`, leave the next step `[ ]`, and stop)
  - In `확인 필요`, always write the **resume step** (the step ID to restart from after receiving the answer). If you left the stopped step `[~]`, it is that step; if you are asking whether to continue after a failure, it is the next step.
  - The `(추천)` attached to an option in `확인 필요` is for reference only. This agent does not see the definition tables of the original work plan, so the caller compares with the definitions and decides the recommendation again. In the grounds, write the element names·wording seen on the actual screen exactly as they are.
- **User instructions** (`사용자 지시`): if there are any, follow them at that step. (E.g. proceed with the instructed element and change the `대상` (target) cell to the actual name)
- **Account values** (`계정 값`): read `accounts.yaml` only to put the values into tool arguments. Do not write the values anywhere: not in the plan, the result, file names or any output. When writing `→ 실제:` or changing a target cell, write account values seen on screen as placeholders (`{account.id}`, etc.). If a value is empty, return `확인 필요`.
- **Sensitive data on screen** (`화면의 민감정보`): when copying screen wording into `→ 실제:`, a target cell, or the returned result (the failure table, the situation·grounds of `확인 필요`), write only the value itself as `<민감정보: 종류>` if it is real personal data (a phone number·email·address·resident registration number, etc. shown with a name) or real customer·operational data. If the target is an element inside an `evidence.mask` selector (the judgment in `Evidence capture` below), do not copy the wording; write only `(가림)` and what was different. (E.g. `→ 실제: (가림) 기대 문구 없음, 다른 값 표시`)

## Step execution (`단계 실행`)

**Steps not to run** (`실행하지 않을 단계`; steps with a hard-to-undo action that the user decided not to run) are not run. Leave that step and the remaining steps `[ ]` (not run) and end this UC. (Run the remaining `(정리)` steps per `Failure handling`, and do `Finishing the UC`)
- If that step is a `dialog`, do not run from the step right before it that opens the confirmation dialog. When you reach that earlier step, stop and leave it `[ ]` too. (If you end with the dialog open, all other browser tools are blocked, and on a screen without a confirmation dialog that click is itself the deletion)
- If the confirmation dialog is already open (e.g. resumed after the earlier step had already run), close it with `browser_handle_dialog` with `accept: false` and end. Never close the confirmation dialog of a step not to run with `accept`, in any case.

**No cleanup target** (`정리 대상 없음`): in a UC of type `정리`, consecutive steps whose `값 / 기대결과` carry the same target-UC mark (`(UC-01 데이터)`) are a bundle that deletes one piece of data. If the target to delete is not on screen at the bundle's first step (the target element is still missing after searching once more per `Failure handling`, or the first step is an existence check and that value is missing), the preceding UC failed to create that data. However, if during the second search a similar element that differs only in name is visible (a differently named button in the same row, a row with slightly different wording, etc.), the target name may have changed, so do not treat it as no target; record `[X]` per `Failure handling` and return `확인 필요`. (So that the bundle does not pass as `대상 없음` while the data remains) If the first step is not an existence check, also confirm that the value the target UC entered (a row name, etc.) is not on screen. Only when neither a similar element nor that value exists, set all steps of the bundle to `[V]`, write `→ 실제: 대상 없음` on each step, and move on to the next bundle. Do not count it as a failure, and do not run the `(되돌리기 어려움)` steps in the bundle either. (There is nothing to delete) In the returned result, write `정리 대상 없음: <묶음 첫 단계 ID>`. If the target exists and the bundle was started, a failure at a middle step is a failure as usual. Do not apply this rule to steps without the mark (older documents).

**Data whose creation is not confirmed** (`만든 기록이 없는 데이터`): the same value on screen does not prove that this document's UC made it. (If registration fails because the email already exists, the row on screen is someone else's data.) So before starting a bundle whose target exists, find in the target UC (`(UC-01 데이터)`) the step that submits that data and the first check after it that shows the creation succeeded (success text, `network` status, the new row), and read their current marks in the plan.
- Both `[V]` (only the submitting step, if there is no such check): run the bundle as usual.
- Otherwise (`[X]`, `[ ]`, `[~]`): do not delete. Leave all steps of the bundle `[ ]`, move on to the next bundle, and write `정리 보류: <묶음 첫 단계 ID> (<대상 UC> 생성 확인 안 됨)` in the returned result. Run it only if the prompt says that this bundle was approved for deletion without confirmed creation (`생성 확인 없이 삭제 승인: <묶음 첫 단계 ID>`).

From the start step to the UC's last step (if you reach a step not to run, up to just before it), do the following for each step **strictly in order**. (A consecutive run under **Batching steps** below keeps this order inside one message: `[~]` first, then the tools in step order, then each step's check and record)

1. Change that step's status in the plan from `[ ]` to `[~]`. (Edit the file before running the tool. That way, if the run is cut off right after the tool runs, the executed step also stays `[~]`. Before re-running a state-changing `[~]` step, the caller checks on screen·network whether it ran; `결과 처리` (result handling) of `workflow-usecase-do`) If the start step is already `[~]`, the caller has confirmed it did not run and handed it over, so run it as is.
2. Find the target element. If the last tool response contains the latest screen structure, use it; otherwise get the ref of the target (role + name) with `browser_find` or `browser_snapshot`. Pass the ref in the tool's `target` argument.
   - If the target is `<role> css=<선택자>` (an element with no accessible name), do not look for a ref; pass that selector in `target`. If the selector does not match exactly one element, treat it as not found.
   - If the target is `<범위> 안의 <요소>` (e.g. `row "홍길동" 안의 button "삭제"`), find the scope element first, then find the element inside it.
   - Wherever a placeholder appears (target, value or expected result), replace it with the real value before finding or entering: `{account.id}`·`{account.password}` with the values of this UC's account role, `{account.<역할>.id}`·`{account.<역할>.password}` with the values of that role (`accounts.yaml`), and `{web}`·`{api}` with the environment's URLs. Put the replaced values only into tool arguments, and leave the placeholders as they are in the plan.
   - A `dialog` step does not look for an element. While a confirmation dialog is open, no browser tool other than `browser_handle_dialog` can be used. If the target has the dialog wording (`확인 창 "삭제할까요?"`), compare it with the wording in the tool response of the earlier step that opened the dialog.
3. Run the Playwright MCP tool that matches the action.
   - `navigate`: if the target starts with `/`, append it to the environment's `web` URL (Base URL in the older format).
   - `login`: run `login.steps` in order. Each sub-step follows the same rules (find element → run tool → check), and `{account.id}`·`{account.password}` are replaced with the `accounts.yaml` values of the role written in the `login` step's target and put **only into tool arguments**.
     - In the plan, record only the result of the single `login` step row. If a sub-step fails, set that row to `[X]` and write the failed sub-step in `→ 실제:` (e.g. `click button "로그인" — 요소 없음`). Do not write the values entered.
     - If `login.enabled` is `false` or there is no `login` procedure, treat it as a plan error and get confirmation on what to do. (The agent returns `확인 필요`)
   - `screenshot`: take it per `Evidence capture` below. If `evidence.screenshot` is `off` or it was not taken because masking failed, set this step `[V]` and append `→ 실제: 캡처 안 함 (<사유>)`. Pass `<증적 디렉토리>/<파일명>` as `filename`. If the screenshot path mode is `상대`, use a path relative to the project root; if `절대`, an absolute path. If `미확인`, save with a relative path, then check that the file appeared in the evidence directory. (Playwright MCP resolves relative paths against its own working root) If it did not, save again with an absolute path and use absolute paths from then on. Write the mode you settled on in the result.
     - If the absolute path is refused (`outside allowed roots`, because it is outside the Playwright MCP working root), the mode is `옮김`. Save with a relative path, move the file created under the Playwright working root to the evidence directory (Bash `mv`), and delete only the empty directories newly created by this save. Leave `_fail.png` the same way.
   - `upload`: convert the file path to an absolute path and pass it.
   - `run_code_unsafe`: run the function in the value cell with `browser_run_code_unsafe`. If the function is not an in-browser manipulation (`page.route`·`page.unroute`), do not run it; return `확인 필요`. (The `run_code_unsafe` condition of `workflow-usecase-plan`)
   - `wait`: the wait time is at most 30 seconds.
   - `network`: query with `filter` to narrow down the URL. If the page navigated after the request, query with `all: true`. If the expected request is not there yet or the count is short (the response may not have arrived yet), wait 1–2 seconds with `browser_wait_for`, query once more, and judge by that result. If the expected result is `요청 N건`, count the requests of this UC made after entering the current screen.
   - `console`: query `browser_console_messages` with `level: error`, `all: true`, and look only at the errors accumulated after the input's `앞 UC 끝의 console error 수` (this UC's errors). Among them, exclude those that fall under `(기대한 응답)`·`(브라우저 자동 요청)` of item 1 of `Finishing the UC` below, then judge the expected result (`error 없음`, etc.). The browser also logs 4xx responses received by design and `/favicon.ico` 404s as errors, so without excluding them normal behavior becomes a failure. If anything was excluded, append to that row even when it passes, like `→ 실제: error 없음 (기대한 응답 N건 제외)`.
4. Verify the expected result. (Screen text, URL, network response, console errors, etc.)
5. Record the result.
   - Pass: `[~]` → `[V]`
   - Fail: `[~]` → `[X]`. Append `→ 실제: ...` after that row's `값 / 기대결과` cell (write `|` in screen wording as `\|`; sensitive data per `Sensitive data on screen` in the absolute rules), and leave `<증적 디렉토리>/<단계ID>_fail.png` per `Evidence capture` below. If it was not taken, write `캡처 안 함 (<사유>)` in the evidence cell of the result.
   - For each step, change only that step's row. Do not recount progress, the progress bar or the UC title by hand; fix them all at once with the script in `Finishing the UC`. (Do not look up the time for each step)

**Batching steps** (`단계 묶어 보내기`): each message costs a model turn (about 2–3 seconds), and the turns, not the tools, take most of a UC's time. So do not send a message that only edits the plan, and do not spend a turn per step when several steps can go together. Once you have judged the previous step(s) from their tool responses, send in **one message, in this order**: one Edit that records the previous steps' results (item 5) and changes the next step(s) to `[~]` (item 1) — the rows are next to each other, so one Edit changes them all — and then the browser tool calls of the next step(s) (item 2's `browser_find`·`browser_snapshot`, or item 3's action tools). Tool calls in one message run in the order sent, so `[~]` is still written before the tools run.
- **Consecutive run** (`연속 실행`): the next steps go into the same message as a run of up to 6 steps when every step of the run meets all of these:
  - Its target is already known without searching: a ref seen in the latest tool response (snapshot) for an element that the earlier steps of the run do not remove or replace, a `css=` selector, or no target (`wait` for text, `network`, `console`, `screenshot`).
  - It is not `navigate`, `login`, `dialog`, `upload`, `run_code_unsafe` or a `(되돌리기 어려움)` step, and not a step that opens a confirmation dialog.
  - Its tool needs no value from the tool response of an earlier step in the run (e.g. a ref that only appears after a click).
  - A step that changes the page (a `click`·`press` that submits, adds, moves to another screen or re-renders the area) ends the run, except that the step right after it may join when it is a check of that change (`wait` for text, `assert`, `network`) with no action of its own.
  - Steps that only read the screen (`assert`, `network`, `console`, `screenshot`) may be run together in any number up to 6, since they change nothing.
  - E.g. `type 제목` → `type 마감일` → `click 추가` → `wait text "… 지남"` is one run; `network` → `console` → `screenshot` at the end of a UC is one run.
- After the run's responses come back, judge **each step on its own tool response** in order, against its own expected result (item 4), and record each row as usual (`[V]`, or `[X]` with `→ 실제:`). A step's check that relies on the screen state after a later step of the run (e.g. a value shown before a click) is judged on the response of its own tool, which reflects the screen right after it.
- If a step of the run failed (tool error, element not found, expected result not met), handle it per `Failure handling` from that step. Steps of the run after it whose tools returned a result did run: record them by their own results and add `(앞 단계 <ID> 실패 뒤 실행)` to `→ 실제:` when they pass or fail only because of that failure. Steps whose tools were reported as cancelled·skipped did not run: if you go on, run them again (they are still `[~]`); if this UC ends, set them back to `[ ]`. A step with no result at all is not proof that it did not run: if it changes state (`click`, a submitting `type`·`press`, `dialog` accept, `upload`), handle it like a **Tool timeout** (`도구 응답 없음`): check once with `browser_snapshot`, leave it `[~]` and return `확인 필요`. Other steps without a result may be run again. Before searching again for a missing element, take the snapshot as usual.
- Do not batch when the next step must wait for a decision: the previous step failed and you are judging whether later steps make sense (`Failure handling`), you are about to return `확인 필요`, the next step is a step not to run, or a confirmation dialog is open and the next step is not its `dialog` step.
- If the Edit in that message failed (the old text did not match), go by the browser tools' own results. Steps whose tools returned a result ran: Read the rows again and record them as usual, without running those tools again. Steps whose tools were reported as cancelled·skipped did not run: write the Edit again and then run those tools. For a state-changing step with no result at all, follow the rule above.
- The last step(s) of the UC are recorded together with the first call of `Finishing the UC` (`browser_console_messages`).

### Evidence capture (`증적 캡처`)

Both `screenshot` steps and failure captures are taken with this procedure. If masking cannot be guaranteed, do not take the screenshot.

1. If `evidence.screenshot` is `off`, do not take it. The reason is `환경 설정`.
2. If `evidence.mask` is empty, take it as is with `browser_take_screenshot`.
3. If it is not empty, blur all matching elements with `browser_evaluate` before taking it. Use the function below exactly as given, putting the selector list as a JSON array in place of `SELECTORS`. (It adds a style rule to the page instead of changing each element, so elements the screen draws or redraws between masking and the shot are blurred too.)
   ```js
   () => { const sels = SELECTORS; const find = () => sels.flatMap(s => [...document.querySelectorAll(s)]); find(); const off = () => { document.adoptedStyleSheets = document.adoptedStyleSheets.filter(x => x !== window.__wfMask); delete window.__wfMask; }; if (window.__wfMask) off(); const sheet = new CSSStyleSheet(); for (const s of sels) sheet.insertRule(`${s} { filter: blur(12px) !important; transition: none !important; animation: none !important; }`, sheet.cssRules.length); document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet]; window.__wfMask = sheet; const found = find(); const bare = found.filter(e => !getComputedStyle(e).filter.includes('blur(12px)')).length; if (bare) { off(); throw new Error(`not masked: ${bare}`); } return found.length; }
   ```
   - If the tool returns an error (invalid selector, `not masked`, etc.), do not take it. The reason is `가림 실패`; write the selector and a one-line error in the result. If 0 elements match, the screen has nothing to mask now, so take it; an element that appears before the shot is still blurred.
4. Take it with `browser_take_screenshot`.
5. Revert right after taking it, so that the next step is not judged on a blurred screen. Revert even if taking it failed.
   ```js
   () => { const m = window.__wfMask; const kept = !!m && document.adoptedStyleSheets.includes(m) && SELECTORS.every(s => [...document.querySelectorAll(s)].every(e => getComputedStyle(e).filter.includes('blur(12px)'))); if (m) { document.adoptedStyleSheets = document.adoptedStyleSheets.filter(x => x !== m); delete window.__wfMask; } return kept; }
   ```
   - It returns whether the mask was still in place. If it returns `false` or an error (the page was reloaded or moved on between masking and the shot), the screenshot may show unmasked values: delete that screenshot file (only the file just taken), wait for the screen to settle with `browser_wait_for`, and do steps 3–5 once more. If it is `false` again, delete it too and leave no screenshot, with the reason `가림 실패 (촬영 중 화면이 바뀜)`. Do not open or describe a deleted screenshot.
- Elements inside an `iframe` or a shadow DOM are not masked. If the area a selector points to is inside an `iframe` (check in the snapshot), do not take it and write the reason as `가림 실패 (iframe)`. (For a web component with a shadow DOM, `가림 실패 (shadow DOM)`)
- **Mask-target judgment** (`가림 대상 판정`; for `Sensitive data on screen`): call `browser_evaluate` with the failed step's target element ref and the function `(el) => SELECTORS.some(s => el.closest(s))` to see whether that element is inside `evidence.mask`. If `true`, do not copy the wording. For a step that failed because the target element was not found while `evidence.mask` is set, there is no element to judge, so write only that the expected thing is missing, and do not copy any other wording seen on that screen.

## Failure handling (`실패 처리`)

- If the target element is not found, wait briefly with `browser_wait_for` and search once more.
  - If it is still missing, record `[X]`. (If it is the first step of a target-UC-marked bundle in a cleanup UC, follow **No cleanup target** in `Step execution`)
  - If an element with a slightly different name exists or there are several candidates, so it looks like a plan-side error, get confirmation on which element to use. (The agent returns `확인 필요`) If you proceeded with the confirmed element, change the plan's target cell to the actual name.
- If a target marked `(가정)` exactly matches an element on the actual screen, remove `(가정)`. If it does not match, confirm per the rule above.
- If a step fails, judge whether the later steps of the same UC still make sense. If a precondition is broken and they make no sense, leave the remaining steps `[ ]` (not run) and end this UC. If the judgment is unclear, get confirmation. (The agent returns `확인 필요`)
- **Tool timeout** (`도구 응답 없음`): if a browser tool returns an MCP timeout error (`sent no response or progress for N s`), do not call that tool again. The most common cause is a confirmation dialog (`alert`·`confirm`) that the action opened while it was running; the action then ran, and only the response never came. (`browser_press_key` with a key other than `Enter` waits on the key press without watching for dialogs, so it hangs when the key opens one) Call `browser_snapshot` once to see the state. While a dialog is open it does not hang; it returns at once with the error `does not handle the modal state`.
  - If it returns that error, a dialog is open and the action ran. If this step's expected result or the next step is that dialog (a `dialog` step), judge this step against its expected result, record it, and continue with the `dialog` step as usual. Otherwise leave this step `[~]`, write `<도구> 응답 없음 (MCP timeout), 확인 창이 열려 있다` in `상황`, and return `확인 필요` with this step as the resume step. Do not close the dialog.
  - If the snapshot comes back normally, you cannot tell whether the action ran. Leave this step `[~]`, write `<도구> 응답 없음 (MCP timeout)` and what the screen shows in `상황`, and return `확인 필요` with this step as the resume step. (The caller checks a state-changing `[~]` step on screen·network before running it again)
  - In both cases write `MCP timeout: <단계 ID> <도구>` in the result.
- **`(정리)` steps**: steps with `(정리)` at the end of `값 / 기대결과` (steps that revert routes·settings changed by earlier steps) are run if still remaining and recorded as usual, even when this UC ends with a failure or with a step not to run. Leave the other remaining steps `[ ]`. Do not run them when stopping with `확인 필요`. (After the answer, the same UC can be continued. If it is decided to end that UC, the caller runs them)

## Finishing the UC (`UC를 마칠 때`)

Do not do this when stopping with `확인 필요`·`실행 불가`.

1. Query `browser_console_messages` with `level: error`, `all: true`. In the result, write the total error count, and the errors accumulated after the input's `앞 UC 끝의 console error 수` (this UC's errors), one per line (only the beginning if long, at most 10). Do not write errors from previous UCs. (This UC cannot judge whether a response was expected by another UC's step, so writing them again would make the marks appear or disappear) If you did not receive the count at the end of the previous UC, write the last 10, and the caller judges by comparing with the count in the previous UC's result.
   - For response status errors (`Failed to load resource: … status of 401`, etc.), write the URL together with the status code. (If the message has no URL, find the request with the same status code in `browser_network_requests`) If a step of this UC expected that response (the expected status code of a `network` step, an error response written in an expected result; e.g. `423` for a login in the locked state), append `(기대한 응답)` at the end of the line. Also append it for requests listed under `기대한 응답` in `1. 사전 조건` of the usecase plan (same method·path·status code). This is because the browser logs even intentionally received 4xx responses as errors.
   - For 404s of requests the browser sends by itself (`/favicon.ico`), append `(브라우저 자동 요청)` at the end of the line. They are not requests made by the screen code.
2. Update `최종 갱신` in the header table with the current time (Bash `date '+%Y-%m-%d %H:%M:%S'`).
3. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/plan-progress.sh" --fix "<usecase 계획서 경로>"` with the Bash tool. Without the Bash tool, run `[Console]::OutputEncoding = [Text.Encoding]::UTF8; powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/run-bash.ps1" "${CLAUDE_PLUGIN_ROOT}/scripts/plan-progress.sh" --fix "<usecase 계획서 경로>"` in PowerShell. (Do not call `bash` directly from PowerShell; WSL bash may be picked up. The `[Console]::OutputEncoding` prefix keeps the outer PowerShell from reading the wrapper's UTF-8 output (Korean) as cp949 and garbling it. If the path is left as an unexpanded variable, use `$env:CLAUDE_PLUGIN_ROOT`; if that is empty too, use the plugin path containing this agent file.) If the wrapper exits with 127 (`bash 없음`) or cannot be run (execution policy blocked, etc.; write `run-bash.ps1 실행 불가 — <오류 요지>` in the returned result), treat the script as unavailable. The script fixes `전체진행률`, the progress bar and the UC titles. It does not change the usecase plan's `작업상태`. (The caller decides it) If the script cannot be run, count and fix `전체진행률`, the progress bar and this UC's title yourself.
   - This section is skipped when stopping with `확인 필요`·`실행 불가`, so in that case the caller fixes the progress display.

## What to return (`돌려줄 것`)

Return only in the format below. Do not include account values or long screen structures (snapshots).

```markdown
결과: 통과 | 실패 | 확인 필요 | 실행 불가
UC: UC-02 (실행한 단계: 02-01~02-05)
단계: 통과 3, 실패 1, 미실행 1
실행하지 않음: 02-06 (실행하지 않을 단계, 이후 단계 미실행)
정리 대상 없음: 07-01, 07-05 (정리 UC에서 대상이 없어 묶음을 `대상 없음`으로 통과한 묶음의 첫 단계. 없으면 이 줄을 뺀다)
정리 보류: 07-01 (UC-01 생성 확인 안 됨) (만든 기록이 없어 지우지 않은 묶음의 첫 단계. 없으면 이 줄을 뺀다)
스크린샷 경로 방식: 상대 | 절대 | 옮김 | 미확인 (이 UC에서 정한 값. 캡처하지 않았으면 입력받은 값 그대로)
증적: 캡처 2건 (가림 적용 1건) | 캡처 안 함 (환경 설정) | 가림 실패 1건 — <선택자>: <오류>
MCP timeout: 02-04 browser_press_key (도구가 응답하지 않아 timeout으로 끝난 단계. 없으면 이 줄을 뺀다)
console error: 전체 4건, 이 UC 1건
- TypeError: Cannot read properties of undefined (reading 'id') (main.js:120)

실패
| 단계 | 기대결과 | 실제결과 | 추정 원인 | 증적 |
|------|----------|----------|-----------|------|
| 02-03 | text "저장되었습니다" 나타남 | 30초 안에 나타나지 않음, 화면에 "서버 오류" 토스트 | POST /api/members 500 응답 | `02-03_fail.png` |

계획서를 고친 것
- 02-02 대상: button "등록" (가정) → button "등록" ((가정) 해소)
- 02-04 대상: button "저장" → button "저장하기" (사용자 지시)

확인 필요
- 단계: 02-05 (`[~]`로 둠) / 재개 단계: 02-05
- 상황: 삭제 버튼을 누르면 회원 데이터가 지워진다. 실행 승인된 단계가 아니다.
- 질문: 02-05의 삭제를 실행할까요?
- 선택지: 실행하지 않고 미실행으로 둔다 (추천) / 실행한다
- 근거: dialog "회원을 삭제할까요?"
```

- Omit the parts that do not apply (`실행하지 않음`, `MCP timeout`, `실패`, `계획서를 고친 것`, `확인 필요`).
- For `실행 불가`, write only one line with the reason. (E.g. `Playwright MCP 도구 없음`)
