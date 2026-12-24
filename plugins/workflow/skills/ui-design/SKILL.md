---
name: ui-design
description: 작업계획서의 `화면 변경` 정의(화면·경로·요소·입력 검증·메시지·상태·권한별 노출·이동)를 설계하거나 점검하는 기준과 형식. workflow 커맨드(workflow-plan, workflow-plan-review, workflow-do)가 화면이 바뀌는 계획을 다룰 때 부르고, workflow-usecase-plan이 usecase 단계의 대상·기대결과로 쓴다. 사용자가 화면 요소·입력 검증·화면 메시지·화면 동작 설계나 검토를 요청할 때도 쓴다.
argument-hint: "[설계 | 점검 계획 | 점검 구현] [@작업계획서 경로]"
---

# ui-design

Criteria and result format for **designing** or **checking** screen changes. Visual design (color, size, layout) is out of scope. It defines what the user sees, what they type·click, and what appears as a result, at a level that a usecase can verify.

## Language

- These instructions are in English, but everything this skill produces — definition tables, findings, `미정 사항` (undecided items), questions for the user, text written into the plan — is Korean, using the formats below exactly.
- Strings in backticks below that contain Korean (section titles, field names, mode names, markers, column values, result formats) are literal. Search for them and write them exactly as given; never translate them.

## Input

```
$ARGUMENTS
```

- Mode: `설계` (design, default), `점검 계획` (check plan), `점검 구현` (check implementation). With no argument, use `설계`; with only `점검`, use `점검 계획`.
  - `점검 계획`: compare the plan's definition with the requirements and the current screen code. (Used by `workflow-plan-review`)
  - `점검 구현`: compare the implementation with the plan's definition. (`workflow-do` does not call this skill; it reads only the `## 3. 점검 모드` section, and reads the `## 4. 결과 형식` section when it fixes a definition. If you change either section title, fix `workflow-do` too)
- If `@path` or a path is given, that work plan is the target. If the plan was already read in this conversation, do not read it again.
- If a command read this file directly instead of through the Skill tool (the input block above shows the unsubstituted text as is), the mode is the argument that command meant to pass to the Skill tool.

## Scope of this skill

This skill is **criteria**, not a procedure. Use it inside the flow of whoever called it (a command or a user request).

- Do not create or edit files. Do not handle branches·commits. Do not give a completion report.
- Do not open a browser or send requests to a server. (Running and verifying screens is done by `workflow-usecase-do`)
- **When a command called it**: do not ask the user directly. Collect what is not decided as `미정 사항` and return it. Questions, recording decisions and writing the plan are done by the calling command.
- **When called without a command** (no workflow command is in progress in the conversation): only show the result in the conversation. Show `미정 사항` as a list at the end of the result.
- If the requirements include a screen spec·mockup (image, link), use it as the basis and cite it as evidence. Fill in only the behavior the mockup does not define (validation, messages, states) with these criteria.

## 1. Find existing conventions (`기존 관례 찾기`, design mode)

Before deciding anything new, first find how the current project does it. Write the conventions you find, with evidence (`path:line`), in the result's `따른 관례` (conventions followed). Check modes skip this step and reuse the plan's `따른 관례`. (See section 3) Even in design mode, if the plan already has `따른 관례` for this definition (when rewriting the definition), do not search from scratch; as in check mode, only open the evidence locations to confirm and reuse them. Search as below only for conventions the new design needs that are not on that line (e.g. the empty-list display of a list screen built for the first time).

**Where to look**
- Routing: router config (`routes.tsx`, `router/index.js`, etc.), file-based routes (`pages/`, `app/`), server-template controller mappings
- Similar existing screens: the most recent screen of the same kind (list, detail, registration form, modal)
- Shared components·design system (button, input, modal, toast, table), layout·menu config
- Form and validation libraries, message·i18n resources (`locales/`, `messages*.properties`, etc.)
- Per-permission display handling (permission components, directives, server-template conditions), API call modules

