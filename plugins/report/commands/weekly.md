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
2. **Check Node.js.** Run `node --version`. If it is missing or below 18, tell the user that the report plugin needs Node.js 18 or later (https://nodejs.org) and end. (Even when every weekday has a daily file, the weekend still needs the extractor.)
3. **Collect each day**, in date order:
   - **Monday–Friday**: if `~/.claude/reports/daily/<YYMMDD>.md` exists, read it (source `일일 파일`). Otherwise run the extractor for that date (source `새로 추출`). Do not create daily files here.
   - **Saturday·Sunday**: run the extractor; include the day only if `projects` is not empty.
   - Extractor: `node "${CLAUDE_PLUGIN_ROOT}/scripts/extract.mjs" --date <YYYY-MM-DD> > "<scratchpad>/report-<YYYY-MM-DD>.json"` (scratchpad or a temp folder, never a repository). If `${CLAUDE_PLUGIN_ROOT}` is unexpanded, use the plugin directory that contains this document. The JSON shape is described in `/report:daily` step 3: `projects[{repo_name, commits, plans, sessions[{title, prompts[{time,text,result}], files}]}]`, plus `excluded` and `config`.
   - Exit code 1 or 2 from the extractor: show its stderr (`report extract: …`) and end without writing.
   - A day with `projects` empty and no daily file is `기록 없음`. Session logs are deleted after `cleanupPeriodDays` (30 days by default), so past weeks may have no records.
4. **Nothing at all.** If every day is `기록 없음`, do not create a file; say so (mention the retention period if the week is more than 30 days ago) and end.
5. **Existing file.** The target is `~/.claude/reports/weekly/<YYMMDD of Monday>.md`. If it exists, ask with AskUserQuestion: `<파일>이 이미 있습니다. 어떻게 할까요?` with options `백업 후 새로 작성 (Recommended)` (rename it to `<YYMMDD>.md.bak`, overwriting an older `.bak`) / `중단`. If AskUserQuestion is unavailable, end without writing and say the file already exists.
6. **Write the report** to the target (create `~/.claude/reports/weekly/` if missing) in the format below.
7. **Report in the conversation** (Korean): the file path, the 금주 실적 in 3–5 lines, that sections 3·4 are drafts to check, and the per-day sources (일일 파일·새로 추출·기록 없음). If any extraction had `config.created` true, say a default config was created at `config.path`.

## Report format

```markdown
# 주간 업무보고 — YYYY-MM-DD ~ YYYY-MM-DD

## 1. 금주 실적
### <repo_name>
- [완료] <작업 내용, 명사형 종결> (MM-DD~MM-DD)
- [진행] <작업 내용> — <작업계획서 진행률 등 현재 상태>
- [조사] <원인 분석·검토 내용>
- [지원] <문의 대응·환경 지원 등>

## 2. 진행 중 · 미결
### <repo_name>
- <작업계획서 제목 또는 작업> — <마지막 날 기준 상태>
  - 남은 항목: <요지>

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

- The same rules as `/report:daily` (facts only in sections 1·2, tags, 개조식 명사형 종결, no raw copies, no secrets or customer data, sections 3·4 marked `(초안)`), plus:
- **Group by work across the week**, not by day: one line per piece of work, focused on the outcome, with the date span in parentheses. Merge a piece of work that went `[진행]` → `[완료]` during the week into one `[완료]` line.
- Section 2 uses the state on the last day that has records (later daily files and extractions override earlier ones).
- Section 3 starts from the unfinished items in section 2 and the daily files' `명일 계획` of the last working day, rewritten for next week.
