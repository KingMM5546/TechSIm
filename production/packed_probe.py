"""Copy editor-only QA drivers outside the embedded game pack.

Run in a frozen project. No game code or assets are copied into the drivers.
Godot resolves production resources from the pack under test. The only
rewrites are paths for the test helper chain and the capture directory.
"""
import re
import sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]).resolve()/'pack-fixtures'
assert not out.is_relative_to(root)
out.mkdir(exist_ok=True,parents=True)
done=set()
def copy(name):
    assert re.fullmatch(r'[a-zA-Z_\d]+\.gd',name),name
    if name in done:return
    done.add(name)
    content=(root/'tests'/name).read_text(encoding='utf8')
    for helper in re.findall(r'"res://tests/([a-zA-Z_\d]+\.gd)"',content):
        copy(helper)
        content=content.replace('res://tests/'+helper,(out/helper).as_posix())
    for folder in ['two','three','four']:
        content=content.replace('res://build/'+folder+'/',(out/'screens'/folder).as_posix()+'/')
    assert 'res://tests/' not in content
    (out/name).write_text(content,encoding='utf8',newline='\n')
for file in ['menu4.gd','coach4.gd','lifecycle4.gd','build3.gd','practice3.gd','assignment3.gd','portfolio3.gd','postcards3.gd','notebook3.gd','boot3.gd','wavebench3.gd','exam3.gd','exhibits.gd','daylight3.gd','radio3.gd','factory3.gd','business4.gd','trade4.gd','darkroom4.gd','keepsakes4.gd']:
    copy(file)
print(f"Wrote {len(done)} fixture files in {out}")
