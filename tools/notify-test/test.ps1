# plugins/workflow/hooks/notify.ps1(알림 내용 만들기)과 hooks.json을 시험한다. 토스트는 띄우지 않는다. (WORKFLOW_NOTIFY_DRYRUN=1)
# 사용: powershell -NoProfile -ExecutionPolicy Bypass -File tools/notify-test/test.ps1
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false
try { [Console]::OutputEncoding = $utf8 } catch { }
$OutputEncoding = $utf8

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$np = Join-Path $root 'plugins\workflow\hooks\notify.ps1'

$script:pass = 0; $script:fail = 0
function Ok([string]$name) { $script:pass++; Write-Output "PASS $name" }
function Bad([string]$name) { $script:fail++; Write-Output "FAIL $name" }
function Check([bool]$cond, [string]$name, [string]$detail) { if ($cond) { Ok $name } else { Bad "$name — $detail" } }

# notify.ps1을 새 powershell 프로세스로 실행한다. stdin·stdout은 UTF-8 바이트로 주고받는다.
# $envs: 더하거나(값) 지울(빈 문자열) 환경 변수. 결과: @{ Out = 출력; Code = 종료 코드 }
function Invoke-Notify([string]$ev, [string]$inputText, [hashtable]$envs = @{}) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = 'powershell.exe'
  $a = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$np`""
  if ($ev) { $a += " $ev" }
  $psi.Arguments = $a
  $psi.UseShellExecute = $false
  $psi.RedirectStandardInput = $true
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.StandardOutputEncoding = $utf8
  $psi.StandardErrorEncoding = $utf8
  $base = @{ WORKFLOW_NOTIFY_DRYRUN = '1'; WORKFLOW_NOTIFY_BUILD = '22631'; CLAUDE_CODE_ENTRYPOINT = ''; CLAUDE_PROJECT_DIR = '' }
  foreach ($k in $envs.Keys) { $base[$k] = $envs[$k] }
  foreach ($k in $base.Keys) {
    if ($psi.EnvironmentVariables.ContainsKey($k)) { $psi.EnvironmentVariables.Remove($k) }
    if ($base[$k] -ne '') { $psi.EnvironmentVariables[$k] = $base[$k] }
  }
  $p = [System.Diagnostics.Process]::Start($psi)
  # stdout·stderr를 함께 비동기로 읽는다. (한쪽 파이프가 차서 서로 기다리며 멈추지 않게)
  $outTask = $p.StandardOutput.ReadToEndAsync()
  $errTask = $p.StandardError.ReadToEndAsync()
  $bytes = $utf8.GetBytes($inputText)
  $p.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
  $p.StandardInput.Close()
  $p.WaitForExit()
  return @{ Out = $outTask.Result; Err = $errTask.Result; Code = $p.ExitCode }
}

function J($obj) { return ($obj | ConvertTo-Json -Depth 6 -Compress) }

# 출력 한 줄이 기대와 같은지 본다.
function Expect([string]$name, [string]$ev, [string]$inputText, [string]$title, [string]$body, [hashtable]$envs = @{}) {
  $r = Invoke-Notify $ev $inputText $envs
  $want = "$title`t$body`n"
  Check (($r.Code -eq 0) -and ($r.Out -ceq $want)) $name "종료 코드 $($r.Code), 출력 [$($r.Out)], 기대 [$want] $($r.Err)"
}

# 출력 없이 0으로 끝나는지 본다.
function Silent([string]$name, [string]$ev, [string]$inputText, [hashtable]$envs = @{}) {
  $r = Invoke-Notify $ev $inputText $envs
  Check (($r.Code -eq 0) -and ($r.Out -eq '')) $name "종료 코드 $($r.Code), 출력 [$($r.Out)] $($r.Err)"
}

$cwd = 'C:\work\내 프로젝트'
$folder = '내 프로젝트'

# 1. 네 이벤트 정상 입력
Expect '질문: 첫 질문 문장' 'question' (J @{ cwd = $cwd; tool_name = 'AskUserQuestion'; tool_input = @{ questions = @(@{ question = '어느 방식으로 할까요?' }, @{ question = '둘째' }) } }) "$folder · 질문" '어느 방식으로 할까요?'
Expect '질문이 하나일 때' 'question' (J @{ cwd = $cwd; tool_input = @{ questions = @(@{ question = '하나뿐인 질문' }) } }) "$folder · 질문" '하나뿐인 질문'
Expect '승인 대기: message' 'permission' (J @{ cwd = $cwd; message = 'Claude needs your permission to use Bash' }) "$folder · 승인 대기" 'Claude needs your permission to use Bash'
Expect '완료: 첫 번째 빈 줄 아닌 줄' 'done' (J @{ cwd = $cwd; stop_hook_active = $false; last_assistant_message = "`n  `n작업을 마쳤습니다.`n둘째 줄" }) "$folder · 완료" '작업을 마쳤습니다.'
Expect '완료: 마크다운 제목·강조 기호 제거' 'done' (J @{ cwd = $cwd; last_assistant_message = "## **요약** ``a``" }) "$folder · 완료" '요약 a'
Expect '완료: 코드 펜스 줄 건너뜀' 'done' (J @{ cwd = $cwd; last_assistant_message = "``````bash`nnpm test`n``````" }) "$folder · 완료" 'npm test'
Expect '완료: 목록·인용 기호 제거' 'done' (J @{ cwd = $cwd; last_assistant_message = "> - 1. 끝났습니다" }) "$folder · 완료" '끝났습니다'
Expect '완료: 기호만 있는 줄은 건너뜀' 'done' (J @{ cwd = $cwd; last_assistant_message = "#`n**`n둘째" }) "$folder · 완료" '둘째'
Expect '오류: 고정 문구' 'error' (J @{ cwd = $cwd }) "$folder · 오류로 멈춤" 'API 오류로 응답이 멈췄습니다'
Expect '오류: error 필드가 있으면 요지' 'error' (J @{ cwd = $cwd; error = 'rate_limit' }) "$folder · 오류로 멈춤" 'API 오류로 응답이 멈췄습니다: rate_limit'

