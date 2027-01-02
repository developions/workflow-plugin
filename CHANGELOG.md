# 변경 이력

workflow 플러그인의 버전별 변경 사항이다. 쓰는 사람이 알아야 할 동작 변화를 위주로 적는다. 세부는 각 버전의 커밋 본문에 있다.

- 버전 기준: 커맨드·skill·agent 동작이 바뀌면 minor, 문구·버그 수정만이면 patch, 이전 계획서와 호환되지 않게 형식을 바꾸면 major. (README `버전 올리기`)
- **계획서 형식**: 표시한 버전은 계획서 템플릿이나 규칙 블록이 바뀐 버전이다. 진행 중인 계획서는 `workflow-do`·`workflow-plan-review`를 다음에 실행할 때 새 형식으로 올라간다. (규칙 블록 문구만 바뀌었으면 묻지 않고, 표 형식이 바뀌었으면 묻는다)

## 새 버전을 올릴 때

맨 위에 아래 형식으로 한 절을 추가하고, `plugin.json`·`marketplace.json`의 버전과 같은 번호를 쓴다.

```
## [x.y.z] - YYYY-MM-DD

### 추가 / 변경 / 수정
- <커맨드 이름>: <쓰는 사람이 알아챌 변화>

**계획서 형식**: <바뀐 것. 없으면 이 줄을 쓰지 않는다>
```

---

## [1.33.0] - 2027-01-02

### 추가
- `workflow-auto`: `--model <모델>` 옵션. 없으면 첫 단계가 쓴 모델을 끝까지 쓴다. 전에는 실행 도중 기본 모델을 바꾸면 다음 단계부터 모델이 달라졌다.
- `workflow-auto`: 단계가 도는 동안 5분마다 진행률과 진행 중 항목을 백그라운드 작업 출력에 쓴다.
- `workflow-auto`: 일시 오류(429·5xx·연결 끊김)는 최대 3번, 사용량 한도는 초기화까지(최대 6시간) 기다렸다가 같은 세션을 이어 간다. 전에는 바로 멈췄다.
- `workflow-auto`: 시작할 때와 usecase 계획서를 만든 직후에 `accounts.yaml`의 빈 값을 확인해 알린다. 전에는 usecase 실행 단계에서야 멈췄다.

### 변경
- `workflow-auto`: 로컬 환경에서 **같은 UC가 만든 데이터 하나를 지우는 단계**는 승인 없이 실행하고 결정 사항에 남긴다. 결제·발송·일괄 삭제나 로컬이 아닌 환경은 전처럼 실행하지 않고 멈춘다.
- `workflow-auto`: `--budget`이 실행 중인 단계에도 적용된다. 남은 금액에 이르면 그 단계를 끊고 멈춘다. `@계획서`로 이어 갈 수 있다.
- `workflow-auto`: `git push`와 `gh pr create`를 지시문뿐 아니라 권한으로도 막는다.
- `workflow-usecase-do`·`workflow-status`·`workflow-roadmap`: 일부 UC만 남았고 통과한 결과가 아직 유효하면 `다음:` 줄에 남은 UC ID를 붙인다. 통과한 UC를 다시 실행하지 않는다.
- `workflow-plan`·`workflow-plan-review`: 테스트·명령·화면으로 확인할 수 있는 완료 기준에는 `(확인: 사용자)`를 쓰지 않는다. 리뷰에서도 지적한다.

### 수정
- `workflow-auto`: 이미 다른 실행이 있어 시작하지 못했는데 "시작했다"고 알리던 것을 고쳤다. 실행 중인 PID와 끝내는 방법을 알려 준다.
- `workflow-auto`: 승인·판정이 필요해 멈췄을 때, 다시 불러도 같은 곳에서 멈추는 `workflow-auto` 대신 직접 실행할 커맨드를 안내한다.

## [1.32.0] - 2027-01-02

### 변경
- `workflow-plan`·`workflow-plan-review`·`workflow-usecase-plan`: Claude가 스스로 부를 수 있게 열었다(`disable-model-invocation` 제거). "작업계획서 만들어 줘"처럼 말로 요청하면 실행된다. 세 커맨드는 다른 workflow 커맨드를 이어서 부르지 않고 `다음:` 줄로 안내만 한다.
- `workflow-do`: Claude가 스스로 부를 수 있게 열었다. "이 계획서대로 구현해 줘"처럼 작업계획서를 가리키며 구현을 요청할 때만 부르고, 계획서 언급이 없는 수정 요청에는 부르지 않는다. 마찬가지로 다른 workflow 커맨드를 이어서 부르지 않는다.
- `workflow-usecase-do`: Claude가 스스로 부를 수 있게 열었다. usecase 계획서의 실행을 요청할 때만 부른다. 삭제·발송처럼 되돌리기 어려운 단계는 그대로 실행 전에 묻는다. `workflow-init`·`workflow-roadmap`·`workflow-auto`는 그대로 `/`로 직접 입력할 때만 실행된다.
- Claude가 스스로 부를 때 대상 계획서가 분명하지 않으면(예: 끝나지 않은 계획서가 두 개인데 "계획서대로 구현해 줘") 하나를 골라 진행하지 않고 어느 것인지 묻는다.
- `workflow-usecase-plan`: usecase 계획서 경로(`@ai-work/usecases/…`)를 주면 원본 작업계획서를 찾아 그 문서를 갱신한다. "이 usecase에 시나리오 추가해 줘"처럼 말로 요청해도 된다.
- `workflow-usecase-plan`: 화면에서 검증할 것이 없어 중단할 때, 커밋 방식이 `자동`이면 계획서에 남긴 결정 기록도 커밋한다. 전에는 미커밋 변경으로 남았다.

### 수정
- `workflow-auto`: 단계를 시작할 때 `step-N.jsonl: No such file or directory`가 가끔 출력되던 것을 없앴다. 결과에는 영향이 없었다.

## [1.31.0] - 2026-12-29

### 변경
- `workflow-usecase-do`: UC를 실행하는 `usecase-runner` agent가 메인 세션의 모델을 따르지 않고 항상 Sonnet으로 실행된다. (UC가 1개라 커맨드가 직접 실행할 때는 메인 세션의 모델 그대로다)

## [1.30.1] - 2026-12-27

### 수정
- `workflow-auto`: macOS 기본 bash(3.2)에서 단계 최대 시간을 넘기면 멈춤 사유와 요약을 남기지 못하고 오류로 끝나던 것을 고쳤다.

## [1.30.0] - 2026-12-24

### 변경
- `workflow-usecase-do`: 정리 UC는 대상 UC의 생성이 확인된 데이터만 지운다. 확인되지 않으면 `정리 보류`로 두고 묻는다. (가입이 중복으로 실패했을 때 같은 이메일의 기존 회원을 지우지 않는다)
- `workflow-usecase-do`: 중단된 실행에서 이미 실행됐을 수 있는 되돌리기 어려운 단계는 재실행 전에 그 사실을 알리고 묻는다. 물을 수 없으면 실행하지 않는다.
- `workflow-usecase-do`: 예전 형식 문서의 계정 값은 환경 변수 출력이나 대화 입력 대신 `accounts.yaml`의 `legacy`에서 읽는다.
- `workflow-do`: 종료할 때 남긴 `미커밋:` 파일에 해시를 적는다. 그 뒤에 사용자가 고친 파일은 묻지 않고 커밋하지 않는다.
- `workflow-do`: 리뷰 중 바뀐 파일이 리뷰 지적과 맞지 않으면 되돌리지 않고 묻는다.
- `workflow-plan-review`·`workflow-do`: 사용자가 계획서에 적은 민감정보를 커밋 전에 찾아 가릴지 묻는다.
- `workflow-usecase-do`: 실행마다 `실행 기준`(커밋·미커밋 소스 지문·환경 지문)을 `4. 실행 결과`에 적는다. 이전에 통과한 UC에 기대는 완료 기준은 그 기준이 지금과 같을 때만 반영을 추천한다.
- `workflow-roadmap`: 업무를 취소·병합하면 다른 업무의 `선행`도 정리하고, 없는 번호·취소된 업무·순환을 확인한다.
- `workflow-do`: 시작 전 변경이 섞여 커밋에서 빼는 파일이 있으면, 그 파일이 있어야 빌드되는 파일도 함께 뺀다. 남는 것이 없으면 커밋을 미룬다.
- `workflow-do`: git 저장소가 아니어도 `코드 정리 및 리뷰`를 계획서의 파일 목록으로 진행한다.
- `workflow-plan`: 취소·병합된 업무 파일로는 계획서를 만들지 않는다. 로드맵 README에 사용자의 다른 변경이 있으면 함께 커밋할지 묻는다.
- `workflow-plan-review`: 원본에서 삭제된 요구사항, 이미 확인한 완료 기준의 의미 변경, 원격보다 뒤진 브랜치를 묻는다. 업무 파일은 `전제:`·공통 결정·약속의 변경까지 대조한다.
- `workflow-roadmap`: 브랜치 이름은 CLAUDE.md `## git` 형식을 먼저 따른다. detached HEAD에서는 새 브랜치를 만들게 한다. 모든 업무가 취소되면 `완료`, `0% (0/0)`으로 쓴다.
- `workflow-status`: usecase 계획서를 지정하면 UC별 결과를 보여 준다. git이 없어도 로드맵을 보여 주고, 판단할 수 없는 업무는 `반영 확인 못 함`으로 알린다.
- `workflow-usecase-do`: 원본 계획서를 찾지 못하면 멈추거나 usecase만 실행하도록 묻는다.
- `workflow-auto`: 다음 단계는 결과의 마지막 줄에서만 읽는다. 단계 최대 시간 초과, 비용을 읽지 못함, 다른 계획서를 가리킴이면 멈춘다. 수정 지시가 없는 `usecase-do → do`는 `--fix-rounds`로 세지 않는다. 로그 폴더는 본인만 읽을 수 있다.

