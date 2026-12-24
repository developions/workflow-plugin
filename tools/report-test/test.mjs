// plugins/report/scripts/extract.mjs를 가짜 세션 기록으로 시험한다. (세 OS에서 돈다)
// 사용: node tools/report-test/test.mjs  (tools/report-test/test.sh가 부른다)
// TZ=Asia/Seoul로 extract.mjs를 실행한다. 2026-12-14(KST)는 2026-12-13T15:00:00Z ~ 2026-12-14T15:00:00Z다.
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const script = path.resolve(here, '../../plugins/report/scripts/extract.mjs');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'report-test-'));
process.on('exit', () => fs.rmSync(tmp, { recursive: true, force: true }));

let pass = 0;
let failCount = 0;
function check(name, cond, detail = '') {
  if (cond) { pass++; console.log(`PASS ${name}`); } else { failCount++; console.log(`FAIL ${name}${detail ? ' — ' + detail : ''}`); }
}

const projects = path.join(tmp, 'projects');
const cfgFile = path.join(tmp, 'config.json');
// 시험 폴더가 OS 임시 폴더 아래라서 기본 패턴 대신 시험용 패턴을 쓴다.
const testExclude = ['*/AppData/Local/Temp/a', '*-fixtures*', '*/wf-*'];
fs.writeFileSync(cfgFile, JSON.stringify({ exclude: testExclude }));
const emptyGitConfig = path.join(tmp, 'empty-gitconfig');
fs.writeFileSync(emptyGitConfig, '');
// 이 PC의 git 전역·시스템 설정(user.email 등)이 시험에 섞이지 않게 한다.
const gitIsolation = { GIT_CONFIG_GLOBAL: emptyGitConfig, GIT_CONFIG_NOSYSTEM: '1' };

function run(args, env = {}) {
  const r = spawnSync(process.execPath, [script, ...args], {
    encoding: 'utf8',
    env: { ...process.env, TZ: 'Asia/Seoul', ...gitIsolation, ...env },
  });
  let json = null;
  try { json = JSON.parse(r.stdout); } catch { /* 출력 없음 */ }
  return { code: r.status, stdout: r.stdout, stderr: r.stderr, json };
}
const runDay = ({ date = '2026-12-14', dir = projects, config = cfgFile } = {}) =>
  run(['--date', date, '--projects-dir', dir, '--config', config]);

// --- 가짜 기록 만들기 ---
const T = '2026-12-14T01:00:00.000Z'; // KST 10:00
function user(content, extra = {}) { return { type: 'user', message: { role: 'user', content }, timestamp: T, ...extra }; }
function asst(content, extra = {}) { return { type: 'assistant', message: { role: 'assistant', content }, timestamp: T, ...extra }; }
function writeSession(dir, id, cwd, recs, { mtime, raw = [] } = {}) {
  const d = path.join(projects, dir);
  fs.mkdirSync(d, { recursive: true });
  const base = { cwd, sessionId: id, entrypoint: 'cli', gitBranch: 'main', isSidechain: false };
  const lines = recs.map((r) => JSON.stringify(r.type === 'custom-title' ? r : { ...base, ...r })).concat(raw);
  const f = path.join(d, `${id}.jsonl`);
  fs.writeFileSync(f, lines.join('\n') + '\n');
  if (mtime) fs.utimesSync(f, mtime, mtime);
  return f;
}