# 2. 특수문자·줄바꿈
Expect '한글·특수문자·줄바꿈이 한 줄로' 'permission' (J @{ cwd = $cwd; message = "a < b && `"c`"`r`n다음   줄`t탭" }) "$folder · 승인 대기" 'a < b && "c" 다음 줄 탭'

# 3. 길이 자르기
$s100 = '가' * 100
Expect '본문 100자는 그대로' 'permission' (J @{ cwd = $cwd; message = $s100 }) "$folder · 승인 대기" $s100
Expect '본문 101자는 99자 + …' 'permission' (J @{ cwd = $cwd; message = ('가' * 101) }) "$folder · 승인 대기" (('가' * 99) + '…')
$emoji = [char]::ConvertFromUtf32(0x1F600)
$e = ('가' * 98) + $emoji + '나나'
Expect '100자 경계의 서로게이트 쌍을 가르지 않음' 'permission' (J @{ cwd = $cwd; message = $e }) "$folder · 승인 대기" (('가' * 98) + '…')

# 4. 빈 값은 기본 문구
Expect '질문 필드 없음' 'question' (J @{ cwd = $cwd; tool_input = @{ } }) "$folder · 질문" 'Claude가 질문했습니다'
Expect '질문 목록이 비어 있음' 'question' (J @{ cwd = $cwd; tool_input = @{ questions = @() } }) "$folder · 질문" 'Claude가 질문했습니다'
Expect '승인 message 없음' 'permission' (J @{ cwd = $cwd }) "$folder · 승인 대기" '승인을 기다립니다'
Expect '완료 메시지 공백뿐' 'done' (J @{ cwd = $cwd; last_assistant_message = "  `n " }) "$folder · 완료" '응답을 마쳤습니다'
Expect '완료 메시지가 문자열이 아님' 'done' (J @{ cwd = $cwd; last_assistant_message = 3 }) "$folder · 완료" '응답을 마쳤습니다'

# 5. 폴더 이름
Expect 'cwd 끝의 \ 무시' 'permission' (J @{ cwd = 'C:\a\b\'; message = 'm' }) 'b · 승인 대기' 'm'
Expect 'cwd 없으면 CLAUDE_PROJECT_DIR' 'permission' (J @{ message = 'm' }) 'proj · 승인 대기' 'm' @{ CLAUDE_PROJECT_DIR = 'D:\x\proj' }
Expect '둘 다 없으면 Claude Code' 'permission' (J @{ message = 'm' }) 'Claude Code · 승인 대기' 'm'

# 6. 아무것도 하지 않는 경우
Silent '깨진 JSON' 'done' '{"cwd": '
Silent '빈 입력' 'done' ''
Silent 'JSON이 객체가 아님' 'done' '"text"'
Silent '모르는 이벤트' 'foo' (J @{ cwd = $cwd })
Silent '이벤트 인자 없음' '' (J @{ cwd = $cwd })
Silent 'stop_hook_active가 true' 'done' (J @{ cwd = $cwd; stop_hook_active = $true; last_assistant_message = 'x' })
Silent 'Windows 11 아님 (빌드 19045)' 'done' (J @{ cwd = $cwd; last_assistant_message = 'x' }) @{ WORKFLOW_NOTIFY_BUILD = '19045' }
Expect 'Windows 11 (빌드 22000)' 'done' (J @{ cwd = $cwd; last_assistant_message = 'x' }) "$folder · 완료" 'x' @{ WORKFLOW_NOTIFY_BUILD = '22000' }
Silent '비대화형 (CLAUDE_CODE_ENTRYPOINT=sdk-cli)' 'done' (J @{ cwd = $cwd; last_assistant_message = 'x' }) @{ CLAUDE_CODE_ENTRYPOINT = 'sdk-cli' }
Silent 'VS Code 확장 (CLAUDE_CODE_ENTRYPOINT=claude-vscode)' 'done' (J @{ cwd = $cwd; last_assistant_message = 'x' }) @{ CLAUDE_CODE_ENTRYPOINT = 'claude-vscode' }
Expect '대화형 (CLAUDE_CODE_ENTRYPOINT=cli)' 'done' (J @{ cwd = $cwd; last_assistant_message = 'x' }) "$folder · 완료" 'x' @{ CLAUDE_CODE_ENTRYPOINT = 'cli' }

# 7. hooks.json: 네 이벤트를 matcher·이벤트 이름과 함께 async로 건다
$hj = Join-Path $root 'plugins\workflow\hooks\hooks.json'
$h = $null
try { $h = [IO.File]::ReadAllText($hj, $utf8) | ConvertFrom-Json } catch { }
Check ($null -ne $h) 'hooks.json이 JSON으로 읽힘' $hj
if ($null -ne $h) {
  Check ($null -ne $h.hooks) 'hooks.json 최상위 hooks' '없음'
  $want = @(
    @{ Hook = 'PreToolUse'; Matcher = 'AskUserQuestion'; Ev = 'question' },
    @{ Hook = 'Notification'; Matcher = 'permission_prompt'; Ev = 'permission' },
    @{ Hook = 'StopFailure'; Matcher = $null; Ev = 'error' },
    @{ Hook = 'Stop'; Matcher = $null; Ev = 'done' }
  )
  foreach ($w in $want) {
    $groups = @($h.hooks.($w.Hook))
    $okGroup = ($groups.Count -eq 1) -and ($groups[0].matcher -eq $w.Matcher)
    $cmds = @($groups | ForEach-Object { $_.hooks })
    $okCmd = ($cmds.Count -eq 1) -and ($cmds[0].type -eq 'command') -and ($cmds[0].async -eq $true) -and
      ($cmds[0].command -ceq ('bash "${CLAUDE_PLUGIN_ROOT}/hooks/notify.sh" ' + $w.Ev))
    Check ($okGroup -and $okCmd) "hooks.json $($w.Hook) → $($w.Ev)" ($groups | ConvertTo-Json -Depth 5 -Compress)
  }
  $names = @($h.hooks.PSObject.Properties | ForEach-Object { $_.Name })
  Check ($names.Count -eq 4) 'hooks.json은 네 이벤트만' ($names -join ', ')
}

Write-Output "통과 $($script:pass), 실패 $($script:fail)"
if ($script:fail -gt 0) { exit 1 }
exit 0
