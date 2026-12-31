"""Prepare three dry lines per actor from the approved local speech takes.

No external API. Godot stores just the normalized, trimmed one-shots. Set
--preview to also write small, numbered listening reels below build/two.
"""
import argparse
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly
from pathlib import Path
import soundfile as sf
import json

parser = argparse.ArgumentParser()
parser.add_argument("--preview",action="store_true")
parser.add_argument("--takes",type=Path,default=Path("build/two/speech"))
args=parser.parse_args()
stock = args.takes
target = Path("assets/audio/neighbors")
target.mkdir(parents=True,exist_ok=True)
cast = json.loads(Path("production/neighbors.json").read_text(encoding="utf-8"))
out_rate = 24000

def render(x,sr):
    if x.ndim>1:
        x=x.mean(axis=1)
    x=sosfilt(butter(3,82,fs=sr,btype="highpass",output="sos"),x)
    step=sr//100
    blocks=x[:len(x)//step*step].reshape((-1,step))
    level=np.sqrt(np.mean(blocks**2,axis=1))
    db=20*np.log10(np.maximum(level,1e-7))
    voiced=db>max(-58,db.max()-42)
    hits=np.flatnonzero(voiced)
    edges=np.flatnonzero(np.diff(hits)>25)
    if len(edges)<2:
        edges=np.argsort(np.diff(hits))[-2:]
    edges=sorted(sorted(edges,key=lambda i:hits[i+1]-hits[i],reverse=True)[:2])
    breaks=[0]+[i+1 for i in edges]+[len(hits)]
    cuts=[]
    for a,b in zip(breaks,breaks[1:]):
        p=max(0,hits[a]-5)*step
        q=min(len(level),hits[b-1]+13)*step
        take=x[p:q].copy()
        samples=blocks[hits[a:b]].ravel()
        rms=np.sqrt(np.mean(samples**2))
        take=take*10**(-19.5/20)/max(.003,rms)
        take=.95*np.tanh(take/.95)
        take=resample_poly(take,out_rate,sr)
        take[:480]*=np.linspace(0,1,480)**2
        take[-1440:]*=np.linspace(1,0,1440)**2
        assert np.max(abs(take))<1.0
        cuts.append(take)
    return cuts, [round((hits[i+1]-hits[i])*step/sr,2) for i in edges]

def reel(items,path):
    parts=[]
    for clip in items:
        parts.append(resample_poly(clip,2,3))
        parts.append(np.zeros(4000))
    sf.write(stock/path,np.concatenate(parts),16000,subtype="PCM_16")

previews=[]
for name,voice,*texts in cast:
    assert len(" [pause] [pause] ".join(texts))<=200
    path=stock/(name+".mp3")
    if not path.is_file(): print("missing",name); continue
    x,sr=sf.read(path)
    cuts,gaps=render(x,sr)
    print(f"{name:>6}  durations",*[round(len(clip)/out_rate,2) for clip in cuts]," gaps",gaps)
    assert len(cuts)==3
    for event,clip in zip(["hello","back","thanks"],cuts):
        sf.write(target/(name.lower()+"_"+event+".wav"),clip,out_rate,subtype="PCM_16")
    previews.append(cuts)
if args.preview:
    for start in range(0,len(previews),4):
        reel([part for cuts in previews[start:start+4] for part in cuts],f"reel{start//4}.wav")
    reel([parts[0] for parts in previews],"hello.wav")
    if len(previews)==17: reel([previews[i][j] for i,j in [(0,0),(0,1),(0,2),(2,0),(4,1),(6,0),(15,0),(15,1),(16,1),(16,2)]],"selection.wav")