const work = path.join(tmp, 'work');
fs.mkdirSync(work);
const long301 = 'a'.repeat(298) + '😀' + 'bb';
writeSession('p-main', 's-main', work, [
  user('경계 시작', { timestamp: '2026-12-13T15:00:00.000Z' }),
  user('경계 이전', { timestamp: '2026-12-13T14:59:59.000Z' }),
  user('경계 끝', { timestamp: '2026-12-14T14:59:59.000Z' }),
  user('메타 요청', { isMeta: true }),
  user('사이드체인 요청', { isSidechain: true }),
  user([{ type: 'tool_result', tool_use_id: 'x', content: '도구 결과 요청' }]),
  user('<local-command-stdout>명령 출력 요청</local-command-stdout>'),
  user('[Request interrupted by user]'),
  user('<command-message>clear</command-message>\n<command-name>/clear</command-name>\n<command-args></command-args>'),
  user('<command-message>workflow:workflow-do</command-message>\n<command-name>/workflow:workflow-do</command-name>\n<command-args>@a.md</command-args>'),
  user('본문 <system-reminder>숨은 내용</system-reminder> 끝'),
  user(long301),
  user([{ type: 'text', text: '배열 요청 password=abc123 그리고 ghp_xxxx' }]),
  asst([{ type: 'text', text: '중간 답' }]),
  asst([{ type: 'tool_use', name: 'Edit', input: { file_path: '/w/a.js' } }]),
  asst([{ type: 'tool_use', name: 'Edit', input: { file_path: '/w/a.js' } }, { type: 'tool_use', name: 'Write', input: { file_path: '/w/b.js' } }]),
  asst([{ type: 'text', text: '마지막 답' }]),
  asst([{ type: 'tool_use', name: 'Bash', input: { command: 'ls' } }]),
  asst([{ type: 'tool_use', name: 'mcp__x', input: { timestamp: '2025-01-01T00:00:00Z' } }]),
  user('This session is being continued from a previous conversation', { isCompactSummary: true }),
  user('<task-notification>작업 알림 요청</task-notification>'),
  user('<bash-input>ls</bash-input>'),
  user('복사될 요청', { uuid: 'u-dup' }),
  { type: 'custom-title', customTitle: '"첫 제목"', sessionId: 's-main' },
  { type: 'custom-title', customTitle: '"둘째 제목"', sessionId: 's-main' },
], { raw: ['{"type":"user", 깨진 줄'] });

const secrets = ['DB_PASSWORD=s3cretA', '{"password": "s3cretB", "n": 1}', '{\\"api_key\\":\\"s3cretC\\"}', 'client_secret: s3cretD',
  'AWS_SECRET_ACCESS_KEY=s3cretE', 'Authorization: Bearer s3cretFFFF.x', 'postgres://app:s3cretG@db/x', '비밀번호: s3cretH',
  'gho_s3cretI', 'glpat-s3cretJ', 'eyJs3cretK00.eyJs3cretK11.sig', 'token: Bearer s3cretL12345'];
const plain = 'max_tokens: 100, basic authentication 추가, https://example.com:8080/a 확인, token 갱신, bearer authentication 설명';
writeSession('p-sec', 's-sec', path.join(tmp, 'sec'), [user(secrets.join('\n')), user(plain),
  user('긴 줄 ' + 'a-'.repeat(200000))]);
writeSession('p-temp', 's-temp', 'C:\\Users\\x\\AppData\\Local\\Temp\\a', [user('임시 폴더 요청')]);
writeSession('p-fix', 's-fix', 'C:\\work\\app-fixtures-s1', [user('fixtures 요청')]);
writeSession('p-wf', 's-wf', 'C:\\intellij\\wf-sample', [user('사용자 패턴 요청')]);
writeSession('p-sdk', 's-sdk', 'C:\\work\\qms-server', [user('sdk 요청', { entrypoint: 'sdk-cli' })]);
const yesterday = new Date('2026-12-13T00:00:00Z');
writeSession('p-old', 's-old', 'C:\\work\\old', [user('수정 시각이 전날인 파일의 요청')], { mtime: yesterday });
// 자정(15:00Z)을 넘긴 요청. 다음 날 답은 요청한 날에 붙고, 도구·파일은 다음 날 것이다.
writeSession('p-late', 's-late', path.join(tmp, 'late'), [
  user('밤 요청', { timestamp: '2026-12-14T14:58:00.000Z' }),
  asst([{ type: 'text', text: '자정 전 중간 답' }], { timestamp: '2026-12-14T14:59:00.000Z' }),
  asst([{ type: 'tool_use', name: 'Edit', input: { file_path: '/w/late.js' } }], { timestamp: '2026-12-14T15:01:00.000Z' }),
  user([{ type: 'tool_result', tool_use_id: 'x', content: 'ok' }], { timestamp: '2026-12-14T15:01:30.000Z' }),
  asst([{ type: 'text', text: '자정 뒤 최종 답' }], { timestamp: '2026-12-14T15:02:00.000Z' }),
  user('<task-notification>알림</task-notification>', { timestamp: '2026-12-14T15:03:00.000Z' }),
  asst([{ type: 'text', text: '알림에 대한 답' }], { timestamp: '2026-12-14T15:04:00.000Z' }),
  user('다음 날 요청', { timestamp: '2026-12-15T01:00:00.000Z' }),
  asst([{ type: 'text', text: '다음 날 답' }], { timestamp: '2026-12-15T01:01:00.000Z' }),
]);
// 내용 없는 명령만 한 세션
writeSession('p-clear', 's-clear', path.join(tmp, 'clear-only'), [
  user('<command-message>clear</command-message>\n<command-name>/clear</command-name>\n<command-args></command-args>')]);
