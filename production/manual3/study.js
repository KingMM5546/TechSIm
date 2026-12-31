// Side-by-side plates each keep their original pixels in the zoom dialog.
// Only the selected pair is requested. A missing image leaves both notes intact.
const fixtures={
 j1:['J1 · Loom','Loose','Seated',
   'The stripe sits short of the arrow. More of the three gold pins is exposed. Measure the plug while it is still attached. An open path reads OL.',
   'The stripe has moved toward the arrow. The plug covers more of each pin. Check the seated body with the probes for 0.12 Ω.',
   'Work on the front. Select the plug body with tweezers, then return it to the socket. In Engineering, drag it into place.'],
 p1:['P1 · Contacts','Film on the fingers','Clean fingers',
   'Follow the thirteen gold fingers from left to right. The dark, mottled patches can leave a conducting path with too much resistance.',
   'Each finger now has an even finish. Compare the same point with its earlier reading. A clean strip measures within 0–0.5 Ω.',
   'Lift the main board to reach P1. Select the contact pen from the kit. In Engineering, sweep across the full row.'],
 l1:['L1 · Soldered','Fractured link','Replacement',
   'Look just left of the lettering. A narrow fracture crosses the dark body. A break in the fitted link reads OL.',
   'The replacement has an unbroken body. Check both joints at the station. The repaired link should read 0.09 Ω at the board.',
   'Select the dark L1 on the reverse of the main board. Use the two-pad station for a soldered link. See the practice sequence below.'],
 l1_clip:['L1 · Clip-in','Split body','Seated spare',
   'The split runs all the way across the white body. Use the probes on the installed link before you lift it.',
   'The spare sits flat between the end stops. A sound fitted link reads 0.09 Ω. Check the rest of the path separately.',
   'On the reverse face, use tweezers to lift the white link. Pick the new link from the kit with the same tool.'],
 c1:['C1 · Card','Card secured','Card lifted',
   'Find the retaining screw above the card and the K1 keeper along its lower edge. The card can look intact and still read just 0.08 V.',
   'The raised card exposes both rows of contacts. Fit the replacement, close K1 and tighten the screw. A working junction reads 0.63 V.',
   'Probe C1 on the back of the board. Read junction voltage here. Open K1 with the pick and park the screw before lifting the card.']
};
let activeFixture='j1',origin=null;
function fixtureChoice(id){
 activeFixture=id;
 const [name,a,b,first,second,method]=fixtures[id];
 list('#fixtureTabs button').forEach(el=>el.setAttribute('aria-pressed',String(el.dataset.fixture===id)));
 const host=by('fixturePair');
 host.innerHTML='<div class="split">'+[first,second].map(copy=>'<figure><div></div><figcaption>'+esc(copy)+'</figcaption></figure>').join('')+'</div><p class="method"><b>'+esc(name)+'</b> &nbsp; '+esc(method)+'</p>';
 const frames=list('figure>div',host);
 plate(frames[0],'fixtures/'+id,id.split('_')[0].toUpperCase()+'  /  '+a);
 plate(frames[1],'fixtures/'+id+(id==='c1'?'_lift':'_ok'),id.split('_')[0].toUpperCase()+'  /  '+b);
}
function fixtureIndex(){
 if(!by('fixtureTabs').childElementCount){
  for(const [id,row] of Object.entries(fixtures)){
   const b=document.createElement('button');
   b.dataset.fixture=id;
   b.textContent=row[0];
   b.addEventListener('click',()=>{fixtureChoice(id);announce(row[0]+' · '+row[1]+' and '+row[2])});
   by('fixtureTabs').append(b);
  }
  fixtureChoice(activeFixture);
 }
 show('backToTicket',!!origin?.isConnected);
}
const fixtureRefs=[[],['p1'],['j1'],['l1','l1_clip'],['c1'],['j1','l1','l1_clip'],['p1','c1'],[]];
function fixtureLinks(variant,host){
 const ids=fixtureRefs[variant];
 if(!ids.length)return;
 const title=document.createElement('h3');
 title.textContent='Compare close-ups';
 host.append(title);
 for(const id of ids){
  const b=document.createElement('button');
  b.className='soft';
  b.dataset.compare=id;
  b.textContent=fixtures[id][0]+' →';
  b.addEventListener('click',()=>{
   origin=b;
   activeFixture=id;
   if(by('fixtureTabs').childElementCount)fixtureChoice(id);
   nav('testers',false);
   jump(by('fixtureTitle'),false);
   by('fixtureLesson').scrollIntoView({block:'start'});
  });
  host.append(b);
 }
}
on('backToTicket',()=>{
 if(!origin?.isConnected)return;
 const button=origin;
 nav('casebook',false);
 jump(button,false);
 button.scrollIntoView({block:'center'});
});

