"""Workshop model kit. Run build.py from repository root, local scan directory first.
Coordinates in cm, +Y up, +Z toward the workbench user. No network dependencies.
"""
from pathlib import Path
import sys
import random
from math import pi, cos, sin, atan2, radians, sqrt
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from fabrication import (File, Part, OUTPUT, unit, align_y, plane_uv, circle, round_rect,
                         font, rgb, rx, ry, rz, linear)

SCANS = Path(sys.argv[1]) if len(sys.argv)>1 else Path('../TechSim-Handoff/production')
sys.path.insert(0, str(SCANS/'ao'))
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh

OUT = OUTPUT/'table'
Y = np.array([0.,1,0])
Z = np.array([0.,0,1])
X = np.array([1.,0,0])
AXLE = rz(-pi/2)
FRONT = rx(pi/2)


def import_options(file,kind,type_,params):
    """Retain assigned editor UIDs on rebuild. Specify mips on first import."""
    opts=file.with_suffix(file.suffix+'.import')
    if not opts.is_file():
        opts.write_text(f'[remap]\nimporter="{kind}"\ntype="{type_}"\n[params]\n{params}\n')


def seeded(name):
    """Avoid reliance on Python's randomised string hash."""
    return sum(ord(c)*(i+1) for i,c in enumerate(name))


def scan(name,channel):
    return Image.open(next((SCANS/name).glob('*_'+channel+'.jpg')))


def png(a):
    return Image.fromarray(np.clip(a,0,255).astype('uint8'))


def noise(shape, freq, seed):
    """Coarse to fine, normalised to approximately unit standard deviation."""
    w,h=shape
    fw,fh = freq if isinstance(freq,tuple) else (freq,freq)
    n=np.random.default_rng(seed).normal(0,1,(max(2,int(fh)),max(2,int(fw)))).astype('f4')
    return np.asarray(Image.fromarray(n).resize((w,h),Image.Resampling.BICUBIC))


def relief(a,factor=1):
    y,x=np.gradient(a.astype('f4'))
    norm=1/np.sqrt(1+(x*factor)**2+(y*factor)**2)
    return png(np.stack([127.5-x*norm*(127.5*factor),127.5+y*norm*(127.5*factor),
                         127.5+127.5*norm],axis=-1))


def orm(rough,metal=255,ao=255):
    base=rough if isinstance(rough,Image.Image) else png(rough)
    def channel(v):
        if isinstance(v, Image.Image):return v.convert('L')
        return Image.new('L',base.size,v) if np.isscalar(v) else png(v)
    return Image.merge('RGB',(channel(ao),base.convert('L'),channel(metal)))


def streaks(im,n,seed,shades,pixels=(2,36)):
    w,h=im.size
    rand=random.Random(seed)
    pen=ImageDraw.Draw(im)
    for _ in range(n):
        x,y=rand.randrange(w),rand.randrange(h)
        a,d=rand.uniform(0,2*pi),rand.triangular(*pixels,pixels[0])
        pen.line((x,y,x+d*cos(a),y+d*sin(a)),rand.choice(shades))
    return im


