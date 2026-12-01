# workflow plan·review·do 보완 요구사항

- 작성: 2026-12-01
- 사용: `/workflow:workflow-plan @ai-work/requirements/workflow-plan-do-fixes.md`
- 근거: [E2E 시험 결과](../tests/261201_flow_e2e_findings.md) 6.1절 F2, 6.2절 F8·F9·F12~F15
- 관계: usecase 쪽 수정은 [workflow-usecase-run-fixes.md](workflow-usecase-run-fixes.md)에서 한다. PD-01은 그 문서의 UR-06과 짝이다.

## 1. 목적

E2E 시험에서 재현되었거나 소스에서 확인된 plan·plan-review·do의 오동작을 고친다. 외부 시스템 무단 조회, 보고 언어 변경, 기본 브랜치 무확인 커밋, 다음 커맨드 순환이 대상이다.

## 2. 요구 항목

- PD-01. **do의 다음 커맨드 순환** (`workflow-do.md:69-71`, `:436-437`):
  - 작업항목은 모두 `[V]`이고 `(확인: usecase)` 기준만 남았을 때, usecase 문서가 있고 그 기준을 매핑하면 usecase-do, 매핑하지 않으면 usecase-plan(기존 문서 갱신)을 안내한다.
  - 남은 항목·기준이 없고 `(미결)`만 남았으면 진행률만 보고하고 끝내지 않는다. 준비 3번(미결 확정)을 하거나, 마지막 줄 규칙에서 이 경우를 빼 자기 자신을 다시 안내하지 않게 한다. (F2, A1 확인)
- PD-02. **이슈 트래커 조회 금지**: plan·plan-review·do의 이슈 규칙과 템플릿 `진행 관리 규칙`에 "상단 표 `이슈`는 커밋을 잇는 키다. 사용자가 시키지 않으면 이슈 트래커(MCP 포함)를 조회하지 않는다"를 넣는다. (F8, E1 재현: plan-review가 Redmine MCP로 `#12` 조회 시도)
- PD-03. **보고 언어**: 모든 workflow 커맨드는 사용자에게 하는 질문과 완료 보고를 한국어 합니다체로 쓴다. 내장 skill(`/simplify`, `/code-review`)의 결과가 영어여도 바꿔 쓴다. agent(`usecase-runner`, `item-implementer`)가 돌려준 결과를 옮길 때도 같다. (F9, E2 재현)
- PD-04. **detached HEAD 계획서의 커밋**: 작업 브랜치가 `해당 없음 (detached HEAD)`인 계획서는 커밋 방식이 `자동`이어도 커밋 시점마다 현재 브랜치를 질문 본문에 적고 묻는다. 기본 브랜치일 때 묻는 규칙이 이 값에는 걸리지 않기 때문이다. (F12, A3 확인)
- PD-05. **review의 원격 브랜치 처리**: `workflow-do.md:19`의 "계획서를 찾은 브랜치가 현재 브랜치뿐이면 `git pull --ff-only 후 진행 (Recommended)` / `중단`" 분기를 plan-review에도 둔다. (F13, A2 확인)
- PD-06. **review의 추적하지 않는 요구사항 문서** (`workflow-plan-review.md:54`, `:62`, 8단계): git이 추적하지 않는 문서에는 `(미커밋 변경 포함)`을 붙이지 않고 `git 추적 안 함` 표기를 유지한다. 머리 줄이 `git 추적 안 함 (민감정보)`인 문서는 review가 커밋하지 않는다. (F14, A4)
- PD-07. **`plan-progress.sh --fix`의 Phase 제목**: 상태 꼬리(`— 대기 (0%)`)가 없는 Phase 제목은 이름을 지우지 않고 끝에 상태를 붙인다. 형식을 알 수 없으면 고치지 않고 출력으로 알린다. `tools/` 아래 시험에 이 경우를 더한다. (F15, A5)

## 3. 정하지 않은 것

- PD-03의 말투(합니다체 / 해요체)와, 커맨드마다 적을지 공통 규칙 한 곳(예: 템플릿 규칙 블록)에 둘지
- PD-04를 do·review 커밋 규칙에서 막을지, plan이 이 경우 커밋 방식을 `확인`으로 쓰게 할지

## 4. 이번에 하지 않는 것

E2E 시험 결과 6.3절 F16~F24(경로 파라미터·가변 문구, 화면 안 모달 구분, network 건수 기준, accounts 뼈대 문구, codex timeout, 커밋 선택지·예시 문구 등)는 agent 정적 점검으로만 나온 것이 대부분이라, Codex 교차 검증으로 실제 문제인 것을 고른 뒤 따로 계획한다.
