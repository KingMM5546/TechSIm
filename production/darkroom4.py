"""Simulated exposures for the school observatory.

No photography or catalog data. These fictional skies use turbulent gas,
synthetic dust lanes and diffraction from the same four-vane camera.
Guide stars are supplied by the live plate-registration instrument.
"""
from pathlib import Path
import math
import sys
import cv2
import numpy as np

OUT=Path(__file__).resolve().parents[1]/"assets"/"observatory"
cv2.setNumThreads(1)
PALETTES=[
    ([6,12,23],[43,124,152],[189,110,71],[208,217,210]),
    ([9,10,24],[78,76,145],[197,108,72],[244,218,169]),
    ([6,15,24],[24,116,111],[169,84,94],[172,223,208]),
    ([9,11,27],[56,89,164],[154,67,112],[199,208,245]),
    ([6,10,21],[60,126,152],[186,94,57],[227,168,115]),
    ([6,14,24],[55,116,151],[157,96,144],[194,221,233]),
]

def mist(rng,freq,decay=.61,layers=8):
    img=np.zeros((h,w),np.float32)
    for k in range(layers):
        f=int(freq*2**k)
        if f>h*1.22:break
        tile=rng.standard_normal((f+1,round(16*f/9)+1),dtype=np.float32)
        img+=cv2.resize(tile,(w,h),interpolation=cv2.INTER_CUBIC)*decay**k
    return (img-img.mean())/img.std()

def glow(v,scale=1.):
    return np.exp(-np.minimum(18,(v/scale)**2))

def galaxies(i,rng):
    # Positions in half-height units relative to the optical axis.
    yy,xx=np.ogrid[-1:1:1j*h,-w/h:w/h:1j*w]
    xx,yy=xx.astype('f'),yy.astype('f')
    e=mist(rng,3,.64)
    f=mist(rng,5,.68)
    dust=mist(rng,7,.74)
    wisps=mist(rng,22,.74,6)
    x=xx+.112*e+.03*dust
    y=yy+.09*f+.024*wisps
    holes=1/(1+np.exp(-(2.*f+1.35*dust+.4*wisps)))
    edge=glow(f+.66*dust+.2*wisps-.75,.32)
    cloud=np.maximum(.06,1.+.42*e+.29*wisps+.14*dust)**1.5
    knots=np.maximum(.06,1.+.47*dust+.25*wisps+.12*f)
    if i==0: # A finely divided arm crosses the field.
        arm=y+.39*x+.18*np.sin(x*3)
        blue=glow(arm-.12,.44)*(.5+.8*cloud)+.42*glow(arm+.58,.35)
        red=glow(arm+.37,.27)*knots
        white=glow(arm+.19,.13)*edge*knots
        dark=glow(arm+.10,.23)*holes
    elif i==1: # Open shell of a supernova, warmer against the wind.
        r=np.hypot((x+.17)*.62,y*.94)
        blue=glow(r,.86)*(.55+.53*knots)
        red=glow(r-.75,.21)*(.49+.48*cloud)
        white=glow(r-.70,.08)*(.4+knots*edge)
        dark=glow(r-.97,.32)*(1-holes)
    elif i==2: # Bookshelf pillars.
        lane=x*1.7-y*.81+.44*np.sin(y*2.1)
        silhouette=.5+.5*np.tanh((y+.14+.55*np.cos(3.5*lane)+.14*np.sin(7.*lane))*3.)
        blue=glow(y+.37*x+.11,.61)*(.65+.49*cloud)*(1.1-.82*silhouette)
        red=glow(y+.36*x+.33,.48)*(.35+.39*knots)
        white=glow(silhouette-.52,.28)*(.2+.92*knots*edge)
        dark=silhouette*(.50+.5*holes)
    elif i==3: # A gently tilted disk galaxy seen from outside.
        xp,yp=xx-.2,yy+.03
        mx=xp*.955+yp*.296+.018*dust
        my=(-xp*.296+yp*.955+.018*wisps)*1.93
        theta=np.arctan2(my,mx)
        r=np.hypot(mx,my)
        arms=.5+.5*np.sin(2*theta-7.25*np.log(r+.10)+.49*e+.17*wisps)
        blue=glow(r,1.04)*(.27+1.05*arms)*(.68+.32*cloud)
        red=glow(r,.58)*(.34+.58*arms)*knots
        white=glow(r,.181)*1.59+glow(r-.54,.26)*arms*.57*edge
        dark=(1-arms)*glow(r-.35,.4)*np.minimum(holes+.26,1)
    elif i==4: # Lit edge of a molecular cloud.
        bar=y-.24*x+.32*np.cos(2.65*x)
        ramp=.5+.5*np.tanh(bar*6.1)
        blue=glow(bar+.51,.58)*(.52+.48*knots)
        red=glow(bar-.12,.29)*(.72+.59*cloud)
        white=glow(bar-.02,.08)*(.31+.68*edge)*knots
        dark=ramp*(.32+.68*holes)
    else: # A pair of jets.
        v=y+.34*x
        core=np.hypot(xx+.39,yy-.12)
        a=glow(v,.08+.26*np.abs(x+.39))*glow(x+.4,1.07)
        blue=a*1.39*cloud+glow(core,1.2)*knots*.43
        red=glow(v-(x+.39)*.43,.20)*glow(x+.4,1.1)*.75*knots
        white=glow(core,.103)*1.86+a*.35*edge
        dark=glow(v+.032,.18)*glow(x+.39,.60)*(1-holes)
    trans=(.98-.74*dark)*np.clip(1.-holes*.46,.42,1.)*(.84+.20*knots)
    veil=glow(np.hypot(xx*.6,yy),1.86)
    base,cool,warm,highlight=PALETTES[i]
    rgb=np.empty((h,w,3),np.float32)
    for ch in range(3):
        emission=blue*cool[ch]*.60+red*warm[ch]*.55+white*highlight[ch]*.72
        rgb[:,:,ch]=base[ch]+(4+emission*trans)*(veil*.94+.08)
    return rgb