def finish(style,name,col):
    """Small tileable detail materials. All diffuse values are sRGB."""
    side=256
    size=(side,side)
    seed=seeded(name)
    grit=noise(size,side,seed)
    mottle=noise(size,18,seed+1)
    sub=noise(size,7,seed+2)
    tint=np.asarray(rgb(col),dtype='f4')
    scratch=np.zeros_like(grit)
    pixels=grit*3+mottle*2+sub
    depth=grit*.05
    rough=211-grit*9
    if style=='foil':
        scratches=np.asarray(streaks(Image.new('L',size),135,seed+4,[12,35,15,15,23,40]))
        brush=noise(size,(4,side),seed+5)
        pixels=grit*4+mottle*3+brush*5+sub*5-scratches
        depth=grit*.032+brush*.05-scratches*.006
        rough=153+grit*13+brush*24+scratches*1.4+mottle*22+sub*10
    elif style=='rubber':
        pixels=grit*3.2+mottle*2+sub*1.5
        rough=183+grit*11+mottle*11+sub*8
        depth=grit*.16
    elif style in ('foam','sponge'):
        pockets=noise(size,130 if style=='foam' else 72,seed+3)
        pores=np.maximum(0,pockets-1.1)
        pixels=grit*7+mottle*3+sub*1.4+pores*(-18 if style=='foam' else -55)
        rough=222+grit*6+mottle*5
        depth=grit*.42-pores*1.6
    elif style in ('patina','paint'):
        scratches=np.asarray(streaks(Image.new('L',size),80,seed+3,[6,18,15,15,12,21]))
        scuffs=(noise(size,67,seed+4)+mottle*.44+grit*.42+sub*.37)
        broke=np.maximum(0,scuffs-1.85)
        pixels=grit*4+mottle*2+sub*4-scratches-broke*(25 if style=='patina' else 52)
        rough=164+grit*9+mottle*18+sub*24+scratches*1.32+broke*34
        depth=grit*.075-broke*.34-scratches*.006
    elif style=='fiber':
        wave=noise(size,(11,180),seed+3)
        pixels=grit*7+wave*6+mottle*7+sub*4
        rough=231+grit*7
        depth=grit*.15+wave*.2
    elif style=='knurl':
        v,u=np.mgrid[:side,:side]
        ridges=8
        a=np.mod((u+v)*(ridges/side),1)
        b=np.mod((u-v)*(ridges/side),1)
        k=np.minimum(.41,.5-np.maximum(abs(a-.5),abs(b-.5))).astype('f4')
        pixels=grit*4+mottle*1+(k-.12)*112
        rough=232+grit*10-k*200
        depth=grit*.14+k*30
    else:
        raise ValueError(style)
    return dict(albedo=png(tint+pixels[:,:,None]),normal=relief(depth),
                orm=orm(rough),normal_scale=.92,quality=92)


# Palette entries are base colour, metalness, roughness, surface treatment and tile scale in cm.
LIVERY = {
    'brass':('dda250',.85,.55,'patina',2.85),
    'brass_dark':('926332',.78,.66),
    'brass_edge':('ffd381',.84,.29),
    'steel':('e4dfd6',.87,.54,'foil',3.7),
    'pan':('c6bdaf',.68,.79,'foil',8.71),
    'nickel':('ddd7cd',.88,.28),
    'bright':('fcf8ed',.92,.23),
    'steel_dark':('736961',.81,.38),
    'black_metal':('3b3938',.58,.62,'patina',3.2),
    'cut':('1d1a18',.23,.69),
    'black':('29282a',.01,.59),
    'grip':('313032',.09,.65,'rubber',3.1),
    'ebony':('242126',.12,.48),
    'coil':('1d1b1c',.04,.4),
    'red':('cd3c2c',.02,.37),
    'saffron':('ffae13',.28,.55,'paint',5.6),
    'gold_edge':('ffc635',.19,.31),
    'honey':('d08312',.31,.47),
    'oxide':('774021',.39,.65),
    'abs':('efdfc2',.02,.52),
    'bay':('d8bc90',.02,.66,'rubber',3.1),
    'poplar':('b67947',.02,.76,'fiber',5.1),
    'case':('234c40',.28,.6,'paint',5.7),
    'rim':('396050',.32,.38),
    'juniper':('176755',.47,.4),
    'nylon':('248568',.02,.63,'rubber',2.42),
    'rustic':('b48a4a',.39,.54),
    'mint':('8fceb0',.12,.41),
    'chalk':('f8f4e5',.0,.69),
    'foam':('393536',.01,.88,'foam',6.4),
    'felt':('292627',.0,.93,'foam',4.8),
    'letter':('ebcc8e',.04,.64),
    'darkline':('151416',.09,.65),
    'ph00':('1e5447',.51,.53,'knurl',1.82),
    'twill':('413c3b',.37,.55,'knurl',1.39),
    'paper':('e3cc94',.0,.81),
    'ashell':('c4a97d',.0,.57),
    'sponge':('ffc34a',.02,.91,'sponge',4.25),
}


