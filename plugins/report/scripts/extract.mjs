#!/usr/bin/env node
// Claude Code 세션 기록(~/.claude/projects/*/*.jsonl)에서 하루치 작업 재료를 뽑아 JSON으로 낸다.
// /report:daily·/report:weekly가 부른다. 보고서 문장은 커맨드가 쓴다.
// 사용: node extract.mjs --date YYYY-MM-DD [--projects-dir <경로>] [--config <경로>]
// 종료 코드: 0 성공 / 1 실행 오류(설정 파일 깨짐, 기록 폴더 없음) / 2 인자 오류
// Node 18 이상, 외부 패키지 없음.
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import readline from 'node:readline';
import { spawnSync } from 'node:child_process';

const DEFAULT_EXCLUDE = ['*/AppData/Local/Temp/*', '/tmp/*', '*/var/folders/*', '*-fixtures*', '*/.claude/jobs/*'];
const PROMPT_MAX = 300;
const RESULT_MAX = 500;
const EDIT_TOOLS = new Set(['Edit', 'Write', 'NotebookEdit']);
// 내용 없이 화면·설정만 바꾸는 내장 명령. 요청으로 세지 않는다.
const EMPTY_COMMANDS = new Set(['/clear', '/compact', '/exit', '/quit', '/resume', '/model', '/config', '/cost',
  '/status', '/help', '/login', '/logout', '/memory', '/permissions', '/context', '/usage', '/rename', '/theme',
  '/fast', '/doctor', '/hooks', '/mcp', '/plugin', '/agents', '/ide', '/vim', '/statusline', '/tasks', '/rewind']);
const SKIP_PREFIXES = ['<local-command-stdout>', '<local-command-stderr>', '<local-command-caveat>',
  '<bash-input>', '<bash-stdout>', '<bash-stderr>', '<task-notification>', '[Request interrupted'];

// 사용자에게 보일 오류. code는 종료 코드 (1 실행 오류, 2 인자 오류)
class ExitError extends Error {
  constructor(code, msg) { super(msg); this.code = code; }
}
const usage = (msg) => new ExitError(2, msg);
const runError = (msg) => new ExitError(1, msg);

const slash = (p) => p.replace(/\\/g, '/');
const pathKey = (p) => slash(p).toLowerCase();

function parseArgs(argv) {
  const opt = {};
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    const key = { '--date': 'date', '--projects-dir': 'projectsDir', '--config': 'config' }[a];
    if (!key) throw usage(`모르는 인자: ${a}`);
    if (i + 1 >= argv.length) throw usage(`${a} 값이 없음`);
    opt[key] = argv[++i];
  }
  return opt;
}

function pad(n) { return String(n).padStart(2, '0'); }