### 수정
- `workflow-auto`: 다음 커맨드에 `하·한·해·화·확` 같은 글자(U+D400~U+D7A3)가 있으면 GNU grep 3.6의 UTF-8 로캘에서 줄을 놓쳐, usecase가 실패했는데 완료로 끝나던 것을 고쳤다.
- `workflow-auto`: 리뷰 지적을 고를 때 질문마다 첫 추천만 반영하고 `(추천)`으로 표시한 나머지 추천 지적을 빠뜨릴 수 있던 것을 고쳤다.
- `workflow-auto`: 사람이 판정할 완료 기준이 하나도 없는데 `사용자 확인 필요`로 멈추라고 읽히던 규칙을 고쳤다. 실패하거나 남은 usecase가 있으면 멈추지 않고 그 다음 커맨드로 이어 간다.
- `workflow-do`: 새 파일만 만든 작업이 정리·리뷰를 건너뛰던 것, 병렬 실행의 스냅샷에 추적 중인 비밀 파일의 내용이 git 객체로 남던 것, PowerShell에서 되돌린 파일의 인코딩이 바뀔 수 있던 것을 고쳤다.
- `workflow-plan-review`: 다른 브랜치에서 읽은 요구사항 문서를 추적하지 않는 파일로 다루던 것을 고쳤다.
- `workflow-roadmap`: 기준 브랜치를 바꾼 뒤 요구사항 문서를 다시 읽지 않던 것, 업무 파일 경로를 언급만 한 계획서를 그 업무의 계획서로 연결할 수 있던 것을 고쳤다.
- `workflow-status`: 완료 뒤 usecase가 실패한 계획서에 `없음 (완료)`를 쓸 수 있던 것, 커밋하지 않은 계획서의 진행중·실패를 세지 못하던 것, 원격에만 있는 로드맵에 맞지 않는 전환 명령을 안내하던 것을 고쳤다.
- `workflow-usecase-do`: 증적을 가린 뒤 찍는 사이에 화면이 다시 그려지면 가리지 않은 값이 찍힐 수 있던 것을 고쳤다. 새로 그려진 요소도 가리고, 가림이 풀렸으면 그 사진을 지운다.
- `workflow-plan`·`workflow-roadmap`: `git add`만 하고 커밋하지 않은 요구사항 문서의 커밋 칸이 비던 것을 고쳤다. 추적하지 않는 문서와 같이 다룬다.
- `workflow-init`: 무시되는 파일을 하나만 보고 판단하던 것을 파일마다 확인하도록 고쳤다. 대상이 심볼릭 링크면 실제로 바뀌는 파일을 알리고, 저장소 밖을 가리키면 중단을 추천한다.
- `ui-design`: 서버에서만 검증하기로 한 화면에 화면 쪽 검증을 요구할 수 있던 것을 고쳤다.
- `workflow-init`: 버전을 알 수 없는 eGovFrame 4.x를 추천하던 것, PowerShell에서 삭제 실패를 놓치던 것, `적용하고 CLAUDE.md만 커밋`을 골라도 커밋 조건에 없던 것을 고쳤다.
- `workflow-auto`: 첫 단계 뒤 멈추면 요약에 `계획서: 없음`이 남던 것, 동시에 시작한 실행이 서로의 잠금을 지울 수 있던 것을 고쳤다. `완료` 계획서라도 실패하거나 실행하지 않은 usecase가 있으면 이어 간다.
- 모든 커맨드: 커밋이 실패하면 사용자가 미리 스테이징해 둔 내용까지 풀리던 것을 고쳤다. `workflow-usecase-plan` 커밋에 다른 스테이징 파일이 섞일 수 있던 것도 고쳤다.
- `workflow-usecase-do`: 사용자가 띄워 둔 서버를 종료 대상으로 기억할 수 있던 것, 반영하지 않기로 답한 완료 기준까지 반영하라고 읽히던 문구, 증적 보호 약화의 예가 반대로 적혀 있던 것, 스크린샷 경로 방식 `옮김`이 다음 UC로 넘어가지 않던 것을 고쳤다.
- `workflow-plan`: detached HEAD에서 `생성 안 함`을 고르면 요구사항 문서와 계획서를 묻지 않고 커밋하던 것을 고쳤다. 기본 브랜치처럼 커밋 전에 묻는다.
- `workflow-usecase-plan`: 정리 UC가 끝에 있는 문서를 갱신할 때 새 UC 번호가 겹칠 수 있던 것을 고쳤다.
- `plan-mark.sh`: 진행 표시 맞추기나 쓰기가 실패하면 체크와 이력도 남기지 않는다. (바뀐 것이 없다고 보고 다시 써서 이력이 겹치던 것) `구분` 열이 없는 예전 이력 표에는 그 열에 맞춘 행을 붙인다.
- `plan-progress.sh`: 로드맵 README를 작업계획서로 잘못 보던 것, 본문에 예로 든 `<!-- 규칙 블록 -->`까지 바꾸던 것을 고쳤다. 두 스크립트 모두 쓰다가 끊겨도 계획서가 잘리지 않는다.
- `codex-review`: 잘린 응답을 지적 0건으로 읽던 것, 종료 신호를 무시하는 프로세스가 남던 것, 취소하면 로그가 든 임시 폴더가 남던 것, 뒤에서 도는 감시 프로세스를 끝낼 때 드물게 결과 폴더까지 지울 수 있던 것을 고쳤다.
- `codex-review`: Codex가 읽은 파일의 내용이 실패 사유로 계획서에 남을 수 있던 것과, 리뷰 기준 절 제목이 실제 문서와 달랐던 것을 고쳤다.

**계획서 형식**: 결정 · 이력 기록 규칙에서 본문의 미결 표시를 `(미결: 결정 #n)`으로 쓰도록 했다. 로드맵 관리 규칙에 모든 업무가 취소됐을 때의 상태를 더했다.

## [1.29.0] - 2026-12-09

### 변경
- `scripts/service-monitor.sh`를 workflow 플러그인에서 sysmon 플러그인(1.2.0)으로 옮겼다. `/sysmon:install`로 `~/.claude/scripts/`에 설치하고(alias `svcmon`), 플러그인이 업데이트되면 세션 시작 때 설치본도 바뀐다. README `sysmon 플러그인` 참고.

## [1.28.0] - 2026-12-09

### 추가
- `scripts/service-monitor.sh`: 목록이 화면을 넘으면 위/아래·PgUp/PgDn·Home/End(또는 `k`/`j`·스페이스·`g`/`G`)로 스크롤한다. `+N more` 대신 `1-3 of 16  ↑0 ↓13` 줄을 보여 주고, 3초마다 갱신돼도 스크롤 위치를 유지한다. `q`로 끝낼 수 있다.

### 수정
- `scripts/service-monitor.sh`: 서버를 띄운 Claude Code 세션이 끝나면 서버가 떠 있는데도 목록에서 사라지던 것을 고쳤다. 세션의 claude.exe가 끝나면 서버의 부모 PID가 없는 프로세스를 가리켜 자손 추적이 끊기고, 세션 파일도 지워지기 때문이다. 한 번 추적한 프로세스를 `~/.claude/service-monitor/tracked.txt`에 PID·생성 시각·프로젝트로 남겨 계속 추적하고, 프로젝트 이름 뒤에 `(ended)`를 붙인다. 모니터를 켜기 전에 세션이 끝난 서버는 여전히 보이지 않는다.
- `scripts/service-monitor.sh`: 화면이 갱신될 때마다 깜빡이던 것을 고쳤다. 화면 전체를 지우고 다시 그리던 것을 제자리에 덮어쓰도록 바꿨다. 종료하면 원래 터미널 화면으로 돌아간다.
- `scripts/service-monitor.sh`: psmux 창의 Git Bash에서 Ctrl+C로 꺼지지 않던 것을 고쳤다. 함께 띄운 PowerShell이 콘솔 입력을 넘겨받아 콘솔 입력 모드를 바꾸면 Ctrl+C가 SIGINT가 되지 않는다. PowerShell의 입력을 `/dev/null`로 떼어 내고, 글자로 들어온 Ctrl+C(`\003`)도 `q`처럼 종료한다.

### 변경
- `scripts/service-monitor.sh`: SESSION 열(세션 id 앞 8자리)을 PROJECT 열(세션 작업 폴더 이름, 홈 폴더는 `~`)로 바꾸고, 띄운 뒤 지난 시간을 보여 주는 UPTIME 열을 더했다. 한글 폴더 이름도 열이 어긋나지 않는다.
- `scripts/service-monitor.sh`: 주소를 IPv4 형태로 보여 준다. `::`는 `0.0.0.0`, `::1`은 `127.0.0.1`, `::ffff:a.b.c.d`는 `a.b.c.d`로 바꾸고, 같은 포트의 `0.0.0.0`·`::`는 `0.0.0.0, ::` 대신 `0.0.0.0` 한 줄이 된다.
- `scripts/service-monitor.sh`: 갱신 주기를 2초에서 3초로 바꿨다. (`SERVICE_MONITOR_INTERVAL`로 바꿈) 전에는 매번 `powershell.exe`를 새로 띄우느라(약 3초) 실제로는 5초쯤마다 갱신됐다. 이제 PowerShell 하나를 계속 띄워 두고 조회 시간을 뺀 만큼만 기다려 정해진 주기대로 갱신한다.

## [1.27.0] - 2026-12-09

### 추가
- `scripts/service-monitor.sh`: Claude Code 세션과 그 자식 프로세스가 LISTEN 중인 TCP 포트를 서비스 이름·띄운 세션 id·주소·포트·PID로 2초마다 보여 준다. 별도 터미널에서 실행하고 Ctrl+C로 끝낸다. Windows(Git Bash) 전용. README `공통 파일` 참고.

## [1.26.3] - 2026-12-09

