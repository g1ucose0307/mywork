(function (root) {
  'use strict';
  const clone = (value) => JSON.parse(JSON.stringify(value));
  function initialState(fixtures) {
    const scenarioId = 'DEMO-OFFLINE';
    const fixture = clone(fixtures[scenarioId]);
    return { scenarioId, locale:'zh-CN', layoutVariant:'A', detailsOpen:false, currentPageId:'UIV-201', selectedObjectId:fixture.selectedObjectId, snapshot:fixture, unreadAlertIds:fixture.alerts.filter((a) => !a.read).map((a) => a.id), taskId:null, taskStatus:fixture.task, taskGeneration:0, diagnosticLongCopy:false, tooNarrow:false, statusBarVisible:true };
  }
  function switchScenario(state, scenarioId, fixtures) {
    if (!fixtures[scenarioId]) return state;
    const snapshot = clone(fixtures[scenarioId]);
    const generation = state.taskGeneration + 1;
    return { ...state, scenarioId, snapshot, selectedObjectId:snapshot.selectedObjectId, detailsOpen:false, currentPageId:'UIV-201', unreadAlertIds:snapshot.alerts.filter((a) => !a.read).map((a) => a.id), taskId:null, taskStatus:snapshot.task, taskGeneration:generation, tooNarrow:state.tooNarrow };
  }
  function navigate(state, pageId, resolveCritical) {
    const availability = state.snapshot.availability[pageId];
    if (!availability || !availability.available) return { state, accepted:false, reasonKey:availability?.reasonKey || 'reason.pending' };
    const step = (root.P01Fixtures?.steps || []).find((item) => item.id === pageId);
    if (typeof resolveCritical === 'function' && step) {
      for (const key of [step.resourceKey, availability.reasonKey]) {
        if (key && resolveCritical(key)?.blocked) return { state, accepted:false, reasonKey:'reason.resource', missingKey:key };
      }
    }
    return { state:{ ...state, currentPageId:pageId }, accepted:true, reasonKey:null };
  }
  function selectObject(state, objectId) {
    if (!state.snapshot.objects.some((object) => object.id === objectId)) return state;
    return { ...state, selectedObjectId:objectId };
  }
  function markAlertRead(state) {
    if (!state.snapshot.alerts.length) return state;
    const alertIds = new Set(state.snapshot.alerts.map((alert) => alert.id));
    return { ...state, unreadAlertIds:state.unreadAlertIds.filter((id) => !alertIds.has(id)) };
  }
  function setLocale(state, locale) { return { ...state, locale:locale === 'en-US' ? 'en-US' : 'zh-CN' }; }
  function setLayout(state, layout) { return { ...state, layoutVariant:layout === 'B' ? 'B' : 'A' }; }
  function setDetailsOpen(state, open) { return { ...state, detailsOpen:!!open }; }
  function setLongCopy(state, enabled) { return { ...state, diagnosticLongCopy:!!enabled }; }
  function setTooNarrow(state, enabled) { return { ...state, tooNarrow:!!enabled }; }
  function beginTask(state, taskId) { return { ...state, taskId, taskStatus:'loading' }; }
  function finishTask(state, taskId, generation, status) {
    if (state.taskId !== taskId || state.taskGeneration !== generation || state.scenarioId !== 'DEMO-LOADING') return state;
    return { ...state, taskId:null, taskStatus:status };
  }
  function cancelTask(state) { return { ...state, taskId:null, taskStatus:'cancelled', taskGeneration:state.taskGeneration + 1 }; }
  function setStatusBarVisible(state, visible) { return { ...state, statusBarVisible:!!visible }; }
  function getAvailability(state, pageId) { return state.snapshot.availability[pageId] || { available:false, reasonKey:'reason.pending' }; }
  root.P01State = { initialState, switchScenario, navigate, selectObject, markAlertRead, setLocale, setLayout, setDetailsOpen, setLongCopy, setTooNarrow, beginTask, finishTask, cancelTask, setStatusBarVisible, getAvailability };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.P01State;
})(typeof globalThis !== 'undefined' ? globalThis : this);
