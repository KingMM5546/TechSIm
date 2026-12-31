"""Package a read-only, file-URL TechSim 4 field manual offline.

Run after tests/cards3.gd with matching source data. Only Python's standard
library is needed to build the HTML. The original plates are copied without
re-encoding if --art is requested.
"""
from pathlib import Path
import argparse, json, re, hashlib, shutil, math, base64, binascii, struct

HERE=Path(__file__).resolve().parent
ROOT=next((p for p in HERE.parents if (p/'project.godot').is_file()),HERE.parent)
OUT=ROOT/'build'/'four'/'manual4'
NAME='TechSim Field Manual.html'
TESTS='supply path visual response load'.split()
BASE='card contacts country dusk harness hiphop key kit load lofi pack path response supply visual'.split()
FIXTURES='j1 j1_ok p1 p1_ok l1 l1_ok l1_clip l1_clip_ok c1 c1_lift'.split()
INSTRUMENTS='loop glow vista gust level pen iris halo sun whorl reef atlas beacon'.split()
# Setting index and actual readout in the installed portrait. These are
# specific to the photographed input in tests/specialist_plates.gd, not a
# diagnosis for the player's current case. tests/manual4.gd checks all 13.
PORTRAITS={'loop':[1,29],'glow':[1,92],'vista':[1,45],'gust':[1,63],
    'level':[1,19],'pen':[1,17],'iris':[2,120],'halo':[1,79],'sun':[2,56],
    'whorl':[2,5],'reef':[2,7],'atlas':[2,8],'beacon':[2,7]}
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
def source(root,file):
    return (root/file).read_text(encoding='utf-8-sig')
def table(root,file,name):
    # Only project-authored JSON-compatible constant tables, no script execution.
    src=source(root,file)
    item=re.search(r'(?m)^(?:const|static var)\s+'+name+r'\s*:?=\s*',src)
    if not item: raise ValueError(f"Cannot find the table {name} in {file}.")
    body=re.sub(r',\s*([\]}])',r'\1',src[item.end():])
    value,_=json.JSONDecoder().raw_decode(body)
    return value
def verify_scope(device,required):
    # tests/cards3.gd encodes the six fixture jacks, little endian, in mV.
    # The shuffled casebook order is independent of the 0–7 variant indices.
    kind=device['kind']
    if 'scope' not in device and not required:
        return
    capture=device.get('scope')
    if not isinstance(capture,dict):raise ValueError(f"Missing scope export for {kind}")
    period=capture.get('period')
    if type(period) not in (int,float) or not math.isfinite(period) or not .5<=period<=100:
        raise ValueError(f"Invalid scope period for {kind}")
    events=capture.get('events')
    if (not isinstance(events,list) or len(events)!=3 or
        not all(isinstance(x,str) and x.strip() and len(x)<=40 for x in events)):
        raise ValueError(f"Invalid scope slots for {kind}")
    frames=capture.get('frames')
    if not isinstance(frames,list) or len(frames)!=8:
        raise ValueError(f"Expected eight scope captures for {kind}")
    for index,row in enumerate([capture.get('reference'),*frames],-1):
        if not isinstance(row,list) or len(row)!=6:
            raise ValueError(f"Expected six scope jacks for {kind} frame {index}")
        for jack,line in enumerate(row):
            label=f"{kind} frame {index}, jack {jack}"
            if not isinstance(line,str):raise ValueError("Missing trace "+label)
            try:
                buf=base64.b64decode(line,validate=True)
            except (binascii.Error,ValueError) as exc:
                raise ValueError("Invalid scope encoding "+label) from exc
            if len(buf)!=2048 or base64.b64encode(buf).decode('ascii')!=line:
                raise ValueError("Expected 1,024 encoded samples "+label)
            values=struct.unpack('<1024H',buf)
            # These instruments are normalized to a nominal five-volt source.
            # A silent capture downstream is valid. The source still runs.
            if max(values)>6000 or (jack==0 and min(values)<4000) or (index==-1 and max(values)==0):
                raise ValueError("Invalid fixture voltage "+label)

