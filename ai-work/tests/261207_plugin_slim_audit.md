# 플러그인 경량화 점검 — 쓰지 않아도 되는 내용 찾기 (1.25.1)

| 항목 | 내용 |
|------|------|
| 일시 | 2026-12-07 |
| 목적 | 플러그인 지시문에서 쓰지 않아도 되는 문장·불필요한 내용을 찾는다 (후보 찾기까지, 고치지 않음) |
| 대상 | `plugins/workflow`의 commands 8, agents 2, skills 4, references 7, templates, scripts, hooks. 실행 때 실리는 지시문 합계 약 731KB(1.26.0, init rules 템플릿 48KB 제외) |
| 방법 | 파일을 나눠 전부 읽고 분류 → 사실 확인이 되는 항목은 Grep·`git log -S`·CHANGELOG로 대조. 파일 사이 겹침은 스크립트로 잼(똑같은 줄 6KB, 6낱말 묶음이 절반 이상 겹치는 문장은 커맨드별 6~14%) |
| 줄 번호 | **1.25.1 기준.** 점검 도중 1.26.0(`feat/auto-mode`)이 커밋돼 `Auto mode` 줄이 한 줄씩 들어갔다. 그 줄 뒤로는 +1 한다: do L66, plan-review L40, plan L41, usecase-do L62, usecase-plan L42 |
| 크기 | `sed -n 'A,Bp' \| wc -c` 바이트. 줄 일부만 해당하면 어림(약) |

`확인함`은 원문·Grep으로 직접 대조한 것이다. 표시가 없는 것은 파일을 읽은 판단이고 크기는 어림이다.

## 1. 결론

1. **그냥 지워도 되는 것은 약 40KB(지시문의 5~6%)다.** 틀린 참조, 고치는 사람만 보는 메모, 같은 말 반복이다. 동작은 바뀌지 않는다. (A·B·C)
2. **사용자가 정해야 지울 수 있는 것이 약 25KB다.** 옛 형식 계획서 지원(약 11KB), Bash 도구 없는 환경 문단(약 9~10KB, 9개 파일에 같은 글), rules 템플릿의 출처 표기(약 5KB). (D)
3. **가장 큰 것은 삭제가 아니라 구조다.** 한 실행에서 타지 않는 분기가 본문에 통째로 실린다. `workflow-roadmap`은 현황 실행에서 89KB 중 64KB(72%)를 쓰지 않는다. 드문 경로를 `references/`로 옮기면 커맨드마다 15~40KB가 준다. 다만 Read 한 번이 턴 하나라서 작은 조각은 옮기면 손해다. (E)
4. **돈으로는 크지 않다.** 비용 측정(`261207_do_cost_breakdown.md`) 기준으로 본문 30KB를 줄이면 do 한 번에 약 $0.08(Sonnet, 5% 안팎)이다. 시간은 거의 그대로다. 비용의 큰 축은 턴 수다. 경량화의 실익은 비용보다 지시문을 고칠 때 맞춰야 할 곳이 주는 것, 규칙끼리 어긋나는 일이 주는 것에 있다.

## 2. A — 틀렸거나 닿지 않는 내용 (바로 고쳐도 되는 것)

