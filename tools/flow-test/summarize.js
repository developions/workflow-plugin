// claude -p stream-json 결과에서 마지막 보고, 도구 호출 순서, 비용을 뽑는다.
// 사용: node tools/flow-test/summarize.js <결과 .jsonl>
'use strict';
const fs = require('fs');
const lines = fs.readFileSync(process.argv[2], 'utf8').split(/\n/).filter(Boolean);
let result = null;
const tools = [];
for (const l of lines) {
  let j;
  try { j = JSON.parse(l); } catch { continue; }
  if (j.type === 'assistant') {
    for (const c of j.message.content) {
      if (c.type !== 'tool_use') continue;
      let t = c.name.replace(/^mcp__plugin_playwright_playwright__/, 'pw:');
      if (c.name === 'Bash' || c.name === 'PowerShell') t += ' ' + String(c.input.command).slice(0, 100).replace(/\n/g, ' ');
      if (c.name === 'Agent') t += ' ' + String(c.input.description || '');
      if (c.name === 'Skill') t += ' ' + String(c.input.skill || '');
      tools.push(t);
    }
  }
  if (j.type === 'result') result = j;
}
console.log(result ? result.result : '(결과 없음)');
console.log('\n---- 도구 호출 순서 (메인) ----');
tools.forEach((t, i) => console.log(String(i + 1).padStart(3) + ' ' + t));
if (result) console.log(`\n[비용 $${(result.total_cost_usd || 0).toFixed(2)}, ${result.num_turns}턴]`);
