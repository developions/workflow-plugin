// claude -p stream-json 결과에서 마지막 보고, 세션 도구, 도구 호출 순서, 비용을 뽑는다.
// 사용: node tools/flow-test/summarize.js <결과 .jsonl>
'use strict';
const fs = require('fs');
const lines = fs.readFileSync(process.argv[2], 'utf8').split(/\n/).filter(Boolean);
let result = null;
let sessionTools = null;
const tools = [];
const progress = []; // 진행 표시 스크립트(plan-progress.sh)를 부른 셸 호출: { tool, wrapper }
for (const l of lines) {
  let j;
  try { j = JSON.parse(l); } catch { continue; }
  if (j.type === 'system' && j.subtype === 'init' && Array.isArray(j.tools) && !sessionTools) sessionTools = j.tools;
  if (j.type === 'assistant') {
    for (const c of j.message.content) {
      if (c.type !== 'tool_use') continue;
      let t = c.name.replace(/^mcp__plugin_playwright_playwright__/, 'pw:');
      if (c.name === 'Bash' || c.name === 'PowerShell') {
        const cmd = String(c.input.command);
        if (cmd.includes('plan-progress.sh')) progress.push({ tool: c.name, wrapper: cmd.includes('run-bash.ps1') });
        t += ' ' + cmd.slice(0, 100).replace(/\n/g, ' ');
      }
      if (c.name === 'Agent') t += ' ' + String(c.input.description || '');
      if (c.name === 'Skill') t += ' ' + String(c.input.skill || '');
      tools.push(t);
    }
  }
  if (j.type === 'result') result = j;
}
console.log(result ? result.result : '(결과 없음)');
console.log('\n---- 세션 도구 ----');
if (sessionTools) {
  const has = (n) => (sessionTools.includes(n) ? '있음' : '없음');
  console.log(`Bash ${has('Bash')} · PowerShell ${has('PowerShell')} (도구 ${sessionTools.length}개)`);
} else {
  console.log('(세션 첫 줄에 도구 목록 없음)');
}
if (progress.length) {
  const first = progress[0];
  console.log(`진행 표시 스크립트: ${progress.length}회 호출, 첫 시도 ${first.tool}${first.wrapper ? ' + run-bash.ps1' : ' (래퍼 아님)'}`);
}
console.log('\n---- 도구 호출 순서 (메인) ----');
tools.forEach((t, i) => console.log(String(i + 1).padStart(3) + ' ' + t));
if (result) console.log(`\n[비용 $${(result.total_cost_usd || 0).toFixed(2)}, ${result.num_turns}턴]`);
