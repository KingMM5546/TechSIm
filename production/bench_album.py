"""Build a self-contained local comparison of paired, unedited Godot frames."""
import argparse
import hashlib
import json
import re
import shutil
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
TITLE = "Workbench review.html"
ASSETS = "Workbench views"
DESK = ["table", "whole", "bin0", "bin1", "layout"]
VIEWS = {
    "open": "Inside", "turn": "Angled", "lens": "Microscope",
    "back": "Housing", "rear": "Profile",
    "parts": "Components", "reverse": "Reverse",
    "response": "Function test", "supply": "Supply", "path": "Continuity",
    "load": "Load", "visual": "Inspection",
    "table": "Workbench", "whole": "Open on bench", "bin0": "Tool drawer",
    "bin1": "Lower drawer", "layout": "Organizer",
}


def records():
    text = (ROOT / "shop/new_devices.gd").read_text(encoding="utf-8")
    def load_section(key):
        block = re.search(r"const " + key + r"\s*:=\s*(\{.*?\})", text, re.S)
        return json.loads(block[1])
    names = {"pad":"Wireless controller", "console":"Console", "pc":"Desktop PC",
             "tv":"Portable TV", **load_section("NAMES")}
    models = {"pad":"ARC R1", "console":"ARC S2", "pc":"Grove C1",
              "tv":"Lumen T22", **load_section("MODEL")}
    assert len(models) == len(names) == 20
    return [{"id":k, "name":m, "type":names[k],
             "views":{v:title for v,title in VIEWS.items() if v not in DESK or k in ("laptop","pad")}}
            for k,m in models.items()]


def build(a):
    root, out = a.source.resolve(), a.output.resolve()
    if out == root:
        raise ValueError("Choose a separate album folder")
    files = []
    data = records()
    for device in data:
        for v in device["views"]:
            i = 0 if v in DESK + ["back","rear","open","turn","lens"] else 1 if v in ("parts","reverse") else 2
            name = v + "-" + device["id"] + ".jpg"
            for state, rev in zip(("first","latest"), (a.before[i],a.after[i])):
                src = root / rev / name
                with Image.open(src) as im:
                    if im.size != (1600,900) or im.format!="JPEG":
                        raise ValueError(str(src))
                    im.verify()
                files.append((src, state+"/"+name, hashlib.sha256(src.read_bytes()).hexdigest()))
    assert len(files) == 500
    html = (Path(__file__).parent / "bench_album.html").read_text(encoding="utf-8")
    assert html.count("/*ALBUM*/") == 1
    html = html.replace("/*ALBUM*/", json.dumps(data,ensure_ascii=False).replace("</","<\\/"))
    folder = out / ASSETS
    index = folder / "images.json"
    owned = {}
    if index.exists():
        owned = json.loads(index.read_text(encoding="utf-8"))
    previous = owned.get("files", {})
    def safe(p, old):
        if p.exists() and hashlib.sha256(p.read_bytes()).hexdigest() != old:
            raise FileExistsError(f"Unrecognized file {p}")
    safe(out / TITLE, owned.get("page"))
    for src, name, sha in files:
        safe(folder / name, previous.get(name))
    for src, name, sha in files:
        dst = folder / name
        dst.parent.mkdir(parents=True,exist_ok=True)
        if previous.get(name) != sha or not dst.is_file():
            shutil.copyfile(src,dst)
        assert hashlib.sha256(dst.read_bytes()).hexdigest() == sha
    (out / TITLE).write_text(html,encoding="utf-8",newline="\n")
    index.write_text(json.dumps({"page":hashlib.sha256(html.encode()).hexdigest(),
                                 "files":{name:sha for src,name,sha in files}},indent=2),encoding="utf-8")
    print("Paired 250 views across 20 devices,",sum(src.stat().st_size for src,name,sha in files),"bytes.")
    print(out / TITLE)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("source",type=Path,help="art captures folder")
    cli.add_argument("output",type=Path,help="portable review folder")
    cli.add_argument("--before",nargs=3,default=["First","Jig0","LiveFirst"])
    cli.add_argument("--after",nargs=3,required=True,metavar=("DESK","PARTS","LIVE"))
    build(cli.parse_args())

