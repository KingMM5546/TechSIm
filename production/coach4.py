"""Cut the approved original dry recordings into individual in-game voice lines.

Supply a JSON map of take labels to WAVs. The raw recordings and companion
continuation state stay outside the game repository, alongside the work files.
The cut manifest and text are enough to audit every exported event.
"""
from pathlib import Path
import argparse, json, math
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly

cli=argparse.ArgumentParser(description=__doc__)
cli.add_argument('takes',type=Path)
cli.add_argument('review',type=Path)
args=cli.parse_args()
root=Path(__file__).resolve().parents[1]
out=root/'assets/audio/coach'
out.mkdir(parents=True,exist_ok=True)
args.review.mkdir(parents=True,exist_ok=True)
sheet=json.loads((root/'production/coach4.json').read_text(encoding='utf8'))
sheet.update(json.loads((root/'production/expansion4.json').read_text(encoding='utf8')))
files=json.loads(args.takes.read_text(encoding='utf-8-sig'))
def rms(a):return np.sqrt(np.mean(np.square(a))+1e-14)
def db(x):return 20*np.log10(np.maximum(x,1e-10))
def amp(d):return 10.**(d/20.)
def frames(x,sr,secs):
    n=max(1,int(sr*secs))
    y=x[:len(x)//n*n].reshape((-1,n))
    return np.sqrt(np.mean(y*y,axis=1)+1e-15)
def runs(z):
    indexes=np.flatnonzero(np.diff(np.r_[False,z,False].astype(int)))
    return [(int(a),int(b)) for a,b in zip(indexes[::2],indexes[1::2])]
def cut(x,sr):
    # Short mechanical transients outside the speech have no role in the mix.
    power=frames(x,sr,.005)
    peak=np.percentile(power,90)
    lim=max(amp(-60),peak*amp(-37))
    hits=np.flatnonzero(power>lim)
    islands=[]
    if len(hits):
        for group in np.split(hits,np.where(np.diff(hits)>16)[0]+1):
            if len(group)>=6:islands.append((group[0],group[-1]))
    if not islands:raise ValueError('No voice')
    lo=max(0,round((islands[0][0]*.005-.093)*sr))
    hi=min(len(x),round((islands[-1][1]*.005+.155)*sr))
    return x[lo:hi].copy(),lo/sr,hi/sr
def pace(x,sr,name):
    # Keep the spoken performance at native pitch. Shorten only quiet
    # pauses between words or sentences, with 10 ms joins in room tone.
    if name=="handover":
        # The performer restarted "I'll bring it" after the first sentence.
        x=np.r_[x[:round(sr*1.73)],x[round(sr*2.78):]]
    hop=round(sr*.01)
    envelope=np.max(np.abs(x[:len(x)//hop*hop].reshape(-1,hop)),axis=1)
    edge=max(.00015,np.percentile(envelope,95)*.008)
    gaps=runs(envelope<edge)
    for a,b in reversed(gaps):
        if b>=len(envelope)-2:continue
        if a==0:
            if b>15:x=x[(b-8)*hop:]
            continue
        n=b-a
        if n<=17:continue
        keep=round(np.interp(n,[17,23,40,58,82,130],[17,16,17,22,29,33]))
        lo=(a+keep//2-1)*hop
        hi=lo+(n-keep)*hop
        blend=np.linspace(0.,1.,hop)
        x=np.r_[x[:lo],x[lo:lo+hop]*(1.-blend)+x[hi:hi+hop]*blend,x[hi+hop:]]
    return x

def master(x,sr):
    x=sosfilt(butter(2,62,'high',fs=sr,output='sos'),x)
    window=frames(x,sr,.030)
    active=window[window>max(window.max()*.028,amp(-56.))]
    x*=amp(-18.8)/rms(active)
    # Soft safety ceiling. Keep the speaking voice natural below threshold.
    a=np.abs(x)
    knee,ceiling=amp(-5),amp(-2.5)
    top=a>knee
    x[top]=np.sign(x[top])*(knee+(ceiling-knee)*np.tanh((a[top]-knee)/(ceiling-knee)))
    fade=round(sr*.015)
    x[:fade]*=np.linspace(0,1,fade)
    x[-fade:]*=np.linspace(1,0,fade)
    return x
entries={}
cuts={}
checks=[]
for take,lines in sheet.items():
    print("Take",take,flush=True)
    audio,sr=sf.read(files[take],always_2d=True)
    audio=np.mean(audio,axis=1)
    for i,(name,start,end,line) in enumerate(lines):
        # Re-recorded for the final interaction design. Leave the previous
        # markers in place because neighboring split points depend on them.
        if take!="coachChecks" and name=="supply":continue
        if take!="coachHands" and name in {"assist","electric","test_pad"}:continue
        if name=="scene_works" and take!="worksStory":continue
        lo=(start+lines[i-1][2])*.5 if i else 0.
        if take=="worksStory":lo=.20  # join falls in room tone after the preceding final consonant
        hi=(end+lines[i+1][1])*.5 if i+1<len(lines) else len(audio)/sr
        clip=audio[round(sr*lo):round(sr*hi)].copy()
        clip,lower,upper=cut(clip,sr)
        if name=="spec_modules":
            # A good live output clears a path. A good module scan clears
            # only that module. Keep the first sentence about selecting it.
            clip=clip[:round(2.78*sr)]
            upper=lower+2.78
            line=line.split(". ",1)[0]+"."
        if name=="bonus":
            # Remove one isolated lip click in the gap between sentences.
            a,b=round(2.093*sr),round(2.185*sr)
            ramp=round(.006*sr)
            clip[a:b]*=np.r_[np.linspace(1.,0.,ramp),np.zeros(b-a-2*ramp),np.linspace(0.,1.,ramp)]
        if name=="test_console":
            # A silent or disconnected unit must not imply an audible fan.
            clip=clip[round(1.62*sr):]
            lower+=1.62
            line=line.split(". ",1)[1]
        clip=master(pace(clip,sr,name),sr)
        if sr!=48000:
            clip=resample_poly(clip,48000,sr)
        assert name not in entries
        target=out/(name+'.ogg')
        # Skip rewriting the random stream serial if the decoded take is identical.
        from io import BytesIO
        buf=BytesIO()
        # Feed Vorbis incrementally on the longer story readings to avoid
        # exceeding the Windows stack in the native codec.
        if name.startswith('scene_'):
            with sf.SoundFile(buf,'w',48000,1,format='OGG',subtype='VORBIS') as stream:
                for k in range(0,len(clip),48000):
                    stream.write(clip[k:k+48000])
        else:
            sf.write(buf,clip,48000,format='OGG',subtype='VORBIS')
        buf.seek(0)
        original=sf.read(target)[0] if target.exists() else None
        if original is None or not np.array_equal(original,sf.read(buf)[0]):target.write_bytes(buf.getvalue())
        sample,f=sf.read(target)
        duration=round(len(sample)/f,3)
        peak=round(float(db(np.max(np.abs(sample)))),1)
        total=round(float(db(rms(sample))),1)
        assert f==48000 and 1.3<duration<(27.0 if name.startswith("scene_") else 9.0) and peak<-.2 and -29<total<-14,(name,peak,total,duration)
        assert len(line)<(360 if name.startswith("scene_") else 165)
        if lower<.025 or upper>=hi-lo-.025:checks.append((name,'edge',lower,upper,hi-lo))
        cuts[name]=[take,round(lo+lower,3),round(lo+upper,3),duration,total,peak]
        entries[name]=[line.replace("'","’"),duration]
assert set(p.stem for p in out.glob("*.ogg"))==set(entries)
doc="extends RefCounted\n## Spoken text and clip duration in seconds. Generated by production/coach4.py.\nconst LINES:={\n"
for name,row in entries.items():
    doc+='\t'+json.dumps(name)+':'+json.dumps(row,ensure_ascii=False)+',\n'
(root/'audio/player_lines.gd').write_text(doc+'}\n',encoding='utf8',newline='\n')
(args.review/'cuts.json').write_text(json.dumps(cuts,indent=1),encoding='utf8')
print('Clips',len(entries),'duration',round(sum(v[1] for v in entries.values()),2),'peak',max(c[5] for c in cuts.values()))
print('Loudness range RMS',min(c[4] for c in cuts.values()),max(c[4] for c in cuts.values()),'check cuts',checks)

