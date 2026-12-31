// The page is a local study aid. All case observations come from the same
// fixture export. No code here opens a save or writes to game preferences.
(function(){
'use strict';
const by=id=>document.getElementById(id);
const ask=(selector,host=document)=>host.querySelector(selector);
const list=(selector,host=document)=>[...host.querySelectorAll(selector)];
const on=(id,callback)=>by(id).addEventListener('click',callback);
const text=(id,value)=>{by(id).textContent=value};
const show=(id,visible)=>{by(id).hidden=!visible};
const announce=msg=>text('announcer',msg);
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'",'&#39;');
const money=cents=>'$'+(cents/100).toFixed(2);
const num=(value,scale=2)=>String(Number(value.toFixed(scale)));
const pad=(n,k=2)=>String(n).padStart(k,'0');
const fold=s=>s.toLowerCase().normalize('NFD').replace(/[^a-z0-9]+/g,' ').trim();
const jump=(el,scroll=true)=>{
 el.focus({preventScroll:true});
 if(scroll)el.scrollIntoView({block:'nearest',behavior:'instant'});
};
const DB=JSON.parse(by('payload').textContent);
const probes={supply:'Supply',path:'Continuity',visual:'Inspection',response:'Response',load:'Load'};
const columns=Object.keys(probes);
const names=['Model-specific repair','Oxidized contacts','Loose harness','Cracked link','Failed card','Harness + link','Contacts + card','Module seating'];
const repertoire=[0,7,1,2,3,4,5,6];
const legend={
 key:'Opening the garage',dusk:'The end of the shift',kit:'Kit’s supply counter',
 pack:'Controller assembly',contacts:'Card edge contacts',harness:'Four-wire loom',card:'Daughterboard',
 'fixtures/j1':'J1  /  Loose plug','fixtures/p1':'P1  /  Contact film','fixtures/l1':'L1  /  Soldered link',
 'fixtures/l1_clip':'L1  /  Clip-in link','fixtures/c1':'C1  /  Secured card',
 supply:'Supply probes',path:'Break in a copper trace',visual:'Close inspection',response:'Control inputs',load:'Load fixture',
 country:'Country',hiphop:'Hip-hop',lofi:'Lo-fi'
};
const exercises={
 pad:'Sweep both sticks all the way around. Release them, then use the four directions and all four face buttons.',
 handheld:'Move each stick through a full circle and release. Try all four directions and the four buttons.',
 arcade:'Sweep the lever through every gate. Release it and check both action buttons.',
 mouse:'Test both click switches, then move the test wheel in both directions.',
 keyboard:'Test F and J. Try each end of the spacebar and watch the release.',
 synth:'Try notes from the low, middle and high registers, including the two ends.',
 reader:'Use page forward, the touch panel and page back.',
 tablet:'Draw a continuous stroke across all the panel zones.',
 tv:'Switch between all four patterns.',
 camera:'Take a test shot, review it and return to the finder.',
 radio:'Sweep the tuning control through the full range in both directions.',
 speaker:'Sweep the control between low and high frequencies.',
 player:'Try Play, Rewind and Forward.',
 router:'Move the test receiver from near to far and back.',
 phone:'Lift the plug into the cradle and sweep across both sides.',
 laptop:'Read bank A and bank B, then run the dual-bank test.',
 gpu:'Try all three render presets and compare their readings.',
 pc:'Read each of the three sensors.',
 mini:'Check all three sensor points.',
 console:'Compare all three airflow and temperature readings.'
};
// The order is fixed for offline reproduction, but repeated devices do not
// place the same cause on the same numbered ticket every time.
const tickets=DB.devices.flatMap((device,d)=>{
 const order=d===0?[0,2,7,4,3,6,1,5]:Array.from({length:8},(_,j)=>(3*d+((d%4)*2+1)*j)%8);
 return order.map((v,number)=>{
  const issue=device.cases[v];
  const terms=fold([device.kind,device.model,device.device,device.tester,issue.symptom,issue.complaint,issue.title,names[v],v===7?device.module:''].join(' '));
  return {device,issue,number,terms,id:d*8+number};
 });
});
const newSession=id=>({ticket:tickets[id],tab:'supply',seen:new Set(['supply']),exercise:false,answer:false,rejected:[],required:0,verdict:'',solved:false});
let work=newSession(0),page='casebook';
let lesson='supply',loadedWorkshop=false;
const $idx=by('index'), $view=by('viewer'),canvas=ask('.canvas');
function value(r){
 if(r.unit==='Ω' && r.value>=999)return 'OL';
 if(r.unit==='marks')return r.value+' '+(r.value===1?'mark':'marks');
 if(r.unit==='%')return !r.suspect?'In range':r.value===0?'No link':'Off spec';
 return num(r.value)+' '+r.unit;
}
function nav(where,focus=true){
 list('nav button').forEach(b=>{
  const active=b.dataset.page===where;
  if(active)b.setAttribute('aria-current','page');else b.removeAttribute('aria-current');
  show(b.dataset.page,active);
 });
 page=where;
 document.title=ask('nav [aria-current]').textContent+' · TechSim Field Manual';
 if(page==='testers'){openLesson(lesson);fixtureIndex()}
 if(page==='specialists')openSpecialists();
 if(page==='casebook'){draw();waveReader.redraw()}
 if(page==='workshop'&&!loadedWorkshop)renderWorkshop();
 list('[data-art]',by(where)).forEach(div=>{if(!div.childElementCount)plate(div,div.dataset.art)});
 if(focus){window.scrollTo(0,0);jump(ask('h1',by(where)),false)}
}
list('nav button').forEach(b=>b.addEventListener('click',()=>nav(b.dataset.page)));
function sample(n){
 nav('casebook',false);
 change(n,true);
}
list('[data-sample]').forEach(b=>b.addEventListener('click',()=>sample(Number(b.dataset.sample))));
function plate(host,src,label=legend[src],fallback=[]){
 if(host.id!=='hero')host.classList.add('illustration');
 const candidates=[src,...fallback].filter((v,i,all)=>all.indexOf(v)===i);
 const btn=document.createElement('button'),img=new Image();
 btn.setAttribute('aria-haspopup','dialog');
 btn.type='button';
 img.decoding=host.id==='hero'?'sync':'async';
 const cap=document.createElement('span');
 cap.className='picturelabel';
 cap.innerHTML='<span class="meta"></span><span class="zoom" aria-hidden="true"><svg width="21" height="21" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><circle cx="10" cy="10" r="7"/><path d="M10 6v8M6 10h8M15 15l7 7"/></svg></span>';
 btn.append(img,cap);host.replaceChildren(btn);
 let i=-1,caption=label;
 function loadNext(){
  if(!host.contains(btn))return;
  i++;
  if(i>=candidates.length){
   const error=document.createElement('div');error.className='missing';
   error.textContent='Image unavailable. Keep the Illustrations folder beside this manual.';
   host.replaceChildren(error);return;
  }
  caption=i===0?label:(legend[candidates[i]]||'Model reference')+'  /  Reference';
  ask('.meta',cap).textContent=caption;
  btn.setAttribute('aria-label','Enlarge '+caption);
  img.alt=caption;
  img.src='Illustrations/'+candidates[i]+'.png';
 }
 img.addEventListener('error',loadNext);
 btn.addEventListener('click',()=>{
  if(!img.naturalWidth||$view.open)return;
  by('picture').alt=caption;
  by('picture').src=img.src;
  text('pictureTitle',caption+' · '+img.naturalWidth+' × '+img.naturalHeight);
  $view.showModal();
  zoom(false);
  jump(by('size'),false);
 });
 loadNext();
}
function zoom(full,point=null){
 canvas.classList.toggle('full',full);
 text('size',full?'Fit image':'Actual size');
 canvas.scrollLeft=full?canvas.scrollWidth*(point?.x??.5)-canvas.clientWidth/2:0;
 canvas.scrollTop=full?canvas.scrollHeight*(point?.y??.5)-canvas.clientHeight/2:0;
 if(full)jump(canvas,false);
}
on('size',()=>zoom(!canvas.classList.contains('full')));
on('picture',event=>{
 const img=by('picture'),rect=img.getBoundingClientRect();
 const scale=Math.min(rect.width/img.naturalWidth,rect.height/img.naturalHeight);
 const point={x:.5+(event.clientX-rect.x-rect.width/2)/(img.naturalWidth*scale),y:.5+(event.clientY-rect.y-rect.height/2)/(img.naturalHeight*scale)};
 zoom(!canvas.classList.contains('full'),point);
});
on('closePicture',()=>$view.close());
$view.addEventListener('close',()=>{by('picture').removeAttribute('src');canvas.classList.remove('full')});
function paintCase(){
 const {device:d,issue:i,id,number}=work.ticket;
 const main=d.kind==='pad'?'pack':'models/'+d.kind;
 if(i.variant===7)plate(by('hero'),'seats/'+d.kind,d.model+'  /  Fixture study',[main,'visual']);
 else plate(by('hero'),main,d.model+'  /  Fixture study',['visual']);
 text('serial','Pine Street    /    Ticket '+pad(id+1,3)+'    /    '+i.symptom);
 text('device',d.device);
 text('tabCaptions','On the '+d.model+', look for '+d.method+' in Tests to check Response. Supply is labeled Supply voltage, and Load opens the Load bench.');
 text('type',d.model+'  /  '+d.tester);
 text('customer',i.complaint?'“'+i.complaint+'”':i.symptom);
 text('position',`Case ${number+1} of 8`);
 by('pips').innerHTML=Array.from({length:8},(_,index)=>`<i class="${index===number?'active':''}"></i>`).join('');
 by('prev').setAttribute('aria-label',number===0?'Previous case, change model':'Previous case');
 by('next').setAttribute('aria-label',number===7?'Next case, change model':'Next case');
 by('hardware').open=false;
 waveReader.setCase(work.ticket);
 showParts(d);
 paintMeter();
 controls();
}
function change(id,focus=false){
 const n=(id+tickets.length)%tickets.length;
 if(!Number.isInteger(n))return;
 work=newSession(n);
 paintCase();
 if(focus||by('serial').getBoundingClientRect().top<0){window.scrollTo(0,0);jump(by('device'),false)}
 announce(work.ticket.device.model+' · Ticket '+(n+1)+'. '+work.ticket.issue.symptom+'. Supply selected.');
}
on('prev',()=>change(work.ticket.id-1));
on('next',()=>change(work.ticket.id+1));
on('reset',()=>change(work.ticket.id,true));
function pretty(code){
 return ({S:'Short',M:'Medium',L:'Long'})[code[0]]+' · '+(code[1]==='F'?'fine':'coarse');
}
function screw(code,index){
 const height={S:30,M:49,L:66}[code[0]],spacing=code[1]==='F'?4:7;
 let ridges='';
 for(let t=21;t<13+height;t+=spacing)ridges+=`<path d="M15 ${t}l20 -4" stroke="#80aa9f" stroke-width="2" stroke-linecap="round"/>`;
 return `<div><b>${esc(code)}</b><svg viewBox="0 0 50 90" aria-hidden="true"><rect x="17" y="14" width="16" height="${height}" rx="4" fill="#ede4c8"/>${ridges}<rect x="7" y="5" width="36" height="10" rx="4" fill="#ffca70"/><path d="M23 4v6h4V4" fill="#123534"/></svg><span>${pretty(code)}</span></div>`;
}
function showParts(d){
 text('hardwareTitle',d.model+'   /   Parts and screws');
 by('partList').innerHTML=`<div class="split"><div>
 <h3>Housing screws &nbsp; / &nbsp; ${esc(d.bit)}</h3>
 <div class="fasteners">${d.screws.map(screw).join('')}</div>
 <p>Match both letters. The first gives the length and the second gives the thread. Identical codes are interchangeable. These drawings show the four profiles, independent of the holes’ positions.</p>
 <h3>Access to the board</h3>
 <p>Only lifted parts appear in the tray. To reach the board, lift these modules in order.</p>
 <p class="accessPath">${esc(pathNames(d,d.access.front))}</p>
 <p>${d.kind==='pad'?'Disconnect the battery at PACK before lifting these parts. ':''}Release J1 and the board screws before using LIFT / PCB.${d.kind==='pc'?' Two board screws sit under the graphics card. The chassis tray is below the board.':''} Refit and secure the board before returning these parts in reverse order.</p>
 </div><div><h3>Inside this model</h3>
 <p>Choose a name to learn what the part does. In Parts, point at an exposed component and press <kbd>I</kbd> to inspect it.</p>
 <ul class="component-list">${[['Main circuit board',d.board],...d.parts,['C1 interface card',1]].map(([name,count],i)=>`<li>
 <button type="button" aria-expanded="false" aria-controls="part-${i}"><b>${esc(name)}</b><span>${count===0?'No screws':count+' screw'+(count===1?'':'s')}</span></button>
 <p id="part-${i}" hidden>${esc(d.partNotes[i])}</p></li>`).join('')}</ul>
 <p>With the housing open, press <kbd>V</kbd> for Parts and use <kbd>H</kbd> to toggle the guide. Check plugs and retainers first. Forcing a stuck module can bend a clip. Straighten a bent clip with the tweezers. Each bent clip costs $0.50.</p>
 </div></div>`;
 for(const part of by('partList').querySelectorAll('.component-list button')){
  part.addEventListener('click',()=>{
   const detail=by(part.getAttribute('aria-controls'));
   detail.hidden=!detail.hidden;
   part.setAttribute('aria-expanded',String(!detail.hidden));
  });
 }
}

// Numeric observations are drawn to scale. The remaining two tests use
// qualitative continuity symbols and literal marker counts. These are
// schematic views, never synthetic time-series data.
const pine='#123534',mint='#a8e3c9',salmon='#ffac7c',fine='#659888',cream='#fff7e6';
const mark=(x,y,s,align='middle',size=14,fill=cream)=>`<text x="${x}" y="${y}" text-anchor="${align}" style="font-size:${size}px;fill:${fill}">${esc(s)}</text>`;
function compareSVG(test,r,h){
 const small=by('drawing').clientWidth<402,W=small?332:500,H=small?109:100;
 const color=r.suspect?salmon:mint;
 let body=`<defs><pattern id="grid" width="11" height="11" patternUnits="userSpaceOnUse"><circle cx="2" cy="2" r=".95" fill="#74b89e" opacity=".22"/></pattern></defs><rect width="${W}" height="${H}" fill="url(#grid)"/>`;
 const divider=`<path d="M${W/2} 3v${H-6}" stroke="${fine}" stroke-dasharray="3 5"/>`;
 if(test==='path'){
  body+=divider;
  function conductor(offset,signal,ink){
   const a=offset+20,b=offset+W/2-20,mid=(a+b)/2;
   const open=signal.value>=999,high=signal.suspect&&!open;
   const wire=open
    ? `M${a} 44 H${mid-16} L${mid-11} 36 M${mid+12} 45 L${mid+15} 44 H${b}`
    : high
      ? `M${a} 44 H${mid-34} l7 -14 10 28 10 -28 10 28 10 -28 10 28 9 -14 H${b}`
      : `M${a} 44 H${b}`;
   let shape=`<g fill="none" stroke="${ink}" stroke-width="3" stroke-linejoin="round"><path d="${wire}"/><circle cx="${a}" cy="44" r="6" fill="${pine}"/><circle cx="${b}" cy="44" r="6" fill="${pine}"/></g>`;
   if(open)shape+=`<path d="M${mid+2} 24l-7 16h8l-7 18" stroke="#ffca70" stroke-width="2" fill="none"/>`;
   shape+=mark(mid,H-12,open?'OPEN PATH':high?'HIGH RESISTANCE':'LOW RESISTANCE','middle',small?14:15,ink);
   return shape;
  }
  body+=conductor(0,r,color)+conductor(W/2,h,mint);
 }else if(test==='visual'){
  body+=divider;
  function inspect(offset,signal,ink){
   const mid=offset+W/4;
   let g=`<g fill="none" stroke="${fine}" stroke-width="2"><rect x="${mid-60}" y="13" width="120" height="54" rx="11"/>`;
   for(const i of [-1,0,1]){
    const x=mid+i*30;
    g+=`<path d="M${x-11} 25H${x+10}V55H${x-11}Z" stroke="${fine}" fill="#081e20"/>`;
   }
   g+='</g>';
   if(!signal.value)g+=`<path d="M${mid-12} 39l9 10 18-20" stroke="${ink}" fill="none" stroke-width="4"/>`;
   for(let i=0;i<signal.value;i++){
    const x=mid+(signal.value===1?0:(i===0?-30:30));
    g+=`<g transform="translate(${x},39)"><circle r="15" fill="${ink}"/><path d="M0 -8v9M0 5v3" stroke="${pine}" stroke-width="3"/></g>`;
   }
   return g+mark(mid,H-10,signal.value?'MARKS FOUND':'CLEAR','middle',15,ink);
  }
  body+=inspect(0,r,color)+inspect(W/2,h,mint);
 }else if(test==='response'){
  // Compare discrete status with the reference. No hidden fault score.
  body+=divider;
  const status=(mid,s,ink)=>{
   const g=s.suspect
     ? s.value===0?'M-47 36h28m38 0h28M-8 28l16 16m0-16l-16 16':'M-47 41h12V25h16v16h9l6 13 10-35 9 22h10V25h13v16h9'
     :'M-47 43h9V28h16v15h14V28H8v15h14V28h16v15h9';
   return `<g transform="translate(${mid} 0)"><rect x="-60" y="9" width="120" height="53" rx="7" stroke="${fine}" fill="${pine}"/><path d="${g}" stroke="${ink}" fill="none" stroke-linejoin="round" stroke-width="3"/></g>`+mark(mid,H-12,value(s).toUpperCase(),'middle',15,ink);
  };
  body+=status(W/4,r,color)+status(3*W/4,h,mint);
 }else{
  const thermal=r.unit==='°C',supply=test==='supply';
  const max=supply?6:thermal?120:h.value*1.50;
  const band=supply?[4.8,5.2]:thermal?[40,70]:[h.value*.95,h.value*1.05];
  const steps=supply?6:thermal?6:3;
  const left=small?63:76,right=W-(small?25:30),px=v=>left+(right-left)*Math.min(1,Math.max(0,v/max));
  body+=`<rect x="${px(band[0])}" y="5" width="${px(band[1])-px(band[0])}" height="65" rx="2" fill="#98dfbf" opacity=".28"/>`;
  for(let idx=0;idx<=steps;idx++){
   const v=idx*max/steps,x=px(v);
   body+=`<path d="M${x} 6V73" stroke="${fine}" opacity=".58" stroke-width="1"/>`;
   body+=mark(x,91,num(v),'middle',small?15:14,'#e6ead8');
  }
  function ruler(y,v,label,tone,ticket){
   const spot=px(v);
   const q=ticket?`<path d="M${spot} ${y-9}l9 9 -9 9 -9 -9Z" fill="${tone}" stroke="${pine}" stroke-width="2"/>`
     : `<circle cx="${spot}" cy="${y}" r="7" fill="${tone}" stroke="${pine}" stroke-width="2"/>`;
   return mark(0,y+5,label,'start',14,tone)+`<path d="M${left} ${y}H${right}" stroke="${fine}" stroke-width="2"/><path d="M${left} ${y}H${spot}" stroke="${tone}" stroke-width="4"/>${q}`;
  }
  body+=ruler(21,r.value,'TICKET',color,true)+ruler(55,h.value,'REF',mint,false);
  body+=mark(0,91,r.unit,'start',15,'#e6ead8');
 }
 return `<svg viewBox="0 0 ${W} ${H}" xmlns="http://www.w3.org/2000/svg">${body}</svg>`;
}
function draw(){
 const {ticket:{device,issue},tab}=work;
 if(page==='casebook')by('drawing').innerHTML=compareSVG(tab,issue.readings[tab],device.healthy[tab]);
}
// Use the same visible evidence to count candidates and explain a wrong call.
// Response percentages drive the fixture, but the player sees a status and note.
function conflict(c){
 const {device,issue}=work.ticket;
 for(const t of work.seen){
  const expected=c.readings[t],actual=issue.readings[t];
  const prediction=value(expected),observed=value(actual);
  if(prediction!==observed)return probes[t]+'. That cause predicts '+prediction+'. The ticket shows '+observed+'.';
  // On a dead controller, different descriptions of silence tell us nothing
  // about where the feed stopped. Keep the original ticket wording intact.
  if(device.kind==='pad'&&(observed==='No link'||observed==='0 W'))continue;
  if(expected.detail!==actual.detail)return probes[t]+' · '+observed+'. You’d expect “'+expected.detail+'” You observed “'+actual.detail+'”';
 }
 return '';
}
function reasoning(){
 const {device,issue}=work.ticket;
 const views=[...work.seen],number=views.length;
 const candidates=device.cases.filter(c=>!conflict(c));
 const bad=views.some(t=>issue.readings[t].suspect),minimum=Math.max(2,work.required);
 const mask=Object.keys(probes).reduce((bits,key,i)=>work.seen.has(key)?bits|(1<<i):bits,0);
 const proof=issue.evidence.includes(mask);
 const ok=bad&&number>=minimum&&candidates.length===1&&proof;
 let advice='Ready to make a call.';
 if(!bad)advice='Find an out-of-range reading.';
 else if(number<minimum)advice=work.required?'Try a new test before choosing again.':'Compare another test.';
 else if(candidates.length>1)advice='Try another test to narrow the possibilities.';
 else if(!proof)advice=work.seen.has('response')&&value(issue.readings.response)==='No link'
  ?'Back up the missing link with an electrical reading.'
  :'Reproduce the problem or confirm an electrical failure.';
 return {ok,number,advice,candidates};
}
function paintMeter(){
 const {ticket:{device,issue},tab}=work;
 const r=issue.readings[tab],h=device.healthy[tab];
 list('button',by('tabs')).forEach(b=>{
  const key=b.dataset.probe;
  const caption=({supply:'Supply voltage',response:device.method,load:'Load bench'})[key]||probes[key];
  b.title='In Tests · '+caption;
  b.setAttribute('aria-pressed',String(tab===key));
  b.toggleAttribute('data-seen',work.seen.has(key));
  b.setAttribute('aria-label',probes[key]+(work.seen.has(key)?', viewed':''));
 });
 by('readings').innerHTML=`<div><span class="meta ${r.suspect?'warn':'good'}">${r.suspect?'▼ Outside range':'✓ In range'}</span><div class="big">${value(r)}</div></div><div><span class="meta good">Healthy sample</span><div class="big">${value(h)}</div></div>`;
 text('band','Reference    /    '+r.reference+(tab==='load'?'    ·    Target '+device.watts+' W':''));
 text('annotation',r.detail);
 draw();
 const stats=reasoning();
 by('evidence').innerHTML=`<strong>${stats.number} of 5 tests viewed</strong><span>${esc(stats.advice)}</span>`;
 if(work.exercise)renderExercise();
}
function pickProbe(test){
 if(!columns.includes(test))return;
 work.tab=test;
 work.seen.add(test);
 paintMeter();
 const entry=work.ticket.issue.readings[test];
 announce(`${probes[test]}. ${value(entry)}. ${entry.detail} Reference ${entry.reference}. ${reasoning().advice}`);
}
for(const [id,name] of Object.entries(probes)){
 const b=document.createElement('button');
 b.type='button';b.dataset.probe=id;b.textContent=name;
 b.addEventListener('click',()=>pickProbe(id));by('tabs').append(b);
}
window.addEventListener('resize',draw);
function showSection(section,title){
 const box=by(section);
 jump(by(title),false);
 box.scrollIntoView({block:box.clientHeight>innerHeight-70?'start':'nearest',behavior:'instant'});
}
function controls(){
 show('exercise',work.exercise);
 show('solution',work.answer);
 by('attempt').setAttribute('aria-expanded',String(work.exercise));
 by('reveal').setAttribute('aria-expanded',String(work.answer));
 text('attempt',work.exercise?'Close exercise':'Try a diagnosis');
 text('reveal',work.answer?'Hide answer ↑':'Reveal answer →');
 if(work.exercise)renderExercise();
 if(work.answer)answer();
 else by('solution').replaceChildren();
}
function attempt(){
 work.exercise=!work.exercise;work.answer=false;work.solved=false;
 controls();
 if(work.exercise)showSection('exercise','qhead');
}
function reveal(){
 work.answer=!work.answer;work.exercise=false;
 controls();
 if(work.answer)showSection('solution','solutionTitle');
}
on('attempt',attempt);
on('reveal',reveal);
function toMeter(){
 const selected=ask('[aria-pressed=true]',by('tabs'));
 jump(selected,false);
 selected.scrollIntoView({block:'center',behavior:'instant'});
}
on('review',toMeter);
function renderExercise(){
 const {issue,device}=work.ticket;
 const {ok,number,advice,candidates}=reasoning();
 const count=candidates.length===1?'One explanation fits. ':candidates.length+' explanations fit. ';
 const next=ok?'Choose the one that matches your evidence.':advice;
 const rule=number<2?' Engineering needs two or more tests, an abnormal reading and functional or electrical evidence for a single cause.':'';
 text('qnote',count+next+rule);
 const choices=device.cases.slice().sort((a,b)=>a.title.localeCompare(b.title,'en'));
 by('guesses').replaceChildren();
 for(const c of choices){
  const b=document.createElement('button');
  const rejected=work.rejected.includes(c.variant);
  b.textContent=(rejected?'×  ':'')+c.title;
  b.disabled=!ok||rejected;
  if(rejected){b.className='wrong';b.setAttribute('aria-label','Ruled out, '+c.title)}
  b.addEventListener('click',()=>{
   if(!work.exercise||!reasoning().ok||work.rejected.includes(c.variant))return;
   if(c.variant===issue.variant){
    work.solved=true;work.answer=true;work.exercise=false;
    controls();showSection('solution','solutionTitle');
   }else{
    work.rejected.push(c.variant);
    work.required=Math.min(5,work.seen.size+1);
    work.verdict=c.title+' · '+conflict(c);
    paintMeter();
    jump(by('review'));
   }
  });
  by('guesses').append(b);
 }
 text('verdict',work.verdict);
 show('verdict',!!work.verdict);
}

// The visible solution is built only after the learner requests it or
// proves a diagnosis. Kit costs and part names come from the live export.
function pathNames(d,indices,counts=false){
 return indices.map(i=>{
  const [name,count]=d.parts[i];
  return name+(counts&&count?' ('+count+' screw'+(count>1?'s':'')+')':'');
 }).join(' → ');
}
function service(d,v){
 if(v===0)return d.service;
 const instructions=[];
 const step=(tool,copy)=>instructions.push([tool,copy]);
 const pad=d.kind==='pad',lift=v!==2&&v!==7;
 const back=ids=>pathNames(d,[...ids].reverse());
 step('Parts','With the cover off, press V. H toggles the target guide. Use Space for an empty hand.');
 if(pad&&(lift||v===7)){
  step('Tweezers','Disconnect the battery at PACK if it’s still seated.');
  if(lift)step('Empty hand','Lift the battery pack and both rumble motors into their wells.');
 }
 if(v===7){
  const count=d.parts.find(([name])=>name===d.module)[1];
  if(d.access.cover.length)step('Empty hand','Uncover the seat first. Lift '+pathNames(d,d.access.cover,true)+' into the tray.');
  step('Probes','Select 4. Check '+d.module+' before lifting it. A poor seat reads 2.64 Ω here. A sound seat reads 0.14 Ω.');
  if(count)step('Driver','Park '+(count===1?'the retaining screw.':'all '+count+' retaining screws.'));
  step('Empty hand','Lift '+d.module+' from its bay. Select the same assembly in the tray to refit it.');
  if(count)step('Driver','Seat the retainers again.');
  step('Probes','Check the fitted seat again. You should now see 0.14 Ω. A disconnected module reads OL.');
  if(d.access.cover.length)step('Empty hand','Refit '+back(d.access.cover)+' over the tested seat.');
 }else{
  if(v===2||v===5)step('Probes','Check J1 before unplugging it. An open path reads OL even with the loose plug in place.');
  step('Tweezers','Take the plug by its body and unplug the loom at J1.');
  if(lift){
   if(!pad)step('Driver and hand','Clear the front one part at a time. Park each part’s screws before lifting it. One clear route is '+pathNames(d,d.access.front,true)+'.');
   if(d.kind==='pc')step('Clearance','The graphics card covers two board screws. Leave the chassis tray beneath the board.');
   step('Driver','Park the '+d.board+' screws retaining the main circuit board.');
   step('Empty hand','Select the copper LIFT / PCB tab to expose the reverse face.');
   if(v===1||v===6)step('Contact pen','Select the pen from the kit. Clean the gold fingers at P1. In Engineering, sweep the pen across the whole strip.');
   if(v===3||v===5){
    step('Tweezers','Select L1. Lift the white clip-in link and fit its spare. If the link is soldered, use the station to replace it and verify both joints. The Tests chapter shows the sequence.');
   }
   if(v===4||v===6){
    step('Nylon pick','Open the K1 keeper beside the C1 interface card.');
    step('Driver','Park the card screw.');
    step('Empty hand','Lift C1 and fit the spare interface card from the kit.');
    step('Pick and driver','Close the keeper and seat the screw.');
   }
   step('Hand and driver','Use REFIT / PCB. Tighten every board screw before you replace the modules.');
  }
  step('Tweezers','Reseat the loom. In Engineering, drag the plug into J1.');
  if(v===2||v===5)step('Probes','Check the seated plug. A restored J1 reads 0.12 Ω.');
  if(lift)step('Refit','Select the parked parts in reverse order. '+back(d.access.front)+'.'+(d.parts.some(row=>row[1])?' Tighten each part’s screws before replacing the next part.':''));
 }
 step('Parts','Press V to return to the housing.');
 if(pad&&(lift||v===7))step('Tweezers and pick','Reconnect the battery plug, then guide the lead into its channel with the pick.');
 return instructions;
}
function answer(){
 const {device:d,issue:i}=work.ticket;
 const v=i.variant;
 const abnormal=columns.filter(t=>i.readings[t].suspect);
 const picks=[...new Set(['response','load',...abnormal])];
 const illustrations=fixtureRefs[v];
 const note=v===0&&d.kit.length?'Have these supplies ready in the caddy. '+d.kit.join(' · '):
   i.cost?'The required bench kit takes '+money(i.cost)+' from the pickup total.':
   'This fix needs no replacement kit.';
 const examples=illustrations.map(name=>`<div data-ref="fixtures/${name}"></div>`).join('');
 const steps=service(d,v);
 const section=by('solution');
 section.innerHTML=`<div class="sheet solution">
 <div class="pair rowhead"><div><div class="meta">${work.solved?'Correct diagnosis':'Field note'} &nbsp; / &nbsp; ${esc(d.model)}</div>
 <h2 tabindex="-1" id="solutionTitle">${esc(i.title)}</h2><p>${esc(i.lesson)}</p></div>
 <b>${v===5||v===6?'Two faults':'One fault'}</b></div>
 ${v?'<section id="spot"></section>':''}
 <div class="split"><div><h3>Inside the simulated device</h3><p class="step-note">${esc(note)}</p>
 <ol class="instructions">${steps.map(([tool,step])=>`<li><div><b>${esc(tool)} &nbsp; / &nbsp; </b>${esc(step)}</div></li>`).join('')}</ol>
 <div class="lessonHint"><b>After closing the housing</b><p>Reconnect the ${esc(d.tester.toLowerCase())}. Repeat the tests that failed on your ticket and check response. Engineering also requires load.</p>
 <p>With all five example readings recorded, the Engineering checks would be <strong>${picks.map(p=>probes[p].toLowerCase()).join(', ')}</strong>.</p></div>
 <button class="soft" id="hideSolution">Hide this answer ↑</button></div>
 <div><h3>Outside the reference range</h3>
 ${abnormal.map(t=>`<div class="lessonHint"><b>${probes[t]} &nbsp; / &nbsp; ${value(i.readings[t])}</b><p>${esc(i.readings[t].detail)}</p></div>`).join('')}
 <div class="macroLinks"></div>
 ${examples}
 <details class="instrument"><summary>How to test this ${esc(d.device.toLowerCase())}</summary><p><strong>${esc(d.method)}</strong>. ${esc(exercises[d.kind])}</p><p>${esc(d.guide)}</p><p>Load target in the game · <strong>${d.watts} W</strong></p></details>
 </div></div></div>`;
 if(v){practiceBoard(d,i);fixtureLinks(v,ask('.macroLinks',section))}
 list('[data-ref]',section).forEach(el=>plate(el,el.dataset.ref));
 on('hideSolution',()=>{reveal();jump(by('reveal'))});
}
/*~scope~*/
/*~spot~*/
/*~study~*/
// The index is a modal catalogue. Edits only affect the visible results.
for(const d of DB.devices)by('filterKind').append(new Option(d.device+' · '+d.model,d.kind));
for(const i of repertoire)by('filterFault').append(new Option(names[i],String(i)));
by('filterFault').append(new Option('Both two-fault cases','pair'));
for(const tester of [...new Set(DB.devices.map(d=>d.tester))].sort())by('filterTester').append(new Option(tester,tester));
let results=[],chunk=0;
const pageSize=8;
function queryIndex(start=0){
 const pieces=fold(by('query').value).split(' ').filter(Boolean);
 const kind=by('filterKind').value,mode=by('filterFault').value,tester=by('filterTester').value;
 results=tickets.filter(({device:d,issue:i,terms,id})=>{
  if(kind&&d.kind!==kind||tester&&d.tester!==tester)return false;
  if(mode==='pair'&&![5,6].includes(i.variant))return false;
  if(mode!==''&&mode!=='pair'&&String(i.variant)!==mode)return false;
  const indexed=terms+' '+pad(id+1,3);
  return pieces.every(part=>indexed.includes(part));
 });
 const n=results.length,npage=Math.ceil(n/pageSize);
 chunk=Math.min(Math.max(0,npage-1),Math.max(0,start));
 text('matchCount',n+' '+(n===1?'case':'cases')+' found');
 text('pageNo',npage?(chunk+1)+' / '+npage:'');
 show('pageBack',n>pageSize);show('pageNext',n>pageSize);
 by('pageBack').disabled=chunk===0;
 by('pageNext').disabled=chunk>=npage-1;
 by('matches').replaceChildren();
 if(!n){by('matches').innerHTML='<div class="empty">Try another term, choose a different tester or clear the filters.</div>';return}
 for(const result of results.slice(chunk*pageSize,(chunk+1)*pageSize)){
  const b=document.createElement('button');
  const note=result.issue;
  b.type='button';b.dataset.id=result.id;
  if(work.ticket.id===result.id)b.setAttribute('aria-current','true');
  b.innerHTML=`<span class="ticket-number">#${pad(result.id+1,3)}</span><span>${esc(result.device.device)} &nbsp; / &nbsp; ${esc(note.symptom)}<small>${esc(result.device.model)} &nbsp; · &nbsp; ${esc(result.device.tester)}${work.ticket.id===result.id?' &nbsp; · &nbsp; Current':''}</small></span>`;
  b.addEventListener('click',()=>{
   if(!$idx.open)return;
   $idx.close();
   if(work.ticket.id!==result.id)change(result.id,true);
  });
  by('matches').append(b);
 }
}
function seek(next){
 queryIndex(chunk+next);
 const first=ask('button',by('matches'));
 if(first)jump(first);
}
on('browse',()=>{queryIndex(chunk);$idx.showModal();$idx.scrollTop=0;jump(by('query'),false);by('query').select()});
on('dismiss',()=>$idx.close());
by('query').addEventListener('keydown',e=>{if(e.key==='Escape'){e.preventDefault();$idx.close()}});
by('query').addEventListener('input',()=>queryIndex());
for(const id of ['filterKind','filterFault','filterTester'])by(id).addEventListener('change',()=>queryIndex());
on('clear',()=>{
 for(const id of ['filterKind','filterFault','filterTester','query'])by(id).value='';
 queryIndex();jump(by('query'));
});
on('pageBack',()=>seek(-1));
on('pageNext',()=>seek(1));
$idx.addEventListener('click',ev=>{
 const pos=$idx.getBoundingClientRect();
 if(ev.target===$idx&&(ev.clientX<pos.left||ev.clientX>pos.right||ev.clientY<pos.top||ev.clientY>pos.bottom))$idx.close();
});
const examples={
 supply:['Where does power stop?','Turn on 5 V and keep black on COM. Use red on IN and then OUT. Both readings are required. The source can have power even when the far socket is dead.','A healthy feed reads 4.8–5.2 V on this game fixture. If the far side is low, compare a different part of the circuit.',0],
 path:['Can this route conduct?','On the isolated continuity fixture, place one lead at IN and the other at OUT. Either order works.','The reference here is 0–0.5 Ω. A high finite resistance and OL are different clues. OL means the meter cannot resolve a conducting path in its range.',3],
 visual:['What has moved?','Sweep the inspection lens across all three zones. Look for a shifted mark, a film, a break or a part that sits higher than its neighbor.','Compare a visual clue with an electrical reading. A clean assembly can still fail under load.',1],
 response:['What came back?','Operate the device-specific controls. Check both the input and its return. On a controller, sweep the sticks, let them center and exercise both button groups.','A lost release looks different from a lost press. Test shared and independent controls to see how far the symptom spreads.',0],
 load:['What changes under demand?','Set the dial to the target shown on the fixture plate, then hold Apply until the measurement settles. If the breaker trips, reset it before adjusting the dial.','The game uses a 2 W load target for its controller. With thermal fixtures, wattage is the requested load and temperature is the result.',4]
};
for(const [key,title] of Object.entries(probes)){
 const button=document.createElement('button');
 button.dataset.lesson=key;button.textContent=title;
 button.addEventListener('click',()=>openLesson(key));
 by('lessons').append(button);
}
function openLesson(id){
 lesson=id;
 list('button',by('lessons')).forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.lesson===id)));
 const [title,action,tip,v]=examples[id];
 const demo=tickets.find(t=>t.device.kind===(id==='response'?'keyboard':'pad')&&t.issue.variant===v);
 by('lessonBody').innerHTML=`<div><h2>${title}</h2><p>${action}</p><p>${tip}</p><button class="dark" id="example">Try this test on a ${demo.device.device.toLowerCase()} →</button></div><div id="instrumentArt"></div>`;
 plate(by('instrumentArt'),id);
 on('example',()=>{
  sample(demo.id);
  work.seen.clear();
  pickProbe(id);
  toMeter();
 });
}
const gear={inputs:'Input dock',signal:'Signal meter',audio:'Audio analyzer',thermal:'Thermal probe',display:'Display tester',driver:'Electric screwdriver',lens:'Wide microscope lens'};
function renderWorkshop(){
 loadedWorkshop=true;
 by('gear').innerHTML=Object.entries(gear).map(([id,label])=>`<div><strong>${label}</strong><b>${DB.gear[id]===0?'Included':money(DB.gear[id])}</b></div>`).join('');
 by('ranks').innerHTML=DB.levels.map(([xp,title,perk],i)=>{
  const tier=DB.tiers.indexOf(i+1);
  const cost=tier>0?money(DB.costs[tier]):'';
  return `<div><b>${i+1} &nbsp; ${esc(title)}</b><strong>${xp} XP</strong><span>${esc(perk)}</span><span>${cost}</span></div>`;
 }).join('');
 by('briefs').innerHTML=DB.briefs.map(b=>`<article>
  <div class="meta">${esc(b.owner)} &nbsp; / &nbsp; ${esc(b.model)}</div>
  <h3>${esc(b.title)}</h3><p>“${esc(b.work)}”</p>
  <dl>
   <div><dt>Parts budget</dt><dd>${money(b.budget)}</dd></div>
   <div><dt>Noise ceiling</dt><dd>${(b.noise*.1).toFixed(1)} dB</dd></div>
   <div><dt>Heat limit</dt><dd>${b.temp} °C</dd></div>
   <div><dt>Minimum speed</dt><dd>${b.pace} pts</dd></div>
   <div><dt>Design fee</dt><dd>${money(b.fee)}</dd></div>
  </dl>
 </article>`).join('');
 by('albums').replaceChildren();
 let start=1;
 for(const genre of ['lofi','hiphop','country']){
  const tracks=DB.tracks.filter(row=>row[1]===legend[genre]);
  const piece=document.createElement('section');
  piece.innerHTML=`<div class="cover"></div><h3>${legend[genre]}</h3><ol start="${start}">${tracks.map(([title])=>`<li>${esc(title)}</li>`).join('')}</ol>`;
  by('albums').append(piece);
  plate(ask('.cover',piece),genre,'Pine FM   /   '+legend[genre]);
  start+=tracks.length;
 }
}
paintCase();
})();
