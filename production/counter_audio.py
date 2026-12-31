"""Mechanical B. Recut only local workshop foley, with damped resonances."""
import numpy as np, soundfile as sf
from scipy import signal
from pathlib import Path
S=44100
out=Path('assets/audio/actions')
out.mkdir(exist_ok=True)
def tap(name,pitch=1,cutoff=3200,length=.14):
    x,s=sf.read('assets/audio/'+name+'.wav')
    x=signal.sosfilt(signal.butter(3,cutoff,fs=s,output='sos'),x)
    start=max(0,np.argmax(abs(x)>.15*max(abs(x)))-120)
    y=signal.resample_poly(x[start:],100,round(pitch*100))[:int(S*length)]
    y*=np.exp(-np.arange(len(y))/(S*length*.42))
    y[:65]*=np.linspace(0,1,65)
    y[-800:]*=np.linspace(1,0,800)
    return y/max(abs(y))
def stack(*items):
    y=np.zeros(max(round(t*S)+len(x) for t,x in items))
    for t,x in items:
        i=round(t*S)
        y[i:i+len(x)]+=x
    return y/max(abs(y))
def counter():
    return [
        stack((0,tap('key1',.9)),(.05,.62*tap('align',1.16))),
        stack((0,tap('pickup',1.18)),(.075,.85*tap('connect',.86)),(.106,.42*tap('spin0',1,2400,.21))),
        stack((0,tap('peel',1.43,4500,.21)),(.146,tap('laydown',1.24))),
        stack((0,tap('tray',1.1)),(.07,.82*tap('bit1',.93)),(.123,.67*tap('bit3',1.2)),(.14,.33*tap('bell',1.3,3100,.41)))]

# The UI and bench use separate buses. A recipe is the principal contact,
# playback ratio, duration in ms, optional secondary contact and delay in ms.
registry={}
waveforms=set()
def save(key,y,db):
    assert np.isfinite(y).all() and max(abs(y))>.99
    pcm=(.72*y*32768).astype('<i2').tobytes()
    assert pcm not in waveforms, 'Repeated waveform for '+key
    waveforms.add(pcm)
    sf.write(out/(key+'.wav'),.72*y,S)
    registry[key]=db

def make(rows,db):
    for row in rows.strip().splitlines():
        key,source,pitch,ms,*extra=row.split()
        ceiling=2300 if source=='wipe' else 4400
        layers=[(0,tap(source,float(pitch),ceiling,int(ms)/1000))]
        if extra:
            accent,delay=extra
            layers.append((int(delay)/1000,.48*tap(accent,.94,3200,.13)))
        save(key,stack(*layers),db-4 if source=="wipe" else db)

for name,x in zip(['supply','driver_order','ticket','paid'],counter()):
    save(name,x,-8)
