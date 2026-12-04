#!/usr/bin/env bash
# init부터 시작하는 흐름(init → plan → do) 시험용 샘플 저장소를 만든다.
# 사용: bash tools/flow-test/init-fixture.sh <기준 디렉토리>
#   <기준 디렉토리>/fixtures/s7-todo-init에 만든다. CLAUDE.md·.claude/가 없는 Node 할 일 앱이고,
#   conventional 커밋 13개(main)와 요구사항 문서(ai-work/requirements/todo-due-date.md)가 있다.
#   Claude Code 세션 scratchpad 밖에 둔다. (scratchpad 안 저장소는 CLAUDE.md·.claude/rules를 읽지 않는다)
#   같은 이름의 디렉토리가 있으면 표시 파일 .wf-fixture가 있을 때만 지우고 다시 만든다.
# 실행은 tools/flow-test/init-run.sh로 한다. (Bash 도구를 뺀 claude -p)
# 샘플 문서에는 결과를 유도하는 단서(커밋 메시지·문서 문장)를 넣지 않는다.
set -euo pipefail

[ $# -eq 1 ] || { echo "사용: bash $0 <기준 디렉토리>" >&2; exit 2; }
mkdir -p "$1/fixtures"
d="$(cd "$1/fixtures" && pwd)/s7-todo-init"
if [ -e "$d" ]; then
  [ -f "$d/.wf-fixture" ] || { echo "표시 파일이 없어 지우지 않는다: $d" >&2; exit 1; }
  rm -rf "$d"
fi
mkdir -p "$d"
cd "$d"
: > .wf-fixture
git init -q -b main
git config user.name tester
git config user.email tester@example.com
git config core.autocrlf false

c() { git add -A && git commit -qm "$1"; }
bk=$(mktemp); trap 'rm -f "$bk"' EXIT  # 커밋을 나눌 때 쓰는 app.js 사본 (저장소 밖)

# 1
printf 'node_modules/\n.wf-fixture\n.playwright-mcp/\n' > .gitignore
printf '{\n  "name": "todo",\n  "version": "0.1.0",\n  "private": true,\n  "scripts": {\n    "start": "node server.js",\n    "test": "node --test"\n  }\n}\n' > package.json
printf '# todo\n\n할 일 목록을 관리하는 작은 웹 앱이다. Node 내장 모듈만 쓴다.\n' > README.md
c "chore: 프로젝트 초기화"

# 2
cat > app.js <<'EOF'
'use strict';

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(body));
}

function handler(req, res) {
  if (req.method === 'GET' && req.url === '/health') return send(res, 200, { ok: true });
  send(res, 404, { error: 'NOT_FOUND' });
}

module.exports = { handler, send };
EOF
cat > server.js <<'EOF'
'use strict';
const http = require('node:http');
const { handler } = require('./app');
const PORT = Number(process.env.PORT) || 3300;
http.createServer(handler).listen(PORT, () => console.log(`todo: http://localhost:${PORT}`));
EOF
c "feat(server): HTTP 서버 뼈대"

# 3·4
cat > app.js <<'EOF'
'use strict';

const todos = [];
let nextId = 1;

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(body));
}

function readJson(req) {
  return new Promise((resolve) => {
    let raw = '';
    req.on('data', (ch) => { raw += ch; });
    req.on('end', () => { try { resolve(JSON.parse(raw || '{}')); } catch { resolve(null); } });
  });
}

async function handler(req, res) {
  if (req.method === 'GET' && req.url === '/health') return send(res, 200, { ok: true });
  if (req.method === 'GET' && req.url === '/api/todos') return send(res, 200, todos);
  if (req.method === 'POST' && req.url === '/api/todos') {
    const body = await readJson(req);
    const todo = { id: nextId++, title: String(body && body.title), done: false };
    todos.push(todo);
    return send(res, 201, todo);
  }
  send(res, 404, { error: 'NOT_FOUND' });
}

module.exports = { handler, send };
EOF
cp app.js "$bk"
sed -i "/^  if (req.method === 'POST' && req.url === '\/api\/todos') {$/,/^  }$/d" app.js
c "feat(todo): 할 일 목록 조회 API"
cp "$bk" app.js
c "feat(todo): 할 일 추가 API"

