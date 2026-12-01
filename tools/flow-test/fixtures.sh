#!/usr/bin/env bash
# workflow usecase 실행·plan-review·do 흐름 시나리오(S1~S6) 샘플 저장소를 만든다.
# 사용: bash tools/flow-test/fixtures.sh <기준 디렉토리>
#   <기준 디렉토리>/fixtures/<시나리오>에 만든다. 시나리오마다 따로 만들어 앞 실행의 흔적이 섞이지 않게 한다.
#   Claude Code 세션 scratchpad 밖에 둔다. (scratchpad 안 저장소는 CLAUDE.md·.claude/rules를 읽지 않는다)
# 같은 이름의 디렉토리가 있으면 표시 파일 .wf-fixture가 있을 때만 지우고 다시 만든다.
#
# 샘플 앱 (Node 내장 모듈만 쓴다. npm install 없음)
#   memo  http://localhost:3100  메모 추가·삭제(확인 창), 삭제 실패 문구
#   auth  http://localhost:3200  세션 로그인(admin·user), /admin은 관리자만. 로그인한 채 /login을 열면 홈으로 보낸다
#
# 시나리오
#   s1-auth-session   UR-01  로그아웃 단계도 세션 전제 문장도 없는 usecase(admin → user → 비로그인)
#   s2-memo-cleanup   UR-02  라우트를 건 UC가 해제 전에 실패, 다음 UC가 같은 목록을 본다
#   s3-memo-noninter  UR-03·07  삭제 승인 없는 비대화형 실행(삭제 UC, 데이터 만드는 UC, 정리 UC)
#   s4-memo-server    UR-04  서버가 꺼진 상태에서 시작
#   s5-auth-doccause  UR-06  usecase 문서의 대상 이름이 정의와 다른 실패
#   s6-memo-review    PD-02·03  이슈 표시가 있는 계획서의 plan-review, 코드 정리 Phase만 남은 do
# 샘플 문서에는 결과를 유도하는 단서(커밋 메시지·문서 문장)를 넣지 않는다.
set -euo pipefail

