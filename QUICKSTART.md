# workflow 플러그인 빠른 시작

처음 쓰는 사람을 위한 문서다. 설치하고 작은 작업 하나를 끝까지 해 보는 데 필요한 것만 담았다. 커맨드의 세부 동작과 규칙은 [README](README.md)에 있다.

## 이 플러그인이 하는 일

요구사항을 말하면 Claude Code가 **작업계획서를 먼저 쓰고, 그 계획서대로 구현하고, 브라우저로 검증한다.** 묻고 답한 내용, 진행 상황, 커밋이 모두 계획서(`ai-work/`)에 남는다. 그래서 `/clear`를 하거나 다음 날 이어서 해도, 다른 사람이 이어받아도 맥락이 끊기지 않는다.

```
workflow-plan ─▶ (복잡하면) workflow-plan-review ─▶ workflow-do ─▶ workflow-usecase-plan ─▶ workflow-usecase-do
 계획서 작성        계획서 리뷰                    구현            브라우저 검증 시나리오      시나리오 실행
```

## 1. 준비물

| 항목 | 필수 | 확인 방법 |
|------|------|-----------|
| Claude Code | 필수 | `claude --version` |
| Git, 작업할 저장소 | 필수 | 커맨드가 브랜치를 만들고 커밋한다 |
| Git Bash (Windows만) | 권장 | `bash --version`. 없어도 커맨드는 동작한다. 빠지는 기능은 아래 표 |
| Playwright MCP | 브라우저 검증(`workflow-usecase-do`)을 쓸 때 | Claude Code에서 `/mcp`로 `playwright`가 연결돼 있는지 확인. 없으면 `claude mcp add playwright -- npx @playwright/mcp@latest` |
| Codex CLI | 선택 | 계획서 교차 리뷰에 쓴다. 없으면 묻지 않고 넘어간다. Windows에서는 Git Bash도 있어야 한다. **회사 정책상 외부 모델 사용이 허용될 때만 설치한다** |

Windows에서 Git Bash가 없을 때 달라지는 것:

| 기능 | 커맨드 | Git Bash가 없으면 |
|------|--------|-------------------|
| 진행률·작업상태 갱신 | 모든 커맨드 | 스크립트 대신 Claude가 직접 센다. 느리고 틀릴 수 있다 (`workflow-status`가 불일치를 알려 준다) |
| Codex 교차 리뷰 | `workflow-plan-review` | 묻지 않고 건너뛴다 |
| 서버 기동 확인 | `workflow-usecase-do` | PowerShell의 `curl.exe`로 확인한다 (Windows 10 이상 기본 포함) |

## 2. 설치

### 팀 프로젝트에 이미 설정되어 있으면

저장소의 `.claude/settings.json`에 플러그인이 등록되어 있으면, 그 저장소에서 Claude Code를 열고 폴더 신뢰를 승인할 때 설치 안내가 나온다. 안내대로 설치한 뒤 재시작하거나 `/reload-plugins`를 실행한다.

### 직접 설치

```
/plugin marketplace add developions/workflow-plugin
/plugin install workflow@workflow-tools
/reload-plugins
```

`/workflow:`를 입력했을 때 `workflow-plan` 등이 목록에 보이면 설치된 것이다.

### 팀 프로젝트에 등록하기 (프로젝트 담당자)

적용할 프로젝트의 `.claude/settings.json`에 넣고 커밋한다. `permissions`는 커맨드가 커밋할 때마다 실행 승인을 묻지 않게 하는 설정이다.

```json
{
  "extraKnownMarketplaces": {
    "workflow-tools": { "source": { "source": "github", "repo": "developions/workflow-plugin" } }
  },
  "enabledPlugins": { "workflow@workflow-tools": true },
  "permissions": {
    "allow": ["Bash(git add:*)", "Bash(git commit:*)"]
  }
}
```

## 3. (프로젝트에 처음 쓸 때) 코드 규칙 깔기

```
/workflow:workflow-init
```