### 수정
- workflow-auto: `workflow-do`의 simplify·code-review 지적 선택에서 추천할 지적이 없는 질문이 나오면 `추천 없는 질문`으로 멈추던 것을 고쳤다. 그 질문은 `반영하지 않음`(자동 추천)으로 기록하고 계속 진행한다. 지적이 4건 이상이고 계획과 충돌하거나 기존 문제인 지적이 섞이면 자주 멈췄다. (측정 4회 중 3회)

## [1.26.2] - 2026-12-08

### 변경
- 알림 hook: 토스트 표시 시간을 다시 기본(약 5~7초)으로 되돌렸다. 같은 보낸 곳(Windows PowerShell)의 토스트는 위로 쌓이지 않고 하나씩 차례로 떠서, 25초로 두면 동시에 온 알림이 늦게 나온다. 놓친 알림은 알림 센터에서 본다.

## [1.26.1] - 2026-12-08

### 변경
- 알림 hook: Windows 토스트가 화면에 떠 있는 시간을 기본(약 5~7초)에서 약 25초로 늘렸다. (토스트 `duration="long"`)

## [1.26.0] - 2026-12-08

### 추가
- `workflow-auto`: 요구사항(문장·`@요구사항 문서`·`@로드맵 업무 파일`)부터 plan → (plan-review) → do → usecase-plan → usecase-do를 질문마다 추천안으로 정해 끝까지 자동으로 진행하는 커맨드. 시작 전에 한 번 확인한 뒤 드라이버 `scripts/auto-run.sh`를 세션의 백그라운드로 띄우고, 드라이버는 단계마다 새 `claude -p` 세션을 실행해 완료 보고의 `다음:` 줄로 잇는다. `@계획서`를 주면 `workflow-status`가 가리키는 다음 커맨드부터 이어 간다. 끝나면 단계별 표·비용 합계·자동 추천 결정 목록을 보고한다.
- 드라이버는 멈춤 줄(`자동 진행 멈춤:`), 결과 없음·오류, 다음 줄이 없는데 계획서 미완료, 체인 밖 커맨드, 같은 프롬프트, usecase 실패 수정 횟수(`--fix-rounds`, 기본 2), 단계 수(`--max-steps`, 기본 12), 누적 비용(`--budget`, 기본 $100)에서 다음 단계를 시작하지 않는다. 결과 줄 뒤에도 출력이 이어지는 세션(`/simplify`처럼 백그라운드 agent를 기다려 다음 턴이 이어지는 경우)은 끊지 않고 마지막 결과 줄을 쓰며, 결과 줄 뒤 출력 없이 60초(`WORKFLOW_AUTO_WAIT_S`)가 지나야 세션을 끝낸다. 로그는 저장소 밖 `${TMPDIR:-/tmp}/workflow-auto/`에 남긴다. 시험: `tools/auto-test/test.sh` (CI 등록)

### 변경
- `workflow-plan`·`workflow-plan-review`·`workflow-do`·`workflow-usecase-plan`·`workflow-usecase-do`: AskUserQuestion이 없고 시스템 프롬프트에 `WORKFLOW_AUTO=recommend` 줄이 있을 때(자동 추천 모드, `references/auto-mode.md`) 질문 목록을 내고 멈추는 대신 추천안으로 정해 계속한다. 결정은 `2. 결정 사항`에 `(사용자 답 아님 — 자동 추천)`으로 남는다. 추천이 없거나 사용자만 아는 값이 필요한 질문, 기본 브랜치 커밋은 멈춘다. `(확인: 사용자)` 완료 기준은 `[ ]`로 두고 다음 줄 판정에서 남은 것으로 치지 않는다. Codex 교차 리뷰는 보내지 않는다. 마커가 없는 비대화형 실행은 전과 같다.

## [1.25.1] - 2026-12-07

### 수정
- 알림 hook: AskUserQuestion으로 질문하면 질문 알림 뒤 6~12초에 승인 대기 알림이 하나 더 뜨던 것을 고쳤다. 질문 창도 `permission_prompt` 알림을 내기 때문이다. 같은 세션에서 질문 알림 뒤 15초 안에 오는 승인 대기 알림은 띄우지 않는다.
- 알림 hook: 백그라운드 작업이 남아 있는데 `완료`로 알리던 것을 고쳤다. 이때는 `<폴더> · 응답 끝남 (백그라운드 N개 실행 중)`으로 알린다.
- 알림 hook: 알리지 않는 실행을 `CLAUDE_CODE_ENTRYPOINT`가 `cli`가 아닌 모든 값에서 알려진 값(`sdk*`·`*vscode*`·`*desktop*`·`*github-action*`)으로 좁혔다. 이 값은 공식 문서에 없어서, Claude Code가 터미널 실행의 값을 바꾸면 알림이 조용히 멈출 수 있었다.

### 변경
- 알림 hook: 같은 작업 폴더의 같은 종류 알림은 새 알림이 이전 알림을 대체하고, 1시간 뒤 알림 센터에서 사라진다. 전에는 알림마다 따로 남아 3일 동안 쌓였다.

---

## [1.25.0] - 2026-12-07

### 추가
- 알림 hook (Windows 11): Claude가 `AskUserQuestion`으로 질문할 때, 권한 승인을 기다릴 때, API 오류로 멈췄을 때, 응답을 마쳤을 때 Windows 11 토스트 알림을 띄운다. 제목은 `<작업 폴더> · 질문`처럼 폴더 이름과 종류이고, 본문은 질문 문장·승인 메시지·응답 첫 줄이다. Git Bash가 필요하고 별도 설치는 없다. macOS·Linux·WSL·Windows 10에서는 아무것도 하지 않고, 터미널의 대화형 Claude Code에서만 알린다. (`claude -p`·SDK, VS Code 확장·데스크톱 앱에서는 알리지 않음) 알림은 실행한 그 PC에만 뜬다.
- **기본으로 켜져 있다.** 이 버전으로 업데이트하면 알림이 뜨기 시작한다. 끄려면 개인 설정 `~/.claude/settings.json`에 `{ "env": { "WORKFLOW_NOTIFY": "off" } }`를 넣고 다시 시작한다. 일부만 켜려면 `WORKFLOW_NOTIFY_EVENTS`에 `question`·`permission`·`error`·`done` 중 켤 것을 쉼표로 적는다. (예: 응답마다 오는 완료 알림을 빼려면 `question,permission,error`) README `알림 hook` 절 참고.

---

## [1.24.2] - 2026-12-06

### 변경
- marketplace 이름을 `workspace-workflow`에서 `workflow-tools`로 바꿨다. 설치 이름은 `workflow@workflow-tools`다. 이전 이름으로 설치했다면 `/plugin uninstall workflow@workspace-workflow`, `/plugin marketplace remove workspace-workflow` 후 `/plugin marketplace add developions/workflow-plugin`, `/plugin install workflow@workflow-tools`로 다시 설치한다. 프로젝트 `.claude/settings.json`의 `extraKnownMarketplaces`·`enabledPlugins` 키도 새 이름으로 고친다.

---

## [1.24.1] - 2026-12-04

### 수정
- `workflow-plan-review`: macOS처럼 `timeout`·`gtimeout` 명령이 없는 환경에서도 Codex 교차 리뷰에 시간 제한(`WORKFLOW_CODEX_TIMEOUT`, 기본 480초)이 걸린다. 전에는 제한 없이 실행되어 Codex가 멈추면 리뷰가 끝없이 기다렸다. 두 명령이 없으면 bash로 시간을 재고, 넘으면 Codex와 그 자식 프로세스를 끝낸 뒤 `시간 초과`로 처리한다.

---

## [1.24.0] - 2026-12-03

### 변경
- `workflow-plan`: engineering 플러그인 skill(`testing-strategy`·`architecture`·`deploy-checklist`·`system-design`)을 부르지 않는다. 대신 4단계에 `테스트 설계 점검`(입력의 누락·형식·타입·경계값, 오류 우선순위, 시간 기준, 실패 시 상태, 동시성·영속성, 바뀌지 않아야 할 동작, 이스케이프·권한, 테스트 격리)과 `운영 점검`(롤백 판단 기준, 이전 버전 호환, 배포 직후 스모크 확인, 지켜볼 로그·지표)을 두고, 3단계 설계안 비교에 평가 기준(복잡도, 운영 부담, 되돌리기 쉬움, 실행 환경 제약, 숙련도)을 적는다. 블라인드 비교에서 engineering을 켠 1.23.0보다 테스트 설계·리스크 점수가 높았고, 계획 한 번에 약 20~25초가 더 든다. (`ai-work/tests/261203_plan_engineering_compare.md`)
- `workflow-plan-review`: 테스트 계획 관점에서 작업 항목 테스트를 `테스트 설계 점검`과 대조하고, 리스크 관점에서 `운영 점검` 항목을 본다.

---

## [1.23.0] - 2026-12-02

### 변경
- `workflow-plan`: 계획서의 규칙 블록(`진행 관리 규칙`·`결정 · 이력 기록 규칙`, 3,875자)을 모델이 쓰지 않는다. 그 자리에 `<!-- 규칙 블록 -->` 한 줄을 쓰고, 쓴 직후의 진행 표시 확인을 `--rules`로 불러 스크립트가 템플릿 문구 그대로 넣는다. 같은 샘플로 각 5회 비교한 E2E에서 plan 한 번이 232초 → 207초(−11%), 출력 토큰 −14%, 비용 −8%였다. (`ai-work/tests/261202_plan_speed_compare.md`) 스크립트를 실행하지 못하면 예전처럼 Edit로 넣는다.
- `workflow-roadmap`: 로드맵 README도 같은 방식으로 규칙 블록(2,840자)을 스크립트가 넣는다. README Write와 같은 메시지에서 바로 뒤에 부르므로 턴이 늘지 않는다. (측정 안 함. 한 번에 약 15~20초로 추정)

