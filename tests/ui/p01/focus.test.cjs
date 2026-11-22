'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const { spawn } = require('node:child_process');
const { pathToFileURL } = require('node:url');

const repoRoot = path.resolve(__dirname, '../../..');
const appUrl = `${pathToFileURL(path.join(repoRoot, 'ui/demo/p01/index.html')).href}?scenario=DEMO-ALERT`;
const browserPath = [
  process.env.P01_EDGE_PATH,
  process.env['ProgramFiles(x86)'] && path.join(process.env['ProgramFiles(x86)'], 'Microsoft/Edge/Application/msedge.exe'),
  process.env.ProgramFiles && path.join(process.env.ProgramFiles, 'Microsoft/Edge/Application/msedge.exe')
].filter(Boolean).find((candidate) => require('node:fs').existsSync(candidate));

class DevTools {
  constructor(url) {
    this.socket = new WebSocket(url);
    this.sequence = 0;
    this.pending = new Map();
  }

  async connect() {
    await new Promise((resolve, reject) => {
      this.socket.addEventListener('open', resolve, { once: true });
      this.socket.addEventListener('error', reject, { once: true });
    });
    this.socket.addEventListener('message', ({ data }) => {
      const message = JSON.parse(data);
      if (!message.id || !this.pending.has(message.id)) return;
      const { resolve, reject } = this.pending.get(message.id);
      this.pending.delete(message.id);
      if (message.error) reject(new Error(message.error.message));
      else resolve(message.result);
    });
  }

  send(method, params = {}) {
    const id = ++this.sequence;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.socket.send(JSON.stringify({ id, method, params }));
    });
  }

  async evaluate(expression) {
    const response = await this.send('Runtime.evaluate', { expression, returnByValue: true, userGesture: true });
    if (response.exceptionDetails) throw new Error(response.exceptionDetails.text);
    return response.result.value;
  }

  async click(selector) {
    const point = await this.evaluate(`(()=>{const e=document.querySelector(${JSON.stringify(selector)});if(!e)throw Error('missing '+${JSON.stringify(selector)});e.scrollIntoView({block:'nearest'});const r=e.getBoundingClientRect();return{x:r.x+r.width/2,y:r.y+r.height/2,disabled:e.disabled||e.getAttribute('aria-disabled')==='true'}})()`);
    assert.equal(point.disabled, false, `${selector} should be available for the interaction`);
    for (const type of ['mouseMoved', 'mousePressed', 'mouseReleased']) {
      await this.send('Input.dispatchMouseEvent', {
        type,
        x: point.x,
        y: point.y,
        button: type === 'mouseMoved' ? 'none' : 'left',
        clickCount: 1
      });
    }
  }

  async pressEscape() {
    for (const type of ['keyDown', 'keyUp']) {
      await this.send('Input.dispatchKeyEvent', { type, key: 'Escape', code: 'Escape', windowsVirtualKeyCode: 27 });
    }
  }

  async pressKey(key, code, windowsVirtualKeyCode, text) {
    await this.send('Input.dispatchKeyEvent', { type: 'keyDown', key, code, windowsVirtualKeyCode, ...(text ? { text, unmodifiedText: text } : {}) });
    await this.send('Input.dispatchKeyEvent', { type: 'keyUp', key, code, windowsVirtualKeyCode });
  }

  close() { this.socket.close(); }
}