| # | 위치 | 내용 | 근거 |
|---|------|------|------|
| A1 | `skills/codex-review/prompts/plan-review.md` L3~4 | Codex에 "`## 리뷰 관점` 절"을 기준으로 주는데 커맨드 제목은 1.20.0부터 `## Review viewpoints`다. Codex가 없는 절 이름을 받는다 | 확인함 (Grep: `리뷰 관점`은 이 두 줄에만) |
| A2 | `workflow-plan-review.md` L46·L88, `codex-review/SKILL.md` L67 | "4단계의 `묻지 않는 것`", "`답이 하나뿐인 것`"을 가리키는데 4단계에 그 이름이 없다. 같은 목록을 두 이름으로 부른다 | 확인함 |
| A3 | `workflow-roadmap.md` L218·L256·L264 | `다음 커맨드 정하기`(status 쪽 제목은 `Decide the next command`), `입력이 분할을 지정했을 때`, `템플릿의 주석은 모두 지운다` — 가리키는 한글 이름이 어디에도 없다 | 확인함 (각각 그 한 줄에만 나옴) |
| A4 | `workflow-plan.md` L374 | "`진행 관리 규칙` block: insert it as is" — 1.23.0부터 모델은 블록을 쓰지 않고 `<!-- 규칙 블록 -->` 한 줄만 쓴다(L322). 서로 어긋난다 (216B) | 확인함 |
| A5 | `workflow-plan.md` L277 | 불릿 두 개가 한 줄에 붙어 있다 (`…definitions.- If the behavior…`) | 확인함 |
| A6 | `workflow-plan.md` L392 | 예시 `설계안 비교를 생략 \| 4단계 생략` — 설계안 비교는 3단계다 | agent가 `git log -S`로 확인 |
| A7 | `workflow-init`·`workflow-roadmap`·`workflow-usecase-plan`·`workflow-status`의 Language 절 | "Results of called skills (`/simplify`, `/code-review`, etc.)…", "Code, code comments and identifiers follow…" — 이 커맨드들은 그 skill을 부르지 않고 코드를 쓰지 않는다. 공통 절에서 복사된 문장 (커맨드당 110~270B) | 확인함 (`simplify`는 그 줄에만) |
| A8 | `references/workflow-do/*.md` 머리말(L3) 7개 | "Paths written `${CLAUDE_PLUGIN_ROOT}/…` in this file are not expanded…" — `parallel-group.md`를 뺀 6개 파일에는 그런 경로가 없다. 머리말 전체(각 630~780B)를 200B쯤으로 줄일 수 있다 (합 약 3KB) | 확인함 (파일당 그 문장 1건뿐) |
| A9 | `agents/usecase-runner.md` L29·L51~53·L148 외, `workflow-usecase-do.md` L185·L196·L198 일부 | `실행하지 않을 단계` 처리 규칙 — 커맨드가 그런 UC를 시작하지 않으므로(L131·L186, 1.17.0 UR-03) runner가 그 입력을 받을 일이 없다 (runner 약 1.45KB × UC 수, 커맨드 약 0.4KB). 마지막 안전판으로 남긴 것일 수 있어 **지우기 전 확인 필요** | 확인함 (문서상 도달 불가) |
| A10 | `references/workflow-do/parallel-group.md` L33·L17, `workflow-usecase-do.md` L185·L196 | `뒤 항목에 맡긴 테스트`(do에 없는 이름), agent 파일의 `입력` 절(제목은 `## Input`, 한글 별칭 없음) | 확인함 |
| A11 | `references/workflow-do/parallel-group.md` L10·L15 뒷부분 | "`workflow-plan`의 `복잡도` 기준으로 판단"(do 컨텍스트에 그 기준이 없다), 규칙 블록에 병렬 줄이 없으면 넣는 분기(형식 판정이 먼저 블록을 통째로 바꾼다) (약 450B) | agent 확인 |
| A12 | `scripts/plan-mark.sh` L76 | awk `function trim` — 정의만 있고 호출이 없다 | 확인함 |
| A13 | `agents/usecase-runner.md` L150 ↔ L24·L71 | 결과 형식은 `스크린샷 경로 방식: 상대 \| 절대`인데 입력에는 `옮김`도 있다 | agent 확인 |
| A14 | `templates/plan-template.md` L42 ↔ `workflow-plan.md` L38 | 템플릿은 `(미결)`, 커맨드는 `(미결: 결정 #n)`만 쓰라고 한다 | agent 확인 |
| A15 | `workflow-usecase-plan.md` (계획서 찾기) | 다른 두 곳(`plan-location.md`, `workflow-plan-review.md` L115)에 있는 "찾은 브랜치가 현재 브랜치뿐이면 `git pull --ff-only`" 분기가 없다. 누락인지 의도인지 **확인 필요** | 확인함 (Grep) |

## 3. B — 실행에는 쓰이지 않는 문장 (고치는 사람용 메모)

실행하는 모델은 다른 커맨드 파일을 읽지 않는다. "~와 같은 기준", "하나를 고치면 다른 쪽도"는 README의 유지보수 절로 옮기면 된다. 합 약 9KB(A8 포함 시 12KB).

