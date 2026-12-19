# workflow plugin

작업계획서 생성 → 리뷰 → 구현 → Playwright MCP usecase 계획 → usecase 실행까지 이어지는 Claude Code 플러그인. 큰 작업은 로드맵으로 업무를 나눈 뒤 업무마다 이 흐름을 반복한다.

- 처음 쓴다면 [빠른 시작](QUICKSTART.md)부터 본다. 이 README는 커맨드의 세부 동작과 규칙을 다룬다.
- 버전별 변경 사항은 [CHANGELOG](CHANGELOG.md)에 있다.

## 설치

```
/plugin marketplace add developions/workflow-plugin
/plugin install workflow@workflow-tools
```

- 설치 후 Claude Code를 재시작하거나 `/reload-plugins`를 실행한다.
- 1.24.2 전에는 marketplace 이름이 `workspace-workflow`였다. 그 이름으로 설치했다면 `/plugin uninstall workflow@workspace-workflow`, `/plugin marketplace remove workspace-workflow` 후 위 명령으로 다시 설치한다.
- `@` 뒤는 저장소 이름이 아니라 `.claude-plugin/marketplace.json`의 `name`(`workflow-tools`)이다.
- 저장소를 내려받아 고치면서 쓸 때는 로컬 경로로 추가할 수도 있다: `/plugin marketplace add <저장소 경로>`. 로컬 경로로 추가한 marketplace의 플러그인은 복사되지 않고 그 디렉토리에서 바로 로드된다. 파일을 고친 뒤에는 재시작이나 `/reload-plugins`만 하면 된다.
- 팀 프로젝트에서 자동으로 설치되게 하려면 그 프로젝트의 `.claude/settings.json`에 넣는다.

  ```json
  {
    "extraKnownMarketplaces": {
      "workflow-tools": { "source": { "source": "github", "repo": "developions/workflow-plugin" } }
    },
    "enabledPlugins": { "workflow@workflow-tools": true }
  }
  ```

### 함께 쓰는 외부 플러그인·도구

| 대상 | 필요한 곳 | 없으면 |
|---|---|---|
| Playwright 플러그인 (Playwright MCP) | `workflow-usecase-do` (usecase 실행) | usecase를 실행할 수 없다. 나머지 커맨드는 그대로 쓴다 |
| Codex CLI | `workflow-plan-review`의 Codex 교차 리뷰 | 묻지 않고 건너뛴다 |

**Playwright 플러그인** — Anthropic 공식 marketplace(`claude-plugins-official`)에 있다. 이 marketplace는 기본으로 등록되어 있다.

```
/plugin install playwright@claude-plugins-official
```

- 브라우저가 처음 필요할 때 Playwright MCP가 `npx`로 내려받으므로 Node.js가 있어야 한다. (`npx`는 Node.js를 쓰는 환경에서 패키지를 내려받아 실행하는 명령으로, Node.js를 설치하면 함께 설치된다)
- 권장: `~/.claude/settings.json`에 `"env": { "CLAUDE_CODE_MCP_TOOL_IDLE_TIMEOUT": "120000" }`. Playwright MCP의 `browser_press_key`는 Enter가 아닌 키로 확인 창(alert·confirm)이 뜨면 응답하지 않는데, 기본 idle timeout(30분)이 지나야 Claude Code가 포기한다. (실측 1건: UC 하나가 33분) 모든 MCP 도구에 적용되므로 오래 조용히 도는 MCP 도구를 쓰면 값을 그보다 길게 잡는다.

**Codex CLI** — Claude Code 플러그인이 아니라 별도 명령이다. 설치하고 로그인해 두면 `workflow-plan-review`가 찾아 쓴다. (자세한 동작은 아래 `Codex 교차 리뷰` 참고)

```
npm install -g @openai/codex
codex login
```

- 플러그인을 설치한 뒤에는 Claude Code를 재시작하거나 `/reload-plugins`를 실행한다. 팀 프로젝트에 함께 넣으려면 위 `.claude/settings.json` 예시의 `enabledPlugins`에 `"playwright@claude-plugins-official": true`를 더한다.

### sysmon 플러그인 (Git Bash 시스템 모니터)

같은 marketplace에 있는 별도 플러그인이다. 터미널 모니터 네 개를 설치한다. CPU·메모리 사용률을 그래프로 보여 주는 `system-monitor.sh`(`sysmon`), Claude Code 세션이 띄운 서버의 LISTEN 포트를 보여 주는 `service-monitor.sh`(`svcmon`), psmux 창마다 떠 있는 Claude Code 세션의 상태를 보여 주고 단축키로 그 창으로 이동하는 `agentmon.sh`(`agentmon`), popup에 떠 있는 세션별 작업 현황을 세션당 한 줄로 보여 주는 `worklog.sh`(`worklog`)다. workflow와는 따로 설치하고 버전도 따로 올린다. (`plugins/sysmon/.claude-plugin/plugin.json`과 `marketplace.json`의 `sysmon` 항목)

```
/plugin install sysmon@workflow-tools
/sysmon:install
```

