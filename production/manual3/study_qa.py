"""Physical bench references and spoiler-safe specialist lessons. Disk-only browser QA."""
from build import INSTRUMENTS,FIXTURES

def choose(page,kind,fault):
    page.click('#browse')
    page.click('#clear')
    page.select_option('#filterKind',kind)
    page.select_option('#filterFault',str(fault))
    page.click('#matches button')

def show(page,selector):
    page.locator(selector).evaluate('(el)=>el.scrollIntoView({block:"start"})')

def run(review,sizes):
    p=review.page
    click=p.click
    check=review.check
    key=p.keyboard.press
    data=p.evaluate('JSON.parse(document.getElementById("payload").textContent).specialists')
    stages=data['groups']
    art=review.dest.parent/'Illustrations'
    ready=review.ready
    label=lambda css:p.locator(css).inner_text()
    visible=lambda css:p.locator(css).is_visible()
    focused=lambda css:p.evaluate('(css)=>document.querySelector(css)===document.activeElement',css)
    def examples():
        return [img.get_attribute('src') for img in p.locator('#fixturePair img').all()]
    # A return from the macro section should preserve the ticket and chosen point.
    choose(p,'pc',5)
    check(not p.locator('[data-compare]').count(),'solutions contain no early hints')
    click('[data-probe=path]')
    click('#reveal')
    click('[data-spot="2"]')
    steps=label('.instructions')
    check('graphics card covers two board screws' in steps and 'Chassis tray →' not in steps,'PC carrier stays beneath the board')
    check('CPU cooler (4 screws) → Processor (4 screws)' in steps and 'Processor → CPU cooler' in steps,'cooler and processor in opposite lift and refit order')
    p.focus('[data-compare="j1"]')
    key('Enter')
    check(visible('#testers') and focused('#fixtureTitle'),'jump to close-ups with keyboard')
    for id in ['j1','p1','l1','l1_clip','c1']:
        click('[data-fixture="'+id+'"]')
        ready()
        names=[id,id+('_lift' if id=='c1' else '_ok')]
        paths=[f'fixtures/{n}.png' for n in names]
        loaded=[path for path in paths if (art/path).is_file()]
        if review.strict:check(len(loaded)==2,'both original files '+id)
        check(examples()==['Illustrations/'+path for path in loaded],'correct pair '+id)
        check(p.locator('#fixturePair figcaption').count()==2 and p.locator('#fixturePair .missing').count()==2-len(loaded),'two captions survive unavailable plates '+id)
        check(p.locator('#fixturePair img').evaluate_all('imgs=>imgs.every(i=>i.naturalWidth>=2048&&i.naturalWidth*9===i.naturalHeight*16)'),'plate dimensions '+id)
        check(p.locator('#fixtureTabs [aria-pressed=true]').count()==1,'one active close-up '+id)
        show(p,'#fixtureLesson')
        review.snap('15-'+id)
        review.bounds('paired plates '+id)
        if loaded:
            image='#fixturePair figure:first-child button' if paths[0] in loaded else '#fixturePair figure:last-child button'
            p.focus(image)
            key('Enter')
            ready()
            check(visible('#viewer') and p.locator('#picture').evaluate('(i)=>i.src')==(art/loaded[0]).as_uri(),'view exact plate '+id)
            key('Enter')
            check(p.locator('#picture').evaluate('(i)=>i.clientWidth===i.naturalWidth'),'native close-up '+id)
            key('Escape')
            check(focused(image),'restore plate focus '+id)
    click('#backToTicket')
    check(focused('[data-compare="j1"]') and visible('#solutionTitle') and visible('[data-spot="2"][aria-pressed=true]') and visible('[data-probe=path][aria-pressed=true]'),'return preserves probe, meter, answer and keyboard focus')
    for model,part,cover in [('player','Drive motor','Belt carrier'),('tv','Panel driver card','Display flex'),('tablet','Right cell','Digitizer cable')]:
        choose(p,model,7)
        click('#reveal')
        steps=label('.instructions')
        check(0<steps.find(cover)<steps.find(part)<steps.rfind(cover) and 'LIFT / PCB' not in steps,model+' uncover and restore crossing part')
        check('2.64 Ω' in steps and '0.14 Ω' in steps and 'OL' in steps,'fitted and disconnected readings '+model)
    show(p,'.instructions')
    review.snap('16-covered-seat')
    click('[data-page=testers]')
    check(not visible('#backToTicket'),'earlier link disappears after changing tickets')
    click('#otherHardware summary')
    p.locator('#otherHardware img').nth(3).wait_for(state='visible')
    ready()
    check(p.locator('#otherHardware img').evaluate_all('imgs=>imgs.every(i=>i.naturalWidth>=2048)'),'four original hardware studies still accessible')
    show(p,'#otherHardware')
    review.snap('16-other-hardware')
    click('#otherHardware summary')
    click('[data-page=workshop]')
    check('Lift the cooler' in label('#commissions') and 'all five parts out' in label('#commissions'),'design studio service and sensor access')
    click('#studioKeys summary')
    check('opens assembled' in label('#studioKeys') and 'D-pad' in label('#studioKeys'),'physical assembly, saved design and controller')
    click('#studioKeys summary')
    # Keep a positive inventory of loaded images to detect preload leaks.
    seen=[]
    def request(r):
        if '/Illustrations/instruments/' in r.url:
            seen.append(r.url.rsplit('/',1)[-1].split('.')[0])
    p.on('request',request)
    p.focus('[data-page=specialists]')
    key('Enter')
    ready()
    check(visible('#specialists') and focused('#specialists h1'),'keyboard opens Specialists')
    public=stages[1]['ids']
    late=[data['devices'][id]['title'] for id in INSTRUMENTS if id not in public]
    check(not any(title in label('#specialists') for title in late) and set(seen)=={public[0]},'initial page requests the first instrument alone')
    review.snap('17-specialists')
    click('[data-chapter="5"]')
    check(visible('#showStory') and not p.locator('#fieldPortrait,#skySurvey').count(),'final chapter requires an explicit reveal')
    click('#stayEarly')
    check(visible('#fieldPortrait') and focused('[data-chapter="1"]'),'dismiss a spoiler by keyboard-safe return')
    opened=set(public)
    portraits=[]
    trials=0
    for chapter in range(1,6):
        tab='[data-chapter="'+str(chapter)+'"]'
        click(tab)
        ids=[data['final']] if chapter==5 else stages[chapter]['ids']
        if chapter>1:
            ready()
            check(set(seen)<=opened and not any(data['devices'][id]['title'] in label('#specialists') for id in ids),'locked text and image requests '+str(chapter))
            check(visible('#showStory') and not visible('#fieldPortrait'),'explicit unlock '+str(chapter))
            review.bounds('spoiler gate '+str(chapter))
            if chapter==4:review.snap('18-spoiler')
            p.focus('#showStory')
            key('Enter')
            check(focused('#fieldName'),'revealed lesson receives focus '+str(chapter))
            opened.update(ids)
        for id in ids:
            d=data['devices'][id]
            if chapter<5:click('[data-model="'+id+'"]')
            ready()
            image='#fieldPortrait img'
            check(label('#fieldName')==d['title'] and d['move'] in label('#fieldDevice'),'title and actual control '+id)
            setting,reading=d['photo']
            caption=label('#fieldDevice figcaption')
            check(d['trials'][setting][0] in caption and str(reading) in caption and visible('[data-trial="'+str(setting)+'"][aria-pressed=true]'),'photo value and initial path '+id)
            check(p.locator(image).get_attribute('src')=='Illustrations/instruments/'+id+'.png','model-specific portrait '+id)
            dims=p.locator(image).evaluate('(i)=>[i.naturalWidth,i.naturalHeight]')
            check(dims==[1600,900],'instrument decoded '+id+' '+str(dims))
            portraits.append(id)
            for i,(setting,path,value) in enumerate(d['trials']):
                control='[data-trial="'+str(i)+'"]'
                if i==1:
                    p.focus(control)
                    key('Space')
                else:click(control)
                current=p.locator(control+' span').all_text_contents()
                formatted=str(value)+('' if d['unit']=='°' else ' ')+d['unit']
                check(current==[setting,path,formatted],'setting, path and reference '+id+' '+str(i))
                active=[d['modules'][ord(letter)-65][0] for letter in path.split('+')]
                check(all(title in label('#pathLesson') for title in active) and p.locator('.trialGrid [aria-pressed=true]').count()==1,'linked module path '+id+' '+str(i))
                trials+=1
            click('#adjustments summary')
            check(all(copy in label('#adjustments') for mod,method,copy in d['modules']),'three adjustments '+id)
            check('undefined' not in label('#fieldDevice') and 'NaN' not in label('#fieldDevice'),'valid study '+id)
            if not p.locator('#entryRoute').evaluate('(el)=>el.open'):click('#entryRoute summary')
            check('$180' in label('#entryRoute') and 'undefined' not in label('#entryRoute'),'unlock instructions '+id)
            if id==data['final']:
                click('#skySurvey summary')
                check(all(word in label('#skySurvey') for word in ['after funding','Shift','3 pixels','1 pixel','Tramworks','exactly']),'survey funding, movement, tolerance and display')
                show(p,'#skySurvey')
                review.bounds('survey instructions')
                review.snap('20-survey')
            else:check(not p.locator('#skySurvey').count(),'no endgame text '+id)
            review.bounds('instrument '+id)
            if id in ['loop','level','iris','atlas','beacon']:
                click('[data-trial="'+str(d['photo'][0])+'"]')
                show(p,'#contractPage')
                review.snap('19-'+id)
                if id in ['loop','atlas','beacon']:
                    show(p,'#adjustments')
                    review.snap('20-'+id)
                p.focus('#fieldPortrait button')
                key('Enter')
                ready()
                check(visible('#viewer') and p.locator('#picture').evaluate('(i)=>i.src')==(art/'instruments'/(id+'.png')).as_uri(),'zoom original '+id)
                key('Escape')
                check(focused('#fieldPortrait button'),'restore instrument focus '+id)
    p.remove_listener('request',request)
    check(set(seen)==set(INSTRUMENTS) and portraits==INSTRUMENTS and trials==39,'all 13 loaded only upon request with 39 trial paths')
    review.report['studies']={'profiles':len(portraits),'settings':trials,'fixtures':len(FIXTURES),'adjustments':len(portraits)*3}
    click('#hideStory')
    check(not any(title in label('#specialists') for title in late) and not p.locator('#skySurvey').count() and focused('[data-chapter="1"]'),'conceal all chapters and reset focus')
    click('[data-chapter="4"]')
    check(visible('#showStory'),'second consent required after concealing')
    click('#showStory')
    click('[data-model="atlas"]')
    click('#adjustments summary')
    click('#entryRoute summary')
    click('#specialists .servicePrimer details:first-of-type summary')
    for w,h in [*sizes,(821,700),(855,720),(421,820)]:
        p.set_viewport_size({'width':w,'height':h})
        click('[data-page=specialists]')
        review.bounds('specialist and expanded cards '+str(w))
        if w in (320,390,821):
            show(p,'#fieldDevice')
            review.snap('21-narrow-'+str(w))
        click('[data-page=testers]')
        review.bounds('fixture plates '+str(w))
        if w in (320,390):
            show(p,'#fixtureLesson')
            review.snap('22-macro-'+str(w))
    p.set_viewport_size({'width':1280,'height':720})
    p.reload(wait_until='load')
    click('[data-page=specialists]')
    click('[data-chapter="4"]')
    check(visible('#showStory') and not p.locator('#fieldPortrait').count(),'reload restores spoiler controls')
    p.reload(wait_until='load')
    ready()

def missing(review):
    p=review.page
    p.click('[data-page=specialists]')
    p.locator('#fieldPortrait .missing').wait_for(state='visible')
    p.click('[data-trial="2"]')
    review.check('Pulse head' in p.locator('#pathLesson').text_content(),'path study with missing image')
    p.click('[data-page=testers]')
    p.click('[data-fixture="p1"]')
    p.locator('#fixturePair .missing').nth(1).wait_for(state='visible')
    review.check('0–0.5 Ω' in p.locator('#fixturePair').inner_text(),'probe and tolerance with missing image')