| # | 파일 | 위치 | 예 | 크기 |
|---|------|------|-----|-----:|
| B1 | `workflow-do.md` | L42 끝, L97, L158, L209, L210, L307, L318 괄호 | "(Same criterion as step 1 of `workflow-plan`)", "If you change one, change the other", "(One skill is about 180 lines…)" | 약 0.9KB |
| B2 | `workflow-plan.md` | L165, L202 일부, L304 일부, L366 뒤, L386 끝, L421·L429 일부 | "Measurement basis: README `병렬 구현 측정`"(README는 설치본에 없다) | 약 0.6KB |
| B3 | `workflow-roadmap.md` | L82, L205, L206, L217, L224 끝, L244, L254, L297, L314, L327 등 / 한글 병기 라벨(L34, L48, L153 등 고정 문자열이 아닌 것) | "(Same criterion as step 1 of `workflow-plan`.", "generating it only costs time" | 약 1.3KB + 0.8KB |
| B4 | `workflow-plan-review.md` | L73, L81, L82, L87, L96, L115, L131, L166, L168, L170, L171, L174, L206, L210, L244 | "(Same criteria as `workflow-do`.)" | 약 0.8KB |
| B5 | `workflow-usecase-do.md` | L30, L61, L117, L140, L164, L266, L268, L270, L276, L295, L297 | "(Same method as Preparation step 2 of `workflow-do`…)" | 약 0.9KB |
| B6 | `workflow-usecase-plan.md` | L26 괄호, L197 끝, L200 중간, L202 일부 | 같음 | 약 0.2KB |
| B7 | `workflow-status.md` | L29, L37 끝, L50, L56 앞, L63 끝, L94, L99, L126 / L64·L66·L90의 사연 괄호 / L88 | "(If you change one, change the other.)", "Without this, settled decisions stay undecided forever…" | 약 1.3KB |
| B8 | `workflow-init.md` | L11과 `(M-22)` 같은 요구사항 번호 표시 18곳, L54·L214·L235·L264, L116 괄호·L123 | 번호가 가리키는 `ai-work/requirements/` 문서는 설치본에 없다 | 약 1.0KB |
| B9 | 설계 skill 3개 | L24 괄호("…fix `workflow-do` too"), L23 괄호 | | 약 0.25KB × 3 |
| B10 | `codex-review/SKILL.md` | L29("Why only for plan reviews: measured…"), L49·L55 괄호 | | 약 0.6KB |
| B11 | `agents/usecase-runner.md` | L10, L34, L59·L123·L125의 사연 괄호 | "`workflow-usecase-do` also follows this file's…" | 약 0.8KB |
| B12 | references | `roadmap.md` L3·L9·L14, `plan-format.md` L12·L5 괄호, `cleanup-review.md` L21·L22 끝 괄호, `parallel-group.md` L16 끝 | | 약 1.2KB |

이유 설명 가운데 **모델이 판단을 넓히는 데 쓰는 것**은 메모가 아니다(7절).

## 4. C — 같은 말 반복