- `/sysmon:install`은 네 스크립트를 `~/.claude/scripts/`로 복사하고, 원하면 `~/.bashrc`에 `sysmon`·`svcmon`·`agentmon`·`worklog` alias를 추가한다. 이후에는 새 터미널에서 `sysmon`·`svcmon`·`agentmon`·`worklog`로 실행하고 `Ctrl+C`로 끝낸다. (`svcmon`·`agentmon`·`worklog`는 `q`로도 끝난다)
- `service-monitor.sh`: Claude Code 세션(`claude.exe`·claude-code node)과 그 자식 프로세스가 LISTEN 중인 TCP 포트를 3초마다(`SERVICE_MONITOR_INTERVAL`로 바꿈) 한 화면에 다시 그린다. PowerShell 하나를 계속 띄워 두고 조회하며, 화면을 지우지 않고 덮어써서 깜빡이지 않는다. 서비스 이름(Vite·Next.js·Spring Boot·Uvicorn·Django·Flask·Nodemon·HTTP Server, 그 밖은 프로세스 이름), 띄운 세션의 프로젝트(`~/.claude/sessions/<pid>.json`의 `cwd` 마지막 폴더 이름. 홈 폴더는 `~`, `cwd`가 없으면 세션 id 앞 8자리, 세션 파일이 없으면 `claude:<pid>`), 주소, 포트, PID, 전용 메모리(MEM: 그 프로세스만 쓰려고 확보한 커밋 메모리, 작업 관리자의 `커밋 크기`. `375M`·`1.2G`. 포트를 여러 개 연 프로세스는 줄마다 같은 값), 띄운 뒤 지난 시간(`45s`·`12m`·`3h05m`·`2d03h`). 주소는 IPv4 형태로 보인다(`::` → `0.0.0.0`, `::1` → `127.0.0.1`, `::ffff:a.b.c.d` → `a.b.c.d`. 그 밖의 IPv6 주소는 그대로). 바꾼 뒤 같은 PID·포트·주소는 한 줄로 합친다. 한 번 추적한 프로세스는 `PID|생성 시각|프로젝트`로 `~/.claude/service-monitor/tracked.txt`(`SERVICE_MONITOR_STATE`로 바꿈)에 남겨, 세션이 끝나 부모가 사라진 서버도 계속 보이고 프로젝트 이름 뒤에 `(ended)`가 붙는다. 생성 시각이 다르면 재사용된 PID로 보고 버린다. 모니터가 한 번도 보지 못한 프로세스(모니터를 켜기 전에 세션이 끝난 경우)는 보이지 않는다. 목록이 화면을 넘으면 `1-3 of 16  ↑0 ↓13` 줄이 나오고 위/아래(`k`/`j`)·PgUp/PgDn(스페이스)·Home/End(`g`/`G`)로 스크롤한다. 스크롤 위치는 갱신돼도 유지된다. Windows(Git Bash) 전용이고 `powershell.exe`가 없으면 종료 코드 1. `q`나 Ctrl+C로 끝낸다.
- `agentmon.sh`: psmux 창에서 실행 중인 Claude Code 세션의 상태를 한 화면에 보여 주고, 고른 세션의 창으로 이동한다. 상태는 이 플러그인의 hook(`scripts/agentmon-hook.sh`)이 `~/.claude/agentmon/state/<psmux 서버 pid>-<pane 번호>`에 남긴다. psmux는 세션마다 서버를 따로 띄우고 pane 번호(`%2`)와 창 번호(`@1`)를 서버마다 새로 매겨 세션이 여럿이면 번호가 겹치므로, 서버 pid(`TMUX`의 `/tmp/psmux-<pid>/`)로 구분하고 psmux 명령은 `main2:1.%2`처럼 세션까지 붙여 가리킨다. (1.5.1 이하의 `state/<pane 번호>` 기록은 그 번호가 한 창뿐이면 새 이름으로 옮기고, 겹치면 지운다) `agentmon.sh`를 설치했고 psmux 안(`TMUX_PANE`이 있음)에서 실행 중인 세션만 기록한다.
  - 상태: `need`(입력 대기: 권한 확인·`AskUserQuestion`·계획 승인·MCP 입력 요청), `fail`(API 오류 등으로 응답 실패, `StopFailure`), `done`(응답 완료, `Stop`), `working`(프롬프트를 받은 뒤 작업 중. 응답이 끝나도 백그라운드 서브에이전트나 일하는 teammate가 있으면 `working`으로 둔다), `idle`(세션 시작·중단 직후), `gone`(세션 파일이 없어진 창: Claude가 끝남). 권한을 승인한 뒤에는 그 도구가 끝나야(`PostToolUse`) `working`으로 돌아온다. 서브에이전트의 도구 이벤트로는 바뀌지 않는다. 도는 에이전트(1.15.0): `SubagentStart`가 `state/<서버 pid>-<pane 번호>.agents/<agent_id>`에 표시를 남기고 `SubagentStop`·`TeammateIdle`이 지운다(in-process teammate는 메시지를 받을 때마다 `SubagentStart`가 온다). `Stop` 때 이 표시가 있거나 `Stop` 입력의 `background_tasks`에 `running`인 `subagent`가 있으면 `done` 대신 `working`으로 두고, 마지막 표시가 지워지면 `done`이 된다. 대기 중인 teammate도 `background_tasks`에는 `running`으로 남아 teammate는 표시로만 센다. 끝을 놓친 표시는 30분 뒤 무시한다. 세션이 끝나면(`SessionEnd`) 기록을 지우고, 닫힌 창의 기록은 `agentmon`이 읽을 때 지운다.
  - 목록 화면(`agentmon`): 입력 대기 → 실패 → 완료 → 작업 중 → 대기 순, 같은 상태는 화면에 놓인 순서(세션 이름 → 창 번호 → pane 위에서 아래 → 왼쪽에서 오른쪽, `#{pane_top}`·`#{pane_left}`). 상태 아이콘·세션 이름(`~/.claude/sessions/*.json`의 `name`, 이름 앞에 `/color`로 정한 색의 네모 `■`, 색이 없으면 회색 `□`. worklog와 같다. 1.29.3까지는 색 막대 `▌`)·상태·경과 시간·psmux 위치(`main:1`)·프로젝트(작업 폴더 이름)·NOTE 순으로 2초마다(`AGENTMON_INTERVAL`) 다시 그리고, 아래에 선택한 창의 마지막 줄들을 미리보기로 보여 준다(`capture-pane`). 가로줄(`─`)만으로 된 줄(Claude Code 입력창의 위아래 줄)은 원래 창 폭까지만 그려져 있으므로 미리보기 폭 끝까지 늘려 그린다. 선택을 옮길 때는 목록을 먼저 그리고(받아 둔 화면이 있으면 그것을 보여 준다), 키 입력이 0.1초 멈추면 그 창의 화면을 새로 받아 채운다. psmux 실행 한 번이 100ms쯤 걸려 옮길 때마다 받으면 그만큼 늦어지기 때문이다. `↑↓`(`k`/`j`) 선택, `Enter` 이동, `Ctrl+X` 세션 끝내기, `Tab` 미리보기 켜고 끄기, `q` 종료.
  - 세션 끝내기(`Ctrl+X`): 고른 세션의 pane을 닫아(`kill-pane`) 그 안의 Claude Code를 끝낸다. `Ctrl+X`를 한 번 더(또는 `y`) 눌러야 끝내고(다른 키는 취소), 그 pane이 window나 psmux 세션의 마지막이면 함께 닫힌다는 것도 알린다. 하던 작업은 멈추고 되돌릴 수 없다. popup에서도 된다(psmux가 `Ctrl+X`를 popup으로 넘겨 준다). `agentmon --pick`은 이동하면 바로 끝나고 미리보기가 꺼진 채로 시작한다(popup용, `Tab`으로 켠다). popup은 `Esc`나 연 키와 같은 ``Alt+` ``으로 닫는다(psmux가 popup이 떠 있는 동안 누른 ``Alt+` ``을 `` ` ``으로 넘겨 준다). 두 키는 한글 입력 상태에서도 그대로 들어온다. popup에서는 `q`로 닫지 않는다.
  - (선택) `agentmon --window`: ``Alt+` ``의 기본은 popup(`--pick`)이다. `~/.psmux.conf`의 ``Alt+` `` 줄을 그 아래 주석으로 둔 줄로 바꾸면, 목록을 전용 window(`99:agentmon`)에 띄워 두고 그 window로 오간다. popup은 뜰 때마다 psmux가 PowerShell을 거쳐 실행해 1초쯤 걸리지만, 떠 있는 window로 가는 것은 바로 된다. agentmon window에서 ``Alt+` ``·`q`·`Esc`는 직전 window로 돌아가고(끝나지 않는다), `Enter`로 이동한 뒤에도 떠 있다. 다시 ``Alt+` ``을 누르면 그 window로 가면서 목록을 새로 읽는다. 보이지 않는 동안에는 10초에 한 번만 갱신하고 미리보기를 받지 않는다. 끝내려면 그 window에서 `Ctrl+C`(다음 ``Alt+` ``이 다시 만든다). 1.6.0은 이 방식이 기본이었고 1.6.1에서 popup으로 되돌렸다: 1.6.0에서 설정했다면 `/sysmon:install --psmux`를 다시 실행한다.
  - NOTE(1.10.0): 입력 대기면 대기 이유(`Bash 권한: git push …`·`Edit 권한: <파일 이름>`·`github:create_issue 권한`·`질문`·`계획 승인`·`MCP 입력 요청`, 입력 대기 색), 그 밖에는 그 세션의 마지막 프롬프트 앞부분(흐리게)을 맨 오른쪽 칸에 보여 준다. hook이 이벤트로 받은 값(`prompt`, `tool_name`·`tool_input`)을 상태 파일 6·7번째 칸에 함께 적어 두므로(프롬프트는 줄바꿈을 공백으로 바꿔 120자까지, 빈 값은 `-`) 목록을 그릴 때 더 읽는 것이 없다. 프롬프트는 같은 세션이면 상태가 바뀌어도 남고, `/clear`처럼 세션 id가 바뀌면 지운다. 화면이 좁아 NOTE가 12칸이 안 되면 NOTE 칸을 뺀다. 1.11.0에서 세션 이름을 상태 아이콘 바로 뒤(STATE 앞)로 옮겼고, 1.12.0에서 세션 색을 이름 배경 대신 이름 앞 색 막대로 바꿨다(이름 글자는 다른 칸과 같은 색이라 잘 읽히고, 선택 반전도 그대로 보인다). 1.9.1 이하 hook이 쓴 기록에는 NOTE가 비어 있고, 그 세션의 다음 이벤트부터 채워진다.
  - 백그라운드로 보낸 세션(1.13.0): Claude Code는 세션을 백그라운드로 보내면 새 프로세스(`kind: "bg"`, 새 세션 id, `jobId`)로 옮기고, 원래 창의 프로세스는 그 세션을 보여 주기만 한다(세션 파일에 `parkedJobId`). 이후 `/rename`·`/color`는 백그라운드 쪽에 적용되고, 그 프로세스는 psmux 밖이라 hook이 상태를 기록하지 못한다. 그래서 agentmon은 세션 파일에 `parkedJobId`가 있으면 `jobId`가 같은 백그라운드 세션을 따라가 그 이름·색을 보여 주고, 상태는 그 세션 파일의 `status`로 정한다(`busy` → 작업 중, `waiting` → 입력 대기, `idle` → 작업 중·입력 대기였으면 완료). 바뀐 상태는 상태 파일에 기록해 완료·확인 표시와 상태줄 요약·`Alt+n` 등 이동에도 쓰인다. 상태 파일의 세션 id는 원래 것을 두므로 다시 앞으로 불러오면 원래대로 보인다. NOTE는 agentmon hook에서만 오므로 백그라운드로 보내기 전 값이 남고(1.25.0부터는 worklog 기록의 작업 현황, 아래 `NOTE = worklog 현황`), 입력 대기 이유는 비어 있다.
  - 창 없는 백그라운드 세션(1.18.0): 처음부터 `claude --bg`·`claude agents`로 띄운 세션은 psmux 밖 프로세스라 hook이 상태를 기록하지 못하고, `claude attach`로 연 창도 세션 파일·상태 파일을 남기지 않아 어느 창인지 알 수 없다. 그래서 세션 파일(`kind: "bg"`)마다 WINDOW 칸이 `bg`인 행을 따로 보여 준다(위처럼 창의 행이 따라가는 세션은 빼고). 상태는 위와 같이 `status`로 정하고(처음 보면 대기), 완료·확인 표시는 `~/.claude/agentmon/state/bg-<jobId>`에 남겨 상태줄 요약에도 세어진다. NOTE 칸에는 작업 현황을 보여 주고(1.25.0, 아래 `NOTE = worklog 현황`), 기록이 없으면 `claude attach <jobId>`를 보여 준다.
  - NOTE = worklog 현황(1.26.0): `.work`가 있는 세션은 창 세션·백그라운드 세션 모두 NOTE가 worklog 화면의 현황 칸과 같다: `<요청 요약>  <상태>`. 요청 요약은 흐리게, 상태는 상태 색으로 그리고, 칸이 좁으면 요약이 먼저 잘린다(상태는 칸의 절반까지 남긴다). 상태는 진행 중이면 `진행 중 · 1분 37초`, 승인 대기면 `승인 대기: Bash 권한: git push · 42초`, 끝났으면 `완료 · 2분 3초 · 명령 12 (실패 1) · 커밋 1: …`(전날 요청이면 `· 어제`)이고 끝에 `· 오늘 N건`이 붙는다. worklog hook이 psmux 안팎 모든 세션의 요청 시작·승인 대기·재개·완료·실패·중단마다 `~/.claude/worklog/sess/<세션 id>.work`에 다섯 줄(마지막 요청 요약, 마지막 긴 요청 요약, `상태\t결과`, 마지막 요청 시작 epoch, `날짜\t그날 요청 수`)을 남기고, agentmon은 목록을 읽을 때(2초마다) 이 작은 파일만 한 번 읽고 걸린 시간은 그릴 때 센다. 이력 파일(`<날짜>.log`)을 bash로 읽으면 popup이 100ms 넘게 늦어지기 때문이다(파일 하나에 약 2ms). 마지막 요청이 `응`처럼 10글자 이하의 짧은 답이면 `응 ← <앞선 긴 요청>`이다. `.work`를 처음 쓸 때(업데이트 직후의 세션. `.work`가 없거나 1.25.0이 남긴 두 줄짜리)는 오늘 이력에서 그 세션의 앞선 긴 요청과 요청 수를 한 번 찾아 채운다(1.26.0은 두 줄짜리 `.work`가 있으면 채우지 않아 요청 수가 1부터 셌다, 1.26.1에서 고침). `.work`가 없으면(worklog 미설치, 업데이트 뒤 아직 요청이 없는 세션) 예전대로 입력 대기 이유·마지막 프롬프트·`claude attach <jobId>`를 보여 준다. 1.25.0에서는 백그라운드 세션만 요약(두 줄 `.work`)을 보여 줬다. hook은 세션이 시작할 때 불러오므로, 업데이트 뒤에는 세션을 다시 시작하거나 `/reload-plugins`를 해야 새 형식으로 기록한다.
  - 백그라운드 세션을 보여 주는 창(1.19.0): 창 없는 백그라운드 세션을 어느 psmux 창이 보여 주고 있는지 알아내면 WINDOW 칸에 `bg` 대신 그 창(`main:1`)을 적고, `Enter` 이동·미리보기·`Alt+n` 등 상태별 이동도 그 창으로 한다(`Ctrl+X`는 그대로 `claude stop <jobId>`를 알려 준다: 창을 닫아도 세션은 계속 돈다). 그 화면을 보여 주는 `claude agents`·`claude attach` 프로세스는 세션 파일도 상태 파일도 남기지 않으므로 프로세스에서 찾는다. Git Bash에서 띄운 프로그램은 `/proc/<번호>`에 명령줄(`cmdline`)과 환경 변수(`environ`)가 보여, 부모 셸의 `TMUX`·`TMUX_PANE`으로 창을 안다(bash 내장 기능만으로 읽어 한 번에 10ms쯤. Git Bash가 아닌 셸에서 띄운 claude는 찾지 못한다). `claude attach <jobId|이름>`과 `claude --resume <백그라운드 세션 id>`는 대상이 명령줄에 있어 바로 짝짓는다. `claude agents` 목록에서 `Enter`로 연 세션은 어디에도 남지 않아, 세션 파일의 `unwatched`(아무도 보고 있지 않으면 `true`)로 추론한다: 창을 모르는 "누가 보고 있는 세션"이 하나이고 대상을 모르는 창(`claude agents`, 대상을 못 찾은 `claude attach`, 백그라운드로 보낸 세션을 더는 보여 주지 않는 창)도 하나일 때만 짝짓고, 둘 이상이면 `bg`로 둔다. 그리고 Claude Code가 다음 세션을 빨리 띄우려고 미리 만들어 두는 예비 세션(세션 파일의 `"spare":true`, `claude agents`로 세션을 열 때마다 하나씩 생긴다)은 목록에 보여 주지 않는다(1.18.0에서는 세션을 열 때마다 `bg` 행이 하나씩 늘었다).
  - `bg` 행 열기·화면의 세션 이름으로 짝짓기(1.20.0): WINDOW 칸이 `bg`인 행(보여 주는 창을 모르는 백그라운드 세션)에서 `Enter`를 누르면 지금 psmux 세션에 새 window를 만들어(이름은 세션 이름) 그 안에서 `claude attach <jobId>`로 연다. window의 명령은 `agentmon.sh attach <jobId>`를 Git Bash로 실행하는 것이라, 다음 갱신 때 `/proc`에서 그 프로세스를 찾아 그 행의 WINDOW 칸이 새 window로 바뀌고, `claude attach`가 끝나면(세션에서 나오면) window도 닫힌다. `claude attach`가 오류로 끝나거나 3초 안에 끝나면(세션이 없음 등) 메시지를 읽을 수 있게 키를 기다렸다가 닫는다. psmux 밖에서 실행한 agentmon은 만들 곳이 없어 전처럼 여는 명령을 알려 준다. 그리고 `claude agents` 창이 여럿이고 보는 세션도 여럿이라 1.19.0에서 `bg`로 남던 경우는, 그 창들의 화면(`capture-pane`)에서 Claude Code 입력란 위 테두리에 적힌 세션 이름(`──── qq1 ─`)을 읽어 짝짓는다(같은 psmux 세션의 창은 psmux 실행 한 번으로 받는다). 화면을 받는 데 창 하나에 100~200ms가 걸려, 알아낸 짝은 `~/.claude/agentmon/views`에 남겨 두고 짝을 아는 창은 15초마다, 모르는 창(목록 화면이거나 `/rename`하지 않은 세션)은 6초마다만 다시 받는다. popup을 열 때의 첫 화면과 `Alt+n` 등 이동은 남겨 둔 짝이 있으면 화면을 받지 않고 그대로 쓴다. 권한 확인 화면처럼 입력란이 안 보일 때는 마지막으로 알아낸 짝을 쓰고, 이름이 같은 세션이 둘이거나 이름이 없어 가를 수 없으면 `bg`로 둔다.
  - 열려 있지 않은 백그라운드 세션 숨기기·유령 세션 거르기(1.21.0): 아무 창에도 열려 있지 않은 백그라운드 세션(세션 파일에 `"unwatched":true`이고 보여 주는 창도 없음)은 손이 필요할 때만 보여 준다. 입력 대기·작업 중·확인하지 않은 완료·실패는 보이고(상태줄 요약이 세는 것과 같다), 대기이거나 이미 확인한 완료·실패는 숨긴다. 숨긴 것이 있으면 도움말 줄에 `a 숨긴 bg N개 보기`가 나오고, `a`로 모두 보기를 켜고 끈다(popup은 열 때마다 숨긴 채로 시작한다. 환경 변수 `AGENTMON_ALL=1`이면 처음부터 모두 보이고, `agentmon.sh list --all`도 모두 출력한다). 누가 보고 있는데 창만 모르는 세션은 열려 있는 것이므로 `bg`로 그대로 보인다. `unwatched`는 한 번도 열지 않은 세션에 처음부터 있고, 열면(`claude attach`·`claude agents`) 없어졌다가 나오면 다시 생긴다. 그리고 백그라운드 프로세스가 정리 없이 죽어 세션 파일만 남은 유령 세션을 거른다: 데몬의 작업자 목록(`~/.claude/daemon/roster.json`의 `dispatch.short`·`ptySock`)에 그 `jobId`가 없고 목록이 세션 파일보다 나중에 쓰였으면 읽지 않는다. 목록을 못 읽었거나 작업자가 하나도 없으면 가리지 않고, 막 뜬 세션은 세션 파일이 더 새것이라 걸리지 않는다.
  - 보다가 나간 백그라운드 세션(1.27.0): `claude agents`·`claude attach`로 열어 일을 시키고 결과를 본 뒤 `exit`로 나가면, 그 세션의 완료·실패를 확인한 것으로 쳐서 목록에서 숨긴다(worklog 화면에서도 빠진다). 세션은 끝나지 않고 살아 있어, `claude agents` 목록이나 popup의 `a`(숨긴 bg 보기)에서 다시 열어 이어 쓴다. 숨은 세션이 다시 일하거나 입력을 기다리면 목록에 나타난다. 1.26.1까지는 popup의 `Enter`·`Alt+s` 등으로 이동했을 때만 확인으로 쳐서, 나간 세션이 `claude stop`으로 끝낼 때까지 '확인하지 않은 완료'로 남았다. 방법: 누가 보고 있는(`unwatched`가 아닌) 완료·실패에는 상태 파일(`bg-<jobId>`)의 대기 이유 칸에 `w<본 시각>`을 남기고(10초마다 다시), 그 표시가 30초 안의 것인데 `unwatched`가 되면 확인함으로 바꾼다. 보고 있다는 것만으로는 확인으로 치지 않는다(다른 window에 열어 둔 세션이 끝나면 지금처럼 상태줄 요약이 `done`으로 센다). 표시는 상태줄 요약(`agentmon.sh summary`, 5초마다)이 남기므로 `--psmux` 상태줄이 있어야 하고, 끝난 뒤 요약이 한 번 돌기 전에(5초 안에) 나가면 확인하지 않은 완료로 남는다. psmux를 통째로 닫아 요약이 멈춘 동안 나간 세션(표시가 30초 넘음)과 보지 않는 동안 끝난 세션도 그대로 남는다.
  - 완료 순간을 hook이 기록(1.28.0): 위 방식은 상태줄 요약이 '보고 있는 완료'를 한 번은 봐야 해서, 끝나고 5초 안에 나가거나 상태줄 없이 쓰면 확인하지 않은 완료로 남았다. 세션 파일에는 나간 시각이 남지 않고 접속·나가기 때 불리는 hook도 없어서, 대신 턴이 끝나는 순간을 잡는다. `agentmon-hook.sh`가 psmux 밖의 백그라운드 세션(세션 파일에 `kind: "bg"`)에서 `Stop`·`StopFailure`·`Interrupt` 때 그 완료를 누가 보고 있었는지를 `~/.claude/agentmon/watched/<jobId>`에 남긴다(보고 있었으면 끝난 시각, 아니면 빈 파일. 새 턴이 시작되면 비운다. 세션 파일은 `CLAUDE_PID`가 있으면 `<pid>.json`부터, 없으면 세션 id로 찾는다). agentmon은 확인하지 않은 완료·실패가 '보고 있던 완료'인데 지금 아무도 보고 있지 않으면 확인함으로 바꾼다. 끝나자마자 나가도, 상태줄 요약이 돌지 않아도(popup·worklog를 열 때 판정한다) 숨는다. 이 표시는 나간 때를 따지지 않으므로, 다른 window에 열어 둔 채 끝난 세션도 psmux를 통째로 닫으면 확인한 것으로 친다(`a`로는 보인다). 표시의 시각이 완료 시각보다 60초 넘게 앞서면 앞선 턴의 것으로 보고 쓰지 않는다. 1.27.0의 `w` 표시는 그대로 쓴다: 보지 않는 동안 끝난 세션을 나중에 열어 보고 나갈 때는 hook이 불리지 않으므로 상태줄 요약이 필요하고, 열고 5초 안에 나가면 남는다. 끝난 세션의 표시는 목록을 읽을 때 지운다.
  - 완료 상태를 잃지 않기·확인 표시 키(1.29.0): 상태줄 요약(5초)·popup(2초)·worklog(2초)가 같은 상태 파일을 겹쳐 읽고 쓰는데, 한쪽이 쓰는 순간의 빈 파일을 다른 쪽이 읽으면 처음 보는 세션으로 알고 `대기`로 덮어써서 확인하지 않은 완료가 사라졌다(상태줄 요약의 `done`에서도 빠진다). 1.27.0이 보고 있는 완료 세션의 상태 파일을 10초마다 다시 쓰면서 자주 일어났다(동시 실행 8개·960회 중 20묶음 가운데 4묶음에서 재현. 고친 뒤 2,880회에서 0). 고친 것: ① 10초마다 쓰는 본 시각 표시를 상태 파일의 대기 이유 칸(`w<시각>`)에서 `~/.claude/agentmon/watched/<jobId>.w`로 옮겨, 상태 파일은 상태·확인이 바뀔 때만 쓴다(표시 파일은 빈 채로 읽혀도 다음 갱신에 다시 읽으면 된다) ② 상태 파일은 같은 폴더의 임시 파일(`.<이름>.<pid>`)에 쓴 뒤 이름을 바꿔 넣는다 ③ 상태 파일이 안 읽히면 잠깐 뒤 한 번 더 읽는다 ④ 세션 파일을 한 번 못 읽어도(Claude Code가 다시 쓰는 도중) 데몬 목록(`roster.json`)에 살아 있는 작업이면 상태 파일과 표시를 지우지 않는다(지우면 다음에 `대기`로 다시 생겼다). 1.28.0까지의 `w` 칸이 남은 상태 파일도 그대로 읽는다. 그리고 목록 화면에서 `Space`로 고른 세션의 완료·실패를 열지 않고 확인한 것으로 표시한다: 작업 중에 나간 세션이 나중에 끝나 다시 나타났을 때, `Enter`로 새 window에 열지 않고 한 번에 숨긴다(열려 있지 않은 백그라운드 세션이면 목록에서 숨고, 창의 세션이면 요약의 `done`·`fail`에서 빠진다). 완료·실패가 아닌 행에서는 알림만 나온다. `agentmon.sh ack <행 키>`로도 한다(행 키: `bg-<jobId>` 또는 `<서버 pid>-<pane 번호>`. 표시했으면 0, 대상이 아니면 1, 없는 행이면 2). `--help`가 머리 주석 30줄에서 끊기던 것도 끝까지 나오게 했다.
  - 단축키가 "핸들이 잘못되었습니다"로 실패하던 문제(1.29.1): psmux 3.4.0은 pane에 Ctrl+C를 전달할 때(`send-keys C-c` 등) 그 pane의 콘솔에 잠깐 붙었다 떨어지면서 서버의 표준 핸들이 죽은 채로 남는다. 그 뒤로 서버가 띄우는 `run-shell -b` 작업은 핸들을 물려받다 실패해, `Alt+n`·`Alt+e`·`Alt+s`·`Alt+w`·`Alt+a`를 누르면 하단에 `run-shell: ... agentmon.sh jump working ...: 핸들이 잘못되었습니다. (os error 6)`가 뜨고 이동하지 않았다(agentmon 스크립트는 실행되지 않는다). psmux 이슈 #819로 3.4.0 이후 master에서 고쳐졌지만 아직 릴리스가 없어(winget·GitHub 모두 3.4.0이 최신), `config/psmux.conf`의 이 다섯 바인딩에서 `-b`를 뺐다. `-b` 없는 `run-shell`은 이 버그에 걸리지 않고, jump가 psmux를 다시 불러도 멈추지 않는다(서버 경로에서 rc 0·0.7초). 연달아 누르면 앞의 jump가 끝난 뒤 다음이 돌아 차례로 넘어간다. 이미 설정했다면 `/sysmon:install --psmux`를 다시 실행하고, 떠 있는 psmux에는 각 키를 `-b` 없이 `bind-key -n M-w run-shell "..."`로 다시 등록한다. 서버를 다시 띄워도 다음 Ctrl+C 전달 때 다시 생긴다. ``Alt+` ``(popup)은 `run-shell`이 아니라 바꾸지 않았다.
  - popup을 빨리 띄우기(1.29.2): ``Alt+` ``을 누르고 목록이 뜨기까지 2~3초 걸렸다. 그중 1초 남짓은 psmux 3.4.0이 popup 명령을 무조건 `pwsh -NoProfile -Command`로 감싸 실행하는 몫이라 agentmon에서 줄일 수 없다(psmux master에서는 popup이 `default-shell`을 따르도록 고쳐졌고 아직 릴리스가 없다. 나오면 Git Bash로 바로 떠서 그만큼 빨라진다). agentmon이 첫 화면을 그리기까지의 시간을 줄였다(psmux 창 안에서 잰 값 평균 약 0.9초 → 0.4초, popup 전체 약 1.6~1.9초 → 1.3초): ① 세션 파일·데몬 목록을 `read -d ''`(1바이트씩 읽어 4KB에 30ms쯤) 대신 글자 수(`read -N`)로 한 번에 읽는다 ② psmux 위치를 `command -v`(하위 셸, 70~120ms) 대신 한 번 찾아 `~/.claude/agentmon/psmux.path`에 남겨 쓰고, 그 경로가 없어졌을 때만 내장 `hash`로 다시 찾는다 ③ 입력 모드를 바꾸는 `stty`가 화면 크기(`size`)도 함께 받는다(`checkwinsize`가 이 스크립트에서는 `LINES`·`COLUMNS`를 채우지 않아 크기를 읽으려고 `stty`를 한 번 더 부르고 있었다) ④ 세션 색은 저장해 둔 것으로 먼저 그리고, 바뀐 기록을 읽는 `grep`은 첫 화면을 그린 뒤에 띄워 다음 갱신(2초)에 받는다. 상태줄 요약·Alt jump도 ①②만큼 빨라진다. 설치본은 플러그인 업데이트 뒤 다음 세션 시작에 바뀌고, `~/.psmux.conf`는 바꾸지 않아도 된다.
  - 세션 색(1.9.0): `/color`로 정한 색은 세션 기록(`~/.claude/projects/<폴더>/<세션 id>.jsonl`)의 `{"type":"agent-color",...}` 줄에 남는다(마지막 줄이 지금 색). 기록이 수 MB라 처음 보거나 바뀐 기록만 grep 한 번으로 백그라운드에서 읽어 다음 갱신(2초 뒤)에 반영하고, 결과는 `~/.claude/agentmon/colors`에 남겨 popup을 다시 열 때 바로 쓴다. 그래서 색을 바꾸면 2초쯤 뒤에 보이고, popup이 뜨는 시간은 늘지 않는다. 새 세션은 첫 요청 뒤에야 기록 파일이 생기므로, 기록 파일을 못 찾은 세션도 갱신마다 작업 폴더로 짐작한 경로를 다시 확인한다. 모든 기록 폴더 검색은 폴더가 많으면 한 번에 100ms를 넘어 세션마다 3번까지만 한다(1.17.1, worklog도 같다. 1.17.0까지는 한 번 못 찾으면 화면을 다시 띄울 때까지 색이 보이지 않았다). 백그라운드 세션(`claude agents` 목록·`claude attach`로 여는 세션)은 데몬의 `~/.claude/jobs/<jobId>/state.json`의 `color`를 기록보다 먼저 쓴다(1.29.3, worklog도 같다). 그 파일의 `sessionId`(처음 세션 id)와 `resumeSessionId`(지금 기록의 세션 id) 모두에 그 색을 붙인다. 목록으로 연 세션은 `/clear` 뒤 새 기록에 `agent-color` 줄이 없고, 목록에서 정한 색도 기록에 남지 않아 1.29.2까지는 색이 없거나 예전 색으로 보였다.
  - 1.8.0에서 프롬프트 보내기(`i`)를 없앴다. popup이 떠 있는 동안 psmux는 `send-keys`와 `-p` 없는 붙여넣기를 대상 창에 전달하지 않고, `-p` 붙여넣기는 Claude Code가 붙여넣은 글로만 받아(Enter·Tab·방향키가 듣지 않음) popup을 닫아야만 보낼 수 있었다. 세션에 입력하려면 `Enter`로 그 창으로 이동한다.
  - 단축키(`--psmux`로 설정한 `~/.psmux.conf`, prefix 없이): `Alt+n` 입력 대기, `Alt+e` 실패, `Alt+s` 완료, `Alt+w` 작업 중 세션의 창으로 이동한다. 목록 순서(화면에 놓인 순서)대로 가고, 같은 키를 다시 누르면 그 상태의 다음 창으로 간다. 없으면 상태줄에 메시지가 뜬다. `Alt+a`는 가장 최근에 상태가 바뀐 세션, ``Alt+` ``은 목록을 popup으로 연다. 1.7.0에서 `Alt+m`을 ``Alt+` ``으로 바꿨다(`Alt+m`은 Claude Code에 그대로 넘어간다): 1.6.9 이하에서 설정했다면 `/sysmon:install --psmux`를 다시 실행하고, 이미 떠 있는 psmux에서는 `psmux unbind-key -n M-m`으로 옛 키를 지운다(`source-file`로 다시 읽어도 옛 바인딩은 남는다). 이동한 세션의 완료·실패는 확인한 것으로 표시된다.
  - 상태줄 오른쪽에 `● need 2 ✕ fail 1 ✓ done 3 ◐ 1` 요약이 5초마다 나온다(`agentmon.sh summary`. 입력 대기·작업 중은 모두, 실패·완료는 확인하지 않은 것만 센다).
  - 직접 부르기: `agentmon.sh jump <need|fail|done|working|latest> [현재 pane id] [현재 세션 이름]` (세션 이름이 없으면 `TMUX`의 서버로 찾는다. 1.5.2부터 `psmux.conf` 단축키가 세션 이름을 넘긴다), `agentmon.sh list`, `agentmon.sh sessions`(1.22.0, 목록 순서대로 `상태\t바뀐 시각\t세션 id\t원래 세션 id\t위치\t작업 폴더`. worklog가 쓴다).
- `worklog.sh`(1.24.0): agentmon popup에 떠 있는 Claude Code 세션의 작업 현황을 세션 하나에 한 줄로 보여 준다. 세션을 popup의 STATE 순서(입력 대기 → 실패 → 완료 → 작업 중 → 대기)로 묶고, 줄 맨 오른쪽에 현황 요약을 둔다. 이력은 쌓아 보이지 않는다. (1.21.0까지는 요청을 끝난 순서로 쌓는 로그 화면, 1.22.0~1.23.0은 세션 줄 아래 요청을 늘어놓는 화면이었다) 이 플러그인의 hook(`scripts/worklog-hook.sh`)이 `~/.claude/worklog/<날짜>.log`에 `시각(epoch)\t세션 id\t작업 폴더\t종류\t내용` 줄을 덧붙이고, 화면은 같은 요청의 줄을 하나로 합쳐 세션마다 마지막 요청만 쓴다. psmux 안팎 모든 세션을 기록하고, 서브에이전트의 이벤트는 적지 않는다. `worklog.sh`를 설치해야(`~/.claude/scripts/worklog.sh`) 기록을 시작한다.
  - 요청 기록: 요청 요약은 `UserPromptSubmit`의 프롬프트 앞부분(줄바꿈은 공백으로, 120자까지. 슬래시 커맨드는 `/이름 인자`)이고, 시각은 요청을 보낸 때다. 상태는 진행 중(`◐`), 승인 대기(`● 승인 대기: <이유>`, 이유는 agentmon NOTE와 같다. `PreToolUse`(AskUserQuestion·ExitPlanMode)·`PermissionRequest`·`Elicitation`. 같은 요청에 hook이 두 번 오므로 마지막 기록이 승인 대기이고 60초 안이면 다시 적지 않는다. 다음 도구 실행(`PostToolUse`·`PostToolUseFailure`)이나 `PermissionDenied`로 진행 중으로 돌아간다), 완료(`✓`, `Stop`), 오류로 멈춤(`✕`, `StopFailure`), 사용자가 중단(`○`, `Interrupt`)이다. 끝나면 결과 칸에 `완료 · 2분 13초 · 명령 5 (실패 1) · 커밋 1: <메시지 첫 줄>`처럼 걸린 시간, Bash·PowerShell 명령 수(실패 수), 커밋 수와 마지막 커밋 메시지(`-m "…"`·`-m '…'`·heredoc에서 찾는다)가 나온다.
  - 사람이 쓰지 않은 프롬프트(teammate 메시지, 백그라운드 작업 알림 등)로 시작된 턴은 요청으로 치지 않아 기록하지 않는다. 진행 중인 요청은 `~/.claude/worklog/sess/<세션 id>.req`에 두고 명령마다 한 줄씩 덧붙여 센다. 세션 현황(마지막 요청·마지막 긴 요청 요약, 상태와 결과, 시작 시각, 그날 요청 수)은 `sess/<세션 id>.work`에 둔다(1.26.0, agentmon NOTE용). 앞 요청이 끝나기 전에 새 요청이 오면 앞 요청을 `다음 요청으로 이어짐`으로 닫는다.
  - 1.15.0까지 남긴 이력(명령마다 한 줄, 작업 항목, 응답마다 `작업 완료`)은 줄 하나를 요청 하나처럼 쓴다.
  - 세션(1.24.0): 세션 상태와 순서는 `agentmon.sh sessions`(같은 폴더의 설치본)에서 받아 popup과 같다(같은 상태 안에서는 화면에 놓인 순서). popup이 숨긴 백그라운드 세션, Claude가 끝난 창(종료됨), agentmon 목록에 없는 세션(끝났거나 psmux 창 밖)은 보이지 않는다. 한 번에 0.5초쯤 걸려 화면에서는 2초마다 백그라운드로 부르고 끝나면 반영한다. 백그라운드로 보낸 세션은 처음 id와 지금 id의 요청을 합친다. agentmon.sh가 없으면 세션이 보이지 않는다.
  - 화면(`worklog`): 맨 윗줄 오른쪽에 상태별 세션 수(`● need 1  ✕ fail 0 …`), 묶음 머리줄 `● 입력 대기 2 ────`, 세션 줄 `<상태 아이콘> <색 ■> <이름>  <WINDOW>  <AGE>  <현황>`이다(WINDOW·AGE는 agentmon과 같다). 이름은 `/rename` 이름(`~/.claude/sessions/*.json`의 `name`), 이름이 없으면 작업 폴더 이름을 회색으로 쓰고, `/color` 색이 없으면 회색 `□`이다. 색은 agentmon과 같이 세션 기록의 `agent-color` 줄을 grep으로 읽는다(처음 보거나 바뀐 기록만, 5초에 한 번). 백그라운드 세션은 `~/.claude/jobs/<jobId>/state.json`의 `color`를 먼저 쓴다(1.29.3). 현황은 `<마지막 요청 요약>  <상태>`다. 요청 요약은 마크다운 머리 기호(`#`·`-`·`*`·`>`·`1.`만인 낱말, `` ` ``·`**`)를 뺀 프롬프트 앞부분이고, `응`·`그렇게 수정해줘`처럼 10글자 이하의 짧은 답이면 무슨 작업인지 보이도록 그 세션의 앞선 긴 요청을 뒤에 붙인다(`그렇게 수정해줘 ← <앞선 요청>`, 1.24.1. 잘려도 짧은 답은 보인다), 상태는 진행 중이면 `진행 중 · 2분 10초`(승인 대기면 `승인 대기: <이유> · …`), 끝났으면 결과 칸(`완료 · 2분 13초 · 명령 5 · 커밋 1: …`, 전날 요청이면 `· 어제`)에 `· 오늘 N건`을 붙인다. 요청이 없으면 `요청 기록 없음`이다. 오늘과 전날 이력을 읽어 자정을 넘겨 일하는 세션도 보이고, 자정이 지나면 새 날로 넘어간다. 이력 파일은 열어 둔 채 덧붙는 줄만 1초마다(`WORKLOG_INTERVAL`) 이어 읽는다. 진행 중인 요청이 끝나기 전에 같은 세션의 새 요청이 오면 앞 요청은 `끝 기록 없음`으로 닫는다. `↑↓`(`k`/`j`)·PgUp/PgDn·Home/End(`g`/`G`) 스크롤, `q` 종료. 1.23.0까지의 날짜 이동(`←→`·`t`·`worklog -1`)·세션 고르기(`s`/`S`/`a`)·`e`·`c`·`WORKLOG_RECENT`는 없앴다.
  - `worklog list`는 현황을 한 번 출력한다. 30일(`WORKLOG_KEEP_DAYS`)이 지난 이력과 보조 파일은 `worklog`를 띄울 때 지운다. 세션 이름·색은 `~/.claude/worklog/names`에 남겨 다시 띄울 때 바로 쓴다.
- 같은 커맨드에서 `~/.psmux.conf`도 설정할 수 있다. (`/sysmon:install --psmux`, 묻는 질문에서 고를 수도 있다) 설정 원본은 `plugins/sysmon/config/psmux.conf`이고, `default-shell`에는 이 PC의 Git Bash 경로가 들어간다. 기존 파일이 다르면 `~/.psmux.conf.bak`으로 백업한 뒤 바꾼다. 새 psmux 세션부터 적용된다. psmux가 단축키·상태줄 명령을 PowerShell로 실행하므로, agentmon 명령에는 공백 없는 Git Bash 경로(`C:/PROGRA~1/Git/bin/bash.exe`)와 설치 폴더 경로가 들어간다. 1.3.0 이하에서 설정했다면 `/sysmon:install --psmux`를 다시 실행해야 agentmon 단축키가 생긴다(기존 파일은 `.bak`으로 백업).
- 플러그인이 업데이트되면 다음 세션을 시작할 때 SessionStart hook이 설치본을 새 버전으로 바꾼다. 설치한 적이 없는 스크립트는 건드리지 않는다. 임시 파일에 쓴 뒤 이름을 바꿔 교체하므로 실행 중인 모니터는 깨지지 않고, 다시 실행하면 새 버전이 된다. 설치본을 직접 고쳐 썼다면 이때 덮어쓰인다. `~/.psmux.conf`는 건드리지 않는다.
- Windows Git Bash(Bash 5.0 이상)에서만 동작한다. `powershell.exe`로 자원을 수집하고 `cygpath`를 쓰므로 Linux·macOS·WSL에서는 실행되지 않는다.
- 플러그인 없이 쓰려면 `bash plugins/sysmon/scripts/install.sh --alias [--psmux]`를 Git Bash에서 실행해도 된다.

### report 플러그인 (Claude 세션 기반 업무보고)

같은 marketplace에 있는 별도 플러그인이다. git이 아니라 이 PC의 **모든 프로젝트의 Claude Code 세션 기록**(`~/.claude/projects/*/*.jsonl`)에서 그날 한 일을 뽑아 일일·주간 업무보고를 쓴다. 각 저장소의 그날 본인 커밋과 그날 고친 작업계획서의 진행 상태를 근거로 붙인다. workflow와는 따로 설치하고 버전도 따로 올린다. (`plugins/report/.claude-plugin/plugin.json`과 `marketplace.json`의 `report` 항목)

```
/plugin install report@workflow-tools
/report:daily            # 오늘. 어제는 /report:daily 어제, 날짜는 /report:daily 2026-12-14 또는 261214
/report:weekly           # 이번 주. 지난주는 /report:weekly 지난주
```

- **일일 보고** `/report:daily`: `~/.claude/reports/daily/YYMMDD.md`에 `1. 금일 실적` / `2. 진행 중 · 미결` / `3. 명일 계획 (초안)` / `4. 이슈 · 협의 필요 (초안)`과 접은 참고(프로젝트별 작업 시간대·커밋·제외 폴더 수)를 제출용 개조식으로 쓴다. 실적은 프로젝트 아래 큰 업무 단위(로드맵·작업계획서·작업 브랜치) 1~3개와 각 업무의 주요 업무 2~4줄로 쓰고, 계획 작성·리뷰·simplify·머지 같은 진행 단계는 줄로 쓰지 않는다. push·MR·머지 상태는 실적에 쓰지 않고 미결에만 쓴다. 이름이 같은 프로젝트는 하나로 묶고, 다른 이름(예: `cpf`·`cpf_api`)은 따로 둔다. 미결은 업무 단위마다 한 줄이다. 대화창 요약도 프로젝트 아래에 업무를 묶어 보여 준다. 개별 커밋은 접은 참고에만 둔다. 대화창에는 파일 경로와 실적 요약, 제외한 폴더를 보여 준다. 같은 날짜 파일이 있으면 물어보고 `.bak`으로 백업한 뒤 새로 쓴다.
- **주간 보고** `/report:weekly`: 그 날짜가 속한 주의 월~금 일일 파일을 모아 `~/.claude/reports/weekly/YYMMDD.md`(월요일 날짜)에 쓴다. 일일 파일이 없는 날은 세션 기록에서 새로 뽑아 채우고(일일 파일은 만들지 않음), 토·일은 작업 기록이 있을 때만 넣는다. 일일 보고와 같이 큰 업무 단위로 쓰고, 여러 날에 걸친 같은 업무는 주 단위 하나(기간·커밋 수)로 묶고 그 아래에 그 주의 주요 업무를 쓴다.
- **하루 기준**: PC 현지 시각 00:00~24:00. 세션 기록의 시각(UTC)을 현지 시각으로 바꿔 자른다.
- **보고서 저장 위치**: `~/.claude/reports` 아래라 어느 저장소에도 커밋되지 않는다. 보고서에는 요청·결과 원문을 옮기지 않고 요약만 쓴다. 추출 스크립트는 `password=…`·`ghp_…`·`sk-…`처럼 형태가 뚜렷한 값만 `<민감정보>`로 가리므로, 제출 전에 내용을 확인한다.
- **제외 설정** `~/.claude/reports/config.json`: 시험·임시 세션을 작업 폴더 경로 패턴으로 뺀다. 파일이 없으면 첫 실행 때 기본값으로 만든다. 패턴은 `*`(아무 글자)·`?`(한 글자) glob이고, 경로의 `\`를 `/`로 바꿔 대소문자 없이 경로 전체에 맞춘다. 세션의 첫 작업 폴더가 맞으면 그 세션을 뺀다. `claude -p`로 돈 세션도 패턴에 걸리지 않으면 포함한다.

  ```json
  {"exclude": ["*/AppData/Local/Temp/*", "/tmp/*", "*/var/folders/*", "*-fixtures*", "*/.claude/jobs/*",
               "C:/intellij/wf-*", "*/flowtest-*"]}
  ```

  앞의 다섯 개가 기본값(OS 임시 폴더, `fixtures`, 백그라운드 작업 폴더)이다. 시험 저장소를 따로 두는 폴더(위 예의 `wf-*`·`flowtest-*`)는 각자 더한다. 첫 보고 때 대화창에 나오는 제외 폴더 목록과 보고서의 프로젝트 목록을 보고 고친다.
- **Node.js 18 이상 필요**: 세션 기록 추출은 `plugins/report/scripts/extract.mjs`(외부 패키지 없음)가 하고, 보고서 문장은 커맨드(Claude)가 쓴다. Node가 없으면 커맨드가 설치를 안내하고 멈춘다. 직접 실행해 볼 수도 있다: `node plugins/report/scripts/extract.mjs --date 2026-12-14 > out.json`
- **세션 기록 보존 기간**: Claude Code는 `cleanupPeriodDays`(기본 30일)가 지난 세션 기록을 지운다. 지난 날짜는 기록이 없을 수 있으므로 일일 보고를 그날그날 만들어 두면 주간 보고가 그 파일을 쓴다. 더 오래 남기려면 `~/.claude/settings.json`의 `cleanupPeriodDays`를 늘린다.
- **세션 기록 형식**: 공식 문서가 없는 내부 형식이다. Claude Code가 형식을 바꾸면 추출 결과가 비거나 줄 수 있다. 그때는 `tools/report-test/test.mjs`의 가짜 기록을 새 형식으로 고치고 스크립트를 맞춘다.

## 버전 올리기 (GitHub로 배포할 때)

GitHub marketplace로 설치한 플러그인은 `~/.claude/plugins/cache/workflow-tools/workflow/<버전>/`에 **버전별로 복사**된다. 버전 번호가 같으면 파일을 고쳐 push하고 marketplace를 업데이트해도 설치본이 바뀌지 않는다. (`/plugin update`가 `already at the latest version`이라고 나온다)

고친 내용을 배포할 때마다:

1. 두 파일의 버전을 같은 값으로 올린다.
   - `plugins/workflow/.claude-plugin/plugin.json`의 `version`
   - `.claude-plugin/marketplace.json`의 `metadata.version`과 `plugins[].version`
   - 기준: 커맨드·skill·agent의 동작이 바뀌면 minor(`1.1.0` → `1.2.0`), 문구 수정·버그 수정만이면 patch(`1.1.0` → `1.1.1`). 이전 계획서와 호환되지 않게 형식을 바꾸면 major.
   - 새 커맨드·skill·agent를 추가했으면 `marketplace.json`·`plugin.json`의 `description`도 함께 고친다.
   - `CHANGELOG.md` 맨 위에 같은 버전 번호로 절을 추가한다. 계획서 템플릿·규칙 블록이 바뀌었으면 `계획서 형식` 줄을 쓴다.
2. 커밋하고 GitHub `main`에 push한다. (버전을 올린 커밋이 push되어 있어야 한다)
3. 쓰는 쪽에서 받는다.
   ```
   /plugin marketplace update workflow-tools
   /reload-plugins
   ```
   - marketplace 업데이트 결과에 `1 plugin bumped`가 나오면 새 버전을 받은 것이다. 나오지 않으면 `/plugin update workflow@workflow-tools`를 실행한다.
4. 새 버전이 설치됐는지 확인하려면 `~/.claude/plugins/cache/workflow-tools/workflow/` 아래에 새 버전 폴더가 생겼는지 본다. `~/.claude/plugins/marketplaces/workflow-tools/`는 marketplace 저장소의 사본일 뿐, 실제로 실행되는 설치본이 아니다.

## 문서 언어 (커맨드·skill·agent를 고칠 때)

커맨드·skill·agent 문서의 지시문은 영어로 쓰고, 출력은 한국어로 낸다. 같은 규칙을 한국어로 쓸 때보다 커맨드를 읽는 데 드는 토큰이 적다. (1.20.0 시험: `workflow-do` 한 번 읽기에 약 1.6만 토큰, 14% 감소)

- 각 문서 앞의 `## Language` 절이 출력 언어를 정한다. 사용자에게 하는 질문·보고는 한국어 합니다체, 계획서·로드맵·usecase 문서·CLAUDE.md·커밋 메시지는 한국어다.
- **백틱 안의 한글은 계약 문자열이다.** 섹션 제목(`5. 작업 항목`), 상태 값(`대기`·`진행`·`완료`), 표시(`(미결)`, `(단독 커밋)`), 결정 단계·이력 구분 값, 선택지, 알림 줄 형식은 계획서에 그대로 쓰이고 `plan-progress.sh`와 다른 커맨드가 그 글자로 찾는다. 번역하지 않는다.
- 파일에 쓰는 형식(계획서·usecase·로드맵 템플릿, skill의 `4. 결과 형식`, 실패 상세·기록 파일·PR 본문 초안 형식)과 `templates/` 아래 파일은 한국어 그대로 둔다.
- 다른 문서가 한글 제목을 정규식으로 찾는 곳은 제목을 한글로 시작한다. (예: skill의 `## 3. 점검 모드 (Check mode)`, `## 4. 결과 형식 (Result format)` — `workflow-do`가 `sed -n '/^## 3\. 점검 모드/,/^## 4\./p'`로 읽는다)
- 다른 문서가 이름으로 가리키는 장·이름표는 정의한 곳에 한글 이름을 괄호로 함께 둔다. (예: `**Editing the plan** (\`계획서 고치기\`)`) 다른 문서의 이름표를 가리킬 때는 그 문서에 있는 이름을 그대로 쓴다.
- frontmatter의 `description`·`argument-hint`는 `/` 메뉴에 보이므로 한국어로 둔다.
- 커맨드 문서는 실행하는 내내 모든 턴의 입력에 들어간다. 드물게만 쓰는 분기(다른 브랜치의 계획서 찾기, 예전 형식 올리기, 추가 지시 반영, 이전 실행 정리, 병렬 그룹, `코드 정리 및 리뷰` Phase, 로드맵 업무)는 `references/<커맨드>/`로 빼고, 본문에는 "언제 그 파일을 읽는지"만 남긴다. 빼낸 파일은 그 분기에 들어설 때만 Read로 읽는다. (1.22.0: `workflow-do` 124KB → 약 75KB. 첫 턴 지시문 적재 83.0K → 66.7K 토큰. 분리한 문서를 그 분기에서만 읽는 것을 E2E로 확인했다)
- 파일·브랜치·git 상태를 바꾸는 커맨드는 `/`로 직접 입력했을 때만 실행된다. (`disable-model-invocation: true` — Claude가 대화 맥락만 보고 스스로 실행하지 않는다) 셸 명령을 승인 없이 실행하는 세션을 띄우는 `workflow-auto`도 여기에 든다. 예외는 두 가지다.
  - `workflow-status`: 읽기 전용이라 Claude가 부를 수 있게 열어 두었다. "어디까지 했지?", "다음에 뭐 하면 돼?"처럼 진행 상황을 말로 물으면 Claude가 이 커맨드로 답한다.
  - skill 네 개(`db-design`, `api-design`, `ui-design`, `codex-review`): 커맨드가 Skill 도구로 불러야 하므로 열어 두었다. (아래 `skill` 참고)

