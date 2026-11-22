(function (root) {
  'use strict';
  const steps = [201,202,203,204,205,206,207,208,209,210].map((id) => ({ id: `UIV-${id}`, number: String(id).slice(1), resourceKey: `step.${id}`, reasonKey: `step.reason.${id}` }));
  const baseObjects = [
    { id:'rig-demo-01', type:'Rig', name:'RIG-DEMO-01', parentId:null, children:['config-demo-01'] },
    { id:'config-demo-01', type:'Configuration', name:'CFG-DEMO-01', parentId:'rig-demo-01', children:['test-demo-a','test-demo-b'] },
    { id:'test-demo-a', type:'Test', name:'TEST-DEMO-STATIC', parentId:'config-demo-01', children:[] },
    { id:'test-demo-b', type:'Test', name:'TEST-DEMO-DYNAMIC', parentId:'config-demo-01', children:[] }
  ];
  const longObjects = baseObjects.map((item) => item.id === 'test-demo-b' ? { ...item, name:'Dynamic_Test_Configuration_With_An_Intentionally_Long_Bilingual_Review_Name_用于验证较长中英对象名称在窄布局中完整可达' } : item);
  const readyAvailability = Object.fromEntries(steps.map((step) => [step.id, { available: step.id === 'UIV-201' || step.id === 'UIV-202', reasonKey:step.reasonKey }]));
  const offlineAvailability = Object.fromEntries(steps.map((step) => [step.id, { available: step.id === 'UIV-201', reasonKey:step.reasonKey }]));
  const alertReviewAvailability = Object.fromEntries(steps.map((step) => [step.id, { available: step.id === 'UIV-201' || step.id === 'UIV-202', reasonKey:step.reasonKey }]));
  const unavailableAvailability = Object.fromEntries(steps.map((step) => [step.id, { available:false, reasonKey:step.reasonKey }]));
  const noAlert = [];
  const alert = [{ id:'DEMO.ALERT.001', level:'Severe', sourceKey:'alert.fact.source', rawKey:'alert.fact.raw', timeKey:'alert.fact.time', titleKey:'alert.fact.title', reasonKey:'alert.fact.reason', read:false, failsafe:true }];
  const fixtures = {
    'DEMO-OFFLINE': { labelKey:'scenario.offline', messageKey:'demo.offline', sourceKey:'scenario.source.offline', connection:'Offline', run:'Unknown', freshness:'Unavailable', safety:'Observed', objects:baseObjects, selectedObjectId:'test-demo-a', availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:00:00', task:'idle' },
    'DEMO-EMPTY': { labelKey:'scenario.empty', messageKey:'demo.empty', sourceKey:'scenario.source.empty', connection:'Offline', run:'Unknown', freshness:'Unavailable', safety:'NotReported', objects:[], selectedObjectId:null, availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:01:00', task:'idle' },
    'DEMO-CONNECTING': { labelKey:'scenario.connecting', messageKey:'demo.connecting', sourceKey:'scenario.source.connecting', connection:'Connecting', run:'Unknown', freshness:'Unavailable', safety:'NotReported', objects:baseObjects, selectedObjectId:'test-demo-a', availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:02:00', task:'idle' },
    'DEMO-READY': { labelKey:'scenario.ready', messageKey:'demo.ready', sourceKey:'scenario.source.ready', connection:'Online', run:'Ready', freshness:'Current', safety:'Observed', objects:baseObjects, selectedObjectId:'test-demo-a', availability:readyAvailability, alerts:noAlert, recentSource:'Last simulated snapshot · 09:29:45', captured:'2026-11-13 09:30:00', task:'idle' },
    'DEMO-STALE': { labelKey:'scenario.stale', messageKey:'demo.stale', sourceKey:'scenario.source.stale', connection:'Disconnected', run:'Unknown', freshness:'Stale', safety:'NotReported', objects:baseObjects, selectedObjectId:'test-demo-a', availability:unavailableAvailability, alerts:noAlert, recentSource:'Last simulated snapshot · 08:45:00', captured:'2026-11-13 09:30:00', task:'idle' },
    'DEMO-ALERT': { labelKey:'scenario.alert', messageKey:'demo.alert', sourceKey:'scenario.source.alert', connection:'Disconnected', run:'Failsafe', freshness:'Stale', safety:'Observed', objects:baseObjects, selectedObjectId:'test-demo-a', availability:alertReviewAvailability, alerts:alert, recentSource:'Last simulated snapshot · 08:45:00', captured:'2026-11-13 09:30:00', task:'idle' },
    'DEMO-LOADING': { labelKey:'scenario.loading', messageKey:'demo.loading', sourceKey:'scenario.source.loading', connection:'Offline', run:'Unknown', freshness:'Unavailable', safety:'NotReported', objects:baseObjects, selectedObjectId:'test-demo-a', availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:10:00', task:'loading' },
    'DEMO-ERROR': { labelKey:'scenario.error', messageKey:'demo.error', sourceKey:'scenario.source.error', connection:'Offline', run:'Unknown', freshness:'Unavailable', safety:'NotReported', objects:baseObjects, selectedObjectId:'test-demo-a', availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:11:00', task:'error' },
    'DEMO-TIMEOUT': { labelKey:'scenario.timeout', messageKey:'demo.timeout', sourceKey:'scenario.source.timeout', connection:'Offline', run:'Unknown', freshness:'Unavailable', safety:'NotReported', objects:baseObjects, selectedObjectId:'test-demo-a', availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:12:00', task:'unknown' },
    'DEMO-LONG': { labelKey:'scenario.long', messageKey:'demo.long', sourceKey:'scenario.source.long', connection:'Offline', run:'Unknown', freshness:'Unavailable', safety:'NotReported', objects:longObjects, selectedObjectId:'test-demo-b', availability:offlineAvailability, alerts:noAlert, recentSource:null, captured:'2026-11-13 09:13:00', task:'idle' }
  };
  const menuItems = {
    component: [ {key:'action.properties', action:'unavailable'}, {key:'action.import', action:'unavailable'}, {key:'action.export', action:'unavailable'}, {key:'action.noop', action:'unavailable'} ],
    view: [ {key:'action.messages', action:'messages'}, {key:'action.statusBar', action:'local'}, {key:'action.split', action:'unavailable', reasonKey:'reason.split'} ],
    tools: [ {key:'action.noop', action:'unknown'} ],
    window: [ {key:'action.closeAll', action:'close'} ],
    network: [ {key:'action.noop', action:'unknown'} ],
    help: [ {key:'action.noop', action:'unknown'} ]
  };
  root.P01Fixtures = { steps, objects:baseObjects, fixtures, menuItems };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.P01Fixtures;
})(typeof globalThis !== 'undefined' ? globalThis : this);
