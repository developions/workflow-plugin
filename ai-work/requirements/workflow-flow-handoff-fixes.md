# workflow 커맨드 사이 넘겨주기 보완 요구사항

- 작성: 2026-12-01
- 사용: `/workflow:workflow-plan @ai-work/requirements/workflow-flow-handoff-fixes.md`
- 근거: [E2E 시험 결과 2](../tests/261201_flow_e2e_init_findings.md) 2절 P1~P13. 샘플 `C:\intellij\wf-flow-test5\todo`에서 init부터 usecase-do·status까지 실행했고, Codex로 두 번 교차 검증했다.
- 관계: 1.17.0의 [workflow-usecase-run-fixes.md](workflow-usecase-run-fixes.md)·[workflow-plan-do-fixes.md](workflow-plan-do-fixes.md)에서 빠졌거나 그 뒤 새로 드러난 것이다.

## 1. 목적

각 커맨드는 혼자서는 제대로 동작한다. 이 작업은 **커맨드 사이 넘겨주기**를 고친다. init 결과가 실제 작업 브랜치까지 이어지고, Bash 도구가 없는 Windows 세션에서도 같은 절차로 스크립트를 실행하며, 계획이 끝났을 때 사용자 손에 남는 산출물(PR 초안, 다음 커맨드)이 실제 상태와 맞게 한다.

## 2. 정해진 방향

| # | 사항 | 결정 |
|---|------|------|
| A | init 결과의 전달 | init이 만든 커밋이 기본 브랜치에 합쳐지기 전에 plan을 실행하는 흐름을 막지 않는다. 대신 init이 안내하고, plan이 그 상태를 알아보고 추천을 바꾼다. |
| B | bash 찾기 | 스크립트(`plan-progress.sh`, `codex-review/run.sh`)는 bash 스크립트로 둔다. Bash 도구가 없으면 PowerShell에서 Git Bash를 찾는 한 가지 절차를 쓴다. WSL bash(`C:\Windows\System32\bash.exe`, `WindowsApps\bash.exe`)는 쓰지 않는다. |
| C | 범위 | 2절 P1~P13. Codex 지적 중 경계 사례(시험 결과 2절 아래 목록)는 넣지 않는다. |

## 3. 요구 항목

- HF-01. **init → plan 넘겨주기** (P1)
  - init 완료 보고 끝에 마지막 줄 규칙을 둔다. 새 브랜치에 커밋했으면 본문에 "기본 브랜치에 합친 뒤 plan을 시작한다"를 적는다. 다음 커맨드는 `/workflow:workflow-plan <요구사항>`이다.
  - plan 1단계 기준 브랜치 질문: 현재 브랜치에만 있고 기본 브랜치에 합쳐지지 않은 커밋이 init 산출물(`.claude/workflow-init.yaml`, `.claude/rules/workflow/`, CLAUDE.md `## 명령`·`## git`)만 바꾼 것이면, `기본 브랜치 기준`을 고를 때 그 파일이 작업 브랜치에서 빠진다는 것을 질문 본문에 적는다. 추천은 `현재 브랜치 기준`으로 바꾼다. (init 커밋이 PR에 함께 들어간다는 것도 적는다)
  - status: 기록 파일 `.claude/workflow-init.yaml`이 현재 브랜치에 없고 다른 로컬 브랜치에만 있으면 알림 한 줄을 적는다.
  - 확인: init 직후 plan을 추천안대로 실행하면 작업 브랜치에 CLAUDE.md와 규칙 파일이 있다.
- HF-02. **Bash 도구가 없을 때** (P2)
  - `plan-progress.sh`·`run.sh`를 부르는 모든 커맨드가 같은 절차를 가리키게 한다. 절차: Bash 도구가 있으면 그것. 없으면 PowerShell에서 `git --exec-path` 기준 Git 설치 경로의 `bin\bash.exe`(또는 `usr\bin\bash.exe`)를 찾고, 없으면 `Get-Command bash -All` 중 `System32`·`WindowsApps`가 아닌 것을 쓴다. 모두 없으면 지금처럼 `bash 없음` 처리.
  - review의 Codex 단계는 Bash 도구가 없다는 이유만으로 건너뛰지 않는다. 위 절차로도 bash를 찾지 못했을 때만 `Git Bash 없음`으로 건너뛴다.
  - 확인: Bash 도구가 없는 `claude -p` 세션에서 plan·do가 한 번에 스크립트를 실행한다.
- HF-03. **완료 후 PR 초안** (P3): usecase-do가 원본 계획서의 마지막 완료 기준을 반영해 작업상태가 `완료`가 되면, `workflow-do`의 PR 본문 초안 형식으로 초안을 다시 보여 준다. (usecase 결과 줄과 완료 기준 수를 채운다)
- HF-04. **review의 동적 확인** (P4, P6)
  - review는 지적 근거를 소스·문서로 확인한다. 서버·브라우저를 띄우는 동적 확인은 하지 않는다. 소스로 확인할 수 없는 동작은 지적에 `(동작 미확인)`을 붙이고 질문 본문에도 적는다.
  - 확인되지 않은 동작을 전제로 사용자에게 선택을 요구하지 않는다. 전제가 확인되지 않았으면 그 사실을 선택지 설명에 적는다.
