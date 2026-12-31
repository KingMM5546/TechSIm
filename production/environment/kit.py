"""Meter-scale garage geometry, materials and static diffuse contact bake.

Local +Z is the player-facing side of furniture.  The glTF uses +Y up.
The initial origin is the center of the existing garage's walkable floor.
"""
from pathlib import Path
import os,sys,time,io,re
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import fabrication as fab
from fabrication import unit,rgb,linear,rx,ry,rz,align_y,font,circle,round_rect
from math import pi,sin,cos,sqrt,atan2,exp,radians
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import random

ART=Path(os.environ.get('TECHSIM_SCANS',Path.home()/'source/TechSim-Handoff/production'))
OUT=Path('assets/environment')
FRONT=rx(pi/2)
BLACK='202324'
INK='18272a'
PEWTER='73746e'
OIL='363837'
RED='ac4530'
ORANGE='d47033'
YELLOW='ffb326'
MOSS='435a48'
GREEN='24473e'
TEAL='346053'
DEEP='183831'
FADED='72836b'
BRASS='d4a358'
ANTIQUE='9a6132'
STEEL='b9bdb4'
COPPER='b87342'
IVORY='f2e5cc'
PAPER='f4e8cf'
COFFEE='613720'
WALNUT='81482d'
OAK='b67744'

# Materials with the same surface share one draw call per zone via vertex tints.
def paint(c):return ('enamel',c)
def metal(c=STEEL):return ('metal',c)
def brass(c=BRASS):return ('brass',c)
def oak(c='ffffff'):return ('oak',c)
def grain(c='ffffff'):return ('grain',c)
def cloth(c):return ('cloth',c)
def plaster(c):return ('plaster',c)
def paper(c):return ('matte',c)
def glass(c):return ('glass',c)
def bulb(c='ffeab8'):return ('bulb',c)
def stone(c):return ('stone',c)
def plastic(c):return ('plastic',c)
def cable(c='22252a'):return ('rubber',c)

# Prefixes map to a white PBR surface, each local tint is linear RGB.
RECIPES={
    'matte':(.0,.78), 'plastic':(.02,.41), 'enamel':(.115,.37,'Metal032',.43,.33),
    'metal':(.73,.36,'Metal032',.4,.28), 'brass':(.71,.295,'Metal032',.42,.28),
    'rubber':(.0,.78,'Rubber004',.39,.28),
    'glass':(.34,.115), 'bulb':(0,.32), 'oak':(.0,.47,'Wood066',1.32,.34),
    'grain':(.0,.55,'Wood049',1.44,.26), 'cloth':(.0,.96,'Fabric036',.5,.64),
    'plaster':(.0,.86,'Plaster001',1.9,.44), 'stone':(.0,.46,'Concrete034',2.8,.64),
    'brick':(.01,.83,'Bricks059',2.45,.75), 'floor':(.0,.54,'Concrete030',2.65,.46),
    'boards':(.0,.66,'WoodFloor040',2.75,.45),
    'lawn':(.0,.86,'Grass001',2.6,.38), 'soil':(.0,.9,'Ground037',2.45,.42),
    'road':(.0,.78,'Road007',6.8,.48), 'foliage':(0,.83),
    'leather':(0,.66,'Leather001',.42,.56), 'bark':(0,.91,'Wood049',.775,.92)
}
def scan(kind,channel='Color'):
    paths=sorted((ART/kind).glob('*_'+channel+'.jpg'))
    if not paths:raise FileNotFoundError('Missing '+kind+' '+channel)
    return Image.open(paths[0]).convert('RGB')

def texture(kind,channel='Color'):
    p=scan(kind,channel)
    if kind in ('Grass001','Ground037','Road007','Metal032','Rubber004','Leather001','Fabric036','Plaster001'):
        p=p.resize((512,512),Image.Resampling.LANCZOS)
    # Normalize diffuse scan reflectance so tint variants share grain and patina.
    if channel=='Color' and kind in ('Metal032','Rubber004','Leather001','Fabric036','Plaster001','Wood066','Wood049','Concrete030','Concrete034'):
        a=np.asarray(p,dtype=np.float32)
        m=a.mean((0,1))
        v={'Wood066':(181,114,66),'Wood049':(184,131,89),
           'Concrete030':(163,153,138),'Concrete034':(204,194,179)}.get(kind,(244,243,238))
        weight={'Wood066':1.46,'Wood049':1.13,'Concrete030':1.45,'Concrete034':1.3,'Metal032':2.4,'Plaster001':1.6}.get(kind,1.05)
        p=Image.fromarray(np.clip((a-m)*weight+v,0,255).astype('u1'))
    return p