// 현지 시각 YYYY-MM-DDTHH:MM:SS+09:00 형식
function localIso(d) {
  const off = -d.getTimezoneOffset();
  const sign = off >= 0 ? '+' : '-';
  const a = Math.abs(off);
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}${sign}${pad(Math.floor(a / 60))}:${pad(a % 60)}`;
}

function hhmm(d) { return `${pad(d.getHours())}:${pad(d.getMinutes())}`; }

function dayRange(dateArg) {
  let y, m, d;
  if (dateArg === undefined) {
    const now = new Date();
    [y, m, d] = [now.getFullYear(), now.getMonth() + 1, now.getDate()];
  } else {
    const mt = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dateArg);
    if (!mt) throw usage(`날짜 형식이 YYYY-MM-DD가 아님: ${dateArg}`);
    [y, m, d] = mt.slice(1).map(Number);
    const t = new Date(y, m - 1, d);
    if (t.getFullYear() !== y || t.getMonth() !== m - 1 || t.getDate() !== d) throw usage(`없는 날짜: ${dateArg}`);
  }
  return { date: `${y}-${pad(m)}-${pad(d)}`, from: new Date(y, m - 1, d), to: new Date(y, m - 1, d + 1) };
}

function globToRegExp(p) {
  const norm = slash(p);
  let re = '';
  for (const ch of norm) {
    if (ch === '*') re += '.*';
    else if (ch === '?') re += '.';
    else re += ch.replace(/[.+^${}()|[\]\\]/g, '\\$&');
  }
  return new RegExp(`^${re}$`, 'i');
}

function loadConfig(file) {
  let created = false;
  if (!fs.existsSync(file)) {
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, JSON.stringify({ exclude: DEFAULT_EXCLUDE }, null, 2) + '\n');
    created = true;
  }
  let cfg;
  try {
    cfg = JSON.parse(fs.readFileSync(file, 'utf8').replace(/^﻿/, ''));
  } catch (e) {
    throw runError(`설정 파일을 읽지 못함 (${file}): ${e.message}`);
  }
  const ex = cfg && cfg.exclude;
  if (!Array.isArray(ex) || !ex.every((s) => typeof s === 'string')) {
    throw runError(`설정 파일의 exclude가 문자열 배열이 아님 (${file})`);
  }
  return { path: file, created, exclude: ex };
}

// 코드 포인트 기준으로 자른다. (서로게이트 쌍을 가르지 않음)
function cut(s, max) {
  const cps = Array.from(s);
  return cps.length > max ? cps.slice(0, max - 1).join('') + '…' : s;
}

// 이름에 앞말이 붙은 것(DB_PASSWORD, client_secret)과 따옴표로 감싼 이름(JSON)도 가린다. 앞말 길이를 묶어 긴 줄에서 느려지지 않게 한다.
const SECRET_KV = /((?:^|[^A-Za-z0-9])[A-Za-z0-9_.-]{0,40}(?:password|passwd|pwd|secret(?:[_-]?(?:access[_-]?)?key)?|token|(?:api|access|private)[_-]?key|비밀번호|패스워드)\\?["']?)(\s*[=:]\s*)("[^"]*"|'[^']*'|[^\s,;]+)/gi;
const SECRET_AUTH = /\b(Authorization\\?["']?\s*[=:]\s*\\?["']?(?:Bearer|Basic|Token)\s+|Bearer\s+(?=[A-Za-z._~+/=-]*[0-9]))[A-Za-z0-9._~+/=-]{8,}/gi;
const SECRET_URL = /(\b[a-z][a-z0-9+.-]{0,20}:\/\/[^\s:@/]{0,100}:)[^\s@/]{1,200}@/gi;
const SECRET_TOKEN = /\b(?:sk-[A-Za-z0-9_-]{4,}|gh[pousr]_[A-Za-z0-9]{4,}|github_pat_[A-Za-z0-9_]{4,}|glpat-[A-Za-z0-9_-]{4,}|xox[abeprs]-[A-Za-z0-9-]{4,}|AKIA[0-9A-Z]{16}|eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}(?:\.[A-Za-z0-9_-]*)?)/g;

function redact(s) {
  return s.replace(SECRET_AUTH, '$1<민감정보>').replace(SECRET_URL, '$1<민감정보>@')
    .replace(SECRET_KV, '$1$2<민감정보>').replace(SECRET_TOKEN, '<민감정보>');
}

const joinText = (c) => c.filter((x) => x && x.type === 'text' && typeof x.text === 'string').map((x) => x.text).join('\n');

const isToolResult = (rec) => {
  const c = rec.message && rec.message.content;
  return Array.isArray(c) && c.some((x) => x && x.type === 'tool_result');
};

// 사용자 요청 하나를 정리한다. 요청이 아니면 null.
function promptText(rec) {
  const c = rec.message && rec.message.content;
  let text;
  if (typeof c === 'string') text = c;
  else if (Array.isArray(c)) {
    if (isToolResult(rec)) return null;
    text = joinText(c);
  } else return null;
  text = text.replace(/<system-reminder>[\s\S]*?<\/system-reminder>/g, '').trim();
  if (!text || SKIP_PREFIXES.some((p) => text.startsWith(p))) return null;
  const name = /<command-name>([\s\S]*?)<\/command-name>/.exec(text);
  if (name) {
    let cmd = name[1].trim();
    if (!cmd.startsWith('/')) cmd = '/' + cmd;
    if (EMPTY_COMMANDS.has(cmd)) return null;
    const args = /<command-args>([\s\S]*?)<\/command-args>/.exec(text);
    text = args && args[1].trim() ? `${cmd} ${args[1].trim()}` : cmd;
  }
  return cut(redact(text), PROMPT_MAX);
}

function assistantText(rec) {
  const c = rec.message && rec.message.content;
  if (!Array.isArray(c)) return typeof c === 'string' && c.trim() ? c.trim() : null;
  const t = joinText(c).trim();
  return t || null;
}

function listSessionFiles(dir, from) {
  if (!fs.existsSync(dir) || !fs.statSync(dir).isDirectory()) throw runError(`세션 기록 폴더가 없음: ${dir}`);
  const files = [];
  for (const p of fs.readdirSync(dir, { withFileTypes: true })) {
    if (!p.isDirectory()) continue;
    const pdir = path.join(dir, p.name);
    for (const f of fs.readdirSync(pdir, { withFileTypes: true })) {
      if (!f.isFile() || !f.name.endsWith('.jsonl')) continue;
      const full = path.join(pdir, f.name);
      const st = fs.statSync(full);
      if (st.mtime < from) continue;
      files.push({ full, born: st.birthtimeMs || st.mtimeMs });
    }
  }
  // 먼저 만든 파일부터 읽어 복사된 기록이 원래 세션에 남게 한다.
  return files.sort((a, b) => a.born - b.born || a.full.localeCompare(b.full)).map((x) => x.full);
}

// 줄 앞부분만 보고 읽을 필요가 있는 줄인지 거른다. (큰 api-request 줄의 JSON.parse를 줄인다)
function wanted(line) {
  return line.includes('"type":"user"') || line.includes('"type":"assistant"') || line.includes('"custom-title"');
}

// 시각이 그날 밖인 줄은 JSON.parse 전에 건너뛴다. (여러 날 이어진 세션의 지난 기록을 읽지 않는다)
// 시각이 없거나 읽히지 않으면 parse 뒤 검사에 맡긴다. tail이면 그날 뒤의 줄은 건너뛰지 않는다.
function outOfRange(line, range, tail) {
  const i = line.indexOf('"timestamp":"');
  // 한 줄에 timestamp가 여럿이면(도구 입력 등에 들어 있음) 어느 것이 기록의 시각인지 모르므로 parse 뒤 검사에 맡긴다.
  if (i < 0 || line.indexOf('"timestamp":"', i + 1) >= 0) return false;
  const j = line.indexOf('"', i + 13);
  const t = Date.parse(line.slice(i + 13, j));
  return !Number.isNaN(t) && (t < range.from.getTime() || (!tail && t >= range.to.getTime()));
}

// seen: 앞 파일에서 이미 읽은 기록의 uuid. fork·resume한 세션 파일은 앞 기록을 같은 uuid로 복사해 두므로 한 번만 센다.
async function readSession(file, range, stats, seen) {
  const s = {
    id: path.basename(file, '.jsonl'), title: null, entrypoint: null, branches: new Set(),
    cwd: null, first: null, last: null, prompts: [], files: new Set(), tools: {},
  };
  let cur = null;
  let lastText = null; // cur의 마지막 assistant 텍스트. 요청이 바뀔 때 한 번만 가리고 자른다.
  let tail = false; // 그날의 마지막 요청이 자정을 넘겨 이어지는지. 그 답만 읽고, 도구·파일·시각은 다음 날 것으로 둔다.
  const closePrompt = () => {
    if (cur && lastText) cur.result = cut(redact(lastText), RESULT_MAX);
    lastText = null;
  };
  const rl = readline.createInterface({ input: fs.createReadStream(file, { encoding: 'utf8' }), crlfDelay: Infinity });
  for await (const line of rl) {
    if (!wanted(line) || outOfRange(line, range, tail)) continue;
    let rec;
    try { rec = JSON.parse(line); } catch { stats.skipped_lines++; continue; }
    if (!rec || typeof rec !== 'object') { stats.skipped_lines++; continue; }
    if (rec.type === 'custom-title') {
      if (typeof rec.customTitle === 'string') s.title = rec.customTitle.trim().replace(/^["'](.*)["']$/s, '$1');
      continue;
    }
    if (rec.type !== 'user' && rec.type !== 'assistant') continue;
    if (rec.isSidechain) continue;
    if (typeof rec.uuid === 'string') {
      if (seen.has(rec.uuid)) continue;
      seen.add(rec.uuid);
    }
    const t = new Date(rec.timestamp);
    if (Number.isNaN(t.getTime()) || t < range.from) continue;
    if (t >= range.to) {
      if (!tail) continue;
      // 도구 결과가 아닌 user 기록(다음 요청, 작업 알림 등)이 나오면 그 요청의 차례는 끝났다.
      if (rec.type === 'user') { if (!rec.isMeta && !rec.isCompactSummary && !isToolResult(rec)) tail = false; continue; }
      const late = assistantText(rec);
      if (late) lastText = late;
      continue;
    }
    if (!s.cwd && typeof rec.cwd === 'string') s.cwd = rec.cwd;
    if (!s.entrypoint && typeof rec.entrypoint === 'string') s.entrypoint = rec.entrypoint;
    if (typeof rec.gitBranch === 'string' && rec.gitBranch) s.branches.add(rec.gitBranch);
    if (!s.first || t < s.first) s.first = t;
    if (!s.last || t > s.last) s.last = t;
    if (rec.type === 'user') {
      if (rec.isMeta || rec.isCompactSummary) continue;
      const text = promptText(rec);
      if (text === null) continue;
      closePrompt();
      cur = { time: hhmm(t), text, result: null };
      s.prompts.push(cur);
      tail = true;
      continue;
    }
    const content = rec.message && Array.isArray(rec.message.content) ? rec.message.content : [];
    for (const x of content) {
      if (!x || x.type !== 'tool_use' || typeof x.name !== 'string') continue;
      s.tools[x.name] = (s.tools[x.name] || 0) + 1;
      if (EDIT_TOOLS.has(x.name) && x.input) {
        const fp = x.input.file_path || x.input.notebook_path;
        if (typeof fp === 'string' && fp) s.files.add(fp);
      }
    }
    const text = assistantText(rec);
    if (text && cur) lastText = text;
  }
  closePrompt();
  return s;
}

function sessionOut(s) {
  return {
    id: s.id, cwd: s.cwd, title: s.title, entrypoint: s.entrypoint, git_branch: [...s.branches],
    first: hhmm(s.first), last: hhmm(s.last), prompts: s.prompts, files: [...s.files], tools: s.tools,
  };
}

// git을 실행해 stdout을 돌려준다. 실패하면 Error(message에 stderr 첫 줄).
function git(args) {
  const r = spawnSync('git', args, { encoding: 'utf8', windowsHide: true });
  if (r.error) throw new Error(r.error.code === 'ENOENT' ? 'git 없음' : r.error.message);
  if (r.status !== 0) throw new Error((r.stderr || '').trim().split('\n')[0] || `git 종료 코드 ${r.status}`);
  return r.stdout;
}

// cwd가 속한 원 저장소 폴더. (worktree도 원 저장소로) 저장소가 아니면 null.
function repoOf(cwd) {
  try {
    if (!fs.existsSync(cwd)) return null;
    // --path-format=absolute는 git 2.31부터라 쓰지 않고, 상대 경로면 cwd 기준으로 바꾼다.
    const out = git(['-C', cwd, 'rev-parse', '--git-common-dir']).trim();
    if (!out) return null;
    // worktree에서는 실제 경로가, 원 저장소에서는 cwd 기준 경로가 나온다. 심볼릭 링크(macOS /var)·짧은 이름(Windows RUNNER~1)이 있어도 같아지게 맞춘다.
    const common = fs.realpathSync.native(path.resolve(cwd, out));
    return path.basename(common) === '.git' ? path.dirname(common) : common;
  } catch {
    return null;
  }
}

function commitsOf(repo, range) {
  let email;
  try {
    email = git(['-C', repo, 'config', 'user.email']).trim();
  } catch {
    email = '';
  }
  if (!email) return { commits: [], note: 'user.email 없음' };
  try {
    const until = new Date(range.to.getTime() - 1000);
    const outText = git(['-C', repo, 'log', '--exclude=refs/stash', '--all', '--no-merges', '-F', `--author=<${email}>`,
      `--since=${localIso(range.from)}`, `--until=${localIso(until)}`,
      '--format=%H%x09%h%x09%ct%x09%s']);
    const commits = outText.split('\n').filter(Boolean).map((l) => {
      const [full, hash, ct, ...rest] = l.split('\t');
      return { full, hash, time: hhmm(new Date(Number(ct) * 1000)), subject: rest.join('\t') };
    }).reverse();
    return { commits, note: null };
  } catch (e) {
    return { commits: [], note: e.message };
  }
}

// 그날이 끝날 때의 파일 내용. 그 뒤에 고치지 않았으면 지금 파일, 고쳤으면 그날까지의 마지막 커밋에서 읽는다.
// as_of는 그 내용의 시각(지금 파일이면 'file'). 알 수 없으면 text·as_of가 null.
function textAtDayEnd(file, range) {
  let now;
  try { now = fs.readFileSync(file, 'utf8'); } catch { return null; }
  if (range.to > new Date() || fs.statSync(file).mtime < range.to) return { now, text: now, as_of: 'file' };
  try {
    const dir = path.dirname(file);
    const base = path.basename(file);
    const until = new Date(range.to.getTime() - 1000);
    const [hash, ct] = git(['-C', dir, 'log', '-1', `--until=${localIso(until)}`, '--format=%H%x09%ct', '--', base]).trim().split('\t');
    if (hash) return { now, text: git(['-C', dir, 'show', `${hash}:./${base}`]), as_of: localIso(new Date(Number(ct) * 1000)) };
  } catch { /* 저장소가 아니거나 git 없음 */ }
  return { now, text: null, as_of: null };
}

// 그날 고친 작업계획서의 그날 끝 상태. 형식은 workflow 플러그인의 작업계획서 템플릿을 따른다.
// (진행률 계산의 기준은 plugins/workflow/scripts/plan-progress.sh. 여기서는 보고용 요약만 읽는다)
function planOf(file, range) {
  const at = textAtDayEnd(file, range);
  if (!at) return null;
  const lines = (at.text ?? '').split(/\r?\n/);
  const cell = (name) => {
    const re = new RegExp(`^\\|\\s*${name}\\s*\\|\\s*(.*?)\\s*\\|\\s*$`);
    for (const l of lines) { const m = re.exec(l); if (m) return m[1]; }
    return null;
  };
  const title = (at.text ?? at.now).split(/\r?\n/).find((l) => /^# /.test(l));
  const open = lines.filter((l) => /^\s*- \[[ ~]\] /.test(l)).slice(0, 5).map((l) => cut(l.trim(), 120));
  return { path: slash(file), title: title ? title.slice(2).trim() : null, status: cell('작업상태'), progress: cell('전체진행률'), open, as_of: at.as_of };
}

function isPlanFile(f) {
  const n = slash(f);
  return /(^|\/)ai-work\/plans\/.+\.md$/.test(n) && !n.endsWith('_results.md');
}

// cwd별 세션을 원 저장소별 프로젝트로 묶고 커밋·작업계획서를 붙인다.
function buildProjects(byCwd, range) {
  const groups = new Map();
  for (const [cwd, list] of byCwd) {
    const repo = repoOf(cwd);
    const key = repo ? `repo:${pathKey(repo)}` : `cwd:${cwd}`;
    if (!groups.has(key)) groups.set(key, { repo, cwds: [], sessions: [] });
    const g = groups.get(key);
    g.cwds.push(cwd);
    g.sessions.push(...list);
  }
  const projects = [];
  const listed = new Set(); // 이름이 같은 저장소(복제본)에 함께 있는 커밋은 한 번만 낸다. 보고서가 그 저장소들을 한 묶음으로 합친다.
  for (const g of groups.values()) {
    g.cwds.sort((a, b) => a.localeCompare(b));
    g.sessions.sort((a, b) => a.first - b.first);
    const p = {
      repo: g.repo, repo_name: g.repo ? path.basename(g.repo) : path.basename(slash(g.cwds[0])) || g.cwds[0],
      cwd: g.cwds[0],
    };
    if (g.repo) p.worktrees = g.cwds;
    const { commits, note } = g.repo ? commitsOf(g.repo, range) : { commits: [], note: null };
    p.commits = commits.filter((c) => {
      const k = `${p.repo_name}\t${c.full}`;
      return !listed.has(k) && listed.add(k);
    }).map(({ full, ...c }) => c);
    p.commits_note = note;
    const seen = new Set();
    p.plans = [];
    for (const s of g.sessions) {
      for (const f of s.files) {
        const k = pathKey(f);
        if (!isPlanFile(f) || seen.has(k)) continue;
        seen.add(k);
        const plan = planOf(f, range);
        if (plan) p.plans.push(plan);
      }
    }
    p.sessions = g.sessions.map(sessionOut);
    projects.push(p);
  }
  return projects.sort((a, b) => a.repo_name.localeCompare(b.repo_name) || a.cwd.localeCompare(b.cwd));
}

async function main() {
  const opt = parseArgs(process.argv.slice(2));
  const range = dayRange(opt.date);
  const home = os.homedir();
  const projectsDir = opt.projectsDir || path.join(home, '.claude', 'projects');
  const config = loadConfig(opt.config || path.join(home, '.claude', 'reports', 'config.json'));
  const patterns = config.exclude.map(globToRegExp);
  const isExcluded = (cwd) => patterns.some((re) => re.test(slash(cwd)));

  const stats = { skipped_lines: 0 };
  const excluded = new Map();
  const byCwd = new Map();
  const seen = new Set();
  for (const file of listSessionFiles(projectsDir, range.from)) {
    const s = await readSession(file, range, stats, seen);
    // 요청도 도구 호출도 없으면(/clear만 한 세션 등) 한 일이 없는 세션이다.
    if (!s.first || !s.cwd || (!s.prompts.length && !Object.keys(s.tools).length)) continue;
    if (isExcluded(s.cwd)) {
      excluded.set(s.cwd, (excluded.get(s.cwd) || 0) + 1);
      continue;
    }
    if (!byCwd.has(s.cwd)) byCwd.set(s.cwd, []);
    byCwd.get(s.cwd).push(s);
  }

  const projects = buildProjects(byCwd, range);
  const sessions = projects.reduce((n, p) => n + p.sessions.length, 0);
  const prompts = projects.reduce((n, p) => n + p.sessions.reduce((m, s) => m + s.prompts.length, 0), 0);

  const out = {
    date: range.date,
    range: { from: localIso(range.from), to: localIso(range.to) },
    config,
    totals: { sessions, prompts, skipped_lines: stats.skipped_lines },
    excluded: [...excluded.entries()].sort(([a], [b]) => a.localeCompare(b)).map(([cwd, n]) => ({ cwd, sessions: n })),
    projects,
  };
  process.stdout.write(JSON.stringify(out, null, 1) + '\n');
}

main().catch((e) => {
  process.stderr.write(`report extract: ${e instanceof ExitError ? e.message : (e && e.stack) || String(e)}\n`);
  process.exit(e instanceof ExitError ? e.code : 1);
});