// fork한 세션처럼 앞 기록(u-dup)을 같은 uuid로 복사한 파일
writeSession('p-main', 's-fork', work, [user('복사될 요청', { uuid: 'u-dup' }), user('fork 요청', { uuid: 'u-fork' })]);
fs.mkdirSync(path.join(projects, 'p-main', 's-main', 'subagents'), { recursive: true });
fs.writeFileSync(path.join(projects, 'p-main', 's-main', 'subagents', 'agent-1.jsonl'),
  JSON.stringify({ ...user('하위 폴더 요청'), cwd: work, sessionId: 'agent-1' }) + '\n');

// --- 1.1 시험 ---
const r = runDay();
check('정상 실행 종료 코드 0', r.code === 0, `code ${r.code}, stderr ${r.stderr}`);
const out = r.json || { projects: [], excluded: [], totals: {}, config: {} };
const allPrompts = out.projects.flatMap((p) => p.sessions.flatMap((s) => s.prompts.map((x) => x.text)));
const main = out.projects.find((p) => p.cwd === work);
const ms = main ? main.sessions.find((x) => x.id === 's-main') : { prompts: [], files: [], tools: {}, git_branch: [] };
const texts = ms.prompts.map((x) => x.text);

check('00:00 KST 기록 포함', texts.includes('경계 시작'));
check('전날 23:59:59 기록 제외', !texts.includes('경계 이전'));
check('23:59:59 KST 기록 포함', texts.includes('경계 끝'));
check('압축 요약 제외', !allPrompts.some((t) => t.startsWith('This session is being continued')));
check('task-notification·bash-input 제외', !allPrompts.some((t) => t.includes('작업 알림') || t.includes('bash-input')));
check('fork로 복사된 기록은 한 번만', allPrompts.filter((t) => t === '복사될 요청').length === 1 && allPrompts.includes('fork 요청'),
  JSON.stringify(allPrompts.filter((t) => /요청$/.test(t))));