make("""
driver_delivery pickup .81 189 key4 99
error key4 .65 130 key2 83
back key3 .76 94
pause switch_key .86 140
resume key1 1.06 126 bit3 38
cozy laydown 1.25 180 key1 62
tech connect .93 159 bit0 68
replace key2 .88 115 key0 67
board wipe 1.42 230 key3 74
directions peel 1.28 175
pin bit1 .96 108 key2 21
settings dial 1.15 170
volume bit2 1.27 65
unmute switch_key 1.26 123
skip dial .92 182 key3 77
motion key5 .92 126
speed align 1.18 136
slip wipe 1.13 235 bit2 19
catalog key0 .94 120
review key6 1.08 114 bit0 46
intake key1 .72 145 wipe 21
pickup_counter tray .83 212 key5 85
shelf laydown .86 230 bit1 71
phone dial .82 244
sofa wipe .77 340 laydown 42
sleep laydown .69 350 wipe 114
delivery tray .87 230 pickup 131
caddy tray 1.19 195 bit0 85
order peel .88 257 key2 65
""",-11)
ui=list(registry)
make("""
bench_in laydown .91 288 tray 75
bench_out pickup .8 290 key2 65
notify laydown 1.04 237 bell 128
drawer2 slide 1.16 608 bit0 270
close2 shut 1.18 640 key2 360
scope_in dial .79 252 bit1 104
scope_out dial 1.24 184
arrange tray 1.09 190
table wipe .93 215
front key0 .82 153 wipe 12
rear_view key2 .89 164 wipe 22
reset align .92 145
zoom bit2 .84 70
focus dial 1.34 92
guide key4 1.17 107
cancel key3 .67 115
move_tool tray .96 204 bit3 77
select_tool bit1 1.08 114
hand key5 .79 139
driver pickup .93 210 bit2 41
powered pickup .78 220 switch_key 84
pick key1 1.17 150
tweezers bit0 1.05 155 bit3 49
meter pickup 1.23 199 bit1 76
swab wipe 1.52 155
paste key3 .88 147 remove 71
ribbon peel 1.25 221 bit1 20
tape peel .85 247 key6 15
insert bit2 .9 163
lamp_off toggle .79 234
slot bit3 1.17 152
unslot bit0 .85 134
probe_live bit0 1.25 124 dial 60
probe_off bit1 .79 141
unroute remove 1.21 179
undo release 1.18 233
isolate toggle .84 284 key1 85
energize toggle 1.17 241 bit2 57
fault switch_key .78 166 key4 98
power switch_key 1.12 159 bit0 69
fan_in connect 1.08 214 bit2 43
fan_out remove .93 203
lift pickup .76 305 wipe 28
refit laydown .82 275 connect 83
strip peel 1.1 427
top remove 1.22 138
bottom remove 1.09 157
damaged wipe 1.31 275 remove 13
path align 1.04 175 wipe 7
lock0 connect 1.25 128
lock1 connect 1.13 137
anchor peel .97 290 key3 184
lint wipe 1.26 372 wipe 135
old wipe .82 480
die key4 .73 141 wipe 46
""",-9)
for i,name in enumerate(['battery','motor_l','motor_r','board']):
    make(f"""{name}_out pickup {.84+i*.09} 214 bit{i} 76
{name}_in connect {.73+i*.11} 194 key{i} 49""",-9)
for i,name in enumerate(['left','right','dpad','buttons','led']):
    make(f"{name} key{i} 1.1 151 bit{i%4} 54",-9)
    if i<4: make(f"sample_{name} key{i} .95 104",-12)
for i,name in enumerate(['console','pc','tv']):
    make(f"""load_{name} dial {.78+i*.14} 232 key{i} 119
signal_{name} bit{i} {.86+i*.17} 171 bit3 76""",-8)
make("""
start_load switch_key .94 173
start_signal key6 .96 153
""",-10)
# Print the parking contact into the turn so it cannot fire after cancellation.
for motor,n in [('spin',4),('turn',4)]:
    for action,ratio,accent in [('loosen',.94,None),('park',.98,'bit'),('tighten',1.07,None),
                                ('seat',1.1,'key'),('bolt',.83,'tray'),('mount',.91,'connect')]:
        for i in range(n):
            take=i
            if motor=='spin' and i==3:
                take=1
                ratio*=.81
            layers=[(0,tap(motor+str(take),ratio,5900,.34))]
            if accent:
                end=accent+str(i) if accent in ('bit','key') else accent
                layers.append((.175,.61*tap(end,1,4800,.15)))
            save(f'{motor}_{action}{i}',stack(*layers),-8)
with open('audio/actions.gd','w') as f:
    print('extends RefCounted\n# Generated by production/counter_audio.py',file=f)
    for group,names in [('UI',ui),('BENCH',[k for k in registry if k not in ui])]:
        print('const '+group+' = {',file=f)
        for k in names: print(f'\t"{k}": {registry[k]},',file=f)
        print('}',file=f)
print(len(registry),'cues')
