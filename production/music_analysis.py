import numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,find_peaks,correlate
from pathlib import Path
import sys
def tempo(path):
    sfobj=sf.SoundFile(path)
    y=sfobj.read(dtype='float32',always_2d=True).mean(axis=1)
    sr=sfobj.samplerate
    print(path,len(y)/sr,flush=True)
    hop=sr//200
    fs=sr/hop
    def onset(band):
        t=sosfilt(butter(3,band,btype='bandpass',output='sos',fs=sr),y)
        p=np.sqrt(np.mean(t[:(len(t)//hop)*hop].reshape(-1,hop)**2,axis=1))
        p=np.log1p(p/np.quantile(p,.66))
        o=np.maximum(0,p[3:]-p[:-3])
        return o
    kick=onset([35,113]);snap=onset([120,530]);hat=onset([4800,11000])
    v=kick+hat*.76+snap*.55
    def est(z):
        c=correlate(z-z.mean(),z-z.mean(),mode='full')
        c=c[len(z)-1:]/c[len(z)-1]
        peaks=find_peaks(c)[0];peaks=peaks[(peaks>fs*.21)&(peaks<fs*4.)]
        return '  '.join(f'{fs*60/k:.2f}({c[k]:.3f})' for k in sorted(peaks,key=lambda k:-c[k])[:6])
    print('kick',est(kick));print('hi',est(hat));print('sum',est(v))
    for i in range(0,int(len(v)/fs)-10,24):
        print(i,est(v[int(i*fs):int((i+24)*fs)]))
    np.savez(Path(path).with_suffix('.npz'),kick=kick,snap=snap,hat=hat,v=v,fs=fs)

for name in ['sunpatch','benchlight','porchlight']:tempo(Path(sys.argv[1])/(name+'.mp3'))
