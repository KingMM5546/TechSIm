"""Cut the new commissioned performances at the natural breaks between lines.
Input takes stay in the private workspace. Rendered one-shots accompany the game.
"""
from pathlib import Path
import numpy as np, soundfile as sf, json
from scipy.signal import sosfilt,butter,resample_poly
root=Path('build/three/takes')
out=Path('assets/audio/neighbors')
entries=json.loads(Path('production/neighbors3.json').read_text(encoding='utf8'))
clips=[]
records={}
for who,voice,*lines in entries:
    x,sr=sf.read(root/(who+'.mp3'))
    if x.ndim>1:x=x.mean(1)
    x=sosfilt(butter(3,82,fs=sr,btype='highpass',output='sos'),x)
    step=sr//100
    frames=x[:len(x)//step*step].reshape((-1,step))
    db=10*np.log10(np.maximum(1e-10,np.mean(frames**2,axis=1)))
    active=np.flatnonzero(db>max(-56.,db.max()-42.))
    jumps=np.diff(active)
    ranks=np.argsort(jumps)[::-1]
    n=len(lines)
    cuts=[0]+[e+1 for e in sorted(ranks[:n-1])]+[len(active)]
    print(who, "pauses",jumps[ranks[:n]].tolist(), "durations",end=" ")
    key=who.removesuffix('Story')
    if key not in records: records[key]=[]
    for pos,(a,b) in enumerate(zip(cuts,cuts[1:])):
        start=max(0,active[a]-6)
        end=min(len(db),active[b-1]+16)
        y=x[step*start:step*end]
        rms=np.sqrt(np.mean(frames[active[a:b]]**2))
        y=.95*np.tanh(y*(10**(-19.5/20))/max(.001,rms)/.95)
        y=resample_poly(y,24000,sr)
        y[:480]*=np.linspace(0,1,480)**2
        y[-1350:]*=np.linspace(1,0,1350)**2
        assert len(y)>4800 and np.max(np.abs(y))<1
        idx=3+len(records[key])
        records[key].append(lines[pos])
        print(round(len(y)/24000,2),end=" ")
        sf.write(out/(key.lower()+"_alt"+str(idx)+".wav"),y,24000,subtype="PCM_16")
        clips.extend([y,np.zeros(10500)])
    clips.append(np.zeros(8700))
    print()
    if who in ["Jo","Tess","Diego","Arlo","Ren","Rosa","RosaStory"]:
        sf.write(root/("review_"+who+".wav"),np.concatenate(clips),24000,subtype="PCM_16")
        clips=[]
assert sum(len(p) for p in records.values())==77
Path('audio/neighborhood.gd').write_text('extends RefCounted\n## Alternate performances, indexed after the original three.\nconst LINES:='+json.dumps(records,ensure_ascii=False,indent=1)+'\n',encoding='utf8',newline='\n')