| # | 파일 | 위치 | 무엇과 겹치나 | 크기 |
|---|------|------|--------------|-----:|
| C1 | `workflow-do.md` | L90(커밋 지점 요약), L197·L217 괄호·L230~232, L251, L259~260, L211~212, L267 끝 | 바로 아래 `Commit rules`, `Plan marking`(L82~85), L78, `Auto-commit exceptions`, skill 3절, L127 | 약 3KB |
| C2 | `workflow-plan.md` | L343~356(진행 계산), L375·L376·L385, L368, L388의 다른 커맨드 `단계` 값, L370~371, L117·L121, L405↔L126, L150↔L164, L361, L134↔L275, L205·L269·L277 | 템플릿 `진행 관리 규칙`(7단계에서 읽음), 같은 파일의 앞 규칙 | 약 4.5KB |
| C3 | `templates/plan-template.md` | L90·L95·L102 주석, L70~72 예시 행 | 커맨드 L119·L275·L377 (계획서에는 남지 않는 줄) | 약 1.1KB |
| C4 | `workflow-roadmap.md` | L251·L286·L290·L292·L293·L309·L152(템플릿과 같은 말), L331, L250, L254, L245·L333·L337, L9·L11, L288, L216·L327, L164·L96·L306 | 템플릿, 같은 파일의 앞 규칙 | 약 3.7KB |
| C5 | `workflow-plan-review.md` | L49 끝·L179(스크립트가 출력으로 알려 주는 것), L65·L73·L208, L46·L86·L88·L91·L100 ↔ L157~166, L92 | `plan-progress.sh` 출력, 4단계 목록, 규칙 블록 | 약 1.3KB |
| C6 | `codex-review/SKILL.md` | L35~36·L81~82, L11~23, L74~76↔L78~80 | 커맨드 L134가 이미 확인한 조건, 커맨드 Language | 약 2KB |
| C7 | `workflow-usecase-plan.md` | L217~230(상태 표), L62~64, L370~373, L383·L385·L390·L391, L402~409 꼬리, L120·L199·L208, L261↔L280 등 | 같은 파일 템플릿의 `표기 규칙`(L310~312), 같은 파일의 앞 규칙 | 약 3.2KB |
| C8 | `workflow-usecase-do.md` | L73~84(상태 표), L83·L86·L87·L92, L159·L161·L177·L196·L198·L223("새 브라우저라 console error 0건" 여섯 번), L29(도구 이름 19개), L30 뒤, L127·L133 | 계획서의 `표기 규칙` 블록(L71이 스스로 "Same as…"라고 적음), runner | 약 2.8KB |
| C9 | `agents/usecase-runner.md` | L27, L76·L134·L135, L138 | 같은 파일 | 약 0.45KB |
| C10 | `workflow-status.md`·`workflow-init.md` | status L2(description에 "읽기 전용" 두 번) / init L151·L264, L260 | | 약 0.4KB |
| C11 | 설계 skill 3개 | L176/L189/L193(L35와 같음), db L154·api L167, L39 | 같은 파일 | 약 0.4KB × 3 |
| C12 | references | `cleanup-review.md` L40 앞·L5, `uncommitted-changes.md` L16·L21·L12·L36·L11 꼬리, `parallel-group.md` L5·L15 앞, `plan-location.md` L7·L17, `additional-instruction.md` L27·L30 | `workflow-do.md` 본문 (L148·L174는 글자 그대로) | 약 2.2KB |
| C13 | `agents/item-implementer.md` | L29~31(도구가 5개라 어길 수 없는 금지), L9 뒤·L80 | frontmatter `tools` | 약 0.5KB |
| C14 | 커맨드 5개 (1.26.0) | `Auto mode` 줄 713B가 다섯 파일에 글자까지 같다. 세부는 `references/auto-mode.md`에 있으니 "환경 변수 확인 → `recommended`면 Read" 250B쯤이면 된다 | `references/auto-mode.md` | 약 2.3KB |

## 5. D — 사용자가 정할 것

### D1. 옛 형식 계획서 지원 (약 11KB)

| 묶음 | 위치 | 크기 | 판단 |
|------|------|-----:|------|
| (가) 1.1.0 이전 표 형식 (3칸 결정·2칸 이력·`Base URL` 행) | `plan-format.md` L6~11(+do L45·L47), `workflow-plan-review.md` L105, `workflow-usecase-plan.md` L42~44·L162·L284·L368·L392, `workflow-usecase-do.md` L62~64·L104·L135·L147~150·L160·L183·L185·L290 | 약 5.5KB | 1.0.0과 1.1.0은 같은 날(11-21)이다. 그 하루에 만든 계획서가 아직 진행 중이 아니면 지워도 된다 |
| (나) 1.5.0 이전 커밋 예외 줄 | `workflow-usecase-plan.md` L196, `workflow-usecase-do.md` L114·L264, `plan-format.md` L5 일부 | 약 1.9KB | 11-22 이전 계획서 |
| (다) 표시가 없는 옛 계획서 (`(정의: …)`, `(확인: …)`, 리뷰 권장, 대화 지시 범위, `(결정 #n)` 옛 표기, `(리뷰 기준 <해시>)`) | do L96·L133·L209·L237, status L89·L40·L90, roadmap L193·L210·L221·L224, plan L59, plan-review L64·L73·L177, `additional-instruction.md` L26·L31, `cleanup-review.md` L9 뒤, usecase-do L253, init L250 | 약 4KB | 1.8.0(11-29)·1.19.0(12-02) 이전 계획서. 비용 측정 문서에 11-22 실제 프로젝트(dbstd, 1.4.x) 기록이 있어 남아 있을 수 있다 |

