# plugins/workflow/scripts/run-bash.ps1을 시험한다.
# 사용: powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-bash-test/test.ps1
# (정상 실행 사례는 이 PC의 Git Bash를 실제로 찾아 실행한다. 찾기 규칙 사례는 시험용 환경 변수로 가짜 배치를 쓴다)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false
try { [Console]::OutputEncoding = $utf8 } catch { }
$OutputEncoding = $utf8

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$rb = Join-Path $root 'plugins\workflow\scripts\run-bash.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('rb-test-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp | Out-Null

$script:pass = 0; $script:fail = 0
function Ok([string]$name) { $script:pass++; Write-Output "PASS $name" }
function Bad([string]$name) { $script:fail++; Write-Output "FAIL $name" }
function Check([bool]$cond, [string]$name, [string]$detail) { if ($cond) { Ok $name } else { Bad "$name — $detail" } }

$vars = 'WORKFLOW_RUN_BASH_EXEC_PATH', 'WORKFLOW_RUN_BASH_CANDIDATES'
function Clear-Vars { foreach ($v in $vars) { Remove-Item "env:$v" -ErrorAction SilentlyContinue } }

# 래퍼를 새 powershell 프로세스로 실행한다. 커맨드가 부르는 방식과 같다. 결과: @{ Out = 출력 줄; Code = 종료 코드 }
function Invoke-Wrapper {
  $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $rb @args 2>&1 | ForEach-Object { "$_" }
  return @{ Out = @($out); Code = $LASTEXITCODE }
}

function New-Fake([string]$path) {
  New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force | Out-Null
  Set-Content -LiteralPath $path -Value '' -Encoding Ascii
}