### 추가
- `plan-progress.sh --rules`: `<!-- 규칙 블록 -->` 줄을 템플릿의 첫 `>` 묶음으로 바꾸고 `규칙 블록 넣음 (N줄)`을 출력한다. 로드맵 README(`## 2. 업무 목록`이 있음)는 `roadmap-template.md`, 그 밖은 `plan-template.md`를 쓴다. CRLF 파일은 넣는 줄도 CRLF로 쓴다. 로드맵 README는 진행 표시를 확인하지 않는다. 시험은 `tools/plan-progress-test/test.sh`에 9건 추가.

## [1.22.0] - 2026-12-02

### 추가
- `scripts/plan-mark.sh`: 작업계획서의 체크 표기 바꾸기(`--start`·`--done`·`--reset <ID,...>`)와 `8. 작업 이력` 행 추가(`--log <구분> <내용>`)를 한 번에 한다. 체크 표기를 바꾸면 `최종 갱신`을 같은 시각으로 고치고 `plan-progress.sh --fix`까지 돌린다. 하나라도 틀리면 파일을 고치지 않는다. 시험은 `tools/plan-mark-test/test.sh`.

### 변경
- `workflow-do`: 항목 착수·완료와 완료 기준 확인을 `plan-mark.sh` 한 번으로 기록한다. (`계획서 표시`) 1.20.0 E2E(s7-7)에서 항목 하나마다 시각 조회, 계획서 Edit 3~5회, 진행 표시 스크립트, 다시 읽기로 약 8번 부르던 것을 1~2번으로 줄였다. 같은 샘플로 전후를 비교한 E2E에서 계획서 기록 호출 44 → 14, 도구 호출 83 → 56, 턴 86 → 63이었다. (`ai-work/tests/261202_do_speed_compare.md`) 같은 때 일어나는 것(완료·`Phase` 행·다음 항목 착수)은 한 번에 부른다. `[V]`는 지금처럼 항목마다 따로 바꾸고, `do 시작` 행은 묶으려고 미루지 않고 구현 전에 쓴다.
- `workflow-do`: 드물게 쓰는 분기를 `references/workflow-do/`로 빼서 지시문이 124KB에서 약 75KB로 줄었다. 다른 브랜치의 계획서 찾기, 추가 지시 반영(업무 파일 반영 포함), 예전 형식 올리기, 미커밋 변경 분류와 이전 실행 정리, 병렬 그룹, `코드 정리 및 리뷰` Phase, 로드맵 업무가 해당한다. 그 분기에 들어설 때만 읽으므로 나머지 턴마다 들어가는 입력이 준다. 규칙 문장은 바꾸지 않았다.
- `tools/flow-test/summarize.js`: 메인 대화의 도구 호출만 세고, 계획서 Edit·코드 Edit·시각 조회·진행 표시 스크립트·Read로 나눈 분류와 걸린 시간을 적는다.

### 수정
- `plan-progress.sh`: Windows 경로(역슬래시)를 받으면 awk가 `escape sequence` 경고를 내던 것을 고쳤다. (경로를 `awk -v` 대신 환경 변수로 넘긴다)

## [1.21.0] - 2026-12-02

### 변경
- `usecase-runner`: 한 단계의 결과 기록, 다음 단계의 `[~]` 표시, 다음 단계의 첫 브라우저 호출을 한 메시지로 보낸다. 계획서만 고치는 턴을 없앤다. (지난 실행 기록 fixture 791턴 중 264턴이 Edit만 있는 턴이었다) 다음 단계가 판단을 기다려야 할 때(실패 뒤 판단, `확인 필요`, 실행하지 않을 단계, 열린 확인 창)는 묶지 않는다.
- `workflow-usecase-do`: 준비의 읽기 전용 확인(git·check-ignore·health·시각), UC 사이의 `browser_close`·`browser_resize`·Agent 호출, 마무리의 계획서 편집을 묶어 보낸다. agent에 맡길 때는 프롬프트를 만들려고 `usecase-runner.md`를 미리 읽지 않는다.

### 수정
- `usecase-runner`·`workflow-usecase-do`: 브라우저 도구가 MCP timeout으로 끝나면 다시 부르지 않는다. `browser_snapshot`으로 확인 창이 열렸는지 보고, 그 창이 기대한 것이면 이어 가고 아니면 `확인 필요`로 돌려준다. 결과에 `MCP timeout:` 줄을 쓰고, 커맨드는 `4. 실행 결과` 비고와 완료 보고에 `CLAUDE_CODE_MCP_TOOL_IDLE_TIMEOUT` 설정 권장을 적는다. (Enter가 아닌 키의 `browser_press_key`가 alert를 띄우면 응답하지 않아 기본 30분을 기다린 사례)

---

## [1.20.0] - 2026-12-02

### 변경
- 모든 커맨드·agent·skill: 지시문을 영어로 바꿨다. 사용자에게 보이는 질문·보고와 계획서·로드맵·usecase 문서·커밋 메시지는 그대로 한국어(합니다체)로 쓴다. 각 문서 앞의 `## Language` 절이 이 규칙을 정한다. 계획서 템플릿, 규칙 파일(`templates/`), 문서마다 쓰는 형식(결과 형식·기록 형식·PR 본문 초안 등), 백틱 안의 한글 문자열(섹션 제목·상태 값·표시·선택지)과 frontmatter `description`은 한국어 그대로다. 시험에서 커맨드를 한 번 읽는 데 드는 입력 토큰이 `workflow-do` 약 1.6만(−14%), `workflow-status` 약 3천 줄었다.
- `workflow-status`: 인자 없이 실행하면 현재 브랜치가 작업 브랜치인 계획서는 `완료`여도 표에 보여 준다. (다음 칸은 `없음 (완료)`)
- `workflow-do` 등: 질문에 답하는 방법에 관한 대화 지시(예: 질문 도구가 없으니 추천안으로 정해 진행)는 적용 범위와 상관없이 그 지시를 받은 실행에만 적용한다. 뒤 커맨드는 다시 묻고, 물을 수 없으면 멈춘다.

### 수정
- `workflow-init`: `.claude/CLAUDE.md`가 CRLF 파일일 때 덧붙이는 명령이 `sed 's/$/\r/'`가 아니라 줄바꿈이 든 문자열로 적혀 있던 것을 고쳤다.
- `workflow-usecase-do`: 개인 파일이 증적 설정을 약하게 바꾼 경우의 예를 `on`을 `off`로 바꾼 것으로 바로잡고, 전용 무시 파일을 더하는 준비 단계 참조를 3·7번으로 고쳤다.

**계획서 형식**: 규칙 블록 `결정 · 이력 기록 규칙`의 대화 지시 적용 범위 줄에 위 예외 문장을 덧붙였다. (첫 문장이 같아 진행 중인 계획서는 묻지 않고 갱신된다)

## [1.19.0] - 2026-12-02

### 추가
- `scripts/run-bash.ps1`: Bash 도구가 없는 Windows 세션에서 `plan-progress.sh`·codex-review `run.sh`를 실행하는 래퍼. Git Bash를 `git --exec-path`에서 Git 루트까지 거슬러 찾고(PortableGit 포함), 없으면 `System32`(WSL)·`WindowsApps`가 아닌 `bash`를 쓴다. 출력은 UTF-8로 받아 한글이 깨지지 않고, 종료 코드를 그대로 돌려준다. `git --exec-path`가 드라이브 문자 없는 경로(MSYS2·Cygwin)면 거슬러 찾지 않는다. 못 찾으면 `bash 없음`·127. 시험은 `tools/run-bash-test/test.ps1`. (요구사항 `ai-work/requirements/workflow-flow-handoff-fixes.md` HF-02)
- `tools/flow-test/`: init부터 시작하는 E2E 샘플(`init-fixture.sh`)과 Bash 도구를 뺀 단계 실행 스크립트(`init-run.sh`). 요약에 Bash 유무, 진행 표시 스크립트 첫 시도, 브랜치별 init 산출물을 적는다.