check('isMeta 제외', !allPrompts.includes('메타 요청'));
check('isSidechain 제외', !allPrompts.includes('사이드체인 요청'));
check('tool_result 제외', !allPrompts.some((t) => t.includes('도구 결과')));
check('local-command-stdout 제외', !allPrompts.some((t) => t.includes('명령 출력')));
check('Request interrupted 제외', !allPrompts.some((t) => t.includes('Request interrupted')));
check('/clear 제외', !allPrompts.includes('/clear'));
check('/clear만 한 세션은 세지 않음', !out.projects.some((p) => p.cwd === path.join(tmp, 'clear-only')));
check('명령 요청 변환', texts.includes('/workflow:workflow-do @a.md'), JSON.stringify(texts));
check('system-reminder 지움', texts.includes('본문  끝'), JSON.stringify(texts));
const cutText = texts.find((t) => t.startsWith('aaaa'));
check('301자 → 299자 + …', cutText !== undefined && Array.from(cutText).length === 300 && cutText.endsWith('😀…'), cutText);
check('민감정보 가리기', texts.includes('배열 요청 password=<민감정보> 그리고 <민감정보>'), JSON.stringify(texts));
const sec = (out.projects.find((p) => p.cwd === path.join(tmp, 'sec')) || { sessions: [{ prompts: [] }] }).sessions[0].prompts.map((x) => x.text);
check('민감정보: 앞말·JSON·Bearer·접속 문자열·토큰', sec.length === 3 && !sec[0].includes('s3cret') && sec[0].includes('postgres://app:<민감정보>@db/x'), sec[0]);
check('민감정보 아닌 글은 그대로', sec[1] === plain, sec[1]);
const lastAnswered = ms.prompts.find((p) => p.text.startsWith('배열 요청')) || {};
check('결과는 마지막 assistant 텍스트', lastAnswered.result === '마지막 답', JSON.stringify(lastAnswered));
const lateOf = (o) => ((o.projects.find((p) => p.cwd === path.join(tmp, 'late')) || { sessions: [] }).sessions[0]) || { prompts: [], files: [] };
const late = lateOf(out);
check('자정을 넘긴 답은 요청한 날에', late.prompts.length === 1 && late.prompts[0].result === '자정 뒤 최종 답', JSON.stringify(late));
check('자정 뒤 도구·파일·시각은 요청한 날에 넣지 않음', late.files.length === 0 && late.last === '23:59', JSON.stringify(late));
const next = lateOf(runDay({ date: '2026-12-15' }).json || { projects: [] });
check('다음 날은 다음 날 요청·파일만', next.prompts.length === 1 && next.prompts[0].result === '다음 날 답' && next.files[0] === '/w/late.js', JSON.stringify(next));
check('고친 파일 중복 제거', JSON.stringify(ms.files) === JSON.stringify(['/w/a.js', '/w/b.js']), JSON.stringify(ms.files));
check('도구 호출 수', ms.tools.Edit === 2 && ms.tools.Write === 1 && ms.tools.Bash === 1 && ms.tools.mcp__x === 1, JSON.stringify(ms.tools));
check('custom-title 마지막 값', ms.title === '둘째 제목', ms.title);
check('세션 정보', ms.entrypoint === 'cli' && ms.git_branch[0] === 'main' && ms.first === '00:00' && ms.last === '23:59', JSON.stringify({ ...ms, prompts: undefined }));
check('깨진 줄 건너뜀', out.totals.skipped_lines === 1, JSON.stringify(out.totals));
const exCwds = out.excluded.map((e) => e.cwd);
check('Temp 폴더 제외 (백슬래시·대소문자)', exCwds.includes('C:\\Users\\x\\AppData\\Local\\Temp\\a'));
check('fixtures 폴더 제외', exCwds.includes('C:\\work\\app-fixtures-s1'));
check('사용자 패턴 */wf-* 제외', exCwds.includes('C:\\intellij\\wf-sample'));
check('sdk-cli 세션 포함', allPrompts.includes('sdk 요청'));
check('수정 시각이 전날인 파일은 읽지 않음', !allPrompts.some((t) => t.includes('전날인 파일')));
check('하위 폴더 jsonl은 읽지 않음', !allPrompts.includes('하위 폴더 요청'));
check('대소문자 다른 패턴도 맞음', (() => {
  fs.writeFileSync(cfgFile, JSON.stringify({ exclude: ['*/APPDATA/local/temp/*'] }));
  const x = runDay();
  fs.writeFileSync(cfgFile, JSON.stringify({ exclude: testExclude }));
  return x.json && x.json.excluded.some((e) => e.cwd.includes('Temp'));
})());

for (const bad of ['2026-02-30', '2026-13-01', '20261214']) {
  const x = runDay({ date: bad });
  check(`--date ${bad} → 2`, x.code === 2 && x.stderr.startsWith('report extract:'), `code ${x.code}`);
}
check('모르는 인자 → 2', run(['--nope']).code === 2);

