"""Edit the original 12 two-second Runway performances plus six ancillary recordings
into normalized, transient aligned mechanical spot sounds. No external samples."""
from pathlib import Path
import numpy as np
from scipy import signal
import sys,soundfile as sf,subprocess,imageio_ffmpeg
src=Path(sys.argv[1])
dest=Path('assets/audio')
sounds={"driver":"music-6s-c1e754fdbf73.wav","sneaker":"music-9s-a86c9607544c.wav","tray":"music-7s-15c8d55a3dc4.wav","handtools":"music-9s-a49aae3f1a1b.wav","street":"music-38s-f95dc21f07f7.wav","plastic":"music-8s-679a735aa34e.wav"}
rate=44100
lib={}
def read(key,a,b):
    if key not in lib:
        x,s=sf.read(src/sounds.get(key,key+'.mp3'),dtype='float32',always_2d=True)
        if s!=rate:x=signal.resample_poly(x,rate,s,axis=0)
        lib[key]=x.mean(1)
    return lib[key][round(a*rate):round(b*rate)].copy()
def fade(x,seconds):
    n=min(len(x)//3,round(seconds*rate))
    x[-n:]*=np.linspace(1,0,n)
    x[:36]*=np.linspace(0,1,36)
    return x
def cut(key,a,b,gain=1.,pitch=1.,floor=68,ceiling=11900):
    x=read(key,a,b)
    x=signal.sosfilt(signal.butter(2,[floor,ceiling],btype='bandpass',fs=rate,output='sos'),x)
    if pitch!=1.:
        x=signal.resample_poly(x,100,round(pitch*100))
    return fade(x,.061)*(gain/max(.001,abs(x).max()))
def put(key,components,peak=.722):
    size=max(round(t*rate)+len(x) for t,x in components)
    y=np.zeros(size)
    for t,x in components:
        start=round(t*rate)
        y[start:start+len(x)]+=x
    y=np.tanh(y*.93)
    y*=peak/max(.001,abs(y).max())
    sf.write(dest/(key+'.wav'),y,rate,subtype='PCM_16')
    print(key,len(y),flush=True)
def one(name,*args,peak=.705):
    put(name,[(0,cut(*args))],peak)
one('slide','drawer',.056,1.281,1,.976,49,5100)
one('shut','slideshut',.038,1.293,1,1.069,51,6220)
put('connect',[(0,cut('jack',0,.305,1,.966)),(.031,cut('plastic',3.084,3.477,.252,.73,69,3300))])
one('remove','unjack',1.592,1.91,1,.97)
put('release',[(0,cut('shell',1.491,1.825,.733,.87)),(.111,cut('plastic',4.18,4.616,.527,.814))])
put('close_case',[(0,cut('cradle',.116,.397,.392,.689)),(.066,cut('shell',.338,.777,1,.835)),(.216,cut('shell',1.515,1.84,.764,1.078))])
for i,t in enumerate([2.129,3.693,4.934,6.453]):
    put('turn'+str(i),[(0,cut('handtools',t,t+.367,.66,.91+.025*i,88,6900)),(.047,cut('fastener',.799,1.239,.401,.87+i*.057,160,6200))])
for i,(a,b) in enumerate([(.10,.548),(1.22,1.76),(2.345,2.846)]):
    put('spin'+str(i),[(0,cut('driver',a,b,1,1,81,8300)),(.031,cut('fastener',.812,1.081,.201,.84))])
one('tray','reservoir',1.466,1.857,1,.898)
one('pickup','tray',2.495,3.068,1,.833,226,8854)
for i,t in enumerate([.425,.807,5.804,6.024]):
    one('bit'+str(i),'tray',t-.023,t+.177,1,.81+i*.049,112,9400)
put('laydown',[(0,cut('cradle',.109,.342,.872,.683,43,5200)),(.087,cut('sneaker',.157,.433,.694,.956,46,2500))])
one('toggle','switch',0,.62,1,.782,133,8861)
# The continuous printer whine works better as a short feed followed by the cut.
put('ticket',[(0,cut('paper',0,.152,.218,.805,90,3360)),(.086,cut('paper',1.52,1.998,.334,.828,90,3756)),(.418,cut('plastic',5.149,5.664,.631,.736,90,6832))])
one('bell','bell',0,1.948,1,.947,170,8700)
one('dial','selector',.097,.511,1,.844)
for i,t in enumerate([.109,1.687,3.061,4.171,5.169,6.054,7.224]):
    one('key'+str(i),'plastic',t,t+.349,1,.955+i*.026,79,7550)
for i,t in enumerate([.142,1.006,1.967,2.919,3.935,4.889,5.806,6.762]):
    one('step'+str(i),'sneaker',t,t+.599,1,1.,42,7307,peak=.59)
one('wipe','handtools',.324,1.544,1,.621,670,4900)
one('peel','handtools',7.792,8.697,1,.702,122,6201)
one('align','selector',.536,.746,1,.924)
one('switch_key','cradle',.846,1.139,1,.85,65,7000)
# Crossfade the street session at a shared zero-gain edge for uninterrupted ambience.
a,s=sf.read(src/sounds['street'],dtype='float32',always_2d=True)
y=signal.sosfilt(signal.butter(2,[52,8500],fs=s,btype='bandpass',output='sos'),a,axis=0)
n=s*3
t=np.linspace(0,np.pi/2,n)[:,None]
y[n:2*n]=np.sin(t)*y[n:2*n]+np.cos(t)*y[-n:]
y=y[n:-n];y*=.54/np.max(abs(y))
sf.write(src/'workshop.wav',y,s)
subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-y','-i',str(src/'workshop.wav'),'-c:a','libvorbis','-q:a','4.6',str(dest/'workshop.ogg')],check=True)
