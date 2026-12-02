// claude 세션 기록(~/.claude/projects/<프로젝트>/<session>.jsonl)의 타임스탬프로 한 실행의 시간을 나눈다.
// 사용: node tools/flow-test/timing.js <세션 .jsonl> [시작 줄 번호] [--json]
//   시작 줄 번호: cont로 이은 세션에서 이번 실행분만 보려면 앞 실행이 끝난 줄 수를 준다. (init-run.sh가 .lines에 적는다)
// 나누는 기준
//   모델: 앞 사건(사용자 말·도구 결과) 시각부터 assistant 메시지 마지막 블록 시각까지. 사고·출력 생성 시간
//   도구: tool_use 블록 시각부터 같은 id의 tool_result 시각까지. 병렬 호출은 겹친 구간을 한 번만 센다(벽시계)
//   분류: 도구 이름과 셸 명령으로 묶는다 (테스트·git·진행 스크립트·Playwright·하위 agent·skill 등)
'use strict';
const fs = require('fs');
const path = require('path');

const file = process.argv[2];
const startLine = Number(process.argv[3] || 0) || 0;
const asJson = process.argv.includes('--json');
const all = fs.readFileSync(file, 'utf8').split(/\n/).filter(Boolean);
const rows = [];
all.forEach((l, i) => {
  if (i < startLine) return;
  try { rows.push(JSON.parse(l)); } catch { /* 깨진 줄은 건너뜀 */ }
});

const ts = (r) => Date.parse(r.timestamp);
const sub = /[\\/]subagents[\\/]/.test(file); // 하위 agent 기록은 모든 줄이 sidechain이다
const ev = rows.filter((r) => r.timestamp && (r.type === 'user' || r.type === 'assistant') && (sub || !r.isSidechain));

function category(name, input) {
  if (name === 'Bash' || name === 'PowerShell') {
    const c = String(input.command || '');
    if (/plan-mark\.sh/.test(c)) return 'script:plan-mark';
    if (/plan-progress\.sh/.test(c)) return 'script:plan-progress';
    if (/npm (run )?test|node --test/.test(c)) return 'shell:test';
    if (/\bgit\b[^|;]*\bcommit\b/.test(c)) return 'shell:git-commit';
    if (/\bgit\b/.test(c)) return 'shell:git';
    if (/Get-Date|\bdate\b/.test(c)) return 'shell:date';
    if (/codex/.test(c)) return 'shell:codex';
    if (/npm start|node server|Start-Process|Invoke-WebRequest|curl/.test(c)) return 'shell:server';
    return 'shell:other';
  }
  if (name.startsWith('mcp__plugin_playwright')) return 'playwright';
  if (name === 'Agent' || name === 'Task') return 'agent:' + String(input.subagent_type || input.description || '').slice(0, 40);
  if (name === 'Skill') return 'skill:' + String(input.skill || '');
  if (name === 'Edit' || name === 'Write') return /ai-work[\\/]/.test(String(input.file_path || '')) ? 'edit:ai-work' : 'edit:code';
  return name;
}
function label(name, input) {
  if (name === 'Bash' || name === 'PowerShell') return String(input.command || '').replace(/\s+/g, ' ').slice(0, 90);
  if (name === 'Read' || name === 'Edit' || name === 'Write') return String(input.file_path || '').replace(/.*[\\/](?=[^\\/]+[\\/][^\\/]+$)/, '…/');
  if (name === 'Agent' || name === 'Task') return String(input.description || '');
  if (name === 'Skill') return String(input.skill || '') + ' ' + String(input.args || '').slice(0, 40);
  if (name === 'Grep' || name === 'Glob') return String(input.pattern || '');
  return name.replace(/^mcp__plugin_playwright_playwright__/, '');
}

// 도구 호출과 결과 맞추기
const calls = new Map();
for (const r of ev) {
  const content = r.message && Array.isArray(r.message.content) ? r.message.content : [];
  for (const c of content) {
    if (r.type === 'assistant' && c.type === 'tool_use') {
      calls.set(c.id, { id: c.id, name: c.name, input: c.input || {}, start: ts(r), end: null, cat: category(c.name, c.input || {}), label: label(c.name, c.input || {}) });
    }
    if (r.type === 'user' && c.type === 'tool_result' && calls.has(c.tool_use_id)) {
      const k = calls.get(c.tool_use_id);
      if (k.end === null) k.end = ts(r);
      k.error = !!c.is_error;
    }
  }
}

// 모델 구간: assistant 메시지(message.id)별 첫·마지막 블록, 그 앞 사건 시각
const msgs = [];
let prevT = ev.length ? ts(ev[0]) : 0;
let cur = null;
for (const r of ev) {
  if (r.type === 'assistant') {
    const id = r.message && r.message.id;
    if (!cur || cur.id !== id) {
      cur = { id, from: prevT, end: ts(r), out: 0, tools: [], text: 0 };
      msgs.push(cur);
    }
    cur.end = ts(r);
    const u = r.message.usage || {};
    cur.out = Math.max(cur.out, u.output_tokens || 0);
    for (const c of r.message.content || []) {
      if (c.type === 'tool_use') cur.tools.push(calls.get(c.id));
      if (c.type === 'text') cur.text += c.text.length;
    }
  } else {
    // 사용자 말·도구 결과. 병렬 결과 중 마지막 것이 다음 모델 구간의 시작
    prevT = ts(r);
    cur = null;
  }
}

