"""Moulded ABS, brushed alloy and laminate for the small devices.

Run from the Godot project with the same numpy/Pillow/SciPy stack as
fabrication.py. The repeat is in centimetres in bench/stock.gdshader.
RG is the directional slope about 0.5. B is the face value. A is the
change in microsurface roughness. All four channels are linear data.
No third-party images, sampled devices or fonts are used here.
"""
from pathlib import Path
import argparse
import hashlib
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SIZE=768
ROOT=Path("assets/maps")
def standard(field):
    return (field-field.mean())/max(float(field.std()),1e-7)

def stock(name):
    rng=np.random.default_rng({"resin":6236,"alloy":11475,"mask":1441}[name])
    def grain(x=0,y=None):
        n=rng.standard_normal((SIZE,SIZE),dtype=np.float32)
        return standard(gaussian_filter(n,(x if y is None else y,x),mode="wrap")) if x else n
    pores=grain()
    if name=="alloy":
        # Individual brush lines with soft direction changes and a pass of
        # overlapping satin finishing. The breaks prevent a vinyl stripe.
        small=grain(9.,.52)
        brush=.72*grain(52.,1.27)+.37*grain(112.,3.2)
        face=.48*brush+.30*small+.12*pores+.22*grain(25.,12.)
        rough=.46*small+.29*grain(17.,1.42)+.46*brush+.23*grain(31.)
        relief=.74*small+.52*brush+.20*pores
    elif name=="resin":
        # A textured die creates islands rather than uniformly grained paint.
        high=grain(1.66)
        die=np.tanh(1.71*high)
        stipple=grain(.67)
        face=.16*pores+.32*stipple+.38*die+.18*grain(6.)+.13*grain(40.)
        rough=-.46*die+.34*stipple+.28*grain(5.)+.28*grain(17.)
        relief=.14*pores+.4*stipple+.61*die
    else:
        yy,xx=np.mgrid[:SIZE,:SIZE]
        wave=2*np.pi/8.
        warp,fill=np.sin(wave*xx+.29*grain(15.)),np.sin(wave*yy+.29*grain(18.))
        glass=warp*fill+.33*warp+.2*fill
        grainy=grain(.82)
        face=.29*glass+.29*grainy+.14*pores+.2*grain(4.0)+.18*grain(29.)
        rough=.34*glass-.47*grainy+.23*grain(6.)+.29*grain(32.)
        relief=.66*glass+.33*grainy+.12*pores
    # Non-repeating lengths, wrapped in both directions. Small polished
    # marks from use are a roughness change, never a crack or a fault.
    polish=np.zeros_like(face)
    for i in range(215 if name=="alloy" else 156 if name=="resin" else 24):
        start=rng.random(2)*SIZE
        tilt=rng.normal(0,.25) if name=="alloy" else rng.uniform(0,np.pi)
        length=rng.integers(8,110 if i%8 else 206)
        t=np.linspace(0.,1.,length*2)
        curve=rng.normal(0,2)*np.sin(np.pi*t)
        x=start[0]+np.cos(tilt)*length*t+np.sin(tilt)*curve
        y=start[1]+np.sin(tilt)*length*t-np.cos(tilt)*curve
        polish[np.round(y).astype(int)%SIZE,np.round(x).astype(int)%SIZE]=np.sin(np.pi*t)*rng.uniform(.45,1.6)
    polish=gaussian_filter(polish,.57,mode="wrap")
    dx=.5*(np.roll(relief,1,axis=1)-np.roll(relief,-1,axis=1))
    dz=.5*(np.roll(relief,1,axis=0)-np.roll(relief,-1,axis=0))
    scale=max(float(dx.std()),float(dz.std()))
    channels=np.dstack([dx*.163/scale,dz*.163/scale,.126*standard(face)+.268*polish,
                        .134*standard(rough)-.37*polish])
    return np.rint(np.clip(.5+channels,.012,.99)*255).astype(np.uint8)

def run():
    ap=argparse.ArgumentParser()
    ap.add_argument("--check",action="store_true")
    a=ap.parse_args()
    for name in ("resin","alloy","mask"):
        pixels=stock(name)
        assert pixels.shape==(SIZE,SIZE,4) and np.min(pixels)>0
        assert np.min(pixels.std(axis=(0,1)))>3.0
        path=ROOT/f"workshop_{name}.png"
        if not a.check:Image.fromarray(pixels).save(path,compress_level=6)
        with Image.open(path) as content:assert np.array_equal(np.asarray(content),pixels)
        print(path,hashlib.sha256(path.read_bytes()).hexdigest(),pixels.mean(axis=(0,1)).round(2))
if __name__=="__main__":run()
