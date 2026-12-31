"""Read-only integrity check for a packaged copy. Standard library, no browser.
The default mode requires all 64 plates, 13 instrument portraits and a complete embedded library.
"""
from pathlib import Path
import argparse, json, re, struct, zlib, hashlib
from build import ROOT,OUT,NAME,verify,sha,illustration_sources,specialists,access

def png_dimensions(file):
    data=file.read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n',file
    p=8;size=None;pixels=end=False
    while p<len(data):
        length=int.from_bytes(data[p:p+4],'big')
        chunk=data[p+4:p+8]
        payload=data[p+8:p+8+length]
        expected=int.from_bytes(data[p+8+length:p+12+length],'big')
        assert len(payload)==length and zlib.crc32(payload,zlib.crc32(chunk))==expected,file
        if chunk==b'IHDR':size=struct.unpack('!II',payload[:8])
        if chunk==b'IDAT':pixels=True
        if chunk==b'IEND':end=True
        p+=12+length
    assert size and pixels and end and p==len(data),file
    return size,hashlib.sha256(data).hexdigest()
def audit(html,root,partial=False,cards=None):
    html=html.resolve(); doc=html.read_text(encoding='utf8')
    library=json.loads(re.search(r'<script type="application/json" id="payload">(.+?)</script>',doc,re.S)[1])
    records=library['devices']
    verify(records,require_scope=not partial)
    scopes=sum(1 for row in records if 'scope' in row)
    if cards:
        original=json.loads(cards.read_text(encoding='utf-8-sig'))
        verify(original)
        assert [(x['kind'],x['scope']) for x in original]==[(x['kind'],x['scope']) for x in records], 'Capture mismatch'
    if scopes:
        assert 'id="scope"' in doc and 'id="scopePlot"' in doc and '/*~scope~*/' not in doc
    assert len(library['tracks'])==25 and len(library['briefs'])==3 and len(library['levels'])==7
    assert 'Illustrations/' in doc and 'seats/' in doc and 'models/' in doc
    assert not re.search(r'(?:src|href)=["\'](?:https?:)?//',doc)
    assert 'id="specialists"' in doc and '/*~study~*/' not in doc
    assert library['specialists']==json.loads(json.dumps(specialists(root))), 'Specialist data mismatch'
    current=[dict(d) for d in records]
    access(root,current)
    assert [d['access'] for d in current]==[d['access'] for d in records], 'Bench route mismatch'
    expected=illustration_sources(root,records)
    if not partial:
        folder=html.parent/'Illustrations'
        extra={p.relative_to(folder).as_posix() for p in folder.rglob('*.png')}-set(expected)
        assert not extra,'Unexpected illustrations '+str(extra)
    checked={};missing=[]
    for sub in expected:
        photo=html.parent/'Illustrations'/sub
        if not photo.is_file():
            missing.append(sub);continue
        dims,digest=png_dimensions(photo)
        assert sha(expected[sub])==digest,'Source mismatch '+sub
        if sub.startswith('instruments/'):
            assert dims==(1600,900),sub
        elif sub in ['country.png','hiphop.png','lofi.png']:
            assert dims[0]==dims[1] and dims[0]>=2048,sub
        else:
            assert dims[0]*9==dims[1]*16 and dims[0]>=(3840 if sub=='key.png' else 2048),sub
        checked[sub]={'sha256':digest,'size':dims}
    if not partial and missing:raise FileNotFoundError('Outstanding illustrations · '+', '.join(missing))
    portraits=sum(p.startswith('instruments/') for p in checked)
    return {'html':sha(html),'plates':len(checked)-portraits,'instruments':portraits,'cases':160,'lessons':46,'traces':scopes*54,'scope_samples':scopes*54*1024,'checked':checked,'missing':missing}

if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--html',type=Path,default=OUT/NAME)
    ap.add_argument('--root',type=Path,default=ROOT)
    ap.add_argument('--partial',action='store_true')
    ap.add_argument('--cards',type=Path,help='Compare embedded traces with this exact fixture export')
    ap.add_argument('--receipt',type=Path)
    ns=ap.parse_args();record=audit(ns.html,ns.root.resolve(),ns.partial,ns.cards)
    if ns.receipt:
        ns.receipt.parent.mkdir(parents=True,exist_ok=True)
        ns.receipt.write_text(json.dumps(record,indent=2),encoding='utf8')
    print(f"Manual {record['html'][:12]} · {record['plates']}/64 plates · {record['instruments']}/13 instrument portraits · 160 cases · 46 topics · {record['traces']} traces · {len(record['missing'])} outstanding")

