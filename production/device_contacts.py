"""Build 2 Mechanical B. One local contact per operation from the approved
case recordings, hardware transients and damped body resonances. No network."""
import json
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly, fftconvolve
from functools import lru_cache

rate=44100
bank=Path("assets/audio")
root=bank/"contact"
root.mkdir(exist_ok=True)
workflow=json.loads(Path("shop/new_devices.gd").read_text(encoding="utf8").split("const SFX := ",1)[-1].strip())
rng=np.random.default_rng(72481)
equipment={}
hashes=set()
previews=[]
# shell response frequency, playback ratio, amplitude of very short reflections
materials={"radio":(540,.97,.19),"mouse":(680,1.24,.09),"router":(380,1.09,.14),
           "player":(467,1.05,.24),"camera":(714,1.12,.22),"keyboard":(277,.9,.23),
           "speaker":(193,.78,.35),"reader":(618,1.17,.13),"phone":(805,1.18,.20),
           "tablet":(566,1.07,.19),"arcade":(340,.92,.24),"handheld":(456,1.035,.15),
           "synth":(319,.95,.23),"laptop":(451,.935,.22),"mini":(355,1.01,.24),"gpu":(267,.8,.29)}
def axis(length):
    return np.arange(round(rate*length))/rate
def band(x,a,b):
    return sosfilt(butter(2,[a,b],btype="bandpass",fs=rate,output="sos"),x)
def peak(x):
    return x/max(1e-7,np.max(np.abs(x)))
@lru_cache(None)
def original(stem):
    p=bank/"actions"/(stem+".wav")
    if not p.is_file(): p=bank/(stem+".wav")
    x,sr=sf.read(p)
    assert sr==rate
    if x.ndim==2: x=x.mean(axis=1)
    return x[max(0,int(np.argmax(np.abs(x)>.092*np.max(np.abs(x))))-137):]
def cut(stem,speed,length,high=5600,low=46):
    x=resample_poly(original(stem),100,round(speed*100))[:round(length*rate)]
    x=band(x,low,high)
    x*=np.exp(-np.arange(len(x))/(length*rate*.67))
    x[:48]*=np.linspace(0,1,48)
    x[-605:]*=np.linspace(1,0,605)
    return peak(x)
def place(y,x,t,v=1):
    begin=int(t*rate)
    count=min(len(y)-begin,len(x))
    if count>0: y[begin:begin+count]+=v*x[:count]
def ticks(y,t,kind="key2",n=4,period=.037,speed=1.,level=.55):
    for i in range(n):
        place(y,cut(kind,speed*(1+rng.uniform(-.12,.12)),.079),t+i*period*(1+.043*i),level*(1-i/(1.6*n)))
def air(y,start,seconds,lo,hi,v,spin=0):
    t=axis(seconds)
    x=band(rng.normal(size=len(t)),lo,hi)
    x*=np.sin(np.pi*t/seconds)**1.34
    if spin:
        x*=.71+.29*np.cos(2*np.pi*(spin*(t-.24*t*t/seconds)))
    place(y,peak(x),start,v)
def body(y,f,amt):
    t=axis(.08)
    h=np.zeros_like(t)
    for k in [1,1.82,2.72,4.19]:
        h+=np.sin(2*np.pi*t*f*k)*np.exp(-t*(69+k*23))/np.sqrt(k)
    return y+amt*peak(fftconvolve(y,h,mode="full")[:len(y)])
def write(name,y,db):
    y=band(peak(y),56,12500)
    clip=np.where(np.abs(y)>np.max(np.abs(y))*.0055)[0]
    y=y[:int(clip[-1])+387]
    y[:42]*=np.linspace(0,1,42)
    y[-494:]*=np.linspace(1,0,494)
    assert np.all(np.isfinite(y)) and max(abs(y))>.04
    y=.68*peak(y)
    b=(y*32767).astype("<i2").tobytes()
    assert b not in hashes
    hashes.add(b)
    sf.write(root/(name+".wav"),y,rate,subtype="PCM_16")
    equipment[name]=db
    return y

