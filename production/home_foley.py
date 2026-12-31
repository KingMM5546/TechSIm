"""Short diegetic effects for the kettle and the hanging ferns. No source recordings."""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf
root=Path(__file__).resolve().parents[1]
S=44100
rng=np.random.default_rng(39277)

def bed(t,start,end,ramp,tail,lo,hi):
    n=signal.sosfilt(signal.butter(2,[lo,hi],'bandpass',fs=S,output='sos'),rng.standard_normal(len(t)))
    return n/np.std(n)*np.clip((t-start)/ramp,0.,1.)*np.clip((end-t)/tail,0.,1.)

def drops(a,t,events,scale,metal):
    for when in events:
        low=rng.uniform(380,1400)
        y=np.maximum(0,t-when)
        amt=rng.uniform(.28,1.0)*scale
        decay=rng.uniform(36,112) if metal else rng.uniform(90,270)
        mod=amt*(-np.expm1(-2700*y))*np.exp(-decay*y)
        a+=mod*(np.sin(2*np.pi*low*(y+10*y*y))*.80+.23*np.sin(4*np.pi*low*y)+rng.standard_normal(len(t))*.21)
    return a

def write(stem,x):
    x=signal.sosfilt(signal.butter(1,105,'highpass',fs=S,output='sos'),x)
    x[-1500:]*=np.linspace(1,0,1500)
    x=np.tanh(x/np.std(x)*.19)
    sf.write(root/'assets'/'audio'/'home'/(stem+'.wav'),x*.73/np.max(np.abs(x)),S,subtype='PCM_16')

t=np.arange(int(.90*S))/S
spray=.055*bed(t,0,.82,.11,.18,1300,7400)+.09*bed(t,0,.76,.19,.12,460,1780)
a=drops(spray,t,rng.uniform(.03,.733,size=95),.45,False)
write('watering',drops(a,t,[.015,.12,.25,.43,.54,.70,.834],.55,False))

t=np.arange(int(1.90*S))/S
v=.037*bed(t,.013,1.72,.24,.43,1270,7050)+.093*bed(t,.006,1.63,.08,.35,300,1720)
v+=.044*bed(t,1.29,1.78,.09,.30,4100,10900)
env=np.clip(t/.046,0.,1.)*np.clip((1.58-t)/.28,0.,1.)
v+=env*(.12*np.sin(2*np.pi*(103*t-.5*t*t))+.055*np.sin(2*np.pi*206*t))
v=drops(v,t,rng.uniform(.34,1.49,size=71),.295,True)
write('espresso',drops(v,t,[.28,.534,1.494,1.60,1.78],.59,True))

