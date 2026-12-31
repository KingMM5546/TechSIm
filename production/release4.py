"""Prepare and verify a local TechSim Build 4 playtest in an empty destination.

freeze_playtest.py creates the snapshot and checks/sources.json. Import and
export that snapshot separately. Build and audit the offline companion in
the authoring project before using --prepare. --pack and --verify are local.
"""
from pathlib import Path
import argparse, hashlib, json, re, shutil, zipfile
from urllib.parse import unquote

root=Path(__file__).resolve().parents[1]
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('release',type=Path)
ap.add_argument('dest',type=Path)
ap.add_argument('--prepare',action='store_true')
ap.add_argument('--pack',action='store_true')
ap.add_argument('--verify',action='store_true')
ap.add_argument('--review',type=Path)
a=ap.parse_args()
r=a.release.resolve()
out=a.dest.resolve()
source=r/'source'
checks=r/'checks'
win=r/'Windows'
desktop='TechSim.exe'
manual='Field Manual/TechSim Field Manual.html'
names=['How-to-play.txt','Asset-notices.txt','Godot-notices.txt','Build-4-Issues.md','Build-4-Design.md','Build-4-Art.md']
reference=root/'build/four/manual4'
expected=json.loads((checks/'sources.json').read_text(encoding='utf8'))
assert not out.is_relative_to(root) and not out.is_relative_to(r)
for entry in ("campaign/firm.gd","campaign/observatory.gd","campaign/registration.gdshader","specialists/bench.gd","locations/address.gd","locations/sky_frame.gd"):
    assert entry in expected,entry
assert len([p for p in expected if p.startswith("assets/observatory/") and p.endswith(".webp")])==6
assert len(expected)>2700 and 'tests/exam3.gd' in expected and 'tests/coach4.gd' in expected and 'project.godot' in expected
assert (win/desktop).is_file() and (win/desktop).stat().st_size>100_000_000
assert len([p for p in expected if p.startswith('assets/audio/coach/') and p.endswith('.ogg')])==171
assert len([p for p in expected if p.startswith('ui/achievements/') and p.endswith('.svg')])==50
assert len([p for p in expected if p.startswith('assets/plates/') and p.endswith('.png')])>=58
def sha(f):
    with (f.open('rb') if isinstance(f,Path) else f) as stream:return hashlib.file_digest(stream,'sha256').hexdigest()
def copy(src,dst):
    assert src.is_file() and not src.is_symlink(),src
    assert not dst.is_symlink(),dst
    dst.parent.mkdir(parents=True,exist_ok=True)
    if dst.exists():assert src.stat().st_size==dst.stat().st_size and sha(src)==sha(dst),'Preserve existing '+str(dst)
    else:shutil.copy2(src,dst)
    assert sha(src)==sha(dst)
def write(f,text):
    if f.exists():
        assert f.read_text(encoding='utf8')==text,'Existing '+str(f)
    else:
        with f.open('x',encoding='utf8',newline='\n') as fp:fp.write(text)
def inventory(folder):
    return sorted(p.relative_to(folder).as_posix() for p in folder.rglob('*') if p.is_file())
art={p.removeprefix('assets/plates/'):h for p,h in expected.items() if p.startswith('assets/plates/') and p.endswith('.png') and '/garage/' not in p}
# The four Fix Club gallery renders are in-game cabinet art. They are
# packaged in TechSim.exe but do not belong to the companion manual.
club={f'club-{i}.png' for i in range(1,5)}
assert club<=art.keys()
art={k:h for k,h in art.items() if k not in club}
assert len(art)==64 and all(not p.startswith('.') and '..' not in p for p in art)
assert len([i for i in art if i.startswith('models/')])==19 and len([i for i in art if i.startswith('seats/')])==20
assert {p for p in art if p.startswith('fixtures/')}=={f'fixtures/{k}.png' for k in
    'j1 j1_ok p1 p1_ok l1 l1_ok l1_clip l1_clip_ok c1 c1_lift'.split()}
portraits={p.removeprefix('assets/chapters/'):h for p,h in expected.items()
           if p.startswith('assets/chapters/instruments/') and p.endswith('.png')}
assert set(portraits)=={f'instruments/{k}.png' for k in
    'atlas beacon glow gust halo iris level loop pen reef sun vista whorl'.split()}
art.update(portraits)
assert len(art)==77
for k in 'corner works freight range orbit arrival signal home'.split():
    assert 'assets/chapters/'+k+'.png' in expected and 'assets/chapters/cards/'+k+'.webp' in expected
if a.prepare:
    for name in names:
        src=source/'docs'/name
        assert sha(src)==expected['docs/'+name],name
        copy(src,win/name)
    assert (reference/'TechSim Field Manual.html').is_file()
    copy(reference/'TechSim Field Manual.html',win/manual)
    for name,h in art.items():
        f=reference/'Illustrations'/name
        assert h==sha(f),name
        copy(f,win/'Field Manual/Illustrations'/name)
    if a.review:
        review=a.review.resolve()
        assert not review.is_relative_to(root) and not review.is_relative_to(r)
        for p in inventory(win/'Field Manual'):copy(win/'Field Manual'/p,review/p)
    print('Prepared Windows companion with',len(art),'full-resolution plates.',flush=True)

