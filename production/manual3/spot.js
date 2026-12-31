// Pad values mirror bench/teardown.gd::probe with installed parts. The
// plate combines both sides into one schematic for comparison, not wiring.
function spotData(d,issue){
 const v=issue.variant;
 const pad=(code,title,observed,ref,unit,detail,refText)=>({code,title,observed,ref,unit,detail,refText,ok:observed===ref});
 const c=issue.readings.path,h=d.healthy.path;
 return [
  pad('J1','Loom plug',[2,5].includes(v)?'OL':'0.12','0.12','Ω','J1 can look straight even when the plug stops short. Compare this reading before you disconnect the loom.','0–0.5 Ω'),
  pad('P1','Contact fingers',[1,6].includes(v)?c.value.toFixed(2):h.value.toFixed(2),h.value.toFixed(2),'Ω','The pen clears a film from the gold contact area. Compare resistance across the fingers after cleaning.','0–0.5 Ω'),
  pad('L1','Link',[3,5].includes(v)?'OL':'0.09','0.09','Ω','A high edge resistance can coexist with a working link. OL at this fitted link points to a break.','0–0.5 Ω'),
  pad('C1','Interface card',[4,6].includes(v)?'0.08':'0.63','0.63','V','This check uses the junction voltage. It has a different unit and target range from the continuity checks.','0.5–0.8 V'),
  pad('Seat',d.module,v===7?'2.64':'0.14','0.14','Ω','Probe an installed module before lifting it. Once it’s out of the socket the game reads OL, even for a good part.','0–0.5 Ω')
 ];
}
function boardIllustration(){
 const repeat=(n,make)=>Array.from({length:n},(_,i)=>make(i)).join('');
 const studs=[[22,22],[578,22],[22,287],[578,287],[223,211],[380,220]];
 const path=(d,index)=>`<path d="${d}" fill="none" stroke="${index%2?'#3c8c74':'#5f9c79'}" stroke-width="2.5" stroke-linejoin="round"/>`;
 return `<svg viewBox="0 0 600 310" focusable="false" aria-hidden="true">
 <defs>
 <linearGradient id="mask" x2=".6" y2="1"><stop stop-color="#236351"/><stop offset=".5" stop-color="#113e37"/><stop offset="1" stop-color="#0c302e"/></linearGradient>
 <linearGradient id="brass" x2=".22" y2="1"><stop stop-color="#a87235"/><stop offset=".35" stop-color="#edb964"/><stop offset=".58" stop-color="#ffe0a1"/><stop offset="1" stop-color="#c68a3c"/></linearGradient>
 <linearGradient id="shell" x2=".2" y2="1"><stop stop-color="#fefbe9"/><stop offset="1" stop-color="#c8bda6"/></linearGradient>
 <linearGradient id="steel" x2=".2" y2="1"><stop stop-color="#ecf5df"/><stop offset="1" stop-color="#7b938e"/></linearGradient>
 <pattern id="silk" width="16" height="16" patternUnits="userSpaceOnUse"><circle cx="8" cy="8" r="1.1" fill="#98c4a2" opacity=".18"/></pattern>
 </defs>
 <rect x="2" y="2" width="596" height="306" rx="21" fill="url(#mask)" stroke="#61916c" stroke-width="2"/>
 <rect x="10" y="9" width="580" height="292" rx="16" fill="url(#silk)"/>
 <g opacity=".68">
 ${repeat(7,n=>path(`M${65+7*n} 90V${120+n*6}L${115+7*n} ${170+n*6}H258L274 ${186+n*6}V242`,n))}
 ${repeat(5,n=>path(`M${262+14*n} 81V${105+7*n}L${310+14*n} ${153+7*n}H430L450 ${173+7*n}H545`,n))}
 ${repeat(5,n=>path(`M${74+n*14} 245H196L${240+n*5} ${201-n*5}V122L${220+n*5} 102V18`,n))}
 ${repeat(5,n=>path(`M${514+n*10} 222H470L${405+n*5} ${157+n*5}V118L432 ${91+n*5}H490`,n))}
 ${repeat(4,n=>path(`M40 ${43+n*7}H91L${125+n*7} 15H449L${489+n*7} ${55+n*7}`,n))}
 </g>
 <g fill="url(#brass)" stroke="#0f3833" stroke-width="3">
 ${studs.map(([x,y])=>`<circle cx="${x}" cy="${y}" r="11"/><circle fill="#071e20" cx="${x}" cy="${y}" r="5"/>`).join('')}
 </g>
 <g opacity=".75" fill="#8ca989" stroke="#031c19" stroke-width="1">
 ${repeat(8,n=>`<circle cx="${164+10*n}" cy="119" r="3"/><circle cx="${328+9*n}" cy="287" r="3"/>`)}
 </g>
 <g transform="translate(47 43)">
 <rect width="132" height="70" rx="8" y="6" fill="#091f1d"/>
 <rect width="132" height="68" rx="8" fill="url(#shell)"/>
 <rect x="9" y="9" width="114" height="48" rx="4" fill="#9c9276"/>
 <rect x="12" y="13" width="108" height="43" rx="3" fill="#383329"/>
 ${repeat(3,n=>`<rect x="${29+31*n}" y="22" width="12" height="29" rx="2" fill="url(#brass)"/>`)}
 <rect x="46" y="-6" width="40" height="20" rx="3" fill="url(#shell)"/>
 </g>
 <g transform="translate(250 33)">
 <path d="M-7 2V69H109V2" stroke="#c8e5cc" stroke-width="2.5" fill="none"/>
 ${repeat(13,n=>`<rect x="${n*8}" y="1" width="6" height="58" rx="4" fill="url(#brass)"/>`)}
 </g>
 <g transform="translate(430 47)">
 <path d="M0 26h145" stroke="url(#brass)" stroke-width="8"/>
 <rect x="27" y="7" width="88" height="45" rx="7" fill="#091d19"/>
 <rect x="27" y="2" width="88" height="45" rx="7" fill="url(#steel)"/>
 <rect x="42" y="1" width="57" height="47" rx="6" fill="#1d2524"/>
 <path d="M47 8h46" stroke="#65716e" stroke-width="2"/>
 <circle cx="5" cy="26" r="8" fill="url(#brass)"/><circle cx="140" cy="26" r="8" fill="url(#brass)"/>
 </g>
 <g transform="translate(66 198)">
 <rect x="-7" y="-8" width="141" height="92" rx="6" fill="#26735c" stroke="#9fcea6" stroke-width="2"/>
 ${repeat(11,n=>`<rect x="${6+n*11}" y="2" width="6" height="64" fill="url(#steel)"/>`)}
 <rect x="1" y="10" width="126" height="50" rx="4" fill="#172724"/>
 <path d="M5 50V14H120" fill="none" stroke="#4f6057" stroke-width="2"/>
 <circle cx="10" cy="20" r="2.75" fill="#788681"/>
 </g>
 <g transform="translate(293 190)">
 <rect width="245" height="76" rx="11" fill="#091d1b"/>
 <rect width="245" height="68" rx="9" fill="url(#shell)"/>
 <rect x="18" y="11" width="209" height="44" rx="3" fill="#2d3a33"/>
 ${repeat(19,n=>`<rect x="${23+10.7*n}" y="21" width="5.5" height="24" rx="2" fill="url(#brass)"/>`)}
 <rect x="133" y="5" width="9" height="55" fill="#e4d7b7"/>
 <rect x="5" y="-7" width="11" height="68" rx="3" fill="url(#steel)"/>
 <rect x="228" y="-7" width="11" height="68" rx="3" fill="url(#steel)"/>
 </g>
 </svg>`;
}
function practiceBoard(d,issue){
 const entries=spotData(d,issue);
 const holder=by('spot');
 holder.innerHTML=`<h3>Spot readings</h3>
 <p>Select a test point. This diagram brings both faces together. In the game, press <kbd>4</kbd> in Parts to probe the exposed face. Test J1 before unplugging it. Lift the board to reach P1, L1 and C1. Open <kbd>J</kbd> → Measurements → Probe log to compare the first and latest readings.</p>
 <div class="split spotLayout">
 <div class="board" role="group" aria-label="Select one test point">${boardIllustration()}
  ${entries.map((point,n)=>`<button class="pointer p${n}" aria-label="${esc(point.code+' · '+point.title)}" data-spot="${n}">${esc(point.code)}</button>`).join('')}
 </div>
 <div class="spotMeter" role="status" aria-live="polite"></div>
 </div>`;
 const pins=list('.pointer',holder);
 function select(index){
  const p=entries[index];
  const display=n=>n==='OL'?'OL':n+' '+p.unit;
  pins.forEach((b,i)=>b.setAttribute('aria-pressed',String(i===index)));
  ask('.spotMeter',holder).innerHTML=`<div class="meta">${esc(p.code)} &nbsp; / &nbsp; ${esc(p.title)}</div>
  <div class="pair readouts"><div><span class="meta ${p.ok?'good':'warn'}">${p.ok?'✓ In range':'▼ Outside range'}</span><div class="big">${display(p.observed)}</div></div>
   <div><span class="meta good">After repair</span><div class="big">${display(p.ref)}</div></div></div>
   <div class="band">Reference &nbsp; / &nbsp; ${p.refText}</div>
   <p class="annotation">${p.detail}</p>`;
 }
 pins.forEach((button,index)=>button.addEventListener('click',()=>select(index)));
 select(0);
}