async function waitForDevTools(portFile, child) {
  const deadline = Date.now() + 10000;
  while (Date.now() < deadline) {
    if (child.exitCode !== null) throw new Error(`Edge exited before DevTools became ready (code ${child.exitCode})`);
    try {
      const [port] = (await fs.readFile(portFile, 'utf8')).trim().split(/\r?\n/);
      if (port) return port;
    } catch {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('Timed out waiting for Edge DevToolsActivePort');
}

test('P01 workflow, alert returns, layout focus, localized navigation and timeout notes', {
  skip: browserPath ? false : 'Microsoft Edge not found; set P01_EDGE_PATH to run the browser interaction regression'
}, async () => {
  assert.equal(require('node:fs').existsSync(path.join(repoRoot, 'ui/demo/p01/index.html')), true, 'repoRoot must resolve to the UI worktree');
  await fs.mkdir(path.join(repoRoot, 'tmp'), { recursive: true });
  const profile = await fs.mkdtemp(path.join(repoRoot, 'tmp/p01-focus-edge-'));
  const portFile = path.join(profile, 'DevToolsActivePort');
  const child = spawn(browserPath, [
    '--inprivate', '--new-window', '--window-size=1920,1080', '--no-first-run', '--no-default-browser-check', '--no-proxy-server',
    '--allow-file-access-from-files',
    '--remote-debugging-port=0', `--user-data-dir=${profile}`, appUrl
  ], { stdio: 'ignore', windowsHide: false });
  let devtools;

  try {
    const port = await waitForDevTools(portFile, child);
    const endpoint = `http://127.0.0.1:${port}`;
    const targets = await (await fetch(`${endpoint}/json/list`)).json();
    const target = targets.find((candidate) => candidate.type === 'page' && candidate.url === appUrl);
    assert.ok(target, 'use the file page launched in the isolated InPrivate window');
    devtools = new DevTools(target.webSocketDebuggerUrl);
    await devtools.connect();
    await devtools.send('Page.enable');
    await devtools.send('Runtime.enable');
    await devtools.send('Emulation.setDeviceMetricsOverride', { width: 1920, height: 1080, deviceScaleFactor: 1, mobile: false });
    await devtools.send('Page.navigate', { url: appUrl });

    let loaded = false;
    for (let attempt = 0; attempt < 100; attempt++) {
      try {
        loaded = await devtools.evaluate("!!document.querySelector('#scenario-select option')");
        if (loaded) break;
      } catch {}
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    assert.equal(loaded, true, 'the local P01 demo should load in Edge');
    assert.equal(await devtools.evaluate("document.querySelector('#scenario-select').value"), 'DEMO-ALERT');

    // Start at the document and reach the steps using actual Tab input, never focus().
    await devtools.evaluate("window.P01Demo.switchScenario('DEMO-READY')");
    for (let attempt = 0; attempt < 50; attempt++) {
      await devtools.pressKey('Tab', 'Tab', 9);
      if (await devtools.evaluate("document.activeElement.dataset.pageId === 'UIV-201'")) break;
    }
    assert.equal(await devtools.evaluate('document.activeElement.dataset.pageId'), 'UIV-201');
    const readySnapshot = await devtools.evaluate('window.P01Demo.getState().snapshot');
    for (const pageId of ['UIV-201', 'UIV-202']) {
      await devtools.pressKey('Enter', 'Enter', 13, '\r');
      assert.deepEqual(await devtools.evaluate("({page:window.P01Demo.getState().currentPageId,focus:document.activeElement.dataset.pageId,visible:document.activeElement.matches(':focus-visible')})"), {
        page: pageId, focus: pageId, visible: true
      }, `${pageId}: activation retains visible focus on the current step`);
      await devtools.pressKey('Tab', 'Tab', 9);
      assert.equal(await devtools.evaluate('document.activeElement.dataset.pageId'), pageId === 'UIV-201' ? 'UIV-202' : 'UIV-203', 'Tab continues at the following step');
    }
    await devtools.pressKey('Enter', 'Enter', 13, '\r');
    assert.deepEqual(await devtools.evaluate("({page:window.P01Demo.getState().currentPageId,focus:document.activeElement.dataset.pageId,visible:document.activeElement.matches(':focus-visible'),reason:document.querySelector('#availability-reason').textContent.length>0})"), {
      page: 'UIV-202', focus: 'UIV-203', visible: true, reason: true
    }, 'a blocked step keeps focus, shows its reason and does not navigate');
    assert.deepEqual(await devtools.evaluate('window.P01Demo.getState().snapshot'), readySnapshot);

    // A/S must keep summary and alert visible while only content scrolls.
    await devtools.evaluate("window.P01Demo.switchScenario('DEMO-ALERT')");
    for (const height of [720, 1024]) {
      let width = 1280;
      for (let attempt = 0; attempt < 4; attempt++) {
        await devtools.send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1, mobile: false });
        await new Promise((resolve) => setTimeout(resolve, 80));
        const clientWidth = await devtools.evaluate('document.documentElement.clientWidth');
        if (clientWidth === 1280) break;
        width += 1280 - clientWidth;
      }
      assert.equal(await devtools.evaluate('document.documentElement.clientWidth'), 1280, 'verify CSS client width after scrollbar changes');
      assert.equal(await devtools.evaluate("document.querySelector('#app').dataset.band"), 'S');
      const geometry = "(()=>{const selectors=['#alert-open','.danger-actions',...Array.from({length:3},(_,i)=>'.status-row:nth-child('+(i+1)+')')];return selectors.map(s=>{const r=document.querySelector(s).getBoundingClientRect();return {x:r.x,y:r.y,right:r.right,bottom:r.bottom}})})()";
      const before = await devtools.evaluate(geometry);
      assert.ok(before.every((r) => r.right > r.x && r.bottom > r.y && r.x >= 0 && r.y >= 0 && r.right <= 1280 && r.bottom <= height), 'key summary/alert/Stop/Shutdown are inside the client area');
      await devtools.evaluate("document.querySelector('.flow-panel').scrollTop=10000");
      const scroll = await devtools.evaluate("(()=>{const e=document.querySelector('.flow-panel');return {top:e.scrollTop,height:e.clientHeight,content:e.scrollHeight,band:document.querySelector('#app').dataset.band}})()");
      assert.ok(scroll.top > 0 || scroll.content <= scroll.height, `content scrolls when necessary at ${height}px: ${JSON.stringify(scroll)}`);
      assert.deepEqual(await devtools.evaluate(geometry), before, 'summary stays fixed after content scrolling');
      assert.equal(await devtools.evaluate('document.documentElement.scrollWidth'), 1280);
      await devtools.click('#details-open');
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'details-close');
      await devtools.pressEscape();
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'details-open');
      assert.equal(await devtools.evaluate('window.P01Demo.getState().detailsOpen'), false);
      assert.ok(await devtools.evaluate("['.step-name','.tree-name','.full-name','#alert-open strong','.text-link','.detail-toggle'].every(s=>[...document.querySelectorAll(s)].every(e=>parseFloat(getComputedStyle(e).fontSize)>=14))"));
    }
    await devtools.send('Emulation.setDeviceMetricsOverride', { width: 1920, height: 1080, deviceScaleFactor: 1, mobile: false });
    await new Promise((resolve) => setTimeout(resolve, 80));

    for (const pageId of ['UIV-201', 'UIV-202']) {
      await devtools.evaluate("window.P01Demo.switchScenario('DEMO-ALERT')");
      await devtools.click(`.step-button[data-page-id="${pageId}"]`);
      const snapshotBefore = await devtools.evaluate('window.P01Demo.getState().snapshot');
      await devtools.click('#alert-open');
      assert.deepEqual(await devtools.evaluate("({open:document.querySelector('#alert-dialog').open,focus:document.activeElement.id})"), {
        open: true,
        focus: 'dialog-close'
      }, `${pageId}: alert opens with focus inside the dialog`);

      await devtools.click('#mark-read');
      assert.deepEqual(await devtools.evaluate("({open:document.querySelector('#alert-dialog').open,focus:document.activeElement.id,inside:document.querySelector('#alert-dialog').contains(document.activeElement),unread:document.querySelector('#alert-count').textContent,level:document.querySelector('#alert-facts').innerText,run:document.querySelector('#status-rows').innerText})"), {
        open: true,
        focus: 'dialog-close',
        inside: true,
        unread: '无未读模拟告警',
        level: '级别\nFailsafe · Severe\n原始文本\nFailsafe active: simulated pressure threshold exceeded. No device is connected.\n来源\n固定演示来源 · MOCK-SAFETY-01\n来源时间\n2026-11-13 09:30:00（固定样本时间）\n已读\nDEMO.ALERT.001\n此为虚构文本样本，不表示真实设备、安全联锁或实测事件。\n此为虚构文本样本，不表示真实设备、安全联锁或实测事件。\n运行状态仍为 Failsafe（模拟）',
        run: '连接状态\n已断开\nDisconnected\n运行状态\nFailsafe（模拟）\nFailsafe\n数据时效\n过期（模拟）\nStale\n安全观察\n未验证观察\nObserved\n快照来源\n固定告警夹具\nDEMO-ALERT\n模拟时间\nLast simulated snapshot · 08:45:00\nSTALE'
      }, `${pageId}: marking read preserves dialog focus and alert facts`);
      assert.deepEqual(await devtools.evaluate('window.P01Demo.getState().snapshot'), snapshotBefore, `${pageId}: read must not change the fixed facts`);

      await devtools.pressEscape();
      assert.deepEqual(await devtools.evaluate("({open:document.querySelector('#alert-dialog').open,focus:document.activeElement.id,step:document.querySelector('.step-button[aria-current=step]').dataset.pageId})"), {
        open: false,
        focus: 'alert-open',
        step: pageId
      }, `${pageId}: Escape closes the dialog and restores the alert entry focus`);
    }

    async function client(width, height) {
      let deviceWidth = width;
      for (let attempt = 0; attempt < 5; attempt++) {
        await devtools.send('Emulation.setDeviceMetricsOverride', { width: deviceWidth, height, deviceScaleFactor: 1, mobile: false });
        await new Promise((resolve) => setTimeout(resolve, 80));
        const actual = await devtools.evaluate('document.documentElement.clientWidth');
        if (actual === width) return;
        deviceWidth += width - actual;
      }
      assert.fail('CSS client width did not stabilize');
    }
    const key = (value, code, vk) => devtools.pressKey(value, code, vk, value === 'Enter' ? '\r' : undefined);
    const facts = () => devtools.evaluate('({snapshot:window.P01Demo.getState().snapshot,page:window.P01Demo.getState().currentPageId,selected:window.P01Demo.getState().selectedObjectId})');
    for (const locale of ['zh-CN', 'en-US']) {
      if (await devtools.evaluate('document.documentElement.lang') !== locale) await devtools.click('#locale-toggle');
      await devtools.evaluate("window.P01Demo.switchScenario('DEMO-ALERT')");
      await client(1920, 1080);
      assert.equal(await devtools.evaluate("getComputedStyle(document.querySelector('.object-panel')).backgroundColor"), 'rgb(48, 67, 82)');
      assert.equal(await devtools.evaluate("getComputedStyle(document.querySelector('.step-list')).backgroundColor"), 'rgb(48, 67, 82)');
      assert.equal(await devtools.evaluate("document.querySelector('.tree-toggle').getAttribute('aria-label')"), `${locale === 'zh-CN' ? '折叠' : 'Collapse'} RIG-DEMO-01`);
      const stable = await facts();
      await devtools.click('[data-menu="view"] .menu-trigger');
      await key('Enter', 'Enter', 13);
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'dialog-close');
      await devtools.pressEscape();
      assert.ok(await devtools.evaluate('document.activeElement.matches("[data-menu=view] .menu-trigger")'));
      await key('Tab', 'Tab', 9);
      assert.ok(await devtools.evaluate('document.activeElement.matches("[data-menu=tools] .menu-trigger")'));
      for (const trigger of ['#alert-open', '#messages-open']) {
        await devtools.click(trigger);
        await devtools.pressEscape();
        assert.ok(await devtools.evaluate(`document.activeElement.matches('${trigger}')`));
      }
      await devtools.click('[data-menu="view"] .menu-trigger');
      await devtools.click('[data-menu="view"] .menu-item:nth-child(2)');
      const statusBar = await devtools.evaluate('window.P01Demo.getState().statusBarVisible');
      await devtools.click('[data-menu="view"] .menu-trigger');
      await key('ArrowDown', 'ArrowDown', 40);
      await key('ArrowDown', 'ArrowDown', 40);
      await key('Enter', 'Enter', 13);
      assert.equal(await devtools.evaluate('window.P01Demo.getState().statusBarVisible'), statusBar);
      assert.ok(await devtools.evaluate('document.querySelector("[data-menu=view] .menu-item:nth-child(3)").getAttribute("aria-disabled")==="true"'));
      assert.ok(await devtools.evaluate('document.querySelector("#toast-region").textContent.length>0'));
      assert.deepEqual(await facts(), stable);

      await client(1280, 720);
      await devtools.click('#details-open');
      await client(1600, 900);
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'alert-open', 'wide layout uses the visible alert entry, not hidden details controls');
      await client(1360, 900);
      await devtools.click('#details-close');
      await devtools.click('#details-open');
      await devtools.evaluate("(()=>{const e=document.querySelector('#layout-select');e.value='B';e.dispatchEvent(new Event('change',{bubbles:true}));})()");
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'alert-open', 'A to B keeps focus on a visible status control');
      assert.deepEqual(await facts(), stable);

      await devtools.evaluate("window.P01Demo.switchScenario('DEMO-TIMEOUT')");
      const unknown = await facts();
      await devtools.click('#result-open');
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'result-close');
      assert.equal(await devtools.evaluate('window.P01Demo.getState().taskStatus'), 'unknown');
      await devtools.pressEscape();
      assert.equal(await devtools.evaluate('document.activeElement.id'), 'result-open');
      await key('Tab', 'Tab', 9);
      assert.ok(await devtools.evaluate('document.activeElement.matches(".page-actions .secondary-button")'));
      assert.deepEqual(await facts(), unknown);
      await key('Enter', 'Enter', 13);
      assert.equal(await devtools.evaluate('window.P01Demo.getState().scenarioId'), 'DEMO-OFFLINE');
      // Start the next locale in A, preserving the original fixture semantics.
      await devtools.evaluate("(()=>{const e=document.querySelector('#layout-select');e.value='A';e.dispatchEvent(new Event('change',{bubbles:true}));})()");
    }

    // BUG-015: switching compact/wide layouts must not leave the band based on
    // the client width from before a page scrollbar appeared or disappeared.
    await devtools.evaluate("window.P01Demo.switchScenario('DEMO-READY')");
    await client(1920, 1080);
    await devtools.click('[data-object-id="test-demo-b"] .tree-node');
    await devtools.click('.step-button[data-page-id="UIV-202"]');
    if (!await devtools.evaluate('document.querySelector("#long-copy-toggle").checked')) await devtools.click('#long-copy-toggle');
    const boundaryFacts = await facts();
    const widths = [1279, 1280, 1359, 1360, 1599, 1600, 1920, 1600, 1599, 1360, 1359, 1280, 1279];
    for (const locale of ['zh-CN', 'en-US']) {
      if (await devtools.evaluate('document.documentElement.lang') !== locale) await devtools.click('#locale-toggle');
      for (const layout of ['A', 'B']) {
        await devtools.evaluate(`(()=>{const e=document.querySelector('#layout-select');e.value=${JSON.stringify(layout)};e.dispatchEvent(new Event('change',{bubbles:true}));})()`);
        for (const height of [900, 720]) {
          for (const width of widths) {
            await client(width, height);
            for (let sample = 0; sample < 3; sample++) {
              await new Promise((resolve) => setTimeout(resolve, 20));
              const actual = await devtools.evaluate('({width:document.documentElement.clientWidth,band:document.querySelector("#app").dataset.band,scrollWidth:document.documentElement.scrollWidth})');
              const expected = width >= 1600 ? 'L' : width >= 1360 ? 'M' : width >= 1280 ? 'S' : 'XS';
              assert.equal(actual.width, width, `${locale}/${layout}/${width}x${height}: client width remains stable`);
              assert.equal(actual.band, expected, `${locale}/${layout}/${width}x${height}: band matches the resulting client width (${JSON.stringify(actual)})`);
              assert.ok(actual.scrollWidth <= width, `${locale}/${layout}/${width}x${height}: no horizontal page overflow`);
            }
            assert.deepEqual(await facts(), boundaryFacts, 'breakpoint changes preserve the page, selection and fixed facts');
          }
        }
      }
    }
  } finally {
    if (devtools) {
      await devtools.send('Browser.close').catch(() => {});
      devtools.close();
    }
    if (child.exitCode === null) {
      child.kill();
      await new Promise((resolve) => child.once('exit', resolve));
    }
    // Retain the isolated browser cache under ignored tmp/ for local diagnosis.
  }
});
