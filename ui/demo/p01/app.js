(function () {
  'use strict';
  const fixtures = window.P01Fixtures;
  const State = window.P01State;
  const Resources = window.P01Resources;
  let state = State.initialState(fixtures.fixtures);
  const bootParams=new URLSearchParams(window.location.search);
  if(fixtures.fixtures[bootParams.get('scenario')]) state=State.switchScenario(state,bootParams.get('scenario'),fixtures.fixtures);
  if(bootParams.get('locale')==='en-US') state=State.setLocale(state,'en-US');
  if(bootParams.get('layout')==='B') state=State.setLayout(state,'B');
  if(bootParams.get('details')==='1') state=State.setDetailsOpen(state,true);
  if(bootParams.get('longCopy')==='1') state=State.setLongCopy(state,true);
  let expanded = new Set(['rig-demo-01','config-demo-01']);
  let reasonPageId = null;
  let alertReturnTarget = null;
  let detailsReturnTarget = null;
  const $ = (selector, parent=document) => parent.querySelector(selector);
  const $$ = (selector, parent=document) => Array.from(parent.querySelectorAll(selector));
  const el = {
    app:$('#app'), scenario:$('#scenario-select'), layout:$('#layout-select'), locale:$('#locale-toggle'), longCopy:$('#long-copy-toggle'),
    tree:$('#object-tree'), emptyTree:$('#empty-tree'), path:$('#context-path'), selected:$('#selected-object'), steps:$('#step-list'), pageTitle:$('#page-title'),
    pageId:$('#page-id'), canvasTitle:$('#canvas-title'), pageStatus:$('#page-status'), banner:$('#scenario-banner'), body:$('#page-body'), actions:$('#page-actions'),
    status:$('#status-rows'), alertOpen:$('#alert-open'), alertCount:$('#alert-count'), availability:$('#availability-label'), reason:$('#availability-reason'),
    message:$('#message-content'), alertDialog:$('#alert-dialog'), alertFacts:$('#alert-facts'), toast:$('#toast-region')
  };
  const escapeHtml = (value) => String(value).replace(/[&<>"']/g, (char) => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[char]));
  const text = (key, options) => Resources.resolve(state.locale, key, options).value;
  const objectName = (id) => state.snapshot.objects.find((object) => object.id === id)?.name || text('empty.selection');
  const stepFor = (pageId) => fixtures.steps.find((step) => step.id === pageId) || fixtures.steps[0];
  function availabilityFor(pageId){
    const availability=State.getAvailability(state,pageId);
    if(!availability.available)return availability;
    const step=stepFor(pageId);
    for(const key of [step.resourceKey,availability.reasonKey]){
      if(key&&Resources.resolve(state.locale,key,{critical:true}).blocked)return {available:false,reasonKey:'reason.resource',missingKey:key};
    }
    return availability;
  }

  function toast(message, tone) {
    const item = document.createElement('div'); item.className='toast'; item.dataset.tone=tone||'info'; item.textContent=message; el.toast.replaceChildren(item);
    window.setTimeout(() => { if(item.parentNode) item.remove(); },4200);
  }
  function populateControls() {
    for(const node of $$('[data-i18n]')) node.textContent=text(node.dataset.i18n);
    for(const node of $$('[data-i18n-aria]')) node.setAttribute('aria-label',text(node.dataset.i18nAria));
    for(const node of $$('[data-i18n-title]')) node.setAttribute('title',text(node.dataset.i18nTitle));
    document.title=`SmarTEST — ${text('app.window')}`;
    $('.menubar').setAttribute('aria-label',text('aria.menu'));
    $('.toolbar').setAttribute('aria-label',text('aria.toolbar'));
    $('.contextbar').setAttribute('aria-label',text('aria.context'));
    $('.workspace').setAttribute('aria-label',text('aria.workspace'));
    $('.step-list').setAttribute('aria-label',text('flow.eyebrow'));
    el.tree.setAttribute('aria-label',text('aria.objects'));
    $('.message-strip').setAttribute('aria-label',text('message.title'));
    $('.review-controls').setAttribute('aria-label',text('controls.title'));
    el.scenario.replaceChildren(...Object.entries(fixtures.fixtures).map(([id,fixture]) => { const option=document.createElement('option'); option.value=id; option.textContent=`${id} · ${text(fixture.labelKey)}`; return option; }));
    el.scenario.value=state.scenarioId; el.layout.value=state.layoutVariant; el.longCopy.checked=state.diagnosticLongCopy;
    el.locale.textContent=text('locale.short'); el.locale.setAttribute('aria-label',text('locale.toggle')); document.documentElement.lang=state.locale;
  }
  function visibleObjects() {
    return state.snapshot.objects.filter((object) => {
      let parent=object.parentId;
      while(parent) { if(!expanded.has(parent)) return false; parent=state.snapshot.objects.find((candidate)=>candidate.id===parent)?.parentId; }
      return true;
    });
  }
  function renderTree() {
    const objects=state.snapshot.objects; el.emptyTree.hidden=objects.length!==0; el.tree.hidden=objects.length===0; el.tree.replaceChildren();
    for(const object of visibleObjects()) {
      const depth=object.type==='Rig'?0:object.type==='Configuration'?1:2;
      const row=document.createElement('li'); row.className='tree-row'; row.setAttribute('role','treeitem'); row.setAttribute('aria-level',String(depth+1)); row.setAttribute('aria-selected',String(state.selectedObjectId===object.id)); row.dataset.objectId=object.id;
      if(object.children.length) row.setAttribute('aria-expanded',String(expanded.has(object.id)));
      const toggle=document.createElement('button'); toggle.className=`tree-toggle${object.children.length?'':' empty'}`; toggle.type='button'; toggle.tabIndex=-1; toggle.setAttribute('aria-label',object.children.length?text(expanded.has(object.id)?'object.collapse':'object.expand',{params:{name:object.name}}):''); toggle.textContent=object.children.length?(expanded.has(object.id)?'⌄':'›'):'·';
      toggle.addEventListener('click',()=>{if(expanded.has(object.id))expanded.delete(object.id);else expanded.add(object.id);renderTree();focusObject(object.id);});
      const node=document.createElement('button'); node.className='tree-node'; node.type='button'; node.tabIndex=state.selectedObjectId===object.id?0:-1; node.setAttribute('aria-label',text('object.label',{params:{type:text(`object.${object.type.toLowerCase()}`),name:object.name}}));
      node.innerHTML=`<span class="tree-type">${escapeHtml(text(`object.${object.type.toLowerCase()}`))}</span><span class="tree-name" title="${escapeHtml(object.name)}">${escapeHtml(object.name)}</span>`;
      node.addEventListener('click',()=>{state=State.selectObject(state,object.id);render();focusObject(object.id);}); row.append(toggle,node);
      if(object.name.length>22){const full=document.createElement('button');full.className='full-name';full.type='button';full.textContent=text('object.full');full.setAttribute('aria-label',text('object.fullLabel',{params:{name:object.name}}));full.addEventListener('click',()=>toast(object.name));row.append(full);}
      row.style.marginInlineStart=`${depth*13}px`;el.tree.append(row);
    }
    const selected=state.selectedObjectId?objectName(state.selectedObjectId):text('empty.selection'); el.selected.textContent=selected;el.selected.title=selected;
    if(state.selectedObjectId){let current=objects.find((candidate)=>candidate.id===state.selectedObjectId);const parts=[];while(current){parts.unshift(current.name);current=objects.find((candidate)=>candidate.id===current.parentId);}el.path.textContent=parts.join('  /  ');el.path.title=parts.join(' / ');}else el.path.textContent=text('empty.selection');
  }
  function focusObject(id){const node=$(`[data-object-id="${CSS.escape(id)}"] .tree-node`);if(node)node.focus();}
  function currentAvailability(){return State.getAvailability(state,state.currentPageId);}
  function renderSteps(){
    el.steps.replaceChildren();
    for(const step of fixtures.steps){const availability=availabilityFor(step.id);const active=state.currentPageId===step.id;const button=document.createElement('button');button.type='button';button.className='step-button';button.dataset.pageId=step.id;button.setAttribute('aria-current',active?'step':'false');button.setAttribute('aria-disabled',String(!availability.available));button.setAttribute('aria-label',`${step.number} ${text(step.resourceKey)}${availability.available?'':` · ${availability.missingKey?text('resource.missing',{params:{key:availability.missingKey}}):text(availability.reasonKey)}`}`);button.innerHTML=`<span class="step-num">${step.number}</span><span class="step-name">${escapeHtml(text(step.resourceKey))}</span><span class="step-mark" aria-hidden="true">${availability.available?'›':'·'}</span>`;
      button.addEventListener('click',()=>{const result=State.navigate(state,step.id,(key)=>Resources.resolve(state.locale,key,{critical:true}));if(!result.accepted){renderAvailability(step.id,result.missingKey);toast(result.missingKey?text('resource.missing',{params:{key:result.missingKey}}):text(result.reasonKey));return;}state=result.state;render();$(`.step-button[data-page-id="${CSS.escape(step.id)}"]`).focus();});el.steps.append(button);}
  }
  function renderAvailability(pageId,missingKey){const id=pageId||state.currentPageId;const availability=availabilityFor(id);const missing=missingKey||availability.missingKey;el.availability.textContent=availability.available?text('availability.available'):text('availability.blocked');el.reason.textContent=missing?text('resource.missing',{params:{key:missing}}):text(availability.reasonKey||'reason.generic');}
  function renderPage(){
    const step=stepFor(state.currentPageId),pageName=text(step.resourceKey);el.pageTitle.textContent=pageName;el.canvasTitle.textContent=pageName;el.pageId.textContent=step.id;el.pageStatus.textContent=`DEMO · ${step.id}`;
    const tone=state.snapshot.run==='Failsafe'?'danger':state.snapshot.freshness==='Stale'?'warning':state.snapshot.run==='Unknown'?'unknown':'info';el.banner.dataset.tone=tone;el.banner.textContent=text(state.snapshot.messageKey);el.body.replaceChildren();
    const selected=state.selectedObjectId?objectName(state.selectedObjectId):text('empty.selection');const isLong=state.diagnosticLongCopy&&state.scenarioId==='DEMO-LONG';const intro=state.selectedObjectId?text('canvas.objectBody',{params:{name:selected}}):text('canvas.noSelection');const introLong=isLong?`${text('long.prefix')}${intro} ${text('long.suffix')}`:intro;
    const summary=document.createElement('section');summary.className='sample-card';summary.innerHTML=`<h3>${escapeHtml(text('canvas.objectTitle'))}</h3><p>${escapeHtml(introLong)}</p>`;
    const info=document.createElement('section');info.className='sample-card';info.innerHTML=`<h3>${escapeHtml(text('canvas.sample'))}</h3><p>${escapeHtml(text('canvas.sampleBody'))}</p><dl class="sample-pairs"><dt>${escapeHtml(text('context.selected'))}</dt><dd><span class="readonly-text">${escapeHtml(selected)}</span></dd><dt>${escapeHtml(text('context.loaded'))}</dt><dd><span class="readonly-text">${escapeHtml(text('context.notLoaded'))}</span></dd><dt>${escapeHtml(text('object.id'))}</dt><dd class="mono">${escapeHtml(state.selectedObjectId||'—')}</dd></dl>`;el.body.append(summary,info);
    if(state.snapshot.task==='error'||state.taskStatus==='error'){const error=document.createElement('section');error.className='sample-card';error.innerHTML=`<h3>${escapeHtml(text('task.error').split(' · ')[0])}</h3><p>${escapeHtml(text('task.error'))}</p>`;el.body.append(error);}
    else if(state.snapshot.task==='unknown'){const unknown=document.createElement('section');unknown.className='sample-card';unknown.innerHTML=`<h3>${escapeHtml(text('task.timeout').split(' · ')[0])}</h3><p>${escapeHtml(text('task.timeout'))}</p>`;el.body.append(unknown);}
    el.actions.replaceChildren();const unavailable=document.createElement('button');unavailable.className='disabled-action';unavailable.type='button';unavailable.setAttribute('aria-disabled','true');unavailable.textContent=text('action.loadUnavailable');unavailable.addEventListener('click',()=>toast(text('reason.noDevice')));el.actions.append(unavailable);
    if(state.scenarioId==='DEMO-TIMEOUT'){const note=document.createElement('button');note.id='result-open';note.type='button';note.className='secondary-button';note.textContent=text('result.open');note.setAttribute('aria-disabled',String(resultResourceIssue()!==null));note.addEventListener('click',openResult);el.actions.append(note);}
    if(state.taskStatus==='loading'&&state.scenarioId==='DEMO-LOADING'){const cancel=document.createElement('button');cancel.className='secondary-button';cancel.type='button';cancel.textContent=text('task.cancel');cancel.addEventListener('click',cancelTask);el.actions.append(cancel);}
    else if(state.scenarioId==='DEMO-ERROR'||state.scenarioId==='DEMO-TIMEOUT'||state.taskStatus==='cancelled'){const reset=document.createElement('button');reset.className='secondary-button';reset.type='button';reset.textContent=text('control.reset');reset.addEventListener('click',()=>switchScenario('DEMO-OFFLINE'));el.actions.append(reset);}
    else if(state.scenarioId==='DEMO-LOADING'&&state.taskStatus==='complete'){const complete=document.createElement('span');complete.className='readonly-text';complete.textContent=text('task.complete');el.actions.append(complete);}
  }
  function renderStatus(){
    const snap=state.snapshot;const rows=[['status.connection',snap.connection,`state.${snap.connection.toLowerCase()}`],['status.run',snap.run,`state.${snap.run.toLowerCase()}`],['status.freshness',snap.freshness,`state.${snap.freshness.toLowerCase()}`],['status.security',snap.safety,snap.safety==='Observed'?'state.observed':'state.notReported']];el.status.replaceChildren();
    for(const [label,code,valueKey] of rows){const stateTone=code==='Failsafe'?'danger':code==='Stale'?'stale':code==='Unknown'||code==='Unavailable'?'unknown':code==='Connecting'?'warning':'neutral';const row=document.createElement('dl');row.className='status-row';row.dataset.state=stateTone;row.innerHTML=`<dt>${escapeHtml(text(label))}</dt><dd><span class="status-value">${escapeHtml(text(valueKey))}</span><span class="state-code">${escapeHtml(code)}</span></dd>`;el.status.append(row);}
    const meta=document.createElement('dl');meta.className='status-row';meta.innerHTML=`<dt>${escapeHtml(text('status.source'))}</dt><dd><span class="status-value">${escapeHtml(text(snap.sourceKey))}</span><span class="state-code">${escapeHtml(state.scenarioId)}</span></dd>`;el.status.append(meta);
    if(snap.recentSource){const recent=document.createElement('dl');recent.className='status-row';recent.dataset.state=snap.freshness==='Stale'?'stale':'neutral';recent.innerHTML=`<dt>${escapeHtml(text('status.captured'))}</dt><dd><span class="status-value">${escapeHtml(snap.recentSource)}</span><span class="state-code">${snap.freshness==='Stale'?'STALE':'FIXED'}</span></dd>`;el.status.append(recent);}
    const unread=state.unreadAlertIds.length;el.alertCount.textContent=unread?text('alert.unread',{params:{count:unread}}):text('alert.noUnread');el.alertOpen.dataset.severe=String(snap.alerts.some((item)=>item.failsafe));renderAlertFacts();
  }
  function renderAlertFacts(){
    const alerts=state.snapshot.alerts;if(!alerts.length){el.alertFacts.innerHTML=`<div class="sample-card"><p>${escapeHtml(text('alert.empty'))}</p></div>`;$('#mark-read').disabled=true;return;}$('#mark-read').disabled=false;const alert=alerts[0];
    const facts=[['alert.level',alert.failsafe?'Failsafe · Severe':'Severe'],['alert.original',text(alert.rawKey)],['alert.origin',text(alert.sourceKey)],['alert.time',text(alert.timeKey)],[state.unreadAlertIds.includes(alert.id)?'alert.unreadState':'alert.read','DEMO.ALERT.001'],[alert.reasonKey,text(alert.reasonKey)]];
    el.alertFacts.innerHTML=facts.map(([label,value])=>`<dl class="alert-fact" ${label==='alert.level'&&alert.failsafe?'data-severe="true"':''}><dt>${escapeHtml(text(label))}</dt><dd ${label==='alert.original'?'dir="ltr"':''}>${escapeHtml(value)}</dd></dl>`).join('')+`<div class="scenario-banner" data-tone="danger">${escapeHtml(text('alert.failsafe'))}</div>`;
  }
  function renderMessage(){let key='message.info';if(state.scenarioId==='DEMO-ERROR'||state.taskStatus==='error')key='message.error';else if(state.scenarioId==='DEMO-TIMEOUT')key='message.unknown';else if(state.taskStatus==='loading')key='message.loading';else if(state.taskStatus==='cancelled')key='task.cancelled';else if(state.scenarioId==='DEMO-OFFLINE')key='message.idle';el.message.textContent=text(key);}
  function visible(element){return !!element?.isConnected&&element.getClientRects().length>0&&getComputedStyle(element).visibility!=='hidden';}
  function focusContext(){const element=document.activeElement;return {element,id:element.id,page:element.dataset.pageId,object:element.closest?.('[data-object-id]')?.dataset.objectId,status:!!element.closest?.('.status-panel')};}
  function focusFirst(candidates){const target=candidates.find(visible);if(target)target.focus();}
  function restoreFocus(previous){
    if(!previous||previous.element===document.body)return;
    if(visible(previous.element)){if(document.activeElement!==previous.element)previous.element.focus();return;}
    const same=previous.id?document.getElementById(previous.id):previous.page?$(`.step-button[data-page-id="${CSS.escape(previous.page)}"]`):previous.object?$(`[data-object-id="${CSS.escape(previous.object)}"] .tree-node`):null;
    focusFirst([same,previous.status?$('#details-open'):null,previous.status?el.alertOpen:null,previous.object?$(`[data-object-id="${CSS.escape(state.selectedObjectId||'')}"] .tree-node`):null,el.scenario]);
  }
  function renderLayout(){const previous=focusContext();const width=document.documentElement.clientWidth;const band=width>=1600?'L':width>=1360?'M':width>=1280?'S':'XS';state=State.setTooNarrow(state,width<1280);el.app.dataset.band=band;el.app.dataset.layout=state.layoutVariant;el.app.classList.toggle('too-narrow',width<1280);el.app.classList.toggle('long-copy',state.diagnosticLongCopy);el.app.classList.toggle('hide-statusbar',!state.statusBarVisible);const compact=band==='M'||band==='S';const panel=$('.status-panel');panel.classList.toggle('compact-summary',compact&&state.layoutVariant==='A');panel.classList.toggle('details-open',state.detailsOpen&&compact&&state.layoutVariant==='A');el.app.classList.toggle('details-modal-open',state.detailsOpen&&band==='S'&&state.layoutVariant==='A');$('.details-backdrop').hidden=!(state.detailsOpen&&band==='S'&&state.layoutVariant==='A');$('#details-open').hidden=!(compact&&state.layoutVariant==='A')||state.detailsOpen;$('#details-close').hidden=!(compact&&state.layoutVariant==='A'&&state.detailsOpen);if(width<1280)$('.workspace').dataset.narrowMessage=text('layout.tooNarrow');else $('.workspace').removeAttribute('data-narrow-message');restoreFocus(previous);}
  function render(){const previous=focusContext();populateControls();renderLayout();renderTree();renderSteps();renderPage();renderStatus();renderAvailability();renderMessage();createMenus();el.layout.setAttribute('aria-label',`${text(state.layoutVariant==='A'?'layout.labelA':'layout.labelB')} · ${text('layout.status',{params:{layout:state.layoutVariant}})}`);restoreFocus(previous);}
  function closeMenus(except){$$('.menu-group.open').forEach((group)=>{if(group!==except){group.classList.remove('open');$('.menu-trigger',group).setAttribute('aria-expanded','false');}});}
  function openMenu(group){closeMenus(group);const trigger=$('.menu-trigger',group);const open=!group.classList.contains('open');group.classList.toggle('open',open);trigger.setAttribute('aria-expanded',String(open));if(open){const first=$('.menu-item',group);if(first)first.focus();}}
  function activateMenu(spec,trigger){if(spec.action==='messages'){openAlert(trigger);return;}if(spec.action==='close'){closeMenus();toast(text('message.info'));return;}if(spec.action==='local'){state=State.setStatusBarVisible(state,!state.statusBarVisible);render();return;}if(spec.action==='unknown'){toast(text('menu.tip'));return;}toast(text(spec.reasonKey||(spec.action==='unavailable'?'reason.generic':'menu.tip')));}
  function createMenus(){
    const focusedGroup=document.activeElement?.closest?.('.menu-group');const focusedIndex=focusedGroup?$$('.menu-item',focusedGroup).indexOf(document.activeElement):-1;
    $$('.menu-group').forEach((group)=>{const menuId=group.dataset.menu,popover=$('.menu-popover',group),items=fixtures.menuItems[menuId]||[];popover.replaceChildren();
      items.forEach((spec,index)=>{const button=document.createElement('button');button.className='menu-item';button.type='button';button.setAttribute('role','menuitem');if(spec.action==='unavailable'||spec.action==='unknown')button.setAttribute('aria-disabled','true');button.innerHTML=`<span>${escapeHtml(text(spec.key))}</span>${spec.action==='unavailable'?`<span class="disabled-tag">${escapeHtml(text('label.disabled'))}</span>`:''}`;if(spec.reasonKey){const reason=document.createElement('small');reason.id=`menu-${menuId}-${index}-reason`;reason.className='menu-item-reason';reason.textContent=text(spec.reasonKey);button.append(reason);button.setAttribute('aria-describedby',reason.id);}button.addEventListener('click',()=>{const trigger=$('.menu-trigger',group);closeMenus();activateMenu(spec,trigger);if(!el.alertDialog.open)trigger.focus();});popover.append(button);});
      if(['tools','network','help'].includes(menuId)){const reason=document.createElement('div');reason.className='menu-reason';reason.textContent=text('menu.tip');popover.append(reason);}
      if(group.dataset.bound!=='true'){
        $('.menu-trigger',group).addEventListener('click',()=>openMenu(group));$('.menu-trigger',group).addEventListener('keydown',(event)=>{if(event.key==='ArrowDown'){event.preventDefault();if(!group.classList.contains('open'))openMenu(group);else $('.menu-item',group)?.focus();}});
        popover.addEventListener('keydown',(event)=>{const menuItems=$$('.menu-item',popover),index=menuItems.indexOf(document.activeElement);if(event.key==='Escape'){event.preventDefault();closeMenus();$('.menu-trigger',group).focus();}else if(event.key==='ArrowDown'||event.key==='ArrowUp'){event.preventDefault();const next=(index+(event.key==='ArrowDown'?1:-1)+menuItems.length)%menuItems.length;menuItems[next]?.focus();}});
        group.dataset.bound='true';
      }
    });
    if(focusedGroup?.classList.contains('open')&&focusedIndex>=0) $$('.menu-item',focusedGroup)[focusedIndex]?.focus();
  }
  function switchScenario(id){state=State.switchScenario(state,id,fixtures.fixtures);expanded=new Set(['rig-demo-01','config-demo-01']);render();if(state.scenarioId==='DEMO-LOADING')startTask();}
  function startTask(){const taskId=`demo-task-${state.taskGeneration}`,generation=state.taskGeneration;state=State.beginTask(state,taskId);render();window.setTimeout(()=>{const next=State.finishTask(state,taskId,generation,'complete');if(next!==state){state=next;render();}},2800);}
  function cancelTask(){state=State.cancelTask(state);render();toast(text('task.cancelled'));}
  function openAlert(returnTarget=document.activeElement){alertReturnTarget=returnTarget;if(!el.alertDialog.open)el.alertDialog.showModal();$('#dialog-close').focus();}
  function closeAlert(){if(el.alertDialog.open)el.alertDialog.close();focusFirst([alertReturnTarget,el.alertOpen,$('#messages-open'),el.scenario]);}
  function openDetails(){detailsReturnTarget=document.activeElement;state=State.setDetailsOpen(state,true);render();$('#details-close').focus();}
  function closeDetails(){state=State.setDetailsOpen(state,false);render();focusFirst([detailsReturnTarget,$('#details-open'),el.alertOpen,el.scenario]);}

  let resultReturnTarget=null;
  function resultResourceIssue(){return ['result.open','result.title','result.close','result.sample','result.next'].find(key=>Resources.resolve(state.locale,key,{critical:true}).blocked)||null;}
  function openResult(){const missing=resultResourceIssue();if(missing){toast(text('resource.missing',{params:{key:missing}}));return;}resultReturnTarget=document.activeElement;$('#result-dialog').showModal();$('#result-close').focus();}
  function closeResult(){if($('#result-dialog').open)$('#result-dialog').close();focusFirst([resultReturnTarget,$('#result-open'),el.scenario]);}
  $('#result-close').addEventListener('click',closeResult);
  $('#result-dialog').addEventListener('cancel',event=>{event.preventDefault();closeResult();});
  el.alertDialog.addEventListener('cancel',event=>{event.preventDefault();closeAlert();});

  el.scenario.addEventListener('change',()=>switchScenario(el.scenario.value));
  el.layout.addEventListener('change',()=>{state=State.setLayout(state,el.layout.value);render();});
  el.locale.addEventListener('click',()=>{state=State.setLocale(state,state.locale==='zh-CN'?'en-US':'zh-CN');render();});
  el.longCopy.addEventListener('change',()=>{state=State.setLongCopy(state,el.longCopy.checked);render();});
  $('#details-open').addEventListener('click',openDetails);$('#details-close').addEventListener('click',closeDetails);$('.details-backdrop').addEventListener('click',closeDetails);
  el.alertOpen.addEventListener('click',()=>openAlert(el.alertOpen));$('#messages-open').addEventListener('click',()=>openAlert($('#messages-open')));$('#dialog-close').addEventListener('click',closeAlert);
  el.alertDialog.addEventListener('click',(event)=>{if(event.target===el.alertDialog)closeAlert();});
  $('#mark-read').addEventListener('click',()=>{state=State.markAlertRead(state);renderStatus();renderMessage();$('#mark-read').textContent=text('alert.read');$('#mark-read').disabled=true;$('#dialog-close').focus();toast(text('alert.readNote'));});
  $$('.danger-button,.tool-button').forEach((button)=>button.addEventListener('click',()=>toast(text(button.dataset.reason||'reason.generic'))));
  el.tree.addEventListener('keydown',(event)=>{const buttons=$$('.tree-node',el.tree),index=buttons.indexOf(document.activeElement);let next=null;if(event.key==='ArrowDown')next=buttons[Math.min(index+1,buttons.length-1)];else if(event.key==='ArrowUp')next=buttons[Math.max(index-1,0)];else if(event.key==='ArrowRight'){const row=document.activeElement.closest('.tree-row'),id=row?.dataset.objectId,object=state.snapshot.objects.find((candidate)=>candidate.id===id);if(object?.children.length&&!expanded.has(id)){expanded.add(id);renderTree();next=$(`[data-object-id="${CSS.escape(id)}"] .tree-node`);}else if(object?.children.length)next=$(`[data-object-id="${CSS.escape(object.children[0])}"] .tree-node`);}else if(event.key==='ArrowLeft'){const row=document.activeElement.closest('.tree-row'),id=row?.dataset.objectId,object=state.snapshot.objects.find((candidate)=>candidate.id===id);if(object&&expanded.has(id)){expanded.delete(id);renderTree();next=$(`[data-object-id="${CSS.escape(id)}"] .tree-node`);}else if(object?.parentId)next=$(`[data-object-id="${CSS.escape(object.parentId)}"] .tree-node`);}else if(event.key==='Enter'||event.key===' '){event.preventDefault();document.activeElement.click();return;}if(next){event.preventDefault();next.focus();}});
  document.addEventListener('click',(event)=>{if(!event.target.closest('.menu-group'))closeMenus();});
  window.addEventListener('resize',()=>{const before=state.tooNarrow;renderLayout();if(before!==state.tooNarrow)toast(text(state.tooNarrow?'layout.tooNarrow':'layout.compact'));});
  document.addEventListener('keydown',(event)=>{if(event.key==='F1'){event.preventDefault();toast(text('footer.help'));}if(event.key==='Escape'&&!el.alertDialog.open&&!$('#result-dialog').open){if(state.detailsOpen){event.preventDefault();closeDetails();}else closeMenus();}});
  createMenus();render();if(state.snapshot.task==='loading')startTask();
  window.P01Demo={getState:()=>state,switchScenario,render};
})();