### 변경
- `workflow-init`: 새 브랜치에 커밋했으면 기본 브랜치에 합친 뒤 plan을 시작하라고 안내하고, 완료 보고를 `다음: /workflow:workflow-plan <요구사항>` 줄로 끝낸다. 합치지 않고 plan을 시작해도 plan이 init 브랜치에서 작업 브랜치를 갈라 만든다고 함께 적는다. (HF-01)
- `workflow-plan`: 합쳐지지 않은 커밋이 init 산출물뿐인 브랜치에서 실행하면 `현재 브랜치 기준`을 추천하고, 기본 브랜치 기준이면 빠지는 파일·섹션과 init 커밋이 PR에 함께 들어간다는 것을 적는다. 이때 작업 브랜치는 init 브랜치에서 새로 갈라 만드는 것을 추천한다. 브랜치 이름 후보는 CLAUDE.md `## git` 형식 → 기존 관례 → 기본 형식 순서다. (HF-01, HF-12)
- 계획서를 고치는 커맨드 모두·`workflow-status`·`workflow-roadmap`·`usecase-runner`: Bash 도구가 없으면 `run-bash.ps1`로 스크립트를 실행한다. 호출 앞에 `[Console]::OutputEncoding`을 UTF-8로 두어 한글 출력이 깨지지 않게 한다. 래퍼가 127이거나 실행 정책 등으로 래퍼 자체를 실행하지 못하면(`run-bash.ps1 실행 불가`) 예전처럼 직접 센다. (HF-02)
- `workflow-plan-review`: Bash 도구가 없어도 Codex 교차 리뷰를 건너뛰지 않는다(`Get-Command codex`, `run-bash.ps1`로 `run.sh`). 비대화형이면 질문 목록에 Codex 전송 여부를 넣고, 대화로 명시적 동의를 받으면 그 리뷰에서 보낸다. "추천안대로"는 동의가 아니다. (HF-02, HF-05)
- `workflow-plan-review`: 서버·브라우저를 띄우는 동적 확인을 하지 않는다. 소스로 확인할 수 없는 동작을 근거로 한 지적에는 `(동작 미확인)`을 붙이고, 확인되지 않은 전제에 기댄 선택지는 설명에 적는다. 요구사항 문서 커밋에도 detached HEAD면 묻는 예외를 적용한다. (HF-04, HF-12)
- 모든 커맨드: 대화 지시 기록의 `비고`에 적용 범위 `(이번 <커맨드>만)` / `(이후 계속)`을 적고, 뒤 커맨드는 `이번 … 만`인 지시를 제약으로 읽지 않는다. 범위가 적히지 않은 예전 행은 예전처럼 `이후 계속`으로 본다. (HF-07)
- `workflow-usecase-plan`: 정리 UC의 삭제 단계 묶음에 대상 UC 표시(`(UC-01 데이터)`)를 적어 그 UC가 만든 데이터만 지운다. 완료 보고의 선행 설명을 문서 `선행:`과 같게 쓴다. (HF-06)
- `workflow-usecase-do`·`usecase-runner`: 대상 UC 표시가 있는 정리 UC는 선행 UC가 일부 통과하지 못해도 실행하고, 지울 대상이 없으면 묶음 전체를 `[V]`(`대상 없음`)로 두고 `4. 실행 결과` 비고에 남긴다. (HF-06)
- `workflow-usecase-do`: 확인 창이 열린 채 사용자 확인이 오면 console 조회를 창을 닫은 뒤로 미룬다. 끊긴 agent가 남긴 상태를 바꾸는 `[~]` 단계는 화면·network로 실행 여부를 확인한 뒤 이어 가고, 구별할 수 없으면 묻는다(비대화형은 `[ ]`). 준비 중 중단에도 이번 실행이 띄운 서버를 끈다. (HF-08)
- `workflow-usecase-do`: 반영 직전에 원본 완료 기준이 아직 `(확인: usecase)`인지 확인한다(표시 없는 예전 기준은 그대로 반영). 계획서가 `완료`가 되면 `workflow-do` 형식의 PR 본문 초안을 보여 준다. (HF-03, HF-10)
- `workflow-status`: init 기록 파일이 현재 브랜치에 없고 다른 로컬 브랜치에만 있으면 알림 한 줄. 미결을 `workflow-do` 준비 3번과 같은 표현·섹션으로 센다. `이전 문서`로 교체된 usecase, 마지막 실행이 `브랜치 불일치`인 UC, 확인 방법이 `usecase`에서 바뀐 기준은 회귀·다음 커맨드 판정에서 뺀다. 같은 이름 로컬보다 앞선 원격 추적 브랜치도 검색하고, 그곳에서만 찾은 계획서는 로컬 전환 뒤 `git merge --ff-only`로 안내한다. (HF-01, HF-09, HF-10, HF-12)
- `workflow-roadmap`: 현황에서 `취소`로 시작하는 업무는 계획서 찾기·상태 바로잡기·다음 커맨드에서 뺀다. 회귀·다음 커맨드 판정과 usecase 분기를 `workflow-status`와 같은 기준으로 한다. (HF-09, HF-10)

### 수정
- `plan-progress.sh --fix`: 상태 단어(손으로 쓴 `진행중`·`완료됨`·`대기중` 포함) 뒤가 공백이나 `(`일 때만 상태 꼬리로 본다. `### Phase 1. 통계 — 완료율 계산 (100%)` 같은 제목의 이름을 지우던 문제. (HF-11)

**계획서 형식**: `결정 · 이력 기록 규칙`에 대화 지시의 적용 범위 줄을 더했다. (규칙 블록 문구만 바뀌어 묻지 않고 올라간다)

## [1.18.0] - 2026-12-01

### 변경
- `workflow-status`: Claude가 스스로 부를 수 있게 열었다(`disable-model-invocation` 제거). 사용자가 로드맵·계획서·usecase의 진행 상황, 남은 항목, 다음에 실행할 커맨드를 말로 물으면 Claude가 이 커맨드로 답한다. 읽기 전용이라 파일·브랜치·git 상태는 바뀌지 않는다. 나머지 커맨드는 그대로 `/`로 직접 입력할 때만 실행된다.

## [1.17.0] - 2026-12-01

### 변경
- `workflow-usecase-do`·`usecase-runner`: UC를 시작할 때마다 예외 없이 `browser_close`로 브라우저를 새로 연다. 앞 UC의 로그인 세션·탭·storage·라우트가 다음 UC로 넘어가지 않는다. 해상도는 다시 맞추고 console error는 UC마다 0건에서 센다. (요구사항 `ai-work/requirements/workflow-usecase-run-fixes.md` UR-01)
- `workflow-usecase-plan`: UC는 새 브라우저(로그아웃 상태)에서 시작한다는 전제. `선행:`은 서버 데이터만 이어 준다. 액션 `run_code_unsafe`를 조건부로 허용한다(브라우저 안 `page.route` 가로채기만, 서버·파일·외부 요청 금지). 브라우저·환경을 되돌리는 단계에는 `(정리)`를 붙인다.
- `workflow-usecase-do`·`usecase-runner`: UC가 실패로 멈춰도 그 UC의 `(정리)` 단계는 실행하고 기록한다. (UR-02)
- `workflow-usecase-do`: 되돌리기 어려운 단계를 실행하지 않기로 정해지면 그 단계가 있는 UC는 시작하지 않고 미실행으로 둔다. 비대화형에서도 유형 `정리` UC의 단계는 실행한다. (UR-03)
- `workflow-usecase-do`: 직접 띄운 서버는 실행이 끝날 때 끌지 묻는다(`끔` 추천, 비대화형이면 끈다). health가 3분 안에 응답하지 않으면 띄운 작업과 그 포트를 새로 잡은 프로세스를 끄고 `다시 기동해 기다림` / `중단`으로 묻는다. 완료 보고에 서비스 이름·PID를 적는다. (UR-04)
- `workflow-usecase-do`: 원본 계획서 반영 대상은 `6. 완료 기준`뿐이다(작업항목은 보고만). 마지막 실행이 `브랜치 불일치`인 UC의 통과는 세지 않는다. 원본 계획서를 고치면 `최종 갱신`도 고친다. (UR-05)
- `workflow-usecase-do`: 비대화형 대체 동작을 준비·종료 질문까지 표로 정했다(브랜치 다름·환경 없음·서버 꺼짐 → 중단, `accounts.yaml` 없음 → 뼈대 만들고 중단, 반영 → 하지 않고 보고, 커밋 → 커밋 방식대로 등). 사용자 답 없이 정한 처리는 원본 계획서 결정 사항에 `(사용자 답 아님 — 비대화형)`으로 남는다. (UR-07)
- `workflow-do`·`workflow-usecase-do`·`workflow-status`: 다음 커맨드가 서로를 되돌려 가리키지 않는다. usecase 기준만 남았으면 usecase 문서가 매핑하면 `workflow-usecase-do`, 아니면 `workflow-usecase-plan`. usecase 실행 실패 원인이 usecase 문서 쪽이면 `workflow-usecase-plan @<원본 계획서>`. 반영 질문을 못 해 남은 기준이면 같은 `workflow-usecase-do`. `(미결)`만 남으면 `workflow-do`가 미결 확정까지 한다. (UR-06, 요구사항 `ai-work/requirements/workflow-plan-do-fixes.md` PD-01)
- 모든 커맨드: 상단 표 `이슈`는 커밋을 잇는 키로만 쓰고, 사용자가 시키지 않으면 이슈 트래커(MCP 포함)를 조회하지 않는다. (PD-02)
- 모든 커맨드·agent: 질문과 완료 보고는 한국어 합니다체로 쓴다. 내장 skill·agent 결과가 영어여도 바꿔 쓴다. (PD-03)
- `workflow-do`·`workflow-plan-review`·`workflow-usecase-plan`·`workflow-usecase-do`: 작업 브랜치가 `해당 없음 (detached HEAD)`인 계획서는 커밋 방식이 `자동`이어도 커밋 시점마다 현재 브랜치를 보이고 묻는다. (PD-04)

### 수정
- `workflow-plan-review`: 계획서를 찾은 브랜치가 현재 브랜치뿐이면(로컬이 원격보다 뒤처짐) `git pull --ff-only 후 진행` / `중단`으로 묻는다. (PD-05)
- `workflow-plan-review`: git이 추적하지 않는 요구사항 문서에 `(미커밋 변경 포함)`을 붙이지 않고 `git 추적 안 함`을 유지한다. `git 추적 안 함 (민감정보)` 문서는 커밋하지 않는다. (PD-06)
- `plan-progress.sh --fix`: 상태 꼬리가 없는 Phase·UC 제목의 이름 일부를 지우던 문제. 꼬리가 상태 형식일 때만 바꾸고, 아니면 제목 끝에 상태를 붙인다. 시험 `tools/plan-progress-test/test.sh`. (PD-07)

### 추가
- `tools/flow-test/fixtures.sh`·`run.sh`·`summarize.js`: memo·auth 샘플로 usecase·plan-review·do 시나리오 S1~S6을 `claude -p` 실행하고 도구 호출 순서로 판정한다. 1.17.0 결과는 `ai-work/plans/261201/190951_usecase_run_plan_do_results.md`.

**계획서 형식**: `진행 관리 규칙`의 이슈 줄(이슈 트래커를 조회하지 않음)과 `자동` 예외 줄(detached HEAD면 커밋 전에 물음). 진행 중인 계획서는 다음 `workflow-do`·`workflow-plan-review` 실행 때 묻지 않고 새 문구로 바뀐다.

## [1.16.0] - 2026-12-01

