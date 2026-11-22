'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const Fixtures = require('../../../ui/demo/p01/fixtures.js');
const State = require('../../../ui/demo/p01/state.js');

test('locale and layout changes preserve the fixed business snapshot and current browsing state', () => {
  let state=State.initialState(Fixtures.fixtures);
  state=State.selectObject(state,'test-demo-b');
  const snapshot=JSON.stringify(state.snapshot);
  state=State.setLocale(state,'en-US');
  state=State.setLayout(state,'B');
  assert.equal(state.locale,'en-US');
  assert.equal(state.layoutVariant,'B');
  assert.equal(state.currentPageId,'UIV-201');
  assert.equal(state.selectedObjectId,'test-demo-b');
  assert.equal(JSON.stringify(state.snapshot),snapshot);
});

test('navigation obeys fixture availability even when the scenario is online', () => {
  const state=State.switchScenario(State.initialState(Fixtures.fixtures),'DEMO-READY',Fixtures.fixtures);
  const blocked=State.navigate(state,'UIV-203');
  assert.equal(blocked.accepted,false);
  assert.equal(blocked.state.currentPageId,'UIV-201');
  assert.equal(blocked.reasonKey,'step.reason.203');
  const allowed=State.navigate(state,'UIV-202');
  assert.equal(allowed.accepted,true);
  assert.equal(allowed.state.currentPageId,'UIV-202');
  assert.equal(allowed.state.snapshot.run,'Ready');
});

test('missing critical page resources block only that local navigation and expose the missing key', () => {
  const state=State.switchScenario(State.initialState(Fixtures.fixtures),'DEMO-READY',Fixtures.fixtures);
  const result=State.navigate(state,'UIV-202',(key)=>({blocked:key==='step.202'}));
  assert.equal(result.accepted,false);
  assert.equal(result.reasonKey,'reason.resource');
  assert.equal(result.missingKey,'step.202');
  assert.equal(result.state.currentPageId,'UIV-201');
  assert.equal(result.state.snapshot.connection,'Online');
});

test('marking a severe alert read changes only its unread flag', () => {
  let state=State.switchScenario(State.initialState(Fixtures.fixtures),'DEMO-ALERT',Fixtures.fixtures);
  const facts=JSON.stringify(state.snapshot.alerts);
  assert.deepEqual(state.unreadAlertIds,['DEMO.ALERT.001']);
  state=State.markAlertRead(state);
  assert.deepEqual(state.unreadAlertIds,[]);
  assert.equal(JSON.stringify(state.snapshot.alerts),facts);
  assert.equal(state.snapshot.run,'Failsafe');
});

test('the fixed alert review sample supports both required pages without deriving availability from status', () => {
  let state=State.switchScenario(State.initialState(Fixtures.fixtures),'DEMO-ALERT',Fixtures.fixtures);
  const snapshot=JSON.stringify(state.snapshot);
  const alertFacts=JSON.stringify(state.snapshot.alerts);
  assert.equal(state.snapshot.connection,'Disconnected');
  assert.equal(state.snapshot.run,'Failsafe');
  assert.equal(state.snapshot.freshness,'Stale');
  assert.equal(state.snapshot.alerts[0].level,'Severe');
  assert.equal(state.snapshot.alerts[0].failsafe,true);

  for (const pageId of ['UIV-201','UIV-202']) {
    const result=State.navigate(state,pageId);
    assert.equal(result.accepted,true,`${pageId} is available in the fixed alert-review sample`);
    state=result.state;
    assert.equal(JSON.stringify(state.snapshot.alerts),alertFacts,'navigation preserves the same alert fact');
  }
  for (const step of Fixtures.steps.filter(({id})=>!['UIV-201','UIV-202'].includes(id))) {
    assert.equal(State.getAvailability(state,step.id).available,false,`${step.id} remains unavailable in the fixed sample`);
  }
  const blocked=State.navigate(state,'UIV-203');
  assert.equal(blocked.accepted,false,'a page disabled by the fixture cannot be activated');

  state=State.markAlertRead(state);
  assert.deepEqual(state.unreadAlertIds,[]);
  assert.equal(JSON.stringify(state.snapshot),snapshot,'acknowledgment changes only local read state');
  assert.equal(state.snapshot.connection,'Disconnected');
  assert.equal(state.snapshot.run,'Failsafe');
  assert.equal(state.snapshot.alerts[0].level,'Severe');
  assert.equal(state.snapshot.alerts[0].failsafe,true);
});

test('cancelled or reset local tasks cannot overwrite a newer fixed snapshot', () => {
  let state=State.switchScenario(State.initialState(Fixtures.fixtures),'DEMO-LOADING',Fixtures.fixtures);
  const taskId='demo-task'; const generation=state.taskGeneration;
  state=State.beginTask(state,taskId);
  state=State.cancelTask(state);
  const cancelled=state;
  state=State.finishTask(state,taskId,generation,'complete');
  assert.equal(state,cancelled);
  state=State.switchScenario(state,'DEMO-OFFLINE',Fixtures.fixtures);
  const offline=state;
  state=State.finishTask(state,taskId,generation,'complete');
  assert.equal(state,offline);
  assert.equal(state.scenarioId,'DEMO-OFFLINE');
  assert.equal(state.snapshot.connection,'Offline');
});

test('switching scenario resets its browsing/page/task state but preserves review preferences', () => {
  let state=State.initialState(Fixtures.fixtures);
  state=State.setLocale(state,'en-US');
  state=State.setLayout(state,'B');
  state=State.selectObject(state,'test-demo-b');
  state=State.navigate(state,'UIV-201').state;
  state=State.switchScenario(state,'DEMO-EMPTY',Fixtures.fixtures);
  assert.equal(state.selectedObjectId,null);
  assert.equal(state.currentPageId,'UIV-201');
  assert.equal(state.locale,'en-US');
  assert.equal(state.layoutVariant,'B');
  assert.equal(state.taskId,null);
  assert.deepEqual(state.snapshot.objects,[]);
});

test('opening compact details changes only the review disclosure state', () => {
  let state=State.initialState(Fixtures.fixtures);
  state=State.setLayout(state,'A');
  const snapshot=JSON.stringify(state.snapshot);
  state=State.setDetailsOpen(state,true);
  assert.equal(state.detailsOpen,true);
  assert.equal(state.locale,'zh-CN');
  assert.equal(JSON.stringify(state.snapshot),snapshot);
  state=State.setDetailsOpen(state,false);
  assert.equal(state.detailsOpen,false);
  assert.equal(JSON.stringify(state.snapshot),snapshot);
});