## 커맨드

| 커맨드 | 설명 | 산출물 |
|--------|------|--------|
| `/workflow:workflow-init` | 기술 스택(Java·MyBatis·JSP·eGovFrame 3.x/4.x·React·TypeScript)을 감지해 공통 코드 규칙 파일과 git(커밋) 규칙 파일을 깔고, CLAUDE.md에 `명령`·`git` 섹션을 갖춘다. 프로젝트마다 한 번, 플러그인을 업데이트한 뒤 다시 실행 | `.claude/rules/workflow/*.md`, CLAUDE.md 섹션, `.claude/workflow-init.yaml` |
| `/workflow:workflow-roadmap <요구사항>` | 큰 작업(프로젝트 생성·스캐폴드·여러 기능)을 업무로 나눈 로드맵 생성·수정·현황. 로드맵 브랜치 생성 | `ai-work/roadmaps/YYMMDD_[summary]/README.md`, 업무 파일 `NN_[업무].md` |
| `/workflow:workflow-plan <요구사항 \| @업무 파일>` | 요구사항 → 작업계획서 생성, git branch 추천/생성. 로드맵 업무 파일이면 로드맵 브랜치에서 그 업무의 계획서를 만든다 | `ai-work/plans/YYMMDD/HHMISS_[summary].md` |
| `/workflow:workflow-plan-review @<계획서>` | 범위가 크거나 복잡한 계획서 리뷰·보완 | 계획서에 리뷰 결과 반영 |
| `/workflow:workflow-do @<계획서> [항목 ID 또는 Phase]` | 계획서 기준으로 구현(코딩), 항목마다 진행 상황 갱신 | 소스 변경, 계획서 진행률 갱신 |
| `/workflow:workflow-usecase-plan @<계획서>` | Playwright MCP용 usecase 계획서 생성 | `ai-work/usecases/YYMMDD/HHMISS_[summary].md` |
| `/workflow:workflow-usecase-do @<usecase> [UC-01,...]` | usecase를 Playwright MCP로 실행하고 결과 체크 | usecase 계획서 갱신, `<usecase 파일명>_evidence/<실행 YYMMDD_HHMISS>/` 증적 |
| `/workflow:workflow-status [@<계획서> \| all]` | 로드맵·계획서·usecase 진행 현황(브랜치, 진행률, 진행중·미결 항목)과 다음에 실행할 커맨드. 다른 브랜치의 계획서도 브랜치를 바꾸지 않고 읽는다 | 없음 (읽기 전용) |
| `/workflow:workflow-auto [--budget USD] <요구사항 \| @문서 \| @업무 파일 \| @계획서>` | plan부터 usecase-do까지 질문을 추천안으로 정해 끝까지 자동 진행. 단계마다 새 `claude -p` 세션으로 실행하고, 시작 전에 한 번 확인한다. `@계획서`면 이어 간다 (아래 `자동 진행 (workflow-auto)`) | 각 커맨드의 산출물, 저장소 밖 실행 로그·요약 |

## skill

| skill | 설명 | 부르는 곳 |
|-------|------|-----------|
| `workflow:db-design` | DB 변경(테이블·컬럼·제약·인덱스·마이그레이션)을 설계·점검하는 기준과 `### DB 변경` 형식 | `workflow-plan`(설계), `workflow-plan-review`(점검 계획. 정의를 새로 쓰거나 다시 쓸 때 설계), `workflow-do`(점검 구현 — skill을 부르지 않고 `3. 점검 모드` 섹션만 읽는다. 설계 방향이 바뀔 때 설계) |
| `workflow:api-design` | API 변경(엔드포인트·요청·응답·오류 코드·권한·하위 호환)을 설계·점검하는 기준과 `### API 변경` 형식 | 위와 같음 |
| `workflow:ui-design` | 화면 변경(경로·요소·입력 검증·메시지·상태·권한별 노출·이동)을 설계·점검하는 기준과 `### 화면 변경` 형식. 시각 디자인은 다루지 않는다 | 위와 같음. `workflow-usecase-plan`은 이 정의의 요소 이름·문구를 usecase 대상·기대결과로 쓴다 |
| `workflow:codex-review` | Codex CLI로 작업계획서를 읽기 전용 교차 리뷰할지 묻는 기준과, 받은 지적을 확인해 리뷰에 합치는 기준. 실행 스크립트 `run.sh` 포함 | `workflow-plan-review` 2단계 (`codex` 명령이 있을 때만) |

- skill은 기준과 형식만 준다. 파일을 쓰거나 커밋하지 않고, 커맨드가 불렀을 때는 사용자에게 직접 묻지 않는다. 미정 사항을 돌려주면 커맨드가 묻고 결정 사항에 기록한다.
- 여럿이 함께 바뀌면 `db-design` → `api-design` → `ui-design` 순서로, 앞 정의를 가지고 다음 설계를 한다.
- `ui-design`은 요소를 usecase와 같은 `role "이름"` 표기로 쓴다. 그래서 구현 전에 쓴 usecase도 추측한 이름 대신 정의의 이름을 쓴다. (구현 전이면 여전히 `(가정)`이 붙고, 실행할 때 실제 화면과 대조된다)
- 설계 모드에서 찾은 관례는 정의의 `따른 관례` 줄에 근거와 함께 남는다. 점검 모드(`점검 계획`·`점검 구현`)와 정의를 다시 쓰는 설계 모드는 관례를 처음부터 다시 찾지 않고 이 줄을 재사용한다.
- `workflow-do`는 정의에 걸린 항목을 `[V]`로 바꾸기 전에 구현 결과를 정의와 대조한다. 정의와 같아야 검증 통과다.
- 결과는 변경 규모에 맞게 쓴다. 컬럼 몇 개 추가처럼 작은 변경은 바뀐 표만 쓴다.
- 관례가 없으면 기본값을 제안해 쓰고, 되돌리기 어렵거나 업무 규칙이거나 다른 팀에 영향을 주는 것만 미정 사항으로 묻는다.
- 커맨드 없이도 쓸 수 있다. (`/workflow:db-design 설계`, `/workflow:api-design 점검 계획 @<계획서>`, `/workflow:ui-design 설계`, 또는 대화에서 DB·API·화면 설계를 요청) 이때는 결과를 대화에만 보여 준다.
- skill을 쓸 수 없는 세션에서는 커맨드가 `${CLAUDE_PLUGIN_ROOT}/skills/<이름>/SKILL.md`를 직접 읽어 같은 기준으로 진행한다.