**지우면 안 되는 것**: 규칙 블록 자동 갱신(do L44~48의 블록 비교, plan-review L100, roadmap L169). 옛 형식 처리처럼 보이지만 템플릿 문구를 바꿀 때마다 진행 중 계획서를 묻지 않고 올리는 살아 있는 경로다(1.17.0·1.20.0이 여기에 기댔다). 줄이려면 비교를 스크립트로 넘기는 것(비용 문서 P2)이고, 그러면 do가 매 실행 `plan-template.md` 12KB를 읽는 것도 없어진다.

### D2. Bash 도구가 없는 환경 문단 (약 9~10KB)

`[Console]::OutputEncoding …; powershell … run-bash.ps1 …` 설명이 9개 파일에 거의 글자까지 같다: do L89, plan L360, plan-review L49·L134·L135, roadmap L151·L201, status L54, usecase-do L85, usecase-plan L231, runner L137, init L197~201·L205. 문단이 든 줄만 합쳐 18.6KB, 그중 대체 경로 설명이 약 9~10KB다.

- 지우는 것은 권하지 않는다. 1.19.0(HF-02)에서 Bash 없는 E2E로 시험해 일부러 넣었다.
- **공용 reference 한 곳으로 빼는 것을 권한다.** 본문에는 "Bash 도구가 없으면 `references/no-bash.md`를 Read" 한 줄만 둔다. Bash 도구가 있는 실행(대부분)에서 파일마다 약 0.9KB가 준다. runner는 UC마다 준다.

### D3. 그 밖의 환경 분기

- **AskUserQuestion을 못 쓰는 환경**: 지우지 않는다. `claude -p` 실행(orchestrator, `tools/flow-test`)이 실제로 타고, 1.26.0 자동 진행(`references/auto-mode.md`)이 "AskUserQuestion이 없을 때 멈추는 방식"을 그대로 쓴다. 줄일 수 있는 것은 usecase-do의 되풀이뿐이다(L122·L123·L124·L133·L190·L226이 L40~61 표와 같은 내용, 약 0.6KB. 중간 위험).
- **git 저장소가 아닐 때**: 커맨드마다 0.4~0.5KB로 작다. 그대로 둔다.
- **skill을 쓸 수 없을 때** (`cleanup-review.md` L41~44, 약 1KB): 예외 파일로 옮기는 후보(E8).

### D4. rules 템플릿 (`templates/init/rules/`, 9개 48KB)

사용자 프로젝트에 복사돼 그 프로젝트의 세션마다 실린다. `common.md`(8.0KB)·`git.md`(2.1KB)는 `paths`가 없어 항상 실린다.

| # | 내용 | 크기 | 판단 |
|---|------|-----:|------|
| T1 | 각 파일 `출처:` 줄의 긴 나열을 문서 이름만으로 | 약 −1.9KB | 낮음. 시험은 줄이 있는지만 본다 |
| T2 | "이 파일은 workflow 플러그인이 관리한다…" 문장(192B)이 9개 파일에 같다. `common.md`에만 | 약 −1.5KB | 낮음~중간 |
| T3 | 규칙 줄 끝의 출처 괄호 23곳 (`(공식 샘플 SampleMapper, …)` 등) | 약 −3.0KB | **결정 필요.** 요구사항 M-10·FE 결정 D가 출처 괄호를 요구했다. 출처 표는 README에 있다 |
| T4 | 린터·컴파일러가 잡거나 모델이 기본으로 지키는 규칙 (JAVA-001·003~010·020~028·043·051, REACT-003~005·010·011, MYBATIS-014, TYPESCRIPT-002·004) | 약 −4.1KB | **결정 필요.** 요구사항 R-14가 "도구가 검사하는 규칙도 빼지 않는다"로 정해 두었다 |
| T5 | `common.md` COMMON-030~034(계층과 트랜잭션, Spring 전용인데 항상 실림) | 1.3KB | 결정 필요. ID를 유지한 채 옮길 방법이 마땅치 않다 |
| T6 | 과한 예시(java L16·L24·L35·L37·L60), 메모(java L10 끝, egov L12) | 약 −0.9KB | 낮음 |

