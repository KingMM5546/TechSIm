"""TechSim's three original Runway tracks, arranged for a mellow workshop.
Local drum kit, mechanical samples from this same sound bank, replayable edits.
One piece at a time. The unedited originals stay in the private review folder.
"""
import sys, math, subprocess, imageio_ffmpeg
import numpy as np
import soundfile as sf
from pathlib import Path
from scipy import signal
root=Path(sys.argv[1])
out=Path('assets/audio')
sr=44100
def hzpass(y,cut,kind='lowpass',order=2):
    sos=signal.butter(order,cut,btype=kind,fs=sr,output='sos').astype('f')
    return signal.sosfilt(sos,y.astype('f'),axis=0)
def tim(sec):
    return np.arange(round(sec*sr),dtype='f')/sr
def scale(y):
    return y/max(.0001,np.max(np.abs(y)))
def kit(rng,timbre):
    def noise(t):
        return rng.standard_normal(len(t),dtype='f')
    def osc(t,f):
        return np.sin(2*np.pi*f*t)
    def env(t,d,a):
        return (1-np.exp(-t/a))*np.exp(-t/d)
    t=tim(.526)
    f0=[52.,48.,56.][timbre]
    phase=2*np.pi*(f0*t+2.4*(1.-np.exp(-t/.024))+.39*(1.-np.exp(-t/.0021)))
    skin=env(t,.097,.0011)*np.sin(phase)
    kick=scale(np.tanh(1.85*(skin+.085*env(t,.015,.0006)*hzpass(noise(t),1900))))
    t=tim(.32)
    snare=env(t,.061,.00077)*hzpass(noise(t),[620,6600],'bandpass')
    drum=env(t,.044,.00063)*(.9*osc(t,179.+12.*np.exp(-t/.022))+.36*osc(t,358.))
    wood=sf.read(root/'cradle.mp3',dtype='f',always_2d=True)[0].mean(1)
    wood=wood[int(.146*sr):int(.146*sr)+len(t)]
    stick=scale(wood)*np.exp(-t/.126)
    snap=scale(hzpass(np.tanh(1.43*(.68*snare+.535*drum+.31*stick)),5200))
    t=tim(.196)
    hat=scale(hzpass(noise(t),[5200,10200],'bandpass',3)*env(t,.019,.0013))
    shaker=scale(hzpass(noise(t),[3700,8100],'bandpass')*env(t,.037,.019))
    t=tim(.211)
    rim=scale(env(t,.038,.0005)*(.21*osc(t,391)+.28*osc(t,739)+.42*hzpass(noise(t),[1400,5300],'bandpass')))
    return kick,snap,hat,shaker,rim
