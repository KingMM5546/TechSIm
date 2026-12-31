"""Read back the SVG points with a second decoder. No access to page internals."""
from build import verify

# Called with the case identified independently from all five observations.
# The order on the page intentionally differs from the raw variant ordering.
CATALOGUE = r"""
 const scopeRuns={traces:0,reference:0,samples:0,cursors:0};
 function inspectFrame(id,d,variant){
  if(!d.scope){check(false,'missing captures '+id);return}
  const block=q('#scope');
  check(!block.open,'scope initially folded '+id);
  block.open=true;
  const points=['Source','J1 jack','P1 edge','L1 out','C1 logic','Return'];
  check(a('#scopeEvents button span').map(n=>n.textContent).join('|')===['Sync',...d.scope.events].join('|'),'scope event labels '+id);
  for(let pair=0;pair<3;pair++){
   const letters=['A','B'];
   for(const [j,letter] of letters.entries()){
    const select=q('#scope'+letter);
    check([...select.options].map(o=>o.textContent).join('|')===points.join('|'),'scope jacks '+id);
    select.value=String(2*pair+j);
    select.dispatchEvent(new Event('change'));
   }
   const clip=q('#scopeGlass rect');
   if(!clip){check(false,'no rendered scope '+id);return}
   const top=Number(clip.getAttribute('y')),height=Number(clip.getAttribute('height')),width=Number(clip.getAttribute('width'));
   const cursor=q('#scopeCursor');
   const position=(id*97+pair*101)%1024;
   cursor.value=String(position);
   cursor.dispatchEvent(new Event('input'));
   check(Math.abs(parseFloat(q('#scopeTime').textContent)-position*d.scope.period/1024)<.00051,'cursor time '+id);
   for(const [j,letter] of letters.entries()){
    const jack=2*pair+j;
    for(const healthy of [false,true]){
     const key='sweep'+j+(healthy?'Ref':'Intake');
     const raw=(healthy?d.scope.reference:d.scope.frames[variant])[jack];
     const data=new DataView(Uint8Array.from(atob(raw),x=>x.charCodeAt(0)).buffer);
     const readback=(healthy?'Ref ':'')+(data.getUint16(position*2,true)/1000).toFixed(3)+' V';
     check(q((healthy?'#scopeBase':'#scopeValue')+letter).textContent===readback,'readout '+id+' '+key);
     scopeRuns.cursors++;
     if(healthy&&id%8!==0)continue;
     const poly=q('#'+key);
     if(!poly||poly.points.numberOfItems!==1025){check(false,'incomplete scope trace '+id+' '+key);continue}
     check(!!q('#scopePlot use[href="#'+key+'"]'),'trace is plotted '+id+' '+key);
     let match=true;
     for(let n=0;n<=1024;n++){
      const point=poly.points.getItem(n);
      const expected=data.getUint16((n%1024)*2,true);
      const millivolts=(.75-(point.y-top)/height)*8000;
      if(Math.abs(millivolts-expected)>.1||Math.abs(point.x-width*n/1024)>.005){match=false;break}
     }
     check(match,'scope data or frame closure '+id+' '+key);
     scopeRuns[healthy?'reference':'traces']++;
     scopeRuns.samples+=1024;
    }
   }
  }
  check(q('#solution').hidden&&!q('#solution').textContent&&q('#exercise').hidden,'no revealed answer '+id);
  block.open=false;
 }
"""

EXPECTED={'traces':960,'reference':120,'samples':1105920,'cursors':1920}

def reject_invalid(run,records):
    """Flawed captures exist only in this in-memory test copy."""
    sample=records[0]['scope']
    for key,bad in [('period',0),('events',['Only one']),('frames',sample['frames'][:-1]),
                    ('reference',sample['reference'][:5]),('reference',['BAD!']*6),
                    ('reference',['AA==']*6)]:
        original=sample[key]
        sample[key]=bad
        try:
            verify(records)
        except ValueError:
            run.check(True,'invalid scope '+key+' rejected')
        else:
            run.check(False,'invalid scope '+key+' accepted')
        finally:
            sample[key]=original

