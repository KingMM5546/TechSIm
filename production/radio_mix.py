"""Match the 22 new original recordings against the approved title set.
    python production/radio_mix.py [raw-directory] [output-folder]
The original three masters are only read. Run on the source tree before Godot import.
"""
from pathlib import Path
import json, csv, hashlib, sys, subprocess, imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly,sosfilt,butter
from scipy.ndimage import maximum_filter1d, gaussian_filter1d

root=Path(__file__).resolve().parents[1]
orig=root/'assets'/'audio'
songs=json.loads((root/'production'/'radio.json').read_text(encoding='utf8'))
raw=Path(sys.argv[1]) if len(sys.argv)>1 else root/'build'/'three'/'music'
out=Path(sys.argv[2]) if len(sys.argv)>2 else orig/'radio'
out.mkdir(exist_ok=True,parents=True)
sos=np.array([[1.53512485958697,-2.69169618940638,1.19839281085285,1,-1.69065929318241,0.73248077421585],
              [1,-2,1,1,-1.99004745483398,0.99007225036621]])
def loud(a,fs):
    if fs!=48000: a=resample_poly(a,160,147,axis=0)
    part=4800
    energy=sosfilt(sos.astype('f'),a,axis=0)**2
    frames=energy[:len(energy)//part*part].reshape(-1,part,2).mean(axis=1).sum(axis=1)
    levels=np.convolve(frames,np.full(4,.25),mode='valid')
    base=levels[levels>1.18e-7].mean()
    return float(-.691+10*np.log10(levels[levels>base*.1].mean()))

def limit(a,headroom=.69):
    # Stereo linked. Frame rate 200 Hz, roll the gain in ahead of transients.
    b=np.pad(a,((0,(-len(a))%240),(0,0)))
    peaks=abs(b.reshape(-1,240,2)).max(axis=(1,2))
    gain=headroom/np.maximum(headroom,maximum_filter1d(peaks,17))
    smooth=gaussian_filter1d(gain,3,mode='nearest')
    knots=np.arange(len(gain))*240+120
    a*=np.interp(np.arange(len(a)),knots,smooth).astype('f')[:,None]
    return a

def continuous(a,fs):
    # Several recordings contain two movements and long silence. Pair quiet
    # releases with the next pickup, preserving the transients around them.
    block=fs//20
    power=np.mean(a.reshape(-1,block*2)**2,axis=1)
    gate=max(float(np.percentile(power,90))*1e-4,1e-7)
    active=power>gate
    first,last=np.flatnonzero(active)[[0,-1]]
    spans=[]
    start=max(0,int(first)-5)
    for off,on in np.flatnonzero(np.diff(np.r_[False,~active,False])).reshape(-1,2):
        if off<=first or on>last or on-off<23:continue
        if off-start>=22: spans.append((start*block,(off+3)*block))
        start=max(start,int(on)-3)
    spans.append((start*block,min(len(a),(int(last)+11)*block)))
    x=a[slice(*spans[0])].copy()
    for begin,end in spans[1:]:
        b=a[begin:end]
        cross=min(len(x)//3,len(b)//3,int(.78*fs))
        w=np.linspace(0,np.pi/2,cross,dtype='f')[:,None]
        mix=x[-cross:]*np.cos(w)+b[:cross]*np.sin(w)
        x=np.concatenate((x[:-cross],mix,b[cross:]))
    return x

references=[loud(*sf.read(orig/(name+'.ogg'),dtype='float32')) for name in ['sunpatch','benchlight','porchlight']]
target=float(np.median(references))
print('Target',target,references,flush=True)
preview=[]
report=[]
for i,(title,style,secs,_) in enumerate(songs):
    sources=list(raw.glob(f'{i:02d}-*.wav'))
    if len(sources)!=1: raise ValueError(f'Missing {title} or more than one source')
    src=sources[0]
    dest=out/f'{i:02d}.ogg'
    if not dest.exists() or dest.stat().st_size<40000 or dest.stat().st_mtime<max(src.stat().st_mtime,Path(__file__).stat().st_mtime):
        a,fs=sf.read(src,dtype='float32')
        assert fs==48000 and len(a)==secs*fs and a.shape[1]==2
        a=continuous(a,fs)
        a=sosfilt(butter(2,25,fs=fs,btype='highpass',output='sos').astype('f'),a,axis=0)
        for count,edge in [(7200,1),(108000,-1)]:
            a[::edge][:count]*=(np.sin(np.linspace(0,np.pi/2,count))**2)[:,None]
        for step in range(2):
            a=limit(a*10**((target-loud(a,fs))/20.))
        a=resample_poly(a,147,160,axis=0)
        part=raw/(dest.stem+'.temp.ogg')
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-v','error','-f','f32le','-ar','44100','-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','5','-metadata','title='+title,str(part)],check=True,input=np.ascontiguousarray(a,dtype='<f4').tobytes())
        assert part.stat().st_size>40000
        part.replace(dest)
        del a
    a,fs=sf.read(dest,dtype='float32')
    assert fs==44100 and 20.<len(a)/fs<=secs+.01
    secs=round(len(a)/fs,3)
    meter=loud(a,fs)
    peak=20.*np.log10(abs(a).max())
    power=np.mean(a[:len(a)//fs*fs].reshape(-1,fs*2)**2,axis=1)
    blank=int((power[3:-3]<1e-7).sum())
    at=int(fs*len(power)*.32)
    clip=a[at:at+fs*4].copy()
    for edge in [1,-1]:clip[::edge][:4500]*=np.linspace(0,1,4500)[:,None]
    preview.append(clip)
    clip=a[int(fs*len(power)*.78):int(fs*len(power)*.78)+fs*3].copy()
    for edge in [1,-1]:clip[::edge][:4500]*=np.linspace(0,1,4500)[:,None]
    preview.append(clip)
    print(i,title,*np.round([meter,peak],1),blank,flush=True)
    report.append([i,title,style,secs,round(meter,2),round(float(peak),2),blank,hashlib.sha256(src.read_bytes()).hexdigest(),hashlib.sha256(dest.read_bytes()).hexdigest()])
    del a
for first in range(0,len(preview),10):
    sf.write(raw/f'preview{first:02d}.wav',np.concatenate(preview[first:first+10]),44100)
with (raw/'mix.csv').open('w',encoding='utf8',newline='') as f:
    writer=csv.writer(f)
    writer.writerow(['index','title','style','seconds','integrated','sample peak','quiet seconds','source sha256','game sha256'])
    writer.writerows(report)