class Shop(fab.File):
    def __init__(self,directory=OUT):
        super().__init__()
        self.directory=directory
        self.surfaces={}
        self.sizes={}
        self.regions=[]
        self.tints={}
        self.unlit=set()
        self.labels={}
    def texture(self,image,key,quality=94):
        # The exported GLB references game textures by relative URI. Godot creates
        # mip chains once at import time and shares each map across surfaces.
        if key in self.textures:return self.textures[key]
        out=io.BytesIO()
        if isinstance(image,(str,Path)) and Path(image).suffix.lower()=='.png':
            # Preserve approved ImageGen sources byte-for-byte.
            out.write(Path(image).read_bytes());ext='.png'
        elif quality==100 or image.mode=='RGBA':
            image.save(out,'PNG',compress_level=5);ext='.png'
        else:
            image.convert('RGB').save(out,'JPEG',quality=quality,subsampling=0);ext='.jpg'
        name=re.sub('[^a-z0-9]+','_',key.lower()).strip('_')+ext
        p=self.directory/'surface'/name
        p.parent.mkdir(exist_ok=True,parents=True)
        if not p.exists() or p.read_bytes()!=out.getvalue():p.write_bytes(out.getvalue())
        opt=p.with_name(name+'.import')
        if not opt.exists():
            opt.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\nmipmaps/generate=true\ncompress/mode=0\n',encoding='utf8')
        tex=self.put('textures',{'source':self.put('images',{'name':key,'uri':'surface/'+name})})
        self.textures[key]=tex
        return tex
    def mat(self,name):
        if name in self.surfaces:return self.surfaces[name]
        metalness,roughness,*opts=RECIPES[name]
        kw={}
        scale=1.
        if opts:
            kind,scale,s=opts
            if kind=='Metal032' and 'enamel' in self.surfaces:
                # Keep alloy variants on the same micro-scratch and brushed maps.
                result=self.material(name,'ffffff',metalness,roughness)
                target=self.j['materials'][result];src=self.j['materials'][self.surfaces['enamel']]
                target['pbrMetallicRoughness']['baseColorTexture']=src['pbrMetallicRoughness']['baseColorTexture']
                target['normalTexture']=src['normalTexture']
                self.surfaces[name]=result;self.sizes[result]=scale
                return result
            kw=dict(albedo=texture(kind),normal=texture(kind,'NormalGL'),normal_scale=s,quality=91)
            if name=='bark':
                kw['albedo']=ART.parent/'ArtReview/assets/E03-oak.png'
                # Height-gradient normal bake. The approved albedo remains intact.
                source=Image.open(kw['albedo']).convert('L').resize((768,768))
                dy,dx=np.gradient(np.asarray(source,dtype='f4')/55.)
                normals=unit(np.stack([-dx,dy,np.ones_like(dx)],-1))
                kw['normal']=Image.fromarray(np.clip((normals+1)*127.5,0,255).astype('u1'))
        if name=='bulb':kw.update(emission='ffe4ac')
        if name=='foliage':kw.update(double=True)
        result=self.material(name,'ffffff',metalness,roughness,**kw)
        self.surfaces[name]=result
        self.sizes[result]=scale
        if name in ('bulb','foliage'):self.unlit.add(result)
        return result
    def label(self,name,image,r=.66,emission=None,double=False,quality=96):
        if name in self.labels:return self.labels[name]
        m=self.material(name,'ffffff',0,r,albedo=image,emission=emission,double=double,quality=quality)
        self.labels[name]=m
        return m
    def group(self,name,at=(0,0,0),rot=None):
        g=Part(self,name,at,rot)
        self.regions.append(g)
        return g
    def bake(self,rays):
        start=time.time()
        # Coalesce small construction primitives before casting any rays.
        tris=0;vertices=0
        for p in self.regions:
            for m,(vs,ns,ts,uvs,cs,n) in list(p.groups.items()):
                v,nrm,t,uv,col=[np.concatenate(x).astype(np.float32 if x is not ts else np.int32) for x in (vs,ns,ts,uvs,cs)]
                assert np.isfinite(v).all() and np.isfinite(nrm).all() and np.isfinite(uv).all()
                assert len(uv)==len(v)==len(col)==len(nrm) and t.max()<len(v)
                # Static dimensions and winding are passed on to the glTF writer.
                p.groups[m]=[[v],[nrm],[t],[uv],[col],len(v)]
                tris+=len(t);vertices+=len(v)
        print(f'{len(self.regions)} zones, {vertices:,} vertices, {tris:,} source triangles',flush=True)
        if rays:
            sys.path.insert(0,str(ART/'ao'))
            from embreex.rtcore_scene import EmbreeScene
            from embreex.mesh_construction import TriangleMesh
            scene=EmbreeScene()
            proxies=[]
            for p in self.regions:
                if p.name.startswith('Sky'):continue
                for m,([v],_,[t],_,_,_) in p.groups.items():
                    if m in self.unlit:continue
                    proxies.append(TriangleMesh(scene,np.ascontiguousarray(v,dtype='f4'),np.ascontiguousarray(t,dtype='i4')))
            # Stable quasi-uniform directions cover a sphere.  Back hemisphere
            # samples have zero cosine weight.  Occlusion fades with distance.
            dirs=[]
            for i in range(rays):
                a=i*2.399963;z=1-2*(i+.5)/rays;r=sqrt(1-z*z)
                dirs.append(np.array((cos(a)*r,z,sin(a)*r),dtype='f4'))
            for p in self.regions:
                if p.name.startswith('Sky'):continue
                for m,([v],[nrm],_,_,[col],_) in p.groups.items():
                    if m in self.unlit:continue
                    origins=np.ascontiguousarray(v+.0018*nrm,dtype='f4')
                    shade=np.zeros(len(v),dtype='f4')
                    total=np.zeros(len(v),dtype='f4')
                    for d in dirs:
                        w=np.maximum((nrm*d).sum(axis=1),0)
                        good=w>.001
                        if not good.any():continue
                        o=origins[good]
                        dist=scene.run(o,np.broadcast_to(d,o.shape).copy(),dists=1.18,query='DISTANCE')
                        shade[good]+=w[good]*(1-dist/1.18)**2/(1+dist*1.3)
                        total+=w
                    occlusion=np.clip(shade/np.maximum(total,.01),0,1)
                    # Small faces frequently have hidden corners. Keep a diffuse
                    # bounce floor so these still have illuminated central faces.
                    col*=np.maximum(.195,(1-.81*occlusion)**1.2)[:,None]**np.array([[.93,1.,1.06]],'f4')
                    if not p.name.startswith(('Oak','Garden','Street')):
                        bounce(col,v,nrm)
        for p in self.regions:
            if p.name.startswith('Proxy'):continue
            for m,(_,_,_,_,[col],_) in p.groups.items():
                # Compatibility performs lighting in display space. Encode the
                # baked linear tints to match the imported sRGB texture samples.
                col[:]=np.where(col<.0031308,col*12.92,1.055*np.maximum(col,0)**(1/2.4)-.055)
            p.flush()
        print('AO and packing',round(time.time()-start,2),'s')
    def proxy(self,center,size,R=None):
        # Invisible to the player.  Included only in the contact-shadow bake.
        p=Part(self,'Proxy',center,R);self.regions.append(p)
        p.box(paper('ffffff'),(0,0,0),size)