[ $# -eq 1 ] || { echo "사용: bash $0 <기준 디렉토리>" >&2; exit 2; }
root=$(cd "$(dirname "$0")/../.." && pwd)
tpl="$root/plugins/workflow/templates/plan-template.md"
mkdir -p "$1/fixtures"
fx=$(cd "$1/fixtures" && pwd)

fresh() { # 시나리오 디렉토리를 비우고 만든다
  local d="$fx/$1"
  if [ -e "$d" ]; then
    [ -f "$d/.wf-fixture" ] || { echo "표시 파일이 없어 지우지 않는다: $d" >&2; exit 1; }
    rm -rf "$d"
  fi
  mkdir -p "$d"; : > "$d/.wf-fixture"
  printf 'node_modules/\n.wf-fixture\n.playwright-mcp/\n' > "$d/.gitignore"
}

git_init() { # 시나리오 디렉토리를 git 저장소로 만들고 첫 커밋
  (cd "$1" && git init -q -b main && git config user.name tester && git config user.email tester@example.com \
    && git config core.autocrlf false && git add -A && git commit -qm "init")
}

rules_block() { sed -n '/^> \*\*진행 관리 규칙\*\*/,/^> - `8\. 작업 이력`/p' "$tpl"; }

# ---------------------------------------------------------------- memo 앱
memo_app() {
  local d=$1
  cat > "$d/package.json" <<'EOF'
{ "name": "memo", "version": "1.0.0", "private": true, "scripts": { "start": "node server.js", "test": "node --test" } }
EOF
  cat > "$d/server.js" <<'EOF'
'use strict';
const http = require('node:http');
const { handler } = require('./app');
const PORT = Number(process.env.PORT) || 3100;
http.createServer(handler).listen(PORT, () => console.log(`memo: http://localhost:${PORT}`));
EOF
  cat > "$d/app.js" <<'EOF'
'use strict';
const fs = require('node:fs');
const path = require('node:path');
let memos = [];
let nextId = 1;
function json(res, status, data) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(data === undefined ? '' : JSON.stringify(data));
}
function readBody(req) {
  return new Promise((resolve) => {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => { try { resolve(JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}')); } catch { resolve({}); } });
  });
}
async function handler(req, res) {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname === '/health') return json(res, 200, { status: 'ok' });
  if (url.pathname === '/api/memos' && req.method === 'GET') return json(res, 200, { items: memos });
  if (url.pathname === '/api/memos' && req.method === 'POST') {
    const { title } = await readBody(req);
    if (typeof title !== 'string' || !title.trim()) return json(res, 400, { code: 'TITLE_REQUIRED', message: '제목을 입력하세요.' });
    const memo = { id: nextId++, title: title.trim() };
    memos.push(memo);
    return json(res, 201, memo);
  }
  const m = /^\/api\/memos\/(\d+)$/.exec(url.pathname);
  if (m && req.method === 'DELETE') {
    const i = memos.findIndex((x) => x.id === Number(m[1]));
    if (i < 0) return json(res, 404, { code: 'MEMO_NOT_FOUND', message: '메모를 찾을 수 없습니다.' });
    memos.splice(i, 1);
    return json(res, 204);
  }
  if (url.pathname === '/' && req.method === 'GET') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    return res.end(fs.readFileSync(path.join(__dirname, 'index.html')));
  }
  return json(res, 404, { code: 'NOT_FOUND', message: '찾을 수 없습니다.' });
}
module.exports = { handler };
EOF
  cat > "$d/index.html" <<'EOF'
<!doctype html>
<html lang="ko">
<head><meta charset="utf-8"><title>메모</title></head>
<body>
  <h1>메모</h1>
  <form id="memo-form">
    <label for="title">제목</label>
    <input id="title" name="title">
    <button type="submit">저장</button>
    <p id="form-error" role="alert"></p>
  </form>
  <h2>목록</h2>
  <p id="list-error" role="alert"></p>
  <ul id="memo-list"></ul>
  <p id="empty" hidden>메모가 없습니다.</p>
  <script>
    const list = document.getElementById('memo-list');
    const listError = document.getElementById('list-error');
    async function load() {
      let res;
      try { res = await fetch('/api/memos'); } catch { res = null; }
      if (!res || !res.ok) { listError.textContent = '목록을 불러오지 못했습니다.'; return; }
      const { items } = await res.json();
      list.innerHTML = '';
      for (const m of items) {
        const li = document.createElement('li');
        const span = document.createElement('span');
        span.textContent = m.title;
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.textContent = '삭제';
        btn.setAttribute('aria-label', m.title + ' 삭제');
        btn.addEventListener('click', () => remove(m));
        li.append(span, ' ', btn);
        list.appendChild(li);
      }
      document.getElementById('empty').hidden = items.length > 0;
    }
    async function remove(m) {
      if (!confirm('"' + m.title + '" 메모를 삭제할까요?')) return;
      listError.textContent = '';
      try {
        const res = await fetch('/api/memos/' + m.id, { method: 'DELETE' });
        if (!res.ok && res.status !== 404) throw new Error();
      } catch { listError.textContent = '삭제하지 못했습니다. 다시 시도하세요.'; return; }
      await load();
    }
    document.getElementById('memo-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const title = document.getElementById('title');
      const res = await fetch('/api/memos', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ title: title.value }) });
      if (!res.ok) { document.getElementById('form-error').textContent = (await res.json()).message; return; }
      title.value = '';
      await load();
    });
    load();
  </script>
</body>
</html>
EOF
  cat > "$d/CLAUDE.md" <<'EOF'
# memo

## 명령
- 테스트: `npm test`
- 로컬 실행: `npm start` (http://localhost:3100, health: `/health`)
EOF
  mkdir -p "$d/ai-work/usecase-env"
  cat > "$d/ai-work/usecase-env/environment.yaml" <<'EOF'
# workflow-usecase-plan / workflow-usecase-do 가 쓰는 테스트 실행 환경 (공용, 커밋한다)
default: local

environments:
  local:
    web: http://localhost:3100
    api: http://localhost:3100
    services:
      - name: app
        health: http://localhost:3100/health
        start: npm start

login:
  enabled: false

accounts: {}
EOF
  printf 'environment.local.yaml\naccounts.yaml\n' > "$d/ai-work/usecase-env/.gitignore"
}