def verify(devices,require_scope=True):
    if len(devices)!=20 or len({d['kind'] for d in devices})!=20:
        raise ValueError("Need exactly 20 unique models")
    if devices[0]['kind']!='pad':
        raise ValueError("First case must be the controller")
    seen=set()
    for d in devices:
        verify_scope(d,require_scope)
        for field in ['device','model','module','tester','kind']:
            if not isinstance(d[field],str) or not d[field]:raise ValueError("Missing "+field)
        if not re.fullmatch('[a-z]+',d['kind']):raise ValueError('Unsafe image ID')
        if [c['variant'] for c in d['cases']]!=list(range(8)):raise ValueError("Invalid variant table")
        if set(d['healthy'])!=set(TESTS):raise ValueError("Bad reference data")
        for row in d['healthy'].values():
            if row['suspect']:raise ValueError('Unhealthy control')
        signatures=set()
        for c in d['cases']:
            if set(c['readings'])!=set(TESTS):raise ValueError("Missing reading")
            masks=c.get('evidence',[])
            if 31 not in masks or not any(m.bit_count()==2 for m in masks) or not all(1<m<32 and m.bit_count()>=2 for m in masks):
                raise ValueError('Export the current Engineering evidence gates with tests/cards3.gd')
            if not c['key'] or not c['title'] or not c['lesson'] or not c['symptom']:raise ValueError("Blank topic")
            if not any(r['suspect'] for r in c['readings'].values()):raise ValueError("No failing measurement")
            seen.add(c['key'])
            sig=[]
            for name in TESTS:
                r=c['readings'][name]
                if not math.isfinite(r['value']) or r['value']<0 or not r['unit'] or not r['detail']:raise ValueError("Invalid meter data")
                if r['unit']!=d['healthy'][name]['unit']:raise ValueError("Mismatched meter unit")
                sig.append((round(r['value'],4),r['detail']))
            signatures.add(tuple(sig))
        if len(signatures)!=8:raise ValueError('Ambiguous after all five observations')
    if len(seen)!=46:raise ValueError("Expected 46 lesson families")
def access(root,devices):
    """Expose the same clear path as the bench without executing GDScript."""
    src=source(root,'bench/teardown.gd')
    match=re.search(r'(?ms)^const COVERS\s*:=\s*(\{.+?^\})',src)
    # Numeric module indices are GDScript dictionary keys.
    layers=json.loads(re.sub(r'(\d+)\s*:',r'"\1":',match[1]))
    carrier=int(table(root,'bench/teardown.gd','CARRIER').removeprefix('td_aux'))
    for device in devices:
        k=device['kind']
        size=len(device['parts'])
        tray=carrier if carrier<size else None
        def route(ids):
            order=[]
            def push(i,stack=()):
                if i in order:return
                if i in stack or i==tray or not 0<=i<size:raise ValueError(f"Invalid seat path for {k}")
                for upper in layers.get(k,{}).get(str(i),[]):push(upper,(*stack,i))
                order.append(i)
            for i in ids:push(i)
            return order
        fitted=[p[0] for p in device['parts']].index(device['module'])
        device['access']={'front':route(i for i in range(size) if i!=tray),
                          'cover':route([fitted])[:-1],'tray':tray}