- 프로젝트의 스택(Java, MyBatis, JSP, eGovFrame 3.x/4.x, React, TypeScript)을 감지해 팀 공통 코드 규칙 파일과 git(커밋) 규칙 파일을 `.claude/rules/workflow/`에 깔고, CLAUDE.md에 빌드·테스트 명령과 git 형식 섹션을 더한다. 쓰기 전에 미리보기를 보여 주고 묻는다. 적용할 때 `.claude/` 쓰기 명령의 승인 창이 한 번 뜰 수 있다. 허용한다.
- 같은 플러그인 버전이면 모든 프로젝트에 같은 규칙이 깔린다. 깔린 파일은 고치지 않는다. 이 프로젝트만의 규칙이나 예외는 `.claude/rules/project.md`에 규칙 ID를 들어 쓴다. (예: `- JAVA-005는 legacy/** 아래에 적용하지 않는다`)
- 플러그인을 업데이트한 뒤 다시 실행하면 바뀐 규칙만 업데이트를 묻는다.

## 4. 첫 작업 따라하기

작은 기능 하나로 해 본다. 아래는 "로그인 5회 실패 시 계정 10분 잠금"을 예로 든 흐름이다. **계획서를 만들고 리뷰하는 커맨드(`workflow-plan`·`workflow-plan-review`·`workflow-usecase-plan`)는 "작업계획서 만들어 줘"처럼 말로 요청해도 실행된다.** 구현(`workflow-do`)과 usecase 실행(`workflow-usecase-do`)도 "이 계획서대로 구현해 줘", "이 usecase 실행해 줘"처럼 계획서를 가리키며 요청하면 실행된다.

### ① 계획서 만들기

```
/workflow:workflow-plan 로그인 5회 연속 실패 시 계정을 10분간 잠근다
```

- Claude가 코드를 살펴본 뒤 애매한 점(잠금 해제 방식, 오류 문구 등)을 선택지로 묻는다. 구현 방법이 갈리면 설계안 2~3개를 보여 주고 고르게 한다.
- 작업 브랜치 이름을 추천하고 만든다. (예: `feature/login-lock`)
- 결과: `ai-work/plans/YYMMDD/HHMISS_login-lock.md` 계획서가 만들어지고 작업 브랜치에 커밋된다.
- 요구사항이 길면 문서로 써 두고 `@`로 넘긴다: `/workflow:workflow-plan @docs/login-lock.md`
- Redmine·Jira 이슈가 있으면 함께 적는다: `/workflow:workflow-plan 이슈 #1234 로그인 5회 연속 실패 시 계정을 10분간 잠근다`. 커밋에 `Refs: #1234`가 붙고, 구현이 끝나면 PR 본문 초안이 나온다.
- 요구사항에 비밀번호·개인정보 같은 실제 값이 있으면 계획서에는 `<민감정보: 종류>`로 가려 적는다.

### ② (선택) 계획서 리뷰

```
/workflow:workflow-plan-review @ai-work/plans/YYMMDD/HHMISS_login-lock.md
```

DB·API·화면이 함께 바뀌는 등 범위가 크면 ①의 완료 보고가 리뷰를 권한다. 작은 작업이면 건너뛴다.

### ③ 구현

```
/workflow:workflow-do @ai-work/plans/YYMMDD/HHMISS_login-lock.md
```

- 계획서의 작업항목을 순서대로 구현하고, 항목마다 계획서에 `[~]`(진행 중) → `[V]`(완료)를 표시한다.
- 시작 전에 계획서에 남은 미결 사항을 묻는다.
- Phase가 끝날 때마다 커밋한다. 코드를 바꾸는 계획은 마지막에 `/simplify`와 `/code-review`로 정리·리뷰한다.
- 중간에 멈췄으면 **같은 커맨드를 다시 실행하면 이어서 한다.** 특정 항목만 하려면 뒤에 붙인다: `... 2.1` 또는 `... Phase 2`

### ④ 브라우저 검증 (화면이 있는 작업)

```
/workflow:workflow-usecase-plan @ai-work/plans/YYMMDD/HHMISS_login-lock.md
/workflow:workflow-usecase-do @ai-work/usecases/YYMMDD/HHMISS_login-lock.md
```

