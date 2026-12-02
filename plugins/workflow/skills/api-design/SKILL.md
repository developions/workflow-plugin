---
name: api-design
description: 작업계획서의 `API 변경` 정의(엔드포인트·요청·응답·오류 코드·권한·하위 호환)를 설계하거나 점검하는 기준과 형식. workflow 커맨드(workflow-plan, workflow-plan-review, workflow-do)가 API가 바뀌는 계획을 다룰 때 부른다. 사용자가 API 엔드포인트·요청/응답 스키마·오류 코드 설계나 검토를 요청할 때도 쓴다.
argument-hint: "[설계 | 점검 계획 | 점검 구현] [@작업계획서 경로]"
---

# api-design

Criteria and result format for **designing** or **checking** API changes.

## Language

- These instructions are in English, but everything this skill produces — definition tables, findings, questions for the user, text written into the plan — is Korean, using the formats below exactly.
- Strings in backticks below that contain Korean (mode arguments, section titles, field names, check names, markers, result formats) are literal. Search for them and write them exactly as given; never translate them.

## Input

```
$ARGUMENTS
```

- Mode: `설계` (design, default), `점검 계획` (check plan), `점검 구현` (check implementation). With no argument, use `설계`; with only `점검`, use `점검 계획`.
  - `점검 계획`: compare the plan's definition with the requirements and the current code. (Used by `workflow-plan-review`)
  - `점검 구현`: compare the implementation with the plan's definition. (`workflow-do` does not call this skill; it reads and uses only the `## 3. 점검 모드` section, and reads the `## 4. 결과 형식` section when fixing a definition. If you change either section heading, fix `workflow-do` too)
- If `@path` or a path is given, that work plan (작업계획서) is the target. If the plan was already read in the conversation, do not read it again.
- If a command read this file directly instead of through the Skill tool (the input box above shows its literal, unsubstituted text), the mode is the argument that command would have passed to the Skill tool.

## Scope of this skill

This skill is **criteria**, not a procedure. Use it inside the flow of whoever called it (a command or a user request).

- Do not create or edit files. Do not handle branches·commits. Do not give a completion report.
- Do not send requests to a real server.
- **When called by a command**: do not ask the user directly. Collect anything undecided into `미정 사항` and return it. Questions, recording decisions and writing the plan are done by the calling command.
- **When called without a command** (no workflow command in progress in the conversation): only show the result in the conversation. Show the undecided items as a list at the end of the result.

## 1. Finding existing conventions (`기존 관례 찾기`) (design mode)

Before deciding anything new, first find how the current project does it. Write the conventions found, with evidence (`path:line`), into the result's `따른 관례`. Check mode skips this step and reuses the plan's `따른 관례`. (See section 3) Even in design mode, if the plan already has `따른 관례` for this definition (when rewriting a definition), do not search from scratch; as in check mode, only open the evidence locations to confirm, and reuse it. Search as below only for conventions the new design needs that are not on that line (e.g. pagination for the first list API).

**Where to look**
- Controllers·routers·handlers, common response classes, global exception handlers (`@ControllerAdvice`, error middleware, etc.)
- API docs (OpenAPI·Swagger config and annotations, `.http` files, Postman collections)
- Callers of the API (frontend API modules, clients in other services)

**What to look for**
- URL: prefix and version (`/api/v1`), resource names (singular/plural, kebab-case, etc.), how actions are expressed
- Method use: whether updates use `PUT`/`PATCH`, how deletion is done
- Request·response: field naming (camelCase, etc.), common response format (`{code, message, data}`, etc.), date·time format and time zone, empty-value representation (`null` / omitted / empty array)
- Success status codes: `200`/`201` on create, `204` for responses without a body
- Errors: error response format, error code scheme, per-field message format for validation errors
- Lists: pagination (page/size, offset/limit, cursor) and response metadata, notation of sort·filter parameters
- Authentication·authorization: method (session, JWT, etc.), where permission checks happen (annotation, filter, service)
- Input validation method (Bean Validation, schema validation library, etc.)
- Whether API docs are updated together with the code

If conventions differ, follow the most recent code and the majority. If no convention is found, propose the default commonly used in that framework and use it. In both cases write it in `따른 관례` with evidence (`(기본값)` if no convention was found). This alone is no reason to ask. When to ask follows `미정 사항` in `4. 결과 형식`.

## 2. Design mode (`설계 모드`)

If the plan (or conversation) has a `### DB 변경` definition, **read it first.** Match response fields' type·nullability·length to the column definitions. If the DB also changes but there is no definition yet, tell the caller to do `workflow:db-design` first.