# 5
mkdir -p test
cat > test/app.test.js <<'EOF'
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { handler } = require('../app');

function start() {
  return new Promise((resolve) => {
    const srv = http.createServer(handler).listen(0, () => resolve(srv));
  });
}

async function call(srv, method, path, body) {
  const { port } = srv.address();
  const res = await fetch(`http://localhost:${port}${path}`, {
    method,
    headers: { 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null };
}

test('할 일을 추가하면 목록에 보인다', async () => {
  const srv = await start();
  try {
    const added = await call(srv, 'POST', '/api/todos', { title: '장보기' });
    assert.strictEqual(added.status, 201);
    const list = await call(srv, 'GET', '/api/todos');
    assert.ok(list.body.some((t) => t.title === '장보기'));
  } finally { srv.close(); }
});
EOF
c "test(todo): 조회·추가 테스트"

# 6·7
cat > app.js <<'EOF'
'use strict';

const todos = [];
let nextId = 1;

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(body === undefined ? '' : JSON.stringify(body));
}

function readJson(req) {
  return new Promise((resolve) => {
    let raw = '';
    req.on('data', (ch) => { raw += ch; });
    req.on('end', () => { try { resolve(JSON.parse(raw || '{}')); } catch { resolve(null); } });
  });
}

async function handler(req, res) {
  if (req.method === 'GET' && req.url === '/health') return send(res, 200, { ok: true });
  if (req.method === 'GET' && req.url === '/api/todos') return send(res, 200, todos);
  if (req.method === 'POST' && req.url === '/api/todos') {
    const body = await readJson(req);
    const todo = { id: nextId++, title: String(body && body.title), done: false };
    todos.push(todo);
    return send(res, 201, todo);
  }
  const m = req.url.match(/^\/api\/todos\/(\d+)(\/done)?$/);
  if (m) {
    const i = todos.findIndex((t) => t.id === Number(m[1]));
    if (i < 0) return send(res, 404, { error: 'NOT_FOUND' });
    if (req.method === 'PATCH' && m[2]) { todos[i].done = true; return send(res, 200, todos[i]); }
    if (req.method === 'DELETE' && !m[2]) { todos.splice(i, 1); return send(res, 204); }
  }
  send(res, 404, { error: 'NOT_FOUND' });
}

module.exports = { handler, send };
EOF
cp app.js "$bk"
sed -i "/req.method === 'DELETE'/d" app.js
c "feat(todo): 완료 표시 API"
cp "$bk" app.js
c "feat(todo): 삭제 API"

# 8
cat >> test/app.test.js <<'EOF'

test('완료 표시와 삭제', async () => {
  const srv = await start();
  try {
    const added = await call(srv, 'POST', '/api/todos', { title: '청소' });
    const done = await call(srv, 'PATCH', `/api/todos/${added.body.id}/done`);
    assert.strictEqual(done.body.done, true);
    const del = await call(srv, 'DELETE', `/api/todos/${added.body.id}`);
    assert.strictEqual(del.status, 204);
    const again = await call(srv, 'DELETE', `/api/todos/${added.body.id}`);
    assert.strictEqual(again.status, 404);
  } finally { srv.close(); }
});
EOF
c "test(todo): 완료·삭제 테스트"

# 9·10
mkdir -p public
cat > public/index.html <<'EOF'
<!doctype html>
<html lang="ko">
<head><meta charset="utf-8"><title>할 일</title></head>
<body>
  <h1>할 일</h1>
  <ul id="list"></ul>
  <script>
    async function load() {
      const res = await fetch('/api/todos');
      const todos = await res.json();
      document.getElementById('list').innerHTML = todos
        .map((t) => `<li>${t.done ? '✔ ' : ''}${t.title}</li>`).join('');
    }
    load();
  </script>
</body>
</html>
EOF
cat > app.js.tmp <<'EOF'
const fs = require('node:fs');
const path = require('node:path');
EOF
{ echo "'use strict';"; cat app.js.tmp; tail -n +2 app.js; } > app.js.new && mv app.js.new app.js && rm app.js.tmp
sed -i "s|^  if (req.method === 'GET' && req.url === '/health')|  if (req.method === 'GET' \&\& req.url === '/') {\n    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });\n    return res.end(fs.readFileSync(path.join(__dirname, 'public', 'index.html')));\n  }\n  if (req.method === 'GET' \&\& req.url === '/health')|" app.js
c "feat(ui): 목록 화면"
sed -i 's|  <ul id="list"></ul>|  <form id="add"><input name="title" aria-label="제목"><button>추가</button></form>\n  <ul id="list"></ul>|' public/index.html
sed -i "s|    load();|    document.getElementById('add').addEventListener('submit', async (e) => {\n      e.preventDefault();\n      const title = e.target.title.value;\n      await fetch('/api/todos', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ title }) });\n      e.target.reset();\n      load();\n    });\n    load();|" public/index.html
c "feat(ui): 추가 폼"

# 11
sed -i "s|    const todo = { id: nextId++, title: String(body \&\& body.title), done: false };|    const title = body \&\& typeof body.title === 'string' ? body.title.trim() : '';\n    if (!title) return send(res, 400, { error: 'TITLE_REQUIRED' });\n    const todo = { id: nextId++, title, done: false };|" app.js
cat >> test/app.test.js <<'EOF'

test('빈 제목은 400', async () => {
  const srv = await start();
  try {
    const r = await call(srv, 'POST', '/api/todos', { title: '  ' });
    assert.strictEqual(r.status, 400);
    assert.strictEqual(r.body.error, 'TITLE_REQUIRED');
  } finally { srv.close(); }
});
EOF
c "fix(todo): 빈 제목 거절"

# 12
cat > store.js <<'EOF'
'use strict';

const todos = [];
let nextId = 1;

function list() { return todos; }
function add(title) { const t = { id: nextId++, title, done: false }; todos.push(t); return t; }
function find(id) { return todos.find((t) => t.id === id); }
function remove(id) {
  const i = todos.findIndex((t) => t.id === id);
  if (i < 0) return false;
  todos.splice(i, 1);
  return true;
}

module.exports = { list, add, find, remove };
EOF
sed -i "/^const todos = \[\];$/,/^$/d" app.js
sed -i "s|^const path = require('node:path');|const path = require('node:path');\nconst store = require('./store');|" app.js
sed -i "s|return send(res, 200, todos);|return send(res, 200, store.list());|; s|    const todo = { id: nextId++, title, done: false };|    const todo = store.add(title);|; /^    todos.push(todo);$/d" app.js
sed -i "s|    const i = todos.findIndex((t) => t.id === Number(m\[1\]));|    const todo = store.find(Number(m[1]));|; s|    if (i < 0) return send(res, 404, { error: 'NOT_FOUND' });|    if (!todo) return send(res, 404, { error: 'NOT_FOUND' });|; s|todos\[i\].done = true; return send(res, 200, todos\[i\]);|todo.done = true; return send(res, 200, todo);|; s|todos.splice(i, 1); return send(res, 204);|store.remove(todo.id); return send(res, 204);|" app.js
c "refactor(todo): 저장소 분리"

# 13
mkdir -p ai-work/requirements
cat > ai-work/requirements/todo-due-date.md <<'EOF'
# 할 일 마감일

- 할 일을 추가할 때 마감일(YYYY-MM-DD)을 넣을 수 있다. 넣지 않아도 된다.
- 마감일 형식이 틀리면 추가하지 않고 400 `DUE_DATE_INVALID`로 응답한다.
- 목록 API 응답의 각 항목에 `dueDate`(없으면 `null`)가 있다.
- 목록 화면에 마감일을 보여 주고, 마감일이 오늘보다 앞선 미완료 항목에는 `지남`을 붙인다.
EOF
c "docs: 마감일 요구사항"

n=$(git rev-list --count HEAD)
[ "$n" = 13 ] || { echo "커밋 수가 13이 아니다: $n" >&2; exit 1; }
node --test > /dev/null 2>&1 || { echo "샘플 테스트 실패" >&2; node --test; exit 1; }
echo "만듦: $d (커밋 ${n}개, 테스트 통과)"