템플릿을 고치면 `tv`가 올라 이미 설치한 프로젝트가 다음 init에서 `업데이트` 질문을 받는다.

## 6. E — 구조: 타지 않는 분기를 본문에서 빼기

### 손익 기준 (어림)

reference로 옮기면 그 분기를 탈 때 Read 한 턴이 더 든다. 한 턴은 그때의 컨텍스트 전체(약 120K 토큰)를 한 번 더 읽는다. 본문에 두면 크기 × (cache write 40 + 턴 수)만큼 든다. 40턴 실행으로 따지면:

| 조각 크기 | 옮겨서 이득인 조건 |
|-----------|------------------|
| 1KB 미만 | 6번 중 1번도 안 타는 분기만. 대체로 옮기지 않는다 |
| 3KB | 실행의 절반 미만에서 타는 분기 |
| 6KB 이상 | 3번 중 2번 미만에서 타는 분기 |

Read를 다른 도구 호출과 같은 턴에 묶을 수 있으면(예: 시작할 때 모드를 판정하며 함께 Read) 거의 항상 이득이다.

### 후보 (큰 순서)

| # | 대상 | 옮길 것 | 줄어드는 크기 | 위험 |
|---|------|--------|-------------:|------|
| E1 | `workflow-roadmap.md` | 생성(L77~165, 26.0KB)·수정(L166~195, 8.4KB)·현황(L196~246, 12.9KB)·작성 지침(L247~310, 21.7KB)·분할 기준(L59~76, 5.7KB)을 모드별 reference로. 공통은 14.5KB(16%)뿐이다 | 현황 −62KB, 수정 −26~43KB, 생성 −23KB | 중간. 모드 판정 직후 Read가 빠지면 절차가 통째로 빠진다 |
| E2 | `workflow-do.md` (비용 문서 P4) | 범위 의존성(L28~34, 1.8KB), 남은 항목 없음(L38~41, 0.9KB), 설계 전제 깨짐(L57, 1.0KB), 자동 커밋 예외(L101~106, 3.0KB), 프로젝트 커밋 형식 분류(L121, 1.4KB), 커밋 실패(L124~126, 1.0KB), 브랜치 불일치(L136~145, 2.0KB), 미결 확정의 묻기·고치기(L161~172, 약 4.5KB), 기준 상태 실패 분류(L179~184, 2.3KB), 뒤 항목 테스트(L202~207, 1.3KB), 완료 기준 실패·사람 판단(L243~250, 약 3KB), 미커밋·시작 전 변경 목록(L265~266, 1.7KB), 시작 전 변경이 섞였을 때(L104·L115~116·L147~148, 2.2KB) | 약 −24KB (75KB → 약 51KB) | 중간. 1.22.0에서 같은 방식으로 124→75KB로 줄인 선례가 있다 |
| E3 | `workflow-plan-review.md` | 로드맵 업무 파일 대조(L66~71·L236~237, 4.4KB), 계획서 찾기·브랜치(L25~29·L112~119, 4.0KB), 바뀐 요구사항 문서(L208~214, 3.5KB), 미커밋 계획서 변경(L130~132 외, 3.0KB), 형식 올리기(L100~106, 2.7KB), 정의 다시 쓰기(L82~83, 2.3KB), codex 실행 명령(L134 뒤·L135, 2.0KB), 설계 방향 변경(L181~182, 1.6KB), 브랜치 불일치(L122~127, 1.2KB) | 약 −25KB (74KB → 약 49KB) | 낮음~중간. 로드맵 대조를 옮기면 Codex 프롬프트에도 그 파일을 더해야 한다 |
| E4 | `workflow-plan.md` | `Roadmap tasks`(L43~83, 13.7KB), 미추적 요구사항 문서(L301~309·L331~332, 5.5KB), 병렬 그룹(L137~181, 5.0KB), 기준 브랜치(L191~199, 4.5KB), agent 프롬프트(L216~228·L256, 2.0KB), 커밋 실패(L337~338, 1.4KB) | 약 −32KB (97KB → 약 65KB) | 중간. 본문 12곳이 `Roadmap tasks`의 하위 제목을 이름으로 가리킨다 |
| E5 | `workflow-usecase-do.md` | 확인 필요 처리(L200~214, 5.5KB), 선행 UC 일부 실행(L118~124 외, 2.9KB), 서버 기동·종료(L156~158 외, 2.4KB), 커밋 예외(L268~279 일부, 2.2KB), 선행 UC 미통과(L187~192, 1.9KB), agent 끊김(L216~220, 1.5KB), 추적되는 계정 파일(L141~143, 1.0KB), 준비 중 중단(L112·L115~116, 0.65KB) | 약 −18KB (73KB → 약 55KB) | 중간. 서버를 띄웠으면 마무리에서 끄는 규칙은 본문에 한 줄 남겨야 한다 |
| E6 | `workflow-usecase-plan.md` | 실행 환경 처음 만들기(L66~127, 5.2KB + L129~133 1.3KB), 기존 문서 갱신(L376~393, 3.9KB), 계획서 찾기(L25~28·L139~145, 3.0KB), 커밋 예외(L199~212 일부, 2.3KB) | 약 −15KB (65KB → 약 50KB) | 낮음~중간 |
| E7 | `references/workflow-do/cleanup-review.md` | 예외 경로(시작 전 변경 파일 L10 뒤·L30~31·L37, 충돌 지적 L33~34, 재실행 기준 커밋 L9, skill 없음 L41~44)를 별도 파일로. 일반 경로 8.1KB, 예외 6.9KB | 일반 경로 −5.6KB | 중간. 비용 문서 P5 |
| E8 | `references/workflow-do/additional-instruction.md` | 업무 파일 반영(L6~14·L26·L28·L31)을 별도 파일로. 일반 계획서도 이 파일을 자주 읽는다 | 일반 경로 −5.8KB | 중간 |
| E9 | `agents/usecase-runner.md` | 증적 가림(L103~114, 1.7KB), 정리 대상 없음(L55, 1.4KB), 도구 timeout(L123~126, 1.3KB) | −4.4KB × UC 수 | 중간. agent 안에서 `${CLAUDE_PLUGIN_ROOT}`가 풀리는지 확인하지 못했다. 메인이 절대 경로를 넘겨야 할 수 있다 |
| E10 | 설계 skill 3개 | `## 3. 점검 모드`에서 구현 점검용만 앞쪽 하위 제목으로 모으고 do의 sed 범위를 거기까지로. `### 미정 사항`을 4절 밖으로 | do가 읽는 양 skill당 −1.4~2.2KB(3절), −1.6~2.4KB(4절) | 중간. sed 기준 제목이 바뀐다 |
| E11 | `workflow-status.md` | 로드맵 현황(L92~104, 2.6KB), 원격 전용 계획서(L45~46·L86, 1.0KB), 상세 보기(L130~141, 0.7KB) | 약 −4.3KB (25KB → 약 20KB) | 중간. 모델이 스스로 부르는 skill이기도 하다 |
| E12 | 공용 reference로 합치기 | (가) 계획서 찾기·브랜치 전환: `plan-location.md`를 plan-review·usecase-plan도 읽게 (A15 누락도 함께 풀림). (나) 미추적 요구사항 문서: plan L301~309와 roadmap L133~142가 거의 같은 문장. (다) 형식 올리기: plan-review L100~106과 `plan-format.md`가 사실상 같은 글 | E3·E4·E6에 포함 | 중간. 단계 이름(`do · 브랜치` 등)을 인자로 받게 다시 써야 한다 |