- 처음 한 번은 접속 URL·서버 기동 방법을 묻고 `ai-work/usecase-env/environment.yaml`에 저장한다. 다음부터는 묻지 않는다.
- 로그인 계정은 `ai-work/usecase-env/accounts.yaml`에 **직접** 넣는다. 이 파일은 커밋되지 않는다. 비밀번호를 대화창에 입력하지 않는다.
  - 단, 이 파일이 **이미 git에 올라가 있으면** 무시 설정이 듣지 않는다. 이때는 커맨드가 계정 값을 읽기 전에 멈출지 묻고 추적 해제 방법(`git rm --cached`)을 알려 준다. 실제 계정 값이 커밋된 적이 있으면 그 계정의 비밀번호를 바꾼다.
- **테스트 전용 계정만 쓴다.** 브라우저에 입력한 값은 모델에 전달되고, 증적 스크린샷에도 찍힐 수 있다.
- 실제 고객 데이터가 보이는 서버(공용 dev 등)에서 검증하면 `environment.yaml`의 그 환경에 `evidence`를 넣어 화면 일부를 가리거나 스크린샷을 끈다. (README `증적 가림·끄기`)
- 실패하면 소스를 고치지 않고 보고만 한다. `workflow-do`로 고친 뒤 실패한 UC만 다시 실행한다.

### 다음에 뭘 해야 할지 모르겠으면

```
/workflow:workflow-status
```

계획서별 브랜치, 진행률, 미결 항목과 **다음에 실행할 커맨드**를 보여 준다. 아무것도 바꾸지 않는다.

각 커맨드의 완료 보고는 `` 다음: `<커맨드>` `` 한 줄로 끝난다. 입력창에 그 커맨드가 회색으로 제안되면 Tab으로 받아 바로 실행할 수 있다.

### 자동으로 끝까지 (workflow-auto)

```
/workflow:workflow-auto 로그인 5회 실패 시 계정 잠금
```

위 과정을 사람이 답하지 않고 끝까지 진행한다. 질문마다 **추천안**으로 정하고, 단계마다 새 세션(`claude -p`)으로 실행해 대화가 길어지지 않는다. 시작 전에 한 번만 확인하고, 끝나면 단계별 비용과 자동으로 정한 결정 목록을 보고한다.

- 자동으로 정한 결정은 계획서 `2. 결정 사항`에 `(사용자 답 아님 — 자동 추천)`으로 남는다. 끝나면 이 목록을 검토한다.
- 추천이 없는 질문, usecase 준비(`environment.yaml`·`accounts.yaml`, 서버 기동 방법)가 없을 때, 기본 브랜치에 커밋해야 할 때는 멈추고 사유를 알려 준다. 해결한 뒤 `/workflow:workflow-auto @<계획서>`로 이어 간다. 사람의 승인·판정이 필요해 멈췄으면 보고의 `다음:` 커맨드를 먼저 직접 실행한다.
- 진행 상황은 5분마다 백그라운드 작업 출력(`/tasks`)에 나온다. 세션에 "진행 상황"이라고 물어도 된다.
- 각 단계는 셸 명령을 승인 없이 실행한다. **신뢰하는 저장소에서만 쓴다.** 비용 한도는 기본 $100(`--budget 30`처럼 바꾼다)이고 작은 작업 전 과정이 약 22분·$12 정도다.
- 끝날 때까지 Claude Code 세션을 열어 둔다. 닫으면 멈추고, 위처럼 이어 갈 수 있다.

## 5. 알아 둘 규칙

- **작업 브랜치에서는 묻지 않고 커밋한다.** 기본 브랜치(`main`, `develop` 등)에서 실행하면 커밋마다 묻는다. 작업은 작업 브랜치에서 하는 것을 권한다.
- **push는 하지 않는다.** push와 PR은 직접 한다.
- **물어본 답은 모두 계획서 `2. 결정 사항`에 남는다.** 대화창에 직접 입력한 지시도 남는다. 계획서만 보면 왜 그렇게 만들었는지 알 수 있다.
- **계획서를 손으로 고쳐도 된다.** 다음 커맨드가 바뀐 내용을 읽고 반영한다.
- 계획서는 작업 브랜치에 커밋된다. 다른 브랜치에서 커맨드를 실행하면 계획서가 있는 브랜치로 전환할지 묻는다.

