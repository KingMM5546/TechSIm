"""Fifty original vector pictograms, organized by the stable achievement IDs.
Render a proof sheet locally with --preview, or use --icons to export scalable sources.
"""
from pathlib import Path
import argparse, math, re, sys
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--preview', type=Path)
p.add_argument('--icons', type=Path)
args=p.parse_args()
root=Path.cwd()
entries={}

def draw(s='',accent='',fill='',extras=''):
    return (f'<path d="{s}"/>' if s else '')+(f'<path d="{accent}" opacity=".66"/>' if accent else '')+(f'<path d="{fill}" stroke="none" fill="#fff"/>' if fill else '')+extras

def dot(x,y,r=2.9):
    return f'M{x-r} {y}a{r} {r} 0 1 0 {2*r} 0a{r} {r} 0 1 0 {-2*r} 0z'
def rect(x,y,w,h,r=4):
    return f'M{x+r} {y}h{w-2*r}q{r} 0 {r} {r}v{h-2*r}q0 {r} -{r} {r}h-{w-2*r}q-{r} 0 -{r} -{r}v-{h-2*r}q0 -{r} {r} -{r}z'
def rays(x,y,r,rr,n,angle=0):
    out=''
    for i in range(n):
        t=math.radians(angle+360*i/n)
        out+=f'M{x+r*math.cos(t):.2f} {y+r*math.sin(t):.2f}L{x+rr*math.cos(t):.2f} {y+rr*math.sin(t):.2f}'
    return out
def add(key,*params):
    assert key not in entries
    entries[key]=draw(*params)

badge='M32 6 52 13v17q0 17-20 28Q12 47 12 30V13Z'
star='M32 7 39 23 57 25 44 37 48 55 32 46 16 55 20 37 7 25 25 23Z'
house='M6 31 32 9 58 31M12 28v26h40V28'
screen=rect(7,10,50,37,5)
add('load',screen+'M32 47v7M22 54h20','M13 30h8l5-10 7 18 6-14 4 6h8',dot(48,17,2))
add('contrast',dot(26,26,17)+'M39 39l15 15M18 28l6 6 10-13','M46 9l6-4M49 19h9M8 47l5-5')
add('precise',dot(32,32,18)+'M32 6v13m0 26v13M6 32h13m26 0h13','',dot(32,32,5))
add('link','M7 17h17l6 7-10 10 8 8-6 6H7M57 17H42l-6 7 9 10-8 8 6 6h14','M33 6l-4 7M32 57l4-7',dot(11,32,4)+dot(53,32,4))
add('double',rect(8,14,26,37,5)+'M16 25h10m-5-5v10M16 42h10M40 10h10q6 0 6 6v26q0 6-6 6h-9','M41 26h8m-4-4v8M41 39h8')
add('memo','M23 10H12q-4 0-4 5v36q0 5 5 5h32q5 0 5-5V39M21 43l3-12 24-24 9 9-24 24zM42 13l9 9','M16 19h10m-10 8h5m14 21h7')
add('scope','M30 7l15 8-12 23-15-8ZM23 34l-3 6m20-15c21 6 13 30-4 30H14m-3-10h21M32 10l3-5 9 5-2 4','M35 46h8M26 16l5 3',dot(42,32,3.2))
add('proof',badge+'M20 32l8 8 16-18','M19 19l13-5')
add('causes','M10 51V39q0-8 9-8h23q11 0 11-12v-7M45 19l8-8 7 8M9 11v8q0 5 6 7M5 16l4-5 6 5M36 37l16 15M42 52h10V42','',dot(10,52,4.5))
add('testers','M6 38a26 26 0 0 1 52 0M13 38a19 19 0 0 1 38 0M32 38l9-16M19 51h26','M32 6v10M14 12l4 7m28 0 5-7',dot(32,38,5))
add('first','M17 42H8v-9q0-13 13-13h31M42 10l10 10-10 10M47 33h9v9q0 11-12 11H20M28 44l-9 9 7 6','',dot(32,36,4.5))
add('seam','M9 28Q2 12 20 9q15-2 32 4 8 3 4 13-7 18-21 28-6 4-12-3Z','M17 25q-1-7 7-7h12M27 42q4 4 8-3l6-8',dot(45,22,3.7))
add('perfect',star,'','M32 20 36 29 44 30 38 35 39 43 32 39 25 43 26 35 20 30 28 29Z')
add('paste','M33 10a4 4 0 0 1 0 44M33 10C29 18 16 31 16 38a17 17 0 0 0 17 16M33 10Q50 29 50 38'.replace('M33 10a4 4 0 0 1 0 44','')+'M50 38A17 17 0 0 1 33 54','M24 38q1 8 9 8M49 8v11m-6-6h12')
add('module',rect(13,13,38,38,6)+rect(24,24,16,16,3),'M21 6v7m11-7v7m11-7v7M21 51v7m11-7v7m11-7v7M6 21h7m-7 11h7M6 43h7M51 21h7m-7 11h7m-7 11h7')
add('key',rect(6,14,52,36,5)+'M16 39v4h32v-4','M14 23h4m6 0h4m7 0h4m6 0h4M16 31h4m6 0h4m6 0h4m5 0h3')
add('micro','M9 50h14L45 28 32 15 10 37ZM32 15l9-9 14 14-10 8M10 50l-5 6M16 32l12 12','M47 39v14m-7-7h14M9 14h11m-5-6v12')
add('reopen','M13 20a22 22 0 1 1-2 19M12 8v14h14M31 20v13l9 5','',dot(31,33,3))
add('streak','M11 40h9l10-22 9 28 8-15h9M11 32h7M14 52h31M22 10h20','M6 24h13',dot(54,31,3))
add('models',rect(7,7,20,20)+rect(37,7,20,20)+rect(7,37,20,20)+rect(37,37,20,20),'',dot(17,17)+dot(47,47)+dot(47,17)+dot(17,47))