커밋 규칙(do `Commit rules` 11.8KB, plan L326~338, roadmap L311~319, usecase-do L266~280)은 문장이 거의 같지만 **합칠 후보가 아니다.** 실행마다 타는 경로라 공용 파일로 빼도 실리는 양은 같고 Read만 늘어난다.

## 7. 지우면 안 되는 것 (불필요해 보이지만 확인해 보니 필요한 것)

1. **규칙 블록 자동 갱신** (do L44~48, plan-review L100, roadmap L169) — D1 참고.
2. **AskUserQuestion 불가 분기** — `claude -p`와 1.26.0 자동 진행이 쓴다. usecase-do L40~61 표 포함.
3. **`workflow-plan.md` L322~323 `<!-- 규칙 블록 -->` 한 줄만 쓰기** — 모델이 8KB 블록을 생성하지 않게 한다 (1.23.0, plan 232→207초).
4. **`usecase-runner.md` L83~95 `Batching steps`** (3.9KB) — 장황해 보이지만 1.21.0·1.22.0에서 runner 메시지를 40% 줄인 규칙이다. `workflow-usecase-do.md` L196 "This list is complete, so do not Read `usecase-runner.md`"도 같다.
5. **`workflow-plan-review.md` L76·L89·L91** — workflow-plan의 점검 목록을 다시 쓴 것처럼 보이지만 한 줄 요약이고, plan-review와 Codex가 가진 유일한 기준이다.
6. **`cleanup-review.md` L20~21** (지적만 보고·스냅샷) — fork로 돈 skill이 `--fix` 없이 파일을 고친 사례 때문에 넣었다 (1.4.7).
7. **skill L26** ("command read this file directly…"), **skill 3절 첫 문단**("줄만 밀린 근거는 지적하지 않는다") — do가 잘라 읽는 구간이다.
8. **이유를 적은 괄호 가운데 판단 근거인 것** — usecase-do L175("Session cookies are HttpOnly…"), roadmap L202·L307, plan L145·L252, status L56의 `git grep` 설명.
9. **COMMON-002**(규칙 파일을 먼저 읽는다)와 긴 규칙 JAVA-050·JSP-013·EGOV-004·020·MYBATIS-011 — 1.13.0~1.16.0에서 실제 문제로 넣었다.
10. **`workflow-plan.md` L27**(이슈 트래커를 조회하지 않는다)·**L118**(`(기본값)`이어도 묻는 입력 상한) — 템플릿·skill과 겹쳐 보이지만 읽는 시점이 다르다.