### 추가
- `workflow-init`: React·TypeScript 규칙 템플릿. 지원 스택이 9개(`common`, `git`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`, `react`, `typescript`)가 된다. (요구사항 `ai-work/requirements/workflow-init-react.md`)
  - `react.md`(tv=1, 규칙 27개): 렌더링·Hooks·Effect, API 호출(실패 판정·공통 클라이언트), 보안(`dangerouslySetInnerHTML`, URL 스킴, 환경 변수 비밀 값, 토큰 저장, CSRF, 로그), 접근성. 본문 첫머리의 적용 범위 문장으로 JSP 화면용 스크립트·빌드 설정 파일에는 적용하지 않는다.
  - `typescript.md`(tv=1, 규칙 4개): 외부 데이터 확인, `@ts-ignore` 금지(이유를 적은 `@ts-expect-error`는 허용 — Google TypeScript Style Guide와 다른 선택), `strict`, 처리하지 않은 Promise.
  - 감지: `react`는 어느 `package.json`이든 의존성 키가 정확히 `react`일 때, `typescript`는 tsconfig가 있는 디렉토리 아래 앱 소스 `*.ts`·`*.tsx`가 있을 때(`*.d.ts`·`*.config.ts`만 있으면 감지하지 않음).
- `workflow-init` 알림: Next.js 의존성(전용 규칙 없음), 하위 디렉토리 `package.json`의 프론트 명령(`build`·`test`·`lint`·`typecheck`. CLAUDE.md에 넣지 않음).
- `tools/init-test/fe-fixtures.sh`·`fe-run.sh`: React·TypeScript 시나리오 샘플 8개를 만들고 `workflow-init`을 `preview`·`apply`·`rerun` 단계로 `claude -p` 실행한다.

### 변경
- `workflow-init`: 스택 질문을 백엔드(Java·MyBatis·JSP·eGovFrame)와 프론트엔드(React·TypeScript) 두 질문으로 나눠 한 번에 묻는다. (질문당 선택지가 4개까지라서)
- `workflow-init` `common.md`(tv=4): COMMON-002의 먼저 읽을 규칙 파일 목록에 `react.md`·`typescript.md`. `common.md`의 `tv`가 오르므로, 이미 깐 프로젝트는 다시 실행하면 `common.md` `업데이트`를 묻고 새로 감지된 React·TypeScript도 묻는다.
- `workflow-plan`: `paths` 규칙은 맞는 파일을 Read·Write·Edit할 때 읽히고 새 파일은 Write가 끝난 뒤 읽히므로 계획 단계에서 규칙 파일을 직접 읽는다. `react.md`는 `paths`가 넓어 적용 범위 문장으로 영향 범위 파일에 걸리는지 판단한다.

## [1.15.0] - 2026-11-30

### 변경
- `workflow-init` 규칙 템플릿 검토 반영. `common`·`java`·`jsp`·`egov3`·`egov4`의 `tv`가 오르므로, 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다.
  - `jsp.md`(tv=3): 주소 속성은 주소 확인 → 따옴표 속성에 `fn:escapeXml` 순서로 출력. `<c:url>` 결과는 HTML 이스케이프되지 않으므로 `var`로 받아 이스케이프한다(JSP-002·013)
  - `common.md`(tv=3): 업로드 `Content-Type`을 형식 판단 근거로 쓰지 않고, 서버가 내용을 읽어 처리하는 파일은 시그니처·내용을 확인(COMMON-043)
  - `java.md`(tv=4): 포맷 설정이 일부 항목만 정한 경우 항목별로 판단, 설정끼리 다를 때 Checkstyle → IDE 포매터 → `.editorconfig` 순, JAVA-051·052도 설정 우선(JAVA-050)
  - `egov3.md`·`egov4.md`(tv=3): `Impl` 이름·`service.impl` 패키지는 이름 기반 pointcut으로 트랜잭션을 거는 프로젝트에만 요구(004)
- `workflow-plan`: 규칙을 고를 때 `paths` 밖의 MyBatis 매핑 XML에도 `mybatis.md`를 적용(COMMON-002와 같은 기준)

## [1.14.0] - 2026-11-30

### 변경
- `workflow-init` `java.md` 포맷 규칙 보강 (`tv=3`). 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다.
  - 포매터 설정이 없는 프로젝트에서 포맷 기준이 비어 있던 문제: 기존 파일은 그 파일의 포맷을 따르고, 새 파일은 핵데이 포맷(하드탭·탭 4·120자·K&R)으로 쓴다(JAVA-050). 포매터 설정이 있으면 그 설정을 따른다.
  - 한 줄에 문장 하나(JAVA-051, 핵데이 3.5), 애너테이션 뒤 줄바꿈(JAVA-052, 핵데이 3.4)

## [1.13.0] - 2026-11-30

### 변경
- `workflow-init` 규칙 템플릿 보강 (Claude·Codex 교차 검토에서 중요도 중간 이상인 것). 모든 규칙 파일이 `tv=2`가 되므로, 이미 깐 프로젝트는 다시 실행하면 `업데이트`를 묻는다.
  - `common.md`: 객체 수준 권한(COMMON-016 보강), CSRF·HTTP 메서드(017), 서버가 정하는 값을 요청으로 받지 않기(018), 비밀번호 저장(019), 로그에 요청·VO를 통째로 남기지 않기(023), 자리표시자 없는 로거(021), XML `tx:advice`에도 같은 클래스 안 호출 문제(033), 실패 값을 반환해 커밋되는 문제(034), 서버 입력 검증·업로드/다운로드·redirect(040~042), MyBatis XML이 `paths`에 안 맞을 때(002)
  - `java.md`: 공유 Bean에 요청별 상태 두지 않기(040), 자원 닫기(041), 금액 계산(042), 문자열 `==` 비교 금지(043), 약어와 `VO` 접미어 충돌 정리(005)
  - `mybatis.md`: LIKE 검색의 `${}`(001), 세션·데이터소스(005), 메서드와 statement id(006), `@Param`(007), 빈 `IN` 목록이 대상을 넓히는 문제(011), `<if test>` 한 글자 비교(016), 부분 수정(017), 동시 변경(018), 페이징(019)
  - `jsp.md`: `paths`에 `jspx`, JavaScript로 값 넘기기(003), URL 문맥·`<c:param>`(013), CSRF 토큰(014)
  - `egov3.md`·`egov4.md`: `EgovBizException`이 checked 예외라 롤백 설정이 필요함(020), 013 문장을 두 파일에서 같게
  - `git.md`: push 여부 확인 전에 `git fetch`, 확인하지 못하면 push된 것으로 봄(GIT-002)

## [1.12.1] - 2026-11-30

### 수정
- `workflow-usecase-do`: 사용자가 `실패로 기록`을 골라 메인이 `_fail.png`를 찍을 때도 `usecase-runner`의 `증적 캡처`(준비 3번에서 정한 증적 설정의 `off`·`mask` 가림, 가리지 못하면 찍지 않음)와 `화면의 민감정보` 규칙을 따른다. 전에는 가림 없이 바로 찍었다.
- `workflow-do`: 병렬 그룹 스냅샷에서 추적하지 않는 비밀값 파일(`.env`, 키·인증서 등)은 내용을 git 객체로 저장하지 않고 해시만 기억한다. 그 파일을 agent가 바꿨으면 되돌리지 않고 사용자에게 알린다.
- `scripts/plan-progress.sh`: `--fix`에서 계획서 쓰기에 실패하면 고쳤다는 출력 대신 `실행 오류`와 종료 코드 1을 낸다. (커맨드가 직접 센다) 전에는 실패해도 종료 코드 0이었다.

## [1.12.0] - 2026-11-30

### 추가
- `workflow-init`: 스택과 상관없이 항상 까는 git 규칙 템플릿 `git.md`(GIT-001~003)를 더했다. 빌드·테스트가 깨진 상태로 커밋하지 않기, push된 커밋을 amend·rebase·force push 하지 않기(사용자가 커밋을 지정해 직접 지시하면 예외), 커밋 제목 50자 안팎·마침표 없음·과거형 아님. 제목 형식은 지금처럼 CLAUDE.md `## git`이 정한다.
- 이미 깐 프로젝트는 다시 실행하면 `git.md`를 복사하고 기록 파일 `on`에 `git`을 더한다. (커밋 제목은 `규칙 갱신`)

## [1.11.2] - 2026-11-30

### 수정
- `workflow-init`: CLAUDE.md `## git`의 저장소 형식 예(커밋 제목·브랜치 이름)를 고르는 기준을 정해 실행마다 같은 예가 나오게 했다.
- README `Claude Code 확인 결과`에 샘플 8개 시나리오 시험 결과와 설치하지 않은 소스로 시험하는 방법을 더했다.

## [1.11.1] - 2026-11-30

### 수정
- `workflow-init`: 대상이 `.claude/CLAUDE.md`면 섹션 덧붙이기를 규칙 파일 쓰기와 같은 셸 명령에 넣는다. 따로 쓰다 승인이 거부되면 규칙 파일만 적용되고 커밋됐다. CLAUDE.md를 쓰지 못하면 커밋하지 않는다.
- `workflow-init`: 저장소 커밋·브랜치 형식을 적는 방법을 정했다. 같은 글자는 그대로, 바뀌는 숫자는 `<번호>`로 쓴다. (예: `PROJ-<번호> <설명>`. 전에는 실행마다 `<KEY-번호>`·`PROJ-<번호>`로 달랐다)

## [1.11.0] - 2026-11-30

### 변경
- `workflow-init`: `꺼진 스택`에서 `유지`를 고른 스택을 기록 파일 `stacks.keep`에 남겨, 다시 실행해도 같은 질문을 하지 않는다. (전에는 감지되지 않는 스택을 실행할 때마다 물었다)
- `workflow-init`: eGovFrame 3.x·4.x 중 하나가 켜져 있으면 다른 쪽 파일은 늘 `삭제`를 추천한다. 둘 다 빌드 파일 근거(멀티모듈)면 4.x를 추천한다.
- `workflow-init`: 브랜치 이름이 `feature/<KEY-번호>-<이름>`처럼 접두어 뒤에 같은 키 모양이 이어지면 `project` 형식으로 본다. 커밋 형식의 자리가 이슈 키면 현재 브랜치의 키를 쓰고, 없으면 묻는다. 미리보기에 커밋 제목을 보여 준다.
- `workflow-init`: `.claude/`가 git에서 무시돼도 CLAUDE.md는 커밋한다. 앞선 실행이 만들고 커밋하지 못한 CLAUDE.md(추적되지 않음)도 다음 실행 커밋에 넣는다.
- `workflow-init`: 기록 파일이 있으면 멀티모듈 질문을 다시 하지 않는다. `package.json`에 없는 스크립트의 `프론트 …` 줄은 쓰지 않는다.

## [1.10.2] - 2026-11-30

### 수정
- `workflow-init`·README·QUICKSTART: 1.10.1의 "`.claude/`는 `acceptEdits`여도 쓰기마다 승인을 묻는다"는 설명을 고쳤다. 다시 시험해 보니 그 거부는 세션 scratchpad 안 저장소에서만 일어났고, 일반 저장소에서는 묶은 쓰기 명령이 통과했다. 쓰기를 셸 명령 하나로 묶는 동작은 그대로다. (권한 설정에 따라 셸 명령마다 승인을 물으므로 창이 많아야 한 번 뜨고, 거부되면 일부만 쓰이지 않는다)
- README `Claude Code 확인 결과`에 다시 실행(변경 없음), 커밋되지 않은 규칙 파일 커밋, 이 저장소만의 커밋 형식 시험 결과와 시험 방법을 더했다.

## [1.10.1] - 2026-11-30

### 수정
- `workflow-init`: `.claude/` 아래 쓰기(폴더, 규칙 파일 복사·삭제, 기록 파일)를 셸 명령 하나로 묶는다. Claude Code가 `.claude/`를 보호 경로로 다뤄 쓰기마다 승인을 묻기 때문에, 나눠 쓰면 승인 창이 여러 번 떴다. 승인을 받지 못하면 아무것도 쓰지 않고 멈춘다.
- `workflow-init`: 템플릿과 같지만 아직 커밋되지 않은 규칙 파일·기록 파일도 커밋에 넣는다. (전에는 untracked로 남았다)
- README `Claude Code 확인 결과`: 규칙이 언제 읽히는지(시작, Read, 새 파일 Write 뒤, agent) 실제로 확인한 결과를 적었다.

## [1.10.0] - 2026-11-30

### 추가
- `workflow-init`: 프로젝트의 스택(Java, MyBatis, JSP, eGovFrame 3.x/4.x)을 감지해 공통 코드 규칙 파일(`common`, `java`, `mybatis`, `jsp`, `egov3`, `egov4`)을 `.claude/rules/workflow/`에 그대로 복사한다. CLAUDE.md에 `## 명령`·`## git` 섹션이 없으면 감지한 빌드·테스트 명령과 git 형식으로 더한다. 다시 실행하면 플러그인이 고친 규칙은 업데이트를, 사람이 고친 규칙은 되돌림을 추천한다. 규칙마다 ID(`JAVA-005` 등)가 있어 예외는 `.claude/rules/project.md`에 ID를 들어 쓴다.
- `tools/init-test/test-templates.sh`: 규칙 템플릿 형식과 복사·비교 판정 시험.

### 변경
- `workflow-plan`: 계획 단계에서 `.claude/rules/`를 읽고, Plan agent 프롬프트에 해당 규칙을 규칙 ID와 함께 넣는다.
- `workflow-do`·`item-implementer`: `.claude/rules/workflow/`를 고치지 않는다. CLAUDE.md의 `(미정)` 명령은 찾지 못한 것으로 보고 다시 찾거나 묻는다.

`egov3.md`의 클래스 이름은 4.x 소스에서 패키지 이름만 바꿔 쓴 것이라 실제 3.x 프로젝트로 확인이 필요하다. (README `규칙 출처`)

## [1.9.0] - 2026-11-30

### 추가
- 이슈 트래커 연결: `workflow-plan`·`workflow-roadmap` 입력의 이슈 표시(`이슈 #1234`, `refs PROJ-123`, 이슈 URL)를 상단 표 `이슈`에 남기고, 그 계획서·로드맵의 모든 커밋에 `Refs: <키>` 줄을 붙인다. 로드맵 업무 계획서는 로드맵의 이슈를 이어받는다.
- `workflow-do`: 작업항목을 모두 마친 실행의 완료 보고에 PR 본문 초안(요약, `Refs:`, 변경 내용, 검증, 리스크·미결)을 보여 준다.
- `workflow-usecase-do`: `environment.yaml` 환경마다 `evidence`(`screenshot: on|off`, `mask: [CSS 선택자]`)로 증적 스크린샷을 끄거나 화면 일부를 가린다. 가린 요소의 문구는 실행 결과에도 옮기지 않고, 가리지 못하면 찍지 않는다.
- Codex 교차 리뷰: 프로젝트 `.claude/settings.json`의 `"env": { "WORKFLOW_CODEX": "off" }`로 묻지 않고 끈다. `WORKFLOW_CODEX_MODEL`을 지정하면 그 모델로 고정하고(못 쓰면 다른 모델로 바꾸지 않고 실패), 실제로 쓴 제공자/모델을 결정 사항에 남긴다.

### 변경
- `workflow-plan`·`workflow-roadmap`·`workflow-plan-review`: 요구사항 원문을 옮길 때 비밀번호·키·개인정보·실제 고객 데이터만 `<민감정보: 종류>`로 가린다. 추적하지 않던 요구사항 문서에 민감정보가 보이면 `자동`이어도 커밋하기 전에 묻는다.
- `usecase-runner`: `→ 실제:`·실패 상세에 옮기는 화면 문구의 개인정보를 가린다.

**계획서 형식**: 계획서·로드맵 상단 표에 `이슈` 행 추가(없는 예전 문서는 `-`로 본다. 형식 올리기 질문 없음). 규칙 블록에 `민감정보`·`이슈` 줄 추가(다음 실행 때 묻지 않고 갱신).

workflow-init(프로젝트별 CLAUDE.md·rules 생성)의 대상 버전은 1.10.0으로 옮겼다.

## [1.8.6] - 2026-11-30

### 수정
- `workflow-usecase-plan`·`workflow-usecase-do`: `accounts.yaml`·`environment.local.yaml`이 이미 git에 추적되고 있으면 무시 설정이 듣지 않는다는 것을 확인해 알린다. `accounts.yaml`이면 `workflow-usecase-do`가 계정 값을 읽기 전에 멈출지 묻는다. 추적 해제는 사용자가 한다. 무시 줄은 이미 있으면 다시 넣지 않는다.
- `workflow-status`·`workflow-roadmap`(현황): 완료한 계획서의 usecase를 다시 실행해 실패하면 `완료 · 회귀`로 보여 주고, 다음 커맨드로 먼저 안내한다. 기본 보기에서도 숨기지 않는다. 로드맵 업무 상태 칸은 바꾸지 않는다.
- `workflow-plan-review`: Bash 도구가 없으면(Windows에 Git Bash 없음) Codex 교차 리뷰를 묻지 않고 건너뛴다.
- `workflow-usecase-do`: Bash 도구가 없으면 서버 확인에 PowerShell `curl.exe`를 쓴다.
- QUICKSTART: Windows에서 Git Bash가 없을 때 빠지는 기능 표, 새 버전이 안 받아질 때의 `/plugin update` 안내를 더했다.

## [1.8.5] - 2026-11-29

### 수정
- `workflow-roadmap`: 요구사항 문서로 로드맵을 만들 때 업무 사이 선행·약속을 거꾸로 점검하고, 쓴 뒤 약속·공통 결정·배정 표시가 서로 맞는지 다시 맞춰 본다. 문서 안에서 내용이 부딪치면 요구 항목 원문을 우선한다.
- `workflow-plan`: 로드맵 업무 파일의 `참고:`·`이유:`·`전제:` 줄을 계획서로 옮기고, 정하지 않은 것 중 구현 세부는 묻지 않는다.

## [1.8.4] - 2026-11-29

### 수정
- `workflow-plan`: 앞 업무가 뒤 업무에서 정할 것을 써야 하면 추측하지 않고 묻는다. 파일 형식·스크립트 인터페이스 같은 업무 간 계약을 상세 설계 단계에서 묻는다.
- `workflow-roadmap`: 앞 업무가 뒤 업무의 것을 쓰는지 점검하고, 선행마다 약속을 둔다. 나뉜 업무 파일에 원문 번호 대응 줄을 둔다.

## [1.8.3] - 2026-11-29

### 수정
- `workflow-roadmap`: 업무 크기를 셀 때 확인·시험 항목과 공통 결정에서 더한 항목도 세고, 16개 이상이면 나눈다. 문서가 계획 단계로 넘긴 항목은 `정하지 않은 것`으로 옮긴다.

## [1.8.2] - 2026-11-29

### 수정
- `workflow-roadmap`: 업무 크기를 업무 파일 요구 항목의 최상위 줄로 센다. 더 나눌 수 없으면 계획에서 Phase로 나누도록 남긴다. 문서의 절 제목·표 행·목록을 옮기는 규칙을 정했다.

## [1.8.1] - 2026-11-29

### 수정
- `workflow-roadmap`: 요구사항 문서가 업무 분할을 정해 두어도 크기 기준을 넘으면 고친 분할안을 근거와 함께 추천한다. 문서에서 묻지 않고 옮긴 결정·이름에 `(문서 R-n)` 출처를 붙인다.

## [1.8.0] - 2026-11-29

### 추가
- 모든 커맨드: 완료 보고가 `` 다음: `<커맨드>` `` 한 줄로 끝난다. 입력창에 제안되면 Tab으로 받아 실행할 수 있다.
- `workflow-plan`: 리뷰를 권하면 다음 커맨드로 `workflow-plan-review`를, 아니면 `workflow-do`를 안내한다. 판정은 작업 이력 첫 행에 `리뷰 권장:`으로 남는다.

## [1.7.1] - 2026-11-27

### 수정
- `workflow-plan-review`: 리뷰 중 반영한 요구사항 문서 변경을 계획서보다 먼저 작업 브랜치에 커밋한다. 리뷰 전 사용자 메모는 결정과 부딪치지 않으면 묻지 않고 반영한다.
- `workflow-plan`: 요구에 없는 입력 상한(새 필드 최대 길이 등)은 기본값이 있어도 묻는다.
- `plan-progress.sh`: 출력을 `| head`로 잘라도 `--fix` 결과가 남는다.

## [1.7.0] - 2026-11-27

### 변경
- `workflow-plan-review`: 리뷰 입장(계획서를 변호하지 않고 그대로 구현했을 때 실패할 곳을 찾되, 근거 없는 지적은 올리지 않는다)을 둔다. 지적이 없는 관점도 무엇을 대조했는지 리뷰 결과에 남긴다. Codex 교차 리뷰도 같은 기준으로 읽는다.

## [1.6.1] - 2026-11-27

### 수정
- `codex-review`: Codex 실행이 실패해도 사유 한 줄만 보이고 임시 로그를 지운다. 사용량 한도에 걸리면 다시 쓸 수 있는 시각을 알린다.

## [1.6.0] - 2026-11-26

### 추가
- `codex-review` skill: Codex CLI가 설치되어 있으면 `workflow-plan-review`가 리뷰마다 Codex에도 보낼지 묻는다. (기본 `보내지 않음`) 받은 지적은 근거를 확인해 리뷰에 합치고 `(Codex)`로 표시한다.

## [1.5.8] - 2026-11-22

### 수정
- `workflow-usecase-plan`·`usecase-do`: 테스트 데이터 정리 UC만 실행하거나 딸린 정리 UC를 함께 실행할지 묻는다.
- `workflow-roadmap`: 무시되는 문서·저장소 밖 문서는 커밋하지 않는다.

## [1.5.7] - 2026-11-22

### 수정
- 전 과정(roadmap → plan → review → do → usecase) 연결 시험으로 찾은 문제를 고쳤다.
- `workflow-usecase-plan`: 화면 해상도는 묻지 않고 기본값을 쓴다. 테스트 데이터 정리는 문서 끝 정리 UC로 둔다.
- `workflow-usecase-do`: 기대한 오류 응답과 favicon 404는 console error에서 뺀다.

## [1.5.1] ~ [1.5.6] - 2026-11-22

### 수정
- 1.5.0 자동 커밋을 시험하며 찾은 문제를 고쳤다.
- `workflow-do`: 종료·중단 행에 `미커밋:` 목록을 남겨, 다음 실행이 이전 실행 변경과 사용자 변경을 구분한다.
- 모든 커맨드: 커밋이 실패하면 스테이징한 파일을 되돌리고, 직접 커밋할 명령을 완료 보고에 적는다.
- usecase 관련 무시 규칙은 루트 `.gitignore`를 고치지 않고 전용 파일(`ai-work/usecase-env/.gitignore`, `ai-work/usecases/.gitignore`)에 쓴다.
- 기본 브랜치 판정을 모든 커맨드에서 같게 했다. (`origin/HEAD`가 가리키는 브랜치, 없으면 `main` → `master` → `develop` 중 처음 있는 것. 그리고 `develop`이 있으면 `develop`도)

## [1.5.0] - 2026-11-22

### 변경
- **작업 브랜치에서는 커밋을 묻지 않고 자동으로 한다.** `workflow-plan`·`workflow-roadmap`이 커밋 방식을 묻지 않고 `자동`으로 정한다. (`확인`·`끝에 한꺼번에`는 인자나 대화로 지시할 때만)
- 기본 브랜치에서의 커밋과, 작업 브랜치가 아닌 곳의 usecase 실행은 계속 묻는다.
- 비밀값 파일, 시작 전 사용자 변경과 섞인 파일은 묻지 않고 빼고 커밋한 뒤 알린다. 커밋 훅이 실패하면 한 번 고쳐 다시 시도하고, `--no-verify`는 쓰지 않는다.

**계획서 형식**: 규칙 블록의 커밋 예외 줄이 바뀌었다. (묻지 않고 갱신)

## [1.4.1] ~ [1.4.10] - 2026-11-22

### 수정
- `workflow-roadmap` 시험(새 저장소, 기존 샘플, 상태가 어긋난 로드맵)으로 찾은 문제를 고쳤다. 업무 파일이 바뀌면 `업무 파일 반영:` 지시로 계획서에 반영하고, 선행 업무가 끝나지 않았으면 구현 전에 묻는다.
- `workflow-status`: 로드맵 README의 업무 행을 계획서로 잘못 세지 않고, 원격 추적 브랜치의 계획서도 찾는다.
- 미결 표기를 `(미결: 결정 #n)`으로 통일했다.
- `workflow-usecase-plan`·`usecase-do`: UC마다 선행 UC를 두고, 선행이 실패하면 딸린 UC를 건너뛸지 묻는다. 이름 없는 요소는 `css=` 선택자로 쓴다.

## [1.4.0] - 2026-11-22

### 추가
- `workflow-roadmap` 커맨드: 프로젝트 생성·여러 기능처럼 계획서 하나에 담기 어려운 작업을 업무로 나눈 로드맵(`ai-work/roadmaps/`)을 만들고 수정한다. 업무마다 `workflow-plan`으로 계획서를 만든다.
- `workflow-status`: 로드맵 표(업무 완료·진행·대기, 다음 업무)를 계획서 표 위에 보여 준다.
- `workflow-do`·`workflow-usecase-do`: 계획서가 완료되면 로드맵 README의 업무를 완료로 바꾼다.

## [1.3.1] ~ [1.3.9] - 2026-11-22

### 수정
- 샘플 프로젝트 시나리오 시험으로 `workflow-plan`·`workflow-plan-review`·`workflow-do`의 문제를 고쳤다.
- 계획서가 다른 브랜치에만 있으면 그 브랜치를 로컬·원격에서 찾아 전환할지 묻는다. (review·do·usecase-plan 공통)
- `workflow-do`: 중단된 `[~]` 항목은 항목마다 이어서 할지, 처음부터 다시 할지 묻는다. 진행 범위 앞에 남은 항목이 있으면 의존 여부를 확인한다.
- `plan-progress.sh --fix`: 진행 표시를 직접 고친다. 편집기가 쓰는 `[x]`·`[v]`도 완료로 센다.
- `workflow-usecase-plan`·`usecase-do`: 되돌리기 어려운 단계에 `(되돌리기 어려움)`을 표시하고, 실행 전에 한 번에 묻는다.
- 계획서 작업항목에 `(정의: DB/API/화면)`, 완료 기준에 `(확인: 테스트·명령·usecase·사용자)` 표시를 쓴다.

**계획서 형식** (1.3.5): 규칙 블록 문구만 다르면 묻지 않고 템플릿 블록으로 바꾼다.

## [1.3.0] - 2026-11-21

### 변경
- 병렬 그룹: 복잡도 경계를 명확히 했다. (계산 함수 1개·100줄 미만은 `하`. 1.3.3에서 50줄 이하로 바뀌었다) 한 그룹을 동시에 최대 3개까지 실행한다.

## [1.2.0] - 2026-11-21

### 변경
- 병렬 그룹: 파일 수 대신 복잡도(상·중·하) 기준으로 묶는다. `중` 이상만 병렬로 구현한다. 작업항목 아래에 `복잡도:` 줄이 붙는다.

## [1.1.0] - 2026-11-21

### 추가
1.0.0 번호로 여러 커밋이 올라간 뒤 1.1.0에서 처음 번호를 올렸다. 그동안의 변경을 여기에 모았다.

- `workflow-do` 커맨드: 계획서대로 구현하고 항목마다 진행 상황을 갱신한다. 마지막 `코드 정리 및 리뷰` Phase에서 `/simplify`·`/code-review`를 실행한다. 구현 전에 계획서의 미결 사항을 확정한다.
- `workflow-plan`: 구현 방법이 갈리면 설계안 2~3개를 비교해 고르게 한다. engineering plugin이 있으면 그 skill의 점검 관점을 쓴다.
- 모든 커맨드: 계획서의 작업 브랜치에서 실행되도록 브랜치를 확인한다. 물어서 받은 답과 대화 지시를 `2. 결정 사항`에 남긴다.
- 작업항목 병렬 그룹 `(병렬 A)`와 `item-implementer` agent: 서로 의존하지 않고 파일이 겹치지 않는 항목을 동시에 구현한다.
- `workflow-status` 커맨드: 계획서·usecase 진행 현황과 다음 커맨드를 보여 준다. (읽기 전용)
- `ui-design` skill: 화면 변경 정의(경로·요소·입력 검증·메시지·상태·권한별 노출·이동)를 설계·점검한다.
- `usecase-runner` agent: UC 하나를 Playwright MCP로 실행한다. UC가 2개 이상이면 `workflow-usecase-do`가 UC마다 맡긴다.
- `db-design`·`api-design` skill: DB·API 변경 정의를 설계·점검한다.
- `templates/plan-template.md`, `scripts/plan-progress.sh`: 계획서 템플릿 파일과 진행률 확인 스크립트.
- usecase 실행 환경을 `ai-work/usecase-env/`(environment.yaml, accounts.yaml)로 관리한다.
- 커밋 방식(`자동`·`확인`·`끝에 한꺼번에`)을 계획서 상단 표에 기록한다.

**계획서 형식**: 상단 표에 `커밋 방식` 행, `2. 결정 사항`·`8. 작업 이력` 표 형식이 바뀌었다. (`workflow-do`·`workflow-plan-review`가 올릴지 묻는다)

## [1.0.0] - 2026-11-21

### 추가
- 첫 버전: `workflow-plan`, `workflow-plan-review`, `workflow-usecase-plan`, `workflow-usecase-do` 커맨드.
