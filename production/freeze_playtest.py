"""Write a new isolated Godot source tree for one local playtest revision.

Run on the authoring project. Does not depend on version control or include
build files, saves, editor caches, source recordings, or active credentials.
"""
from pathlib import Path
import sys, shutil, hashlib, json
root=Path(__file__).resolve().parents[1]
staging=Path(sys.argv[1]).resolve()
assert not staging.is_relative_to(root), "Choose a separate directory"
snapshot=staging/"source"
checks=staging/"checks"
for p in ("Windows","source","checks"):
    (staging/p).mkdir(parents=True,exist_ok=True)
files={
    ".gitignore", "README.md", "main.gd","main.gd.uid",
    "main.tscn","project.godot","export_presets.cfg",
}
deny_dirs={".git",".godot","build","__pycache__",".scratch",".cache","venv","node_modules"}
ignore_exts={".log",".save",".bak",".pyc",".tmp",".pck",".exe",".buf",".mp3",".token"}
for part in ("assets","audio","bench","campaign","docs","garage","lab","locations","production","service","shop","specialists","tests","ui"):
    for p in (root/part).rglob("*"):
        if not p.is_file() or p.is_symlink() or set(p.relative_to(root).parts)&deny_dirs:continue
        if p.suffix in ignore_exts or p.name in ("export_credentials.cfg",".env"):continue
        files.add(p.relative_to(root).as_posix())

# A new resource directory should never disappear silently from the delivery.
game_files={p.relative_to(root).as_posix() for p in root.rglob("*.gd")
            if not deny_dirs.intersection(p.relative_to(root).parts)}
assert not game_files-files, sorted(game_files-files)
for n in ("campaign/firm.gd","campaign/survey.gd","specialists/bench.gd","locations/address.gd"):
    assert n in files, n

def digest(p):
    with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()

old={}
manifest=checks/"sources.json"
if manifest.exists():
    old=json.loads(manifest.read_text())
    assert not set(old)-files, "Use new staging directory on file removal"
out={}
changed=[]
for path in sorted(files):
    file=root/path
    target=snapshot/path
    target.parent.mkdir(parents=True,exist_ok=True)
    data=digest(file)
    if not target.is_file() or digest(target)!=data:
        assert not target.exists() or path in old, "Foreign files in destination"
        shutil.copy2(file,target)
        changed.append(path)
    assert digest(target)==data
    out[path]=data

for test_folder in ["two","three","four"]:
    (snapshot/"build"/test_folder).mkdir(parents=True,exist_ok=True)
(snapshot/"build"/".gdignore").touch()
manifest.write_text(json.dumps(out, indent=1),encoding="utf8")
print("Checked",len(out),"files",len(changed),"updated",sum((snapshot/p).stat().st_size for p in out),"bytes")
if len(changed)<35:print(changed)
