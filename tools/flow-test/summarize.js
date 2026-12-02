// claude -p stream-json 결과에서 마지막 보고, 세션 도구, 도구 호출 순서·분류, 비용을 뽑는다.
// 사용: node tools/flow-test/summarize.js <결과 .jsonl>
'use strict';
const fs = require('fs');
const lines = fs.readFileSync(process.argv[2], 'utf8').split(/\n/).filter(Boolean);
let result = null;
let sessionTools = null;
let wallMs = 0; // result 이벤트마다의 duration_ms 합 (백그라운드 알림으로 이어진 구간 포함)
const tools = [];
const progress = []; // 진행 표시 스크립트(plan-progress.sh)·표시 스크립트(plan-mark.sh)를 부른 셸 호출: { tool, wrapper, mark }
// 메인 대화의 도구 호출 분류. 계획서 기록(계획서 Edit·시각 조회·스크립트·다시 읽기)이 코드 작업보다 얼마나 많은지 본다
const kind = { planEdit: 0, codeEdit: 0, date: 0, script: 0, read: 0, other: 0 };
for (const l of lines) {
  let j;
  try { j = JSON.parse(l); } catch { continue; }
  if (j.type === 'system' && j.subtype === 'init' && Array.isArray(j.tools) && !sessionTools) sessionTools = j.tools;
  if (j.type === 'assistant') {
    const sub = !!j.parent_tool_use_id; // agent(usecase-runner 등) 안의 호출. 진행 표시 스크립트 줄에만 센다
    for (const c of j.message.content) {
      if (c.type !== 'tool_use') continue;
      const isShell = c.name === 'Bash' || c.name === 'PowerShell';
      const cmd = isShell ? String(c.input.command) : '';
      const mark = cmd.includes('plan-mark.sh');
      const script = mark || cmd.includes('plan-progress.sh');
      if (script) progress.push({ tool: c.name, wrapper: cmd.includes('run-bash.ps1'), mark });
      if (sub) continue;
      let t = c.name.replace(/^mcp__plugin_playwright_playwright__/, 'pw:');
      if (isShell) {
        if (script) {
          kind.script++;
        } else if (/^\s*(Get-Date|date)\b/.test(cmd)) kind.date++;
        else kind.other++;
        t += ' ' + cmd.slice(0, 100).replace(/\n/g, ' ');
      } else if (c.name === 'Edit' || c.name === 'Write') {
        if (/ai-work[\\/]/.test(String(c.input.file_path))) kind.planEdit++; else kind.codeEdit++;
      } else if (c.name === 'Read') kind.read++;
      else kind.other++;
      if (c.name === 'Agent') t += ' ' + String(c.input.description || '');
      if (c.name === 'Skill') t += ' ' + String(c.input.skill || '');
      tools.push(t);
    }
  }
  if (j.type === 'result') { result = j; wallMs += j.duration_ms || 0; }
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
  const marks = progress.filter((p) => p.mark).length;
  console.log(`진행 표시·표시 스크립트: ${progress.length}회 호출 (plan-mark.sh ${marks}회), 첫 시도 ${first.tool}${first.wrapper ? ' + run-bash.ps1' : ' (래퍼 아님)'}`);
}
console.log('\n---- 도구 호출 분류 (메인) ----');
console.log(`전체 ${tools.length} · 계획서 Edit ${kind.planEdit} · 코드 Edit ${kind.codeEdit} · 시각 조회 ${kind.date} · 진행·표시 스크립트 ${kind.script} · Read ${kind.read} · 그 밖 ${kind.other}`);
console.log('\n---- 도구 호출 순서 (메인) ----');
tools.forEach((t, i) => console.log(String(i + 1).padStart(3) + ' ' + t));
// 비용·턴은 세션 누적값이다. (`cont`로 이은 세션은 앞 실행분이 섞인다) 시간은 이 파일의 result 이벤트 합이다
if (result) console.log(`\n[비용 $${(result.total_cost_usd || 0).toFixed(2)}, ${result.num_turns}턴, 시간 ${(wallMs / 1000).toFixed(0)}초]`);
