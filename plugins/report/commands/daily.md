---
description: 이 PC의 모든 프로젝트의 Claude Code 세션 기록과 그날 git 커밋으로 일일 업무보고를 써서 ~/.claude/reports/daily/YYMMDD.md에 저장한다
argument-hint: "[YYYY-MM-DD | YYMMDD | 어제]"
disable-model-invocation: true
---

# report:daily

Writes a daily work report (일일 업무보고) for one day from the Claude Code session logs of **every project on this PC** (`~/.claude/projects/*/*.jsonl`), with each repository's git commits of that day as supporting evidence. The extraction is done by this plugin's `scripts/extract.mjs`; you write the report from its JSON.

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: questions, notices and the final report.
- **The report file is Korean**, in the format below.

## Input

```
$ARGUMENTS
```

## Steps

1. **Decide the date.** A day is local time 00:00–24:00.
   - Empty → today. `어제` → yesterday. `오늘` → today.
   - `YYYY-MM-DD` as is. `YYMMDD` (6 digits) → `20YY-MM-DD`.
   - Anything else: tell the user the accepted forms and end.
   - Look up today with the Bash tool (`date '+%Y-%m-%d'`) or PowerShell (`Get-Date -Format 'yyyy-MM-dd'`); do not guess it. For `어제`, compute it the same way (`date -d yesterday '+%Y-%m-%d'`, or `(Get-Date).AddDays(-1).ToString('yyyy-MM-dd')`; on macOS `date -v-1d '+%Y-%m-%d'`).
   - Also get the Korean weekday (월·화·수·목·금·토·일) of that date for the title.
