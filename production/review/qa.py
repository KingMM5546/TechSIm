"""Exercise offline review features in a disposable browser session and render a contact sheet."""
from playwright.sync_api import sync_playwright
from pathlib import Path
import sys
dest=Path(sys.argv[1])
with sync_playwright() as p:
 with p.chromium.launch(channel='msedge',headless=True,args=['--disable-background-networking','--enable-unsafe-swiftshader','--disable-dev-shm-usage','--disable-extensions','--disable-features=EdgeShoppingAssistant,msEdgeCollections']) as browser:
    ctx=browser.new_context(viewport={'width':1400,'height':860},offline=True)
    page=ctx.new_page()
    page.on('pageerror',lambda m:print("JS ERROR",str(m)[:400],flush=True))
    page.on('console',lambda m:print(m.type,m.text[:300],flush=True) if m.type in ('warning','error') else None)
    page.goto((dest/'TechSim.html').as_uri())
    def ready(key):
        page.wait_for_function('document.body.dataset.loaded==="'+key+'"',timeout=35000)
        page.wait_for_timeout(240)
    ready("scope")
    page.screenshot(path=dest/'Gallery.png')
    for k in ['spin','front','back','reset','surface','reset']:
        page.locator('#'+k).click()
    for n in range(3):
        page.locator('audio').nth(n).evaluate('a=>a.play()')
        assert page.evaluate('Array.from(document.querySelectorAll("audio")).filter(a=>!a.paused).length===1')
    page.locator('audio').nth(2).evaluate('a=>a.pause()')
    for b in page.locator('#fx button').all():
        b.click()
        assert 'playing' in b.get_attribute('class')
    print("PASS three tracks and 12 foley triggers",flush=True)
    (dest/'viewer/cards').mkdir(exist_ok=True)
    entries=page.evaluate('window.techsim.models')
    page.evaluate("document.body.classList.add('shot');scrollTo(0,0)")
    for idx,(key,title,*_) in enumerate(entries):
        p0=4<=idx<9
        page.set_viewport_size({'width':640 if p0 else 760,'height':780 if p0 else 640})
        page.evaluate("Array.from(document.querySelectorAll('aside button'))["+str(idx)+"].click()")
        ready(key)
        page.screenshot(path=dest/'viewer/cards'/(key+'.png'))
        print("PASS",key,page.inner_text('#info'),flush=True)
    sheet=page
    sheet.set_viewport_size({'width':1680,'height':1060})
    sheet.goto((dest/'viewer/THREE-license.txt').as_uri())
    def blocks(items):
        return ''.join('<div><img src="'+(dest/'viewer/cards'/(key+'.png')).as_uri()+'"><b>'+title+'</b></div>' for key,title,*_ in items)
    sheet.set_content("""<!doctype html><meta charset="utf-8"><style>
    body{margin:0;background:#f5f1e6;font:26px Segoe UI;color:#143c32}
    header{background:#153e35;padding:20px 37px;color:white;display:flex;align-items:center;justify-content:space-between}
    strong{font:700 34px Segoe UI;letter-spacing:-2px}
    span{font:17px Consolas;letter-spacing:3px;color:#f1cd8e}
    article{padding:25px 34px 12px}
    section{display:grid;gap:16px;grid-template-columns:repeat(4,1fr);}
    section:last-child{grid-template-columns:repeat(5,1fr);margin-top:10px}
    img{width:100%;display:block;border-radius:12px}
    div b{display:block;font-size:19px;font-weight:600;text-align:center;margin:7px 0 14px}
    footer{padding:4px 34px 16px;color:#537164;font-size:17px;display:flex;justify-content:space-between}
    </style><header><strong>TechSim</strong><span>RUNWAY &nbsp; / &nbsp; ORIGINAL 3D ASSETS</span></header><article><section>"""+blocks(entries[:4])+'</section><section>'+blocks(entries[4:9])+'</section></article><footer>Studio renders of the original models. Customer poses shown before rigging.<span style="color:#916022">GARAGE 01</span></footer>')
    sheet.set_viewport_size({'width':1680,'height':sheet.locator('body').evaluate("b=>b.clientHeight")})
    sheet.screenshot(path=dest/'Models.png',full_page=True)
    print('Gallery QA complete')
