# workflow-do — roadmap task plans

Part of the `workflow-do` command (`commands/workflow-do.md`), split out because it is needed only for a roadmap task plan (the path under `### 요구사항 문서` is a task file under `ai-work/roadmaps/`). Read it only at that point. Paths written `${CLAUDE_PLUGIN_ROOT}/…` in this file are not expanded: use the plugin root that the paths in `workflow-do.md` expanded to (two folders above this file). The `## Language` rules, absolute rules and commit rules of `workflow-do.md` apply as is. Section names below (`Input`, `Preparation step N`, `Commit rules`, `Stop`, sub-step N of step 2, wrap-up item N, etc.) refer to `workflow-do.md` and to the other files in this folder.

## Roadmap prerequisite check (Preparation step 4)

- **Roadmap prerequisite check**: if this is a roadmap task plan (the `로드맵 갱신` judgment of wrap-up item 1) and the run scope has work items that are not `[V]`, read this task's `선행` in the README's `2. 업무 목록`. If any prerequisite task is not `완료`, ask with AskUserQuestion before starting implementation. Reflecting additional instructions into the plan (task-file reflection, etc.) is unrelated to prerequisites, so ask after finishing that.
  - In the question body, write that prerequisite task and its status, and what this plan uses from that task (`이 업무가 기대는 것` of the task file, assumptions in `7. 리스크 및 고려사항`). The options are `중단 — 선행 업무부터 (Recommended)` / `그대로 진행`.
  - If `중단`, end per **Stop** in Absolute rules. The plan edits made earlier (task-file reflection, etc.) remain and are committed in wrap-up. In the completion report, say to do the prerequisite task first and point to `/workflow:workflow-roadmap @<README>` (its status view gives the next command). The reflection command in `workflow-roadmap`'s status view is given without looking at prerequisites, so it must be possible to only reflect and stop here.
  - If this plan's `2. 결정 사항` has a `do · 준비` row that chose `그대로 진행` for the same prerequisite task, do not ask again. `그대로 진행` in `workflow-plan` (`plan · 로드맵`) is an answer to write the plan first, so do not treat it as an answer for starting implementation.

## Roadmap promise (verification, sub-step 3 of step 2)

- **Roadmap promise**: in a roadmap task plan, if this item created or changed a file whose line in `4. 영향 범위` ends with `(로드맵 약속: <제공하는 것> — <정한 이름>)`, check that the written name (module·function·middleware·session value·config value, etc.) exists in the implementation exactly as named and is exposed so other modules can use it (export, registration location). If a definition table row is the promise, the definition comparison of sub-step 3 of step 2 covers it. Other tasks use this name, so if it differs, fix the implementation to match the name, as when it differs from a definition; if the name must change, confirm with AskUserQuestion, then also edit the impact-scope line and write in the completion report that a roadmap promise changed. (The same notice as `로드맵 약속에 닿는 변경` in `workflow-plan-review`'s completion report.)
  - If a name written on a promise line is defined not in that line's file but in another file (e.g. the cookie `sid` written in the promise of the session module's line is issued by the login route), check that name in the item that creates or changes the file that actually defines it. In the item that creates the promise line's file, check only the names in that file.
  - For checked items, append `약속 대조: <이름…> 일치` to the end of the `항목` history row. If you fixed it, `약속 대조: <이름> 구현을 약속에 맞춤`; if you changed the name, `약속 대조: <이전 이름> → <새 이름> (결정 #n)`. The completion report and the next run learn from this row which names were already checked.

## `로드맵 갱신` (wrap-up item 1)

- **`로드맵 갱신`** (roadmap update): if the path in the plan's `### 요구사항 문서` is a task file under `ai-work/roadmaps/`, the plan is a roadmap task plan. In the `로드맵` README of that task file's top table, find this task's row (the row whose `계획서` cell is this plan).
  - If the settled 작업상태 is `완료` but the row's `상태` is not `완료`, change it to `완료`; if it is not `완료` but the row is `완료`, change it to `진행`. If they match, do not edit.
  - If you change it, fix the top table (작업상태·전체진행률·최종 갱신) per the README's `로드맵 관리 규칙`, and record in `5. 작업 이력` with 구분 `업무 완료` or `업무 진행`, like `<번호> 완료 — <계획서 경로>`.
  - If the README is not in the working tree, or the `계획서` cell is not this plan (changed to another plan), do not edit; write it in the completion report.
  - Put the edited README in the wrap-up commit decided in item 2. (Staging target of `Commit rules`)