def specialists(root):
    kit=lambda key:table(root,'specialists/instruments.gd',key)
    notes=lambda key:table(root,'specialists/notes.gd',key)
    firm=lambda key:table(root,'campaign/firm.gd',key)
    line=lambda key:table(root,'campaign/line.gd',key)
    models=kit('DATA')
    order=kit('ORDER')
    last=table(root,'campaign/orders.gd','LAST')
    if set(models)!=set(INSTRUMENTS) or [key for group in order for key in group]+[last]!=INSTRUMENTS:
        raise ValueError('Unexpected specialist collection')
    titles=table(root,'specialists/calibration.gd','TITLES')
    moves=notes('TOOL')
    guidance=notes('DEVICE')
    def mark(id,n,unit):
        if id=='glow':return ('Red','Green','Blue')[n-1]
        if unit=='°':return f'{n}°'
        if unit in ('mm','ips'):return f'{n} {unit}'
        return f'{unit.capitalize()} {n}'
    entries={}
    for id in INSTRUMENTS:
        tier,title,_,_,settings,unit,refs,shown,modules,tools,paths=models[id]
        if not all(len(row)==3 for row in (settings,refs,modules,tools,paths)) or not all(0<x<=7 for x in paths):
            raise ValueError('Incomplete reference for '+id)
        entries[id]={'tier':tier,'title':title,'move':guidance[id],'unit':shown,'photo':PORTRAITS[id],
            'trials':[[mark(id,n,unit),'+'.join(letter for i,letter in enumerate('ABC') if path&(1<<i)),reference]
                      for n,path,reference in zip(settings,paths,refs)],
            'modules':[[part,titles[tool],moves[tool]] for part,tool in zip(modules,tools)],
            'locks':4 if id==last else 3 if tier==4 or id in ('gust','iris') else 2,
            'scans':3 if id==last else 2 if tier>1 else 1}
    groups=[None]
    for i in range(1,5):
        groups.append({'name':table(root,'campaign/orders.gd','TIERS')[i],'ids':order[i],
            'reader':kit('TOOLS')[i],'quantity':kit('QUANTITIES')[i],
            'band':kit('BANDS')[i],'unit':kit('OBS_UNITS')[i],'scan':notes('SCAN')[i]})
    return {'groups':groups,'devices':entries,'final':last,
            'sites':list(zip(firm('SITES'),firm('SITE_COST'))),
            'optics':list(zip(firm('OPTICS'),firm('GEAR_PRICE'))),
            'machines':list(zip(line('NAMES'),line('COST')))}

def illustration_sources(root,devices):
    plates=[p+'.png' for p in BASE]
    plates+=['models/'+d['kind']+'.png' for d in devices if d['kind']!='pad']
    plates+=['seats/'+d['kind']+'.png' for d in devices]
    plates+=['fixtures/'+key+'.png' for key in FIXTURES]
    instruments=['instruments/'+key+'.png' for key in INSTRUMENTS]
    assert len(set(plates))==64 and len(set(instruments))==13
    return {**{key:root/'assets/plates'/key for key in plates},
            **{key:root/'assets/chapters'/key for key in instruments}}

def data(root,cards,strict=True):
    devices=json.loads(cards.read_text(encoding='utf-8-sig'))
    verify(devices,require_scope=strict)
    legacy=table(root,'bench/service.gd','STEPS')
    local=table(root,'shop/new_devices.gd','STEPS')
    sequence={'pad':[
        ['plug','tweezers','Seat the battery plug. In Engineering, drag the plug into the keyed socket'],
        ['lead','pick','Route the lead into its cable guide']
    ], **legacy,**local}
    tool=table(root,'bench/service.gd','TOOL')
    heads=table(root,'ui/meters/console.gd','RESPONSE')
    guide=table(root,'ui/meters/console.gd','RESPONSE_GUIDE')
    profiles=table(root,'bench/fasteners.gd','PROFILES')
    bits=table(root,'bench/fasteners.gd','SMALL_BIT')
    modules=table(root,'bench/teardown.gd','MODULES')
    board_notes=table(root,'bench/part_notes.gd','BOARD')
    functions=table(root,'bench/part_notes.gd','MODULE')
    card_notes=table(root,'bench/part_notes.gd','COMMON')
    assert set(board_notes)==set(functions)==set(modules)
    assert sum(map(len,functions.values()))==71
    captive=table(root,'bench/teardown.gd','CAPTIVES')
    main=table(root,'bench/teardown.gd','MAIN_COUNT')
    for d in devices:
        k=d['kind']
        d['screws']=profiles[k]
        d['bit']='PH00' if k in bits else 'PH1'
        d['board']=main.get(k,4)
        names=['Battery pack','Left rumble motor','Right rumble motor'] if k=='pad' else modules[k]
        d['partNotes']=[board_notes[k],*functions[k],card_notes['td_card']]
        assert len(functions[k])==len(names) and all(len(note)>36 for note in d['partNotes'])
        d['parts']=[[name,n] for name,n in zip(names,captive.get(k,[0]*len(names)))]
        if not d['module'] in names:raise ValueError('Module label differs from parts list for '+k)
        d['service']=[[tool[s[1]].split('  [')[0].capitalize(),s[2].rstrip('.')+'.'] for s in sequence[k]]
        d['method']=heads[k]
        d['guide']=guide[k]
        if not d['service']:raise ValueError('Missing steps for '+k)
    access(root,devices)
    songs=table(root,'audio/cues.gd','TITLES')
    genres=table(root,'audio/cues.gd','GENRES')
    if len(genres)!=len(songs) or len(songs)!=25:raise ValueError("Unexpected playlist")
    workshop='shop/workshop.gd'
    levels=table(root,workshop,'LEVELS')
    names=table(root,workshop,'NAMES')
    perks=table(root,workshop,'PERKS')
    if len(levels)!=len(names) or len(names)!=len(perks):raise ValueError("Level table mismatch")
    briefs=table(root,'lab/commission.gd','BRIEFS')
    fees=table(root,'lab/commission.gd','FEES')
    if len(briefs)!=3 or len(fees)!=3:raise ValueError("Brief and fee count must match")
    for b,fee in zip(briefs,fees):b.update(fee=fee)
    return {'briefs':briefs,'devices':devices,'specialists':specialists(root),'tracks':list(zip(songs,genres)),
            'levels':list(zip(levels,names,perks)), 'costs':table(root,workshop,'COST'),
            'tiers':table(root,workshop,'TIER_LEVEL'),'gear':table(root,'shop/supply.gd','PRICE')}
