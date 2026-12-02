---
name: db-design
description: 작업계획서의 `DB 변경` 정의(테이블·컬럼·제약·인덱스·마이그레이션)를 설계하거나 점검하는 기준과 형식. workflow 커맨드(workflow-plan, workflow-plan-review, workflow-do)가 DB 스키마가 바뀌는 계획을 다룰 때 부른다. 사용자가 DB 스키마·테이블·인덱스·마이그레이션 설계나 검토를 요청할 때도 쓴다.
argument-hint: "[설계 | 점검 계획 | 점검 구현] [@작업계획서 경로]"
---

# db-design

Criteria and result format for **designing** or **checking** DB schema changes.

## Language

- These instructions are in English, but everything this skill produces — definition tables, findings, questions for the user, text written into the plan — is Korean, using the formats below exactly.
- Strings in backticks below that contain Korean (mode arguments, section titles, field names, check names, markers, result formats) are literal. Search for them and write them exactly as given; never translate them.

## Input

```
$ARGUMENTS
```

- Mode: `설계` (design, default), `점검 계획` (check plan), `점검 구현` (check implementation). With no argument, use `설계`; with only `점검`, use `점검 계획`.
  - `점검 계획`: compare the plan's definition with the requirements and the current schema. (Used by `workflow-plan-review`)
  - `점검 구현`: compare the implementation with the plan's definition. (`workflow-do` does not call this skill; it reads and uses only the `## 3. 점검 모드` section, and reads the `## 4. 결과 형식` section when fixing a definition. If you change either section heading, fix `workflow-do` too)
- If `@path` or a path is given, that work plan (작업계획서) is the target. If the plan was already read in the conversation, do not read it again.
- If a command read this file directly instead of through the Skill tool (the input box above shows its literal, unsubstituted text), the mode is the argument that command would have passed to the Skill tool.

## Scope of this skill

This skill is **criteria**, not a procedure. Use it inside the flow of whoever called it (a command or a user request).

- Do not create or edit files. Do not handle branches·commits. Do not give a completion report.
- Do not connect to a real DB or run migrations.
- **When called by a command**: do not ask the user directly. Collect anything undecided into `미정 사항` and return it. Questions, recording decisions and writing the plan are done by the calling command.
- **When called without a command** (no workflow command in progress in the conversation): only show the result in the conversation. Show the undecided items as a list at the end of the result.

## 1. Finding existing conventions (`기존 관례 찾기`) (design mode)

Before deciding anything new, first find how the current project does it. Write the conventions found, with evidence (`path:line`), into the result's `따른 관례`. Check mode skips this step and reuses the plan's `따른 관례`. (See section 3) Even in design mode, if the plan already has `따른 관례` for this definition (when rewriting a definition), do not search from scratch; as in check mode, only open the evidence locations to confirm, and reuse it. Search as below only for conventions the new design needs that are not on that line (e.g. the PK strategy for the first new table).

**Where to look**
- Migrations: Flyway (`db/migration/V*__*.sql`), Liquibase (changelog), Prisma (`schema.prisma`, `migrations/`), Alembic (`versions/`), Django (`migrations/`), Rails (`db/migrate`), TypeORM·Knex (`migrations/`)
- DDL files (`schema.sql`, etc.), ORM entities·models (JPA `@Entity`, MyBatis mapper XML, etc.)
- DB connection settings (DBMS type and version)

**What to look for**
- DBMS type·version, migration tool and file naming·numbering rules, whether rollback scripts are kept
- Naming: tables (singular/plural, prefix), columns (snake_case, etc.), index·constraint names
- PK strategy: auto-increment / sequence / UUID, column name and type
- Common columns: created·updated timestamps, created·updated by, delete flag (soft delete), version (optimistic locking)
- Type conventions: date·time types and time zone, boolean representation (`Y/N`, `TINYINT(1)`, `BOOLEAN`), money, string lengths, code values (enum / code table / string)
- Whether FK constraints are actually declared (some projects use only logical references), on-delete behavior
- Character set·collation

If conventions differ, follow the most recent migration and the majority. If no convention is found, propose the default commonly used in that DBMS·ORM and use it. In both cases write it in `따른 관례` with evidence (`(기본값)` if no convention was found). This alone is no reason to ask. When to ask follows `미정 사항` in `4. 결과 형식`.

## 2. Design mode (`설계 모드`)

Decide from the requirements (and the chosen design option) in the order below. Do only the steps relevant to the change. (E.g. adding one column to an existing table: only 1·3·6·7)

