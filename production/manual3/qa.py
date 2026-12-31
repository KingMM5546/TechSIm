"""Playwright checks for the offline study companion. No live profile or game I/O."""
from pathlib import Path
import sys, json, os, traceback, argparse, platform
from datetime import datetime, timezone
from playwright.sync_api import sync_playwright
from preview import launch
import scope_qa, study_qa
from build import OUT,NAME,verify,sha,INSTRUMENTS,FIXTURES

SETTINGS=[(1280,720),(1920,1080),(1024,768),(768,1024),(390,844),(320,720)]
OVERFLOW="""()=>{
 const visible=n=>!!(n.offsetWidth||n.offsetHeight)&&getComputedStyle(n).visibility!=='hidden';
 const faults=[];
 if(document.documentElement.scrollWidth>innerWidth+1)faults.push('page clipped · '+document.documentElement.scrollWidth+' > '+innerWidth);
 const dialog=document.querySelector('dialog[open]');
 if(dialog&&dialog.scrollWidth>dialog.clientWidth+1)faults.push('dialog clipped');
 const controls=[...(dialog||document).querySelectorAll('button,summary,input,select,h1,h2,.big,.meta,.ladder,body>footer')].filter(visible);
 for(const node of controls){
  const r=node.getBoundingClientRect(); const name=node.tagName+' '+(node.id||node.textContent.trim()).slice(0,32);
  if(r.left<-.5||r.right>innerWidth+.5)faults.push(name+' crosses viewport');
  if(!['SELECT','INPUT'].includes(node.tagName)&&node.scrollWidth>node.clientWidth+1&&node.clientWidth>0)faults.push(name+' has internal overflow');
  if(['BUTTON','INPUT','SUMMARY','SELECT'].includes(node.tagName)&&r.height<39.5)faults.push(name+' too short · '+r.height);
 }
 for(const host of (dialog||document).querySelectorAll('nav,#contractTabs,#modelTabs,.trialGrid,#fixtureTabs,.scope-controls,#scopeEvents,.switcher,.caseactions .actions,.board,.filters,.probes,.guesses,.viewerbar .actions')){
  const nodes=[...host.querySelectorAll('button,input,select')].filter(visible);
  for(let i=0;i<nodes.length;i++)for(let j=i+1;j<nodes.length;j++){
   const a=nodes[i].getBoundingClientRect(),b=nodes[j].getBoundingClientRect();
   if(Math.max(a.left,b.left)<Math.min(a.right,b.right)-1&&Math.max(a.top,b.top)<Math.min(a.bottom,b.bottom)-1)faults.push('controls overlap in '+host.className);
  }
 }
 return [...new Set(faults)];
}"""
EXERCISE="""()=>{
 const records=JSON.parse(document.querySelector('#payload').textContent).devices;
 const q=s=>document.querySelector(s),a=s=>[...document.querySelectorAll(s)];
 const names=['supply','path','visual','response','load'];
 const val=r=>r.unit==='%'?(!r.suspect?'In range':r.value===0?'No link':'Off spec'):r.value>=999?'OL':(r.unit==='marks'?r.value+(r.value===1?' mark':' marks'):Number(r.value.toFixed(2))+' '+r.unit);
 const tested=new Set(),topics=new Set(),failures=[];
 """+scope_qa.CATALOGUE+"""
 let readings=0,needles=0;
 const check=(pass,detail)=>{if(!pass)failures.push(detail)};
 for(let id=0;id<160;id++){
  const d=records[Math.floor(id/8)];
  const captures={};
  check(q('#device').textContent===d.device,'device '+id);
  check(q('#tabCaptions').textContent.includes(d.method)&&q('#tabs [data-probe=response]').title.includes(d.method),'in-game test caption '+id);
  check(q('#solution').hidden&&!q('#solution').textContent,'hide '+id);
  check(q('#exercise').hidden,'exercise '+id);
  for(const key of names){
   q('[data-probe='+key+']').click();
   captures[key]=[q('#readings .big').textContent,q('#annotation').textContent];
   check(a('#readings .big')[1].textContent===val(d.healthy[key]),'healthy '+id+' '+key);
   check(!!q('#drawing svg'),'diagram '+id+' '+key);
   check(!/undefined|NaN|Infinity/.test(q('#drawing').innerHTML),'drawing '+id+' '+key);
   readings++;
  }
  const matches=d.cases.filter(c=>names.every(n=>val(c.readings[n])===captures[n][0]&&c.readings[n].detail===captures[n][1]));
  check(matches.length===1,'uniqueness '+id);
  if(!matches.length)break;
  const c=matches[0];
  inspectFrame(id,d,c.variant);
  tested.add(d.kind+'-'+c.variant);topics.add(c.key);
  q('#attempt').click();
  check(q('#guesses').childElementCount===8&&a('#guesses button:enabled').length===8,'choices '+id);
  const option=a('#guesses button').find(b=>b.textContent===c.title);
  check(!!option,'name '+id);
  option?.click();
  check(q('#solutionTitle')?.textContent===c.title,'solution '+id);
  check(q('#solution').textContent.includes(c.lesson),'lesson '+id);
  check(q('#solution').textContent.indexOf('undefined')===-1,'undefined '+id);
  check(q('#partList').textContent.includes(d.module),'module '+id);
  check(a('#partList .fasteners b').map(n=>n.textContent).join()===d.screws.join(),'profile '+id);
  if(c.variant===0)check(a('.instructions li').length===d.service.length,'steps '+id);
  if(c.variant){
    const refs=[[],['p1'],['j1'],['l1','l1_clip'],['c1'],['j1','l1','l1_clip'],['p1','c1'],[]];
    check(a('#solution [data-compare]').map(b=>b.dataset.compare).join()===refs[c.variant].join(),'paired references '+id);
    check(a('#solution [data-ref]').map(n=>n.dataset.ref).join()===refs[c.variant].map(name=>'fixtures/'+name).join(),'accurate hardware in answer '+id);
    const instructions=q('.instructions').innerText;
    check(instructions.includes('H toggles')&&instructions.includes('press V'),'physical access '+id);
    const reverse=[...d.access.front].reverse().map(n=>d.parts[n][0]).join(' → ');
    check(instructions.includes('LIFT / PCB')===![2,7].includes(c.variant),'correct board depth '+id);
    if(![2,7].includes(c.variant))check(instructions.includes(reverse),'correct refit sequence '+id);
    if(c.variant===7)for(const n of d.access.cover){
      const cover=d.parts[n][0];
      check(instructions.indexOf(cover)>0&&instructions.indexOf(cover)<instructions.indexOf(d.module)&&instructions.lastIndexOf(cover)>instructions.lastIndexOf(d.module),'partial clearance '+id);
    }
    const bad=[[ ],[1],[0],[2],[3],[0,2],[1,3],[4]][c.variant];
    check(a('#spot .pointer').length===5,'points '+id);
    for(const [j,point] of a('#spot .pointer').entries()){
      point.click();
      check(!!q('#spot .spotMeter .warn')===bad.includes(j),'probe symptom '+id+' '+j);
      check(a('#spot [aria-pressed=true]').length===1,'probe activation '+id);
      if(j===4)check(q('#spot .spotMeter').textContent.includes(d.module),'probe name '+id);
      needles++;
    }
  }
  q('#next').click();
 }
 return {cases:tested.size,lessons:topics.size,readings,needles,failures,scopeRuns};
}"""
class Run:
    def __init__(self,dest,out,strict):
        self.dest=dest; self.folder=out; self.strict=strict
        self.folder.mkdir(parents=True,exist_ok=True)
        self.report={'source':sha(dest),'time':datetime.now(timezone.utc).isoformat(),'platform':platform.platform(),'receipts':[],'failures':[],'console':[],'requests':[]}
    def check(self,test,label):
        self.report['receipts' if test else 'failures'].append(label)
        if not test:print('FAIL',label,flush=True)
    def bounds(self,label):
        issues=self.page.evaluate(OVERFLOW)
        self.check(not issues,label+' '+str(issues))
    def ready(self):
        # currentSrc can be blank for a freshly attached file URL. Check src
        # itself and wait through any error fallback before inspecting pixels.
        self.page.wait_for_function("""()=>Array.from(document.images).every(i=>
            !i.offsetParent||!i.getAttribute('src')||i.complete)""")
        self.page.evaluate("""async()=>{
            const visible=Array.from(document.images).filter(i=>i.offsetParent&&i.getAttribute('src'));
            await Promise.all(visible.map(i=>i.decode().catch(()=>{})));
            await new Promise(fn=>requestAnimationFrame(()=>requestAnimationFrame(fn)));
        }""")
    def snap(self,name,full=False):
        self.ready()
        self.page.screenshot(path=self.folder/(name+'.png'),full_page=full,animations='disabled')
    def checkInput(self):
        p=self.page
        p.goto(self.dest.as_uri(),wait_until="load")
        self.ready()
        self.check(p.url.startswith('file:///'),'direct launch from disk')
        self.check(p.locator('#device').text_content()=='Wireless controller','wireless controller first')
        self.snap('00-controller')
        self.bounds('initial')
        key=p.keyboard.press;click=p.click
        mark=lambda:p.evaluate("document.activeElement.id")
        key('Tab')
        self.check(p.evaluate("document.activeElement.classList.contains('skip')"),'skip link first')
        key('Tab');self.check(p.evaluate("document.activeElement.dataset.page==='casebook'"),'nav next')
        key('Tab');key('Enter');self.check(p.locator('#guide').is_visible(),'open day guide by keyboard')
        self.snap('01-day')
        click('[data-page=casebook]')
        p.focus('#browse');key('Enter')
        self.check(mark()=='query','index autofocus')
        self.snap('02-index')
        self.bounds('index')
        self.check(p.locator('#pageNext').evaluate('(n)=>n.getBoundingClientRect().bottom<=n.closest("dialog").getBoundingClientRect().bottom'),'index pager entirely visible at 720p')
        key('Shift+Tab')
        self.check(mark()=='dismiss','modal reverse tab')
        key('Escape');self.check(mark()=='browse' and not p.locator('#index').is_visible(),'modal escape and focus return')
        click('#browse');p.fill('#query','zz/no_matches!')
        self.check(p.locator('#matches button').count()==0,'zero results')
        self.check(p.locator('#device').text_content()=='Wireless controller','index draft does not switch ticket')
        key('Escape')
        self.check(not p.locator('#index').is_visible() and mark()=='browse','escape with query restores opener')
        click('#browse')
        click('#clear')
        self.check('160 cases' in p.locator('#matchCount').text_content(),'clear filters')
        click('#pageNext');self.check('2 / 20' in p.locator('#pageNo').text_content(),'next index page')
        click('#pageBack')
        p.select_option('#filterTester','Thermal probe')
        self.check('40 cases' in p.locator('#matchCount').text_content(),'filter by thermal tester')
        p.select_option('#filterFault','pair')
        self.check('10 cases' in p.locator('#matchCount').text_content(),'thermal combined faults')
        p.select_option('#filterKind','pc')
        self.check('2 cases' in p.locator('#matchCount').text_content(),'filter to two PC faults')
        click('#clear');p.fill('#query','wheel encoder')
        self.check('1 case found' in p.locator('#matchCount').text_content(),'search by fault label')
        click('#matches button')
        self.check(p.locator('#device').text_content()=='Wireless mouse','ticket switched by index')
        click('#browse');click('#clear');click('#matches button[data-id="0"]')
        click('#hero button')
        self.check(p.locator('#viewer').is_visible(),'full photo viewer')
        self.check(mark()=='size','viewer focus')
        key('Enter')
        self.check(p.locator('#picture').evaluate('(n)=>n.clientWidth===n.naturalWidth&&n.clientWidth>1280'),'native pixel size')
        self.check(p.evaluate('document.activeElement.classList.contains("canvas")'),'arrows can pan focus')
        key('Escape')
        self.check(p.evaluate('document.querySelector("#hero button")===document.activeElement'),'image return focus')
        click('#attempt')
        self.check(p.locator('#guesses button:enabled').count()==0,'insufficient evidence keeps guesses closed')
        click('#review')
        click('[data-probe=visual]')
        self.check(p.locator('#guesses button:enabled').count()==8,'two decisive readings')
        p.get_by_role('button',name='Cracked link',exact=True).click()
        self.check(p.locator('#verdict').is_visible() and p.locator('#guesses button:enabled').count()==0,'wrong call and feedback')
        click('[data-probe=visual]')
        self.check(p.locator('#guesses button:enabled').count()==0,'repeat does not unlock')
        click('[data-probe=path]')
        self.check(p.locator('#guesses button:enabled').count()==7,'rejected call stays blocked')
        p.locator('#exercise').evaluate('(x)=>x.scrollIntoView({block:"center"})')
        self.snap('03-diagnose')
        p.get_by_role('button',name='Battery lead',exact=True).click()
        self.check(p.locator('#solutionTitle').text_content()=='Battery lead','correct guess opens lesson')
        click('#hideSolution');self.check(mark()=='reveal','focus restored after hide')
        # A physical module can be visible, yet still needs a response test.
        click('#browse');click('#clear');click('#matches button[data-id="2"]')
        click('[data-probe=visual]');click('#attempt')
        self.check(p.locator('#guesses button:enabled').count()==0 and 'Reproduce' in p.locator('#qnote').text_content(),'visual alone cannot prove a powered accessory')
        click('[data-probe=response]')
        self.check(p.locator('#guesses button:enabled').count()==8,'response substantiates the visible defect')
        click('#browse');click('#clear');click('#matches button[data-id="0"]')
        click('#reset');self.check(p.locator('#tabs [data-seen]').count()==1,'reset')
        click('#browse');p.select_option('#filterKind','pad');p.select_option('#filterFault','5');click('#matches button')
        click('[data-probe=path]')
        self.snap('04-combined')
        click('#reveal')
        self.check(p.locator('#solutionTitle').text_content()=='Harness + link','two fault explanation')
        click('[data-spot="2"]')
        self.check(p.locator('.spotMeter .big').first.text_content()=='OL','open link')
        p.locator('#solution').evaluate('(x)=>x.scrollIntoView({block:"start"})')
        self.snap('05-board')
        click('[data-spot="3"]')
        self.check(p.locator('.spotMeter .big').first.text_content()=='0.63 V','card junction reference')
        self.check(p.locator('#spot .pointer[aria-pressed=true]').count()==1,'one active probe')
        click('#hardware summary')
        click('#hardware .component-list button[aria-controls=part-0]')
        self.check(p.locator('#part-0').is_visible() and len(p.locator('#part-0').inner_text())>36,'board function note')
        click('#hardware .component-list button[aria-controls=part-0]')
        self.check(p.locator('#part-0').is_hidden(),'close part note')
        p.locator('#hardware').evaluate('(x)=>x.scrollIntoView({block:"start"})')
        self.snap('06-parts')
        click('#next')
        self.check(p.locator('#solution').is_hidden() and p.locator('#tabs [data-seen]').count()==1,'new ticket clears observations')
        click('[data-page=testers]')
        click('[data-lesson=response]')
        self.snap('07-tests')
        click('#example')
        self.check(p.locator('#device').text_content()=='Mechanical keyboard' and p.locator('#tabs [aria-pressed=true]').inner_text()=='Response','open tested example')
        click('[data-page=workshop]')
        self.check(p.locator('#albums li').count()==25,'25 tracks')
        self.check(p.locator('#ranks>div').count()==7,'seven levels')
        self.check(p.locator('#briefs article').count()==3,'three PC clients')
        p.locator('#commissions').evaluate('(x)=>x.scrollIntoView({block:"start"})')
        self.snap('08-custom-pcs')
        p.locator('#albums').evaluate('(x)=>x.scrollIntoView({block:"start"})')
        self.snap('09-radio')
        p.reload(wait_until='load')
        self.check(p.locator('#device').text_content()=='Wireless controller' and not p.locator('#solution').is_visible(),'page reload is private and resets study')

    def profiles(self):
        p=self.page
        p.click('#browse');p.click('#clear');p.select_option('#filterKind','keyboard');p.select_option('#filterFault','6');p.click('#matches button')
        p.click('[data-probe=load]');p.click('#reveal');p.click('#hardware summary')
        for width,height in SETTINGS:
            p.set_viewport_size({'width':width,'height':height})
            p.click('[data-page=casebook]')
            self.bounds('case and solution '+str(width))
            if width in [390,320]:
                self.snap(str(width)+'-layout')
                p.locator('#spot').evaluate('(n)=>n.scrollIntoView({block:"start"})')
                self.snap(str(width)+'-board')
            p.click('#browse')
            self.bounds('filters '+str(width))
            p.keyboard.press('Escape')
            for chapter in ['guide','testers','workshop']:
                p.click('[data-page='+chapter+']')
                self.bounds(chapter+' '+str(width))
        p.set_viewport_size({'width':1280,'height':720})
        p.reload(wait_until='load')
        self.ready()
    def checkMissing(self):
        p=self.page
        p.route("**/Illustrations/**",lambda req:req.abort())
        p.reload(wait_until='load')
        p.locator('.missing').first.wait_for(state='visible')
        self.check('Illustrations' in p.locator('#hero .missing').text_content(),'missing art reported')
        p.click('[data-probe=visual]');p.click('#reveal')
        self.check(p.locator('#solutionTitle').text_content()=='Battery lead','missing art still readable')
        p.reload(wait_until='load')
    def run(self,engine,quick=False):
        context=engine.new_context(viewport={'width':1280,'height':720},offline=True,device_scale_factor=1,reduced_motion='reduce')
        p=self.page=context.new_page()
        p.set_default_timeout(18000)
        self.report['browser']=engine.version
        p.on('pageerror',lambda e:self.report['failures'].append('SCRIPT ERROR '+str(e)))
        p.on('console',lambda e:self.report['console'].append(e.text) if e.type=='error' else None)
        p.on('request',lambda r:self.report['requests'].append(r.url) if not r.url.startswith('file:///') else None)
        p.goto(self.dest.as_uri(),wait_until='load')
        study_qa.run(self,SETTINGS)
        print('Specialist instruments and fixture studies complete',flush=True)
        self.checkInput()
        print('Native input cycle complete',flush=True)
        self.profiles()
        print('Viewport matrix complete',flush=True)
        scope_qa.exercise(self,SETTINGS)
        scope_qa.touch(self,engine,OVERFLOW)
        print('Oscilloscope interactions complete',flush=True)
        self.check(not self.report['requests'],'no outside requests')
        self.check(not [x for x in self.report['console'] if 'ERR_FILE_NOT_FOUND' not in x],'no browser errors before negative controls')
        self.report['console_before_negative']=self.report['console'].copy()
        self.report['console']=[]
        # Intentional negative controls are isolated in the temporary browser.
        p.evaluate('document.querySelector("#browse").style.width="4000px";document.querySelector("#browse").style.flexShrink=0')
        self.check(bool(p.evaluate(OVERFLOW)),'overflow detector positive control')
        sample=p.evaluate('JSON.parse(document.getElementById("payload").textContent).devices')
        scope_qa.reject_invalid(self,sample)
        sample[0]['cases'][7].pop('title')
        rejected=False
        try:verify(sample)
        except (KeyError,ValueError):rejected=True
        self.check(rejected,'blank lesson rejected')
        self.checkMissing()
        study_qa.missing(self)
        p.reload(wait_until='load')
        if not quick:
            proof=p.evaluate(EXERCISE)
            self.report['scope']=proof.pop('scopeRuns')
            self.check(self.report['scope']==scope_qa.EXPECTED,'1,080 traces against every exported sample and 1,920 independent cursor readouts')
            print('Scope catalogue',self.report['scope'],flush=True)
            self.report['coverage']=proof
            self.check(proof=={'cases':160,'lessons':46,'readings':800,'needles':700,'failures':[]},'all cases via DOM buttons, five readings per case, five spot readings per board')
            print('Case catalogue',str(proof)[:350],flush=True)
        self.check(not self.report['requests'],'catalogue and scope stay offline')
        context.close()
        if self.strict:
            root=self.dest.parent/'Illustrations'
            files={file.relative_to(root).as_posix() for file in root.rglob('*.png')}
            portraits={path for path in files if path.startswith('instruments/')}
            self.check(portraits=={'instruments/'+key+'.png' for key in INSTRUMENTS},'All 13 instrument portraits alongside manual')
            self.check(len(files-portraits)==64 and {'fixtures/'+key+'.png' for key in FIXTURES}<=files,'All 64 plates alongside manual including ten paired close-ups')
            self.check(not self.report['console_before_negative'],'no missing art during main run')
    def receipt(self):
        self.report['negative_console_count']=len(self.report['console'])
        self.report['console']=list(set(self.report['console']))[:6]
        self.report['receipts_count']=len(self.report['receipts'])
        self.report['author']={p.name:sha(p) for p in Path(__file__).parent.iterdir() if p.is_file()}
        (self.folder/'report.json').write_text(json.dumps(self.report,indent=2,ensure_ascii=False),encoding='utf8')
        print(len(self.report['receipts']),'passes;',len(self.report['failures']),'problems',flush=True)
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--dest','--html',type=Path,default=OUT/NAME)
    parser.add_argument('--out',type=Path,default=OUT/'checks')
    parser.add_argument('--strict',action='store_true')
    parser.add_argument('--quick',action='store_true')
    args=parser.parse_args()
    review=Run(args.dest.absolute(),args.out,args.strict)
    try:
        with sync_playwright() as runner:
            with launch(runner) as p:review.run(p,args.quick)
    except Exception as e:
        review.report['failures'].append(traceback.format_exc())
        traceback.print_exc()
    finally:review.receipt()
    sys.exit(1 if review.report['failures'] else 0)