def bundle(root,cards,out,art=False,strict=False):
    payload=data(root,cards,strict)
    paths=illustration_sources(root,payload['devices'])
    missing=[p for p,original in paths.items() if not original.is_file()]
    if strict and missing:raise FileNotFoundError('Still waiting for '+', '.join(missing))
    markup=source(HERE,'sheet.html')
    script=source(HERE,'manual.js')
    for sub in ['spot','scope','study']:
        tag='/*~'+sub+'~*/'
        assert script.count(tag)==1
        script=script.replace(tag,source(HERE,sub+'.js'))
    for tag,content in {'icon':source(root,'ui/mark.svg'),'scope':source(HERE,'scope.html'),
        'css':'\n'.join(source(HERE,n+'.css') for n in ['style','scope','study']),
        'logic':script,'data':json.dumps(payload,ensure_ascii=False,separators=(',',':')).replace('<',r'\u003c')}.items():
        assert markup.count('~'+tag+'~')==1
        markup=markup.replace('~'+tag+'~',content)
    out.mkdir(exist_ok=True,parents=True)
    dest=out/NAME
    dest.write_text(markup,encoding='utf8',newline='\n')
    originals={}
    for path,p in paths.items():
        if path in missing:continue
        originals[path]=sha(p)
        if art:
            target=out/'Illustrations'/path
            target.parent.mkdir(exist_ok=True,parents=True)
            if not target.is_file() or sha(target)!=originals[path]:
                shutil.copyfile(p,target)
            if sha(target)!=originals[path]:raise ValueError('Illustration mismatch '+path)
    stamp={'manual':sha(dest),'cards':sha(cards),'source':{p.name:sha(p) for p in sorted(HERE.iterdir()) if p.is_file()},
           'plates':{p:h for p,h in originals.items() if not p.startswith('instruments/')},
           'instruments':{p:h for p,h in originals.items() if p.startswith('instruments/')},
           'waiting':missing}
    (out/'manifest.json').write_text(json.dumps(stamp,indent=2),encoding='utf8')
    print(dest.name, dest.stat().st_size, 'bytes. Plates',len(stamp['plates']), 'of 64. Instruments',len(stamp['instruments']),'of 13.')
    return dest

if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--root',type=Path,default=ROOT)
    ap.add_argument('--cards',type=Path,default=OUT.parent/'cards.json')
    ap.add_argument('--out',type=Path,default=OUT)
    ap.add_argument('--art',action='store_true')
    ap.add_argument('--strict',action='store_true')
    opt=ap.parse_args()
    bundle(opt.root.resolve(),opt.cards.resolve(),opt.out.resolve(),opt.art,opt.strict)