2. **Check Node.js.** Run `node --version`. If it is missing or below 18, tell the user that the report plugin needs Node.js 18 or later (https://nodejs.org) and end.
3. **Extract.** Run, writing stdout to a file in the session scratchpad (or a temp folder) and not into any repository:
   `node "${CLAUDE_PLUGIN_ROOT}/scripts/extract.mjs" --date <YYYY-MM-DD> > "<scratchpad>/report-<YYYY-MM-DD>.json"`
   - If `${CLAUDE_PLUGIN_ROOT}` is unexpanded, use the plugin directory that contains this document (`<dir>/../scripts/extract.mjs`).
   - Exit code 1 or 2: show its stderr (`report extract: …`) and end. Do not create a report file.
   - Read the JSON file. (Read it in parts if it is large.)
   - **Clean up**: Delete the extracted JSON (`<scratchpad>/report-<YYYY-MM-DD>.json`, exactly the files this run created) once the report is written, and also when the run ends without writing one. It holds the day's prompts and answers, so do not leave it behind.
   - JSON shape: `date`, `range{from,to}`, `config{path,created,exclude}`, `totals{sessions,prompts,skipped_lines}`, `excluded[{cwd,sessions}]`, `projects[{repo, repo_name, cwd, worktrees?, commits[{hash,time,subject}], commits_note, plans[{path,title,status,progress,open[],as_of}], sessions[{id,cwd,title,entrypoint,git_branch[],first,last,prompts[{time,text,result}],files[],tools{}}]}]`. `result` is the last assistant text after that prompt (cut to 500 chars), or `null` if the session ended without an answer. (An answer that came after midnight is attached to the day of its prompt.) `status`·`progress`·`open` of a plan are its state at the end of that date: `as_of` is `file` when the current file is that state, otherwise the time of the last commit up to that date. If `as_of` is `null`, that state is unknown (the plan changed later and was not committed by then): leave the progress out of the report and do not take it from the current file.
4. **No records.** If `projects` is empty, do not create a file. Tell the user there was no Claude Code session record for that date (and, if `excluded` is not empty, which folders were excluded), and end.
5. **Existing file.** The target is `~/.claude/reports/daily/<YYMMDD>.md` (e.g. `261214.md`). If it exists, ask with AskUserQuestion: `<파일>이 이미 있습니다. 어떻게 할까요?` with options `백업 후 새로 작성 (Recommended)` (rename the existing file to `<YYMMDD>.md.bak`, overwriting an older `.bak`) / `중단`. If AskUserQuestion is unavailable, end without writing and say the file already exists.
6. **Write the report** to the target (create `~/.claude/reports/daily/` if missing) in the format and rules below.
7. **Report in the conversation** (Korean):
   - The file path.
   - The 금일 실적, grouped by project in the same order as the file: the project name (`repo_name`) on its own line, and under it one line per work unit (`[태그] <업무 단위 이름> — <주요 업무 요지 한 줄>`). Do not repeat the project name on each unit line. Example:
     ```
     cpf
       - [진행] 보안 취약점 점검 — 묶음 7 점검(높음 19건), 묶음 3 조치·usecase 71단계 통과
       - [진행] 개인정보 긴급대응 — 인가 누락 URL 조치, 로그 개인정보 축소
     cpf_api
       - [완료] Spring Boot 4.2 업그레이드 — Boot 4.2·Java 21 전환, API 34개 일치
     ```
   - That sections 3·4 are drafts (초안) to be checked and edited before submitting.
   - The excluded folders (`excluded`; if more than 5, the first 5 and the total count) and the config path (`config.path`), with one line that test·temporary folders can be added to `exclude` there.
   - If `config.created` is true: that a default config was created at that path.
   - If `totals.skipped_lines` > 0: that some broken log lines were skipped.

## Report format

Write exactly this structure (Korean template). Omit a `###` project block that has nothing for that section; if a whole section has nothing, write `- 없음`.

```markdown
# 일일 업무보고 — YYYY-MM-DD (요일)

## 1. 금일 실적
### <repo_name>
- [진행] <업무 단위 이름> (커밋 n건)
  - <주요 업무 1, 명사형 종결>
  - <주요 업무 2>
- [완료] <업무 단위 이름> (커밋 n건)
  - <주요 업무>
- [조사] <업무 단위 이름> (세션: <세션 제목>)
  - <검토·분석 결과의 요지>

## 2. 진행 중 · 미결
### <repo_name>
- <업무 단위 이름> — <남은 일의 요지> (<작업계획서·로드맵이 있으면 진행률>)

## 3. 명일 계획 (초안)
- <2절의 남은 항목에서 이어질 일>

## 4. 이슈 · 협의 필요 (초안)
- <세션에서 막혔거나 결정을 기다리는 일. 없으면 `없음`>

<details><summary>참고: 세션 n개 · 요청 n건 · 커밋 n건</summary>

| 프로젝트 | 작업 시간대 | 세션 | 커밋 |
|----------|-------------|------|------|
| <repo_name> | 09:12~18:40 | 4 | 3 |

- 커밋: `<repo_name>` abc1234 HH:MM <제목> …
- 제외한 폴더: n개 (`<config.path>`의 exclude)

</details>
```

## Writing rules

- **Facts only in sections 1·2.** Write only what the sessions (`prompts`, `result`, `files`, `tools`) and `commits`·`plans` support. Do not invent work, causes or outcomes.
- **Tags** (per work unit, see below): `[완료]` the unit was finished that day (its plan done, or the result says so); `[진행]` it continues; `[조사]` analysis·investigation·review without a code change; `[지원]` answering questions, environment·tool setup for others.
- **Large work units only** (업무 단위). Under each project, list only the large units of work of that day, usually 1–3 lines and at most 4. A work unit is what a manager would track as one task: a roadmap or a work plan (`plans[].title`, or the roadmap a plan belongs to), a work branch (`git_branch`), or the session titles that name the same task (the part after a prefix like `main1:`). Steps inside a unit (plan written, review reflected, implementation, simplify·code-review, usecase run, DoD check, merge·push, related questions) are not lines of their own.
  - Several plans of the same roadmap or the same goal (e.g. `묶음 3 조치`·`묶음 7 점검`·`인가 누락 URL 조치` under one security-check roadmap) are one unit; name the unit after the roadmap or goal and list the sub-parts briefly in the result.
  - Small activities that belong to no unit (environment help, a one-off question, a quick review of how to use a tool) are dropped. Keep one only if it took a noticeable share of the day (several sessions or about an hour); then it is a unit of its own (`[지원]` or `[조사]`).
  - Tag a unit by its state at the end of the day: `[완료]` if the unit (its plan, or the whole goal of that day) was finished, `[진행]` if it continues, `[조사]` if it was analysis only. A unit that finished some sub-parts but continues is `[진행]`.
  - **Main tasks (주요 업무)** under each unit: 2–4 indented sub-bullets (1 is fine for a small unit) naming the main pieces of work done in that unit that day and their results, about 50 Korean characters each (e.g. under `Spring Boot 4.2 업그레이드`: `전자정부 프레임워크 의존성 제거`, `Boot 4.2·Java 21·springdoc 전환`, `API 응답 39건 전후 비교 일치`). A main task is a deliverable (a sub-plan or roadmap task done, a feature or fix, a check passed with its numbers), not a process step (see the strict list below). No deeper levels.
  - **Never in section 1 (strict)**: process steps and repository state are not main tasks, even with numbers. Drop any sub-bullet that is about: writing·reviewing a plan or usecase plan, reflecting reviews, simplify, code-review, DoD·completion checks, progress records, commit·push·merge·rebase·branch creation, MR·PR creation or its absence, conflict checks, deployment readiness. If a unit's only work that day was such a step, write one sub-bullet naming the deliverable it was for (e.g. `미사용 페이지 제거 작업계획서`) and nothing more. Pending MR·push·merge state and unchecked environments go **only** into section 2 (or 4 if it needs a decision). Before writing the file, re-read every sub-bullet of section 1 against this list and remove the ones that match.
- **Style**: 개조식, 명사형 종결 (`~ 구현 완료`, `~ 원인 분석`, `~ 검토`). No sentences ending in `~했습니다`.
- **Evidence**: end each unit line in section 1 (not the sub-bullets) with the number of that unit's commits that day, `(커밋 n건)`. If the unit has no commit, write `(세션: <title>)` with one representative session title, or omit the evidence if every title is null. Individual commit hashes go only in the reference block.
- **Section 2** follows the same units: one line per unfinished unit with what remains, and the plan's or roadmap's progress if there is one. Do not list each open plan item; summarize them. Items such as a pending MR or an unchecked environment go into that unit's line.
- **No raw copies**: do not paste prompt or result text at length. Never write secrets, `<민감정보>` placeholders, customer data, personal data or internal URLs with credentials; summarize around them.
- **Projects**: one `###` block per project, named `repo_name`, ordered by amount of work. Projects with the same `repo_name` (e.g. two clones of one repository in different folders) are one block (the extractor lists a commit that is in several clones only once, under the first); projects with different names stay separate even if the names look related (`cpf` and `cpf_api` are two blocks). Sessions in worktrees are already grouped under their repository. The work units of a project are listed directly under its `###` heading; there is no other level between the project and its units.
- **Sections 3·4 are drafts**: keep `(초안)` in the headings. Derive section 3 from unfinished plan items and in-progress work; section 4 only from blockers or pending decisions visible in the sessions.
- **Reference block**: 작업 시간대 is the earliest `first` to the latest `last` of that project's sessions. If `commits_note` is set for a project, write it next to the commit count (e.g. `0 (user.email 없음)`).
