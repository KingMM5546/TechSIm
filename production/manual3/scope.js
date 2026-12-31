// The instrument consumes a single frozen cycle of the game's intake fixture.
// The x-coordinate and the movable pin use absolute integer sample positions.
// Horizontal zoom repeats that cycle, never stretching or inventing an edge.
const waveReader=(()=>{
 const root=by('scope'),plot=by('scopePlot'),slider=by('scopeCursor');
 const N=1024,pins=['Source','J1 jack','P1 edge','L1 out','C1 logic','Return'];
 const slots=[.107,.27,.52,.77].map(time=>Math.round(time*N));
 const colors=['#91ecbf','#ffcc7d'];
 const letters=['A','B'];
 const gainText=v=>v<.2?num(1000*v)+' mV':num(v)+' V';
 const ms=t=>num(t,3)+' ms';
 const clamp=(v,lo,hi)=>Math.min(hi,Math.max(lo,v));
 const option=(id,label,value)=>by(id).add(new Option(label,String(value)));
 let record,period,variant,samples,channel,ac,reference,scale,span,left,cursor,pin,grid,drag;
 for(const ch of letters)pins.forEach((name,index)=>option('scope'+ch,name,index));
 option('scopeTimebase','Full frame','frame');
 for(const v of [.1,.2,.5,1,2,5])option('scopeTimebase',ms(v),v);
 for(const v of [.02,.05,.1,.2,.5,1,2])option('scopeGain',gainText(v),v);

 function decode(raw){
  const bytes=atob(raw);
  const data=new Uint16Array(N);
  let sum=0;
  for(let i=0;i<N;i++){
   const mv=bytes.charCodeAt(2*i)|(bytes.charCodeAt(2*i+1)<<8);
   sum+=mv;
   data[i]=mv;
  }
  return {data,mean:sum/N};
 }
 function capture(ch,healthy){
  const jack=channel[ch],key=jack+(healthy?6:0);
  if(!samples[key])samples[key]=decode((healthy?record.reference:record.frames[variant])[jack]);
  return samples[key];
 }
 function sample(ch,n,healthy=false){
  const trace=capture(ch,healthy);
  return trace.data[n%N]-(ac?trace.mean:0);
 }
 function voltage(mv){
  const v=Math.round(mv);
  return (v/1000).toFixed(3).replace('-','−')+' V';
 }
 function millivolts(mv){
  const delta=Math.round(mv);
  return (delta>0?'+':'')+String(delta).replace('-','−')+' mV';
 }
 function voltsY(mv){
  return grid.top+grid.height*((ac?.5:.75)-mv/(scale*8000));
 }
 function timeX(n){
  return grid.x+(n-left)*grid.width/span;
 }
 function reset(){
  channel=[5,1];
  reference=true;
  ac=false;
  scale=1;
  span=N;
  left=0;
  cursor=slots[1];
  pin=null;
  drag=null;
  grid=null;
  by('scopeA').value='5';
  by('scopeB').value='1';
  by('scopeGain').value='1';
  by('scopeTimebase').value='frame';
  updateControls();
 }
 function setCase(ticket){
  root.open=false;
  record=ticket.device.scope;
  show('scope',!!record);
  show('scopeLesson',!!record);
  if(!record)return;
  period=record.period;
  variant=ticket.issue.variant; // Individual devices have different ticket orders.
  samples=[];
  plot.replaceChildren();
  text('scopeModel','Ticket '+pad(ticket.id+1,3)+'   /   '+ticket.device.model);
  text('scopePeriod',ms(period)+' per frame');
  const names=['Sync',...record.events];
  by('scopeEvents').replaceChildren(...names.map((event,i)=>{
   const button=document.createElement('button');
   button.type='button';
   button.innerHTML=`<b aria-hidden="true">${i||'S'}</b><span>${esc(event)}</span>`;
   button.setAttribute('aria-label',(i?'Event '+i+' · ':'')+event+' at '+ms(period*slots[i]/N));
   button.addEventListener('click',()=>seekSlot(i));
   return button;
  }));
  reset();
 }
 function updateControls(){
  for(const [id,pressed] of [['scopeReference',reference],['scopeAC',ac],['scopePin',pin!==null]])
   by(id).setAttribute('aria-pressed',String(pressed));
  text('scopeAC',ac?'AC coupled':'DC coupled');
  text('scopePin',pin===null?'Pin cursor':'Release pin');
  text('scopeCoupling',ac?'AC subtracts each line’s mean. Try 50 mV per division to study ripple.':'DC measures voltage from fixture ground. Try two points on the same feed.');
  show('scopeRefLegend',reference);
  show('scopePanGroup',span<N);
  for(const [c,letter] of letters.entries())text('scopeName'+letter,letter+' · '+pins[channel[c]]);
 }
 function updateCursor(n){
  if(!grid)return;
  cursor=clamp(Math.round(n),left,Math.floor(left+span));
  slider.value=String(cursor);
  const px=timeX(cursor);
  by('scopeHair').setAttribute('transform',`translate(${px} 0)`);
  const stamp=ms(cursor*period/N);
  text('scopeTime',stamp);
  text('scopeDelta',pin===null?'Cursor':'Δt '+ms(Math.abs(cursor-pin)*period/N));
  const spoken=[stamp];
  for(const [c,letter] of letters.entries()){
   const mv=sample(c,cursor),nominal=sample(c,cursor,true);
   const y=voltsY(mv),dot=by('scopeDot'+letter);
   dot.setAttribute('cy',String(y));
   dot.setAttribute('visibility',y>=grid.top&&y<=grid.bottom?'visible':'hidden');
   const read=by('scopeValue'+letter);
   read.textContent=voltage(mv);
   const baseline=by('scopeBase'+letter);
   baseline.textContent=pin!==null?'Δ'+letter+' '+millivolts(mv-sample(c,pin)):reference?'Ref '+voltage(nominal):'';
   spoken.push(letter+' '+pins[channel[c]]+' '+voltage(mv)+(reference?', healthy '+voltage(nominal):''));
  }
  for(const [i,b] of [...by('scopeEvents').children].entries()){
   if(slots[i]===cursor%N)b.setAttribute('aria-current','true');
   else b.removeAttribute('aria-current');
  }
  slider.setAttribute('aria-valuetext',spoken.join('. '));
 }
 function seekSlot(index){
  const target=slots[index];
  const lo=Math.max(0,Math.ceil((left-target)/N));
  const hi=Math.floor((left+span-target)/N);
  if(hi<lo){
   cursor=target;
   left=clamp(Math.round(target-span*.5),0,Math.ceil(N-span));
  }else cursor=target+N*clamp(Math.round((cursor-target)/N),lo,hi);
  redraw();
  announce(slider.getAttribute('aria-valuetext'));
 }
 function zoom(){
  const option=by('scopeTimebase').value;
  const fraction=(cursor-left)/span;
  span=option==='frame'?N:10*Number(option)*N/period;
  // Move a cursor on a repeated frame back to the same physical sample
  // if it would fall outside the shorter window.
  if(cursor>span&&cursor>=N)cursor%=N;
  left=span>=N?0:clamp(Math.round(cursor-fraction*span),0,Math.ceil(N-span));
  if(left+span<cursor)left++;
  if(pin!==null&&pin>=N&&pin>left+span)pin%=N;
  updateControls();
  redraw();
 }
 function screen(width,height){
  const x=39,top=27,right=width-17,bottom=height-25;
  const w=right-x,h=bottom-top;
  grid={x,top,right,bottom,width:w,height:h};
  const ink='#bfd6ca',mint='#a1c6b9',faint='#28514b',strong='#53736a',gold='#ffcf83';
  const font=width<380?12:13;
  const content=[];
  const line=(x1,y1,x2,y2,color,weight=1,extra='')=>content.push(`<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${color}" stroke-width="${weight}" ${extra}/>`);
  const label=(x,y,value,align='middle',color=ink)=>content.push(`<text x="${x}" y="${y}" text-anchor="${align}" fill="${color}" style="font-size:${font}px">${value}</text>`);
  const unit=scale<.2?1000:1;
  content.push(`<defs><clipPath id="scopeGlass"><rect x="${x}" y="${top}" width="${w}" height="${h}"/></clipPath></defs>`);
  content.push(`<rect x="${x}" y="${top}" width="${w}" height="${h}" fill="#082625"/>`);
  label(2,15,unit===1?'V':'mV','start');
  label(width-1,15,'ms','end');
  for(let i=0;i<=8;i++){
   const v=(ac?4:6)-i,y=top+i*h/8;
   line(x,y,right,y,v===0?strong:faint,v===0?1.6:1);
   if(!(i%2))label(x-8,y+4,num(v*scale*unit,3).replace('-','−'),'end');
  }
  for(let i=0;i<=10;i++){
   const dx=x+i*w/10;
   line(dx,top,dx,bottom,i===5?strong:faint);
   if(!(i%(w>=370?2:5)))label(dx,bottom+18,num((left+span*i/10)*period/N,3),!i?'start':i===10?'end':'middle');
  }
  // Number the expected slots in every visible cycle. At wide timebases
  // there is room only for each cycle's sync marker.
  const fullWidth=w*N/span;
  for(let cycle=0;cycle*N<left+span;cycle++){
   for(const [i,n] of slots.entries()){
    if(i&&fullWidth<140)continue;
    const px=timeX(n+cycle*N);
    if(px<x||px>right)continue;
    line(px,top-5,px,bottom,strong,1,'stroke-dasharray="2 5"');
    if(fullWidth>34&&px<right-10)label(px,15,i||'S','middle',mint);
   }
  }
  content.push('<g clip-path="url(#scopeGlass)">');
  let clipped=false;
  function trace(c,ref){
   const row=capture(c,ref);
   const points=[];
   const count=Math.ceil((left+span)/N);
   for(let i=0;i<=N;i++){
    const y=voltsY(row.data[i%N]-(ac?row.mean:0));
    if(i>=left&&i<=left+span&&(y<top||y>bottom))clipped=true;
    points.push((i*w/span).toFixed(3)+','+y.toFixed(3));
   }
   const key='sweep'+c+(ref?'Ref':'Intake');
   content.push(`<defs><polyline id="${key}" points="${points.join(' ')}" fill="none" stroke="${colors[c]}" stroke-width="${ref?1.8:c?3.5:2.1}" stroke-linecap="round" stroke-linejoin="round" ${ref?'stroke-dasharray="5 5" opacity=".77"':''}/></defs>`);
   for(let repeat=0;repeat<count;repeat++)content.push(`<use href="#${key}" x="${timeX(repeat*N)}"/>`);
  }
  if(reference){trace(1,true);trace(0,true)}
  trace(1,false);trace(0,false);
  if(pin!==null&&pin>=left&&pin<=left+span){
   const px=timeX(pin);
   line(px,top,px,bottom,gold,1.8,'stroke-dasharray="3 4"');
   content.push(`<path d="M${px-6} ${top}h12l-6 9z" fill="${gold}"/>`);
  }
  if(pin!==null&&(pin<left||pin>left+span)){
   const side=pin<left?x:right;
   const sign=pin<left?1:-1;
   content.push('<path d="M'+side+' '+(top+10)+'l'+sign*10+' -6v12z" fill="'+gold+'"/>');
  }
  content.push('</g><g id="scopeHair">');
  line(0,top,0,bottom,'#fff6de',1.4);
  for(const c of [1,0]){
   content.push(`<circle id="scopeDot${letters[c]}" r="${c?6:4}" fill="${colors[c]}" stroke="#092826" stroke-width="1.6"/>`);
  }
  content.push('</g>');
  plot.innerHTML=`<svg aria-hidden="true" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${height}">${content.join('')}</svg>`;
  text('scopeRange',clipped?'Widen V/div':ms(period*span/(10*N))+'/div');
  by('scopeRange').classList.toggle('clipped',clipped);
 }
 function redraw(){
  if(!record||!root.open||page!=='casebook'||plot.clientWidth<100)return;
  screen(plot.clientWidth,plot.clientHeight);
  if(span<N){
   const pan=by('scopePan');
   const start=ms(left*period/N);
   pan.max=String(Math.ceil(N-span));
   pan.value=String(left);
   pan.setAttribute('aria-valuetext',start);
   text('scopeStart',start);
  }
  slider.min=String(left);
  slider.max=String(Math.floor(left+span));
  updateCursor(cursor);
 }
 function point(event){
  if(!grid)return;
  const x=event.clientX-plot.getBoundingClientRect().left;
  updateCursor(left+span*(x-grid.x)/grid.width);
 }
 plot.addEventListener('pointerdown',e=>{
  if(!grid||!e.isPrimary||e.button!==0)return;
  drag=e.pointerId;
  plot.setPointerCapture(drag);
  slider.focus({preventScroll:true});
  point(e);
 });
 plot.addEventListener('pointermove',e=>{if(e.pointerId===drag)point(e)});
 plot.addEventListener('lostpointercapture',()=>{drag=null});
 slider.addEventListener('input',()=>updateCursor(Number(slider.value)));
 by('scopePan').addEventListener('input',event=>{
  if(span>=N)return;
  const next=Number(event.currentTarget.value);
  cursor+=next-left;
  left=next;
  redraw();
 });
 for(const [index,id] of ['scopeA','scopeB'].entries()){
  by(id).addEventListener('change',()=>{channel[index]=Number(by(id).value);updateControls();redraw()});
 }
 by('scopeTimebase').addEventListener('change',zoom);
 by('scopeGain').addEventListener('change',()=>{scale=Number(by('scopeGain').value);redraw()});
 on('scopeAC',()=>{ac=!ac;updateControls();redraw()});
 on('scopeReference',()=>{reference=!reference;updateControls();redraw()});
 on('scopePin',()=>{pin=pin===null?cursor:null;updateControls();redraw()});
 on('scopeReset',()=>{reset();redraw();announce('Scope reset. Return and J1, one full frame.')});
 on('scopeBack',()=>{root.open=false;toMeter()});
 on('openScope',()=>{
  nav('casebook',false);
  root.open=true;
  jump(by('scopeSummary'),false);
  root.scrollIntoView({block:'start',behavior:'instant'});
  redraw();
 });
 root.addEventListener('toggle',()=>{
  if(!root.open||page!=='casebook')return;
  redraw();
  const top=root.getBoundingClientRect().top;
  if(top<0||top>innerHeight*.25)root.scrollIntoView({block:'start',behavior:'instant'});
 });
 new ResizeObserver(redraw).observe(plot);
 return {setCase,redraw};
})();
