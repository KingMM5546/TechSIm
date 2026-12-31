"""Prepare the approved workshop meshes for play.
python production/prepare_props.py <originals folder> [name...]
"""
import sys
from pathlib import Path
from meshio_ts import Raw
from fabrication import *

def numberpad(f,plug):
    # The source handset's embossed keys are fused. Fit an actual 3x4 physical keypad.
    p=plug.sub((.0115,.0843,.057),rx(.598))
    bezel=f.material('Key surround','d8b16d',.77,.31)
    black=f.material('Hard bakelite','302f29',.02,.37)
    cream=f.material('Ivory faces','ece3cb',.03,.34)
    p.rounded(bezel,(0,0,0),(.071,.009,.092),.004)
    p.rounded(black,(0,.0044,0),(.068,.003,.089),.0035)
    im=Image.new('RGB',(768,1024),'#efe4cb')
    d=ImageDraw.Draw(im)
    for i,x in enumerate('123456789*0#'):
        a,b=i%3,i//3
        d.text((128+a*256,118+b*256),x,font=font(148,'arialbd'),fill='#332e25',anchor='mm')
    ink=f.material('Dial numbers','ffffff',rough=.38,albedo=im)
    for i in range(12):
        a,b=i%3,i//3
        x,z=(a-1)*.020,(b-1.5)*.020
        p.rounded(cream,(x,.0078,z),(.0168,.006,.0166),.0023,steps=3)
        p.rounded(cream,(x,.0109,z),(.0154,.001,.0152),.0025,steps=3)
        p.plate(ink,(x,.01144,z),.013,.013,uv=[((a+u)/3,(b+v)/4) for u,v in [(0,0),(0,1),(1,1),(1,0)]])

def prepare(root,key,h,px,metal,rough):
    o=Raw(root/(key+'.glb')).orient(-90,h)
    f=File()
    def tex(i,n):
        return o.img(i).convert('RGB').resize((n,n),Image.Resampling.LANCZOS)
    orm=tex(1,768)
    # Leave a minimum of microsurface roughness on painted metal and enamel.
    a=np.array(orm)
    a[:,:,1]=np.clip(np.maximum(a[:,:,1],rough*255),0,255)
    m=f.material(key.title(),'ffffff',metal=metal,rough=1.,albedo=tex(0,px),normal=tex(2,1024),
        orm=Image.fromarray(a),normal_scale=.63,double=key=='plant')
    p=Part(f,key.title())
    if key=='phone':
        o.v[(o.v[:,2]>.024)&(o.v[:,2]<.097)&(abs(o.v[:,0]-.011)<.031)&(o.v[:,1]>.061)&(o.v[:,1]<.118),1]-=.0015
        numberpad(f,p)
    p.batch(m,o.v,o.normal@o.rot.T,o.faces,uv=o.uv)
    p.flush()
    print(key,np.round(np.ptp(o.v,axis=0),3))
    f.save(OUTPUT/'props'/(key+'.glb'))

if __name__=='__main__':
    for spec in [('scope',.34,2048,.9,.31),('phone',.154,1536,.65,.29),('plant',1.23,1536,.22,.54),('pup',.25,2048,.15,.67)]:
        if len(sys.argv)==2 or spec[0] in sys.argv[2:]:
            prepare(Path(sys.argv[1]),*spec)