const t0 = ev.length ? ts(ev[0]) : 0;
const tEnd = ev.length ? ts(ev[ev.length - 1]) : 0;
const wall = (tEnd - t0) / 1000;

// 벽시계 합: 구간 목록을 합쳐 겹침을 뺀다
function union(iv) {
  const s = iv.filter((x) => x[1] > x[0]).sort((a, b) => a[0] - b[0]);
  let tot = 0; let a = null; let b = null;
  for (const [x, y] of s) {
    if (a === null || x > b) { if (a !== null) tot += b - a; a = x; b = y; } else if (y > b) b = y;
  }
  if (a !== null) tot += b - a;
  return tot / 1000;
}

const modelSec = union(msgs.map((m) => [m.from, m.end]));
const callList = [...calls.values()].filter((c) => c.end !== null);
const toolSec = union(callList.map((c) => [c.start, c.end]));
const byCat = {};
for (const c of callList) {
  const k = byCat[c.cat] || (byCat[c.cat] = { n: 0, iv: [], sum: 0 });
  k.n++; k.iv.push([c.start, c.end]); k.sum += (c.end - c.start) / 1000;
}
const cats = Object.entries(byCat).map(([k, v]) => ({ cat: k, n: v.n, wall: union(v.iv), sum: v.sum }))
  .sort((a, b) => b.wall - a.wall);

const slowTools = callList.map((c) => ({ sec: (c.end - c.start) / 1000, cat: c.cat, label: c.label, at: (c.start - t0) / 1000 }))
  .sort((a, b) => b.sec - a.sec).slice(0, 12);
const slowModel = msgs.map((m) => ({ sec: (m.end - m.from) / 1000, out: m.out, at: (m.from - t0) / 1000,
  next: m.tools.filter(Boolean).map((t) => t.name === 'Bash' || t.name === 'PowerShell' ? t.cat : t.name + (t.name.match(/Edit|Write|Read/) ? ' ' + t.label : '')).join(', ') || (m.text ? `(글 ${m.text}자)` : '') }))
  .sort((a, b) => b.sec - a.sec).slice(0, 12);

// 하위 agent 기록: <session>/subagents/*.jsonl
const subDir = path.join(path.dirname(file), path.basename(file, '.jsonl'), 'subagents');
const subs = [];
if (fs.existsSync(subDir)) {
  for (const f of fs.readdirSync(subDir).filter((x) => x.endsWith('.jsonl'))) {
    const L = fs.readFileSync(path.join(subDir, f), 'utf8').split(/\n/).filter(Boolean).map((l) => { try { return JSON.parse(l); } catch { return null; } }).filter((x) => x && x.timestamp);
    if (!L.length) continue;
    const a = Date.parse(L[0].timestamp); const b = Date.parse(L[L.length - 1].timestamp);
    if (b < t0) continue; // 이번 실행 전 것
    const n = L.filter((x) => x.type === 'assistant').reduce((s, x) => s + (x.message.content || []).filter((c) => c.type === 'tool_use').length, 0);
    subs.push({ file: f, sec: (b - a) / 1000, tools: n, at: (a - t0) / 1000 });
  }
}

const out = { wall, modelSec, toolSec, idle: Math.max(0, wall - union([...msgs.map((m) => [m.from, m.end]), ...callList.map((c) => [c.start, c.end])])),
  // 한 응답의 도구 호출 사이에 결과가 끼면 같은 message.id가 여러 구간으로 나뉜다. 출력 토큰은 id마다 한 번만 센다
  turns: new Set(msgs.map((m) => m.id)).size, calls: callList.length,
  outTokens: [...msgs.reduce((mp, m) => mp.set(m.id, Math.max(mp.get(m.id) || 0, m.out)), new Map()).values()].reduce((s, x) => s + x, 0),
  cats, slowTools, slowModel, subs };
if (asJson) { console.log(JSON.stringify(out)); process.exit(0); }

const f1 = (x) => x.toFixed(1);
console.log(`벽시계 ${f1(wall)}초 · 모델 ${f1(modelSec)}초 (${out.turns}응답·${msgs.length}구간, 출력 ${out.outTokens}토큰) · 도구 ${f1(toolSec)}초 (${callList.length}호출) · 그 밖 ${f1(out.idle)}초`);
console.log('\n분류별 도구 시간 (벽시계 / 합 / 호출 수)');
for (const c of cats) console.log(`  ${c.cat.padEnd(34)} ${f1(c.wall).padStart(7)}초 ${f1(c.sum).padStart(7)}초 ${String(c.n).padStart(4)}`);
console.log('\n느린 도구 호출');
for (const s of slowTools) console.log(`  ${f1(s.sec).padStart(7)}초 @${f1(s.at)} ${s.cat} | ${s.label}`);
console.log('\n느린 모델 구간 (사고·생성)');
for (const s of slowModel) console.log(`  ${f1(s.sec).padStart(7)}초 @${f1(s.at)} 출력 ${s.out} → ${s.next}`);
if (subs.length) {
  console.log('\n하위 agent');
  for (const s of subs) console.log(`  ${f1(s.sec).padStart(7)}초 @${f1(s.at)} 도구 ${s.tools} ${s.file}`);
}