### Codex 교차 리뷰 (`codex-review`)

- [Codex CLI](https://github.com/openai/codex)가 설치되어 있으면 `workflow-plan-review`가 리뷰할 때마다 Codex에도 보낼지 묻는다. 기본은 `보내지 않음`이고, 이전 리뷰의 답을 다음 리뷰에 쓰지 않는다. 설치되어 있지 않으면 묻지 않는다.
- 보내면 Codex가 저장소를 읽기 전용으로 열람해 계획서·요구사항 문서·관련 소스를 읽고 지적만 돌려준다. 그 내용은 Codex 설정의 모델 제공자(기본 OpenAI)로 전송되고, 사용자의 Codex 사용량을 쓴다. 읽기 범위는 지시로만 제한하므로 저장소의 다른 파일도 읽힐 수 있다.
- Claude 리뷰와 동시에 돌고(2~3분), 받은 지적은 근거를 직접 확인한 뒤 중복·이미 정한 것을 빼고 리뷰에 합친다. 채택한 지적은 리뷰 결과 표에 `(Codex)`로 표시된다.
- Codex도 `workflow-plan-review`의 `리뷰 관점` 절(맨 앞의 `리뷰 입장` 포함)을 기준으로 읽는다. 리뷰 입장은 계획서를 변호하지 않고 그대로 구현했을 때 실패하는 곳을 찾되, 근거 없는 지적은 올리지 않는 것이다. 지적이 없는 관점은 리뷰 결과에 무엇을 대조했는지 남긴다.
- 계획서 리뷰에만 쓴다. 결함을 심은 계획서·코드로 잰 결과, 계획서 리뷰에서는 Claude가 반복해서 놓치는 유효 지적을 Codex가 보탰고 코드 diff 리뷰에서는 차이가 없었다.
- 모델·추론 수준·시간 제한은 환경 변수로 바꾼다. `WORKFLOW_CODEX_MODEL`(지정하지 않으면 `gpt-6.2-astra`이고, 계정에서 쓸 수 없으면 Codex 설정의 기본 모델로 한 번 다시 실행. 값을 지정하면 그 모델로 고정하고 다른 모델로 바꾸지 않는다. 빈 값이면 처음부터 기본 모델), `WORKFLOW_CODEX_EFFORT`(기본 `high`), `WORKFLOW_CODEX_TIMEOUT`(초, 기본 480. `timeout`·`gtimeout` 명령이 없는 macOS 기본 환경에서도 걸린다)
- 실제로 쓴 제공자·모델(예: `openai/gpt-6.2-astra`)은 결정 사항 `review · Codex` 행의 `비고`와 완료 보고에 남는다.
- Bash 도구가 없는 Windows 세션에서도 건너뛰지 않는다. `codex`는 PowerShell `Get-Command codex`로 확인하고, `run.sh`는 `scripts/run-bash.ps1`로 실행한다. Git Bash를 찾지 못했을 때만(래퍼 종료 코드 127) `Git Bash 없음`으로 건너뛴다.
- **비대화형 리뷰** (`claude -p` 등 질문 도구가 없을 때): 보내지 않고 멈추되, 보낼 수 있는 환경이면 질문 목록에 `Codex 교차 리뷰도 보낼지 (외부 전송)`를 넣는다. 이어지는 대화에서 "Codex에도 보내"처럼 **명시적으로** 동의하면 그 리뷰에서 보낸다. "추천안대로" 같은 일반 답은 동의로 보지 않는다.
- **프로젝트에서 끄기**: 외부 모델 전송이 허용되지 않는 프로젝트는 `.claude/settings.json`에 아래를 넣고 커밋한다. 그러면 묻지 않고 건너뛰어, 실행자가 동의해도 보내지 않는다. 회사 전체에 강제하려면 같은 `env`를 managed settings에 둔다. (프로젝트 설정은 개인의 `.claude/settings.local.json`이 덮어쓸 수 있지만 managed settings는 덮어쓸 수 없다) 모델까지 정해 두려면 `WORKFLOW_CODEX_MODEL`도 함께 넣는다.

  ```json
  { "env": { "WORKFLOW_CODEX": "off" } }
  ```

## 알림 hook (Windows 11)

플러그인을 설치하면 Claude가 사용자를 기다릴 때 Windows 11 토스트 알림을 띄운다. **기본으로 켜져 있다.** 알림은 Claude Code를 실행한 그 PC에만 뜨고 다른 PC나 팀원에게 가지 않는다.

| 상황 | hook 이벤트 | 제목 | 본문 |
|------|-------------|------|------|
| 질문 | `PreToolUse` (`AskUserQuestion`) | `<폴더> · 질문` | 첫 질문 문장 |
| 승인 대기 | `Notification` (`permission_prompt`, 승인 창이 뜨고 약 6초 뒤) | `<폴더> · 승인 대기` | 알림 메시지 |
| 오류로 멈춤 | `StopFailure` (API 오류로 응답이 멈춤) | `<폴더> · 오류로 멈춤` | `API 오류로 응답이 멈췄습니다` (입력에 오류 종류가 있으면 덧붙임) |
| 완료 | `Stop` (응답마다) | `<폴더> · 완료`. 백그라운드 작업이 남아 있으면 `<폴더> · 응답 끝남 (백그라운드 N개 실행 중)` | 응답의 첫 줄 (코드 펜스 줄을 건너뛰고 마크다운 기호를 뺌) |

- `<폴더>`는 작업 폴더 이름이다. 본문은 줄바꿈을 한 칸으로 바꾸고 100자에서 자른다. 토스트의 보낸 곳은 `Windows PowerShell`로 보이고, 클릭하면 알림만 닫힌다. (터미널 창으로 옮겨 가지 않는다) 화면에는 약 5~7초 떠 있고, 동시에 온 알림은 위로 쌓이지 않고 하나씩 차례로 뜬다. (놓친 알림은 알림 센터에서 본다)
- **알림 센터**: 같은 작업 폴더의 같은 종류 알림은 새 알림이 이전 알림을 대체한다. 그래서 폴더·종류마다 최신 1건만 남고, 남은 알림도 1시간 뒤 알림 센터에서 사라진다.
- **질문 중복 방지**: AskUserQuestion 질문 창도 약 6초 뒤 `permission_prompt` 알림을 낸다. 그래서 같은 세션에서 질문 알림 뒤 15초 안에 오는 승인 대기 알림은 띄우지 않는다. 질문에 곧바로 답한 직후 진짜 승인 창이 뜨면 그 승인 대기 알림 하나가 빠질 수 있다. (질문 표시 파일은 `%TEMP%\workflow-notify`에 둔다)
- **지원 범위**: Windows 11과 Git Bash(Git for Windows)가 필요하다. hook은 Git Bash로 `hooks/notify.sh`를 실행하고, 그 스크립트가 Windows PowerShell 5.1로 `hooks/notify.ps1`을 불러 토스트를 띄운다. BurntToast 같은 별도 설치는 필요 없다. macOS·Linux·WSL 안의 Claude, Windows 10에서는 아무것도 하지 않는다. Git Bash가 없는 Windows에서는 hook이 실패로 기록될 뿐 작업은 막히지 않는다.
- **막지 않음**: hook은 `async`로 돌고 항상 종료 코드 0으로 끝난다. 알림을 띄우지 못해도 Claude는 기다리지 않는다.
- **알리지 않는 실행**: `claude -p`·SDK처럼 비대화형이거나, VS Code 확장·데스크톱 앱처럼 자체 알림이 있거나, GitHub Action에서 실행하면 알리지 않는다. 이 구분은 `CLAUDE_CODE_ENTRYPOINT` 값(`sdk*`·`*vscode*`·`*desktop*`·`*github-action*`)으로 한다. 이 값은 공식 문서에 없어서 알려진 값만 건너뛰고, 모르는 값이나 값이 없으면 알린다. (Claude Code가 값을 바꾸면 알림이 멈추는 대신 중복될 수 있다) CI나 시험 스크립트에서 확실히 끄려면 `WORKFLOW_NOTIFY=off`를 둔다. (`tools/flow-test`의 E2E 스크립트는 이미 끈다)
- **보이지 않을 때**: 방해 금지 모드(집중 지원)이거나 Windows 설정 > 시스템 > 알림에서 `Windows PowerShell` 알림이 꺼져 있으면 토스트가 보이지 않는다.
- **본문 노출**: 질문 문장과 응답 첫 줄이 화면 구석에 보인다. 화면을 공유할 때는 끄는 편이 좋다.
- Claude Code 내장 알림은 hook과 별개로 그대로 동작한다. Windows 터미널에는 내장 데스크톱 알림이 없어 이 hook이 데스크톱 알림을 띄우는 유일한 경로다.

### 끄기

Claude Code는 플러그인 hook 하나만 끄는 설정이 없으므로 환경 변수로 끈다. 자기 PC에서만 끄려면 개인 설정 `~/.claude/settings.json`의 `env`에 넣고 Claude Code를 다시 시작한다. 프로젝트 전체에서 끄려면 프로젝트 `.claude/settings.json`에 넣고 커밋한다.

```json
{ "env": { "WORKFLOW_NOTIFY": "off" } }
```

이벤트별로 켜려면 `WORKFLOW_NOTIFY_EVENTS`에 켤 이벤트를 쉼표로 적는다. (`question`·`permission`·`error`·`done`. 비어 있으면 전부. 두 변수 모두 대소문자를 가리지 않는다) 예를 들어 응답마다 오는 완료 알림만 빼려면 다음과 같이 둔다.

```json
{ "env": { "WORKFLOW_NOTIFY_EVENTS": "question,permission,error" } }
```

## agent

| agent | 설명 | 부르는 곳 |
|-------|------|-----------|
| `usecase-runner` | usecase의 UC 하나를 Playwright MCP로 실행하고, 단계마다 usecase 계획서에 `[~]`/`[V]`/`[X]`를 기록한 뒤 결과를 돌려준다 | `workflow-usecase-do` (실행 대상 UC가 2개 이상인 새 형식 문서) |
| `item-implementer` | 작업계획서의 병렬 그룹(`(병렬 A)`) 항목 하나를 그 항목의 `파일:` 목록 안에서만 구현하고 결과를 돌려준다. 계획서·git·빌드·테스트는 건드리지 않는다 | `workflow-do` (병렬 그룹 실행) |

- `usecase-runner`: 화면 구조(snapshot) 같은 큰 Playwright 응답이 메인 대화에 쌓이지 않아, UC가 많아도 컨텍스트가 덜 찬다.
- `usecase-runner`: 브라우저 창은 그대로 보인다. (같은 Playwright MCP 서버를 쓴다) 터미널에는 UC마다 agent 하나로 접혀 보인다.
- `usecase-runner`: 브라우저는 UC마다 새로 연다. `workflow-usecase-do`가 UC를 시작하기 전에 예외 없이 `browser_close`하고 해상도를 다시 맞춘다. (직접 실행도 같다) 앞 UC의 로그인 세션·탭·storage·라우트는 다음 UC로 이어지지 않고, `선행:` UC가 이어 주는 것은 서버의 데이터뿐이다. console error도 UC마다 0건에서 센다.
- `usecase-runner`: 브라우저·환경을 바꾸는 단계(`run_code_unsafe`로 건 라우트 등)를 되돌리는 단계에는 `(정리)`가 붙는다. UC가 실패로 멈춰도 그 UC의 `(정리)` 단계는 실행하고 기록한다. `run_code_unsafe`는 브라우저 안 라우트·응답 가로채기(`page.route`·`unroute`)에만 쓰고, 서버·파일·외부 요청은 바꾸지 않는다.
- `usecase-runner`는 사용자에게 묻지 못한다. 요소가 애매하거나, 되돌리기 어려운 동작이거나, 버그인지 계획서 오류인지 판단이 필요하면 그 단계에서 멈추고 `확인 필요`로 돌려준다. 커맨드가 묻고 결정 사항에 기록한 뒤 그 단계부터 agent를 다시 실행한다.
- `usecase-runner`: 계정 값은 agent 프롬프트로 넘기지 않는다. agent가 `accounts.yaml`을 직접 읽어 도구 인자에만 넣는다.
- `item-implementer`는 같은 작업 트리에서 그룹 항목 수만큼(최대 3개) 동시에 실행된다. 그룹끼리는 동시에 돌지 않고 하나씩 실행한다. 손으로 고친 계획서에 한 그룹이 3개를 넘으면 `workflow-do`가 3개씩 나누어 차례로 실행한다. 항목마다 고칠 파일이 겹치지 않으므로 worktree를 쓰지 않는다. (Phase 커밋과 스테이징 규칙을 그대로 쓰기 위해서다) 검증(빌드·테스트·정의 대조)과 `[V]` 기록은 모든 agent가 끝난 뒤 메인이 항목마다 한다. agent가 애매한 점을 만나면 멈추고 `확인 필요`로 돌려주고, 커맨드가 물은 뒤 그 항목은 메인이 직접 이어서 구현한다.
- `item-implementer`는 셸 도구 없이 Read·Write·Edit·Glob·Grep만 쓴다. git·빌드·테스트 금지를 지시문이 아니라 도구 범위로 막는다. 계획서에 없어 스스로 정한 세부(검증 규칙, 처리 순서 등)는 `직접 정한 것`으로 따로 돌려주고, 커맨드가 그중 요구사항 수준인 것만 사용자에게 확인한다.
- agent가 백그라운드로 실행되는 환경에서도 커맨드는 그룹의 모든 agent 결과가 도착한 뒤에 결과 확인과 검증을 시작한다.
- `usecase-runner`: 한 단계의 결과 기록, 다음 단계의 `[~]` 표시, 다음 단계의 브라우저 호출을 한 메시지로 보낸다. (같은 메시지의 도구는 보낸 순서대로 실행되므로 `[~]`는 여전히 도구 실행 전에 남는다) 계획서만 고치는 턴을 없애기 위해서다. 도구가 MCP timeout으로 끝나면 다시 부르지 않고, `browser_snapshot`으로 확인 창이 열렸는지 본 뒤 이어 가거나 `확인 필요`로 돌려준다.
- `usecase-runner`의 단계 실행 규칙은 agent 파일 한 곳에 있다. UC가 1개이거나 예전 형식 문서이거나 agent를 쓸 수 없으면 커맨드가 그 파일을 읽어 직접 실행한다. agent가 Playwright 도구를 쓸 수 없으면 파일을 건드리지 않고 `실행 불가`를 돌려주고, 커맨드가 직접 실행으로 바꾼다.

### 병렬 구현 측정 (2026-11-21)

병렬 그룹 기준과 `item-implementer`를 정할 때 근거로 쓴 측정이다. 같은 샘플로 세 방식을 비교했다.

- 샘플: Node.js 프로젝트, 병렬 그룹 1개(항목 2개). 항목마다 파일 4개(소스 3 + 테스트 1)를 새로 쓰고 합계 약 300~440줄이다. 계획서에 정의 표가 있고, 확인이 필요한 사항은 넣지 않았다.
- 시간은 구현 시작부터 마지막 파일을 쓸 때까지다. 병렬 방식은 더 오래 걸린 쪽 기준이다. 검증·계획서 갱신 시간은 뺐다.

| 방식 | 시간 | 항목당 도구 호출 | subagent 토큰 | 테스트 |
|------|------|------------------|---------------|--------|
| 메인에서 순서대로 | 49.8초 | - | 0 | 22/22 |
| `item-implementer` 1.0.0 (도구 제한 없음) | 50.8초 | 4~7번 | 약 10.9만 | 47/47 |
| `item-implementer` 1.1.0 (도구 5개로 제한) | 48.5초 | 8번 | 약 4.4만 | 33/33 |
| fork (메인 대화 맥락을 물려받음) | 42.3초 | 4번 | 약 56.3만 | 33/33 |

- **이 크기에서는 병렬로 해도 거의 빨라지지 않는다.** agent는 계획서와 주변 코드를 다시 읽는 출발 비용이 있고, 시간의 대부분은 코드를 쓰는(출력하는) 데 든다. 작은 항목(파일 1~2개, 20줄 남짓)으로 한 예비 측정에서는 메인이 훨씬 빨랐다. 그래서 병렬 그룹은 복잡도 `중` 이상(새 로직이 있는 함수 여러 개, 약 100줄 이상, 또는 많은 탐색)인 항목만 묶는다. 파일 수만으로는 정하지 않는다. (한 줄씩 고치는 파일 4개는 `하`다) 측정한 샘플은 `중`이었고 속도는 메인과 비슷했다. 속도 이득은 `상`에서 크다.
- **도구 제한이 토큰을 줄였다.** 1.1.0은 1.0.0보다 토큰이 약 60% 적었다. agent가 처음에 받는 도구 정의가 줄어든 영향으로 보인다.
- **fork는 다시 읽기는 없어지지만 쓰지 않는다.** 시간이 약 15% 줄었지만, fork마다 메인 대화 전체를 입력으로 받아 토큰이 13배 들었다. 메인 대화가 길수록 더 커진다. 도구 제한도 걸 수 없다. 이번 측정은 대화가 유난히 길어서 fork에 불리했다.
- **병렬 구현의 확실한 이점은 속도보다 메인 컨텍스트다.** 각 항목의 탐색·작성 과정이 메인 대화에 쌓이지 않는다. 그 밖에 agent 쪽 테스트가 더 꼼꼼했다(경계값, 실패했을 때 저장되지 않는지, reset 복원).
- **측정의 한계**
  - 샘플을 메인이 직접 만들어서, 메인은 계획서를 다시 읽을 필요가 없었다. 실제 `workflow-do`에서도 메인은 준비 단계에서 계획서를 읽어 두므로 조건은 비슷하다. 다만 메인도 코드를 탐색해야 하는 항목이면 메인 쪽 시간이 늘어난다.
  - 1회씩만 측정했다.

## 공통 파일

| 파일 | 설명 | 쓰는 곳 |
|------|------|---------|
| `templates/roadmap-template.md`, `templates/roadmap-item-template.md` | 로드맵 README(`로드맵 관리 규칙`·`결정 · 이력 기록 규칙` 블록 포함)와 업무 파일 템플릿 | `workflow-roadmap`(작성·규칙 블록 갱신) |
| `templates/init/rules/*.md` | 프로젝트에 그대로 복사되는 공통 규칙 9개(`common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript`). `common`·`git`은 항상 깐다. LF로 고정 | `workflow-init` |
| `templates/plan-template.md` | 작업계획서 템플릿 (`진행 관리 규칙`·`결정 · 이력 기록 규칙` 블록 포함) | `workflow-plan`(작성), `workflow-do`·`workflow-plan-review`(예전 형식 계획서 올리기) |
| `scripts/plan-progress.sh` | 체크 표기를 세어 진행률·진행률 바·작업상태·Phase/UC 제목이 맞는지 확인한다. 다른 곳만 `적힌 값 → 맞는 값`으로 출력한다. 기본은 파일을 고치지 않고, `--fix`를 주면 그 값으로 고친다 (체크 표기의 상태와 `최종 갱신`은 고치지 않음. 종료 코드 1은 실행 오류일 때만). `--rules`를 주면 먼저 `<!-- 규칙 블록 -->` 줄을 템플릿의 규칙 블록으로 바꾼다 (작업계획서는 `plan-template.md`, 로드맵 README는 `roadmap-template.md`) | 계획서를 고치는 커맨드 모두와 `usecase-runner` (`진행 표시 확인`), `workflow-status`(현황 조회). `--rules`는 `workflow-plan`·`workflow-roadmap`이 새 문서를 쓴 직후 |
| `scripts/plan-mark.sh` | 작업계획서의 체크 표기 바꾸기(`--start`·`--done`·`--reset <ID,...>`)와 `8. 작업 이력` 행 추가(`--log <구분> <내용>`, 여러 번)를 한 번에 한다. 체크 표기를 바꾸면 `최종 갱신`을 같은 시각으로 고치고 `plan-progress.sh --fix`까지 돌린다. 첫 줄에 쓴 시각(`시각 <값>`)을 출력한다. 내용의 `\|`는 `\\|`로 바꾼다. 틀린 ID 등 하나라도 틀리면 파일을 고치지 않고 `실행 오류`·종료 코드 1 | `workflow-do` (`계획서 표시`) |
| `references/auto-mode.md` | 자동 추천 모드 규칙: 켜지는 조건(AskUserQuestion이 없고 시스템 프롬프트에 `WORKFLOW_AUTO=recommend` 줄), 추천 선택과 `(사용자 답 아님 — 자동 추천)` 기록, 멈추는 경우와 `자동 진행 멈춤:` 줄, 지키는 안전 규칙, 커맨드별 처리, 다음 줄 규칙 | `workflow-plan`·`workflow-plan-review`·`workflow-do`·`workflow-usecase-plan`·`workflow-usecase-do` (마커가 있을 때만 읽음) |
| `scripts/auto-run.sh` | `workflow-auto`의 드라이버. 단계마다 새 `claude -p`(`--permission-mode acceptEdits`, 셸·Playwright 허용, `--append-system-prompt "WORKFLOW_AUTO=recommend …"`)를 실행하고 결과 줄의 마지막 `다음:` 줄로 다음 단계를 잇는다. 멈춤 조건·비용 합계·잠금(`<git dir>/workflow-auto.lock`)·로그(`${TMPDIR:-/tmp}/workflow-auto/<저장소>-<시각>/`)·INT·TERM 처리. 종료 코드 0 완료 / 3 멈춤 / 1 실행 오류 / 2 인자 오류 | `workflow-auto` (백그라운드). 터미널에서 직접 실행할 수도 있다 |
| `references/workflow-do/*.md` | `workflow-do`에서 드물게 쓰는 분기를 뺀 문서 (`plan-location`·`additional-instruction`·`plan-format`·`uncommitted-changes`·`parallel-group`·`cleanup-review`·`roadmap`) | `workflow-do` (그 분기에 들어설 때만 읽음) |
| `scripts/run-bash.ps1` | Bash 도구가 없는 Windows 세션에서 bash 스크립트(`plan-progress.sh`, `plan-mark.sh`, codex-review의 `run.sh`)를 실행하는 래퍼. Git Bash를 `git --exec-path`에서 Git 루트까지 거슬러 `bin\bash.exe` → `usr\bin\bash.exe`로 찾고, 없으면 `Get-Command bash -All` 중 `System32`(WSL)·`WindowsApps`가 아닌 것을 쓴다. 한글 출력이 깨지지 않게 출력 인코딩을 UTF-8로 두고, 스크립트의 종료 코드를 그대로 돌려준다. 못 찾으면 `bash 없음`·127, `--find`는 고른 경로만 출력 | `plan-progress.sh`·`plan-mark.sh`·`run.sh`를 부르는 커맨드 모두와 `usecase-runner` (Bash 도구가 없을 때) |
| `hooks/hooks.json`, `hooks/notify.sh`, `hooks/notify.ps1` | 알림 hook. `hooks.json`이 네 이벤트에 `notify.sh <이벤트>`를 `async`로 건다. `notify.sh`는 Windows(Git Bash)이고 `WORKFLOW_NOTIFY`·`WORKFLOW_NOTIFY_EVENTS`·알리지 않는 실행(진입점 값)으로 꺼져 있지 않을 때만 `powershell.exe -File notify.ps1`로 hook 입력을 넘긴다. `notify.ps1`이 입력 JSON으로 제목·본문을 만들고 Windows 11·진입점·`stop_hook_active`·질문 직후의 승인 대기를 가린 뒤 WinRT 토스트를 띄운다(같은 폴더·종류는 대체, 1시간 뒤 만료). 둘 다 항상 0으로 끝난다 | Claude Code (플러그인 hook. 위 `알림 hook` 절) |

- 스크립트는 bash로 실행한다. (Windows는 Git Bash) Bash 도구가 없으면 커맨드가 `[Console]::OutputEncoding = [Text.Encoding]::UTF8; powershell -NoProfile -ExecutionPolicy Bypass -File "<플러그인>/scripts/run-bash.ps1" <스크립트> <인자...>`로 실행한다. (앞의 설정이 없으면 바깥 PowerShell이 래퍼의 UTF-8 출력을 cp949로 읽어 한글이 깨진다) 래퍼가 127(Git Bash 없음)을 내거나 래퍼 자체를 실행하지 못하면(실행 정책 차단 등. 사유는 `run-bash.ps1 실행 불가 — <오류 요지>`) 예전처럼 직접 센다. 직접 실행할 수도 있다: `bash plugins/workflow/scripts/plan-progress.sh ai-work/plans/YYMMDD/HHMISS_xxx.md`
- `run-bash.ps1`과 그 시험 `tools/run-bash-test/test.ps1`은 PowerShell 5.1이 한글을 읽도록 UTF-8 BOM으로 저장한다. 래퍼를 고치면 `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-bash-test/test.ps1`로 확인한다. (정상 실행, 인자·종료 코드, 한글 출력·인자, PortableGit 배치, `System32`·`WindowsApps` 제외, 못 찾음)
- 알림 hook을 고치면 `bash tools/notify-test/test.sh`(`notify.sh`. 가짜 powershell로 OS·끄기 설정·이벤트 목록·종료 코드)와 `powershell -NoProfile -ExecutionPolicy Bypass -File tools/notify-test/test.ps1`(`notify.ps1`을 `WORKFLOW_NOTIFY_DRYRUN=1`로 실행해 제목·본문·자르기·특수문자·빈 값·깨진 입력·Windows 11·`stop_hook_active`·진입점, 백그라운드 작업 제목, 대체용 Tag, 질문 직후 승인 대기 건너뛰기, 그리고 `hooks.json`)로 확인한다. 둘 다 토스트를 띄우지 않는다. `notify.ps1`과 `test.ps1`도 UTF-8 BOM으로 저장한다.
- `.sh` 파일은 `.gitattributes`로 LF로 고정한다. (CRLF로 받으면 bash에서 깨진다)
- 스크립트는 macOS 기본 도구에서도 돌아야 한다. macOS의 `/bin/bash`는 3.2이고 awk·grep·sed는 BSD판이며 `timeout` 명령이 없다.
  - bash: `mapfile`·`readarray`, 연관 배열(`declare -A`), `${var,,}`·`${var^^}`, `|&`를 쓰지 않는다. `set -u`에서 빈 배열을 `"${arr[@]}"`로 펼치면 3.2는 오류를 낸다. 변수 바로 뒤에 한글을 붙일 때는 `${cnt}개`처럼 중괄호로 감싼다. (`$cnt개`는 UTF-8 환경의 macOS bash 3.2가 `cnt개`를 변수 이름으로 읽는다. `LC_ALL=C`를 둔 스크립트는 괜찮지만 감싸 두는 편이 안전하다)
  - awk: POSIX 문법만 쓴다. (`gensub`·`asort`·`IGNORECASE`, 정규식의 `\s`·`{n}` 같은 gawk 확장 금지. `-v BINMODE=3`은 다른 awk에서 그냥 변수라 괜찮다)
  - 명령 출력: macOS `wc -l`은 숫자 앞에 공백을 붙이므로 문자열로 비교할 때는 `| tr -d ' '`를 붙인다.
  - 명령 옵션: `sed -i`(BSD는 `-i ''`), `date -d`, `readlink -f`, `grep -P`, `stat -c`를 쓰지 않는다. `timeout`은 있을 때만 쓰고 없으면 대신할 방법을 둔다. (codex-review `run.sh`의 bash 타이머)
- **스크립트 CI** (`.github/workflows/scripts-test.yml`): 스크립트·템플릿·시험을 바꿔 push하면 Ubuntu·macOS·Windows에서 `plan-mark`·`plan-progress`·init 템플릿·codex-review·`notify.sh`·`auto-run.sh`·report `extract.mjs` 시험을 돌린다. (Windows는 `run-bash.ps1`·`notify.ps1` 시험도) macOS는 Homebrew 도구가 있어도 `/bin/bash`와 `/usr/bin`의 awk·grep·sed를 PATH 앞에 두고 돌린다.
- report `extract.mjs`를 고치면 `bash tools/report-test/test.sh`로 확인한다. (`TZ=Asia/Seoul`로 가짜 세션 기록과 임시 git 저장소를 써서: 현지 자정 경계, 날짜 인자 오류, 메타·사이드체인·도구 결과·명령 출력 거르기, 명령 요청 변환, system-reminder 지우기, 자르기(이모지 경계), 결과 텍스트, 제외 패턴·설정 생성·깨진 설정, 깨진 줄, 수정 시각·하위 폴더 건너뛰기, 세션 제목, 민감정보 가리기, 그날 본인 커밋·머지 제외, worktree 묶기, `user.email` 없음, 작업계획서 진행 상태) 시험에는 Node.js 18 이상과 git이 필요하다.
- sysmon의 `worklog.sh`·`worklog-hook.sh`·`agentmon.sh`·`agentmon-hook.sh`를 고치면 `bash tools/sysmon-test/test.sh`로 확인한다. (임시 HOME에 가짜 이력·세션 파일·상태 파일을 두고, worklog는 가짜 `agentmon.sh`로, agentmon은 창 목록만 답하는 가짜 `psmux`로 돌린다: worklog 묶음 순서·세션당 한 줄·빠지는 세션·요약·짧은 답·전날 요청, hook의 `.work`(처음 쓸 때 이력에서 채우기, 승인 대기·재개·완료·중단, 날짜가 바뀔 때 요청 수), popup NOTE와 worklog 현황이 같은지, agentmon `sessions` 형식·순서와 백그라운드 세션 NOTE, 보다가 나간 백그라운드 세션(확인함으로 바뀌어 숨는지, 보지 않는 동안 끝난 세션·오래된 표시는 남는지, 다시 일하면 나타나는지, `summary`), `agentmon-hook.sh`의 watched 표시(보고 있는 완료·보지 않는 완료, 끝나자마자 나간 세션이 숨는지, 앞선 턴의 표시, 새 턴·중단·실패·서브에이전트, 백그라운드가 아닌 세션, `CLAUDE_PID`, psmux 창 안), 상태 유지(보고 있는 동안 상태 파일을 다시 쓰지 않는지, 세션 파일을 한 번 못 읽을 때, 끝난 작업 정리, 예전 `w` 칸), `ack`(백그라운드·창 세션, 이미 확인·작업 중·없는 행), psmux 위치 기억(남긴 경로가 없어지면 다시 찾기)·끝 줄바꿈 없는 세션 파일. 실제 `~/.claude`는 건드리지 않는다. Windows Git Bash 전용이라 CI에서는 돌리지 않는다)
- codex-review `run.sh`를 고치면 `bash tools/codex-test/test-run.sh`로 확인한다. (가짜 codex로 성공·형식 오류·인증 실패·사용량 한도·시간 초과·모델 재실행, `WORKFLOW_CODEX_TIMER=builtin`으로 bash 타이머)
- `auto-run.sh`를 고치면 `bash tools/auto-test/test.sh`로 확인한다. (가짜 claude를 PATH 앞에 두고: 다음 줄로 연결·완료, 계획서 미완료·경로 없음, 마지막 다음 줄만 씀·이스케이프·한글 수정 지시, 멈춤 줄, 결과 없음·`is_error`, 체인 밖 커맨드, 같은 프롬프트, 수정 횟수, 단계 수, 비용 한도, 넘긴 인자·env, 재개, 잠금(재사용된 PID 포함), TERM·HUP, 끝나지 않는 세션, 로드맵 업무 완료, 설치본 키·AskUserQuestion 차단, 하위 폴더에서 상대 경로 실행, 인자·실행 오류) 실제 모델로 하는 E2E는 `tools/flow-test/init-fixture.sh`로 만든 샘플에서 드라이버를 실행한다. ($10~40가 든다)
- `plan-progress.sh --fix`는 Phase·UC 제목 끝이 상태 꼬리(`— 대기 (0%)` 형식)일 때만 바꾸고, 꼬리가 없으면 제목 이름을 지우지 않고 끝에 붙인다. 상태 단어 뒤가 공백이나 `(`일 때만 꼬리로 보므로 `### Phase 1. 통계 — 완료율 계산 (100%)`처럼 상태 단어에 다른 글자가 바로 붙은 이름은 지우지 않는다. (손으로 쓴 `진행중`·`완료됨`·`대기중`은 꼬리로 본다) (`완료 건수 (100%)`처럼 상태 단어 뒤에 공백이 오는 이름은 설명이 붙은 꼬리와 구별할 수 없어 꼬리로 본다) 스크립트를 고치면 `bash tools/plan-progress-test/test.sh`로 확인한다. (제목 네 경우와 상태 단어로 시작하는 이름, 개수·`[x]`·상단 표·바·CRLF, `--rules`의 작업계획서·로드맵 README·CRLF·표시 줄 없음)
- `plan-mark.sh`를 고치면 `bash tools/plan-mark-test/test.sh`로 확인한다. (착수·완료·되돌리기, 쉼표 ID, 이력 여러 행의 순서와 위치, `|` 이스케이프, 이력만 붙이기, 틀린 ID·중복 ID·이력 표 없음이면 파일 그대로, 코드 블록·규칙 블록 줄 제외, CRLF) PowerShell에서 래퍼로 부를 때 인자의 큰따옴표 `"`는 PowerShell 5.1이 지우므로, 커맨드는 내용을 작은따옴표로 넘기고 큰따옴표를 쓰지 않는다.
- **커맨드 E2E 시험** (`tools/flow-test/`): `bash tools/flow-test/fixtures.sh <기준 디렉토리>`로 memo·auth 샘플 앱과 시나리오 S1~S6(UC 사이 세션, `(정리)` 단계, 비대화형 삭제 승인 없음, 서버 꺼짐, 원인별 다음 커맨드, 이슈 조회·보고 말투) 저장소를 만들고, `bash tools/flow-test/run.sh <기준 디렉토리> <시나리오> [이어서 보낼 말]`로 이 저장소의 커맨드를 `claude -p --plugin-dir`로 실행한다. 결과는 `<기준 디렉토리>/out/<시나리오>-N.jsonl`과 판정용 요약 `.txt`(마지막 보고, 도구 호출 순서, 비용, 끝난 뒤 health·남은 데이터)다. 시나리오당 $1~$10이 들고, 기준 디렉토리는 Claude Code 세션의 scratchpad 밖에 둔다. 1.17.0 확인 결과는 `ai-work/plans/261201/190951_usecase_run_plan_do_results.md`.
  - **init부터 시작하는 흐름** (S7): `bash tools/flow-test/init-fixture.sh <기준 디렉토리>`로 CLAUDE.md·`.claude/`가 없는 Node 할 일 앱(conventional 커밋 13개, 요구사항 문서 포함)을 만들고, `bash tools/flow-test/init-run.sh [--wait <초>] <기준 디렉토리> <new|cont> "<프롬프트>"`로 init → plan → do를 한 단계씩 실행한다. (`new`는 새 세션, `cont`는 마지막 세션을 이어 답을 보낸다) Bash 도구를 빼고(`--disallowedTools Bash`) 실행해 Bash 도구가 없는 Windows 세션의 동작을 본다. 요약 `.txt`에는 세션 도구의 Bash 유무, 진행 표시 스크립트의 첫 시도, 브랜치별 init 산출물 유무가 남는다. 1.19.0 확인 결과(init → plan → do 첫 Phase, 약 $5.5)는 `ai-work/plans/261201/231122_flow_handoff_fixes_results.md`.
- `workflow-do`·`workflow-plan-review`는 계획서를 템플릿과 비교해 예전 형식인지 본다.
  - 두 규칙 블록(`진행 관리 규칙`·`결정 · 이력 기록 규칙`)의 문구만 바꾸면, 진행 중인 계획서는 두 커맨드를 다음에 실행할 때 묻지 않고 새 문구로 바뀐다. (`8. 작업 이력`에 `계획 변경 — 규칙 블록 갱신`이 남는다)
  - 상단 표 행이나 `2. 결정 사항`·`8. 작업 이력` 표 머리글을 바꾸면 두 커맨드가 형식 올리기를 묻는다. 이때는 두 커맨드의 예전 형식 조건과 열 옮기는 규칙(`확정 내용` → `선택` 등)도 함께 고친다.

## 흐름

```
(프로젝트에 처음 쓸 때 한 번) workflow-init

(큰 작업이면) workflow-roadmap ─▶ 업무마다 아래 흐름 반복

workflow-plan ─▶ (복잡하면) workflow-plan-review ─▶ workflow-do ─▶ workflow-usecase-plan ─▶ workflow-usecase-do
                                                     ▲                                          │
                                                     └──────────── 실패 시 수정 후 재실행 ─────────┘
```

- `workflow-init`이 새 브랜치(기본 브랜치에서 실행하면 `chore/workflow-init`)에 커밋했으면 그 브랜치를 기본 브랜치에 합친 뒤 `workflow-plan`을 시작한다. (합치지 않고 시작해도 아래처럼 plan이 처리한다) 완료 보고가 이것을 안내하고 `다음: /workflow:workflow-plan <요구사항>` 줄로 끝난다.
  - 합치지 않고 init 브랜치에서 `workflow-plan`을 실행하면, 합쳐지지 않은 커밋이 init 산출물(`.claude/workflow-init.yaml`, `.claude/rules/workflow/`, CLAUDE.md `## 명령`·`## git`)만 바꾼 것을 알아보고 `현재 브랜치 기준`을 추천한다. 질문 본문에는 기본 브랜치 기준을 고르면 작업 브랜치에서 빠지는 파일·섹션과, 현재 브랜치 기준이면 init 커밋이 이 작업의 PR에 함께 들어간다는 것을 적는다. 현재 브랜치 기준이면 작업 브랜치는 `생성 안 함`이 아니라 init 브랜치에서 새로 갈라 만드는 것을 추천한다.
  - `workflow-status`는 init 기록 파일이 현재 브랜치에 없고 다른 로컬 브랜치에만 있으면 알림 한 줄을 적는다. (다음 커맨드 판정에는 쓰지 않는다)
- 어디까지 했는지 모르겠으면 언제든 `/workflow:workflow-status`로 계획서별 진행 현황과 다음 커맨드를 본다.
- 커맨드는 완료 보고를 `` 다음: `<커맨드>` `` 한 줄로 끝낸다. 실제 경로를 넣은 커맨드 하나이고, Claude Code의 prompt suggestion이 이 줄을 다음 프롬프트로 제안하게 해 Tab으로 받아 실행할 수 있게 한다. (제안은 Claude Code가 대화를 보고 정하므로 뜨지 않을 수 있다. `/config`의 Prompt suggestions가 꺼져 있거나 plan mode면 뜨지 않는다) 그대로 실행할 수 없으면(브랜치 전환이 먼저 필요하거나 할 일이 없으면) 이 줄을 쓰지 않는다.
  - 이 줄은 `workflow-auto` 드라이버(`scripts/auto-run.sh`)와의 계약이기도 하다. 드라이버는 결과 글에서 `` 다음: `/workflow:…` `` 형식의 마지막 줄과 그 앞의 `자동 진행 멈춤: <사유>` 줄을 읽어 다음 단계를 정한다. 이 형식을 바꾸면 드라이버와 `tools/auto-test/test.sh`도 함께 고친다.
- `workflow-do`·`workflow-usecase-do`·`workflow-status`의 다음 커맨드는 같은 상태에서 같은 것을 가리키고 서로를 되돌려 가리키지 않는다.
  - 작업항목은 모두 `[V]`이고 `(확인: usecase)` 기준만 남았으면: usecase 문서가 그 기준을 매핑하면 `workflow-usecase-do`, 매핑하지 않으면(또는 문서가 없으면) `workflow-usecase-plan`.
  - usecase 실행이 실패하면 원인으로 나눈다. 실제 화면이 정의와 같아 usecase 문서 쪽(단계 누락, 대상 이름, 전제)이면 `workflow-usecase-plan @<원본 계획서>`(기존 문서 갱신), 코드 쪽이면 `workflow-do @<원본 계획서> <수정 지시>`.
  - usecase 단계는 모두 `[V]`인데 반영 질문을 하지 못해(비대화형) 완료 기준이 남았으면 같은 `workflow-usecase-do`를 다시 안내한다.
  - 남은 항목·기준 없이 `(미결)`만 남았으면 `workflow-do`가 미결 확정까지 하고 끝낸다.
- `workflow-plan`은 리뷰 권장 조건(Phase 3개 이상, 작업항목 10개 이상, DB·API·화면 변경 모두 있음, 전제 불일치로 요구사항 줄임. `코드 정리 및 리뷰` Phase는 빼고 센다)에 맞으면 `workflow-plan-review`를, 아니면 `workflow-do`를 마지막 줄에 둔다. 판정은 `8. 작업 이력` 첫 행에 `리뷰 권장: <조건>`(또는 `없음`)으로 남기고, `workflow-status`·`workflow-roadmap`도 이 표시로 같은 권장을 낸다.
- `workflow-plan-review`는 지적의 근거를 소스·문서·git 기록으로만 확인한다. 서버를 띄우거나 브라우저로 동작을 확인하지 않는다. (띄운 프로세스·데이터가 남고, 화면 동작 확인은 usecase가 맡는다) 소스로 확인할 수 없는 동작을 근거로 한 지적에는 `(동작 미확인)`이 붙고, 그런 전제에 기댄 선택지는 설명에 확인하지 못했다고 적는다.
- `workflow-status`·`workflow-roadmap`의 미결·회귀·다음 커맨드 판정은 `workflow-do`·`workflow-usecase-do`와 같은 기준을 쓴다. 미결은 `workflow-do` 준비 3번과 같은 표현(`(미결)`, `미정`·`TBD`·`확인 필요`·`결정 필요`·`추후 결정`, 리뷰 조치 `미결`·`보류`)과 섹션으로 세고, `이전 문서`로 교체된 usecase 문서, 마지막 실행이 `브랜치 불일치`인 UC, 확인 방법이 `usecase`에서 바뀐 완료 기준, `취소`로 시작하는 로드맵 업무는 판정에서 뺀다.

## 자동 진행 (workflow-auto)

사람이 답하지 않고 위 흐름을 끝까지 잇는다. 각 질문은 추천안으로 정하고, 어느 정도 잘못된 추천의 리스크는 감수한다.

```
/workflow:workflow-auto 로그인 5회 실패 시 계정 잠금
  └ 시작 확인 한 번 → 드라이버(auto-run.sh)를 이 세션의 백그라운드로 실행
       단계 1: claude -p "/workflow:workflow-plan …"        ─ 마지막 줄 다음: `/workflow:workflow-plan-review @…`
       단계 2: claude -p "/workflow:workflow-plan-review @…" ─ 다음: `/workflow:workflow-do @…`
       …                                                     (단계마다 새 세션 = /clear와 같은 효과)
  └ 끝나면 단계별 표·비용·자동 추천 결정 목록을 보고
```

- **입력**: 요구사항 문장 또는 `@요구사항 문서` → plan부터. `@ai-work/roadmaps/<로드맵>/NN_*.md`(업무 파일 하나) → plan부터. 로드맵 `README.md`는 받지 않고 업무 파일을 고르라고 안내한다. `@ai-work/plans/<계획서>` → `workflow-status`가 가리키는 다음 커맨드부터 이어 간다. 앞에 `--budget <USD>`(기본 100), `--max-steps <N>`(기본 12), `--fix-rounds <N>`(기본 2)를 붙일 수 있다.
- **자동 추천 모드**: 드라이버는 단계마다 시스템 프롬프트에 `WORKFLOW_AUTO=recommend` 줄을 붙인다. 이 줄이 있고 AskUserQuestion이 없을 때만 다섯 커맨드가 `references/auto-mode.md`대로 질문의 `(Recommended)` 선택지를 골라 계속한다. 결정은 계획서 `2. 결정 사항`에 `<선택지> (사용자 답 아님 — 자동 추천)`으로 남아 사람의 답과 구분된다. 마커가 없는 비대화형 실행(`claude -p`)은 전처럼 질문 목록을 내고 멈춘다.
- **멈추는 경우**: 추천이 없거나 사용자만 아는 값이 필요한 질문(usecase의 URL·서버 기동 방법·계정 값 등), 추천이 사용자 행동을 전제하거나 `중단`인 질문, 작업 브랜치가 기본 브랜치여서 생긴 커밋 질문. 커맨드는 완료 보고의 `다음:` 줄 앞에 `자동 진행 멈춤: <사유>`를 쓰고 드라이버는 거기서 멈춘다. 드라이버는 이 밖에 결과 없음·오류, 다음 줄이 없는데 계획서가 `완료`가 아님, 체인 밖 커맨드(예: `workflow-roadmap`), 같은 프롬프트 반복, usecase 실패 수정(usecase-do → do) 횟수 초과, 단계 수 한도, 누적 비용 한도에서 다음 단계를 시작하지 않는다.
- **사람이 판정할 완료 기준**: `(확인: 사용자)` 기준은 `[ ]`로 두고 이어 간다. 그런 기준만 남으면 `자동 진행 멈춤: 사용자 확인 필요 (DoD-n)`로 끝나고 계획서는 `진행`으로 남는다. 대화형 세션의 `/workflow:workflow-do @<계획서>`에서 판정한다.
- **지키는 것**: Codex 교차 리뷰는 묻지도 보내지도 않는다. usecase의 되돌리기 어려운 단계, 계정 파일, 브랜치 불일치는 비대화형 규칙 그대로 처리한다. push·PR은 하지 않는다. 커밋은 계획서의 `커밋 방식`(새 계획서는 `자동`)을 따른다.
- **권한**: 각 단계 세션은 `--permission-mode acceptEdits`와 `Bash PowerShell Read Write Edit Glob Grep Skill Agent TodoWrite mcp__plugin_playwright_playwright` 허용, `--disallowedTools AskUserQuestion`으로 실행한다. 셸 명령을 승인 없이 실행하므로 **신뢰하는 저장소에서만 쓴다.** 플러그인은 `workflow-auto`를 부른 플러그인 디렉토리를 `--plugin-dir`로 넘기고, 설치본은 `workflow@workflow-tools`와 사용자·프로젝트 설정(`~/.claude/settings.json`, `.claude/settings.json`, `.claude/settings.local.json`)에 있는 `workflow@<marketplace>` 키를 모두 꺼서 두 벌이 함께 적재되지 않게 한다.
- **비용·시간**: 작은 샘플 전 과정이 약 22분·$12였다. (`ai-work/tests/261202_full_flow_speed.md`, 세션 기동은 단계당 약 6초) 비용 한도는 다음 단계를 시작하지 않는 기준이라 마지막 단계에서 넘을 수 있다.
- **로그**: 저장소 밖 `${TMPDIR:-/tmp}/workflow-auto/<저장소 이름>-<YYMMDD_HHMMSS>/`에 단계별 `step-N.jsonl`(stream-json)·`step-N.txt`(결과 글)와 `summary.txt`(단계 표·비용 합계·종료 사유)를 남긴다. 저장소 안에 두면 커맨드가 미커밋 변경으로 잡기 때문이다. 임시 폴더 정리로 지워질 수 있어 완료 보고에 요약을 옮긴다.
- **재개·리스크**: 드라이버는 Claude Code 세션의 백그라운드 작업이라 세션을 닫으면 멈춘다. (INT·TERM·HUP이면 자식 claude와 그 하위 프로세스를 끝내고, 진행 중이던 단계를 요약에 남기고, 잠금을 지운다) 계획서가 진행 상태를 들고 있으므로 `/workflow:workflow-auto @<계획서>`로 이어 간다. 같은 저장소에서 두 번 실행하지 않도록 `<git dir>/workflow-auto.lock`으로 막는다. (원자적으로 만들고, 적힌 PID가 살아 있어도 `/proc`으로 `auto-run.sh`가 아님을 알 수 있으면 죽은 잠금으로 본다) 요구사항이 애매하면 plan의 추천이 틀리고 그 위에서 뒤 단계가 진행될 수 있으니 완료 보고의 자동 추천 목록을 검토한다.
- 터미널에서 직접 실행할 수도 있다: `bash plugins/workflow/scripts/auto-run.sh --plugin-dir <플러그인 경로> "/workflow:workflow-plan <요구사항>"` (Claude Code 세션이 필요 없다)

## 코드 규칙 설치 (workflow-init)

여러 프로젝트의 코드 규칙을 **같은 문장**으로 통일한다. 플러그인은 rules를 직접 배포할 수 없으므로 커맨드가 프로젝트에 복사한다.

- **내장 `/init`과 다른 점**: 내장 `/init`은 코드를 분석해 프로젝트마다 다른 CLAUDE.md를 쓴다. `workflow-init`은 플러그인의 규칙 파일을 바이트 그대로 복사하므로 같은 플러그인 버전이면 모든 프로젝트의 규칙이 같다. CLAUDE.md에는 `workflow-plan`·`workflow-do`가 읽는 `## 명령`·`## git` 섹션만 없을 때 더한다.
- **파일 단위 소유**: `.claude/rules/workflow/` 아래 파일은 플러그인 소유다. 고치지 않는다. 다시 실행하면 템플릿과 비교해 플러그인이 고친 것은 업데이트를, 사람이 고친 것은 되돌림을 추천한다. (파일의 `<!-- workflow-init: <이름> tv=<n> -->` 줄로 가른다)
- **프로젝트 규칙·예외**: 사람이 만든 파일(예: `.claude/rules/project.md`)에 규칙 ID를 들어 쓴다. Claude Code는 `.claude/rules/` 아래를 모두 읽으므로 두 파일이 함께 적용된다. `workflow-plan`은 예외를 공통 규칙보다 우선한다.
  ```markdown
  - JAVA-005는 legacy/** 아래 파일에 적용하지 않는다. (이유: 2015년 이관 코드, 결정 2026-12-01)
  - 이 프로젝트의 DAO는 EGOV4-010의 Mapper 인터페이스 대신 EgovAbstractMapper 상속 방식을 쓴다.
  ```
- **언제 실행하나**: 프로젝트에 처음 도입할 때 한 번, 플러그인을 업데이트한 뒤(규칙이 바뀌었을 수 있다), 스택이 바뀐 뒤(MyBatis 도입, eGovFrame 3.x → 4.x 등). 바뀐 것이 없으면 묻지 않고 `변경 없음`으로 끝난다.
- **기록 파일** `.claude/workflow-init.yaml`: 켠 스택과 끈 스택만 남긴다. 끈 스택을 다시 켜려면 `off`에서 지우고 다시 실행한다.
- **승인 창은 많아야 한 번**: 커맨드는 `.claude/` 아래 쓰기(폴더, 복사, 삭제, 기록 파일)를 셸 명령 하나로 묶는다. 권한 설정이 셸 명령마다 승인을 묻더라도 창은 한 번만 뜨고, 거부하면 아무것도 쓰지 않고 멈춘다. (일부만 쓰이지 않는다)
- **커밋되지 않은 규칙 파일**: 앞선 실행이 커밋하지 못했거나 사람이 깔아 두고 커밋하지 않은 규칙 파일·기록 파일은 내용이 같아도 이번 커밋에 넣는다. (빼면 규칙이 다른 사람에게 가지 않는다)
- **다루지 않는 것**: eGovFrame 2.x 이하·5.x(알림만), iBATIS 전용 규칙, 멀티모듈의 모듈별 규칙(루트 기준으로만 깐다), Spring Boot·JPA 템플릿, Next.js·Server Components 전용 규칙(알림만, `react` 규칙은 깐다), 하위 디렉토리 `package.json`의 프론트 명령(`frontend/package.json` 등. 알림만 하고 CLAUDE.md에 넣지 않는다), 공백·빈 줄·import 순서 같은 세부 포맷 규칙(포매터 설정의 몫). `java.md`의 포맷 규칙은 포맷 설정이 정하지 않은 들여쓰기·줄 너비·중괄호 기준(JAVA-050)과 핵데이 3.4·3.5(JAVA-051·052)뿐이다. 다음 단계는 `ai-work/requirements/workflow-init-mvp.md` 8장과 `ai-work/requirements/workflow-init-react.md` 6장.
- 템플릿을 고치면 그 파일의 `tv`를 올리고 `bash tools/init-test/test-templates.sh`로 형식(100줄 이내, 규칙 ID 중복·접두어, 표시 줄 위치, egov3·egov4 번호 일치)을 확인한다. 한 번 쓴 규칙 ID는 다른 규칙에 다시 쓰지 않고, 없앤 ID는 파일 끝 `없앤 규칙:` 줄에 남긴다.
- React·TypeScript 시나리오는 `bash tools/init-test/fe-fixtures.sh <기준 디렉토리>`로 샘플 8개를 `<기준 디렉토리>/fixtures/`에 만들고, `bash tools/init-test/fe-run.sh <기준 디렉토리> <preview|apply|rerun> [샘플...]`로 이 저장소의 `workflow-init`을 실행해 `<기준 디렉토리>/out/<샘플>-<단계>.txt`에 남긴다. (`apply`는 `preview` 세션을 이어 추천안대로 적용·커밋한다) 기준 디렉토리는 Claude Code 세션의 scratchpad 밖에 둔다. (아래 `Claude Code 확인 결과`) 빌더는 표시 파일 `.wf-fixture`가 있는 샘플만 지우고 다시 만든다.

### 규칙 출처

규칙 문장은 출처 문서를 옮기지 않고 직접 썼다. 출처가 없는 규칙은 `workflow 기준`이다. (2026-11-30 확인. 1.13.0에서 Claude·Codex 교차 검토로 더한 규칙 중 MYBATIS-011·016~019, JAVA-040~043은 `workflow 기준`이다. 1.14.0·1.15.0의 JAVA-050 중 항목별 판단, 설정 간 순서, 기존 파일의 포맷을 따르는 부분과 1.15.0의 EGOV3·EGOV4-004의 트랜잭션 방식 확인도 `workflow 기준`이다)

1.16.0의 `react.md`·`typescript.md`는 2026-12-01에 원문을 열어 규칙 ID마다 근거 절을 확인했다. (`ai-work/plans/261201/004519_init_react_templates_sources.md`) REACT-020, REACT-022, REACT-023, REACT-050, REACT-051과 REACT-021의 업무 실패(HTTP 200 안의 실패 코드) 확인은 `workflow 기준`이다. 아래 표의 ID는 그 문서를 근거로 쓴 규칙이고, 출처 괄호의 문서 이름은 템플릿의 규칙 문장 끝에도 있다.

| 템플릿 | 출처 | 버전·확인 | 라이선스 |
|--------|------|-----------|----------|
| `common.md` | [OWASP Cheat Sheet Series](https://cheatsheetseries.owasp.org/) — SQL Injection Prevention(Parameterized Queries, Allow-List Input Validation), Cross Site Scripting Prevention(Output Encoding, Dangerous Contexts), Error Handling, Logging(Data to exclude, Log Injection), Secrets Management(Introduction), Authorization(COMMON-016), Cross-Site Request Forgery Prevention(017), Mass Assignment(018), Password Storage(019), Input Validation(040), File Upload(041·043), Unvalidated Redirects and Forwards(042) | 웹 문서(날짜 표시 없음) | CC BY-SA 4.0 |
| `common.md` | [OWASP Top 10 2025](https://top10.owasp.org/2025/) — A01 Broken Access Control (COMMON-016) | 2025 | CC BY 3.0 |
| `common.md` | [Spring Framework Reference — Using @Transactional](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/annotations.html) (proxy mode, rollback 규칙. COMMON-033·034) / [Rolling Back a Declarative Transaction](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/rolling-back.html) / [@InitBinder](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-controller/ann-initbinder.html)(COMMON-018) | 7.1 문서 | 페이지에 표시 없음 |
| `git.md` | [Pro Git 2판](https://git-scm.com/book/en/v2) — Contributing to a Project(Commit Guidelines: 제목 50자 안팎, 명령형. GIT-003), Rebasing(The Perils of Rebasing. GIT-002) / [git-commit 문서](https://git-scm.com/docs/git-commit) `--amend`(GIT-002). GIT-001과 GIT-003의 마침표·한국어 표기는 workflow 기준 | 2판 웹 문서 | 페이지에 표시 없음 |
| `java.md` | [네이버 캠퍼스 핵데이 Java 코딩 컨벤션](https://naver.github.io/hackday-conventions-java/) 1.1, 2.1~2.13, 3.1~3.9, 5.4, 그리고 포맷 규칙 중 4.1·4.2·5.1·5.2·6.1(JAVA-050, 포매터 설정이 없을 때 새 파일에만) (나머지 포맷 규칙 4.3, 6.2~6.4, 7·8장과 1.2·1.3·5.3은 포매터에 맡겨 뺐다) | v1.2.0 (2020-07-24) | 저장소에 라이선스 없음 — 절 번호만 참조하고 문장은 직접 씀 |
| `mybatis.md` | [MyBatis 3](https://mybatis.org/mybatis-3/) — Mapper XML(String Substitution, select, Result Maps, insert/update/delete), Dynamic SQL(if, choose, trim/where/set, foreach), Getting Started(namespaces), Java API(`@Param`. MYBATIS-007). [MyBatis-Spring](https://mybatis.org/spring/transactions.html) — Transactions | 3.5.19 | 코드 Apache 2.0, 문서는 표시 없음 |
| `jsp.md` | [Jakarta Standard Tag Library 3.0](https://jakarta.ee/specifications/tags/3.0/) 4.2 `c:out`, 15.5 `fn:escapeXml` / [Jakarta Server Pages 4.0](https://jakarta.ee/specifications/pages/4.0/) 1.1, 3.3.3 / OWASP XSS Prevention(JavaScript·HTML Attribute·URL Contexts), DOM based XSS Prevention, CSRF Prevention / [Spring JSP 태그 라이브러리](https://docs.spring.io/spring-framework/reference/web/webmvc-view/mvc-jsp.html) `escapeBody`(JSP-003). JSTL 7.5 `c:url`(JSP-013) | 3.0 (2022), 4.0 (2024) | Eclipse Foundation Specification License / CC BY-SA 4.0 |
| `egov4.md` | [eGovFrame 실행환경](https://github.com/eGovFramework/egovframe-runtime) v4.3.2-Final 소스(EgovAbstractServiceImpl, psl.dataaccess, idgnr, cmmn.exception), [공식 웹 샘플](https://github.com/eGovFramework/egovframe-web-sample) v4.3.0(패키지 구조, SampleMapper, context-mapper·transaction.xml, dispatcher-servlet.xml) | 4.3.x | Apache 2.0 |
| `egov3.md` | `egov4.md`의 근거에 4.0의 패키지 이름 변경(`egovframework.rte` → `org.egovframe.rte`)을 거꾸로 적용. **3.x 공식 문서·소스로는 확인하지 못했다** (공식 위키·Maven 저장소가 자동 조회를 막음). 실제 3.x 프로젝트로 클래스 이름을 확인해야 한다 | 미확인 | Apache 2.0 |
| `react.md` | [react.dev](https://react.dev/) — Components and Hooks must be pure(REACT-001, REACT-002), React calls Components and Hooks(REACT-003), Preserving and Resetting State(REACT-004), Rendering Lists(REACT-005. 순서가 바뀌지 않는 목록의 index key 허용은 챌린지 풀이), Rules of Hooks·`use`(REACT-010), `useRef`·`useState`(REACT-001, REACT-002), Queueing a Series of State Updates(REACT-002), Removing Effect Dependencies(REACT-011), You Might Not Need an Effect(REACT-012, REACT-013, REACT-014), Choosing the State Structure(REACT-012), Synchronizing with Effects·`useEffect`(REACT-014), react-dom Common components `dangerouslySetInnerHTML`(REACT-030), eslint-plugin-react-hooks `purity`·`refs`·`immutability`·`static-components`·`rules-of-hooks`·`exhaustive-deps`·`set-state-in-effect`(REACT-001, REACT-002, REACT-004, REACT-010, REACT-011, REACT-012) | 페이지에 버전 표시 없음 (`use` 예제는 react 19.0.0) | 페이지에 표시 없음 |
| `react.md` | [MDN `Response.ok`](https://developer.mozilla.org/en-US/docs/Web/API/Response/ok)·[`fetch()`](https://developer.mozilla.org/en-US/docs/Web/API/fetch)(REACT-021) / [axios](https://github.com/axios/axios) Request config `validateStatus`(REACT-021) | MDN 2025-12-16, axios main | MDN Creative Commons, axios 표시 없음 |
| `react.md` | [Vite Env Variables and Modes](https://vite.dev/guide/env-and-mode)(REACT-032) / [Create React App: Adding Custom Environment Variables](https://create-react-app.dev/docs/adding-custom-environment-variables/)(REACT-032. CRA는 페이지에 deprecated 표시, 기존 프로젝트 때문에 둔다) | Vite v8.4.0, CRA 2020-05-29 | 페이지에 표시 없음 |
| `react.md` | [Spring Security Reference — CSRF](https://docs.spring.io/spring-security/reference/servlet/exploits/csrf.html) JavaScript Applications, Single-Page Applications, `CookieCsrfTokenRepository`(REACT-034) | 7.2.0 | 페이지에 표시 없음 |
| `react.md` | OWASP Cheat Sheet Series — Cross Site Scripting Prevention(HTML Sanitization REACT-030, XSS Prevention Rules Summary의 URL 스킴 허용 REACT-031), Mass Assignment(REACT-025), Session Management의 HTML5 Web Storage API(`localStorage`·`sessionStorage` 모두)·HTML5 Security의 Local Storage(REACT-033), Logging의 Data to exclude(REACT-036) | 웹 문서(날짜 표시 없음) | CC BY-SA 4.0 |
| `react.md` | [WCAG 2.2](https://www.w3.org/TR/WCAG22/) 1.1.1·4.1.2와 Technique H91(REACT-040), 1.3.1·3.3.1·3.3.2·4.1.3(REACT-041. 상태 변화 전달은 4.1.3만 근거) / KWCAG 2.2(한국형 웹 콘텐츠 접근성 지침) 검사 항목 1·10·11(REACT-040), 28·29(REACT-041) — 한국지능정보사회진흥원 「웹 접근성 품질인증 표준심사 지침」(2024.10)으로 확인, 지침 원문은 확인하지 못함 / [eslint-plugin-jsx-a11y](https://github.com/jsx-eslint/eslint-plugin-jsx-a11y) `recommended`의 `alt-text`·`anchor-is-valid`·`click-events-have-key-events`·`no-static-element-interactions`(REACT-040), `label-has-associated-control`(REACT-041) | WCAG 2.2 (2024-12-12), KWCAG 2.2 (2022-12-28) | W3C Document License / 표시 없음 / MIT |
| `react.md` | `common.md`와 같은 근거로 React 코드에 맞춘 규칙: REACT-024(COMMON-015), REACT-025(COMMON-018), REACT-030(COMMON-012), REACT-031(COMMON-042), REACT-032(COMMON-014), REACT-034(COMMON-017), REACT-035(COMMON-016), REACT-036(COMMON-020·023) | 위 `common.md` 행 | 위 `common.md` 행 |
| `typescript.md` | [TypeScript Handbook](https://www.typescriptlang.org/docs/handbook/) — Narrowing(type predicates)·Everyday Types(Type Assertions, Non-null Assertion Operator)(TYPESCRIPT-001), [TypeScript 3.9 Release Notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-3-9.html) `// @ts-expect-error` Comments(TYPESCRIPT-002), [TSConfig Reference `strict`](https://www.typescriptlang.org/tsconfig/#strict)(TYPESCRIPT-003) | 2026-11-30 갱신 | 페이지에 표시 없음 |
| `typescript.md` | [Google TypeScript Style Guide](https://google.github.io/styleguide/tsguide.html) — `any` Type, Type and non-nullability assertions(TYPESCRIPT-001), `@ts-ignore`(TYPESCRIPT-002). **TYPESCRIPT-002는 이 가이드와 다른 선택이다**: 가이드는 `@ts-expect-error`도 금지하지만(단위 테스트만 예외), TYPESCRIPT-002는 typescript-eslint `ban-ts-comment` 기본 설정을 따라 이유를 적은 `@ts-expect-error`를 허용한다 | 날짜 표시 없음 | 페이지에 표시 없음 |
| `typescript.md` | [typescript-eslint](https://typescript-eslint.io/) `ban-ts-comment`(TYPESCRIPT-002), `no-floating-promises`(TYPESCRIPT-004. `void`를 붙여도 처리로 보지 않아 린트 기본값 `ignoreVoid`보다 엄격) | v8.74.0 | 페이지에 표시 없음 |
| CLAUDE.md `git` 기본값 | [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) | 1.0.0 | CC BY 3.0 |

### Claude Code 확인 결과

2026-11-30, Claude Code 2.1.332, eGovFrame 3.x + MyBatis + JSP 샘플 저장소에서 `/workflow:workflow-init`으로 규칙을 깐 뒤 새 세션으로 확인했다. (규칙 파일을 Read로 열지 않고 컨텍스트에 들어온 규칙 문장을 인용하게 했다) 2026-12-01, Claude Code 2.1.333, 1.16.0 소스로 React·TypeScript 샘플(`tools/init-test/fe-fixtures.sh`의 fe1·fe2·fe3)에 깐 뒤 같은 방법으로 다시 확인했다. (표의 `1.16.0` 행. 결과와 도구 호출 순서는 `ai-work/plans/261201/120000_init_react_verify_release_results.md`)

`paths` 규칙은 경로가 맞는 파일을 Read·Write·Edit할 때 들어온다. 이미 있는 파일은 Read(또는 Edit 전에 하는 Read)에서 들어오고, 새 파일은 **Write가 끝난 뒤** 들어온다. 그래서 `workflow-plan`은 계획 단계에서 규칙 파일을 직접 읽고, 새 파일을 만들기 전에는 `COMMON-002`로 규칙 파일을 먼저 읽는다.

| 확인 | 결과 |
|------|------|
| 세션 시작 | `paths` 없는 `common.md`와 CLAUDE.md가 들어온다. `paths` 있는 `java.md`는 들어오지 않는다. (1.12.0의 `git.md`도 `paths`가 없어 같은 방식으로 들어온다 — 따로 확인하지 않음) 1.16.0에서도 Read 전에는 REACT-·TYPESCRIPT- 규칙이 없었다 |
| `.java` 파일을 Read | 경로가 맞는 `java.md`·`egov3.md`·`mybatis.md`(`*Mapper.java`)가 그때 들어온다 |
| Write로 **새 파일**을 만듦 | 규칙이 **Write가 끝난 뒤** 들어온다. 그래서 만들기 전에 규칙 파일을 읽게 하는 `COMMON-002`가 필요하다 |
| CRA `.js` 컴포넌트를 Read (1.16.0) | `react.md`가 그때 들어온다 (`paths` `**/*.{js,jsx,ts,tsx}`). `typescript.md`는 들어오지 않는다 |
| JSX 없는 `.ts` API 모듈을 Read (1.16.0) | `react.md`·`typescript.md`가 함께 들어온다 (두 `paths`에 모두 맞음) |
| 새 `.tsx`를 만듦 (1.16.0) | 규칙 파일을 읽으라고 지시하지 않아도 첫 Write 전에 `react.md`·`typescript.md`를 Read했다 (`COMMON-002`의 목록에 두 파일이 있음) |
| JSP 화면용 jQuery `.js`를 고침 (1.16.0) | `react.md`가 들어오지만, 본문 첫머리의 적용 범위 문장(JSP 화면용 스크립트에는 적용하지 않음)을 들어 REACT- 규칙을 적용하지 않았다. 고친 코드도 기존 `var`·jQuery 방식을 따랐다 |
| `item-implementer` agent | 시작할 때 `common.md`와 CLAUDE.md를 받고, `.java`를 읽으면 `java.md`·`egov3.md`가 붙는다. agent 프롬프트에 규칙을 따로 넣을 필요가 없다 |
| `.claude/` 쓰기 | 일반 저장소에서 `acceptEdits` 모드·셸 도구 허용이면 묶은 명령 하나가 승인 없이 통과했다. (세션 scratchpad 안 저장소에서는 거부됐다. 아래 참고) |
| 다시 실행 | 바뀐 것이 없으면 질문·파일 변경·커밋 없이 `변경 없음`으로 끝난다 |
| 커밋되지 않은 규칙 파일 | 템플릿과 같아도 커밋에 넣는다 (1.10.1) |
| 이 저장소만의 커밋 형식 | 최근 커밋 12개가 `[board] …`이면 `[<모듈>] <설명>`으로 짐작해 묻고, 커밋 제목을 `[docs] workflow-init 규칙 적용`으로 쓴다 |

- 세션의 scratchpad 폴더 안에 있는 저장소는 Claude Code가 CLAUDE.md와 `.claude/rules`를 일부러 읽지 않고, 하위 세션의 `.claude/` 쓰기도 거부됐다. 이 커맨드를 시험할 때는 저장소를 scratchpad 밖에 둔다.
- 시나리오 시험 (1.11.2): 샘플 8개(eGov 4.x Maven·CRLF CLAUDE.md, Gradle+pnpm+AGENTS.md+이슈 키 형식, 재실행 판정표, 멀티모듈 3.x·4.x 혼재+`.claude/` 무시+인자, `WEB-INF/lib` 5.x jar+iBATIS+실패 훅, 기록 파일 버전이 높음, Node+`.claude/CLAUDE.md`, 감지되지 않게 된 스택 유지)를 시험→수정 3회 돌렸다. 마지막 회에서 모두 기대한 파일·커밋이 나오고, 다시 실행하면 `변경 없음`으로 끝났다. (훅이 계속 실패하는 샘플은 커밋 질문을 다시 한다)
- 시나리오 시험 (1.16.0): 샘플 8개(Spring Boot + `frontend/` Vite React TS, CRA React JS, eGov 4.x + JSP + MyBatis + `frontend/` React, eGov 3.x·4.x 혼재 + React, Next.js, React 없는 TS 라이브러리, `vite.config.ts`만 있는 JS 앱, 1.15.0으로 깐 프로젝트)를 `tools/init-test/fe-run.sh`로 돌렸다. 7개 샘플에서 감지·백엔드/프론트엔드 질문·알림(Next.js, 하위 `package.json`)과 적용 결과가 기대대로였고, 적용한 샘플은 다시 실행하면 `변경 없음`, 1.15.0으로 깐 샘플은 `common.md` `업데이트 tv 3 → 4`와 React·TypeScript를 물었다. 고칠 것은 없었다.
- 시험 방법: 샘플 저장소에서 `claude -p "/workflow:workflow-init" --permission-mode acceptEdits --allowedTools "Bash PowerShell Read Write Edit Glob Grep"`로 실행하면 질문 도구가 없어 미리보기까지 하고 멈춘다. 같은 폴더에서 `claude -p --continue "추천안대로 적용하고 커밋"`으로 이어 간다. 설치하지 않은 소스를 시험하려면 `--plugin-dir <저장소>/plugins/workflow --settings '{"enabledPlugins":{"workflow@workflow-tools":false}}'`를 붙인다.

## 로드맵 (큰 작업)

프로젝트 생성·스캐폴드·로그인·회원 관리처럼 계획서 하나에 담기 어려운 작업은 `workflow-roadmap`으로 업무를 나눈다.

```
/workflow:workflow-roadmap @docs/requirements/v1.md      # 로드맵 생성 (업무 분할·브랜치 확인)
/workflow:workflow-plan @ai-work/roadmaps/261123_v1/01_scaffold.md
/workflow:workflow-do @<계획서>                           # 완료되면 로드맵 README의 업무가 완료로 바뀐다
/clear
/workflow:workflow-roadmap @ai-work/roadmaps/261123_v1/README.md   # 현황과 다음 업무
/workflow:workflow-plan @ai-work/roadmaps/261123_v1/02_login.md
...
```

- **로드맵은 요구사항과 순서만 다룬다.** 업무 분할, 선행 관계, 여러 업무가 따르는 공통 결정, 업무 간 약속(한 업무가 만들고 다른 업무가 쓰는 테이블·API·세션 값의 이름과 핵심 내용)만 정한다. 설계안 비교, DB·API·화면 정의, 작업항목은 업무마다 `workflow-plan`이 실제 코드를 보고 정한다. 앞 업무를 구현한 뒤 뒤 업무를 계획해야 계획이 코드와 맞기 때문이다.
- **업무 하나 = 업무 파일 하나 = 계획서 하나.** 업무는 계획서 하나 크기(Phase 2~4개, 작업항목 약 15개 이하)이고, 기능 단위로 나눈다. (계층별로 나누면 마지막 업무까지 검증할 기능이 없다) 기반이 없으면 첫 업무는 뼈대(프로젝트 생성, 빌드, DB 연결, 공통 오류 처리)이고, 요구 항목에 공통 규칙을 CLAUDE.md(프로젝트가 규칙을 다른 문서에 두면 그 문서)에 정리하는 것이 들어간다. 뒤 업무의 `workflow-plan`이 그 규칙을 따른다.
- **요구사항 문서가 분할을 정해 두면** 그 분할을 분할안으로 쓰되, 크기·기능 단위 기준을 넘으면 기준에 맞게 고친 분할안을 추천하고 근거를 보여 준다. 문서의 항목 번호·형식(하위 목록·표)은 그대로 옮기고, 묻지 않고 문서에서 옮긴 결정·이름·제외에는 결정 번호 대신 `(문서 R-21)` 같은 출처를 붙인다. 여러 업무가 따르는 기준(원칙, 금지 문장)은 공통 결정으로, 계획할 때 따라야 할 전제는 업무 파일의 `전제:` 줄로 옮긴다.
- **브랜치**: `workflow-roadmap`이 로드맵을 만들 때 브랜치명을 추천해 로드맵 브랜치를 만든다. 업무 계획서는 모두 이 브랜치에서 진행하고, `workflow-plan`은 로드맵 업무 계획서에서 브랜치를 묻지 않고 로드맵 README의 작업 브랜치·커밋 방식을 쓴다. 로드맵 수정은 현재 브랜치에서 하고 커밋한다.
- **업무 상태**: `workflow-plan`이 계획서를 만들면 README 업무 행에 계획서 경로와 `진행`을, `workflow-do` 종료 처리(또는 `workflow-usecase-do`의 원본 계획서 반영)가 계획서를 `완료`로 만들면 `완료`를 쓴다. 규칙은 README의 `로드맵 관리 규칙` 블록에 있고, 세 커맨드가 그 블록을 따른다. 어긋나면 `workflow-roadmap @<README>`(현황)가 바로잡는다.
- 계획서와 업무는 계획서 `### 요구사항 문서`에 적힌 업무 파일 경로로 이어진다. `workflow-plan`은 업무 파일의 `## 요구 항목`만 요구사항 문서로 옮기고, `이 업무가 기대는 것`·`다른 업무에 넘길 것`·`정하지 않은 것`은 설계 근거로 읽는다. 업무 파일이 가리키는 원문 항목(`R-16` 등)이 다른 업무에 배정돼 있으면 README `### 요구사항 문서`에서 그 항목만 찾아 읽는다. 앞 업무가 뒤 업무가 정할 것을 먼저 써야 하면 추측하지 않고 묻는다.
- 이미 계획서가 있는 업무의 요구를 바꾸면 계획서는 따라 바뀌지 않는다. `workflow-roadmap`이 `/workflow:workflow-do @<계획서> 업무 파일 반영: <변경 요약>`으로 반영하라고 안내한다. `workflow-do`는 업무 파일의 바뀐 내용 전체를 직접 읽어 계획서와 맞추고, 선행 업무가 끝나지 않았으면 반영 뒤 구현을 시작하기 전에 묻는다. `진행`·`완료` 업무는 분할·병합·취소하지 않고 새 업무로 추가한다.
- 로드맵을 만들 때 여러 업무에 걸치는 사항의 답을 미루면 그 자리에 `(미결)`로 남는다. `workflow-roadmap @<README> 미결 확정`(수정 모드)이 묻고, 현황 모드는 건수와 위치만 알린다. 그 업무의 `workflow-plan`은 로드맵에서 먼저 확정하라고 안내한다.
- `workflow-status`는 로드맵 표(업무 완료/진행/대기 수, 다음 업무)를 계획서 표 위에 보여 준다.

- `workflow-do`는 구현 전에 계획서의 미결 사항(`(미결)` 표시, 비어 있거나 `미정`·`보류`인 결정, 조치가 `미결`인 리뷰 지적 등)을 찾아 AskUserQuestion으로 확정하고 계획서를 고친 뒤 진행한다. 보류한 사항에 걸린 항목은 그 실행에서 건너뛴다. `workflow-plan-review`도 남아 있는 미결을 지금 정할지 묻는다. 확정 행은 `비고`에 `#n 확정`, 다시 미룬 행은 `#n 보류`로 처음 미결 행을 가리켜, 같은 사항을 두 번 묻거나 닫히지 않는 미결이 남지 않게 한다.
- `workflow-plan`은 같은 Phase에서 서로 의존하지 않고 고칠 파일이 겹치지 않는 복잡도 `중` 이상 항목을 `(병렬 A)`로 묶고, 항목 아래에 `파일:`·`복잡도:` 줄을 단다. 복잡도는 파일 수가 아니라 새 로직과 탐색량으로 정한다. (상·중·하, 기준은 `workflow-plan`의 `복잡도`) `workflow-do`는 그 그룹을 `item-implementer` agent로 동시에 구현한다. 조건이 깨지면(진행 범위가 그룹 일부만, 보류에 걸림, agent 없음 등) 순서대로 구현한다. 표시가 없는 예전 계획서도 그대로 순서대로 동작한다. agent는 맥락을 다시 읽는 출발 비용(작은 항목에도 1~2분)이 있어, 작은 항목은 메인에서 순서대로 하는 편이 빠르다.
- `workflow-do`는 계획서의 `진행 관리 규칙`에 따라 항목마다 `[~]` → `[V]`로 갱신하며 구현한다. 중단된 경우 같은 커맨드로 이어서 진행한다. 커밋은 Phase 단위로 계획서의 `커밋 방식`(기본 `자동`, 값이 없는 예전 계획서는 `확인`)에 따라 하고(아래 `git 처리`), push는 하지 않는다.
- 작업항목이 모두 끝나면 `workflow-do`가 완료 기준을 확인한다. 명령 기준이 실패하거나 사람이 판단한 기준이 미충족이면 수정 작업항목을 추가할지 묻고, 사람이 판단하는 기준은 사용자 확인을 받아 `[V]`로 바꾼다. 작업항목이 모두 `[V]`여도 남은 완료 기준이 있으면 다시 실행해 확인할 수 있다.
- 소스 코드를 바꾸는 계획에는 마지막 Phase로 `코드 정리 및 리뷰`가 들어간다. `workflow-do`가 Claude Code의 `/simplify`로 코드를 정리하고, `/code-review medium`으로 리뷰한 뒤 지적 사항 중 반영할 것을 사용자가 고르게 한다. 두 skill을 쓸 수 없는 세션이면 직접 같은 관점으로 할지 이 Phase에서 한 번만 묻는다.
- usecase 실패를 고칠 때도 `workflow-do`에 수정 내용을 추가 지시로 넣어 진행할 수 있다.
- `workflow-usecase-plan`은 구현 전에 먼저 써 둘 수도 있다. 이때 확인되지 않은 화면 요소에는 `(가정)`이 붙는다.
- `workflow-usecase-do`는 검증만 한다. 실패해도 소스를 고치지 않고 결과를 보고한다.

## 작업 브랜치

- `workflow-plan`은 코드를 탐색하기 전에 기준 브랜치를 확인한다. 기본 브랜치가 아닌 곳에서 실행하면 어느 브랜치 코드를 기준으로 계획할지 먼저 묻고, 그 위치에서 작업 브랜치를 만든다.
- 새 브랜치 이름 후보는 CLAUDE.md `## git`의 브랜치 형식 → 기존 브랜치 관례 → 기본 형식(`feature/…` 등) 순서로 정한다.
- `workflow-plan`이 만든(또는 고른) 브랜치가 계획서 상단 표의 `작업 브랜치`에 기록되고, 이후 모든 커맨드는 이 브랜치에서 실행된다.
- `workflow-plan-review`, `workflow-do`, `workflow-usecase-plan`은 시작할 때 현재 브랜치를 확인한다. 다르면 전환 / 중단을 묻는다. `workflow-plan-review`·`workflow-do`는 `현재 브랜치에서 진행`(계획서의 작업 브랜치를 바꾸고 이력 기록)도 고를 수 있다.
- 계획서가 현재 브랜치에 없으면(작업 브랜치에만 커밋된 계획서를 main에서 실행한 경우 등) 세 커맨드는 그 경로에 계획서가 있는 브랜치를 로컬·원격에서 찾아 어느 브랜치로 전환할지 묻는다. 경로를 생략했을 때도 로컬 브랜치 전체에서 최신 계획서를 찾는다.
- 계획서에 적힌 작업 브랜치가 어디에도 없으면(브랜치 이름을 바꿨거나 지운 경우) `workflow-plan-review`·`workflow-do`는 새로 만들기 대신 `현재 브랜치에서 진행`을 추천한다. `workflow-usecase-plan`은 작업 브랜치를 바꾸지 않으므로 중단을 추천한다.
- `workflow-usecase-do`는 서버가 다른 코드로 떠 있을 수 있어 브랜치를 직접 바꾸지 않는다. 중단하거나, 계속하면 결과에 `브랜치 불일치`를 표시하고 원본 계획서에 반영하지 않는다.
- 전환이 실패하면(미커밋 변경 충돌 등) stash나 강제 전환 없이 중단한다.

## usecase 실행 환경 (URL · 계정)

URL·서버 기동·로그인 절차·계정은 usecase 문서에 쓰지 않고 `ai-work/usecase-env/`에 한 번만 둔다. usecase 문서에는 환경 이름(`local`), web 기준 경로(`/login`), 계정 역할(`admin`)만 쓴다.

| 파일 | git | 내용 |
|------|-----|------|
| `environment.yaml` | 커밋 | 환경별 web·api URL, 서비스 기동 명령·health URL, 공통 로그인 절차, 계정 역할(이름·설명만) |
| `environment.local.yaml` | 제외 | 개인 PC에서만 다른 값(포트 등). 같은 키만 덮어쓴다 |
| `accounts.yaml` | 제외 | 환경·역할별 실제 아이디·비밀번호 |

- `workflow-usecase-plan`이 `environment.yaml`이 없을 때 처음 한 번 코드와 질문으로 만들고, 두 개인 파일을 전용 무시 파일 `ai-work/usecase-env/.gitignore`에 넣는다. 이후에는 URL·계정을 다시 묻지 않는다. `accounts.yaml`은 읽지 않는다.
- `workflow-usecase-do`는 두 파일을 합쳐 환경을 정하고, `health` URL로 서버를 확인한다. 떠 있지 않으면 `start` 명령으로 띄울지 묻는다.
  - 3분 안에 health가 응답하지 않으면 띄운 작업과 그 포트를 새로 잡은 프로세스를 끄고 `다시 기동해 기다림` / `중단`으로 묻는다.
  - 이 커맨드가 직접 띄운 서버는 실행이 끝날 때 끌지 묻는다. (`끔` 추천, 비대화형이면 끈다) 끈 뒤 health가 응답하지 않는지 확인하고, 완료 보고에 서비스 이름·PID와 켜 두었으면 끄는 명령을 적는다. 사용자가 미리 띄워 둔 서버는 끄지 않는다.
- **비대화형 실행** (`claude -p` 등 AskUserQuestion이 없을 때): `workflow-usecase-do`는 질문마다 정해 둔 처리를 한다. 브랜치 다름·환경 없음·서버 꺼짐이면 중단(`start`가 있어도 띄우지 않음), `accounts.yaml`이 없으면 뼈대만 만들고 중단, 되돌리기 어려운 단계가 있는 UC는 시작하지 않음(유형 `정리` UC의 단계는 실행), 원본 계획서 반영은 하지 않고 보고, 커밋은 커밋 방식대로다. 사용자 답 없이 정한 처리는 원본 계획서 `2. 결정 사항`에 `<처리> (사용자 답 아님 — 비대화형)`으로 남는다. 대화로 준 지시(예: "서버는 기동해 주세요")가 있으면 그것을 따른다.
- 되돌리기 어려운 단계(삭제 등)를 실행하지 않기로 정해지면 그 단계가 있는 UC는 시작하지 않고 미실행으로 둔다. 앞부분만 실행해 테스트 데이터를 남기지 않기 위해서다. 이미 데이터가 남았으면 완료 보고가 정리 UC 실행을 안내한다.
- **정리 UC**: `workflow-usecase-plan`은 데이터 하나를 지우는 단계 묶음(있음 확인 → 삭제 → 확인 창 → 사라짐 확인)의 모든 단계에 그 데이터를 만든 UC를 `(UC-01 데이터)`처럼 적어, 그 UC가 만든 데이터만 지우게 쓴다. `workflow-usecase-do`는 이 표시가 있는 유형 `정리` UC를 선행 UC가 일부 통과하지 못해도 실행하고, 묶음의 첫 단계에서 지울 대상이 화면에 없으면 묶음 전체를 `[V]`(`→ 실제: 대상 없음`)로 두고 `4. 실행 결과` 비고에 `정리 대상 없음`을 남긴다. 표시가 없는 예전 정리 UC는 전처럼 선행 UC가 통과하지 못하면 딸린 UC로 실행할지 묻는다.
- 원본 계획서에 반영하는 것은 `6. 완료 기준`뿐이다. 매핑된 작업항목은 완료 보고에만 적는다. 마지막 실행이 `브랜치 불일치`인 UC의 통과는 다시 실행할 때까지 세지 않는다.
- `accounts.yaml`이 없으면 `workflow-usecase-do`가 역할 키만 있는 뼈대를 만든다. 값은 사용자가 파일에 직접 채운다. (비밀번호를 대화창으로 받지 않는다)
- 두 개인 파일이 이미 git에 추적되고 있으면 무시 줄이 효과가 없다. 두 커맨드가 `git ls-files`로 확인해 알린다. `accounts.yaml`이면 `workflow-usecase-do`가 계정 값을 읽기 전에 멈출지 묻는다. 추적 해제(`git rm --cached`)는 팀원 파일에 영향을 주므로 커맨드가 하지 않고 사용자가 한다.
- usecase의 `login` 단계는 `environment.yaml`의 공통 로그인 절차를 그 역할의 계정으로 실행한다. UC마다 로그인 단계를 풀어 쓰지 않는다.
- **테스트 전용 계정만 쓴다.** Playwright MCP로 입력하는 값은 대화 내용을 거쳐 모델에 전달된다. 증적 스크린샷에도 아이디가 찍힐 수 있으니 외부로 공유할 때 주의한다.
- **증적 가림·끄기**: 실제 고객 데이터가 보이는 환경은 `environment.yaml`의 그 환경에 `evidence`를 둔다. `mask`(CSS 선택자 목록)에 맞는 요소는 찍기 직전에 흐리게 했다가 되돌리고, 그 요소의 화면 문구는 실행 결과(`→ 실제:`, 실패 상세)에도 옮기지 않는다. 가리지 못하면(선택자 오류, iframe) 찍지 않는다. `screenshot: off`면 아예 찍지 않는다. 설정이 없으면 지금처럼 찍는다.

  ```yaml
  environments:
    dev:
      evidence:
        screenshot: on
        mask: ['table.member-list td', '#customer-info']
  ```
- `Base URL`·`${환경변수}`로 쓴 예전 usecase 문서도 `workflow-usecase-do`가 그대로 실행한다.

## 계획 작성 순서 (workflow-plan)

컨텍스트 파악(기준 브랜치 확인 포함) → 애매한 사항 확인 → 설계안 비교 → 상세 설계와 남은 사항 확인 → 브랜치 생성 → 파일 경로 결정 → 계획서 작성 → 계획서 커밋

- 설계안을 고른 뒤 그 안만 구체화하고, 그 과정에서 나온 질문을 계획서를 쓰기 전에 모두 확인한다.
- 기존 기능의 동작을 바꾸면 `1. 요구사항` 아래 `현재 동작 → 변경 후 동작` 표를 코드 근거와 함께 쓰고, 바뀌는 코드의 호출부와 옛 동작을 검증하는 기존 테스트를 찾아 영향 범위·작업항목·완료 기준에 넣는다. `workflow-plan-review`도 이것을 점검한다.
- DB·API·화면이 바뀌면 `workflow:db-design`·`workflow:api-design`·`workflow:ui-design` skill로 정의를 만들어 `4. 영향 범위` 아래 `### DB 변경`·`### API 변경`·`### 화면 변경`에 쓴다. `workflow-plan-review`는 같은 skill의 점검 기준으로 이 정의를 점검하고, `workflow-do`는 구현 기준으로 삼아 구현 결과를 대조하며, `workflow-usecase-plan`은 API 정의를 `network` 검증 기준으로, 화면 정의를 단계의 대상·기대결과로 쓴다.
- 4단계에서 작업 항목마다 `테스트 설계 점검`(입력의 누락·형식·타입·경계값, 오류 우선순위, 시간 기준, 실패 시 상태, 동시성·영속성, 바뀌지 않아야 할 동작, 이스케이프·권한, 상태를 공유하는 테스트의 격리)으로 해당하는 테스트 사례를 구체적인 값과 함께 넣는다. 운영 중인 서비스에 배포되며 저장 데이터·저장 방식·시작 과정·공개 계약이 바뀌면 `운영 점검`(롤백 판단 기준, 이전 버전이 새 데이터로 도는지, 배포 직후 스모크 확인, 지켜볼 로그·지표)을 `7. 리스크 및 고려사항`에 더한다. `workflow-plan-review`도 같은 관점으로 점검한다.
## 설계안 비교

- 구현 방법이 갈리는 계획이면 `workflow-plan`이 서로 다른 전제(최소 변경 / 구조 개선 / 다른 축)로 설계안 2~3개를 만든다. 범위가 넓으면 Plan agent를 동시에 실행해 만든다.
- 사용자가 미리보기로 비교해 하나를 고르고, 선택하지 않은 안과 이유도 계획서 `2. 결정 사항` 아래 `설계안 비교`에 남긴다.
- `workflow-plan-review`는 선택한 안의 전제가 코드와 맞는지 점검하고, `workflow-do`는 전제가 깨지면 혼자 방향을 바꾸지 않고 대안을 다시 보여 주며 묻는다.

## 결정 사항 · 작업 이력

- 모든 커맨드는 사용자에게 물어 받은 답을 질문·선택지·선택 결과와 함께 작업계획서 `2. 결정 사항`에 한 행씩 남긴다. usecase 커맨드의 답도 원본 작업계획서에 남는다.
- 질문의 답이 아니라 대화창에 직접 입력한 지시·정정도 `<커맨드> · 대화 지시`로 남긴다. `/clear` 후에도 지시가 사라지지 않는다. `비고` 끝에 적용 범위를 `(이번 <커맨드>만)` / `(이후 계속)`으로 적고, 뒤 커맨드는 `이번 … 만`인 지시를 제약으로 읽지 않는다. 범위가 적히지 않은 예전 행은 예전처럼 `이후 계속`으로 본다.
- 결정이 바뀌어도 기존 행은 지우지 않고 새 행을 추가해 이력을 보존한다.
- `8. 작업 이력`은 `일시 | 구분 | 내용` 형식이다. `workflow-do`는 시작(`do 시작`: 범위·브랜치·기준 커밋·진행률), 항목 완료(`항목`), Phase 완료(`Phase`), 종료(`do 종료`/`do 중단`: 완료·남은 항목, 변경 파일 수, 검증 결과)를 남긴다.
- **민감정보**: 로드맵·계획서·업무 파일에는 비밀번호·키·토큰, 계정이 든 접속 문자열, 실제 개인정보, 실제 고객·운영 데이터를 쓰지 않는다. 요구사항을 "원문 그대로" 옮길 때도 그 값만 `<민감정보: 종류>`로 가리고, 가린 건수를 완료 보고에 알린다. 추적하지 않던 요구사항 문서에 민감정보가 보이면 `자동` 커밋 방식이어도 커밋하기 전에 묻는다. (추천은 커밋하지 않음. 계획서에서는 가려도 문서를 커밋하면 원본 값이 이력에 남는다)

## 이슈 트래커 연결

- `workflow-plan`·`workflow-roadmap` 입력에 이슈 표시가 있으면 상단 표 `이슈`에 남는다. 알아보는 것은 이슈 URL(`…/issues/1234`, `…/browse/PROJ-123`)과 `이슈`·`issue`·`refs` 바로 뒤의 `#1234`·`PROJ-123`이다. (예: `/workflow:workflow-plan 이슈 #1234 로그인 5회 실패 시 잠금`) 표시 없이 쓴 `#3`이나 `UC-01`은 이슈로 보지 않는다. 없으면 묻지 않는다.
- 로드맵 업무 계획서는 자기 이슈가 없으면 로드맵의 이슈를 이어받는다.
- 이슈 키는 커밋을 잇는 데만 쓴다. 사용자가 시키지 않으면 커맨드는 이슈 트래커(Redmine·Jira MCP 도구 포함)를 조회하지 않는다.
- 이슈가 있으면 그 계획서로 하는 모든 커밋 본문 끝 `Plan:`(로드맵은 `Roadmap:`) 줄 앞에 `Refs: <키>` 줄이 붙는다. Redmine은 `refs #번호`를, Jira는 이슈 키를 보고 커밋을 이슈에 연결한다. (저장소 연동이 설정돼 있을 때)
- `workflow-do`는 작업항목을 모두 마친 실행의 완료 보고에 PR 본문 초안(요약, `Refs:`, 변경 내용, 검증 결과, 리뷰어가 볼 리스크·미결)을 보여 준다. `workflow-usecase-do`가 마지막 완료 기준을 반영해 계획서가 `완료`가 되면 같은 형식의 초안(usecase 결과와 완료 기준 수를 채운 것)을 다시 보여 준다. PR은 사용자가 만든다.
- 나중에 이슈를 붙이려면 계획서 상단 표의 `이슈` 칸을 직접 고친다. 행이 없는 예전 계획서는 `-`로 본다.

## git 처리

- 로드맵·작업계획서·usecase 계획서(`ai-work/roadmaps`, `ai-work/plans`, `ai-work/usecases`의 `.md`)는 커밋 대상이다. 커맨드는 이 파일들을 `.gitignore`에 넣지 않는다.
- 커밋은 계획서 상단 표의 `커밋 방식`을 따른다. `workflow-plan`·`workflow-roadmap`은 묻지 않고 `자동`으로 쓰고, 이후 모든 커맨드가 이 값을 쓴다.
  - `자동`(기본): 작업 브랜치에서는 아래 시점마다 묻지 않고 커밋하고 `커밋 <해시> <제목>` 한 줄로 알린다. 작업 브랜치가 기본 브랜치일 때와, usecase를 작업 브랜치가 아닌 곳에서 실행했을 때만 묻고, 질문 첫 줄에 묻는 이유(기본 브랜치 등)를 적는다.
  - 기본 브랜치는 `origin/HEAD`가 가리키는 브랜치(없으면 로컬 `main` → `master` → `develop` 중 처음 있는 것)와, 있으면 `develop`이다. 모든 커맨드가 같은 기준을 쓴다. 기본 브랜치에서 `브랜치 생성 안 함`을 고르면 커밋마다 질문이 생기므로, `workflow-plan`·`workflow-roadmap`은 새 브랜치를 추천한다.
  - `확인`: 시점마다 묻는다. `커밋 방식` 행이 없는 예전 계획서도 `확인`으로 동작한다.
  - `끝에 한꺼번에`: 각 커맨드가 끝날 때만 묻는다.
  - `자동`이면 작업 브랜치에서 예외 상황도 묻지 않고 처리한 뒤 한 줄로 알리고 완료 보고에 적는다.
    - 검증이 끝나지 않은(`[~]`) 변경이나 뒤 항목에 맡긴 테스트 실패가 남아 있으면 커밋을 다음 시점으로 미룬다. (종료 처리에서는 커밋하지 않는다)
    - 비밀값 파일로 보이는 파일은 빼고 커밋한다.
    - `workflow-do` 시작 전부터 미커밋 변경이 있던 파일을 이번 작업에서도 고쳤으면 그 파일만 빼고 커밋한다. (사용자가 확인한 뒤 직접 커밋한다) 그 때문에 코드가 빠진 항목은 커밋 메시지와 계획서 이력에 `미커밋`으로 남는다. 문서 커맨드(plan-review, usecase, roadmap)는 계획서·문서의 실행 전 변경은 함께 커밋하고(알리는 줄과 이력에 남긴다), `workflow-usecase-plan`은 추적 중인 `environment.yaml`의 실행 전 변경만 뺀다.
    - 앞선 실행이 커밋하지 못하고 남긴 것(커밋 실패·`커밋하지 않음` 뒤의 계획서 기록, 미추적인 usecase 문서·`environment.yaml`·전용 무시 파일)은 사용자 변경과 구분해 `이전 실행분`으로 함께 커밋한다. 계획서는 diff에 workflow 커맨드가 남긴 이력·결정 행이 있으면 그 부분을 이전 실행분으로 본다. 앞선 실행이 `사용자 변경`이라고 적어 둔 변경은 계속 사용자 변경이다. 둘 다 있으면 알리는 줄에 두 표시를 함께 붙인다.
    - `workflow-do`는 종료할 때 커밋하지 않고 남긴 파일을 `do 종료` 행에 `미커밋:`으로 적는다. 다음 실행은 그 목록의 파일만 이전 실행의 변경으로 보고 묻지 않고 커밋한다. 목록에 없는 변경은 이 계획의 파일이어도 사용자 변경일 수 있으므로 diff를 보여 주고 묻는다. 시작 전 변경으로 두기로 답한 파일은 `시작 전 변경:`으로 적어 다음 실행에서 다시 묻지 않는다. 시작 전 변경과 섞여 커밋에서 뺀 파일과, 이 계획이 이미 커밋한 파일에 사용자 변경이 남은 파일도 `/simplify`·`/code-review` 대상에는 넣는다.
    - 커밋 훅이 실패하면 고칠 수 있을 때 고쳐 한 번 다시 커밋하고, 안 되면 커밋하지 않고 계속한다. (`--no-verify`로 우회하지 않는다) 실패한 커밋의 스테이징은 되돌리고, 문서 커맨드는 완료 보고에 직접 커밋하는 명령을 적는다.
  - 알리는 줄은 모든 커맨드가 같은 형식이다: `커밋 <해시> <제목> (제외: <파일>) (실행 전 변경 포함: <파일>) (이전 실행분 포함: <파일>)`, `커밋 미룸 — <사유>`, `커밋 안 함 — <사유>`. 물어서 커밋한 경우에도 같은 줄로 알린다.
  - 바꾸려면 `workflow-plan`이나 `workflow-do`에 추가 지시로 준다. (예: `/workflow:workflow-do @<계획서> 커밋 방식을 확인으로 바꿔줘`)
- 그 커맨드가 만들거나 고친 파일만 스테이징하고(`git add -A` 쓰지 않음), push는 하지 않는다. 프로젝트 규칙(CLAUDE.md 등)에 커밋 형식이 있으면 그것을 따르고, 없으면 본문 끝에 `Plan: <계획서 경로>`를 붙인다. 이슈가 있으면 그 앞에 `Refs: <키>` 줄을 붙인다. (위 `이슈 트래커 연결`)

| 시점 | 커맨드 | 커밋 내용 |
|------|--------|-----------|
| 규칙 설치·갱신 후 | `workflow-init` | `.claude/rules/workflow/` 규칙 파일(지운 것 포함), 더한 CLAUDE.md 섹션, `.claude/workflow-init.yaml`. 계획서가 없으므로 커밋 방식 대신 미리보기 질문(`적용하고 커밋` / `적용만`)으로 정하고, 기본 브랜치에서는 새 브랜치를 추천한다. `Plan:` 줄은 없다 |
| 로드맵 작성·수정 후 | `workflow-roadmap` | 로드맵 README + 업무 파일. 생성 때 `@경로` 요구사항 문서가 git이 추적하지 않는 파일이면 로드맵 파일보다 먼저 로드맵 브랜치에 따로 커밋한다 (`workflow-plan`과 같은 규칙. 업무 계획서는 업무 파일을 요구사항 문서로 쓰므로 이 문서를 다시 커밋하지 않는다). `.gitignore`로 무시되는 문서와 저장소 밖 문서는 커밋하지 않는다 |
| 계획서 작성 후 | `workflow-plan` | 계획서 (로드맵 업무면 + 로드맵 README). `@경로` 요구사항 문서가 git이 추적하지 않는 파일이면 계획서보다 먼저 작업 브랜치에 따로 커밋한다 (`확인`이거나 기본 브랜치면 묻고, `끝에 한꺼번에`면 계획서 커밋 질문 하나로 함께 묻는다. 무시되는 문서와 저장소 밖 문서는 커밋하지 않는다) |
| 리뷰 반영 후 | `workflow-plan-review` | 계획서. 계획 뒤 바뀐 요구사항 문서의 미커밋 변경을 읽어 반영했으면 그 문서를 계획서보다 먼저 작업 브랜치에 따로 커밋한다 (`확인`이거나 기본 브랜치면 계획서 커밋 질문 하나로 함께 묻는다. 로드맵 업무 파일은 하지 않는다) |
| Phase 완료 | `workflow-do` | 그 Phase의 소스 + 계획서 |
| `(단독 커밋)` 항목 완료 | `workflow-do` | 그 항목의 소스 + 계획서 (DB 마이그레이션, 파일 삭제 등) |
| `/simplify`, `/code-review` 반영 각각 | `workflow-do` | 정리·리뷰 반영 소스 + 계획서 |
| 종료 처리 | `workflow-do` | 아직 커밋하지 않은 이번 실행의 변경 (`do 종료` 기록, 완료 기준 확인, 로드맵 README 상태 등). 이번 실행의 마지막 커밋 시점이 종료 바로 앞이면 그 커밋을 여기로 미뤄 `do 종료` 기록과 한 커밋으로 한다 |
| usecase 작성 후 | `workflow-usecase-plan` | usecase 문서 + 원본 계획서 (+ 만들거나 고친 `environment.yaml`, 전용 무시 파일 `ai-work/usecase-env/.gitignore`) |
| usecase 실행 후 | `workflow-usecase-do` | usecase 문서 + 원본 계획서 (+ 로드맵 README, 만들거나 줄을 더한 전용 무시 파일 `ai-work/usecases/.gitignore`·`ai-work/usecase-env/.gitignore`) (브랜치 불일치면 묻고, 커밋하지 않는 것을 추천) |

- Phase는 커밋 단위이므로 `workflow-plan`은 Phase가 끝났을 때 빌드·테스트가 통과하도록 나누고, 되돌리기 어려운 항목에 `(단독 커밋)`을 붙인다.
- `확인` 방식의 커밋 질문에서 `이번 실행은 끝에 한꺼번에`를 고르면 그 실행에서는 종료 처리에서만 묻는다. `workflow-do` 시작 전부터 있던 미커밋 변경은 커밋에 넣지 않는다.
- 자동 커밋은 push 전이면 `git reset --soft <기준 커밋>`으로 되돌릴 수 있다. (`workflow-do` 완료 보고에 기준 커밋이 나온다)
- **권한 프롬프트**: 질문을 없애도 Claude Code 권한 설정에 따라 `git add`·`git commit` 실행 승인을 따로 물을 수 있다. 자동 커밋을 쓸 프로젝트의 `.claude/settings.json`에 허용 규칙을 넣는다.

  ```json
  {
    "permissions": {
      "allow": ["Bash(git add:*)", "Bash(git commit:*)"]
    }
  }
  ```

  그래도 승인을 자주 물으면 `/fewer-permission-prompts`로 실제로 자주 쓰인 명령을 허용 목록에 넣는다. `workflow-do`는 항목마다 진행 표시 확인 스크립트(`bash …/plan-progress.sh`)도 실행하므로, 이 명령의 승인이 반복될 때도 같은 방법을 쓴다.
- `/simplify`·`/code-review`는 Phase마다 커밋해도 이번 작업 전체를 보도록 첫 `do 시작` 행의 기준 커밋 이후 변경을 대상으로 한다.
- 스크린샷 증적 폴더는 git에서 제외한다. `workflow-usecase-do`가 증적 폴더를 만들 때 무시되지 않으면 전용 무시 파일 `ai-work/usecases/.gitignore`에 `*_evidence/` 줄을 추가한다. 개인 파일(`environment.local.yaml`, `accounts.yaml`)은 `ai-work/usecase-env/.gitignore`에 넣는다. 저장소 루트의 `.gitignore`는 고치지 않는다. (사용자가 고쳐 둔 루트 `.gitignore`와 섞이면 무시 줄을 커밋할 수 없기 때문이다) Playwright MCP가 만드는 `.playwright-mcp/`는 PC마다 생기는 도구 파일이라 `.git/info/exclude`에 넣는다.

## 상태 표기

| 표기 | 의미 |
|------|------|
| `[ ]` | 작업항목(대기) |
| `[~]` | 진행중 |
| `[V]` | 작업완료 |
| `[X]` | 실패 (usecase 실행 시에만 사용) |

- 전체진행률(%) = `[V]` 수 ÷ 전체 체크 항목 수 × 100, 소수점 버림
  - 작업계획서: 작업항목 + 완료 기준(`DoD-n`)
  - usecase 계획서: 전체 단계 수
- 작업상태: 대기(시작한 항목 없음) / 진행 / 완료(모든 항목 `[V]`)
- 커맨드는 이 값들을 손으로 다시 세지 않고 `scripts/plan-progress.sh`로 확인한다. `workflow-do`는 항목·완료 기준의 상태를 `scripts/plan-mark.sh` 한 번으로 바꾼다. (체크 표기, `최종 갱신`, `8. 작업 이력` 행, 이어서 `plan-progress.sh --fix`. 예전에는 항목마다 시각 조회와 Edit 3~5회, 진행 표시 스크립트, 다시 읽기로 7~8번 불렀다) `workflow-usecase-do`는 UC가 끝날 때마다 실행한다.
- 애매한 사항은 모든 커맨드에서 AskUserQuestion으로 확답을 받는다.