- HF-05. **비대화형 review의 Codex** (P5): 비대화형으로 질문 목록을 내고 멈출 때, Codex를 보낼 수 있는 환경(codex 명령 있음, `WORKFLOW_CODEX`가 `off` 아님)이면 질문 목록에 `Codex 교차 리뷰도 보낼지(외부 전송)`를 넣는다. 대화로 명시적 동의를 받으면 그 리뷰에서 보낸다. "추천안대로" 같은 일반 답은 동의로 보지 않는다.
- HF-06. **정리 UC 구조** (P7)
  - usecase-plan: 테스트 데이터 정리는 데이터를 만든 UC별로 정리할 수 있게 쓴다. (UC 끝 `(정리)` 단계, 또는 정리 UC의 단계마다 대상 UC를 적어 그 UC가 실제로 만든 데이터만 지움) 완료 보고의 선행 관계 설명은 문서의 `선행:`과 같게 쓴다.
  - usecase-do: 유형 `정리` UC는 선행 UC가 일부 미통과여도 실행한다. 지울 대상이 화면에 없으면 그 단계는 `[V]`(`→ 실제: 대상 없음`)로 둔다.
- HF-07. **일회성 지시의 범위** (P8): 결정 사항에 대화 지시를 기록할 때 `비고`에 적용 범위(`이번 <커맨드>만` / `이후 계속`)를 적는다. 뒤 커맨드는 `이번 … 만`인 지시를 제약으로 읽지 않는다. 범위를 알 수 없으면 `이번 <커맨드>만`으로 본다.
- HF-08. **usecase 실행 견고성** (P9)
  - runner가 확인 창을 연 채 `확인 필요`로 돌려주면 메인은 console 조회를 답을 받아 창을 닫은 뒤로 미룬다.
  - agent가 결과 없이 끊겨 `[~]` 단계가 남았을 때, 그 단계가 상태를 바꾸는 동작(click·type 제출·dialog accept·upload)이면 다시 실행하기 전에 화면·network로 실행 여부를 확인하고, 구별할 수 없으면 묻는다. (비대화형이면 실행하지 않고 `[ ]`로 둔다)
  - 준비 5번에서 서비스를 띄운 뒤 준비 중 중단하면(다른 서비스 시간 초과 포함) 종료 처리 2의 서버 끄기 규칙을 거친다.
- HF-09. **roadmap·status 판정** (P10)
  - roadmap 현황: `상태`가 `취소`로 시작하는 업무는 계획서 찾기·상태 바로잡기·다음 커맨드 판정에서 뺀다.
  - status·roadmap 회귀: 같은 원본 계획서의 usecase 문서가 여럿이면, 다른 문서의 `5. 작업 이력`에 `이전 문서: <경로>`로 가리켜진 문서는 회귀·다음 커맨드 판정에서 뺀다.
- HF-10. **기준 맞추기** (P11)
  - status의 미결 세기를 do 준비 3번과 같은 표현·섹션으로 맞춘다. (`미정`·`TBD`·`확인 필요`·`결정 필요`·`추후 결정`, 리뷰 조치 `미결`·`보류`)
  - roadmap 다음 커맨드의 usecase 분기를 status와 같은 매핑 대조로 바꾼다.
  - status의 회귀 판정에서 그 UC의 마지막 실행이 `브랜치 불일치`이면 세지 않는다.
  - usecase-do 반영 직전에 원본 DoD의 `(확인: …)`가 아직 `usecase`인지 확인한다. 아니면 반영하지 않고 완료 보고에 알린다.
- HF-11. **`plan-progress.sh` 상태 꼬리 판정** (P12): 마지막 ` — ` 뒤가 정확히 `<상태>( <한 단어 이상의 설명>)? (<n>%)` 형식이고 상태 단어 뒤가 공백이나 `(`일 때만 꼬리로 본다. `완료율 계산 (100%)`처럼 상태 단어로 시작하는 이름은 꼬리가 아니다. `tools/plan-progress-test/test.sh`에 이 사례를 더한다.
- HF-12. **그 밖의 정합성** (P13)
  - plan 브랜치 후보: CLAUDE.md `## git`의 브랜치 형식이 있으면 그것을 먼저 따르고, 없으면 기존 브랜치 관례, 그다음 기본 형식.
  - review의 요구사항 문서 커밋 분기에도 detached HEAD 예외(커밋 전에 묻기)를 적용한다.
  - status 브랜치 목록: 원격 추적 브랜치가 같은 이름의 로컬 브랜치보다 앞서 있으면(`git rev-list --count <로컬>..<원격>` > 0) 원격도 검색하고, 같은 경로는 하나로 합친다.

## 4. 정하지 않은 것

- HF-04: 동적 확인을 금지(지금 안)할지, 허용하고 usecase-do처럼 띄운 프로세스 정리 규칙을 둘지.
- HF-01: status 알림 대신 plan 1단계 알림만으로 충분한지.

## 5. 시험

- `tools/plan-progress-test/test.sh`: HF-11 사례 추가 후 기존 시험과 함께 통과.
- 기존 시험: `bash tools/codex-test/test-run.sh`, `bash tools/init-test/test-templates.sh`.
- E2E: 시험 결과 2의 샘플 흐름(init → plan 추천안 → do)을 다시 돌려 HF-01·HF-02를 확인한다. (샘플은 `C:\intellij\wf-flow-test5`의 `todo`를 처음 상태로 다시 만든다)