def mix(name,ix,beat,phase,speed,drop,breakdown,exit_):
    # Measured pulse of each render. The last song has six subdivisions per pair of beats.
    rng=np.random.default_rng(99+ix)
    kick,snap,hat,shaker,rim=kit(rng,ix)
    y,sr_native=sf.read(root/(name+'.mp3'),dtype='float32',always_2d=True)
    assert sr_native==sr and y.shape[1]==2
    n=len(y)
    y=hzpass(hzpass(y,34,'highpass'),[6480,5440,5870][ix],order=3)
    y+=hzpass(y,108)*.158
    rms=np.sqrt(np.mean(y**2))
    y*=.088/max(.001,rms)
    y=np.tanh(y*1.67)*.622
    # Dry mono focus and faint tape crossfeed under the real stereo recording.
    y=.877*y+.123*y[:,::-1]
    y[726:]+=.038*y[:-726,::-1]
    kitbus=np.zeros((n,2),dtype='f')
    envelope=np.ones(n,dtype='f')
    def strike(at,sample,gain,pan=.0,jitter=.003):
        i=round((at+rng.normal(0,jitter))*sr)
        if i<0 or i>=n:return
        k=min(n-i,len(sample))
        g=gain*rng.uniform(.939,1.033)
        kitbus[i:i+k,0]+=sample[:k]*(1-pan)*g
        kitbus[i:i+k,1]+=sample[:k]*(1+pan)*g
    bars=int(n/sr/beat/4)
    for bar in range(bars):
        stamp=phase+bar*4*beat
        if stamp>=exit_:break
        if ix==0:stamp+=np.interp(stamp,[0,108,134,154,167],[0,-.004,-.019,-.05,-.086])
        elif ix==2:stamp+=np.interp(stamp,[0,73,96,115,127],[0,-.014,.014,.0,-.018])
        amp=float(np.interp(stamp,[0,drop-3,drop,breakdown[0]-1,breakdown[0],breakdown[1]-3,breakdown[1],exit_-4,exit_],[0.,.26,1,1,.23,.38,1,.91,.09]))
        alt=bar%8
        kseq=[[(0,1.),(1.526,.62),(2,.86)],[(0,.96),(1.535,.7),(2.75,.71)],[(0,1.),(.753,.41),(2.036,.85),(3.538,.41)],[(0,.98),(1.535,.688),(2.53,.686)]][(bar+ix)%4]
        if ix==2:
            kseq=[(0,1.),(1.663,.596),(2,.789),(3.66,.43)] if bar%2==0 else [(0,.945),(2.326,.707)]
        if stamp<drop:kseq=[(0,.7)]
        if alt==7:kseq=kseq[:2]
        for pos,vel in kseq:
            t=stamp+beat*pos
            strike(t,kick,.258*vel*amp)
            i=round(t*sr)
            a=tim(.294)
            if 0<=i<n-len(a):
                envelope[i:i+len(a)]=1.-.185*amp*np.exp(-a/.085)*(1.-np.exp(-a/.0023))
        for j in (1,3):
            when=stamp+j*beat
            if alt==7 and j==3:
                strike(when+.025,rim,.057*amp,.225)
                continue
            strike(when+.027,snap,[.159,.125,.119][ix]*amp*(.91 if j==1 else 1),-.047)
            if j==3 and alt in [1,5]:
                strike(when-beat*(.316 if ix==2 else .213),snap,.031*amp,.143)
            if j==1 and alt in [2,6]:
                strike(when+beat*(.644 if ix==2 else .543),rim,.027*amp,.192)
        for j in range(4):
            v=.76 if j%2 else .49
            for off,gain in [(0.,v),(.556 if ix!=2 else .656,1.)]:
                strike(stamp+(j+off)*beat,hat,.052*gain*amp,.217 if j%2 else -.109,.006)
            if (alt+j)%3==0:
                strike(stamp+(j+(.306 if ix==2 else .206))*beat,shaker,.023*amp,-.32,.009)
        if alt==3:
            strike(stamp+beat*3.76,rim,.035*amp,.213)
    y*=envelope[:,None]
    del envelope
    y+=kitbus
    del kitbus
    # Low-rate record transport drift applied to the entire mix, so transients remain aligned.
    final=np.empty((int(n/speed)-2,2),dtype='f')
    for start in range(0,len(final),sr*4):
        end=min(len(final),start+sr*4)
        t=np.arange(start,end)/sr
        s=np.clip(t*sr*speed+9.3*np.sin(2*np.pi*.424*t)+2.41*np.sin(2*np.pi*1.34*t+.61)+1.01*np.sin(2*np.pi*3.5*t),0,n-2)
        a=s.astype('int32')
        frac=(s-a).astype('f')
        final[start:end]=y[a]+(y[a+1]-y[a])*frac[:,None]
    del y
    final=np.tanh(final*1.29)
    final*=min(.106/np.sqrt(np.mean(final**2)),.794/np.max(np.abs(final)))
    final[-int(sr*1.08):]*=np.linspace(1.,0.,int(sr*1.08),dtype='f')[:,None]
    final[:310]*=np.linspace(0.,1.,310,dtype='f')[:,None]
    wav=root/(name+'_mix.wav')
    sf.write(wav,final,sr,subtype='PCM_16')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-y','-i',wav,'-ar','44100','-c:a','libvorbis','-q:a','5.5',out/(name+'.ogg')],check=True)
    print(name,round(len(final)/sr,2),'s',round(speed*60/beat,2),'bpm, dB',np.round(20*np.log10([np.max(abs(final)),np.sqrt(np.mean(final**2))]),1),flush=True)
for args in [('sunpatch',0,.75,.066,.945,6.,[96.,120.],166.),('benchlight',1,.8,.047,.973,12.8,[102.4,128.],163.),('porchlight',2,90/95,.084,.995,7.57,[89.,106.],135.5)]:
    if len(sys.argv)<3 or args[0] in sys.argv[2:]:mix(*args)