package_names=sorted([desktop,manual]+names+['Field Manual/Illustrations/'+n for n in art])
assert inventory(win)==package_names,set(inventory(win))^set(package_names)
for n,h in art.items():assert sha(win/'Field Manual/Illustrations'/n)==h
windows={name:sha(win/name) for name in package_names}
assert all(windows[n]==expected['docs/'+n] for n in names)
assert not any(set(Path(p).parts)&{'.git','.godot','build','venv','__pycache__','node_modules'} for p in expected)
assert not any(Path(p).suffix.lower() in ('.exe','.pck','.token','.save','.tmp','.env','.mp3','.bak','.pyc') for p in expected)
assert all(not Path(p).is_absolute() and '..' not in Path(p).parts for p in expected)
def files_for_snapshot():
    changed=[]
    for path,h in expected.items():
        f=source/path
        assert f.is_file() and f.resolve().is_relative_to(source) and not f.is_symlink(),path
        if sha(f)!=h:
            # Godot can refresh import metadata. Keep the exact pre-import
            # version, never a regenerated or different source file.
            assert f.suffix in ('.uid','.import') and sha(root/path)==h,path
            changed.append(path)
            f=root/path
        yield path,f
    print('Original pre-import metadata used for',len(changed),'entries.',flush=True)
def pack(label,manifest):
    final=out/('TechSim-Build-4-'+label+'.zip')
    tmp=r/('TechSim-Build-4-'+label+'.partial')
    if not final.exists():
        assert not tmp.exists(),'Previous unfinished file '+str(tmp)
        entries=((path,win/path) for path in manifest) if label=='Windows' else files_for_snapshot()
        with zipfile.ZipFile(tmp,'x',zipfile.ZIP_DEFLATED,compresslevel=3,allowZip64=True) as z:
            for name,f in entries:
                z.write(f,arcname=name)
    with zipfile.ZipFile(final if final.exists() else tmp) as z:
        assert sorted(z.namelist())==sorted(manifest)
        for name,h in manifest.items():
            assert sha(z.open(name))==h,name
    if not final.exists():tmp.rename(final)
    print('Validated every file in',final.name,len(manifest),'files,',final.stat().st_size,'bytes,',sha(final),flush=True)
if a.pack:
    out.mkdir(parents=True,exist_ok=True)
    for name in package_names:copy(win/name,out/name)
    pack('Windows',windows)
    pack('source',expected)
if a.verify:
    primary=['TechSim-Build-4-Windows.zip','TechSim-Build-4-source.zip','TechSim-Build-4-Gameplay.mp4','HANDOFF.md']
    for f in primary:assert (out/f).is_file(),f
    for path,h in windows.items():assert sha(out/path)==h,path
    assert sha(out/primary[2])==sha(r/'Preview.mp4')
    for label,manifest in [('Windows',windows),('source',expected)]:
        bundle=out/('TechSim-Build-4-'+label+'.zip')
        with zipfile.ZipFile(bundle,'r') as z:
            assert sorted(z.namelist())==sorted(manifest)
            for name,h in manifest.items():assert sha(z.open(name))==h,name
    note=(out/'HANDOFF.md').read_text(encoding='utf8')
    links=re.findall(r'\]\(([^)]+)\)',note)
    for link in links:
        p=(out/unquote(link)).resolve()
        assert p.is_relative_to(out) and p.is_file(),p
    screenshots=inventory(out/'Screenshots')
    assert len(screenshots)>=15
    for p in screenshots:
        with (out/'Screenshots'/p).open('rb') as f:
            h=f.read(24)
            assert h[:8]==b'\x89PNG\r\n\x1a\n' and int.from_bytes(h[16:20],'big')>=1280,p
    changed=[n for n,h in expected.items() if not (root/n).exists() or sha(root/n)!=h]
    assert not changed,changed[:16]
    all_files=sorted(set(inventory(out))-{'Build-4-checksums.txt'})
    report=''.join(sha(out/name)+'  '+name+'\n' for name in all_files)
    write(out/'Build-4-checksums.txt',report)
    write(checks/'Build-4-checksums.txt',report)
    for line in (out/'Build-4-checksums.txt').read_text(encoding='utf8').splitlines():
        digest,path=line.split('  ',1)
        assert sha(out/path)==digest,path
    write(r/'HANDOFF.md',re.sub(r'\]\(([^)]+)\)',lambda m:']('+(out/unquote(m.group(1))).as_uri()+')',note))
    print('Passed',len(all_files),'package hashes,',len(links),'handoff links,',len(screenshots),'screenshots, both archives and the authoring snapshot.')