Decide from the requirements (and the chosen design option) in the order below. Do only the steps relevant to the change. (E.g. adding one field to an existing endpoint's response: only 4·8·10)

1. **Endpoint list**: method, URL, description, new/changed/removed
2. **Authentication·authorization**: who can call it. Whether it handles only the caller's own data, whether there are role restrictions, where the check happens
3. **Request**: for each path·query·body field, type, required or not, validation rules (length, range, format, allowed values)
4. **Response**: success status code and response schema. Make sure sensitive fields (passwords, internal identifiers, personal information) are not exposed
5. **Errors**: status code, error code, condition. Cover at least validation failure, unauthenticated, forbidden, not found, and business-rule violation (conflict)
6. **List APIs**: pagination, sorting, filters, maximum count
7. **Idempotency·concurrency**: is it safe if the same request arrives twice (retry, double click)? Handling of concurrent updates (optimistic locking, etc.)
8. **Backward compatibility** (when changing an existing API)
   - Compatible changes: adding response fields, adding optional request fields
   - Incompatible changes: removing·renaming·retyping fields, adding required request fields, changing URL·method·status code·error code
   - Conditional: stricter request validation (length·format·range·allowed values narrow, so requests that used to pass are now rejected with an existing or new error code), adding a new status code·error code. Judge per caller.
     - Compatible: the caller does not send requests that would now be rejected (e.g. it already does the same validation) / it shows the rejection response to the user the same way as other errors (existing code or new code)
     - Incompatible: the caller cannot handle that response (branches only on specific codes, takes the next action assuming success) / a client that is not updated right away (app, external system) automatically sends requests that would now be rejected
     - Write the evidence for the judgment (caller location) in the `하위 호환` cell or the notes
     - If callers outside the repository (other services, apps, external systems) cannot be checked, judge by callers inside the repository and append `(외부 호출부 미확인)`. Also return this mark as a risk candidate
   - If incompatible or conditional, find and list every place that calls the API, and decide among adding a new version / a parallel-run period / simultaneous deployment
   - If incompatible, decide when and how to notify the callers (other teams, external clients, clients like apps that are not updated right away)
9. **Performance**: response size, N+1 queries, whether heavy queries need caching·async
10. **Affected code**: controllers·services·DTOs, callers (frontend, other services), API docs, tests

**What to return**
- A `### API 변경` draft (result format below)
- The list of undecided items
- Work item candidates: split by endpoint, and also give caller fixes·API doc updates as items. Do not give tests as separate items; put them in the item that implements that endpoint. (`workflow-plan`'s `테스트 위치` (test placement)) If callers are other services·teams or backward compatibility matters, also give a consumer contract test as an item.
- Completion criteria candidates (normal·error responses checked per endpoint) and risks (backward compatibility, deployment order, notifying callers)

## 3. 점검 모드 (Check mode)

**Do not search for conventions from scratch.** Use the `따른 관례` of the plan's `### API 변경` as the baseline, and only open the evidence locations written there to confirm they are still the same. Search per section 1 only for items with no `따른 관례` (older plans) or whose evidence changed or disappeared. Evidence whose line only shifted because of this work while the content stayed the same (e.g. `login.html:3` → `:4`) is not treated as changed and is not flagged. Do not rewrite line numbers. (Definition tables reflect the time they were written) In a plan check, if `따른 관례` differs from the actual code, flag that too.

The target is set by the argument.
- **Plan check** (`점검 계획`): compare the plan's `### API 변경` with the requirements and the current code. Look at every row of the table below except `구현 일치`.
- **Implementation check** (`점검 구현`): compare the implemented controllers·DTOs·exception handling with the plan's `### API 변경`. Look only at the `관례` and `구현 일치` rows. If the caller tells you the work item, look only at the definitions that item covers, and do not flag definitions not yet implemented.

| 점검 | What to look at |
|------|-------|
| 정의 누락 | The plan changes an API but has no `### API 변경`. An endpoint the requirements need is not in the table |
| 관례 | URL, field naming, response format, status codes, pagination differ from `따른 관례` |
| 요청·응답 | Required-ness·validation rules are missing. Response fields do not match the columns of `### DB 변경`. Sensitive fields are exposed |
| 오류 | Error codes and conditions are missing. Any of validation failure·forbidden·not found is missing |
| 인증·권한 | Permissions are not decided. The own-data check is missing |
| 하위 호환 | An incompatible change has no callers, handling approach or caller notification. Stricter request validation or a new status·error code is marked `호환` without evidence (caller location) |
| 멱등성·동시성 | No handling of duplicate requests·concurrent updates |
| 검증 가능성 | URL·method·status code are not specific enough to use as expected values of a usecase `network` step |
| 작업항목 연결 | Some endpoints in the table are not covered by any work item. There are no caller·doc fix items |
| 구현 일치 (구현 점검) | URL·method·authentication·authorization·request/response fields·validation rules·status codes·error codes differ from the table. There are endpoints not in the table |

**What to return**: the list of findings and the undecided items. If there are no findings, `지적 없음`.

```markdown
| # | 점검 | 심각도 | 지적 | 근거 | 제안 |
|---|------|--------|------|------|------|
| 1 | 오류 | 중간 | 잠긴 계정으로 로그인할 때의 오류 코드가 없다 | `### API 변경` 1번 | `423 ACCOUNT_LOCKED` 추가 |
```

Severity (`심각도`): `높음` (security problem, existing callers break) / `중간` (missing error handling·validation) / `낮음` (convention·notation)

## 4. 결과 형식 (Result format)

### `### API 변경` (subsection under the plan's `4. 영향 범위`)

Write the section title exactly as `### API 변경`. Other commands find it by this title.

**Fit it to the size of the change.** The example below is the format for the largest case.
- Leave out tables·lines that do not apply; do not leave empty tables.
- For new endpoints, write all of the request·response·error tables. For changes to existing endpoints, put only the changed fields·codes in the tables.
- Include a `sequenceDiagram` only when the flow spans several calls·services.
- Do not shorten `따른 관례`. Write every convention used in this design with its evidence (`path:line`, or `(기본값)` if it is a default). Write things you looked for but did not find as `<항목> 없음 (찾은 범위)`. (E.g. `API 문서 없음 (OpenAPI·.http 파일 없음)`) Check mode reuses this line.

```markdown
### API 변경

- 따른 관례: 접두어 `/api/v1`, 공통 응답 `{code, message, data}`, 오류는 `GlobalExceptionHandler` (`GlobalExceptionHandler.java:20`)

| # | 구분 | 메서드 | URL | 설명 | 인증·권한 | 하위 호환 |
|---|------|--------|-----|------|-----------|-----------|
| 1 | 변경 | POST | `/api/v1/auth/login` | 로그인 (실패 횟수 제한 추가) | 없음 | 조건부 → 비호환 (423 추가, `auth.ts:31`이 처리 못 함) |
| 2 | 신규 | POST | `/api/v1/admin/members/{id}/unlock` | 계정 잠금 해제 | ADMIN | - |

#### 1. POST `/api/v1/auth/login`

**요청**
| 위치 | 필드 | 타입 | 필수 | 검증 | 설명 |
|------|------|------|------|------|------|
| body | loginId | string | Y | 4~20자 | 아이디 |
| body | password | string | Y | 8~64자 | 비밀번호 |

**응답 (200)**
| 필드 | 타입 | NULL | 설명 |
|------|------|------|------|
| data.accessToken | string | N | 접근 토큰 |

**오류**
| 상태 | 오류 코드 | 조건 |
|------|-----------|------|
| 400 | VALIDATION_ERROR | 필수 값 누락, 형식 오류 |
| 401 | LOGIN_FAILED | 아이디 또는 비밀번호 불일치 (남은 횟수 포함) |
| 423 | ACCOUNT_LOCKED | 5회 실패로 잠긴 계정 |

- 비고: 멱등하지 않음(실패 횟수 증가). 기존 클라이언트는 423을 모르므로 호출부 `auth.ts:31` 수정 필요
```

- If call order matters (authentication flow, calls across several services), also include a Mermaid `sequenceDiagram`.
- For changed endpoints, mark the changed fields·codes with `(추가)`, `(변경: 이전 → 이후)`, `(삭제)`.

### 미정 사항

Include only things that cannot be decided from code·requirements·conventions (or defaults) and that fall under one of the following. Do not include things that conventions or defaults can decide, like field names·URL notation.
- Hard to reverse: changing the URL·fields·status codes·error codes of an API already in use (breaking backward compatibility)
- A business rule: who can call it (authorization), how to handle duplicate requests, maximum list count·query period cap
  - Include a maximum count·period cap only when there are external callers or user input determines the query range. A defensive cap on an API called only by screens inside the repository with a fixed range (one day, one page, etc.) is set by default to fit that range.
- Affects other teams·systems: APIs called by other teams·external clients
- No convention exists, so this plan would set a project-wide format for the first time (common response format, error format, pagination method): bundle into one question

Write them so the calling command can turn them into questions as-is. Put the recommended option first.
Do not copy this list into the plan. Reflect answered items in the definition; only for items the user deferred does the calling command leave `(미결)` at the relevant place in the definition. (Because `workflow-do` looks for `미정`·`(미결)` marks in the plan and asks again)

```markdown
- [POST /api/v1/auth/login 오류] 잠긴 계정의 상태 코드가 정해지지 않았다 — 후보: 423(추천, 잠김을 구분) / 401(기존 클라이언트 수정 불필요)
```

## 5. Next steps (`이어서 할 일`)

- If a command called this skill, take the result above and **return to that command's next step and continue.** The work does not end with this skill.
- If called without a command, show the result and undecided items in the conversation. To reflect them in a plan, tell the user to use `/workflow:workflow-plan` or `/workflow:workflow-plan-review`.
