# Bash 도구가 없는 Windows 세션에서 플러그인의 bash 스크립트(plan-progress.sh, codex-review의 run.sh 등)를 실행한다.
# 사용: powershell -NoProfile -ExecutionPolicy Bypass -File "<플러그인>\scripts\run-bash.ps1" <스크립트> [인자...]
#       powershell -NoProfile -ExecutionPolicy Bypass -File "<플러그인>\scripts\run-bash.ps1" --find
#       (--find: 실행하지 않고 고른 bash 경로만 출력하고 0, 못 찾으면 127. workflow-plan-review가 Codex를 묻기 전에 쓴다)
# 부르는 쪽 PowerShell은 먼저 `[Console]::OutputEncoding = [Text.Encoding]::UTF8`을 둔다. (이 스크립트는 UTF-8로 내보내지만,
# 바깥 PowerShell이 콘솔 코드 페이지(cp949)로 읽으면 한글이 깨진다)
#
# Git Bash를 다음 순서로 찾는다.
#   1. `git --exec-path`(예: <Git 루트>\mingw64\libexec\git-core)에서 위로 거슬러 올라가며 `bin\bash.exe` → `usr\bin\bash.exe`
#      (설치판과 PortableGit 모두 같은 배치다. 바로 위 두 단계(mingw64)에는 bash가 없다)
#   2. `Get-Command bash -All` 중 System32(WSL 실행기)·WindowsApps(스토어 별칭)가 아닌 것
# 찾으면 스크립트를 실행하고 그 종료 코드를 그대로 돌려준다.
# 찾지 못하면 `bash 없음`을 출력하고 127로 끝낸다. (부르는 쪽은 127이면 `bash 없음` 대체 동작을 한다)
# 스크립트 파일이 없거나 인자가 없으면 2로 끝낸다. (bash 자신도 없는 스크립트에 127을 내므로 미리 가린다)
#
# 시험용 환경 변수 (tools/run-bash-test/test.ps1이 쓴다. 평소에는 두지 않는다)
#   WORKFLOW_RUN_BASH_EXEC_PATH   `git --exec-path` 출력 대신 쓸 경로. `-`면 git이 없는 것으로 본다
#   WORKFLOW_RUN_BASH_CANDIDATES  `Get-Command bash -All` 대신 쓸 후보 경로(`;`로 구분). `-`면 후보 없음

# bash의 UTF-8 출력(한글)을 PowerShell 5.1이 콘솔 코드 페이지(cp949)로 읽어 깨뜨리지 않게 한다.
$utf8 = New-Object System.Text.UTF8Encoding $false
try { [Console]::OutputEncoding = $utf8 } catch { }
$OutputEncoding = $utf8

function Test-ExcludedBash([string]$path) {
  # WSL 실행기(System32\bash.exe)와 스토어 별칭(WindowsApps\bash.exe)은 Git Bash가 아니다.
  return ($path -match '\\System32\\' -or $path -match '\\WindowsApps\\')
}

function Find-BashFromGit {
  $exec = $env:WORKFLOW_RUN_BASH_EXEC_PATH
  if (-not $exec) {
    try { $exec = (& git --exec-path 2>$null | Select-Object -First 1) } catch { $exec = $null }
  }
  if (-not $exec -or $exec -eq '-') { return $null }
  $dir = $exec.Trim() -replace '/', '\'
  # MSYS2·Cygwin git의 `/usr/lib/git-core`처럼 드라이브 문자가 없는 경로는 Git for Windows 배치가 아니다.
  # (거슬러 올라가면 현재 드라이브의 루트에서 관계없는 bash를 고를 수 있다) PATH 후보로 넘긴다.
  if ($dir -notmatch '^[A-Za-z]:\\') { return $null }
  # libexec\git-core → libexec → mingw64 → Git 루트. 여유를 두어 다섯 단계까지 본다.
  for ($i = 0; $i -lt 5 -and $dir; $i++) {
    foreach ($rel in @('bin\bash.exe', 'usr\bin\bash.exe')) {
      $cand = Join-Path $dir $rel
      if (Test-Path -LiteralPath $cand -PathType Leaf) { return $cand }
    }
    $dir = Split-Path -Parent $dir
  }
  return $null
}

function Find-BashFromPath {
  $list = $env:WORKFLOW_RUN_BASH_CANDIDATES
  if ($list) {
    if ($list -eq '-') { return $null }
    $cands = $list -split ';' | Where-Object { $_ }
  } else {
    $cands = @(Get-Command bash -All -CommandType Application -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
  }
  foreach ($c in $cands) {
    if (-not (Test-ExcludedBash $c)) { return $c }
  }
  return $null
}

if ($args.Count -lt 1) {
  Write-Output '사용: run-bash.ps1 <스크립트> [인자...]'
  exit 2
}

$bash = Find-BashFromGit
if (-not $bash) { $bash = Find-BashFromPath }
if (-not $bash) {
  Write-Output 'bash 없음 — Git Bash를 찾지 못했다 (git --exec-path, Get-Command bash에서 System32·WindowsApps 제외)'
  exit 127
}

if ([string]$args[0] -eq '--find') {
  Write-Output $bash
  exit 0
}

$target = [string]$args[0]
if (-not (Test-Path -LiteralPath $target -PathType Leaf)) {
  Write-Output "스크립트 없음: $target"
  exit 2
}
$rest = @()
if ($args.Count -gt 1) { $rest = $args[1..($args.Count - 1)] }

# usr\bin\bash.exe를 직접 부르면 PATH에 /usr/bin이 없어 awk·sed를 찾지 못한다. (bin\bash.exe는 스스로 넣는다)
if ($bash -match '\\usr\\bin\\bash\.exe$') {
  $env:PATH = (Split-Path -Parent $bash) + ';' + $env:PATH
}

& $bash ($target -replace '\\', '/') @rest
exit $LASTEXITCODE
