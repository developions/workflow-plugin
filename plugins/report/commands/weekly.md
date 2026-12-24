---
description: 그 날짜가 속한 주(월~금, 주말 작업 포함)의 일일 업무보고와 Claude Code 세션 기록으로 주간 업무보고를 써서 ~/.claude/reports/weekly/YYMMDD.md(월요일)에 저장한다
argument-hint: "[YYYY-MM-DD | YYMMDD | 지난주]"
disable-model-invocation: true
---

# report:weekly

Writes a weekly work report (주간 업무보고) for the week that contains the given date. It uses the daily reports in `~/.claude/reports/daily/` and, for days that have none, extracts the Claude Code session logs with this plugin's `scripts/extract.mjs`, the same way `/report:daily` does.

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: questions, notices and the final report.
- **The report file is Korean**, in the format below.

## Input

```
$ARGUMENTS
```

## Steps

1. **Decide the week.**
   - Date: empty → today; `지난주` → today minus 7 days; `YYYY-MM-DD` as is; `YYMMDD` → `20YY-MM-DD`. Anything else: tell the user the accepted forms and end.
   - Look up today with the Bash tool (`date '+%Y-%m-%d'`) or PowerShell (`Get-Date -Format 'yyyy-MM-dd'`); do not guess it.
   - The week is Monday to Sunday containing that date. Compute the seven dates with a command, not by hand (e.g. `node -e` with the local date, or PowerShell `Get-Date`).
2. **Check Node.js.** Run `node --version`. If it is missing or below 18, tell the user that the report plugin needs Node.js 18 or later (https://nodejs.org) and end. (Skip this check if all seven days have a daily file.)
3. **Collect each day**, in date order:
   - **Monday–Friday**: if `~/.claude/reports/daily/<YYMMDD>.md` exists, read it (source `일일 파일`). Otherwise run the extractor for that date (source `새로 추출`). Do not create daily files here.
   - **Saturday·Sunday**: the same, a daily file first. If there is none, run the extractor and include the day only if `projects` is not empty.
   - Extractor: `node "${CLAUDE_PLUGIN_ROOT}/scripts/extract.mjs" --date <YYYY-MM-DD> > "<scratchpad>/report-<YYYY-MM-DD>.json"` (scratchpad or a temp folder, never a repository). If `${CLAUDE_PLUGIN_ROOT}` is unexpanded, use the plugin directory that contains this document. The JSON shape is in step 3 of `${CLAUDE_PLUGIN_ROOT}/commands/daily.md`; Read that file once if you have not.
   - **Clean up**: Delete the extracted JSON (`<scratchpad>/report-<YYYY-MM-DD>.json`, exactly the files this run created) once the report is written, and also when the run ends without writing one. It holds the week's prompts and answers, so do not leave it behind.
   - Exit code 1 or 2 from the extractor: show its stderr (`report extract: …`) and end without writing.
   - A day with `projects` empty and no daily file is `기록 없음`. Session logs are deleted after `cleanupPeriodDays` (30 days by default), so past weeks may have no records.
4. **Nothing at all.** If every day is `기록 없음`, do not create a file; say so (mention the retention period if the week is more than 30 days ago) and end.
5. **Existing file.** The target is `~/.claude/reports/weekly/<YYMMDD of Monday>.md`. If it exists, ask with AskUserQuestion: `<파일>이 이미 있습니다. 어떻게 할까요?` with options `백업 후 새로 작성 (Recommended)` (rename it to `<YYMMDD>.md.bak`, overwriting an older `.bak`) / `중단`. If AskUserQuestion is unavailable, end without writing and say the file already exists.
6. **Write the report** to the target (create `~/.claude/reports/weekly/` if missing) in the format below.
7. **Report in the conversation** (Korean): the file path, the 금주 실적 grouped by project the same way as step 7 of `daily.md` (project name on its own line, one line per unit under it), that sections 3·4 are drafts to check, and the per-day sources (일일 파일·새로 추출·기록 없음). If any extraction had `config.created` true, say a default config was created at `config.path`.

## Report format

```markdown
# 주간 업무보고 — YYYY-MM-DD ~ YYYY-MM-DD

## 1. 금주 실적
### <repo_name>
- [완료] <업무 단위 이름> (MM-DD~MM-DD, 커밋 n건)
  - <이번 주 주요 업무 1, 명사형 종결>
  - <주요 업무 2>
- [진행] <업무 단위 이름> (MM-DD~MM-DD, 커밋 n건)
  - <주요 업무>
  - <현재 상태 (진행률 등)>
- [조사] <업무 단위 이름> (MM-DD)
  - <검토·분석 결과의 요지>

## 2. 진행 중 · 미결
### <repo_name>
- <업무 단위 이름> — <남은 일의 요지> (<작업계획서·로드맵이 있으면 마지막 날 기준 진행률>)

## 3. 차주 계획 (초안)
- <2절에서 이어질 일>

## 4. 이슈 · 협의 필요 (초안)
- <막혔거나 결정을 기다리는 일. 없으면 `없음`>

<details><summary>참고: 날짜별 출처</summary>

| 날짜 | 출처 | 세션 | 커밋 |
|------|------|------|------|
| MM-DD (월) | 일일 파일 | 5 | 3 |
| MM-DD (화) | 새로 추출 | 2 | 0 |
| MM-DD (수) | 기록 없음 | - | - |

</details>
```

- The header range is Monday ~ Friday, or Monday ~ Sunday when a weekend day is included.
- For days taken from a daily file, the session·commit counts come from its `참고` summary line; if it has none, write `-`.

## Writing rules

- The same rules as `## Writing rules` in `${CLAUDE_PLUGIN_ROOT}/commands/daily.md` (facts only in sections 1·2, **large work units only**, tags per unit, 개조식 명사형 종결, no raw copies, no secrets or customer data, sections 3·4 marked `(초안)`), plus:
- **Large work units across the week**, not by day: under each project, usually 1–4 lines and at most 5. The same unit on several days (the same roadmap, plan, work branch or task name in the daily files' lines and the extractions) is one unit line. Under it, 2–5 indented sub-bullets name the week's main tasks (주요 업무) and results, merging the daily files' sub-bullets of that unit into week-level outcomes (the same rule as daily, including its strict **Never in section 1** list: no plan·review·simplify·code-review·DoD·commit·push·merge·MR sub-bullets; pending MR·push·merge state goes only into section 2). For a `[진행]` unit, the last sub-bullet may give its current state. A unit that went `[진행]` → `[완료]` during the week is one `[완료]` unit. No deeper levels.
- **Evidence**: end each unit line (not the sub-bullets) with the date span of the unit and its commit count for the week, `(MM-DD~MM-DD, 커밋 n건)`. Sum the counts of the daily unit lines and extractions for that unit (an older daily file that lists commit hashes instead of a count: count the hashes). If some day's count for the unit cannot be told, leave `커밋 n건` out rather than guessing. One day only: `(MM-DD, …)`.
- **Projects**: the same rule as daily: one `###` block per `repo_name` (same name merged, different names separate), with the units directly under it.
- **Section 2** follows the same units: one line per unfinished unit with what remains and its progress on the last day; do not list each open plan item.
- Section 2 uses the state on the last day that has records (later daily files and extractions override earlier ones).
- Section 3 starts from the unfinished items in section 2 and the daily files' `명일 계획` of the last working day, rewritten for next week.