const newCfg = path.join(tmp, 'new', 'dir', 'config.json');
const c1 = runDay({ config: newCfg });
let created = null;
try { created = JSON.parse(fs.readFileSync(newCfg, 'utf8')); } catch { /* 없음 */ }
check('설정 없음 → 기본값 파일 생성', c1.code === 0 && c1.json.config.created === true && created && created.exclude.includes('*/AppData/Local/Temp/*'),
  `code ${c1.code} ${c1.stderr}`);
const c2 = runDay({ config: newCfg });
check('설정 있음 → created: false', c2.code === 0 && c2.json.config.created === false);

const brokenCfg = path.join(tmp, 'broken.json');
fs.writeFileSync(brokenCfg, '{"exclude": [');
const b1 = runDay({ config: brokenCfg });
check('깨진 설정 → 1, 파일 그대로', b1.code === 1 && fs.readFileSync(brokenCfg, 'utf8') === '{"exclude": [', `code ${b1.code}`);
fs.writeFileSync(brokenCfg, '{"exclude": "*/tmp/*"}');
check('exclude가 배열이 아님 → 1', runDay({ config: brokenCfg }).code === 1);

const e1 = runDay({ date: '2026-12-01' });
check('기록 없는 날 → projects: [], 0', e1.code === 0 && e1.json.projects.length === 0, `code ${e1.code}`);
const e2 = runDay({ dir: path.join(tmp, 'none') });
check('기록 폴더 없음 → 1', e2.code === 1 && e2.stderr.includes('report extract:'), `code ${e2.code}`);

// --- 1.2 시험: git 커밋·저장소 묶기·작업계획서 ---
function g(cwd, args, env = {}) {
  const x = spawnSync('git', ['-C', cwd, ...args], {
    encoding: 'utf8', env: { ...process.env, ...gitIsolation, ...env },
  });
  if (x.status !== 0) throw new Error(`git ${args.join(' ')}: ${x.stderr}`);
  return x.stdout;
}
function commitAt(cwd, msg, date, email = 'me@example.com', file = 'f.txt') {
  fs.appendFileSync(path.join(cwd, file), msg + '\n');
  g(cwd, ['add', file]);
  g(cwd, ['commit', '-q', '-m', msg], {
    GIT_AUTHOR_DATE: date, GIT_COMMITTER_DATE: date, GIT_AUTHOR_EMAIL: email, GIT_AUTHOR_NAME: 'n',
  });
}

const repo = path.join(tmp, 'repo');
const wt = path.join(tmp, 'repo-wt');
let gitOk = true;
try {
  fs.mkdirSync(repo);
  g(repo, ['init', '-q', '-b', 'main']);
  g(repo, ['config', 'user.email', 'me@example.com']);
  g(repo, ['config', 'user.name', 'me']);
  g(repo, ['config', 'commit.gpgsign', 'false']);
  commitAt(repo, '전날 커밋', '2026-12-13T23:00:00+09:00');
  commitAt(repo, '오늘 첫 커밋', '2026-12-14T09:00:00+09:00');
  g(repo, ['switch', '-q', '-c', 'side']);
  commitAt(repo, '다른 사람 커밋', '2026-12-14T10:00:00+09:00', 'other@example.com', 'side.txt');
  g(repo, ['switch', '-q', 'main']);
  commitAt(repo, '오늘 둘째 커밋', '2026-12-14T11:00:00+09:00');
  g(repo, ['merge', '-q', '--no-ff', '-m', '머지 커밋', 'side'],
    { GIT_AUTHOR_DATE: '2026-12-14T12:00:00+09:00', GIT_COMMITTER_DATE: '2026-12-14T12:00:00+09:00' });
  // 전날 쓰고 오늘 rebase한 커밋: 커밋 시각(committer)으로 그날에 들고 그 시각으로 보인다.
  fs.appendFileSync(path.join(repo, 'f.txt'), 'rebased\n');
  g(repo, ['add', 'f.txt']);
  g(repo, ['commit', '-q', '-m', '리베이스 커밋'],
    { GIT_AUTHOR_DATE: '2026-12-13T20:00:00+09:00', GIT_COMMITTER_DATE: '2026-12-14T13:00:00+09:00' });
  // 오늘 만든 stash는 커밋이 아니다.
  fs.appendFileSync(path.join(repo, 'f.txt'), 'stash\n');
  g(repo, ['stash', '-q', '-u'], { GIT_AUTHOR_DATE: '2026-12-14T14:00:00+09:00', GIT_COMMITTER_DATE: '2026-12-14T14:00:00+09:00' });
  g(repo, ['worktree', 'add', '-q', wt, '-b', 'wt-branch']);
} catch (e) {
  gitOk = false;
  check('시험용 git 저장소 만들기', false, e.message);
}