## 6. 큰 작업은 로드맵으로

새 프로젝트 생성, 기능 여러 개처럼 계획서 하나에 담기 어려우면 먼저 업무로 나눈다.

```
/workflow:workflow-roadmap @docs/requirements/v1.md
/workflow:workflow-plan @ai-work/roadmaps/YYMMDD_v1/01_scaffold.md
/workflow:workflow-do @<계획서>
...업무마다 반복
```

## 7. 자주 묻는 것

| 상황 | 할 일 |
|------|-------|
| `/workflow:`를 입력해도 커맨드가 안 보인다 | `/reload-plugins` 또는 Claude Code 재시작. 그래도 없으면 `/plugin`에서 `workflow`가 설치·사용 상태인지 확인 |
| 새 버전을 받고 싶다 | `/plugin marketplace update workflow-tools` → `/reload-plugins`. 결과에 `1 plugin bumped`가 없으면 `/plugin update workflow@workflow-tools`도 실행한다. 받은 버전은 `~/.claude/plugins/cache/workflow-tools/workflow/` 아래 폴더 이름으로 확인한다. 무엇이 바뀌었는지는 [CHANGELOG](CHANGELOG.md) |
| 작업이 중간에 끊겼다 | 같은 커맨드를 다시 실행한다. 계획서의 `[~]` 항목부터 이어서 할지 묻는다 |
| 어디까지 했는지 모르겠다 | `/workflow:workflow-status` |
| 프로젝트·브랜치별 로컬 서버(Tomcat 등)를 띄우고 배포하고 싶다 | was 플러그인을 설치하고(`/plugin install was@workflow-tools`) "WAS 띄워"처럼 말하거나 `/was:was` (Linux·WSL 전용, README `was 플러그인`) |
| 세션들이 띄운 서버가 어느 포트에 떠 있는지 보고 싶다 | sysmon 플러그인([sysmon-plugin](https://github.com/developions/sysmon-plugin))을 설치하고(`/sysmon:install`) 별도 터미널(분할 창)에서 `svcmon`. Claude Code 세션과 자식 프로세스의 LISTEN 포트를 프로젝트·띄운 뒤 지난 시간과 함께 3초마다 보여 준다 (Windows 전용, sysmon-plugin README) |
| 세션마다 지금 무엇을 하고 있는지 한눈에 보고 싶다 | sysmon 플러그인([sysmon-plugin](https://github.com/developions/sysmon-plugin))을 설치하고(`/sysmon:install`) 별도 터미널에서 `worklog`. agentmon에 떠 있는 세션마다 한 줄로 마지막 요청 요약·상태(진행 중·승인 대기·완료)·걸린 시간·명령 수·커밋을 세션 이름·색과 함께 보여 준다 (agentmon 필요, Windows 전용, sysmon-plugin README) |
| `git add`·`git commit` 승인을 계속 묻는다 | 2장의 `permissions` 설정을 프로젝트에 넣는다 |
| Codex로 보낼지 묻는다 | 기본은 `보내지 않음`. 보내면 계획서와 소스가 Codex 설정의 모델 제공자(기본 OpenAI)로 전송된다. 외부 전송이 금지된 프로젝트는 `.claude/settings.json`에 `"env": { "WORKFLOW_CODEX": "off" }`를 넣으면 묻지도 않는다 (README `Codex 교차 리뷰`) |
| `workflow-usecase-do`가 Playwright가 없다며 멈춘다 | 1장의 Playwright MCP 설치 후 재시작 |
| 구현 결과가 계획과 다르다 | `workflow-do`에 고칠 내용을 덧붙여 실행한다: `/workflow:workflow-do @<계획서> 잠금 시간을 30분으로 바꾼다`. 계획서에 항목을 추가할지 묻고 진행한다 |
