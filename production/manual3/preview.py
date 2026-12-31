"""Isolated screenshot pass. Windows, installed Edge and Playwright."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from build import OUT,NAME
import os

def launch(engine):
    path=Path(os.getenv('ProgramFiles(x86)'))/'Microsoft/Edge/Application/msedge.exe'
    return engine.chromium.launch(headless=True,executable_path=str(path),args=['--disable-gpu','--disable-background-networking','--disable-component-update','--disable-features=Translate','--no-first-run','--renderer-process-limit=2','--disable-extensions','--disable-sync','--disable-client-side-phishing-detection'])
def check(p,dest):
    context=p.new_context(viewport={"width":1280,"height":720},offline=True,device_scale_factor=1,reduced_motion="reduce")
    page=context.new_page()
    page.set_default_timeout(6000)
    page.on("pageerror",lambda x:print("SCRIPT ERROR",x))
    page.on("console",lambda x:print("OUTPUT",x.text))
    page.goto(dest.as_uri(),wait_until="load")
    page.screenshot(path=OUT/"v1-case.png")
    print(page.locator('#serial').text_content(),page.locator('#evidence').text_content())
    page.locator('#browse').click()
    page.screenshot(path=OUT/"v1-index.png")
    page.keyboard.press('Escape')
    page.locator('[data-probe=visual]').click()
    page.locator('#attempt').click()
    page.locator('#qhead').evaluate('(x)=>x.scrollIntoView({block:"center"})')
    page.screenshot(path=OUT/"v1-quiz.png")
    page.locator('.guesses button',has_text='Battery lead').click()
    page.locator('#solution').evaluate('(x)=>x.scrollIntoView({block:"start"})')
    page.screenshot(path=OUT/"v1-answer.png")
    for item in ['guide','testers','workshop','casebook']:
        page.locator('[data-page="'+item+'"]').click()
        page.screenshot(path=OUT/('v1-'+item+'.png'))
    page.locator('#reset').click()
    page.set_viewport_size({'width':390,'height':844})
    page.screenshot(path=OUT/'v1-390.png',full_page=True)
    context.close()
if __name__=='__main__':
    with sync_playwright() as runner:
        with launch(runner) as p:check(p,OUT/NAME)