## 8. 권하는 순서

| 단계 | 내용 | 줄어드는 크기 | 시험 |
|------|------|-------------:|------|
| 1 | A(틀린 참조·어긋남) 고치기 + B(메모) 삭제 + C(반복) 정리 | 약 40KB | 동작이 바뀌지 않는다. 스크립트 시험과 `flow-test` 한 번이면 된다 |
| 2 | D 결정: 옛 형식 지원을 어디까지 버릴지, Bash 없는 문단을 공용 파일로, rules 템플릿 출처·린터 규칙 | 약 20~25KB | D2는 Bash 없는 E2E(`init-run.sh`)로 다시 본다 |
| 3 | E 구조: E1(roadmap 모드 분리) → E2(do) → E4(plan)·E3(plan-review) → E5·E6(usecase) → E7~E11 | 커맨드마다 −15~40KB, roadmap 현황 −62KB | 커맨드마다 조건부 Read가 빠지지 않는지 시나리오 시험이 필요하다 |

### 덧붙임 (동작이 바뀌는 것이라 후보에 넣지 않음)

- plan-review는 `plan-progress.sh`를 `--fix` 없이 부르고 손으로 고친다(L49·L179). 5단계 반영 뒤의 호출만 `--fix`로 바꾸면 Edit 한 턴과 설명 문장이 준다.
- roadmap 수정 모드는 반영할 업무가 없으면 마지막 줄을 정하려고 현황 2·4단계를 탄다(L335).
- roadmap L223·L224는 미결 판정과 검색 패턴을 "`workflow-status`와 같다"고만 가리킨다. 그 규칙은 이 실행에 실리지 않는다.
- status의 미결 세기(L56~64, 3.7KB)와 do L151~160은 같은 규칙이다. 스크립트로 옮기면 양쪽이 함께 줄지만 새 기능이다.
- README(95KB)·QUICKSTART·CHANGELOG·`tools/`는 실행 때 실리지 않아 이번 점검에서 뺐다.