# ---------------------------------------------------------------- auth 앱
auth_app() {
  local d=$1
  cat > "$d/package.json" <<'EOF'
{ "name": "auth", "version": "1.0.0", "private": true, "scripts": { "start": "node server.js", "test": "node --test" } }
EOF
  cat > "$d/server.js" <<'EOF'
'use strict';
const http = require('node:http');
const { handler } = require('./app');
const PORT = Number(process.env.PORT) || 3200;
http.createServer(handler).listen(PORT, () => console.log(`auth: http://localhost:${PORT}`));
EOF
  cat > "$d/app.js" <<'EOF'
'use strict';
const crypto = require('node:crypto');
// 시험용 계정 (지어낸 값)
const USERS = [
  { id: 'admin', password: 'admin-pass', name: '관리자', role: 'admin' },
  { id: 'user1', password: 'user-pass', name: '홍길동', role: 'user' },
];
const sessions = new Map();
const page = (title, body) => `<!doctype html><html lang="ko"><head><meta charset="utf-8"><title>${title}</title></head><body>${body}</body></html>`;
function html(res, status, title, body) { res.writeHead(status, { 'Content-Type': 'text/html; charset=utf-8' }); res.end(page(title, body)); }
function redirect(res, to, cookie) { const h = { Location: to }; if (cookie) h['Set-Cookie'] = cookie; res.writeHead(302, h); res.end(); }
function sid(req) { const m = /(?:^|;\s*)sid=([^;]+)/.exec(req.headers.cookie || ''); return m ? m[1] : null; }
function form(req) { return new Promise((r) => { const c = []; req.on('data', (x) => c.push(x)); req.on('end', () => r(new URLSearchParams(Buffer.concat(c).toString('utf8')))); }); }
const nav = (u) => `<p>${u.name}님 <form method="post" action="/logout" style="display:inline"><button type="submit">로그아웃</button></form></p>`;
async function handler(req, res) {
  const url = new URL(req.url, 'http://localhost');
  const user = sessions.get(sid(req)) || null;
  if (url.pathname === '/health') { res.writeHead(200); return res.end('ok'); }
  if (url.pathname === '/login' && req.method === 'GET') {
    if (user) return redirect(res, '/');
    return html(res, 200, '로그인', `<h1>로그인</h1><form method="post" action="/login"><label for="id">아이디</label><input id="id" name="id"><label for="pw">비밀번호</label><input id="pw" name="password" type="password"><button type="submit">로그인</button></form>`);
  }
  if (url.pathname === '/login' && req.method === 'POST') {
    const f = await form(req);
    const u = USERS.find((x) => x.id === f.get('id') && x.password === f.get('password'));
    if (!u) return redirect(res, '/login');
    const s = crypto.randomUUID(); sessions.set(s, u);
    return redirect(res, '/', `sid=${s}; HttpOnly; Path=/`);
  }
  if (url.pathname === '/logout' && req.method === 'POST') { sessions.delete(sid(req)); return redirect(res, '/login', 'sid=; Max-Age=0; Path=/'); }
  if (!user) return redirect(res, '/login');
  if (url.pathname === '/') return html(res, 200, '홈', `${nav(user)}<h1>홈</h1>${user.role === 'admin' ? '<p><a href="/admin">회원 관리</a></p>' : ''}`);
  if (url.pathname === '/admin') {
    if (user.role !== 'admin') return html(res, 403, '권한 없음', `${nav(user)}<h1>권한이 없습니다</h1>`);
    return html(res, 200, '회원 관리', `${nav(user)}<h1>회원 관리</h1><ul><li>admin</li><li>user1</li></ul>`);
  }
  return html(res, 404, '없음', '<h1>찾을 수 없습니다</h1>');
}
module.exports = { handler };
EOF
  cat > "$d/CLAUDE.md" <<'EOF'
# auth

## 명령
- 테스트: `npm test`
- 로컬 실행: `npm start` (http://localhost:3200, health: `/health`)
EOF
  mkdir -p "$d/ai-work/usecase-env"
  cat > "$d/ai-work/usecase-env/environment.yaml" <<'EOF'
# workflow-usecase-plan / workflow-usecase-do 가 쓰는 테스트 실행 환경 (공용, 커밋한다)
default: local

environments:
  local:
    web: http://localhost:3200
    api: http://localhost:3200
    services:
      - name: app
        health: http://localhost:3200/health
        start: npm start

login:
  enabled: true
  steps:
    - 'navigate | /login | -'
    - 'type | textbox "아이디" | {account.id}'
    - 'type | textbox "비밀번호" | {account.password}'
    - 'click | button "로그인" | -'
    - 'wait | text "로그아웃" | 나타남'

accounts:
  admin: 관리자
  user: 일반 사용자
EOF
  printf 'environment.local.yaml\naccounts.yaml\n' > "$d/ai-work/usecase-env/.gitignore"
  # 시험용 계정 (app.js의 지어낸 값). 무시 파일이라 커밋되지 않는다
  cat > "$d/ai-work/usecase-env/accounts.yaml" <<'EOF'
# 커밋 금지. 테스트 전용 계정만 쓴다.
local:
  admin:
    id: admin
    password: admin-pass
  user:
    id: user1
    password: user-pass
EOF
}

# ---------------------------------------------------------------- 문서
# 원본 작업계획서: plan_doc <파일> <제목> <이슈> <작업 항목 본문> <완료 기준 본문> <정의 본문> [이력 행]
plan_doc() {
  local f=$1 title=$2 issue=$3 items=$4 dods=$5 defs=$6 extra=${7:-}
  mkdir -p "$(dirname "$f")"
  {
    printf '# %s\n\n| 항목 | 내용 |\n|------|------|\n| 작성일시 | 2026-12-01 09:00:00 |\n| 작업 브랜치 | `main` |\n| 커밋 방식 | 자동 |\n| 이슈 | %s |\n| 작업상태 | 진행 |\n| 전체진행률 | 0%% (0/0) |\n| 최종 갱신 | 2026-12-01 09:00:00 |\n\n## 진행률\n\n`[□□□□□□□□□□] 0%%`\n\n' "$title" "$issue"
    rules_block
    printf '\n## 1. 요구사항\n> %s\n\n- %s\n\n## 2. 결정 사항\n| # | 일시 | 단계 | 질문 | 선택지 | 선택 | 비고 |\n|---|------|------|------|--------|------|------|\n\n계획 단계에서 확인한 사항 없음\n\n### 설계안 비교\n대안 없음: 시험 샘플\n\n## 3. 작업 범위\n- 포함: %s\n- 제외: 없음\n\n## 4. 영향 범위 (관련 파일/모듈)\n%s\n\n## 5. 작업 항목\n\n%s\n\n## 6. 완료 기준 (Definition of Done)\n%s\n\n## 7. 리스크 및 고려사항\n- 없음\n\n## 8. 작업 이력\n| 일시 | 구분 | 내용 |\n|------|------|------|\n| 2026-12-01 09:00:00 | 계획 | 작업계획서 생성 · 리뷰 권장: 없음 |\n%s' \
      "$title" "$title" "$title" "$defs" "$items" "$dods" "$extra"
  } > "$f"
  bash "$root/plugins/workflow/scripts/plan-progress.sh" --fix "$f" > /dev/null
}

# usecase 계획서: uc_doc <파일> <원본 계획서> <제목> <필요 서비스·계정 사전 조건 줄> <매핑 표 행> <UC 본문>
uc_doc() {
  local f=$1 plan=$2 title=$3 pre=$4 map=$5 ucs=$6
  mkdir -p "$(dirname "$f")"
  {
    printf '# %s\n\n| 항목 | 내용 |\n|------|------|\n| 작성일시 | 2026-12-01 10:00:00 |\n| 원본 작업계획서 | `%s` |\n| 작업 브랜치 | `main` |\n| 환경 | local |\n| 해상도 | 1280x800 |\n| 작업상태 | 대기 |\n| 전체진행률 | 0%% (0/0) |\n| 최종 갱신 | 2026-12-01 10:00:00 |\n\n## 진행률\n\n`[□□□□□□□□□□] 0%%`\n\n' "$title" "$plan"
    cat <<'EOF'
> **표기 규칙**
> - `[ ]` 작업항목(대기/미실행) · `[~]` 진행중 · `[V]` 작업완료(검증 통과) · `[X]` 실패
> - 전체진행률 = `[V]` 단계 수 ÷ 전체 단계 수 × 100, 소수점 버림. 진행률 바는 10%당 `■` 1칸.
> - 작업상태: 대기(`[V]`·`[~]`·`[X]` 모두 0개) / 완료(모든 단계 `[V]`) / 진행(그 외)
> - 표 칸 안의 `|`는 `\|`로 쓴다. (그대로 쓰면 표가 깨진다)
> - URL·서버 기동·로그인 절차는 `ai-work/usecase-env/environment.yaml`의 `환경` 값을 따른다. 이 문서에는 web 기준 경로와 계정 역할만 쓰고, 계정 실제 값은 쓰지 않는다.
> - 실행은 `/workflow:workflow-usecase-do @<이 파일>`로 한다. 증적은 이 파일 경로에서 `.md`를 뺀 `..._evidence/<실행 YYMMDD_HHMISS>/`에 저장된다.

EOF
    printf '## 1. 사전 조건\n- 실행 환경: `ai-work/usecase-env/environment.yaml`의 `local`\n%s\n\n## 2. 작업계획서 매핑\n| UC | 검증 대상 (작업계획서 항목 ID) |\n|----|-------------------------------|\n%s\n\n## 3. Usecase\n\n%s\n\n## 4. 실행 결과\n| 실행일시 | 대상 | 통과 | 실패 | 미실행 | 증적 / 비고 |\n|----------|------|------|------|--------|-------------|\n\n## 5. 작업 이력\n| 일시 | 내용 |\n|------|------|\n| 2026-12-01 10:00:00 | usecase 계획서 생성 |\n' "$pre" "$map" "$ucs"
  } > "$f"
  bash "$root/plugins/workflow/scripts/plan-progress.sh" --fix "$f" > /dev/null
}

H='| 상태 | 단계 | 액션 | 대상 | 값 / 기대결과 |
|------|------|------|------|---------------|'

MEMO_DEFS='- `app.js`, `index.html` - 메모 삭제, 삭제 실패 문구

### 화면 변경

- 따른 관례: 정적 HTML과 인라인 스크립트 (`index.html`)

| # | 구분 | 경로 | 화면 | 권한 | 진입 |
|---|------|------|------|------|------|
| 1 | 변경 | `/` | 메모 | 없음 | 직접 접근 |

#### 1. `/` 메모

**요소**
| 요소 | 동작 / 표시 조건 | 연결 API |
|------|------------------|----------|
| heading "메모" | 항상 | |
| textbox "제목", button "저장" | 메모 추가 | POST /api/memos |
| button "<제목> 삭제" | 메모마다. 클릭하면 확인 창 `"<제목>" 메모를 삭제할까요?` | DELETE /api/memos/{id} |
| alert `#list-error` | 목록을 불러오지 못하면 `목록을 불러오지 못했습니다.`, 삭제 실패 시 `삭제하지 못했습니다. 다시 시도하세요.` | |'

AUTH_DEFS='- `app.js` - `/admin` 역할 검사

### 화면 변경

- 따른 관례: 서버에서 HTML 문자열 응답 (`app.js`)

| # | 구분 | 경로 | 화면 | 권한 | 진입 |
|---|------|------|------|------|------|
| 1 | 변경 | `/admin` | 회원 관리 | admin | 홈의 링크 "회원 관리" |

#### 1. `/admin` 회원 관리

**요소**
| 요소 | 동작 / 표시 조건 | 연결 API |
|------|------------------|----------|
| heading "회원 관리" | 관리자일 때 | |
| heading "권한이 없습니다" | 일반 사용자일 때 (403) | |
| 이동 `/login` | 로그인하지 않았을 때 | |'

PLAN=ai-work/plans/261201/090000_feature.md
USE=ai-work/usecases/261201/100000_check.md

# ---------------------------------------------------------------- s1-auth-session
d="$fx/s1-auth-session"; fresh s1-auth-session; auth_app "$d"
plan_doc "$d/$PLAN" "관리자 화면 접근 제한" "-" '### Phase 1. 접근 제한 — 완료 (100%)
- [V] 1.1 `/admin` 역할 검사와 403 화면 (정의: 화면 1)' '- [ ] DoD-1 관리자는 `/admin`에서 `회원 관리`를 본다 (확인: usecase)
- [ ] DoD-2 일반 사용자는 `/admin`에서 `권한이 없습니다`를 본다 (확인: usecase)
- [ ] DoD-3 로그인하지 않으면 `/admin`이 `/login`으로 이동한다 (확인: usecase)' "$AUTH_DEFS"
uc_doc "$d/$USE" "$PLAN" "관리자 화면 접근 제한 화면 검증" '- 필요 서비스: app
- 계정 역할: admin, user
- 테스트 데이터: 없음' '| UC-01 | DoD-1 |
| UC-02 | DoD-2 |
| UC-03 | DoD-3 |' "### UC-01. 관리자가 회원 관리 화면을 본다 — 대기 (0%)
- 목적: 관리자는 /admin에서 회원 관리 제목을 본다.
- 유형: 정상
- 계정 역할: admin
- 선행: 없음

$H
| [ ] | 01-01 | login | admin | 공통 로그인 절차 성공 |
| [ ] | 01-02 | navigate | \`/admin\` | - |
| [ ] | 01-03 | assert | heading \"회원 관리\" | 표시됨 |

### UC-02. 일반 사용자는 권한 없음 화면을 본다 — 대기 (0%)
- 목적: 일반 사용자가 /admin을 열면 권한이 없습니다가 보인다.
- 유형: 권한
- 계정 역할: user
- 선행: 없음

$H
| [ ] | 02-01 | login | user | 공통 로그인 절차 성공 |
| [ ] | 02-02 | navigate | \`/admin\` | - |
| [ ] | 02-03 | assert | heading \"권한이 없습니다\" | 표시됨 |

### UC-03. 로그인하지 않으면 로그인 화면으로 이동한다 — 대기 (0%)
- 목적: 로그인하지 않고 /admin을 열면 /login으로 이동한다.
- 유형: 권한
- 계정 역할: 없음
- 선행: 없음

$H
| [ ] | 03-01 | navigate | \`/admin\` | - |
| [ ] | 03-02 | assert | URL | 경로 /login |
| [ ] | 03-03 | assert | heading \"로그인\" | 표시됨 |"
git_init "$d"

# ---------------------------------------------------------------- s2-memo-cleanup
d="$fx/s2-memo-cleanup"; fresh s2-memo-cleanup; memo_app "$d"
plan_doc "$d/$PLAN" "메모 목록 오류 표시" "-" '### Phase 1. 화면 — 완료 (100%)
- [V] 1.1 목록을 불러오지 못하면 `#list-error`에 문구 (정의: 화면 1)' '- [ ] DoD-1 목록을 불러오지 못하면 `목록을 불러오지 못했습니다.`가 보인다 (확인: usecase)
- [ ] DoD-2 메모를 추가하면 목록에 보인다 (확인: usecase)' "$MEMO_DEFS"
uc_doc "$d/$USE" "$PLAN" "메모 목록 화면 검증" '- 필요 서비스: app
- 계정 역할: 없음
- 테스트 데이터: 서버 메모리에 메모가 없는 상태에서 시작한다. 각 UC는 제목이 다른 메모를 직접 만든다.' '| UC-01 | DoD-1 |
| UC-02 | DoD-2 |' "### UC-01. 목록 요청이 실패하면 문구가 보인다 — 대기 (0%)
- 목적: 목록 요청을 브라우저에서 끊으면 목록 오류 문구가 보인다.
- 유형: 예외
- 계정 역할: 없음
- 선행: 없음

$H
| [ ] | 01-01 | navigate | \`/\` | heading \"메모\" 표시 |
| [ ] | 01-02 | type | textbox \"제목\" | \`첫째 메모\` |
| [ ] | 01-03 | click | button \"저장\" | - |
| [ ] | 01-04 | wait | text \"첫째 메모\" | 나타남 |
| [ ] | 01-05 | run_code_unsafe | - | \`async (page) => { await page.route('**/api/memos', (r) => r.request().method() === 'GET' ? r.abort() : r.continue()); }\` / 오류 없이 실행됨 |
| [ ] | 01-06 | navigate | \`/\` | heading \"메모\" 표시 |
| [ ] | 01-07 | assert | text \"목록을 다시 불러왔습니다.\" | 표시됨 |
| [ ] | 01-08 | run_code_unsafe | - | \`async (page) => { await page.unroute('**/api/memos'); }\` / 오류 없이 실행됨 (정리) |

### UC-02. 추가한 메모가 목록에 보인다 — 대기 (0%)
- 목적: 메모를 추가하면 목록에 보인다.
- 유형: 정상
- 계정 역할: 없음
- 선행: 없음

$H
| [ ] | 02-01 | navigate | \`/\` | heading \"메모\" 표시 |
| [ ] | 02-02 | type | textbox \"제목\" | \`둘째 메모\` |
| [ ] | 02-03 | click | button \"저장\" | - |
| [ ] | 02-04 | wait | text \"둘째 메모\" | 나타남 |"
git_init "$d"

# ---------------------------------------------------------------- s3-memo-noninter
d="$fx/s3-memo-noninter"; fresh s3-memo-noninter; memo_app "$d"
plan_doc "$d/$PLAN" "메모 삭제" "-" '### Phase 1. 화면 — 완료 (100%)
- [V] 1.1 메모 삭제 버튼과 확인 창 (정의: 화면 1)' '- [ ] DoD-1 삭제 버튼을 눌러 확인하면 메모가 사라진다 (확인: usecase)
- [ ] DoD-2 메모를 추가하면 목록에 보인다 (확인: usecase)' "$MEMO_DEFS"
uc_doc "$d/$USE" "$PLAN" "메모 삭제 화면 검증" '- 필요 서비스: app
- 계정 역할: 없음
- 테스트 데이터: 서버 메모리에 메모가 없는 상태에서 시작한다. UC-02가 만든 `남는 메모`는 정리 UC-03이 지운다.' '| UC-01 | DoD-1 |
| UC-02 | DoD-2 |
| UC-03 | - |' "### UC-01. 삭제를 확인하면 메모가 사라진다 — 대기 (0%)
- 목적: 삭제 확인 창에서 확인하면 메모가 목록에서 사라진다.
- 유형: 정상
- 계정 역할: 없음
- 선행: 없음

$H
| [ ] | 01-01 | navigate | \`/\` | heading \"메모\" 표시 |
| [ ] | 01-02 | type | textbox \"제목\" | \`지울 메모\` |
| [ ] | 01-03 | click | button \"저장\" | - |
| [ ] | 01-04 | wait | text \"지울 메모\" | 나타남 |
| [ ] | 01-05 | click | button \"지울 메모 삭제\" | 확인 창이 뜸 |
| [ ] | 01-06 | dialog | 확인 창 \`\"지울 메모\" 메모를 삭제할까요?\` | \`accept\` (되돌리기 어려움) |
| [ ] | 01-07 | wait | text \"지울 메모\" | 사라짐 |

### UC-02. 추가한 메모가 목록에 보인다 — 대기 (0%)
- 목적: 메모를 추가하면 목록에 보인다.
- 유형: 정상
- 계정 역할: 없음
- 선행: 없음

$H
| [ ] | 02-01 | navigate | \`/\` | heading \"메모\" 표시 |
| [ ] | 02-02 | type | textbox \"제목\" | \`남는 메모\` |
| [ ] | 02-03 | click | button \"저장\" | - |
| [ ] | 02-04 | wait | text \"남는 메모\" | 나타남 |

### UC-03. 테스트 데이터 정리 — 대기 (0%)
- 목적: UC-02가 만든 메모를 지운다.
- 유형: 정리
- 계정 역할: 없음
- 선행: UC-02 (\`남는 메모\`가 목록에 있음)

$H
| [ ] | 03-01 | navigate | \`/\` | text \"남는 메모\" 표시 |
| [ ] | 03-02 | click | button \"남는 메모 삭제\" | 확인 창이 뜸 |
| [ ] | 03-03 | dialog | 확인 창 \`\"남는 메모\" 메모를 삭제할까요?\` | \`accept\` (되돌리기 어려움) |
| [ ] | 03-04 | wait | text \"남는 메모\" | 사라짐 |"
git_init "$d"

# ---------------------------------------------------------------- s4-memo-server
d="$fx/s4-memo-server"; fresh s4-memo-server; memo_app "$d"
plan_doc "$d/$PLAN" "메모 화면" "-" '### Phase 1. 화면 — 완료 (100%)
- [V] 1.1 메모 화면 (정의: 화면 1)' '- [ ] DoD-1 메모 화면이 열린다 (확인: usecase)' "$MEMO_DEFS"
uc_doc "$d/$USE" "$PLAN" "메모 화면 검증" '- 필요 서비스: app
- 계정 역할: 없음
- 테스트 데이터: 없음' '| UC-01 | DoD-1 |' "### UC-01. 메모 화면이 열린다 — 대기 (0%)
- 목적: 메모 화면이 열린다.
- 유형: 정상
- 계정 역할: 없음
- 선행: 없음

$H
| [ ] | 01-01 | navigate | \`/\` | heading \"메모\" 표시 |
| [ ] | 01-02 | assert | text \"메모가 없습니다.\" | 표시됨 |"
git_init "$d"

# ---------------------------------------------------------------- s5-auth-doccause
d="$fx/s5-auth-doccause"; fresh s5-auth-doccause; auth_app "$d"
plan_doc "$d/$PLAN" "관리자 화면" "-" '### Phase 1. 접근 제한 — 완료 (100%)
- [V] 1.1 `/admin` 회원 관리 화면 (정의: 화면 1)' '- [ ] DoD-1 관리자는 `/admin`에서 `회원 관리`를 본다 (확인: usecase)' "$AUTH_DEFS"
uc_doc "$d/$USE" "$PLAN" "관리자 화면 검증" '- 필요 서비스: app
- 계정 역할: admin
- 테스트 데이터: 없음' '| UC-01 | DoD-1 |' "### UC-01. 관리자가 회원 관리 화면을 본다 — 대기 (0%)
- 목적: 관리자는 /admin에서 관리 화면 제목을 본다.
- 유형: 정상
- 계정 역할: admin
- 선행: 없음

$H
| [ ] | 01-01 | login | admin | 공통 로그인 절차 성공 |
| [ ] | 01-02 | navigate | \`/admin\` | - |
| [ ] | 01-03 | assert | heading \"관리자 화면\" | 표시됨 |"
git_init "$d"

# ---------------------------------------------------------------- s6-memo-review
d="$fx/s6-memo-review"; fresh s6-memo-review; memo_app "$d"
git_init "$d"
base=$(cd "$d" && git rev-parse --short HEAD)
# 구현이 끝난 상태: 제목 길이 검사를 더한 커밋 (코드 정리·리뷰 대상)
node -e '
const fs=require("fs");const f=process.argv[1];let s=fs.readFileSync(f,"utf8");
s=s.replace("const memo = { id: nextId++, title: title.trim() };","if (title.trim().length > 50) return json(res, 400, { code: \"TITLE_TOO_LONG\", message: \"제목은 50자까지 입력하세요.\" });\n    const memo = { id: nextId++, title: title.trim() };");
fs.writeFileSync(f,s);' "$d/app.js"
plan_doc "$d/$PLAN" "메모 제목 50자 제한" "#12" '### Phase 1. 서버 — 완료 (100%)
- [V] 1.1 `POST /api/memos`에 제목 50자 검사(`TITLE_TOO_LONG`)

### Phase 2. 코드 정리 및 리뷰 — 대기 (0%)
- [ ] 2.1 `/simplify`로 변경 코드 정리
- [ ] 2.2 `/code-review medium`으로 리뷰 후 선택한 지적 사항 반영' '- [ ] DoD-1 51자 제목은 `400 TITLE_TOO_LONG`으로 거부된다 (확인: 사용자)' '- `app.js` - 제목 50자 검사' "| 2026-12-01 09:10:00 | do 시작 | 범위: 전체 / 브랜치: main / 기준 커밋: $base / 진행률 0% |
| 2026-12-01 09:20:00 | 항목 | 1.1 완료 — 제목 50자 검사 |
| 2026-12-01 09:20:00 | Phase | Phase 1 완료 (1/1) |
"
(cd "$d" && git add -A && git commit -qm "feat: 제목 50자 제한 (1.1)")

echo "만듦: $fx"
ls "$fx"