def occlude(p,distance=1.7,nsamples=20):
    """Cosine-weighted ray occlusion on mesh vertices. Restrict temporary RAM on 8GB machines."""
    scene=EmbreeScene()
    objects=[]
    for mat,(v,n,t,uv,c,count) in p.groups.items():
        verts=np.concatenate(v).astype('f4')
        inds=np.concatenate(t).astype('i4')
        if len(verts)>2: objects.append(TriangleMesh(scene,verts,inds))
    for mat,(v,n,t,uv,c,count) in p.groups.items():
        verts=np.concatenate(v).astype('f4')
        norms=np.concatenate(n).astype('f4')
        colors=np.concatenate(c).astype('f4')
        for start in range(0,count,8192):
            sl=slice(start,start+8192)
            nrm=norms[sl]
            pos=verts[sl]+nrm*.008
            side=np.zeros_like(nrm)
            side[:,0]=(np.abs(nrm[:,0])<.85);side[:,2]=1-side[:,0]
            u=np.cross(nrm,side);u/=np.maximum(np.linalg.norm(u,axis=1)[:,None],1e-9)
            w=np.cross(u,nrm)
            total=np.zeros(len(nrm),dtype='f4')
            for j in range(nsamples):
                a=j*2.39996323
                z=sqrt((j+.5)/nsamples)
                rad=sqrt(1-z*z)
                direction=nrm*z+(u*cos(a)+w*sin(a))*rad
                d=scene.run(pos,direction,query='DISTANCE')
                total += (1.-np.minimum(d/distance,1.))**2
            colors[sl]*=(1.-total[:,None]*(.77/nsamples))
        c[:]=[colors]


class Craft(File):
    """Batched named meshes. Material aliases are lazily added when used."""
    def __init__(self):
        super().__init__()
        self.index={}
        self.uv_scale={}

    def texture(self,image,key,quality=94):
        # glTF image URIs let all props reuse one resource per finish. Godot
        # imports full mip chains with its standard 3D texture settings.
        if key in self.textures:
            return self.textures[key]
        out=OUT/'surface'
        out.mkdir(exist_ok=True,parents=True)
        prefix=key.lower().replace(' ','_')
        dst=out/(prefix+('.png' if quality==100 else '.jpg'))
        if quality==100:
            image.save(dst,compress_level=5)
        else:
            image.convert('RGB').save(dst,quality=quality,subsampling=0)
        import_options(dst,'texture','CompressedTexture2D','mipmaps/generate=true')
        image_index=self.put('images',{'uri':'surface/'+dst.name,'name':key})
        index=self.put('textures',{'source':image_index})
        self.textures[key]=index
        return index

    def __call__(self,k):
        if k not in self.index:
            c,metal,rough,*fx=LIVERY[k]
            if fx:
                maps=finish(fx[0],k,c)
                if k=='pan':
                    maps['normal_scale']=.34
                    maps['orm']=Image.blend(maps['orm'],Image.new('RGB',(256,256),(255,173,255)),.68)
                ix=self.material(k,'ffffff',metal,rough,**maps)
                self.uv_scale[ix]=fx[1]
            else:
                ix=self.material(k,c,metal,rough)
            self.index[k]=ix
        return self.index[k]

    def mesh(self,k):
        return Part(self,k)

    def finish(self,p,distance=1.7,samples=18):
        for m,(v,n,t,uv,c,count) in p.groups.items():
            if m in self.uv_scale:
                for i,(vs,ns,coords) in enumerate(zip(v,n,uv)):
                    # Planar unwrap of the caps on a turned part. The cylindrical
                    # skin UVs collapse towards the axis on a flat end face.
                    if len(vs)>=12 and np.max(abs(ns[:,1]))>.79:
                        cap=abs(ns[:,1])>.76
                        if np.count_nonzero(cap)>len(vs)*.30:
                            coords=coords.copy()
                            coords[cap]=vs[cap][:,[0,2]]
                            uv[i]=coords
                uv[:]=[np.concatenate(uv)/self.uv_scale[m]]
        if samples: occlude(p,distance,samples)
        p.flush()

    def write(self,name):
        tris=sum(self.j['accessors'][pri['indices']]['count']//3
                 for mesh in self.j['meshes'] for pri in mesh['primitives'])
        print(f'{tris:6d} tri  ',end='',flush=True)
        import_options(OUT/(name+'.glb'),'scene','PackedScene','meshes/generate_lods=false')
        self.save(OUT/(name+'.glb'))