1. **Data and query patterns**: what is stored? By what conditions is it queried·sorted·aggregated? Expected row count and growth rate? (This is the basis for index and type decisions)
2. **Tables**: decide whether to change an existing table or create a new one. For data with a different lifecycle, a new table is better than continually adding columns to an existing table.
3. **Columns**: name, type, nullability, default, description. Follow the conventions found in `1. 기존 관례 찾기` (including common columns).
4. **Constraints**: PK, FK (referenced target and on-delete behavior), UNIQUE (business no-duplicate conditions), CHECK
5. **Indexes**: derive the indexes needed for each query pattern from step 1.
   - Columns used in WHERE·JOIN·ORDER BY, column order of composite indexes (high-selectivity, equality-condition columns first)
   - Whether an existing index already covers it, and that it is not a duplicate index
   - The cost of adding indexes to write-heavy tables
6. **Migration**
   - File name·number (convention), execution order
   - Rollback method: rollback SQL, or why it cannot be reversed (column drop, data conversion, etc.)
   - Existing data: values for existing rows, the migration (backfill) method, and whether to process in batches when the row count is large
   - Adding a NOT NULL column: give a default, or split into the order `NULL 허용으로 추가 → 값 채우기 → NOT NULL 변경`
   - Locking in production: whether `ALTER` on a large table or index creation blocks writes, and online options
   - Deployment order: does it work even if schema and code do not change at the same moment? Split column drop·rename·type change into `새 구조 추가 → 코드 전환 → 옛 구조 제거`
   - Verification: whether to apply first to an environment with data volume similar to production (staging, etc.) to check duration and locking
   - Rollback criteria: in what situation after applying to roll back (migration failure, mismatched migrated row counts, increased errors in related features, etc.)
7. **Affected code**: entities·models, mappers·queries, repositories, test data (fixture·seed), batches·reports that read this table

**What to return**
- A `### DB 변경` draft (result format below)
- The list of undecided items
- Work item candidates: mark migrations to be split from other items with `(단독 커밋)` attached. Also give migration·rollback verification as items.
- Completion criteria candidates (migration apply·rollback check, existing row count comparison, etc.) and risks (locking, irreversible changes, deployment order, applying to staging first, rollback criteria)

## 3. 점검 모드 (Check mode)

**Do not search for conventions from scratch.** Use the `따른 관례` of the plan's `### DB 변경` as the baseline, and only open the evidence locations written there to confirm they are still the same. Search per section 1 only for items with no `따른 관례` (older plans) or whose evidence changed or disappeared. Evidence whose line only shifted because of this work while the content stayed the same (e.g. `login.html:3` → `:4`) is not treated as changed and is not flagged. Do not rewrite line numbers. (Definition tables reflect the time they were written) In a plan check, if `따른 관례` differs from the actual code, flag that too.

The target is set by the argument.
- **Plan check** (`점검 계획`): compare the plan's `### DB 변경` with the requirements and the current schema. Look at every row of the table below except `구현 일치`.
- **Implementation check** (`점검 구현`): compare the implemented migrations·entities with the plan's `### DB 변경`. Look only at the `관례` and `구현 일치` rows. If the caller tells you the work item, look only at the definitions that item covers, and do not flag definitions not yet implemented.

| 점검 | What to look at |
|------|-------|
| 정의 누락 | The plan changes the DB but has no `### DB 변경`. A table·column the requirements need is not in the table |
| 관례 | Naming, PK, common columns, type representation differ from `따른 관례` |
| 제약 | PK·FK·UNIQUE is missing. Nullability and defaults do not match business rules |
| 인덱스 | No index fits a query pattern. An index duplicates an existing one. An index has no basis |
| 마이그레이션 | No rollback method. No handling of existing data. No locking countermeasure for adding NOT NULL·changing a large table. Deployment order does not match the code |
| 작업항목 연결 | Some changes in the table are not covered by any work item. A migration item lacks `(단독 커밋)` |
| 구현 일치 (구현 점검) | Tables·columns·types·NULL·defaults·constraints·indexes of the migrations·entities differ from the table. There are schema changes not in the table |

**What to return**: the list of findings and the undecided items. If there are no findings, `지적 없음`.

```markdown
| # | 점검 | 심각도 | 지적 | 근거 | 제안 |
|---|------|--------|------|------|------|
| 1 | 인덱스 | 중간 | `login_attempt`를 `member_id`로 조회하는데 인덱스가 없다 | `LoginService.java:42` | `idx_login_attempt_member_id` 추가 |
```

Severity (`심각도`): `높음` (risk of data loss·production outage, irreversible) / `중간` (performance·consistency problem) / `낮음` (convention·notation)