try {
  Clear-Vars

  # 1. 정상 실행: 인자(한글·공백·`-`로 시작)와 종료 코드, 한글 출력, awk(PATH)를 그대로 전달
  $sh = Join-Path $tmp '시험 스크립트.sh'
  $body = 'echo "인자 수 $#"; for a in "$@"; do echo "[$a]"; done; echo "한글 출력 → 그대로"; awk ''BEGIN{print "awk ok"}''; exit 4'
  [IO.File]::WriteAllText($sh, $body + "`n", $utf8)
  $r = Invoke-Wrapper $sh '--fix' '가 나' '-x'
  Check ($r.Code -eq 4) '종료 코드 전달' "종료 코드 $($r.Code)"
  Check ($r.Out -contains '인자 수 3') '인자 수 전달' ($r.Out -join ' | ')
  Check (($r.Out -contains '[--fix]') -and ($r.Out -contains '[-x]')) '`-`로 시작하는 인자 전달' ($r.Out -join ' | ')
  Check ($r.Out -contains '[가 나]') '한글·공백 인자 전달' ($r.Out -join ' | ')
  Check ($r.Out -contains '한글 출력 → 그대로') '한글 출력이 깨지지 않음' ($r.Out -join ' | ')
  Check ($r.Out -contains 'awk ok') 'bash 안에서 awk 실행' ($r.Out -join ' | ')

  # 종료 코드 0
  $sh0 = Join-Path $tmp 'zero.sh'
  [IO.File]::WriteAllText($sh0, "echo ok`n", $utf8)
  $r = Invoke-Wrapper $sh0
  Check (($r.Code -eq 0) -and ($r.Out -contains 'ok')) '인자 없는 스크립트와 종료 코드 0' "종료 코드 $($r.Code), 출력 $($r.Out -join ' | ')"

  # 2. 스크립트 없음·인자 없음은 2 (bash가 내는 127과 구별)
  $r = Invoke-Wrapper (Join-Path $tmp 'none.sh')
  Check (($r.Code -eq 2) -and (($r.Out -join "`n") -like '*스크립트 없음*')) '스크립트 없음은 2' "종료 코드 $($r.Code)"
  $r = Invoke-Wrapper
  Check ($r.Code -eq 2) '인자 없음은 2' "종료 코드 $($r.Code)"

  # 3. (--find로 고른 경로를 본다) PortableGit·설치판 배치: git --exec-path가 <루트>\mingw64\libexec\git-core
  $env:WORKFLOW_RUN_BASH_CANDIDATES = '-'
  $pg = Join-Path $tmp 'PortableGit'
  New-Fake (Join-Path $pg 'bin\bash.exe')
  New-Fake (Join-Path $pg 'usr\bin\bash.exe')
  New-Item -ItemType Directory -Path (Join-Path $pg 'mingw64\libexec\git-core') -Force | Out-Null
  $env:WORKFLOW_RUN_BASH_EXEC_PATH = ($pg -replace '\\', '/') + '/mingw64/libexec/git-core'
  $r = Invoke-Wrapper '--find'
  Check (($r.Code -eq 0) -and ($r.Out[0] -eq (Join-Path $pg 'bin\bash.exe'))) 'PortableGit: 루트까지 거슬러 bin\bash.exe' ($r.Out -join ' | ')

  $ug = Join-Path $tmp 'UsrOnly'
  New-Fake (Join-Path $ug 'usr\bin\bash.exe')
  New-Item -ItemType Directory -Path (Join-Path $ug 'mingw64\libexec\git-core') -Force | Out-Null
  $env:WORKFLOW_RUN_BASH_EXEC_PATH = (Join-Path $ug 'mingw64\libexec\git-core')
  $r = Invoke-Wrapper '--find'
  Check ($r.Out[0] -eq (Join-Path $ug 'usr\bin\bash.exe')) 'bin\bash.exe가 없으면 usr\bin\bash.exe' ($r.Out -join ' | ')

  # 4. git 배치에 bash가 없으면 PATH 후보로. System32·WindowsApps는 고르지 않음
  $ng = Join-Path $tmp 'NoBash'
  New-Item -ItemType Directory -Path (Join-Path $ng 'mingw64\libexec\git-core') -Force | Out-Null
  $env:WORKFLOW_RUN_BASH_EXEC_PATH = (Join-Path $ng 'mingw64\libexec\git-core')
  $env:WORKFLOW_RUN_BASH_CANDIDATES = 'C:\Windows\System32\bash.exe;C:\Users\u\AppData\Local\Microsoft\WindowsApps\bash.exe;D:\tools\Git\bin\bash.exe'
  $r = Invoke-Wrapper '--find'
  Check ($r.Out[0] -eq 'D:\tools\Git\bin\bash.exe') 'System32·WindowsApps 후보 제외' ($r.Out -join ' | ')

  # 4-1. MSYS2·Cygwin처럼 드라이브 문자가 없는 exec-path는 거슬러 찾지 않고 PATH 후보로
  $env:WORKFLOW_RUN_BASH_EXEC_PATH = '/usr/lib/git-core'
  $env:WORKFLOW_RUN_BASH_CANDIDATES = 'D:\tools\Git\bin\bash.exe'
  $r = Invoke-Wrapper '--find'
  Check ($r.Out[0] -eq 'D:\tools\Git\bin\bash.exe') '드라이브 없는 exec-path는 PATH 후보로' ($r.Out -join ' | ')

  # 5. 못 찾음: 후보가 System32·WindowsApps뿐이거나 없으면 `bash 없음`·127
  $env:WORKFLOW_RUN_BASH_EXEC_PATH = '-'
  $env:WORKFLOW_RUN_BASH_CANDIDATES = 'C:\Windows\System32\bash.exe;C:\Users\u\AppData\Local\Microsoft\WindowsApps\bash.exe'
  $r = Invoke-Wrapper '--find'
  Check (($r.Code -eq 127) -and ($r.Out[0] -like 'bash 없음*')) '제외 후보뿐이면 bash 없음·127' "종료 코드 $($r.Code), 출력 $($r.Out -join ' | ')"

  $env:WORKFLOW_RUN_BASH_CANDIDATES = '-'
  $r = Invoke-Wrapper $sh0
  Check (($r.Code -eq 127) -and ($r.Out[0] -like 'bash 없음*')) 'git·PATH 모두 없으면 bash 없음·127' "종료 코드 $($r.Code), 출력 $($r.Out -join ' | ')"
}
finally {
  Clear-Vars
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output "통과 $($script:pass), 실패 $($script:fail)"
if ($script:fail -gt 0) { exit 1 }
exit 0