def exercise(run,settings):
    p=run.page
    loc=p.locator
    value=lambda s:loc(s).inner_text()
    press=p.keyboard.press
    click=p.click
    state=lambda s:loc(s).get_attribute('aria-pressed')
    def frame():
        loc('#scope').evaluate('(s)=>s.scrollIntoView({block:"start"})')
        run.ready()
    def default_card():
        return (value('#device')=='Wireless controller' and not loc('#solution').is_visible()
                and '1 of 5' in value('#evidence') and loc('#attempt').get_attribute('aria-expanded')=='false')
    run.check(default_card() and not loc('#scopePlot').is_visible(),'scope starts folded with practice private')
    p.focus('#scopeSummary')
    press('Enter')
    loc('#scopeHair').wait_for(state='visible')
    frame()
    run.snap('10-scope-reference')
    run.check(state('#scopeReference')=='true' and loc('#scopePlot use').count()==4,'two intake and two healthy traces')
    run.check(value('#scopeTime')=='2.156 ms' and value('#scopeNameA')=='A · Return','sample from normalized controller slot')
    click('#scopePin')
    loc('#scopeEvents button').nth(2).click()
    run.check(value('#scopeDelta')=='Δt 2 ms' and value('#scopeBaseA').startswith('ΔA '),'pin and measure across two slots')
    p.focus('#scopeCursor')
    old=int(loc('#scopeCursor').input_value())
    press('ArrowRight')
    run.check(int(loc('#scopeCursor').input_value())==old+1,'keyboard cursor advances one captured sample')
    click('#scopeReference')
    run.check(state('#scopeReference')=='false' and loc('#scopePlot use').count()==2,'hide nominal traces')
    box=loc('#scopeGlass rect').evaluate('(n)=>({x:+n.getAttribute("x"),width:+n.getAttribute("width")})')
    plot=loc('#scopePlot').bounding_box()
    left=plot['x']+box['x']
    middle=plot['y']+plot['height']/2
    p.mouse.move(left+box['width']*.25,middle)
    p.mouse.down()
    p.mouse.move(left+box['width']*.75,middle,steps=5)
    p.mouse.up()
    run.check(abs(int(loc('#scopeCursor').input_value())-768)<=2,'drag chart changes both samples')
    p.select_option('#scopeA','0')
    p.select_option('#scopeB','4')
    p.select_option('#scopeTimebase','0.1')
    run.check(int(loc('#scopeCursor').get_attribute('max'))-int(loc('#scopeCursor').get_attribute('min'))==128,'1 ms zoom on 8 ms frame')
    run.check(loc('#scopePan').is_visible(),'pan appears for a partial frame')
    p.focus('#scopePan')
    press('Home')
    run.check(loc('#scopeCursor').get_attribute('min')=='0','zoom pans to first sample')
    press('End')
    run.check(loc('#scopeCursor').get_attribute('max')=='1024' and state('#scopePin')=='true','last sample reachable with a pin off screen')
    frame()
    run.snap('10b-scope-window')
    p.select_option('#scopeGain','0.05')
    run.check('Widen' in value('#scopeRange'),'clipping warning')
    click('#scopeAC')
    run.check(value('#scopeAC')=='AC coupled' and abs(float(value('#scopeValueA').replace('−','-').split()[0]))<.03,'remove DC offset before scaling')
    p.select_option('#scopeTimebase','2')
    run.check(loc('#scopePlot use').count()==6 and not loc('#scopePan').is_visible(),'three repeated cycles are drawn using one stored frame')
    click('#scopeReference')
    frame()
    run.snap('11-scope-ripple')
    click('#scopeReset')
    run.check(loc('#scopeA').input_value()=='5' and state('#scopeReference')=='true'
              and state('#scopePin')=='false' and state('#scopeAC')=='false' and default_card(),'reset instrument without making a diagnosis')
    click('#scopeBack')
    run.check(not loc('#scopePlot').is_visible() and p.evaluate("document.activeElement.dataset.probe==='supply'"),'meter focus on close')
    click('#next')
    run.check(not loc('#scopePlot').is_visible() and not loc('#scopePlot svg').count(),'new ticket discards old presentation')
    click('[data-page=testers]')
    click('#openScope')
    run.check(loc('#scopeModel').text_content().startswith('Ticket 002') and p.evaluate("document.activeElement.id==='scopeSummary'"),'Tests opens current capture without swapping cases')
    run.check(default_card() and state('#scopeReference')=='true','scope does not supply diagnostic evidence')
    for width,height in settings:
        p.set_viewport_size({'width':width,'height':height})
        frame()
        run.bounds('scope controls '+str(width))
        fit=p.evaluate("""()=>{
          const box=document.querySelector('#scopePlot svg');
          const area=box.getBoundingClientRect();
          const labels=[...box.querySelectorAll('text')].map(n=>n.getBoundingClientRect());
          const inside=labels.every(l=>l.left>=area.left-1&&l.right<=area.right+1);
          const clear=labels.every((a,i)=>labels.slice(i+1).every(b=>
            a.right<=b.left+.5||a.left>=b.right-.5||a.bottom<=b.top+.5||a.top>=b.bottom-.5));
          return inside&&clear&&[...document.querySelectorAll('#scopeValues>div')].every(n=>n.scrollWidth<=n.clientWidth+1);
        }""")
        run.check(fit,'readouts and calibrated labels fit '+str(width))
        if width in (1280,390,320):run.snap('12-scope-'+str(width))
    p.set_viewport_size({'width':1280,'height':720})
    click('#next')
    click('#scopeSummary')
    frame()
    run.snap('13-scope-events')
    p.reload(wait_until='load')
    run.ready()
    run.check(default_card() and not loc('#scopePlot').is_visible(),'reload forgets cursor and current scope')

