// worktree 大文件去重：把 <wt>/document/部分原生资料 换成指向主检出目录的 junction
// 用法: node swap-junction.cjs <worktree名> [...]
// 只做「改名 + 建 junction + 验证」，不删除 .old。失败会自动回滚。
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const REPO = 'D:/project/DE';
const TARGET = REPO + '/document/软件资料/原厂资料';
const ROOT = 'C:/Users/yyy/orca/workspaces/DE';
const REL = 'document/部分原生资料';

// 已知仅行尾不同（LF vs CRLF）的文件，大小差异是预期的
const CRLF_EXPECTED = new Set([
  'moog 镜像/SMC/pxelinux.cfg/default',
  'moog 镜像/SMC-H1/pxelinux.cfg/default',
  'moog 镜像/SMC-M4/pxelinux.cfg/default',
  'Moog/AeroTEST/Bootmodules/SMC/pxelinux.cfg/default',
  'Moog/AeroTEST/Bootmodules/SMC-H1/pxelinux.cfg/default',
  'Moog/AeroTEST/Bootmodules/SMC-M4/pxelinux.cfg/default',
  'moog 镜像/RTFE/pxelinux.cfg/default',
  'Moog/AeroTEST/Bootmodules/RTFE/pxelinux.cfg/default',
  'Moog/AeroTEST/Bootmodules/drift.10.30.205.197',
  'Moog/AeroTEST/Bootmodules/drift.10.30.208.220',
  'Moog/AeroTEST/Bootmodules/drift.10.30.208.224',
  'Moog/AeroTEST/DhcpServer/clients.ini',
]);

function lstatSafe(p) { try { return fs.lstatSync(p); } catch { return null; } }

function walk(dir) {
  const out = new Map();
  (function rec(d, rel) {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const r = rel ? rel + '/' + e.name : e.name;
      const full = path.join(d, e.name);
      const st = fs.lstatSync(full);
      if (st.isSymbolicLink()) { out.set(r, { link: true }); continue; }
      if (st.isDirectory()) rec(full, r);
      else out.set(r, { size: st.size });
    }
  })(dir, '');
  return out;
}

function sha1(file) {
  const h = crypto.createHash('sha1');
  const fd = fs.openSync(file, 'r');
  const buf = Buffer.alloc(1 << 22);
  try {
    let n;
    while ((n = fs.readSync(fd, buf, 0, buf.length, null)) > 0) h.update(buf.subarray(0, n));
  } finally { fs.closeSync(fd); }
  return h.digest('hex');
}

let failed = false;
for (const name of process.argv.slice(2)) {
  const wt = ROOT + '/' + name;
  const dir = wt + '/' + REL;
  const old = dir + '.old';
  console.log('==================== ' + name + ' ====================');

  const cur = lstatSafe(dir);
  if (!cur) { console.log('  !! 源目录不存在，跳过'); failed = true; continue; }
  if (cur.isSymbolicLink()) { console.log('  已经是链接，跳过'); continue; }
  if (lstatSafe(old)) { console.log('  !! .old 已存在，停止（需人工确认）'); failed = true; continue; }

  fs.renameSync(dir, old);
  console.log('  [1] 改名完成:  部分原生资料 -> 部分原生资料.old');

  try {
    fs.symlinkSync(TARGET, dir, 'junction');
  } catch (e) {
    fs.renameSync(old, dir);
    console.log('  !! 建 junction 失败，已回滚为普通目录: ' + e.message);
    failed = true; continue;
  }
  const lst = fs.lstatSync(dir);
  console.log('  [2] junction 已建:  是链接=' + lst.isSymbolicLink() + '  -> ' + fs.readlinkSync(dir));

  // 读文件穿透验证
  const probeFile = path.join(dir, 'Moog/AeroTEST/DhcpServer/dhcptrc.txt');
  const viaLinkOk = fs.existsSync(probeFile);
  console.log('  [3] 通过链接读取文件: ' + (viaLinkOk ? 'OK' : '失败 !'));

  // 内容比对：链接内容(main) vs .old(worktree 旧副本)
  const newSide = walk(dir), oldSide = walk(old);
  console.log('  [4] 链接侧 ' + newSide.size + ' 个文件 / 旧副本 ' + oldSide.size + ' 个文件');

  const oldOnly = [...oldSide.keys()].filter(k => !newSide.has(k));
  console.log('      旧副本独有（会因替换而消失）: ' + oldOnly.length + ' 个 ' +
    (oldOnly.length ? '❌ ' + JSON.stringify(oldOnly.slice(0, 5)) : '✅'));
  if (oldOnly.length) failed = true;

  const sizeDiff = [];
  for (const [k, v] of oldSide) {
    const n = newSide.get(k);
    if (n && n.size !== undefined && n.size !== v.size) sizeDiff.push([k, n.size, v.size]);
  }
  const unexpected = sizeDiff.filter(([k]) => !CRLF_EXPECTED.has(k));
  console.log('      大小不同: ' + sizeDiff.length + ' 个（预期 12 个行尾差异）' +
    (unexpected.length ? ' ❌ 非预期: ' + JSON.stringify(unexpected) : ' ✅ 全部是已知的行尾差异'));
  if (unexpected.length) failed = true;

  // 大文件 sha1 抽查
  for (const f of ['Moog/AeroTEST/Bootmodules/RTFE/RTFE.iso', 'testexplorer-x-none']) {
    const a = path.join(dir, f), b = path.join(old, f);
    if (fs.existsSync(a)) {
      const h1 = sha1(a), h2 = sha1(b);
      console.log('      sha1 抽查 ' + f + ' (' + Math.round(fs.statSync(a).size / 1048576) + ' MB): ' +
        (h1 === h2 ? '一致 ✅ ' + h1.slice(0, 12) : '不一致 ❌'));
      if (h1 !== h2) failed = true;
    }
  }
}
console.log('\n结果: ' + (failed ? '❌ 有需要人工处理的问题' : '✅ 全部通过'));
process.exit(failed ? 1 : 0);
