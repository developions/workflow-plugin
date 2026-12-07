# workflow 데스크톱 알림 hook 요구사항

- 작성: 2026-12-07
- 사용: `/workflow:workflow-plan @ai-work/requirements/workflow-notify-hook.md`
- 근거: Claude Code 공식 문서(2026-12-07 확인) — [hooks reference](https://code.claude.com/docs/en/hooks.md), [hooks guide](https://code.claude.com/docs/en/hooks-guide.md), [plugins reference](https://code.claude.com/docs/en/plugins-reference.md), [terminal config](https://code.claude.com/docs/en/terminal-config.md)
- 범위: Windows 11. 그 밖의 환경(macOS, Linux, WSL 안의 Claude 등)은 오류 없이 아무것도 하지 않는다. (2026-12-07 macOS 제외로 범위 변경)

## 1. 목적

Claude가 사용자에게 질문(AskUserQuestion)하거나, 승인·입력을 기다리며 멈추거나, 응답을 마쳤을 때 PC 데스크톱 알림을 띄운다. 사용자가 터미널을 보고 있지 않아도 다시 돌아와야 할 때를 알 수 있게 한다. workflow 플러그인을 설치하면 함께 동작하고, 알림이 실패해도 Claude 작업을 막지 않는다.

## 2. 정해진 방향

| # | 사항 | 결정 |
|---|------|------|
| A | 배포 위치 | 플러그인 hook(`plugins/workflow/hooks/hooks.json`)으로 넣는다. 파일은 `{"hooks": {...}}`로 감싼다. (감싸지 않으면 불러오지 못한다) 스크립트는 `${CLAUDE_PLUGIN_ROOT}` 기준 경로로 부른다. |
| B | 이벤트 대응 | 질문 = `PreToolUse` matcher `AskUserQuestion`. 멈춤 = `Notification` matcher `permission_prompt`(승인 대기, 약 6초 뒤 발생)와 `StopFailure`(API 오류로 턴 종료). 완료 = `Stop`. |
| C | 쓰지 않는 이벤트 | `SubagentStop`은 쓰지 않는다. (`item-implementer`·`usecase-runner` 등 agent가 끝날 때마다 알림이 쌓인다) `idle_prompt`(응답이 끝나고 약 60초 뒤)는 `Stop`과 같은 상황을 다시 알리므로 쓰지 않는다. |
| D | 막지 않음 | 알림 hook은 항상 exit 0으로 끝내고, `"async": true`로 실행해 Claude를 기다리게 하지 않는다. 알림 도구가 없거나 실패해도 오류를 내지 않는다. |
| E | 외부 의존 없음 | Windows 기본 기능만 쓴다. BurntToast·`jq` 같은 별도 설치가 필요한 도구에 기대지 않는다. |
| F | 내장 알림 | Claude Code 내장 알림은 hook과 함께 실행된다. (hook이 대신하지 않는다) Windows 터미널에는 내장 데스크톱 알림이 없어 hook이 유일한 알림 경로다. |

## 3. 요구 항목

- NH-01. **이벤트별 알림**: 2절 B의 네 경우에 Windows 11 알림을 띄운다. 제목에 프로젝트 폴더 이름과 종류(`질문` / `승인 대기` / `오류로 멈춤` / `완료`)를 넣는다. 본문은 다음에서 가져와 정해진 길이(예: 100자)로 자른다.
  - 질문: `AskUserQuestion` 입력의 첫 질문 문장
  - 승인 대기: `Notification` 입력의 `message`
  - 완료: `Stop` 입력의 `last_assistant_message` 첫 줄
  - 오류로 멈춤: 고정 문구 (입력 필드가 확인되면 오류 요지)
  - 확인: 각 이벤트를 일부러 일으켜 Windows 11에서 알림 1개씩 뜨는 것을 본다.
- NH-02. **중복 방지**: AskUserQuestion이 `PreToolUse`와 `Notification`(`permission_prompt` 등) 양쪽에서 알림을 내는지 시험으로 확인하고, 한 상황에 알림이 하나만 뜨게 한다. `Stop`의 `stop_hook_active`가 true이면 알림을 내지 않는다.
- NH-03. **Windows 구현**: `"shell": "powershell"`(또는 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`)로 PowerShell 스크립트를 실행한다. (기본 shell은 Git Bash다) 입력 JSON은 `ConvertFrom-Json`으로 읽는다. 알림은 별도 설치 없이 띄우는 방식(WinRT 토스트 또는 `System.Windows.Forms` 풍선)으로 띄운다. stdin·출력의 한글이 cp949로 깨지지 않게 UTF-8로 처리한다. (`scripts/run-bash.ps1`과 같은 처리) Windows PowerShell 5.1에서 동작해야 한다.
  - 확인: Git Bash가 있는 환경과 없는 환경 모두에서 한글 제목·본문이 깨지지 않고 뜬다.
- NH-04. **macOS**: 이번 범위에서 뺀다. macOS에서는 NH-07처럼 아무것도 하지 않고 exit 0으로 끝낸다.
- NH-05. **끄기 설정**: Claude Code는 hook 하나만 끄는 방법이 없으므로 플러그인이 직접 스위치를 둔다. 환경 변수 `WORKFLOW_NOTIFY=off`이면 모든 알림을 끈다. (`WORKFLOW_CODEX=off`와 같은 방식) 이벤트별로 끌 수 있는 값(예: `WORKFLOW_NOTIFY_EVENTS=question,permission,error`)을 둘지는 4절에서 정한다.
- NH-06. **비대화형 실행**: `claude -p` 같은 비대화형 실행에서는 알림을 내지 않는 것을 기본으로 한다. 가려내는 방법은 계획에서 정하고, 가려낼 수 없으면 README에 `WORKFLOW_NOTIFY=off`를 쓰라고 안내한다. (E2E 시험·CI에서 알림이 쌓이지 않게)
- NH-07. **지원하지 않는 환경**: macOS, Linux, WSL 안의 Claude, Windows 11이 아니거나 알림을 띄울 수 없는 환경에서는 아무것도 하지 않고 exit 0으로 끝낸다.
- NH-08. **시험**: 입력 JSON 읽기, 본문 자르기, escape, 끄기 설정 판단을 알림을 실제로 띄우지 않고 시험하는 스크립트를 `tools/` 아래에 둔다. 기존 `scripts-test` CI에 넣는다. (Windows에서 알림 처리, macOS·Linux에서 아무것도 하지 않는지)
- NH-09. **문서·배포**: README에 알림 기능, 지원 범위(Windows 11만)와 알아 둘 것(방해 금지 모드에서는 보이지 않음), 끄는 방법을 적는다. `plugin.json`·`marketplace.json` 설명, CHANGELOG, 버전(1.25.0)을 고친다.

## 4. 정하지 않은 것

- `Stop` 알림을 응답마다 낼지, 턴이 N초 넘게 걸렸을 때만 낼지. 응답마다 내면 짧은 답에도 알림이 온다. 거른다면 시작 시각을 어디에 기록할지(`UserPromptSubmit` hook과 `${CLAUDE_PLUGIN_DATA}` 등)도 정한다.
- 끄기 설정을 환경 변수로 할지, 플러그인 `userConfig` 옵션(hook에서 `$CLAUDE_PLUGIN_OPTION_<KEY>`로 읽음)으로 할지. 이벤트별 끄기를 둘지.
- AskUserQuestion이 `Notification` 이벤트도 내는지. (공식 문서에서 확인하지 못했다. NH-02 시험 결과로 정한다)
- `StopFailure` 입력에서 오류 요지를 읽을 수 있는지, `Notification` 입력에 `message` 말고 `title`·`notification_type`이 오는지.
- `Stop`이 `claude -p`에서도 발생하는지. (NH-06의 가려내기 방법에 영향)
- Windows 알림 방식(WinRT 토스트 / Forms 풍선): 토스트는 알림 센터에 남지만 앱 ID가 필요하고, 풍선은 간단하지만 트레이 아이콘을 잠깐 만든다.
- 알림을 클릭하면 해당 터미널 창으로 이동하는 기능. (이번 범위에서는 빼는 것을 권한다)
- WSL 안에서 실행한 Claude가 Windows 알림을 띄우게 할지. (`powershell.exe` 연동)