for kind,steps in workflow.items():
    fundamental,speed,amt=materials[kind]
    for action,seed in steps.items():
        test=action in ("load","signal")
        y=np.zeros_like(axis(.83 if test else .51))
        f=fundamental*rng.uniform(.909,1.09)
        sp=speed*rng.uniform(.91,1.09)
        soft=seed in ("lint","old","strip","unroute","align","anchor","path")
        db=-12.5 if soft else -9.5
        if test:
            # Show the actual diagnostic event in sound. No musical motifs.
            db=-11.3
            place(y,cut("key5" if action=="load" else "key3",sp,.13),0,.36)
            if kind=="radio":
                air(y,.033,.411,550,2820,.34,6.7)
                ticks(y,.099,"bit2",3,.090,1.25,.29)
            elif kind in ("mouse","keyboard","synth","reader","arcade","handheld"):
                gestures={"mouse":("dial",6,.028),"keyboard":("key2",4,.070),
                    "synth":("key4",3,.075),"reader":("switch_key",2,.115),
                    "arcade":("sample_left",3,.089),"handheld":("sample_right",3,.091)}
                key,n,dt=gestures[kind]
                if action=="signal": key,n="buttons",2
                ticks(y,.051,key,n,dt,sp,.62)
            elif kind in ("mini","gpu","laptop","player"):
                air(y,.021,.48,121,1730,.55,24 if kind=="player" else 43)
                place(y,cut("spin2",sp*.68,.37,2400),.028,.31)
                if kind=="player": ticks(y,.057,"key3",7,.038,1.6,.22)
            elif kind=="camera":
                ticks(y,.04,"switch_key",2,.064,sp,.77)
                place(y,cut("shut",1.6,.17),.13,.32)
            elif kind=="speaker":
                air(y,.02,.372,74,352,.53)
                air(y,.119,.316,489,1604,.21)
            elif kind=="tablet":
                air(y,.08,.31,1300,4600,.25,6.)
                ticks(y,.008,"bit3",2,.151,1.3,.48)
            else:
                ticks(y,.041,"bit3",4,.052 if kind=="router" else .038,sp,.35)
                air(y,.036,.261,190,1170,.28,9.)
            place(y,cut(seed,sp,.14,3200),.327 if action=="signal" else .259,.39)
        else:
            duration=.34 if soft else .235
            place(y,cut(seed,sp,duration),.002,.78)
            if soft:
                air(y,.007,duration*.8,1740,3800,.137,9.)
                if seed not in ["old","lint"]: place(y,cut("bit0",sp*1.13,.071),.194,.15)
            else:
                # One firm latch, a double contact or a brief detent train.
                if action in ["wheel","axle","wind","center","return_leg","bar","press"]:
                    ticks(y,.067,"bit1",4,.026,sp*1.15,.28)
                elif action in ["chamber","pod","felt","slide","sink","refit","module","locate","gate"]:
                    place(y,cut("laydown",sp,.139,2300),.108,.43)
                elif action in ["spring","catch","clamp","clip_l","clip_r","pin_a","pin_b","buckle","lock","right_clip","left_clip"]:
                    place(y,cut("key0",sp*.8,.09,4050),rng.uniform(.038,.067),.48)
                else:
                    place(y,cut("bit3",sp,.1),rng.uniform(.034,.079),.29)
        result=write("device_"+kind+"_"+action,body(y,f,amt),db)
        if kind in ("radio","mouse","camera","gpu") and (action!="signal"):
            previews.append(np.concatenate([result,np.zeros(8750)]))
# Light tactile cues exclusive to the test drawer, paper UI and home.
for name,layers,db in [
    ("dock_out",[("slide",1.53,.204,.0,.67),("bit2",1.34,.099,.144,.54)],-11),
    ("dock_in",[("shut",1.42,.214,.0,.50),("key2",1.25,.08,.113,.41)],-11),
    ("bean",[("wipe",.70,.24,.0,.28),("wipe",1.07,.206,.213,.21),("wipe",.77,.29,.389,.24)],-17),
    ("cart_add",[("key5",.97,.117,.0,.7),("bit3",1.07,.1,.063,.46)],-12),
    ("cart_remove",[("key0",1.0,.126,.0,.48),("release",1.27,.149,.079,.43)],-12),
    ("pass_job",[("peel",1.11,.193,.0,.47),("release",.93,.132,.114,.45)],-12),
    ("review_many",[("ticket",1.19,.19,.0,.60),("peel",1.17,.138,.096,.31),("ticket",1.31,.19,.172,.48)],-14),
    ("quick_wait",[("switch_key",.81,.17,.0,.42),("key5",1.2,.091,.078,.28)],-12),
    ("wall_click",[("switch_key",.76,.163,.0,.65),("key1",.9,.138,.072,.29)],-10.5)]:
    y=np.zeros_like(axis(.74))
    for seed,ratio,length,when,gain in layers: place(y,cut(seed,ratio,length),when,gain)
    previews.append(np.concatenate([write(name,y,db),np.zeros(6500)]))
Path("audio/contacts.gd").write_text("extends RefCounted\n# Generated by production/device_contacts.py from approved project foley.\nconst LEVELS := "+json.dumps(equipment,indent="\t")+"\n",encoding="utf8")
print(len(hashes),"distinct new contacts",sum(len(v) for v in workflow.values()),"device events")
folder=Path("build/two")
folder.mkdir(parents=True,exist_ok=True)
sf.write(folder/"contacts.mp3",resample_poly(np.concatenate(previews),160,441),16000,compression_level=.8)