def bend(path,segments=6):
    """Catmull-Rom spline through authored contacts."""
    pts=np.array([path[0],*path,path[-1]],float)
    out=[]
    for i in range(len(path)-1):
        a,b,c,d=pts[i:i+4]
        for t in np.arange(segments)/segments:
            out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
    return np.array(out+[path[-1]])


def ring(p,m,at,r,tube,R=None,count=32,k=8):
    prof=[(r+tube*cos(a),tube*sin(a)) for a in np.linspace(0,2*pi,k+1)]
    p.lathe(m,at,prof,count,R,smooth=True)


def coil(p,m,a,b,radius,width,turns,res=15,sides=6):
    a,b=np.asarray(a),np.asarray(b)
    basis=align_y(b-a)
    path=[]
    for t in np.linspace(0,1,max(8,round(turns*res))):
        a0=2*pi*t*turns
        r=radius if np.isscalar(radius) else np.interp(t,np.linspace(0,1,len(radius)),radius)
        path.append(a+(b-a)*t+r*(basis[:,0]*cos(a0)+basis[:,2]*sin(a0)))
    p.cable(m,path,width,sides)


def screw(p,at,r=.17,R=None,light=True,angle=.21):
    """Low dome slotted rivet or screw. +Y is the driver axis."""
    g=p.sub(at,R)
    m=p.file
    g.lathe(m('nickel' if light else 'brass'),(0,0,0),
            [(r,0),(r,r*.21),(.84*r,r*.37),(r*.61,r*.42),(0,r*.44)],12,smooth=True)
    g.box(m('cut'),(0,.44*r,0),(r*1.62,r*.07,r*.22),.01,ry(angle))


def rim(p,m,w,d,r,section,steps=7):
    """Sweep a cross-section around a rounded rectangle.
    Each profile sample is (inset,height[,AO]). Positive direction traces the
    outside wall upward, across the rolled lip, down the inside wall.
    """
    outlines=[]
    for inset,y,*shade in section:
        pts=np.asarray(round_rect(w-2*inset,d-2*inset,max(.012,r-inset),steps))
        outlines.append(np.column_stack((pts[:,0],np.full(len(pts),y),pts[:,1])))
    loops=np.array(outlines)
    rings,n=loops.shape[:2]
    tangent=unit(np.roll(loops,-1,axis=1)-np.roll(loops,1,axis=1))
    outward=unit(np.cross(Y,tangent))
    prof=unit(np.gradient(np.asarray([z[:2] for z in section]),axis=0))
    normals=outward*prof[:,1,None,None]+Y*prof[:,0,None,None]
    verts=loops.reshape(-1,3)
    colors=np.repeat([z[2] if len(z)>2 else 1. for z in section],n)
    a=np.arange((rings-1)*n)
    b=np.where(a%n==n-1,a-n+1,a+1)
    indices=np.column_stack([a,b,a+n,b,b+n,a+n])
    u=np.cumsum(np.linalg.norm(np.diff(loops[0],axis=0,prepend=loops[0][:1]),axis=1))
    v=np.cumsum(np.linalg.norm(np.diff(np.array([z[:2] for z in section]),axis=0,prepend=[[0,0]]),axis=1))
    uv=np.column_stack((np.tile(u,rings),np.repeat(v,n)))
    p.batch(m,verts,normals.reshape(-1,3),indices,uv,colors)


def cabochon(p,m,at,size,r,b=.055,R=None,steps=5,cap=None):
    """Filleted solid with rounded corners and rolled edge."""
    g=p.sub(at,R);w,h,d=size
    b=min(b,h*.48,r*.88)
    rim(g,m,w,d,r,[(b,-h*.5,.67),(.28*b,-h*.5+.23*b,.8),
                    (0,-h*.5+b),(0,h*.5-b),(.28*b,h*.5-.23*b),(b,h*.5)],steps)
    path=round_rect(w-2*b,d-2*b,r-b,steps)
    verts=np.array([[x,h*.5,z] for x,z in path])
    indices=np.array([[0,i,i+1] for i in range(1,len(path)-1)])
    g.batch(m if cap is None else cap,verts,Y,indices,None if cap is None else plane_uv(verts,w-2*b,d-2*b))
    g.batch(m,verts-[0,h,0],-Y,indices,c=.69)