def stars(image,rng):
    count=round(w*h/60.)
    x=rng.integers(0,w,count)
    y=rng.integers(0,h,count)
    mag=rng.pareto(1.82,count)*24+5
    points=np.zeros_like(image)
    colors=np.array([[.68,.84,1],[.85,.93,1],[1,.89,.73],[1,.76,.52],[1,1,.95]],np.float32)
    t=colors[rng.integers(len(colors),size=count)]
    points[y,x,:]=t*np.minimum(760,mag)[:,None]
    image+=cv2.GaussianBlur(points,(0,0),max(.28,w/3660))*1.5
    image+=cv2.GaussianBlur(points,(0,0),max(.60,w/850))*.42
    # Controlled Airy disc, diffraction and light diffusion on the brightest sources.
    for m in np.argsort(mag)[-140:]:
        level=min(4,(mag[m]/1300.)**.57)
        span=max(4,int(w*.011*level))
        a,b=x[m],y[m]
        x0,x1=max(0,a-span),min(w,a+span+1)
        y0,y1=max(0,b-span),min(h,b+span+1)
        yp,xp=np.ogrid[y0-b:y1-b,x0-a:x1-a]
        radius=np.hypot(yp,xp)*2304./w
        length=4.9*level
        halo=(glow(radius,length)*42+glow(radius,1.24*level)*590)*level
        if level>.9:
            vane=glow(np.minimum(abs(yp),abs(xp))*2304./w,.55*level)
            halo+=vane*glow(radius,2.7*length)*42*level
        image[y0:y1,x0:x1]+=halo[...,None]*t[m]
    image+=rng.normal(0,1.04,(h,w,1)).astype('f')
    return np.clip(255*(1.-np.exp(-image/219.)),0,255).astype('uint8')

def make(i):
    rng=np.random.default_rng(17044806+i*17)
    sky=stars(galaxies(i,rng),rng)
    destination=OUT/("field%d.webp"%i)
    assert cv2.imwrite(str(destination),sky[:,:,::-1],[cv2.IMWRITE_WEBP_QUALITY,96])
    print(destination.name,destination.stat().st_size,sky.mean(axis=(0,1)),flush=True)

if __name__=='__main__':
    h=1296
    OUT.mkdir(parents=True,exist_ok=True)
    if '--proof' in sys.argv:
        OUT=Path('build/four/darkroom')
        OUT.mkdir(parents=True,exist_ok=True)
        h=540
    w=16*h//9
    for idx in range(len(PALETTES)):
        make(idx)