add('rental','M10 25h44v29H10zM9 25l10-13h27l9 13M31 13v11M22 35h20M22 35l5-5m-5 5 5 5M42 45H22m20 0-5-5m5 5-5 5')
add('driver','M15 13h31l8 6v12l-8 5H35l-1 13 4 3v5H16v-6l4-2 1-13h-6ZM15 20H8v10h7M42 13v22','M25 42h8M20 50h14','M30 17 21 27h7l-1 6 10-10h-7z')
add('own',dot(19,23,13)+dot(19,23,4.5)+'M29 32l24 24M35 38l7-7m2 16 8-8M35 51l5-5','M40 12h15M47 5v14')
add('lens',dot(25,25,17)+'M38 38l5-5 14 14-9 9-14-14z','M15 24q1-8 9-9M45 43l4 4',dot(28,29,3))
add('restore',rect(9,8,37,14,3)+'M46 15h9v15H28v8'+rect(23,38,10,19),'M15 14h6M16 30v6m-7-6v12')
add('precision','M8 8v46h49M15 14l35 33H15ZM23 8v6m11-6v6m11-6v6M8 29h5m-5 12h5','M24 34v6h7')
add('cycle',dot(32,32,10)+rays(32,32,10,16,8)+'M9 30A23 23 0 0 1 48 15l4 4M52 8v11H41M55 34A23 23 0 0 1 15 48l-4-4M11 55V44h11')
add('future','M7 56h35M14 55v-7h21v7M23 48l-6-18 14-13M32 11l16 8-4 9-14-8M47 28l-5 7 4 6m2-14 7 4 1 7'+dot(17,26,6)+dot(32,14,6),'M26 29l5 12')
add('robot',rect(8,15,48,35,8)+'M32 15V8M15 50v5m34-5v5M24 40h16M4 27v10m56-10v10','',dot(21,28,4)+dot(43,28,4)+dot(32,7))
add('level','M11 47 7 19l13 8L32 9l12 18 13-8-4 28ZM13 54h38','M18 40h28','M32 24 37 30 32 36 27 30Z')
add('dog','M15 47c0-6 6-10 9-15 5-7 11-7 16 0 3 6 10 9 9 15-1 8-7 9-17 6-10 3-17 2-17-6Z','','M7 21a5 7 -24 1 0 6 13A5 7 -24 1 0 7 21ZM23 7a5 8 -8 1 0 2 16A5 8 -8 1 0 23 7ZM41 7a5 8 8 1 1-2 16A5 8 8 1 1 41 7ZM57 21a5 7 24 1 1-6 13A5 7 24 1 1 57 21Z')
add('brew','M10 23h35v15q0 14-14 14h-7Q10 52 10 38ZM45 26h5q7 0 7 7t-9 8h-3M8 57h41','M18 16c-5-3 5-7 0-10M28 16c-5-3 5-7 0-10M38 16c-5-3 5-7 0-10')
add('plants','M14 35h36l-4 20H18ZM32 35Q32 8 56 7q1 20-24 22Q8 29 9 11c8 0 14 2 18 8M14 42h36','M32 29l13-12M31 29l-11-8')
add('radio',rect(7,21,50,33,5)+'M14 21 49 6'+dot(23,37,9),'M39 31h11m-11 6h11m-11 6h5',dot(23,37)+dot(50,43))
add('photo','M6 22q0-5 6-5h8l5-7h14l5 7h9q5 0 5 6v24q0 5-6 5H12q-6 0-6-5Z'+dot(32,34,11),'M27 33q0-4 5-4',dot(49,24))
add('pin','M30 7 56 33M35 12 22 21l-8 1-4 5 26 26 5-4 1-8 9-13M24 40 7 57','M28 20l13 13')
add('pair',rect(8,10,35,36,7)+'M23 54h27q6 0 6-6V22M16 29l7 7 12-16')
add('regular','M32 55 10 33C-3 16 18 2 32 18 46 2 67 16 54 33Z','M19 21q-5 1-5 6','M32 24 35 31 42 32 37 37 38 44 32 40 26 44 27 37 22 32 29 31Z')
add('neighbors',dot(24,21,11)+'M7 52v-3q0-13 17-13t17 13v3ZM42 13a9 9 0 0 1 0 17M45 36q13 0 13 13v3h-9')
add('letters',rect(6,14,52,36,5)+'M9 18 32 35 55 18','M9 46l15-13m31 13L40 33')
add('bonus','M14 35v17l10-6 8 11 8-11 10 6V35'+dot(32,25,18)+'M23 25l6 6 12-13')
add('shelf','M7 9v47M57 9v47M7 28h50M7 50h50M14 28V14h17v14m5-1V11h12v16M16 50V36h32v14','M25 42h13')
add('day',rect(7,11,50,44,5)+'M7 23h50M18 6v10M46 6v10M21 37l7 7 14-14')
add('tips',dot(32,32,25)+'M41 22h-14q-6 0-6 5t6 5h10q6 0 6 5t-6 5H22M32 16v32')
add('reserve',rect(8,8,48,48,5)+dot(35,32,11)+rays(35,32,5,10,3,30)+'M8 19h6v8H8m0 10h6v8H8','',dot(35,32,4.1))
add('rent',house+'M24 42l5 5 12-14','M43 16V8h7v13')
add('profit','M8 45l15-15 10 10 22-24M39 16h16v16M8 55h48','M24 48v6M37 44v10M50 38v16')
add('patient','M12 7h40M12 57h40M16 7v9q0 9 16 16Q16 39 16 48v9M48 7v9q0 9-16 16 16 7 16 16v9','M32 39v3','M21 17h22Q40 23 32 26q-8-3-11-9ZM21 52l11-7 11 7Z')
add('plans','M32 6 54 18v27L32 58 10 45V18ZM10 18l22 13 22-13M32 31v27','M21 12l22 13v9m-28 3 11 6')
add('month','M7 39h10l15-21 15 21h10M13 37v16h38V37M23 53v-9h18v9M10 19q1-8 9-9-3 9 7 12Q14 30 10 19Z','M48 8v12M42 14h12')
order=re.findall(r'"([a-z]+)":\[\d,"([^"]+)"',(root/'shop'/'merit_catalog.gd').read_text('utf8'))
assert len(order)==len(entries)==50 and [a for a,b in order]==list(entries)
def svg(k):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64"><g stroke="#fff" stroke-width="3.8" stroke-linecap="round" stroke-linejoin="round" fill="none">'+entries[k]+'</g></svg>'
if args.icons:
    args.icons.mkdir(parents=True,exist_ok=True)
    for key in entries:
        (args.icons/(key+'.svg')).write_text(svg(key)+'\n',encoding='utf8')
if args.preview:
    from playwright.sync_api import sync_playwright
    sys.path.insert(0,str(root/'production/manual3'))
    from preview import launch
    content='<meta charset="utf-8"><style>*{box-sizing:border-box}body{margin:0;padding:20px 25px;background:#131917;color:#f2eddf;font:16px Segoe UI}main{display:grid;grid-template-columns:repeat(10,1fr);row-gap:24px}svg{width:72px;height:72px;margin:8px auto 12px;display:block}div{text-align:center;line-height:1.1;padding:2px 4px;height:138px}h2{margin:8px 0 24px;letter-spacing:4px;font:700 18px Segoe UI}</style><h2>TECHSIM　/　50 ACHIEVEMENTS　　•　　ICON STUDY</h2><main>'
    for key,title in order:
        content+='<div>'+svg(key).replace('#fff','#f6c268')+title+'</div>'
    with sync_playwright() as pw:
        with launch(pw) as app:
            page=app.new_page(viewport={'width':1600,'height':880})
            page.set_content(content+'</main>')
            page.screenshot(path=args.preview,full_page=True)

