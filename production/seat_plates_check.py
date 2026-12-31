"""Read-only checks for field notebook source captures and published plates.

Run with the project production venv. No engine, .blend, imports, game files
or generated pictures are written. The optional --source flag validates the
synthetic Godot exports in build/three, usually absent in release folders.
"""
import argparse
import ast
import json
from pathlib import Path
import re
import zlib
import numpy as np
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]


def assigned():
    source=(ROOT/"bench/modules.gd").read_text(encoding="utf8")
    matches=dict(re.findall(r'^"([a-z]+)":\["(motor_r|td_aux[0-9]+)"',source,re.M))
    assert len(matches)==20 and matches["pad"]=="motor_r",matches
    return matches


def keys(file,name):
    tree=ast.parse((ROOT/"production"/file).read_text(encoding="utf8"))
    value=next(s.value for s in tree.body if isinstance(s,ast.Assign) and getattr(s.targets[0],"id",None)==name)
    return {k.value for k in value.keys}


def source_pose(kind,seat,assignment):
    base=ROOT/"build/three"/("seat_sources" if seat else "model_sources")/kind
    model=json.loads(base.with_suffix(".json").read_text(encoding="utf8"))
    assert model["kind"]==kind and model["purpose"] in model["targets"],kind
    if seat:
        assert model["purpose"]==assignment,(kind,assignment)
        assert any(r["moving"] for r in model["rows"]),kind
        assert any(not r["moving"] for r in model["rows"]),kind
    raw=base.with_suffix(".dat").read_bytes()
    for row in model["rows"]:
        for attr,width in (("co",3),("n",3),("col",4),("uv",2),("f",3)):
            if attr not in row: continue
            start,length=row[attr]
            assert 0<=start<start+length<=len(raw) and length%(4*width)==0,(kind,attr)
            values=np.frombuffer(raw,dtype="<i4" if attr=="f" else "<f4",count=length//4,offset=start)
            if attr=="f":
                assert values.min()>=0 and values.max()<row["co"][1]//12,(kind,attr)
            else: assert np.isfinite(values).all(),(kind,attr)
    return model["purpose"]


def edge_ratio(data,position):
    # Report contrast at every possible render-region join relative to
    # adjacent scanlines. Large values merit direct visual inspection.
    window=data[:,position-32:position+32]
    means=np.mean(abs(np.diff(window,axis=1)),axis=0)
    return float(means[31]/max(.10,np.median(means)))


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--partial",action="store_true")
    parser.add_argument("--source",action="store_true")
    parser.add_argument("--set",choices=["both","seats","models"],default="both")
    options=parser.parse_args()
    mapping=assigned()
    all_ids=set(mapping)
    assert keys("model_plates.py","SHOTS")==all_ids-{"pad"}
    assert keys("seat_plates.py","STAGES")==all_ids
    checksums=set()
    primary={}
    pending=[]
    total=0
    for prefix in ("models","seats"):
        if options.set not in ("both",prefix): continue
        seat=prefix=="seats"
        wanted=all_ids if seat else all_ids-{"pad"}
        folder=ROOT/"assets/plates"/prefix
        assert not {p.stem for p in folder.glob("*.png")}-wanted
        for kind in sorted(wanted):
            purpose=source_pose(kind,seat,mapping[kind]) if options.source else mapping[kind] if seat else "service"
            path=folder/(kind+".png")
            if not path.exists():
                pending.append(prefix+"/"+kind)
                continue
            with Image.open(path) as im:
                assert im.mode=="RGB" and im.size==(2048,1152),(kind,im.mode,im.size)
                im.verify()
            with Image.open(path) as im:
                im.load()
                checksum=zlib.crc32(im.tobytes())
                assert checksum not in checksums,(prefix,kind,"duplicate frame")
                checksums.add(checksum)
                y=np.asarray(im.convert("L"),dtype=np.int16)
                spread=float(y.std())
                assert spread>18,(prefix,kind,"low contrast",spread)
                ratios=[edge_ratio(y,x) for x in (512,1024,1536)]+[edge_ratio(y.T,576)]
                sharp=max(ratios)
                assert sharp<4.0,(prefix,kind,"inspect join",ratios)
                if not seat: primary[kind]=y[::16,::16].copy()
                elif kind in primary:
                    delta=np.mean(abs(primary[kind]-y[::16,::16]))
                    assert delta>9,(kind,"check composition",delta)
            total+=path.stat().st_size
            print(f"{prefix}/{kind:9} {purpose:11} 2048 x 1152   luma SD {spread:4.1f}  peak join ratio {sharp:4.2f}")
    n=len(checksums)
    print(f"{n}/{n+len(pending)} unique 2K renders verified, {total/1e6:.1f} MB of PNG data.")
    if pending: print("Pending:",*pending)
    assert not pending or options.partial


if __name__=="__main__":
    main()