def touch(run,engine,bounds):
    """An emulated narrow touch device in the same installed browser."""
    ctx=engine.new_context(viewport={'width':375,'height':812},device_scale_factor=2,is_mobile=True,
                           has_touch=True,offline=True,reduced_motion='reduce')
    try:
        p=ctx.new_page()
        p.on('pageerror',lambda e:run.report['failures'].append('TOUCH SCRIPT ERROR '+str(e)))
        p.on('request',lambda r:run.report['requests'].append(r.url) if not r.url.startswith('file:///') else None)
        p.on('console',lambda e:run.report['console'].append(e.text) if e.type=='error' else None)
        p.set_default_timeout(12000)
        p.goto(run.dest.as_uri(),wait_until='load')
        p.tap('#scopeSummary')
        p.locator('#scopeHair').wait_for(state='visible')
        def settle():
            p.evaluate("()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))")
        settle()
        plot=p.locator('#scopePlot').bounding_box()
        run.check(plot['y']>=0 and plot['y']+plot['height']<812,'opening a folded scope brings its plot into the touch viewport')
        glass=p.locator('#scopeGlass rect').evaluate('(n)=>({left:+n.getAttribute("x"),width:+n.getAttribute("width")})')
        p.touchscreen.tap(plot['x']+glass['left']+glass['width']*.5,plot['y']+plot['height']*.5)
        run.check(abs(int(p.locator('#scopeCursor').input_value())-512)<=4,'touch chart to sample both channels')
        p.tap('#scopePin')
        p.locator('#scopeEvents button').nth(3).tap()
        run.check(p.locator('#scopeCursor').input_value()=='788' and 'Δt' in p.locator('#scopeDelta').inner_text(),'tap event and preserve the first point')
        p.select_option('#scopeTimebase','0.1')
        settle()
        run.check(not p.evaluate(bounds),'zoomed scope fits 375 CSS pixels at double density')
        p.locator('#scope').evaluate('(n)=>n.scrollIntoView({block:"start"})')
        p.screenshot(path=run.folder/'14-scope-touch.png',animations='disabled')
    finally:
        ctx.close()