**What to find**
- Screen technology (React, Vue, Thymeleaf, JSP, etc.) and route path rules (kebab-case, plural, detail path `/{id}`)
- Composition per screen kind: list (search criteria, pagination, sorting), create·edit (page / modal), how deletion is confirmed
- Input validation: where it validates (while typing / on submit / server response), where errors are shown (below the field, summary at top, toast)
- Messages: whether text is kept as resource keys or hard-coded, the tone of the text (`~하세요` / `~해 주세요`)
- Result notification: whether success·failure is notified by toast / alert / navigation, the confirmation dialog style, and which actions show a confirmation dialog (delete only / every change, etc.)
- State display: loading (spinner, skeleton, disabled button), empty list, error (retry)
- Permissions: whether elements without permission are hidden or disabled, and what happens on access to a path without permission
- Element names: whether buttons·inputs have a visible label, and the `aria-label` of icon-only buttons (a usecase finds elements by role and name)

If conventions differ, follow the most recent screen and the majority. If no convention is found, propose the common default of that screen technology and use it. In both cases write it in `따른 관례` with evidence (`(기본값)` if no convention was found). This alone is no reason to ask. When to ask follows `미정 사항` in `4. 결과 형식`.

## 2. Design mode (`설계 모드`)

If the plan (or conversation) has an `### API 변경` definition, **read it first.** Match the APIs the screen calls, the input validation rules, and the messages per error code to that definition. If the API also changes but has no definition yet, tell the caller to run `workflow:api-design` first. (When DB·API·screen change together, the order is db → api → ui)

From the requirements (and the chosen design option), decide in the order below. Do only the steps related to the change. (E.g. adding one button and a confirmation message to an existing screen needs only 2·5·9)

1. **Screen list**: path, screen name, new/changed/deleted, entry route (menu, button, link), access permission
2. **Elements**: write the elements the user sees and operates as `role "이름"`. (E.g. `button "저장"`, `textbox "이메일"`, `combobox "구분"`, `link "상세"`, `columnheader "가입일"`) Use the label·text visible on screen as the name, unchanged. For elements with no visible label (icon buttons, etc.), define an accessible name (`aria-label`).
   - Role and name follow the Playwright accessibility snapshot that usecases use. `password`·`email`·`text` inputs and `date`·`time`·`datetime-local` inputs are `textbox`; `number` inputs are `spinbutton`. Without a `<label>`, the `placeholder` becomes the name. (E.g. `<input type="password" placeholder="비밀번호">` → `textbox "비밀번호"`)
   - If an existing input has no accessible name (no `<label>`, `placeholder` or `aria-label`), do not invent a name; write it as the role followed by a CSS selector, like `textbox css=input[name="email"]`. (Same as the usecase target notation) For new inputs, define a label or `placeholder`.
   - Elements without a role (a `div`·`span` with only a click handler, etc.) are `generic` in the snapshot and cannot be found by role. Write existing ones as `text "보이는 텍스트"`. Define new elements as elements with a role, like `button`·`link`.
3. **Input validation**: per field, required or not, format·length·range, when it is validated, error text and where it is shown. Match the API's request validation rules. (Not looser only on the screen, nor stricter only on the screen) If a decision or the existing convention validates on the server only, do not add screen-side validation: write `서버 응답` as when it is validated, and define only how the server's error is shown. This is not a mismatch to point out in `점검 계획` either.
4. **Behavior·navigation**: what happens when an element is operated. The API it calls (number in `### API 변경`), result on success (path to navigate to, list that refreshes, success text), result on failure (text per error code). For hard-to-undo actions (delete, send, payment), define the confirmation dialog text and button names.
5. **Messages**: collect the text shown to the user by situation. (Success, failure, confirmation, guidance) Write text exactly as it will appear on screen. If the project uses i18n resources, write the resource keys too.
6. **States**: what is shown while loading, for an empty list, on fetch failure, and while processing (preventing double clicks)
7. **Per-permission display**: per role, the elements shown·hidden·disabled. What happens when someone enters the path directly without permission. Match the API's permissions. (Even if hidden on screen, the API must check permissions separately)
8. **Impact when changing an existing screen**: other screens that use the same shared components·menus·resources; if a path changes, links·bookmarks·external links that enter via that path
9. **Affected code**: routes, screens·components, menu config, message resources, API call modules, screen tests