// Keep the earlier study boards as examples of different hardware.
by('otherHardware').addEventListener('toggle',()=>{
 if(!by('otherHardware').open)return;
 list('[data-study]',by('otherHardware')).forEach(el=>{
  if(!el.childElementCount)plate(el,el.dataset.study);
 });
});

// Only the open chapter can mount a portrait or display story text. Viewing
// a later chapter requires a separate positive action. No session is stored.
const field=DB.specialists;
const chapterNames=['','Port recovery',...field.groups.slice(2).map(g=>g.name),field.devices[field.final].title];
// These prompts follow the pictured settings, independent of the current save.
const readPlate={
 loop:'Try 3 ips next. It shares the capstan with 5 ips but uses the servo in place of the pulse head.',
 glow:'Green matches its reference. Try Red to bring the emitter into the path.',
 vista:'Compare Frame 1. Both frames use the light pipe, so a normal first frame would clear it.',
 gust:'Try Gate 6 to check the counter alone. Then compare Gate 2, which also uses the pick-up.',
 level:'Only the scale carries this setting. Try 10° to check the gimbal and damping together.',
 pen:'An uneven pen stroke can start upstream. Stroke 1 checks the linkage by itself.',
 iris:'Check the preamp trace here, then try 4 mm for an independent look at the baffle.',
 halo:'Compare the requested angle with the wheel stop. Try 180° to test the encoder alone.',
 sun:'The wing bus carries this setting alone. Test the bias rail separately at 60°.',
 whorl:'Count the arcs. Moon 2 skips the Tide and checks the Eye on its own.',
 reef:'Try Spire 2. A full response there would clear the Funnel from this pair.',
 atlas:'This gate checks the Meridian alone. Gate 1 gives you a separate reading on the Crown.',
 beacon:'Compare Horizon 2 to check the Atlas alone. Scan all three cards before you sign.'
};
const revealed=new Set([1]);
function surveyNote(){
 return `<details class="instrument" id="skySurvey">
  <summary>After the ending &nbsp; / &nbsp; Sky survey</summary>
  <div class="split surveySteps">
   <div>
    <h3>Fund a night at the observatory</h3>
    <p>Once you’re home with Bean, open <kbd>F4</kbd> → <strong>Sky survey</strong>. Review the school’s request and fund the exposure. There’s no deadline. Only work returned after funding counts.</p>
    <p>Restore the named artifact by hand. For the support work, either return one specialist case from the requested series yourself or let the production line ship the requested quantity. You can do these two jobs in either order.</p>
   </div>
   <div>
    <h3>Align the exposures</h3>
    <p>Drag the picture or use the arrow keys. Hold <kbd>Shift</kbd> with an arrow for ten pixels. Rotate with the wheel or <kbd>[</kbd> and <kbd>]</kbd>. Center each gold cross in its blue ring. Check the edges as well as the middle.</p>
    <p>Choose <strong>Make print</strong> within 3 pixels in Cozy or 1 pixel in Engineering. For gold, align both exposures exactly. Visit the print album in Sky survey or at the wall in Tramworks. Choose a print to hang in the lab.</p>
   </div>
  </div>
 </details>`;
}
function equipment([name,cents]){
 return '<strong>'+esc(name)+'</strong> <span class="cost">'+money(cents)+'</span>';
}
function routeNote(n){
 const {sites,optics,machines}=field;
 const store=i=>equipment(sites[i]);
 const tool=i=>equipment(optics[i]);
 const line=i=>equipment(machines[i]);
 switch(n){
  case 1:return `<p>Return 12 paid repairs across six models, reach Workshop level 4, restore the garage and pay Rosa for a week. In Career → Locations, buy ${store(1)}.</p><p>Install the ${tool(1)} from Contracts. Put your work down, travel to the store and open for business. Choose Contraband to receive your first instrument.</p>`;
  case 2:return `<p>Restore all three Contraband models by hand. Install the ${line(1)} in Automation. Buy the ${tool(2)} in Contracts. You can take these cases at either store.</p><p>The cart can run mail for models you’ve returned. Your own shelf stays separate.</p>`;
  case 3:return `<p>Install the ${line(2)} and personally restore all three Field service models. Buy ${store(2)}. Install the ${line(3)} and the ${tool(3)}.</p><p>Visit Tramworks to receive these cases. The reader at the bench is labeled Dark-field scope. You can set the crew to take all ordinary arrivals.</p>`;
  case 4:return `<p>After one flight model, install the ${line(4)}. Personally restore all three Orbital lab models and buy the ${tool(4)}. Travel to Tramworks for the new contracts.</p><p>The crew can now handle field instruments. The recovered artifacts always stay on your bench.</p>`;
  case 5:return `<p>Restore the Whorl, Singing reef and Moving atlas by hand. You can install the ${line(5)} after the first of these. In Automation choose Orbital lab for the next mail run and leave the line on while the store is open. Wait for a flight shipment to dispatch.</p><p>With no other case active, choose <strong>Open unmarked parcel</strong> in Contracts. Take the instrument at Tramworks. File your readings and set down any neighborhood repair. Bring the beacon home and sit with Bean.</p>`;
 }
}
function openSpecialists(){
 if(by('contractTabs').childElementCount)return;
 for(let i=1;i<=5;i++){
  const b=document.createElement('button');
  b.dataset.chapter=i;
  b.setAttribute('aria-controls','contractPage');
  b.addEventListener('click',()=>contract(i));
  by('contractTabs').append(b);
 }
 contract(1);
}
function contract(n,focus=false){
 const unlocked=revealed.has(n);
 const labels=['','Port recovery','Second series','Third series','Fourth series','Final case'];
 list('#contractTabs button').forEach((b,i)=>{
  const k=i+1;
  const known=revealed.has(k);
  b.textContent=known?chapterNames[k]:labels[k];
  b.setAttribute('aria-label',b.textContent+(known?'':' · spoilers hidden'));
  b.setAttribute('aria-pressed',String(n===k));
 });
 const host=by('contractPage');
 if(!unlocked){
  host.innerHTML=`<section class="sheet spoiler">
   <div class="meta">Story spoilers &nbsp; / &nbsp; ${labels[n]}</div>
   <h2 tabindex="-1" id="gateTitle">${n===5?'Open the final case?':'Open this series?'}</h2>
   <p class="measure">${n===5?'This reveals the last instrument and the steps to finish the story.':'This reveals later equipment, instrument portraits and the steps to reach them.'} Only this chapter will open. You can hide it again at any time.</p>
   <div class="grouped"><button class="gold" id="showStory">Reveal ${n===5?'final case':'series '+n}</button><button class="soft" id="stayEarly">Back to port recovery</button></div>
  </section>`;
  on('showStory',()=>{revealed.add(n);contract(n,true)});
  on('stayEarly',()=>{contract(1);jump(ask('#contractTabs button'))});
  announce(labels[n]+'. Story spoilers hidden.');
  return;
 }
 const group=field.groups[Math.min(n,4)];
 const choices=n===5?[field.final]:group.ids;
 host.innerHTML=`<section aria-labelledby="contractTitle">
  <div class="contractRow">
   <div class="meta" id="contractTitle">${esc(n===5?'Final case':group.name)} &nbsp; / &nbsp; ${esc(group.reader)}</div>
   ${revealed.size>1?'<button class="link" id="hideStory">Hide all spoilers</button>':''}
  </div>
  ${choices.length>1?'<div class="bars" id="modelTabs" role="group" aria-label="Instrument"></div>':''}
  <div id="fieldDevice"></div>
  <details class="instrument" id="entryRoute"><summary>${n===1?'How to reach the specialist bench':'How to unlock this work'}</summary>
   ${routeNote(n)}
   <p>Keep the $180 house bill and Kit’s outstanding tab in reserve beyond each purchase price. Career → Overview shows your next step.</p>
  </details>
  ${n===5?surveyNote():''}
  </section>`;
 if(revealed.size>1)on('hideStory',()=>{
  revealed.clear();revealed.add(1);
  contract(1);
  jump(ask('#contractTabs button'));
  announce('Later chapters hidden. Port recovery selected.');
 });
 if(choices.length>1)for(const id of choices){
  const b=document.createElement('button');
  b.dataset.model=id;
  b.textContent=field.devices[id].title;
  b.setAttribute('aria-controls','fieldDevice');
  b.addEventListener('click',()=>instrument(id));
  by('modelTabs').append(b);
 }
 instrument(choices[0]);
 if(focus)jump(by('fieldName'));
}
function instrument(id){
 const d=field.devices[id],group=field.groups[d.tier];
 const [start,measured]=d.photo;
 const reading=value=>value+(d.unit==='°'?'':' ')+esc(d.unit);
 list('#modelTabs button').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.model===id)));
 const mask=d.trials.map(t=>t[1].split('+'));
 const names=mask.map(route=>route.map(k=>d.modules[k.charCodeAt(0)-65][0]).join(' and '));
 const host=by('fieldDevice');
 const entries=d.trials.map(([setting,path,ref],i)=>`
  <button data-trial="${i}" aria-label="${esc(setting+' · '+names[i]+' · '+ref+' '+d.unit)}">
   <span>${esc(setting)}</span><span>${path}</span><span>${reading(ref)}</span>
  </button>`).join('');
 host.innerHTML=`<div class="split deviceStudy">
   <figure><div id="fieldPortrait"></div>
    <figcaption><strong>In this photo &nbsp; / &nbsp; ${esc(d.trials[start][0])} &nbsp; · &nbsp; ${reading(measured)}</strong>
    <br>${esc(readPlate[id])}</figcaption>
   </figure>
   <div class="fieldData">
    <h2 id="fieldName" tabindex="-1">${esc(d.title)}</h2>
    <p>${esc(d.move)} Select a row to trace its path.</p>
    <div class="trialGrid" role="group" aria-label="Healthy outputs by setting">
      <div class="trialHead meta"><span>Setting</span><span>Path</span><span>Healthy</span></div>
      ${entries}
    </div>
    <p id="pathLesson" role="status"></p>
   </div>
  </div>
  <div class="split fieldMethod">
   <div>
    <div class="meta">Cover &nbsp; / &nbsp; ${d.locks} keepers</div>
    <h3>${esc(group.reader)}</h3>
    <p>${esc(group.scan)} Compare ${group.quantity.toLowerCase()} with the local reference. A difference of up to <b>${group.band}${group.unit==='°'?'':' '}${esc(group.unit)}</b> is in range.</p>
   </div>
   <div>
    <div class="meta">Evidence &nbsp; / &nbsp; Before signing</div>
    <h3>What does the log need?</h3>
    <p>Find a weak output. ${id===field.final?'Scan all three modules in either mode.':'In Cozy, scan at least one module. When several explanations fit, the log suggests the next scan.'} Engineering requires two different settings, ${id===field.final?'all three scans':'at least '+(d.scans===1?'one scan':'two different scans')} and a single explanation that fits.</p>
   </div>
  </div>
  <details class="instrument" id="adjustments"><summary>Modules and adjustments</summary>
    <div class="fieldCards">${d.modules.map(([part,method,copy],i)=>`<div><div class="meta">${'ABC'[i]} &nbsp; / &nbsp; ${esc(method)}</div><h3>${esc(part)}</h3><p>${esc(copy)}</p></div>`).join('')}</div>
    <p>Lift one marked card at a time. Use SET when the adjustment matches, then FIT. After the last card, close and secure the cover before retesting.</p>
  </details>`;
 plate(by('fieldPortrait'),'instruments/'+id,d.title+'  /  Live test');
 const select=i=>{
  list('[data-trial]',host).forEach(b=>b.setAttribute('aria-pressed',String(Number(b.dataset.trial)===i)));
  const path=mask[i];
  const notes=path.map(key=>'<b>'+key+'</b> '+esc(d.modules[key.charCodeAt(0)-65][0]));
  by('pathLesson').innerHTML=notes.join(' &nbsp;·&nbsp; ')+'<br>'+(path.length===1?'A low result points to this module.':'A normal result clears both. A low result implicates at least one.');
 };
 list('[data-trial]',host).forEach((b,i)=>b.addEventListener('click',()=>select(i)));
 select(start);
 announce(d.title+'. '+d.move);
}
