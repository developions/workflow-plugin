# Claude Code hook 입력(JSON, stdin)을 읽어 Windows 11 토스트 알림을 띄운다. notify.sh가 Windows(Git Bash)에서만 부른다.
# 사용: powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File notify.ps1 <question|permission|error|done>  < hook 입력
#
# 아무것도 하지 않고 0으로 끝내는 경우: 모르는 이벤트, 비거나 깨진 입력, Windows 11이 아님(빌드 22000 미만),
# `done`에서 stop_hook_active가 true, 대화형 CLI가 아님(CLAUDE_CODE_ENTRYPOINT가 있고 cli가 아님. `claude -p`는 sdk-cli,
# VS Code 확장·데스크톱 앱은 자체 알림이 있다).
# 어떤 오류가 나도 0으로 끝낸다. (알림 때문에 Claude 작업을 막지 않는다)
#
# 시험용 환경 변수 (tools/notify-test/test.ps1이 쓴다. 평소에는 두지 않는다)
#   WORKFLOW_NOTIFY_DRYRUN=1   토스트 대신 `제목<TAB>본문` 한 줄을 UTF-8로 출력한다
#   WORKFLOW_NOTIFY_BUILD      Windows 빌드 번호 대신 쓸 값

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false

$maxLen = 100
$kinds = @{ question = '질문'; permission = '승인 대기'; error = '오류로 멈춤'; done = '완료' }
$defaults = @{ question = 'Claude가 질문했습니다'; permission = '승인을 기다립니다'; error = 'API 오류로 응답이 멈췄습니다'; done = '응답을 마쳤습니다' }

function Get-Prop($obj, [string]$name) {
  if ($null -eq $obj -or -not ($obj -is [System.Management.Automation.PSCustomObject])) { return $null }
  $p = $obj.PSObject.Properties[$name]
  if ($null -eq $p) { return $null }
  return $p.Value
}

function Get-Text($value) {
  if ($value -is [string]) { return $value }
  return ''
}

# 줄바꿈·연속 공백을 한 칸으로 바꾸고, 최대 길이를 넘으면 (최대 - 1)자 + `…`. 서로게이트 쌍은 가르지 않는다.
function Format-Body([string]$s) {
  $s = ($s -replace '\s+', ' ').Trim()
  if ($s.Length -le $maxLen) { return $s }
  $n = $maxLen - 1
  if ([char]::IsHighSurrogate($s[$n - 1])) { $n-- }
  return $s.Substring(0, $n) + '…'
}

function Get-FolderName($json) {
  foreach ($p in @((Get-Text (Get-Prop $json 'cwd')), [string]$env:CLAUDE_PROJECT_DIR)) {
    $t = $p.Trim().TrimEnd('\', '/')
    if ($t) {
      $leaf = ($t -split '[\\/]')[-1]
      if ($leaf) { return $leaf }
    }
  }
  return 'Claude Code'
}

function Get-Body([string]$ev, $json) {
  $text = ''
  switch ($ev) {
    'question' {
      # 함수 반환은 배열을 풀므로(질문이 하나면 객체 하나) @()로 다시 감싼다.
      $qs = @(Get-Prop (Get-Prop $json 'tool_input') 'questions')
      if ($qs.Count -gt 0) { $text = Get-Text (Get-Prop $qs[0] 'question') }
    }
    'permission' { $text = Get-Text (Get-Prop $json 'message') }
    'done' {
      $msg = Get-Text (Get-Prop $json 'last_assistant_message')
      # 마크다운 기호가 토스트에 그대로 보이지 않게, 코드 펜스 줄은 건너뛰고 줄 앞의 제목·목록·인용 기호와 강조·코드 기호를 지운다.
      foreach ($line in ($msg -split "`r?`n")) {
        if ($line -match '^\s*(```|~~~)') { continue }
        $line = ($line -replace '^\s*(#{1,6}(\s+|$)|[-*+]\s+|>\s*|\d+[.)]\s+)+', '') -replace '\*\*|__|`', ''
        if ($line.Trim()) { $text = $line; break }
      }
    }
    'error' {
      # StopFailure 입력의 오류 종류(error)가 있으면 요지로 붙인다. 없으면 고정 문구만 쓴다.
      $err = (Get-Text (Get-Prop $json 'error')).Trim()
      if ($err) { $text = $defaults.error + ': ' + $err }
    }
  }
  $text = Format-Body $text
  if (-not $text) { $text = $defaults[$ev] }
  return $text
}

function Show-Toast([string]$title, [string]$body) {
  [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
  [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
  # activationType="background": 클릭해도 Windows PowerShell 새 창을 띄우지 않고 알림만 닫는다.
  $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
  $xml.LoadXml('<toast activationType="background"><visual><binding template="ToastGeneric"><text></text><text></text></binding></visual></toast>')
  # 문자열로 XML을 조립하지 않고 텍스트 노드로 넣는다. (`<`·`&`·`"`가 그대로 보인다)
  $nodes = $xml.GetElementsByTagName('text')
  [void]$nodes.Item(0).AppendChild($xml.CreateTextNode($title))
  [void]$nodes.Item(1).AppendChild($xml.CreateTextNode($body))
  $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
  # Windows PowerShell의 AppUserModelID. 보낸 곳이 `Windows PowerShell`로 보인다.
  $aumid = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
  [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($aumid).Show($toast)
}

function Invoke-Notify {
  $ev = ''
  if ($args.Count -gt 0) { $ev = [string]$args[0] }
  # hook 입력은 먼저 다 읽는다. (일찍 끝내도 Claude Code가 입력을 쓰다 EPIPE를 만나지 않게)
  $reader = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), $utf8
  $raw = $reader.ReadToEnd()
  if (-not $kinds.ContainsKey($ev)) { return }

  $build = 0
  $b = $env:WORKFLOW_NOTIFY_BUILD
  if (-not $b) { $b = [Environment]::OSVersion.Version.Build }
  if (-not [int]::TryParse([string]$b, [ref]$build) -or $build -lt 22000) { return }

  $ep = [string]$env:CLAUDE_CODE_ENTRYPOINT
  if ($ep -and $ep -ne 'cli') { return }

  if (-not $raw.Trim()) { return }
  $json = $raw | ConvertFrom-Json
  if (-not ($json -is [System.Management.Automation.PSCustomObject])) { return }

  if ($ev -eq 'done' -and (Get-Prop $json 'stop_hook_active') -eq $true) { return }

  $title = (Get-FolderName $json) + ' · ' + $kinds[$ev]
  $body = Get-Body $ev $json

  if ($env:WORKFLOW_NOTIFY_DRYRUN -eq '1') {
    $bytes = $utf8.GetBytes($title + "`t" + $body + "`n")
    $out = [Console]::OpenStandardOutput()
    $out.Write($bytes, 0, $bytes.Length)
    $out.Flush()
    return
  }
  Show-Toast $title $body
}

try { Invoke-Notify @args } catch { }
exit 0
