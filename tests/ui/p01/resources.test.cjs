'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const Resources = require('../../../ui/demo/p01/resources.js');

test('English ordinary and critical keys both use an available built-in Chinese fallback', () => {
  const isolated={ 'zh-CN':{ 'step.201':'选择测试' }, 'en-US':{} };
  const ordinary=Resources.resolve('en-US','step.201',{resources:isolated});
  const critical=Resources.resolve('en-US','step.201',{critical:true,resources:isolated});
  assert.equal(ordinary.value,Resources.resources['zh-CN']['step.201']);
  assert.equal(ordinary.missing,false);
  assert.equal(critical.value,'选择测试');
  assert.equal(critical.missing,false);
  assert.equal(critical.blocked,false);
});

test('critical key is blocked only when both selected and base locales lack a usable message', () => {
  const isolated={ 'zh-CN':{}, 'en-US':{} };
  const ordinary=Resources.resolve('en-US','reason.missing',{resources:isolated});
  const critical=Resources.resolve('en-US','reason.missing',{critical:true,resources:isolated});
  assert.equal(ordinary.missing,true);
  assert.equal(ordinary.blocked,false);
  assert.equal(critical.missing,true);
  assert.equal(critical.blocked,true);
});

test('resource interpolation preserves identifiers and source strings', () => {
  const result=Resources.resolve('en-US','canvas.objectBody',{params:{name:'TEST-DEMO-01/中文'}});
  assert.match(result.value,/TEST-DEMO-01\/中文/);
});

test('resource table contains the translated workflow identifiers and ten scenario labels', () => {
  for(const locale of ['zh-CN','en-US']){
    for(const id of [201,202,203,204,205,206,207,208,209,210]) assert.ok(Resources.resources[locale][`step.${id}`]);
    for(const id of ['OFFLINE','EMPTY','CONNECTING','READY','STALE','ALERT','LOADING','ERROR','TIMEOUT','LONG']) assert.ok(Resources.resources[locale][`scenario.${id.toLowerCase()}`]);
  }
});

test('every static text, aria-label and title key in the page has both locale resources', () => {
  const html=fs.readFileSync(path.join(__dirname,'../../../ui/demo/p01/index.html'),'utf8');
  const keys=[...html.matchAll(/data-i18n(?:-aria|-title)?="([^"]+)"/g)].map((match)=>match[1]);
  for(const locale of ['zh-CN','en-US']) for(const key of keys) assert.ok(Resources.resources[locale][key],`${locale} missing ${key}`);
});

test('dynamic labels are translated with matching parameters and preserve object names', () => {
  const keys=['aria.menu','aria.toolbar','aria.context','aria.workspace','aria.objects','locale.short','object.collapse','object.expand','object.label','object.full','object.fullLabel','action.loadUnavailable','reason.split','result.open','result.title','result.close','result.sample','result.next'];
  for(const key of keys){
    const values=['zh-CN','en-US'].map(locale=>Resources.resources[locale][key]);
    assert.ok(values.every(Boolean),key);
    assert.deepEqual([...values[0].matchAll(/\{(\w+)\}/g)].map(x=>x[1]).sort(),[...values[1].matchAll(/\{(\w+)\}/g)].map(x=>x[1]).sort(),key);
  }
  const name='RIG-技术ID/原始对象名';
  assert.equal(Resources.resolve('zh-CN','object.collapse',{params:{name}}).value,`折叠 ${name}`);
  assert.equal(Resources.resolve('en-US','object.expand',{params:{name}}).value,`Expand ${name}`);
  const isolated=structuredClone(Resources.resources);
  delete isolated['en-US']['object.collapse'];
  assert.equal(Resources.resolve('en-US','object.collapse',{params:{name},resources:isolated}).value,`折叠 ${name}`);
  delete isolated['zh-CN']['object.collapse'];
  assert.equal(Resources.resolve('en-US','object.collapse',{resources:isolated}).value,'⟦object.collapse⟧');
  for(const locale of ['zh-CN','en-US']) delete isolated[locale]['result.sample'];
  assert.equal(Resources.resolve('en-US','result.sample',{resources:isolated,critical:true}).blocked,true);
});

test('dynamic display assignments use resource keys rather than inline bilingual text', () => {
  const source=fs.readFileSync(path.join(__dirname,'../../../ui/demo/p01/app.js'),'utf8');
  assert.doesNotMatch(source,/state\.locale\s*===.*(?:textContent|setAttribute\('aria-label').*\?[^\n]*[\u4e00-\u9fff]/);
  assert.doesNotMatch(source,/\?'Collapse':'Expand'/);
});