class Part(fab.Part):
    def sub(self,center=(0,0,0),R=None):
        sub=Part(self.file,self.name,self.origin+self.R@center,self.R if R is None else self.R@R)
        sub.groups=self.groups
        return sub
    def batch(self,material,v,n,t,uv=None,c=None):
        if isinstance(material,str):material=paint(material)
        if isinstance(material,tuple):
            name,tint=material
            material=self.file.mat(name)
            if tint not in self.file.tints:self.file.tints[tint]=np.asarray(linear(tint))
            col=self.file.tints[tint]
            if c is None:c=np.broadcast_to(col,(len(v),3))
            elif np.isscalar(c):c=np.broadcast_to(col*c,(len(v),3))
            else:
                c=np.asarray(c)
                c=(c[:,None] if c.ndim==1 else c)*col
        scale=self.file.sizes.get(material,1.)
        if uv is None:
            p=np.asarray(v)@self.R.T+self.origin
            d=np.broadcast_to(np.asarray(n)@self.R.T,p.shape)
            ax=np.argmax(abs(d),axis=1)
            uv=np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],axis=1)
        if scale!=1.:uv=np.asarray(uv)/scale
        super().batch(material,v,n,t,uv,c)
    def skin(self,m,center,w,d,R=None,step=.094,uv=None):
        """Subdivided plane for gentle AO falloff across large surfaces."""
        g=self.sub(center,R)
        a,b=(max(2,int(np.ceil(q/step))+1) for q in (w,d))
        x,z=np.meshgrid(np.linspace(-w/2,w/2,a),np.linspace(-d/2,d/2,b))
        verts=np.stack([x.ravel(),z.ravel()*0,z.ravel()],1)
        ix=np.arange(a*b).reshape(b,a)[:-1,:-1].ravel()
        tri=np.stack([ix,ix+a,ix+a+1,ix+a+1,ix+1,ix],1)
        if uv is True:uv=fab.plane_uv(verts,w,d)
        elif callable(uv):uv=uv(verts)
        g.batch(m,verts,[0,1,0],tri,uv)
    def box(self,m,center,size,b=.0,R=None,ao=.94,step=None):
        # Long planar faces receive additional interior vertices for contact.
        if step is None:return super().box(m,center,size,b,R,ao)
        g=self.sub(center,R)
        w,h,d=size
        # Cap the six planes with an inset bevel, then tessellate each face.
        if b:
            super().box(m,center,size,b,R,ao)
            material=m if not isinstance(m,str) else paint(m)
            key=self.file.mat(material[0]) if isinstance(material,tuple) else material
            # Retain the bevel strips and remove the six plain face quads.
            # Their subdivided replacements touch the rim without overlap.
            self.groups[key][2][-1]=self.groups[key][2][-1][12:]
            eps=0
        else:eps=0
        for s in (-1,1):
            g.skin(m,(0,s*(h/2+eps),0),w-2*b,d-2*b,rx(pi) if s<0 else None,step)
            g.skin(m,(0,0,s*(d/2+eps)),w-2*b,h-2*b,rx(s*pi/2),step)
            g.skin(m,(s*(w/2+eps),0,0),h-2*b,d-2*b,rz(-s*pi/2),step)
    def screw(self,p,r=.006,m=brass(),R=FRONT):
        h=self.sub(p,R)
        h.cyl(m,(0,0,0),r,r*.57,10,b=.001)
        h.box(cable(),(0,.3*r,0),(1.5*r,.1*r,.24*r),R=ry(.7))
    def bead(self,m,p,r,count=12,R=None,scale=(1,1,1)):
        g=self.sub(p,R)
        ny=max(4,count//2)
        a,b=np.meshgrid(np.linspace(0,2*pi,count+1),np.linspace(-pi/2,pi/2,ny+1))
        n=np.stack([np.cos(a)*np.cos(b),np.sin(b),np.sin(a)*np.cos(b)],-1).reshape(-1,3)
        v=n*scale*r
        i=np.arange(len(v)).reshape(-1,count+1)[:-1,:-1].ravel()
        t=np.stack([i,i+1,i+count+1,i+1,i+count+2,i+count+1],axis=1)
        g.batch(m,v,unit(n/scale),t)
    def pull(self,center,w,m=brass()):
        g=self.sub(center)
        for s in (-1,1):
            g.cyl(m,(s*w*.5,0,.005),.017,.010,12,.002,FRONT)
            g.cyl(m,(s*w*.5,0,.024),.008,.034,10,R=FRONT)
        g.rod(m,(-w*.5-.021,0,.043),(w*.5+.021,0,.043),.011,12,.002)
    def frame(self,m,center,w,h,t,d,b=.002):
        x,y,z=center
        for s in (-1,1):
            self.box(m,(x+(w-t)*s*.5,y,z),(t,h,d),b)
            self.box(m,(x,y+(h-t)*s*.5,z),(w-2*t,t,d),b)

def bounce(col,v,nrm):
    """Approximate warm irradiance from the static practical lights.

    The diffuse component from fixed fittings lives in the vertex colours.
    Runtime practicals add direct reflections and respond to moving objects.
    """
    lights=[
        (-3.1,2.53,-1.39,4.65,.868,1),(-3.1,2.53,1.39,4.65,.791,1),
        (-5.083,2.23,-3.751,1.762,1.64,0),(-5.083,2.23,3.751,1.79,1.64,0),
        (-.37,2.58,-2.08,4.53,.98,1),(2.84,2.58,-2.08,4.36,.94,1),
        (-.37,2.58,2.34,4.33,.97,1),(2.84,2.58,2.34,4.19,.984,1),
        (5.041,1.841,1.13,2.47,1.54,2),(3.161,1.556,4.015,1.615,1.29,0),
        (3.925,.899,3.752,1.839,1.19,0),(-.142,1.53,-3.804,1.694,.77,0),
        (-4.3,1.165,1.524,.895,.424,1)]
    energy=np.full((len(v),3),[.93,.905,.87],dtype='f4')
    for x,y,z,r,k,i in lights:
        d=np.asarray([x,y,z],dtype='f4')-v
        ds=(d*d).sum(axis=1)
        good=ds<r*r
        if not good.any():continue
        dist=np.maximum(.031,np.sqrt(ds[good]))
        dot=(nrm[good]*d[good]).sum(axis=1)/dist
        falloff=(1-dist/r)**1.83*(.073+.927*np.maximum(0,dot))
        if i==2:falloff*=np.where(d[good,1]<0,.042,1.)
        tint=[[1,.48,.126],[1,.71,.476],[1,.51,.159]][i]
        energy[good]+=falloff[:,None]*np.array(tint,dtype='f4')*k*2.67
    # Warm strip lighting within the fitted display. The front shelf lip keeps
    # this contribution local to the glass case, including the inside back.
    inside=(v[:,0]>2.51)&(v[:,0]<5.11)&(v[:,1]>.124)&(v[:,1]<1.076)&(v[:,2]>3.637)&(v[:,2]<4.344)
    if inside.any():
        q=v[inside]
        n=nrm[inside]
        h=np.where(q[:,1]>.64,1.052,.59)
        d=np.stack([np.clip(q[:,0],2.641,4.98)-q[:,0],h-q[:,1],3.728-q[:,2]],1)
        dist=np.maximum(.012,np.linalg.norm(d,axis=1))
        lambert=np.maximum(0.,np.sum(d*n,axis=1)/dist)
        w=np.maximum(0.,1-dist/.971)*(.173+.827*lambert)
        energy[inside]+=w[:,None]*[4.54,2.275,.885]
    col*=energy

def ink(size,base=PAPER):
    im=Image.new('RGB',size,'#'+base)
    return im,ImageDraw.Draw(im)
def line_text(draw,box,text,family='ROCKB',color=GREEN,spacing=0):
    # Font rasters are flattened into the original sign designs.
    x,y,w,h=box
    f=font(190,family)
    l,t,r,b=f.getbbox(text)
    extra=spacing*(len(text)-1) if spacing else 0
    f=font(190*min((w-extra)/(r-l),h/(b-t)),family)
    l,t,r,b=f.getbbox(text)
    if spacing:
        W=sum(f.getlength(i) for i in text)+extra
        x=x+(w-W)*.5
        for i in text:
            draw.text((x,y+(h-b+t)/2-t),i,'#'+color,font=f)
            x+=f.getlength(i)+spacing
    else:
        draw.text((x+(w-r+l)/2-l,y+(h-b+t)/2-t),text,'#'+color,font=f)
def sign(g,pos,w,h,title,base=GREEN,fg=PAPER,face='ROCKB',rail=True):
    r=1024;s=round(r*h/w)
    im,d=ink((r,s),base)
    for b,a in [(11,3),(18,1)]:
        d.rounded_rectangle((b,b,r-b,s-b),radius=11,outline='#'+fg,width=a)
    line_text(d,(71,s*.237,r-142,s*.526),title,face,fg,spacing=5)
    # Irregular edge wear on the stamped enamel stock. Keep the inscription clean.
    rng=random.Random('paint '+title)
    for i in range(78):
        x=rng.randint(2,r-3);y=rng.randint(3,17)
        if i%2:y=s-y
        if i%4==0:
            x=rng.randint(4,18) if i%8 else r-rng.randint(4,18)
            y=rng.randint(2,s-3)
        a=rng.choice(('#9d794d','#6d5b3b','#b39761'))
        d.line((x,y,x+rng.randint(1,7),y+rng.randint(-1,1)),fill=a,width=rng.choice((1,2)))
    surface=g.file.label('Sign '+title,im,.51)
    p=g.sub(pos)
    if rail:p.box(oak('d8b6a5'),(0,0,-.019),(w+.052,h+.048,.049),.008)
    p.rounded(brass(),(0,0,.004),(w+.018,.018,h+.018),.023,FRONT)
    p.rounded(paint(base),(0,0,.014),(w,.008,h),.017,FRONT,top=surface)
    for s in (-1,1):
        for k in (-1,1):p.screw((s*(w*.5-.035),k*(h*.5-.035),.018),.009)
def shade(g,p,r,h,material):
    profile=[(r,.0),(r*1.015,.011),(r*.995,.022),(r*.71,h*.44),(r*.63,h*.69),(r*.52,h*.86),(r*.3,h),(r*.16,h),(r*.16,h+.03),(0,h+.03)]
    g.lathe(material,p,profile,32,smooth=True)
    g.cyl(brass(),p,r*1.02,.014,32,.003,inner=r*.94)
    g.cyl(bulb(),p,r*.947,.009,32)
    g.bead(bulb(),(p[0],p[1]-.011,p[2]),.047,16,scale=(1,1.32,1))