## 4. 결과 형식 (Result format)

### `### DB 변경` (subsection under the plan's `4. 영향 범위`)

Write the section title exactly as `### DB 변경`. Other commands find it by this title.

**Fit it to the size of the change.** The example below is the format for the largest case.
- Leave out tables·lines that do not apply; do not leave empty tables.
- If only a few columns are added·changed in an existing table, write only the `따른 관례` line, that table's change table, and the migration table. Write the DBMS line and the index table only when something in them changes.
- Include an `erDiagram` only when there are two or more new tables related to each other.
- Do not shorten `따른 관례`. Write every convention used in this design with its evidence (`path:line`, or `(기본값)` if it is a default). Write things you looked for but did not find as `<항목> 없음 (찾은 범위)`. (E.g. `롤백 스크립트 없음 (migrations 폴더에 down 파일 없음)`) Check mode reuses this line.

```markdown
### DB 변경

- DBMS / 마이그레이션 도구: MySQL 8 / Flyway (`src/main/resources/db/migration`)
- 따른 관례: snake_case, PK `id BIGINT AUTO_INCREMENT`, 공통 컬럼 `created_at`·`updated_at` (`V12__create_member.sql:3`)

#### 테이블 `login_attempt` (신규)
| 컬럼 | 타입 | NULL | 기본값 | 제약 | 설명 |
|------|------|------|--------|------|------|
| id | BIGINT | N | AUTO_INCREMENT | PK | |
| member_id | BIGINT | N | - | FK → member.id (삭제 시 CASCADE) | 회원 |
| failed_at | DATETIME | N | CURRENT_TIMESTAMP | | 실패 시각 |

| 인덱스 | 컬럼 | 종류 | 근거 (조회 패턴) |
|--------|------|------|------------------|
| idx_login_attempt_member_failed | member_id, failed_at | 일반 | 회원별 최근 실패 조회 |

#### 테이블 `member` (변경)
| 변경 | 컬럼 | 타입 | NULL | 기본값 | 제약 | 설명 |
|------|------|------|------|--------|------|------|
| 추가 | locked_at | DATETIME | Y | NULL | | 잠금 시각. NULL이면 잠기지 않음 |

#### 마이그레이션
| 순서 | 파일 | 내용 | 롤백 | 기존 데이터 | 잠금·배포 주의 |
|------|------|------|------|-------------|----------------|
| 1 | `V13__add_member_locked_at.sql` | member.locked_at 추가 | `ALTER TABLE member DROP COLUMN locked_at` | 기존 행은 NULL | NULL 허용 추가라 잠금 짧음. 코드보다 먼저 배포 |
```

- If there are two or more new tables related to each other, also include a Mermaid `erDiagram`.
- Write the change kind as `추가` / `변경` / `삭제`. For `변경`, write `이전 → 이후` in the description.

### 미정 사항

Include only things that cannot be decided from code·requirements·conventions (or defaults) and that fall under one of the following. Do not include things that conventions or defaults can decide, like naming·type lengths.
- Hard to reverse: dropping·renaming·retyping existing tables·columns, changing·migrating existing data
- A business rule: whether duplicates are allowed (UNIQUE), whether to delete together (FK on-delete behavior), retention period, required or not
  - FK on-delete behavior: for dependent rows that are meaningless without the parent (1:1 state·settings, caches, temporary data used only by the parent), follow the project convention; if there is none, delete-together (CASCADE) is the default, so do not include it. Include only data that may need to remain even if the parent is deleted, like orders·payments·posts·history.
- Affects other teams·systems: batches·reports·other services that read this table
- No convention exists, so this plan would set a project-wide format for the first time (PK strategy, common columns): bundle into one question

Write them so the calling command can turn them into questions as-is. Put the recommended option first.
Do not copy this list into the plan. Reflect answered items in the definition; only for items the user deferred does the calling command leave `(미결)` at the relevant place in the definition. (Because `workflow-do` looks for `미정`·`(미결)` marks in the plan and asks again)

```markdown
- [member.locked_at] 잠금 해제 방식이 정해지지 않았다 — 후보: 시간 경과 후 자동 해제(추천, 운영 부담 없음) / 관리자 수동 해제
```

## 5. Next steps (`이어서 할 일`)

- If a command called this skill, take the result above and **return to that command's next step and continue.** The work does not end with this skill.
- If called without a command, show the result and undecided items in the conversation. To reflect them in a plan, tell the user to use `/workflow:workflow-plan` or `/workflow:workflow-plan-review`.
