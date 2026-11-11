// 复刻 Orca 的 orca.yaml 解析 + sharedDirectories 校验逻辑
// （逻辑从 Orca 的 app.asar 中提取，函数名保留原文以便对照）
const fs = require('fs');
const YAML = require('C:/Users/yyy/AppData/Local/Programs/orca/resources/node_modules/yaml');

const BS = String.fromCharCode(92);      // 反斜杠，避免源码里出现转义歧义
const P_t = 100;                         // sharedDirectories 条数上限
const Nb = v => (typeof v === 'string' ? v.trim() : '');

// F_t: sharedDirectories 校验器
function F_t(e) {
  if (!Array.isArray(e)) return [];
  const t = new Set();
  for (const n of e.slice(0, P_t)) {
    const s = Nb(n);
    if (!s) continue;
    const r = s.split(BS).join('/').replace(/^\.\//, '').replace(/\/+$/, '');
    const i = r.split('/');
    if (!r || r.startsWith('/') || /^[a-zA-Z]:/.test(r) ||
        i.includes('..') || i.includes('.') || i.includes('') || i.includes('.git')) continue;
    t.add(r);
  }
  return Array.from(t);
}

const FILE = 'D:/project/DE/orca.yaml';
const repo = 'D:/project/DE';
const src = fs.readFileSync(FILE, 'utf8');

const doc = YAML.parseDocument(src, {
  keepSourceTokens: false, logLevel: 'silent', prettyErrors: false, uniqueKeys: true,
});
console.log('1) YAML 解析错误数:', doc.errors.length);
for (const e of doc.errors) console.log('   X', e.message);
if (doc.errors.length) process.exit(1);

const js = doc.toJS({ maxAliasCount: 100 });
const f = js && typeof js.worktree === 'object' && js.worktree !== null ? js.worktree : null;
const raw = f && Array.isArray(f.sharedDirectories) ? f.sharedDirectories : [];
const accepted = f ? F_t(f.sharedDirectories) : [];

console.log('2) 顶层键:', Object.keys(js || {}).join(', ') || '(无)');
console.log('3) worktree 键:', f ? Object.keys(f).join(', ') : '(无)');
console.log('4) sharedDirectories 原始条目数:', raw.length, '/ Orca 校验后接受:', accepted.length);
console.log('5) 逐条校验结果:');
for (const p of accepted) {
  const full = repo + '/' + p;
  const st = fs.statSync(full, { throwIfNoEntry: false });
  const le = fs.lstatSync(full, { throwIfNoEntry: false });
  const okDir = !!(st && st.isDirectory());
  const isLink = !!(le && le.isSymbolicLink());
  console.log('   OK  ' + p);
  console.log('       存在=' + !!st + '  是目录=' + okDir + '  是链接=' + isLink +
              '   (Orca 要求: 存在 && 是目录 && 不是链接)');
  if (!okDir || isLink) console.log('       !! Orca 会在创建 worktree 时跳过这条并告警');
}
const rejected = raw.filter(x => !accepted.includes(Nb(x)));
if (rejected.length) console.log('6) 被拒绝的条目:', JSON.stringify(rejected));
console.log('7) 结论:', accepted.length > 0 && accepted.every(p => {
  const st = fs.statSync(repo + '/' + p, { throwIfNoEntry: false });
  const le = fs.lstatSync(repo + '/' + p, { throwIfNoEntry: false });
  return st && st.isDirectory() && le && !le.isSymbolicLink();
}) ? 'orca.yaml 有效，Orca 会对新建 worktree 建 junction 共享这些目录' : '存在问题');