if (gitOk) {
  const planDir = path.join(repo, 'ai-work', 'plans', '261214');
  fs.mkdirSync(planDir, { recursive: true });
  const planFile = path.join(planDir, '100000_x.md');
  fs.writeFileSync(planFile, [
    '# 시험 계획', '', '| 항목 | 내용 |', '|------|------|', '| 작업상태 | 진행 |', '| 전체진행률 | 33% (1/3) |', '',
    '- [V] 1.1 끝난 항목', '- [~] 1.2 진행 중 항목', '- [ ] 1.3 남은 항목', '- [ ] ' + 'x'.repeat(200),
  ].join('\r\n'));
  const resultsFile = path.join(planDir, '100000_x_results.md');
  fs.writeFileSync(resultsFile, '# 결과\n');
  writeSession('p-repo', 's-repo', repo, [
    user('저장소 요청'),
    asst([{ type: 'tool_use', name: 'Edit', input: { file_path: planFile } },
      { type: 'tool_use', name: 'Write', input: { file_path: resultsFile } },
      { type: 'tool_use', name: 'Edit', input: { file_path: path.join(planDir, 'gone.md') } }]),
  ]);
  writeSession('p-wt', 's-wt', wt, [user('worktree 요청')]);
  const noEmail = path.join(tmp, 'noemail');
  fs.mkdirSync(noEmail);
  g(noEmail, ['init', '-q']);
  writeSession('p-noemail', 's-noemail', noEmail, [user('email 없는 저장소 요청')]);
  writeSession('p-gone', 's-gone', path.join(tmp, 'deleted-dir'), [user('없는 폴더 요청')]);

  // 심볼릭 링크로 연 저장소도 원 저장소와 한 프로젝트여야 한다 (macOS의 /var, Windows의 짧은 이름과 같은 경우)
  const linked = path.join(tmp, 'repo-link');
  let hasLink = true;
  try { fs.symlinkSync(repo, linked, 'dir'); } catch { hasLink = false; }
  if (hasLink) writeSession('p-link', 's-link', linked, [user('링크로 연 저장소 요청')]);
  // 그날 뒤에 고친 계획서: 하나는 그날 커밋이 있고, 하나는 커밋한 적이 없다
  const status = (s, p) => `# 뒤에 고친 계획\n\n| 작업상태 | ${s} |\n| 전체진행률 | ${p} |\n\n- [ ] 1.1 항목\n`;
  const laterFile = path.join(planDir, '110000_later.md');
  const commitPlan = (s, p, date) => {
    fs.writeFileSync(laterFile, status(s, p));
    g(repo, ['add', laterFile]);
    g(repo, ['commit', '-q', '-m', `계획서 ${p}`, '--', laterFile], { GIT_AUTHOR_DATE: date, GIT_COMMITTER_DATE: date, GIT_AUTHOR_EMAIL: 'other@example.com' });
  };
  commitPlan('진행', '50% (1/2)', '2026-12-14T20:00:00+09:00');
  commitPlan('완료', '100% (2/2)', '2026-12-15T10:00:00+09:00');
  const unknownFile = path.join(planDir, '120000_unknown.md');
  fs.writeFileSync(unknownFile, status('완료', '100% (2/2)'));
  writeSession('p-repo', 's-plans', repo, [user('계획서 요청'),
    asst([{ type: 'tool_use', name: 'Edit', input: { file_path: laterFile } }, { type: 'tool_use', name: 'Edit', input: { file_path: unknownFile } }])]);
  // 같은 이름의 복제 저장소. 같은 커밋은 한 번만 나와야 한다
  const clone = path.join(tmp, 'other', 'repo');
  fs.mkdirSync(path.dirname(clone));
  g(tmp, ['clone', '-q', repo, clone]);
  g(clone, ['config', 'user.email', 'me@example.com']);
  g(clone, ['config', 'user.name', 'me']);
  commitAt(clone, '복제본에만 있는 커밋', '2026-12-14T15:00:00+09:00');
  writeSession('p-zclone', 's-clone', clone, [user('복제본 요청')]);
  const thatDay = new Date('2026-12-14T09:00:00Z');
  fs.utimesSync(planFile, thatDay, thatDay);

  const x = runDay();
  check('git 시험 실행 종료 코드 0', x.code === 0, x.stderr);
  const ps = (x.json && x.json.projects) || [];
  const rp = ps.find((p) => p.repo && p.sessions.some((s) => s.id === 's-repo')) || {};
  const both = ps.filter((p) => p.repo_name === 'repo').flatMap((p) => p.commits);
  check('복제 저장소의 같은 커밋은 한 번만', both.length === 4 && new Set(both.map((c) => c.subject)).size === 4 && both.every((c) => !('full' in c)), JSON.stringify(both));
  const subjects = (rp.commits || []).map((c) => c.subject);
  check('그날 본인 커밋 3건 (stash 제외)', JSON.stringify(subjects) === JSON.stringify(['오늘 첫 커밋', '오늘 둘째 커밋', '리베이스 커밋']), JSON.stringify(rp.commits));
  check('커밋 시각은 현지 HH:MM', rp.commits && rp.commits[0] && rp.commits[0].time === '09:00' && rp.commits[2].time === '13:00', JSON.stringify(rp.commits));
  check('다른 author·전날·머지 커밋 없음', !subjects.some((s) => /다른 사람|전날|머지/.test(s)));
  check('worktree 세션을 원 저장소와 한 프로젝트로', rp.repo_name === 'repo' && rp.sessions && rp.sessions.length === (hasLink ? 4 : 3)
    && rp.worktrees.length === (hasLink ? 3 : 2) && ps.filter((p) => p.repo_name === 'repo-wt').length === 0, JSON.stringify(rp.worktrees));
  const gone = ps.find((p) => p.cwd === path.join(tmp, 'deleted-dir'));
  check('없는 폴더 → repo: null', gone && gone.repo === null && gone.commits.length === 0);
  const ne = ps.find((p) => p.repo && path.basename(p.repo) === 'noemail');
  check('user.email 없음 → commits_note', ne && ne.commits_note === 'user.email 없음' && ne.commits.length === 0, JSON.stringify(ne));
  const plans = rp.plans || [];
  const planBy = (n) => plans.find((p) => p.path.endsWith(n)) || {};
  const pl = planBy('100000_x.md');
  const lp = planBy('110000_later.md');
  check('뒤에 고친 계획서는 그날까지의 커밋에서', lp.status === '진행' && lp.progress === '50% (1/2)' && lp.as_of === '2026-12-14T20:00:00+09:00', JSON.stringify(lp));
  const up = planBy('120000_unknown.md');
  check('그날 상태를 모르면 null', up.title === '뒤에 고친 계획' && up.status === null && up.progress === null && up.open.length === 0 && up.as_of === null, JSON.stringify(up));
  check('작업계획서 상태·진행률', plans.length === 3 && pl.as_of === 'file' && pl.title === '시험 계획' && pl.status === '진행' && pl.progress === '33% (1/3)', JSON.stringify(plans));
  check('작업계획서 미완료 항목', pl.open && pl.open.length === 3 && pl.open[0] === '- [~] 1.2 진행 중 항목'
    && Array.from(pl.open[2]).length === 120 && pl.open[2].endsWith('…'), JSON.stringify(pl.open));
  check('_results.md·없는 계획서 제외', !plans.some((p) => /results|gone/.test(p.path)));
}

console.log(`\n통과 ${pass} · 실패 ${failCount}`);
process.exitCode = failCount ? 1 : 0;