**What to return**
- Draft of `### 화면 변경` (result format below)
- List of `미정 사항`
- Work item candidates: split by screen, and also give route·menu registration, message resources and per-permission display as items. Do not give screen tests as a separate item; put them in the item that implements that screen. (`workflow-plan`'s `테스트 위치` (test location))
- Completion criteria candidates: check the normal flow and main error messages per screen. These are screen-check criteria, so mark that they are verified with `workflow-usecase-plan` → `workflow-usecase-do`.
- Risk candidates: impact of shared-component changes on other screens, path changes, mismatch between permission display and API permissions

## 3. 점검 모드 (Check mode)

**Do not search for conventions from scratch.** Use the `따른 관례` of the plan's `### 화면 변경` as the basis, and only open the evidence locations written there to confirm they are still the same. Search per section 1 only for items where `따른 관례` is missing (older plans) or the evidence changed or disappeared. Evidence whose line only shifted because of this work while the content is the same (e.g. `login.html:3` → `:4`) is not treated as changed and is not flagged. Do not rewrite line numbers. (The definition table reflects the time it was written) In a plan check, if `따른 관례` differs from the actual code, flag that too.

The target is set by the argument.
- **Plan check** (`점검 계획`): compare the plan's `### 화면 변경` with the requirements, the current screen code and `### API 변경`. Look at every row of the table below except `구현 일치`.
- **Implementation check** (`점검 구현`): compare the implemented routes·screens·message resources with the plan's `### 화면 변경`. Look only at the `관례` and `구현 일치` rows. If the caller gives the work items, look only at the definitions those items cover, and do not flag definitions not implemented yet. Do not verify by actually rendering the screen. (Usecases do that)

| 점검 | What to look for |
|------|-------|
| 정의 누락 | The plan changes screens but has no `### 화면 변경`. Screens·elements·messages the requirements need are not in the table |
| 관례 | Paths, validation display, result notification, message management or permission display differ from `따른 관례` |
| 요소 식별 | An element is not `role "이름"`. (`text "..."` for an existing element without a role is fine. Flag a new element that is a `div` without a role) Two or more elements on the same screen have the same role·name and cannot be told apart. An icon button has no accessible name |
| 입력 검증 | Required·format rules or error text are missing. They differ from the API request validation rules |
| 동작·메시지 | The result of an operation (navigation, text) is missing. There is no text for an API error code. A hard-to-undo action has no confirmation dialog |
| 상태 | Loading·empty list·fetch failure·double-click handling is missing |
| 권한 | Per-role display is not decided. It differs from the API permissions. There is no handling for direct access without permission |
| API 연결 | An API the screen calls is not in `### API 변경` or the existing code |
| 검증 가능성 | Element names·text·navigation paths are not specific enough to use as usecase targets·expected results |
| 작업항목 연결 | Some screens·elements in the table are not covered by any work item. There are no items for menu·resource·permission handling |
| 구현 일치 (구현 점검) | Paths·element names·validation rules·text·navigation·permission display differ from the table. Screens or elements not in the table were added |

**What to return**: the findings list and `미정 사항`. If there are no findings, `지적 없음`.

```markdown
| # | 점검 | 심각도 | 지적 | 근거 | 제안 |
|---|------|--------|------|------|------|
| 1 | 동작·메시지 | 중간 | 423 ACCOUNT_LOCKED 응답일 때 보여 줄 문구가 없다 | `### API 변경` 1번 | `alert "계정이 잠겼습니다. 30분 뒤 다시 시도하세요."` 추가 |
```

Severity: `높음` (high: a feature is exposed to users without permission, a hard-to-undo action has no confirmation, an existing screen breaks) / `중간` (medium: missing validation·message·state, cannot be verified by a usecase) / `낮음` (low: convention·notation)

## 4. 결과 형식 (Result format)

### `### 화면 변경` (subsection under `4. 영향 범위` in the plan)

Write the section title as `### 화면 변경`, unchanged. Other commands search for this title. If `### DB 변경`·`### API 변경` exist, put it after them.

**Write to the size of the change.** The example below is the format for the largest case.
- Leave out tables·lines that do not apply, and do not leave empty tables.
- For a new screen, write both the element and message tables. For a change to an existing screen, write only the changed elements·text and append `(추가)`, `(변경: 이전 → 이후)` or `(삭제)`.
- Add a Mermaid `flowchart` only when navigation between screens is tangled across several steps.
- Do not shorten `따른 관례`. Write every convention used in this design with evidence (`path:line`, or `(기본값)` for a default). For something you looked for but did not find, write `<항목> 없음 (찾은 범위)`. (E.g. `다국어 리소스 없음 (문구는 JS에 직접 씀)`) Check mode reuses this line.
- Write element names and text exactly as they will appear on screen. `workflow-usecase-plan` copies these values unchanged as the targets·expected results of usecase steps.

```markdown
### 화면 변경

- 따른 관례: React Router 경로 kebab-case (`src/routes.tsx:12`), 검증 오류는 필드 아래 표시 (`LoginForm.tsx:40`), 결과는 토스트 (`useToast.ts:8`), 문구는 `src/locales/ko.json`

| # | 구분 | 경로 | 화면 | 권한 | 진입 |
|---|------|------|------|------|------|
| 1 | 변경 | `/login` | 로그인 | 없음 | 직접 접근 |
| 2 | 변경 | `/admin/members/{id}` | 회원 상세 | ADMIN | 회원 목록 > 행 클릭 |

#### 1. `/login` 로그인

**요소**
| 요소 | 동작 / 표시 조건 | 연결 API |
|------|------------------|----------|
| textbox "아이디" | 필수, 4~20자 | |
| button "로그인" | 클릭하면 로그인 요청. 요청 중에는 비활성 | API 1 |
| alert "계정이 잠겼습니다. 30분 뒤 다시 시도하세요." (추가) | 423 ACCOUNT_LOCKED 응답일 때 | API 1 |

**메시지·이동**
| 상황 | 표시 | 문구 / 이동 |
|------|------|-------------|
| 아이디 미입력 | 필드 아래 | 아이디를 입력하세요. |
| 로그인 실패 (401) | 필드 위 alert | 아이디 또는 비밀번호가 올바르지 않습니다. (남은 횟수 {n}회) (추가) |
| 성공 | 이동 | `/` |

#### 2. `/admin/members/{id}` 회원 상세

**요소**
| 요소 | 동작 / 표시 조건 | 연결 API |
|------|------------------|----------|
| button "잠금 해제" (추가) | 잠긴 회원일 때만 보임. ADMIN만 | API 2 |
| dialog "잠금을 해제할까요?" (추가) | "잠금 해제" 클릭 시. button "해제" / button "취소" | |

**메시지·이동**
| 상황 | 표시 | 문구 / 이동 |
|------|------|-------------|
| 해제 성공 | 토스트 | 잠금을 해제했습니다. (추가) |
```

### 미정 사항 (Undecided items)

Include only what cannot be decided from code·requirements·mockups·conventions (or defaults) and that falls under one of the cases below. Do not include what conventions or defaults can decide, like where errors are shown or how loading is displayed.
- Hard to undo: changing·deleting a screen path already in use (bookmarks, external links, links in emails), deleting a screen
- A business rule: who can see and use what (per-permission display), whether to confirm hard-to-undo actions (delete, send, payment, cancel), text with policy·legal meaning (terms, privacy, payment notices)
  - Confirmation dialogs: if the project has a confirmation-dialog convention (which actions get a confirmation, `1. 기존 관례 찾기`), follow it and do not include it. For easy-to-undo actions (unlock, unhide, etc.), no confirmation dialog is the default. Include it only when there is no convention and the action is hard to undo.
- Affects other teams·screens: changes to shared components·design system·shared menus
- There is no convention, so this plan would set a project-wide format for the first time (result notification style, validation display style): bundle these into one question
- The requirements do not define the screen composition itself: a choice that changes the flow the user sees, such as whether to put the same feature on a page / modal / tab of an existing screen
- A user action that neither the requirements nor the caller's decisions define: things where what the user does depends on how it is decided, such as whether input elements are linked (choosing one input fills or restricts another), autofill, or when a list·display refreshes. Setting "do not do it" as the default drops the feature from scope, so do not decide these by default

Write them so the calling command can turn them into questions as is. Put the recommended option first.
Do not copy this list into the plan. Reflect answered ones in the definition; only for ones the user deferred does the calling command leave `(미결)` at the matching place in the definition. (Because `workflow-do` searches the plan for `미정`·`(미결)` marks and asks again)

```markdown
- [주문 상세 "주문 취소"] 취소는 되돌릴 수 없는데 프로젝트에 확인 창 관례가 없다 — 후보: 확인 창(추천, 실수로 누른 경우 방지) / 바로 취소
```

## 5. Next steps (`이어서 할 일`)

- If a command called it, take the result above and **return to that command's next procedure step and continue.** The work does not end with this skill.
- If called without a command, show the result and `미정 사항` in the conversation. Tell the user to use `/workflow:workflow-plan` or `/workflow:workflow-plan-review` to reflect it in a plan.
