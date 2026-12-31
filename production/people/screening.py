"""Lay the workshop music, room and synchronous handoff contacts under review.gd."""
import sys, os, subprocess, math
from pathlib import Path
import soundfile as sf
import numpy as np
from scipy import signal
import imageio_ffmpeg
work=Path(sys.argv[1])
box=work/'peoplepreview'/'evidence'
out=Path(sys.argv[2])
source=Path("assets/audio")
ffmpeg=imageio_ffmpeg.get_ffmpeg_exe()
fps=24
runtime=671/fps
rate=44100
out.parent.mkdir(parents=True,exist_ok=True)
def read(name,start=0):
    file_rate=sf.info(name).samplerate
    t,sr=sf.read(name,always_2d=True,dtype='float32',start=int(start*file_rate),frames=int(file_rate*runtime)+10)
    if sr!=rate:t=signal.resample_poly(t,rate,sr,axis=0)
    if t.shape[1]==1:t=t.repeat(2,axis=1)
    return t
n=round(rate*runtime)
mix=read(work/'production'/'sunpatch_mix.wav',37.35)[:n,:2]*.78
mix+=read(work/'production'/'workshop.wav')[:n,:2]*.287
def lay(key,t,gain,pitch=1.,pan=0.):
    w=read(source/(key+'.wav'))
    if pitch!=1.:w=signal.resample_poly(w,100,round(pitch*100),axis=0)
    a=round(t*rate)
    k=min(n-a,len(w))
    mix[a:a+k]+=w[:k]*gain*np.array([1-pan,1+pan])
lay('bell',.24,.139,.965,-.23)
for i,t in enumerate([3.667,8.542,11.25,14.50,17.625]):
    lay('ticket',t-1.11,.214 if i<2 else .176,1.+.016*i,-.211)
    lay('laydown',t-.017,.417+.03*i,[1.,.932,.824,.712,.771][i])
    lay('tray',t+.47,.196,.979-.045*i,.24)
for i,t in enumerate([4.83,5.29,5.79,6.22,6.69,9.427,12.584,15.172,18.108,18.51,18.989,19.317]):
    lay('step'+str(i%8),t,.117 if t<10 else .087,1.,-.24)
lay('tray',19.59,.29,.764,-.144)
lay('bell',21.52,.212,.949,-.135)
lay('pickup',23.988,.238,.96,.221)
lay('ticket',25.39,.245,.91)
lay('switch_key',26.743,.133)
lay('laydown',26.897,.325,1.04)
clamp=np.tanh(mix*1.29)
clamp*=.89/np.max(abs(clamp))
clamp[:int(.187*rate)]*=np.linspace(0,1,int(.187*rate))[:,None]
clamp[-int(.822*rate):]*=np.linspace(1,0,int(.822*rate))[:,None]
print("Screening mix peak",20*np.log10(abs(clamp).max()),"RMS",10*np.log10(np.mean(clamp**2)))
wav=box/'screening.wav'
sf.write(wav,clamp,rate)
subprocess.run([ffmpeg,'-v','error','-y','-i',str(box/'TechSim-handoffs.mp4'),'-i',str(wav),
                '-c:v','libx264','-preset','fast','-threads','2','-crf','17','-pix_fmt','yuv420p',
                '-c:a','aac','-b:a','224k','-movflags','+faststart','-shortest',str(out)],check=True)
subprocess.run([ffmpeg,'-v','error','-i',str(out),'-f','null','-'],check=True)
print(out,out.stat().st_size)
