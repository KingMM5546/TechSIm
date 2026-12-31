"""Repairable ARC S2, Grove C1 and Lumen T22 interiors, authored to gear.py.
Run from the project root, python -B production/inside_gear.py [console pc tv]
All measurements are centimetres. See production/gear_map.md for interaction pivots.
"""
from arc_common import *
from scipy.ndimage import gaussian_filter1d
from shapely.geometry import Polygon, LineString, box as polygon_box
import sys, random
from PIL import ImageFilter

Y=np.array([0.,1.,0.])
FLAT=rx(pi/2)
ACROSS=rz(-pi/2)
Q=pi/2

# Shared material recipes. The close models keep baked microsurface details and
# the metal/plastic distinctions that matter beneath the bench's studio light.
PALETTE={
    'abs':('27262a',.035,.52),
    'fan':('323031',.103,.433,'plastic'),
    'blade':('393737',.115,.496,'plastic'),
    'rubber':('201f22',.023,.736),
    'deep':('110f10',.014,.864),
    'ink':('131216',.037,.589),
    'bracket':('535151',.712,.421,'brushed'),
    'screw':('bcb8b5',.811,.353),
    'nickel':('dedad4',.82,.299,'brushed'),
    'housing':('ccc5b7',.755,.49,'brushed'),
    'rail':('68645e',.823,.421),
    'bright':('e6e5e0',.867,.272),
    'copper':('ed9253',.795,.332,'brushed'),
    'orange':('c56d29',.596,.327),
    'brass':('e9b362',.803,.329),
    'gold':('fdca62',.749,.297),
    'lead':('bcb6a8',.75,.38),
    'solder':('e2ded1',.801,.307),
    'graphite':('343131',.076,.524,'plastic'),
    'chip':('2d2b2a',.101,.613,'plastic'),
    'ferrite':('55504a',.317,.453,'plastic'),
    'capa':('a98048',.13,.516),
    'wire':('252226',.028,.447),
    'red':('c6342b',.026,.402),
    'ochre':('f3b62e',.053,.413),
    'green':('316849',.112,.437),
    'ivory':('f6e9d6',.04,.462,'plastic'),
    'silk':('d8d0b2',.054,.642),
    'jack':('bfa578',.048,.501),
    'mask':('164630',.149,.527),
    'fiber':('a3854f',.119,.619),
    'blue':('266095',.052,.457),
    'fabric':('3c3839',.072,.816,'weave'),
    'braid':('212023',.065,.551,'weave'),
}


def taper(p,k,at,profile,count=20,R=None):
    p.lathe(p.file(k) if isinstance(k,str) else k,at,profile,count,R,smooth=True)


def metal_label(p,name,shape,caption,bg='222222',ink='b4ada7',font_size=.61):
    x,y,z,w,d=shape
    size=(max(80,int(128*w)),max(48,int(128*d)))
    fit=min(font_size,size[0]*.887/(size[1]*.57*len(caption)))
    texture=labelmat(p.file,name,size,bg,ink,caption,fit,'consolab',.58)
    p.plate(texture,(x,y,z),w,d)


def cable(p,k,path,r=.073,segments=5,steps=8):
    m=p.file(k) if isinstance(k,str) else k
    p.cable(m,spline(path,segments),r,steps)


def torus(p,k,at,r,t,count=28,n=6,R=None):
    taper(p,k,at,[(r+t*cos(a),t*sin(a)) for a in np.linspace(0,2*pi,n+1)],count,R)


def screw(p,x,y,z,r=.23,kind='screw',slot='cross',count=18):
    """Turned screw head with a countersunk, tapered driver recess. Y is the top."""
    g=p.sub((x,y,z),ry(.17+sin(x*1.27+z*5.133)*.673))
    m=p.file
    g.lathe(m(kind),(0,0,0),[(r*.69,-r*.61),(r*.93,-r*.49),(r,-r*.33),
            (r*.964,-r*.181),(r*.816,-r*.029),(r*.743,0)],count,smooth=True)
    if slot=='cross':
        a=.648*r;b=.173*r
        path=np.array([(a,b),(b,b),(b,a),(-b,a),(-b,b),(-a,b),(-a,-b),(-b,-b),
                       (-b,-a),(b,-a),(b,-b),(a,-b)])
    elif slot=='torx':
        path=np.array([(r*(.639 if j%2==0 else .476)*cos(j*pi/6),
                        r*(.639 if j%2==0 else .476)*sin(j*pi/6)) for j in range(12)])
    else:
        path=np.asarray(circle(0,0,r*.525,6))
    face(g,m(kind),circle(0,0,r*.743,count),0,[path])
    sweep(g,m('bracket'),[lift(path,0),lift(path*.79,-r*.28)])
    face(g,m('deep'),path*.791,-r*.282)


def standoff(p,x,z,y0,y1,r=.33,top='brass',hole=.142):
    m=p.file
    p.cyl(m(top),(x,(y1+y0)*.5,z),r,y1-y0,18,.039,inner=hole)
    p.cyl(m('ink'),(x,y1-.172,z),hole,.06,14,.009)


def mask_noise(size,seed,scale):
    w,h=size
    rng=np.random.default_rng(seed)
    return blur(rng.standard_normal((h,w),dtype='float32'),scale,mode='wrap')


def brushed_radial():
    # Circular machining on the vapor chamber's top face.
    n=512
    j,i=np.mgrid[:n,:n].astype('f4')
    a=np.arctan2(j-n*.5,i-n*.5)
    radius=np.hypot(j-n*.5,i-n*.5)
    rng=np.random.default_rng(31)
    rings=rng.normal(0,.18,1024).astype('f4')
    rough=rings[(radius*2).astype('i4')]
    v=np.clip((np.sin(3*a)*.22+np.sin(5*a+.548)*.12+np.sin(a*2+.973)*.69),-.8,.8)
    value=204+v*31+rough*27+mask_noise((n,n),203,.712)*7
    base=image_bytes(value[:,:,None]+np.asarray([7,2,-6]))
    normal=normal_texture(.67*rough+.24*np.sin(radius*.87),.892,False)
    return dict(albedo=base,normal=normal,normal_scale=.9)


class Electronics(File):
    def __init__(self,key):
        super().__init__()
        self.key=key
        self.keys={}
        self.tris=0
        self.parts={}
        self.bounds={}
        self.repeat={}
        self.seed={'console':841,'pc':3021,'tv':1688}[key]

    def __call__(self,key):
        if key not in self.keys:
            color,metal,rough,*finish=PALETTE[key]
            # The S2 fan is a darker, more coarsely moulded radial impeller.
            if self.key=='console' and key=='blade':
                color,metal,rough='333133',.124,.455
            extra={}
            if finish:
                kind=finish[0]
                if kind=='plastic':
                    grain,scale=(.39,.487) if self.key=='console' else (.21,.348)
                    extra.update(normal=pebbles(160,grain),normal_scale=scale)
                if kind=='brushed':extra.update(normal=satin(192),normal_scale=.549)
                if kind=='weave':
                    v,u=np.mgrid[:200,:200]
                    pattern=np.sin((u+v)*(pi/5))*.512+np.cos((u-v)*(pi/5))*.383
                    warp=np.sign(np.sin((u-v)*(pi/10)))*.32
                    extra.update(normal=normal_texture(pattern+warp),normal_scale=.713)
            i=self.material(self.key+' '+key,color,metal,rough,**extra)
            self.keys[key]=i
            if finish:self.repeat[i]=3.37 if finish[0]!='weave' else 1.102
        return self.keys[key]

    def part(self,key):
        if key not in self.parts:self.parts[key]=Part(self,key)
        return self.parts[key]

    def finish(self):
        # Tiny ambient occlusion is baked independently for each removable
        # assembly. A removed part never leaves a painted shadow on its seat.
        from embreex.rtcore_scene import EmbreeScene
        from embreex.mesh_construction import TriangleMesh
        for name,p in self.parts.items():
            self.bounds[name]=[]
            scene=EmbreeScene()
            meshes=[]
            for m,(vs,ns,ts,uvs,cs,count) in p.groups.items():
                v=np.concatenate(vs).astype('f4')
                t=np.concatenate(ts).astype('i4')
                meshes.append(TriangleMesh(scene,v,t))
                self.tris+=len(t)
                self.bounds[name].append(np.vstack((v.min(0),v.max(0))))
                if m in self.repeat:
                    scale=self.repeat[m]
                    uvs[:]=[np.concatenate(uvs)/scale]
            for m,(vs,ns,ts,uvs,cs,count) in p.groups.items():
                # The PCB already carries a full-resolution baked contact
                # map. AO at its widely spaced edge vertices would stretch
                # occlusion from mounting holes across large empty areas.
                if self.j['materials'][m]['name'].endswith(' laminate'):continue
                v=np.concatenate(vs).astype('f4')
                n=np.concatenate(ns).astype('f4')
                c=np.concatenate(cs).astype('f4')
                for start in range(0,len(v),8192):
                    sl=slice(start,start+8192)
                    norm=n[sl]
                    pos=v[sl]+norm*.004
                    side=np.zeros_like(norm)
                    side[:,0]=(np.abs(norm[:,0])<.85);side[:,2]=1-side[:,0]
                    u=np.cross(norm,side)
                    u/=np.maximum(np.linalg.norm(u,axis=1)[:,None],1.e-9)
                    w=np.cross(u,norm)
                    occ=np.zeros(len(norm),dtype='f4')
                    samples=18 if name=='Inside' else 16
                    for j in range(samples):
                        a=j*2.39996323
                        z=sqrt((j+.5)/samples)
                        rad=sqrt(1-z*z)
                        d=scene.run(pos,norm*z+(u*cos(a)+w*sin(a))*rad,query='DISTANCE')
                        occ+=(1.-np.minimum(d/(.71 if self.key!='tv' else .36),1.))**2
                    c[sl]*=(1.-occ[:,None]*(.733/samples))
                cs[:]=[c]
            p.flush()
            bounds=np.vstack(self.bounds[name])
            print(' ',name,'min',np.round(bounds.min(0),3),'max',np.round(bounds.max(0),3))
        self.save(DEVICE/(self.key+'_inside.glb'))
        print(self.key,'triangles',self.tris,flush=True)


class PCB:
    """Laminate, exposed edges, routed copper, plated holes and SMD populations.
    Top surface sits at local y=0. Coordinates in this helper are board-local.
    """
    def __init__(self,p,name,center,w,d,base='163c2b',unit_px=62):
        self.p=p.sub(center)
        self.m=m=p.file
        self.name=name
        self.w=w
        self.d=d
        self.keep=[]
        self.holes=[]
        self.number=0
        self.rng=random.Random(m.seed+sum(map(ord,name)))
        self.pp=unit_px
        self.size=(round(w*unit_px),round(d*unit_px))
        self.im=Image.new('RGB',self.size,'#'+base)
        self.topo=Image.new('L',self.size,74)
        self.occlusion=Image.new('L',self.size,255)
        self.paint=ImageDraw.Draw(self.im)
        self.height=ImageDraw.Draw(self.topo)
        self.ao=ImageDraw.Draw(self.occlusion)
        self.copper=['#27513a','#335938','#254b36','#284d34','#213f2e']
        if base.startswith('10'):
            self.copper=['#1b342a','#1a3628','#224130','#2b3e32','#203227']
        self.silk='#bdbe95'
        self.traces()

    def pix(self,x,z):
        return round(self.pp*(x+self.w*.5)),round(self.pp*(z+self.d*.5))

    def bounds(self,x,z,w,d):
        return (*self.pix(x-w*.5,z-d*.5),*self.pix(x+w*.5,z+d*.5))

    def word(self,x,z,s,h=.18,color=None):
        self.paint.text(self.pix(x,z),s,fill=color or self.silk,anchor='mm',font=font(self.pp*h))

    def route(self,path,thick=.023,color=None):
        pts=[self.pix(x,z) for x,z in path]
        width=max(1,round(thick*self.pp))
        self.paint.line(pts,fill=color or self.rng.choice(self.copper),width=width,joint='curve')
        self.height.line(pts,fill=141,width=width,joint='curve')

    def via(self,x,z,r=.048):
        self.paint.ellipse(self.bounds(x,z,2*r,2*r),fill='#867546')
        self.height.ellipse(self.bounds(x,z,2*r,2*r),fill=144)
        self.paint.ellipse(self.bounds(x,z,r,r),fill='#0c2014')
        self.height.ellipse(self.bounds(x,z,r,r),fill=42)

    def traces(self):
        rnd=self.rng
        for i in range(round(self.w*self.d*1.27)):
            x,z=rnd.uniform(-self.w*.5,self.w*.5),rnd.uniform(-self.d*.5,self.d*.5)
            a=rnd.uniform(.29,2.872)*rnd.choice([-1,1])
            b=rnd.uniform(.12,1.312)*rnd.choice([-1,1])
            c=rnd.uniform(.312,1.46)*rnd.choice([-1,1])
            shift=rnd.choice([-.1,.1])
            jog=b if a>0 else -b
            for j in range(rnd.randint(1,5)):
                self.route([(x,z),(x+a,z),(x+a+jog,z+b),(x+a+jog,z+b+c)],
                           rnd.choice([.025,.028,.039,.052,.068]))
                if rnd.random()<.49:self.via(x,z,rnd.uniform(.031,.064))
                x+=shift;z+=shift
        # Small regional test arrays and manufacturing registration markers.
        for i in range(max(3,int(self.w*self.d*.056))):
            x,z=rnd.uniform(-self.w*.46,self.w*.46),rnd.uniform(-self.d*.43,self.d*.43)
            for j in range(rnd.randint(4,19)):
                self.via(x+j%6*.141,z+(j//6)*.143,.049)
        for z in (-self.d*.5+.07,self.d*.5-.07):
            self.route([(-self.w*.5+.831,z),(self.w*.5-.831,z)],.055,'#6d6f32')

    def reserve(self,x,z,w,d):
        self.keep.append((x,z,w,d))

    def free(self,x,z,w,d,margin=.071):
        return all(abs(x-u)>(a+w)*.5+margin or abs(z-v)>(b+d)*.5+margin
                   for u,v,a,b in self.keep)

    def mark(self,x,z,w,d,shadow=True,r=.046):
        outline=self.bounds(x,z,w+.094,d+.094)
        self.paint.rounded_rectangle(outline,max(1,self.pp*r),outline=self.silk,
                                     width=max(1,round(self.pp*.016)))
        if shadow:
            self.ao.rounded_rectangle(self.bounds(x,z,w+.046,d+.046),max(1,self.pp*r),fill=117)
        self.reserve(x,z,w,d)

    def hole(self,x,z,r=.16,clear=.295):
        self.holes.append(circle(x,z,r,24))
        self.reserve(x,z,clear*2.21,clear*2.21)
        self.p.cyl(self.m('gold'),(x,.013,z),clear,.046,28,.013,inner=r)
        self.paint.ellipse(self.bounds(x,z,clear*2.27,clear*2.27),outline=self.silk,width=1)

    def land(self,x,z,w,d):
        self.paint.rounded_rectangle(self.bounds(x,z,w,d),max(1,self.pp*.022),
                                     fill='#c9ac6f',outline='#d9b97e',width=1)
        self.height.rectangle(self.bounds(x,z,w,d),fill=169)

    def passive(self,x,z,t=.201,flip=False,res=False):
        # Nickel endcaps and a ceramic or lacquered body share a compact
        # folded prism. Avoid three boxes and their buried faces per part.
        m=self.m
        g=self.p.sub((x,0,z),ry(Q) if flip else None)
        w=t*.529
        h=t*.447
        dx,dz=(w,t) if flip else (t,w)
        self.reserve(x,z,dx,dz)
        self.land(x,z,dx+.031,dz+.031)
        for ext in (-1,1):
            g.box(m('lead'),(t*.386*ext,h*.52,0),(t*.237,h*1.04,w),.0)
        g.box(m('chip' if res else 'capa'),(0,h*.5,0),(.561*t,h,w*.96))
        self.ao.rectangle(self.bounds(x,z,dx+.019,dz+.019),fill=163)

    def populate(self,regions,density=1.,limit=290):
        """Cluster placements around known free board bands."""
        rnd=self.rng
        placed=0
        for x0,z0,x1,z1 in regions:
            trials=int((x1-x0)*(z1-z0)*density*1.52)+2
            for _ in range(trials):
                if placed>=limit:return
                t=rnd.choice([.169,.207,.225,.239,.314,.334])
                flip=rnd.random()>.5
                count=rnd.choice([1,1,2,2,3,4,5])
                w=t if not flip else t*.807*count
                d=t if flip else t*.807*count
                if x1-x0<w or z1-z0<d:continue
                x=rnd.uniform(x0+w*.5,x1-w*.5);z=rnd.uniform(z0+d*.5,z1-d*.5)
                if not self.free(x,z,w,d):continue
                res=rnd.random()<.41
                for i in range(count):
                    v=t*.807*(i-(count-1)*.5)
                    self.passive(x+v*flip,z+v*(not flip),t,flip,res)
                    placed+=1
                if placed%3==0:
                    self.word(x,z+d*.5+.081,('R' if res else 'C')+str(placed),.112,'#b5ae84')

    def chip(self,x,z,w,d,h,pins=5,quad=False,marking='',code=None,low=False):
        m=self.m
        self.number+=1
        stroke=.093 if low else .145
        self.mark(x,z,w+stroke*2.54,d+stroke*2.54 if quad else d+.042)
        t=h*.77
        g=self.p.sub((x,0,z))
        bevelrect(g,m('chip'),(0,.04+t*.5,0),(w,t,d),min(.081,min(w,d)*.093),min(.031,t*.218),steps=3)
        g.cyl(m('ink'),(-w*.337,t+.041,-d*.317),min(.069,w*.083),.016,12)
        if marking:
            metal_label(g,self.name+' IC '+str(self.number),
                        (0,t+.049,0,w*.782,min(d*.4,w*.162)),marking,'2d2b2a','989385',.54)
        if code:self.word(x,z+d*.5+.283,code)
        for edge in range(4 if quad else 2):
            q=g.sub((0,0,0),ry([0,pi,Q,-Q][edge]))
            width,span=(w,d) if edge<2 else (d,w)
            n=pins if edge<2 else max(2,round(pins*w/d))
            spacing=span*.884/n
            for j in range(n):
                v=spacing*(j-(n-1)*.5)
                zpin=width*.5+stroke*.361
                q.box(m('lead'),(zpin,t*.513,v),(stroke*.856,.051,spacing*.608))
                q.box(m('lead'),(width*.5+stroke*.826,t*.261,v),(stroke*.387,t*.561,spacing*.592))
                q.box(m('solder'),(width*.5+stroke*.976,.03,v),(stroke*.861,.055,spacing*.683))

    def choke(self,x,z,w=.741,d=.67,h=.52):
        self.mark(x,z,w+.131,d+.099)
        p=self.p;m=self.m
        for sign in [-1,1]:
            p.box(m('solder'),(x+w*sign*.422,.081,z),(.227,.146,d*.87),.034)
        bevelrect(p,m('ferrite'),(x,h*.524+.066,z),(w,h*.958,d),.083,.044,steps=3)
        if h>.38:metal_label(p,self.name+' choke '+str(len(self.keep)),
                (x,h+ .082,z,w*.724,d*.487),'R22','55504a','928978',.53)

    def capacitor(self,x,z,r=.431,h=.927):
        self.mark(x,z,2*r+.036,2*r+.036)
        p=self.p.sub((x,0,z));m=self.m
        p.box(m('ink'),(0,.051,0),(r*2.033,.1,r*2.033),.029)
        p.cyl(m('housing'),(0,h*.5+.061,0),r,h,26,.042)
        p.cyl(m('nickel'),(0,h+.063,0),r*.867,.027,26,.009)
        for j in [-1,1]:
            p.box(m('rail'),(0,h+.081,0),(r*1.21,.017,.029),.006,ry(.766*j))
        p.lathe(m('bracket'),(0,0,0),[(r+.003,.12),(r+.003,h+.013)],11,angle=.988,start=1.215)

    def complete(self,shape=None,thick=.153,r=.31):
        # Low-frequency resin, silkscreen and individual solder-mask features.
        w,d=self.w,self.d
        size=self.size
        pixels=np.asarray(self.im).astype('f4')
        grain=mask_noise(size,self.m.seed,.422)
        cloud=mask_noise(size,self.m.seed+11,8)
        pixels+=grain[:,:,None]*4+cloud[:,:,None]*42
        ao=np.asarray(self.occlusion.filter(ImageFilter.GaussianBlur(max(self.pp*.048,1.4))),dtype='f4')
        base=image_bytes(pixels*(.216+.784*ao[:,:,None]/255))
        del pixels
        height=np.asarray(self.topo,dtype='f4')
        rough=np.clip(151-height*.193+grain*12+cloud*43,40,235)
        metal=np.clip(47+height*.183,0,200)
        orm=image_bytes(np.dstack((np.full_like(height,255),rough,metal)))
        bump=normal_texture(blur(height*.009,.85)+grain*.163,.647,False)
        mask=self.m.material(self.name+' laminate','ffffff',1.,1.,albedo=base,normal=bump,
                   orm=orm,normal_scale=.57,quality=96)
        if shape is None:shape=round_rect(w,d,r,6)
        self.p.extrude(self.m('mask'),shape,-thick,0,holes=self.holes,
                   top=mask,uv=lambda v:plane_uv(v,w,d),smooth=True)


def airfoil(p,r0,r1,angle,span,chord,low,high,kind='blade',rows=14,cols=7):
    """A twisted finite-thickness blade loft, with a swept tip and curved camber."""
    m=p.file
    t,s=np.meshgrid(np.linspace(0,1,rows),np.linspace(0,1,cols),indexing='ij')
    # Radial sweep, varying pitch, finite leading edge and rounded trailing end.
    r=r0+(r1-r0)*(t-.021*t**4*(2*s-1)**2)
    a=angle+span*(.54*t+.46*t*t)+chord*(s-.5)*(1-.24*t)
    y=low+(high-low)*(.113+.757*s+.114*np.sin(pi*s)+.059*t*np.cos(pi*s))
    core=np.stack([np.cos(a)*r,y,np.sin(a)*r],axis=2)
    n=unit(np.cross(np.gradient(core,axis=0),np.gradient(core,axis=1)))
    if n[0,0,1]<0:n=-n
    thick=(.018+.042*np.sin(pi*s))*(1-.38*t)
    sides=[]
    grid=np.arange(rows*cols).reshape(rows,cols)
    ix=grid[:-1,:-1].reshape(-1)
    tris=np.column_stack((ix,ix+1,ix+cols,ix+1,ix+1+cols,ix+cols))
    for sign in (-1,1):
        verts=core+thick[:,:,None]*n*sign
        p.batch(m(kind),verts.reshape(-1,3),n.reshape(-1,3)*sign,tris,
                     c=(.754+.246*s).ravel() if sign==1 else .663)
        sides.append(verts)
    for edge in (grid[0,:],grid[-1,:],grid[:,0],grid[:,-1]):
        front,back=(v.reshape(-1,3)[edge] for v in sides)
        norm=unit(np.cross(np.gradient(front,axis=0),front-back))
        if np.sum(norm*(front-core.mean((0,1))))<0:norm=-norm
        inds=np.arange(len(front)-1)
        nedge=len(front)
        p.batch(m(kind),np.vstack((front,back)),np.vstack((norm,norm)),
            np.column_stack([inds,inds+1,inds+nedge,inds+1,inds+nedge,inds+1+nedge]))


def impeller(p,r,n,h,radial=False,small=False):
    m=p.file
    hub=r*(.466 if radial else .402)
    taper(p,'fan',(0,0,0),[(0,0),(.878*hub,0),(.993*hub,h*.085),
            (hub,h*.831),(.994*hub,h*.891),(.969*hub,h*.958),
            (.924*hub,h),(.716*hub,h*1.019),(0,h*1.024)],48)
    # Injection mould ring and a pressed centre cap.
    torus(p,'rubber',(0,h*.976,0),hub*.937,.031,42,5)
    if radial:
        for i in range(4):
            x,z=cos(i*Q)*hub*.55,sin(i*Q)*hub*.55
            p.cyl(m('ink'),(x,h*1.033,z),.103,.036,12,.017)
            p.cyl(m('bracket'),(x,h*1.046,z),.068,.029,10,.013)
        for i in range(n):
            airfoil(p,hub*.93,r,i*(2*pi/n),.37,.042,
                    .041,h*.916,rows=9,cols=3)
        torus(p,'fan',(0,.077,0),r-.086,.069,count=72,n=6)
    else:
        for i in range(n):
            airfoil(p,hub*.941,r,i*(2*pi/n),-.796 if not small else -.794,
                    .953 if not small else .987,.013,h*.923,rows=12,cols=6)
        p.cyl(m('graphite'),(0,h*1.021,0),hub*.801,.042,46,.018)
        torus(p,'fan',(0,h*1.044,0),hub*.774,.02,count=32,n=5)


def fan_plug(p,center,runs=3,loose=False):
    """Shrouded, keyed, removable plug. Local forward is +X, wires leave −X."""
    m=p.file
    g=p.sub(center,ry(-.154 if loose else 0))
    span=.286*runs+.218
    bevelrect(g,m('ivory'),(0,0,0),(1.074,.584,span),.117,.056,steps=4)
    for j in range(runs):
        z=(j-(runs-1)*.5)*.286
        g.box(m('jack'),(.531,-.031,z),(.043,.354,.224),.016)
        g.box(m('ink'),(.556,-.056,z),(.031,.211,.127),.011)
        g.box(m('brass'),(.57,-.038,z),(.023,.121,.072))
        g.cyl(m('jack'),(-.529,0,z),.126,.11,12,.032,ACROSS)
    g.box(m('ivory'),(-.167,.349,0),(.697,.148,.497),.036)
    g.box(m('ivory'),(-.46,.392,0),(.103,.244,.531),.034)
    for sign in (-1,1):
        g.box(m('jack'),(.074,-.064,sign*(span*.5+.017)),(.72,.11,.073),.022)


def fan_socket(p,at,yboard,runs=3):
    x,y,z=at
    m=p.file
    g=p.sub((x,y,z))
    span=.286*runs+.394
    h=y-yboard
    g.box(m('ivory'),(.654,-.033,0),(.242,.853,span+.158),.067)
    g.box(m('ivory'),(.631,-h*.5,0),(.249,h,span+.117),.043)
    g.box(m('ivory'),(.283,-.421,0),(.978,.143,span+.157),.032)
    for sign in (-1,1):
        g.box(m('ivory'),(.261,-.022,span*.51*sign),(.953,.788,.143),.042)
        g.box(m('solder'),(.63,-h*.619,sign*(span*.56+.018)),(.193,.741*h,.119),.038)
    for j in range(runs):
        zpin=(j-(runs-1)*.5)*.286
        # Keep contact points just inside the plastic sockets.
        g.box(m('gold'),(.378,-.046,zpin),(.421,.079,.079),.024)
        g.box(m('lead'),(.827,-.505*h,zpin),(.1,h,.104),.033)
        g.box(m('solder'),(.867,-h+.044,zpin),(.164,.114,.132),.027)


def chip_banks(pcb,banks):
    """Populate a set of intentionally aligned converter and filter groups."""
    for x,z,dx,dz,n in banks:
        for j in range(n):
            px=x+j*dx;pz=z+j*dz
            if pcb.free(px,pz,.92,.924):
                pcb.choke(px,pz,.776,.694,.528)
            if pcb.free(px+.713,pz,.323,.618):
                pcb.passive(px+.713,pz,.431,True)
            if pcb.free(px-.702,pz,.326,.631):
                pcb.passive(px-.702,pz,.418,True,True)


def s2_board(m):
    p=m.part('Inside')
    # The board's rear cutouts and front USB bracket line up with gear.py.
    pcb=PCB(p,'S2 main',(0,1.694,0),27.31,20.832,'163f2a',64)
    shape=Polygon(round_rect(27.31,20.832,3.115,11))
    for sign in (-1,1):
        for j in (-1,1):
            x,z=sign*12.19,j*8.93
            from shapely.geometry import Point
            shape=shape.difference(Point(x,z).buffer(.683,quad_segs=6))
            pcb.reserve(x,z,1.879,2.514)
    pcb.reserve(-6.206,-.271,12.831,12.961)
    pcb.reserve(6.452,-.368,7.541,7.782)
    pcb.reserve(6.82,6.766,8.911,3.664)
    pcb.reserve(1.816,7.127,1.702,2.292)
    pcb.reserve(-7.766,8.381,6.543,3.641)
    for x,z in [(-12.812,-6.844),(12.712,6.79),(-1.287,9.27),(-.752,-8.36),
                (12.417,-6.67),(-12.834,6.693)]:
        pcb.hole(x,z,.144,.323)
        standoff(p,x,z,.84,1.573,.41)
        screw(p,x,1.926,z,.302,'screw')
    # Small chipset, power rail and RF shielding around the exposed copper.
    for x,z,w,d,h in [(5.937,-6.626,4.236,2.543,.92),(11.671,-4.883,2.231,2.316,.816)]:
        pcb.mark(x,z,w+.26,d+.163)
        bevelrect(p,m('bracket'),(x,1.752+h*.5,z),(w,h,d),.183,.097,steps=5)
        bevelrect(p,m('housing'),(x,1.752+h,z),(w+.097,.222,d+.081),.153,.056)
        for j in range(5):
            p.box(m('rail'),(x+(j-2)*w*.185,1.637+h,z+d*.494),(.097,.141,.079))
    for x,z in [(11.106,-1.484),(12.364,-.626),(11.193,.228),(12.479,.908)]:
        pcb.capacitor(x,z,.486,1.286)
    chip_banks(pcb,[(10.969,2.31,1.544,0,2),(10.999,3.652,1.578,0,2),
                    (1.852,-7.336,0,1.353,3),(9.351,-8.173,0,1.583,3)])
    pcb.chip(11.978,5.376,1.349,1.101,.347,pins=7,quad=True)
    pcb.chip(-3.242,7.891,1.081,1.346,.266,pins=6,quad=True)
    pcb.chip(2.978,-6.573,.633,1.051,.238,pins=5)
    pcb.chip(-10.481,-7.986,1.312,.771,.231,pins=6)
    pcb.chip(.137,-6.427,.724,.868,.24,pins=4)
    # Metal sockets already protrude through the base model. The interior
    # bodies stop at their rear faces and connect down to the solder pads.
    for j,k in enumerate(['HD','HD','LAN','USB','USB','C','DC']):
        x=(j-3)*3.
        d=1.917 if k=='LAN' else 1.411
        w=[1.71,1.71,1.643,1.693,1.693,1.157,1.487][j]
        y=3.787 if k=='LAN' else 3.616
        pcb.mark(x,-9.46,w,d)
        mat=m('graphite') if k=='DC' else m('bracket')
        bevelrect(p,mat,(x,(1.739+y)*.5,-10.111+d*.503),(w,y-1.739,d),.129,.053,steps=3)
        p.box(m('housing' if k!='DC' else 'graphite'),(x,y-.012,-10.099+d*.51),
              (w-.021,.077,d-.051),.029)
        for sign in (-1,1):
            p.box(m('rail'),(x+sign*w*.321,y+.03,-10.111+d*.482),(.078,.012,.249))
            p.box(m('lead'),(x+w*.477*sign,1.841,-9.351),(.253,.153,.286),.031)
        if k=='LAN':
            for j in range(8):
                p.box(m('lead'),(x+(j-3.5)*.146,1.783,-8.121),(.063,.094,.221))
    # Brushed shield above the front pair of USB ports.
    bevelrect(p,m('bracket'),(-7.808,2.522,8.532),(5.338,1.514,2.817),.228,.062)
    bevelrect(p,m('housing'),(-7.808,3.298,8.532),(5.241,.145,2.831),.172,.046)
    for a in (-1,1):
        for b in (-1,1):
            screw(p,-7.808+2.303*a,3.491,8.532+1.107*b,.158)
    pcb.word(6.892,9.529,'A R C    S2    •    MAIN   02',.245)
    pcb.word(1.523,8.188,'FAN1',.269)
    pcb.word(-3.623,-8.261,'PWR',.18)
    pcb.populate([(-11.7,-9.1,11.7,-6.511),(-1.359,-6.522,3.205,5.081),
        (10.21,-6.48,13.139,7.45),(-12.41,6.236,12.55,9.899)],1.53,256)
    pcb.complete(np.asarray(shape.exterior.coords)[:-1],.191)
    # M.2 board and slotted retaining screw.
    drive=PCB(p,'S2 storage',(6.935,2.506,6.698),8.328,3.226,'103729',80)
    drive.hole(3.741,.0,.136,.263)
    standoff(p,10.676,6.698,1.689,2.396,.322)
    screw(p,10.676,2.697,6.698,.236,'brass')
    drive.chip(-2.992,0,1.111,1.092,.272,pins=6,quad=True)
    drive.chip(.735,0,4.823,2.216,.394,pins=13,quad=False,marking='ARC   NAND   256')
    for j in range(13):drive.passive(-3.749,-1.189+j*.196,.134,res=j%2==1)
    drive.populate([(-3.721,-1.337,-1.893,1.324)],1.871,29)
    drive.complete(r=.164)
    p.box(m('abs'),(2.762,2.164,6.698),(.293,1.131,3.376),.053)
    for j in range(19):
        p.box(m('gold'),(2.962,2.429,5.482+j*.138),(.317,.181,.062))
    fan_socket(p,(1.45,3.20,7.12),1.694,3)


def s2_heat(m):
    p=m.part('Inside')
    fan=np.array([-6.206,0,-.271])
    g=p.sub(fan)
    # Duct, stationary supports and the lower heat transfer plate.
    g.cyl(m('deep'),(0,2.041,0),6.284,.617,66,.115)
    g.cyl(m('bracket'),(0,2.306,0),5.766,.146,60,.046)
    g.cyl(m('ink'),(0,2.371,0),5.446,.104,60,.034)
    for i in range(4):
        q=g.sub((0,0,0),ry(i*Q+.396))
        q.box(m('abs'),(2.797,2.447,0),(5.061,.203,.683),.06)
    g.cyl(m('fan'),(0,2.61,0),1.551,.419,36,.093)
    g.cyl(m('housing'),(0,2.819,0),.932,.143,28,.048)
    standoff(g,0,0,2.875,2.937,.849,'brass',.273)
    # The exhaust feeds the left side louvres in the outer case.
    g.box(m('bracket'),(-6.977,2.432,0),(1.103,.876,9.248),.153)
    for i in range(43):
        g.box(m('rail'),(-7.023,3.586,(i-21)*.209),(1.317,2.914,.058),.026)
    # Four tubes begin beneath the fan lip, sweep around its corner tabs
    # and disappear into the remote copper base under the fin stack.
    for sign in [-1,1]:
        for i in range(2):
            x0=-2.611-i*.672
            z0=sign*(4.487+i*.966)-.271
            z1=sign*(.593+i*1.234)-.314
            path=[(x0,2.594,z0),(x0+.659,2.723,z0+sign*.538),
                  (x0+1.462,3.023,z0+sign*.487),(x0+2.197,3.337,z0+sign*.209),
                  (1.677+i*.147,3.442,z1+sign*.276),(2.548,3.519,z1),(4.778,3.528,z1)]
            if sign>0:
                path=[(x,y,z+.194) for x,y,z in path]
            cable(p,'copper',path,.359,7,16)
    core=p.sub((6.291,0,-.247))
    bevelrect(core,m('bracket'),(0,2.464,0),(6.88,1.433,6.775),.431,.091)
    bevelrect(core,m('copper'),(0,3.154,0),(6.777,.297,6.775),.274,.051)
    for i in range(33):
        x=(i-16)*.212
        core.box(m('nickel'),(x,3.741,0),(.061,1.379,7.207),.015)
    for i in range(25):
        z=(i-12)*.21
        core.box(m('nickel'),(3.224,3.741,z),(.867,1.365,.052),.016)
    turned=m.material("S2 diamond cut cover","ffffff",.772,.315,**brushed_radial())
    bevelrect(core,m('housing'),(0,4.567,0),(5.79,.31,5.769),.521,.119,turned,steps=9)
    for sx in (-1,1):
        for sz in (-1,1):
            core.cyl(m('housing'),(sx*2.951,4.461,sz*2.944),.457,.297,20,.051)
            core.cyl(m('bracket'),(sx*2.951,4.594,sz*2.944),.296,.086,20,.027)
            screw(core,sx*2.951,4.767,sz*2.944,.24)


def s2_fan(m):
    p=m.part('Fan')
    axis=(-6.206,0,-.271)
    g=p.sub(axis)
    # Scroll case, top intake lip and four moulded captive screw tabs.
    g.lathe(m('fan'),(0,0,0),[(5.49,2.967),(6.038,2.967),(6.166,3.051),
         (6.281,3.296),(6.312,4.873),(6.279,5.032),(6.116,5.132),
         (5.569,5.146),(5.448,5.064),(5.389,4.93),(5.466,4.623),(5.592,4.579),
         (5.608,3.19),(5.555,3.025),(5.49,2.967)],76,smooth=True)
    torus(g,'rubber',(0,5.14,0),5.587,.044,72,5)
    torus(g,'graphite',(0,5.115,0),6.114,.039,76,5)
    for sx in (-1,1):
        for sz in (-1,1):
            at=(4.421*sx,0,4.421*sz)
            tab=g.sub(at,ry(-sx*sz*.789))
            tab.cyl(m('rubber'),(0,3.859,0),.632,1.709,26,.152)
            tab.cyl(m('fan'),(0,4.822,0),.668,.592,28,.119)
            tab.cyl(m('ink'),(0,5.101,0),.479,.065,24,.017)
            screw(tab,0,5.218,0,.382,'housing')
            standoff(m.part('Inside'),axis[0]+at[0],at[2]+axis[2],1.7,2.948,.576,'bracket',.219)
    rotor=m.part('Rotor').sub((-6.206,3.053,-.271))
    impeller(rotor,5.277,38,1.881,True)
    for name,loose in [('Lead',False),('LooseLead',True)]:
        wire=m.part(name)
        pos=(-.35,3.55,6.43) if loose else (1.45,3.20,7.12)
        fan_plug(wire,pos,3,loose)
        for i,k in enumerate(['ochre','red','wire']):
            dz=(i-1)*.211
            start=(-2.464,3.728,4.713+dz)
            end=(pos[0]-.504,pos[1],pos[2]+(i-1)*.286-(.084 if loose else 0.))
            if loose:
                path=[start,(-2.63,3.431,5.468+dz),(-2.166,3.331,6.104+dz),
                      (-1.583,3.519,6.26+dz),end]
            else:
                path=[start,(-2.644,3.222,5.517+dz),(-2.368,2.712,6.382+dz),
                    (-1.629,2.661,6.972+dz),(-.377,3.046,7.126+dz),end]
            cable(wire,k,path,.094,5,8)
    # Clumps of old lint lie in the inlet path under the impeller. Each
    # fibre follows a short, curled strand with local bends, casting its own
    # shadow. Clumps are intentionally irregular and remain after fan removal.
    dirt=m.part('Lint').sub(axis)
    fluff=[m.material('S2 lint '+str(i),c,.012,.929) for i,c in enumerate(
          ('ad9580','746254','b3a58f','d8c4a8','9a8877','64564e'))]
    rng=np.random.default_rng(164)
    for i in range(29):
        a=i/28*1.06-.163
        radius=rng.uniform(3.712,5.211)
        x,z=radius*cos(a),radius*sin(a)
        # Compressed fibres collect into little tufts along the inlet curve.
        # These sit against the seat, under a much looser layer of flyaways.
        for k in range(3):
            j=10
            f=np.arange(j)*2*pi/j
            rad=rng.uniform(.132,.345)*rng.uniform(.67,1.34,j)
            ring=np.column_stack((rad*np.cos(f),rad*1.554*np.sin(f)))
            ox=x+rng.uniform(-.282,.282)
            oz=z+rng.uniform(-.309,.309)
            layer=[]
            for y,scale in [(2.425,.261),(2.528,1.),(2.628,.819),(2.726,.161),(2.73,.018)]:
                verts=lift(ring*scale+np.array([ox,oz]),y)
                verts[:,1]+=rng.uniform(-.081,.081,j)
                layer.append(verts)
            sweep(dirt,fluff[int(rng.choice([1,1,1,5,4]))],layer,
                  shading=[.167,.54,.924,1.,.92])
        for j in range(8):
            angle=a+rng.uniform(-1.54,1.54)
            t=np.linspace(-.5,.5,10)
            v=t*rng.uniform(.515,1.861)
            s=np.sin(t*6.31+rng.uniform(0,6.28))*.119
            px=x+v*cos(angle)+s*sin(angle)+rng.normal(0,.154)
            pz=z+v*sin(angle)-s*cos(angle)+rng.normal(0,.157)
            py=2.667+rng.uniform(-.167,.128)+.038*np.sin(t*4.61)
            curve=np.stack((px,py,pz),axis=1)+rng.normal(0,.024,(len(t),3))
            curve[:,1]=np.clip(curve[:,1],2.475,2.892)
            dirt.cable(fluff[int(rng.integers(0,6))],curve,rng.uniform(.009,.024),4)


def console():
    m=Electronics('console')
    s2_board(m)
    s2_heat(m)
    s2_fan(m)
    m.finish()


# Grove C1 compact desktop. The local +X side is the wood front, +Z the feet.
# The side panel opens toward +Y, so socket axes, labels and screw heads also
# face +Y. The GPU uses a short folded riser tucked beneath the card.
MB_X,MB_Y,MB_Z=-2.576,3.009,-3.922
CPU_X,CPU_Z=-2.8,-5.24
POSTS=[(-7.03,-9.47),(1.43,-9.47),(-7.03,-1.01),(1.43,-1.01)]
RAM_X=(3.801,5.073)


def shell_ring(p,k,at,w,d,r,t,y0,y1,n=5):
    """Folded sheet edge with rounded corners around an open centre."""
    q=p.sub(at)
    q.extrude(p.file(k),round_rect(w,d,r,n),y0,y1,
              [round_rect(w-2*t,d-2*t,max(.01,r-t),n)],smooth=True)


def c1_frame(m):
    p=m.part('Inside')
    # Flat backing tray above the outside skin. Long folds stiffen the
    # sides. The cable channels open beneath the PSU and the GPU riser.
    tray=p.sub((.017,.968,-.544))
    tray.extrude(m('abs'),round_rect(25.417,28.101,.723),-.162,.062,[
        np.asarray(round_rect(2.436,9.056,.452))+[9.831,-6.173],
        np.asarray(round_rect(5.266,1.278,.433))+[-1.556,12.079],
        np.asarray(round_rect(2.176,3.648,.456))+[5.623,10.922]],smooth=True)
    shell_ring(tray,'fan',(0,0,0),25.331,27.944,.796,.254,.053,.541)
    shell_ring(tray,'rail',(-2.56,0,-3.39),18.87,19.574,.459,.124,.062,.147)
    for sx in [-1,1]:
        x=12.629*sx
        tray.box(m('abs'),(x,9.624,0),(.172,18.532,27.647),.066)
        for side in [-1,1]:
            z=13.927*side
            if sx<0:
                tray.box(m('abs'),(0,9.624,z),(24.928,18.532,.129),.054)
                tray.box(m('graphite'),(0,18.906,z-side*.105),(24.874,.441,.384),.095)
            # Bent corner gusset under the lid retaining bosses.
            q=tray.sub((11.918*sx,0,13.234*side),ry((1-sx)*.5*pi))
            q.box(m('bracket'),(0,17.877,0),(1.455,.117,1.394),.052)
            for k in [-1,1]:
                q.box(m('graphite'),(k*.668,17.128,0),(.084,1.476,1.241),.037)
        tray.box(m('graphite'),(x-sx*.166,18.947,0),(.413,.417,26.992),.067)
    # Stamped floors beneath the GPU and the wiring chase.
    tray.box(m('ink'),(9.831,-.189,-6.173),(2.876,.073,9.476),.029)
    for j in range(14):
        tray.rounded(m('graphite'),(9.831,-.128,-10.062+j*.604),
                     (1.829,.151,.253),.123,steps=3)
    # A strip of return flanges and a pressed vent in the roof of the case.
    # The shell itself remains closed beneath the decorative inner vent.
    roof=tray.sub((0,9.147,-13.821),rx(Q))
    bevelrect(roof,m('ink'),(0,.061,0),(20.542,.169,8.722),.667,.077)
    for j in range(28):
        for side in [-1,1]:
            roof.rounded(m('bracket'),((j-13.5)*.689,.166,2.053*side),
                        (.281,.077,3.691),.134,steps=3)
    for side in [-1,1]:
        roof.box(m('graphite'),(0,.137,6.352*side),(22.652,.241,.33),.077)
        for k in [-1,1]:
            screw(roof,10.933*k,.276,4.649*side,.247,'rail','hex',count=14)
    for x in (-10.14,-7.81,-5.49,-3.18,-.86,1.47,3.84,6.15):
        for j in range(3):
            tray.rounded(m('ink'),(x,.078,8.591+j*1.132),(1.571,.036,.306),.151,steps=3)
    for x in (8.421,11.4):
        tray.box(m('graphite'),(x,.262,-5.783),(.191,.511,14.964),.075)
    for x,z in [(-11.572,12.379),(6.884,12.428),(8.91,-13.62),(11.723,-13.62)]:
        tray.cyl(m('abs'),(x,.156,z),.427,.17,16,.061)
        screw(tray,x,.374,z,.281,'rail',slot='hex',count=14)


def c1_io(pcb):
    p=pcb.p
    m=p.file
    for j,k in enumerate(['usb','hdmi','c','lan','usb','jack']):
        z=-11.24+j*2.34-MB_Z
        x=-11.924-MB_X
        depth={'usb':1.739,'hdmi':1.831,'lan':1.774,'jack':1.032,'c':1.514}[k]
        length=2.36 if k=='lan' else 1.826 if k=='usb' else 1.643
        height=2.071 if k=='lan' else 1.779 if k in ('hdmi','usb') else 1.713
        cx=x-.443+length*.5
        pcb.mark(cx,z,length+.057,depth+.109)
        bevelrect(p,m('graphite' if k=='jack' else 'rail'),(cx,height*.5+.018,z),
                 (length,height,depth),.112,.042,steps=3)
        if k!='jack':
            p.box(m('housing'),(cx,height+.012,z),(length+.017,.081,depth-.052),.021)
            for side in (-1,1):
                p.box(m('bracket'),(cx-.191,height+.058,z+side*depth*.317),(.348,.031,.093),.013)
                p.box(m('lead'),(cx+length*.374,.086,z+side*depth*.507),(.417,.141,.164),.032)
            pins=8 if k=='lan' else 5
            for i in range(pins):
                v=z+(i-(pins-1)*.5)*depth*.773/pins
                p.box(m('lead'),(cx+length*.5,.115,v),(.156,.23,.056),.017)
            if k=='lan':
                p.box(m('rail'),(cx+length*.287,height+.065,z),(.109,.045,1.456),.018)
        else:
            p.cyl(m('abs'),(cx+.213,1.14,z),.616,length,18,.098,ACROSS)
            for i in range(3):
                p.box(m('lead'),(cx+length*.505,.1,z+(i-1)*.291),(.281,.164,.102),.031)


def c1_ram(pcb):
    p=pcb.p;m=p.file
    z=-6.487-MB_Z
    for index,x0 in enumerate(RAM_X):
        x=x0-MB_X
        q=p.sub((x,0,z))
        pcb.mark(x,z,.946,13.781)
        # Open slot, two opposed contact rows and the separate DIMM PCB.
        q.box(m('ink'),(0,.388,0),(.813,.749,13.275),.106)
        q.box(m('abs'),(0,.72,0),(.71,.255,12.866),.093)
        q.box(m('mask'),(0,2.595,0),(.154,4.103,12.497),.059)
        q.box(m('fiber'),(0,4.657,0),(.133,.033,12.396),.013)
        for sign in (-1,1):
            q.box(m('gold'),(sign*.081,.904,0),(.019,.434,11.936))
            for j in range(8):
                chip_z=(j-3.5)*1.428
                q.box(m('chip'),(sign*.198,2.637,chip_z),(.268,2.416,1.236),.046)
                q.box(m('graphite'),(sign*.218,4.053,chip_z),(.261,.65,1.214),.068)
            # Raised end clips change silhouette and frame the fibre edge.
            g=q.sub((0,0,sign*6.344))
            g.box(m('ivory'),(0,.659,0),(.872,1.265,.63),.093)
            g.box(m('ivory'),(0,2.568,sign*.144),(.592,3.371,.391),.081)
            g.box(m('ivory'),(0,4.404,sign*.041),(.873,.779,.804),.092)
            g.box(m('jack'),(0,4.789,sign*.082),(.457,.034,.069),.011)
        pcb.word(x,z+7.146,'DIMM '+str(index+1),.144)


def heat_spreader(m):
    n=448
    rng=np.random.default_rng(7789)
    brushed=mask_noise((n,n),1043,(.517,6.8))
    grain=rng.normal(0.,2.5,(n,n)).astype('f4')
    value=np.array([209,205,198])+np.expand_dims(brushed*38+grain,2)
    img=image_bytes(value)
    draw=ImageDraw.Draw(img)
    # Low-contrast laser etching survives the cleaning step.
    for z,txt,px in [(154,'G R O V E',36),(214,'M6  /  C1',19),
                     (272,'A16L6479    4C',16),(298,'2318    LE3',16)]:
        draw.text((224,z),txt,fill='#867e70',font=font(px),anchor='mm')
    draw.polygon([(32,412),(32,382),(62,412)],fill='#817963')
    bits=rng.integers(0,2,(14,14))
    for i in range(14):
        for j in range(14):
            if bits[i,j] or i==0 or j==13:
                draw.rectangle((344+i*5,344+j*5,348+i*5,348+j*5),fill='#968e81')
    return m.material('C1 nickel IHS','ffffff',.688,.404,albedo=img,
                      normal=normal_texture(brushed,.613,False),normal_scale=.392)


def c1_socket(pcb):
    x,z=CPU_X-MB_X,CPU_Z-MB_Z
    p=pcb.p.sub((x,0,z))
    m=p.file
    pcb.mark(x,z,6.846,6.817)
    bevelrect(p,m('abs'),(0,.327,0),(6.095,.629,5.936),.329,.116,steps=4)
    bevelrect(p,m('ink'),(0,.672,0),(5.634,.371,5.487),.213,.081,steps=4)
    # Processor substrate and a stepped, machined heat spreader.
    bevelrect(p,m('mask'),(0,.947,0),(4.998,.314,4.964),.134,.048)
    for side in (-1,1):
        for j in range(11):
            v=(j-5)*.389
            p.box(m('brass'),(v,1.109,side*2.392),(.124,.023,.087))
            p.box(m('brass'),(side*2.396,1.109,v),(.087,.023,.124))
    bevelrect(p,m('housing'),(0,1.232,0),(4.566,.258,4.542),.132,.069)
    bevelrect(p,m('nickel'),(0,1.573,0),(4.26,.476,4.26),.166,.066,heat_spreader(m),steps=7)
    # Locking frame, floating hinge, latch and tension lever.
    frame=round_rect(6.246,6.036,.469,5)
    opening=round_rect(5.179,5.097,.272,5)
    p.extrude(m('housing'),frame,.889,1.156,[opening],smooth=True)
    for sign in [-1,1]:
        q=p.sub((2.674*sign,0,0))
        q.box(m('housing'),(0,.941,0),(.847,.183,1.357),.06)
        q.box(m('screw'),(0,1.246,0),(.652,.226,1.198),.079)
        q.box(m('rail'),(-sign*.179,1.345,0),(.273,.028,.781),.011)
        for j in [-1,1]:
            q.cyl(m('rail'),(0,1.167,2.519*j),.184,.051,14,.018)
            screw(q,0,1.289,2.519*j,.136,'screw','hex',count=12)
        p.cyl(m('bracket'),(1.853*sign,1.198,-3.071),.209,1.454,18,.038,ACROSS)
    p.cyl(m('screw'),(0,1.201,-3.073),.123,5.391,16,.043,ACROSS)
    cable(p,'nickel',[(2.421,1.192,-3.066),(3.074,1.201,-2.973),
          (3.328,1.207,-2.366),(3.294,1.345,-.863),(3.292,1.152,1.325),
          (3.186,.943,2.302),(3.114,.931,3.024),(2.806,1.031,3.413),
          (1.587,1.218,3.391)],.104,4,10)
    p.box(m('screw'),(3.116,1.167,2.532),(.697,.209,.419),.074)
    p.cyl(m('bracket'),(1.933,1.164,3.412),.162,.871,16,.06,ACROSS)
    # Four screwed supports remain in the board when the cooler lifts.
    for sx,sz in POSTS:
        pcb.hole(sx-MB_X,sz-MB_Z,.151,.461)
        standoff(m.part('Inside'),sx,sz,1.075,2.883,.341,'rail')
        standoff(m.part('Inside'),sx,sz,3.028,4.028,.468,'housing',.198)
        taper(m.part('Inside'),'bracket',(sx,3.977,sz),[(.18,-.15),(.181,.056),(.297,.118),
              (.341,.089),(.343,-.051)],18)


def c1_paste(m):
    """Two distinct deposits. The old material has a dry, separated imprint."""
    from shapely import voronoi_polygons
    from shapely.geometry import MultiPoint,Point
    p=m.part('OldPaste').sub((CPU_X,4.82,CPU_Z),ry(-.092))
    rng=np.random.default_rng(7601)
    # Rounded spread with asymmetric squeegee edges and separate little flecks.
    a=np.arange(164)*2*pi/164
    edge=np.clip(gaussian_filter1d(rng.normal(0,.163,len(a)),1.36,mode='wrap'),-.186,.106)
    def spread(c):
        return np.sign(c)*np.abs(c)**.64*(1.626+edge)
    outline=Polygon(np.column_stack((spread(np.cos(a)),spread(np.sin(a)))))
    for j in range(28):
        x,z=outline.exterior.interpolate(j/28,normalized=True).coords[0]
        if j%3==1:
            outline=outline.difference(Point(x,z).buffer(rng.uniform(.081,.297),quad_segs=4))
        else:
            outline=outline.union(Point(x,z).buffer(rng.uniform(.096,.229),quad_segs=4))
    for j in range(9):
        x,z=rng.uniform(-1.391,1.369,2)
        outline=outline.difference(Point(x,z).buffer(rng.uniform(.044,.158),quad_segs=3))
    pattern=mask_noise((256,256),652,1.215)
    powder=mask_noise((256,256),653,.638)
    humps=mask_noise((256,256),659,8)
    value=pattern*16+powder*9+humps*174.
    base=image_bytes(np.array([123,120,121])+value[:,:,None])
    mat=m.material('Grove dry compound','ffffff',.147,.843,albedo=base,
            normal=normal_texture(pattern*1.381+powder*.941+humps*19.),normal_scale=.847)
    # Hairline separations divide the dry deposit into visible regions.
    grains=voronoi_polygons(MultiPoint(rng.uniform(-2.1,2.1,(39,2)))).geoms
    for grain in grains:
        boundary=outline.intersection(grain.buffer(-rng.uniform(.008,.024))).simplify(.016)
        for item in getattr(boundary,'geoms',[boundary]):
            if item.is_empty or item.geom_type!='Polygon' or item.area<.001:continue
            loop=np.asarray(item.exterior.coords)[:-1]
            holes=[np.asarray(s.coords)[:-1] for s in item.interiors]
            p.extrude(mat,loop,.002,rng.uniform(.034,.071),holes,
                      uv=lambda v:plane_uv(v,3.911,3.911),smooth=True)
    for i in range(28):
        u=i*2*pi/28
        x=np.sign(cos(u))*abs(cos(u))**.672*rng.uniform(1.582,1.897)
        z=np.sign(sin(u))*abs(sin(u))**.672*rng.uniform(1.619,1.894)
        p.cyl(mat,(x,.015,z),rng.uniform(.019,.078),.026,7,.011)
    pearl=m.material('Grove fresh compound','c3c4c5',.221,.318,
                     normal=pebbles(128,.158),normal_scale=.221)
    g=m.part('FreshPaste').sub((CPU_X,4.82,CPU_Z))
    taper(g,pearl,(0,0,0),[(0,.002),(.377,.002),(.449,.016),(.452,.038),
              (.419,.073),(.321,.112),(.215,.134),(.121,.142),(.048,.154),(0,.17)],32)


def c1_board(m):
    p=m.part('Inside')
    b=PCB(p,'C1 main',(MB_X,MB_Y,MB_Z),19.864,20.72,'1a452f',60)
    c1_io(b)
    c1_ram(b)
    c1_socket(b)
    for x,z in [(-11.733,-13.709),(-9.275,-13.538),(-.267,-13.647),
                (6.669,-13.562),(-11.59,2.941),(6.666,.431),
                (-11.451,5.596),(6.597,5.578)]:
        b.hole(x-MB_X,z-MB_Z,.151,.358)
        standoff(p,x,z,1.079,2.859,.375,'brass')
        p.cyl(m('housing'),(x,3.046,z),.287,.072,20,.021,inner=.145)
        screw(p,x,3.228,z,.227,'rail','hex',count=14)
    # VRM banks to the side and above the socket, with filter capacitors.
    for x,z,dx,dz,n in [(-8.437,-10.519,0,1.33,7),(-7.11,-11.883,1.374,0,7)]:
        for i in range(n):
            u=x+i*dx-MB_X;v=z+i*dz-MB_Z
            if b.free(u,v,1.144,1.208):
                b.choke(u,v,.989,1.089,.883)
                for s in [-1,1]:
                    x1=u+(s*.229 if dz else 0)+(-.867 if dz else 0)
                    z1=v+(s*.226 if dx else 0)+(-.867 if dx else 0)
                    if b.free(x1,z1,.497,.237):b.passive(x1,z1,.344,flip=bool(dx))
    for x,z,n,dx,dz in [(-9.641,-10.47,5,0,1.217),(-9.519,-1.137,3,0,1.342),
                       (-7.612,-13.387,7,1.277,0),(6.443,-12.048,3,0,1.216),
                       (6.454,-2.612,2,0,1.16)]:
        for i in range(n):
            u=x+i*dx-MB_X;v=z+i*dz-MB_Z
            if b.free(u,v,.852,.852):b.capacitor(u,v,.398,1.094)
    # Two board-level controllers, a clock, a bank of cache and converters.
    for x,z,w,d,n in [(-6.715,2.475,2.324,1.747,13),(-10.011,3.054,1.122,1.287,7),
            (-8.555,.763,1.131,1.306,5),(-3.301,1.418,1.079,1.292,6),
            (-.791,2.418,1.304,1.383,6),(1.512,3.498,.981,.656,4),
            (-9.984,-12.936,.653,.931,4),(1.918,-12.656,.752,.817,4),
            (6.351,-9.861,.635,.756,3),(6.333,3.004,.626,.652,4)]:
        u=x-MB_X;v=z-MB_Z
        if b.free(u,v,w+.322,d+.334):
            b.chip(u,v,w,d,.322,n,True,'C1  PCH' if n>10 else '')
    b.word(-6.711-MB_X,3.831-MB_Z,'GROVE   C1   /   REV  B',.211)
    b.word(-7.714-MB_X,-.21-MB_Z,'VRM  01',.159)
    # Keyed 18-pin ATX socket on the right, separate from the repairable plug.
    at=(6.584,3.982,-6.481)
    q=p.sub(at)
    b.mark(at[0]-MB_X,at[2]-MB_Z,1.199,4.011)
    q.box(m('abs'),(0,-.321,0),(1.21,1.292,4.137),.061)
    q.box(m('graphite'),(0,.751,0),(1.117,.857,3.972),.048)
    q.box(m('bracket'),(.601,.237,0),(.152,1.084,1.164),.043)
    for j in range(9):
        for side in [-1,1]:
            q.box(m('ink'),(.238*side,1.198,(j-4)*.436),(.398,.161,.394),.022)
            q.box(m('solder'),(.638*side,-.914,(j-4)*.436),(.191,.125,.198),.016)
    # A short PCIe connector and folded riser. The overlying graphics card
    # leaves the fan header and board edge legend exposed for the repair.
    b.mark(-2.713-MB_X,4.978-MB_Z,13.883,.857)
    p.box(m('ink'),(-2.713,3.606,4.978),(13.883,1.197,.856),.054)
    p.box(m('abs'),(-2.713,4.218,4.978),(13.143,.169,.711),.042)
    p.box(m('mask'),(-2.713,4.917,4.978),(12.939,1.433,.143),.043)
    for j in range(58):
        x=-8.712+j*.201+(.337 if j>14 else 0)
        p.box(m('brass'),(x,4.496,4.899),(.107,.561,.015))
    p.box(m('ivory'),(4.19,3.959,4.978),(.626,.729,.694),.066)
    fan_socket(p,(4.64,3.87,1.49),MB_Y,runs=4)
    b.mark(4.767-MB_X,1.49-MB_Z,1.911,1.796)
    b.word(4.72-MB_X,2.793-MB_Z,'CPU_FAN',.249)
    b.word(-2.649-MB_X,3.954-MB_Z,'PCI-E  x8',.191)
    b.populate([(-9.533,-10.211,9.611,-6.781),(-9.565,-6.761,-4.076,6.301),
                (3.216,-7.611,9.712,6.211),(-7.908,-6.003,6.717,5.437),
                (-9.689,3.223,9.747,9.108)],2.117,349)
    b.complete(thick=.162,r=.353)
    c1_paste(m)


def c1_cooler(m):
    p=m.part('Cooler')
    q=p.sub((CPU_X,0,CPU_Z))
    bevelrect(q,m('nickel'),(0,5.052,0),(4.899,.441,4.814),.382,.104)
    bevelrect(q,m('copper'),(0,5.381,0),(5.161,.442,4.931),.312,.079)
    bevelrect(q,m('bracket'),(0,5.647,0),(5.311,.227,4.964),.311,.047)
    # A low-profile downdraft heat sink. Six U-shaped, plated pipes travel
    # from the cold plate, curl over the front and pass through the fin bank.
    for sx in [-1,1]:
        for j in range(3):
            u=(.387+j*.654)*sx
            x=(.842+j*1.207)*sx
            z=7.066-j*.231
            y=8.591+.332*j
            path=[(u,5.392,-2.286),(u,5.392,.967),(u,5.362,3.714),
                  (u,5.635,z-.91),(u+(x-u)*.338,6.349,z),
                  (u+(x-u)*.824,7.718,z-.114),(x,y,5.503),
                  (x,y,2.538),(x,y,-3.818),(x,y,-5.426)]
            cable(q,'nickel',path,.267,5,12)
            taper(q,'nickel',(x,y,-5.435),[(.265,-.04),(.258,.14),(.212,.217),
                   (.128,.281),(.117,.346),(0,.372)],16,rx(-Q))
        for sz in [-1,1]:
            # Base corner struts carry the spring load back to the cold plate.
            x,z=4.23*sx,4.23*sz
            g=q.sub((x,0,z))
            q.box(m('bracket'),(x*.705,5.384,z*.705),(4.211,.317,.859),.083,
                  ry(-sx*sz*pi*.25))
            # The four captive feet support the parked cooler, leaving the
            # loose lead above the mat and the screw tips flush with the feet.
            g.cyl(m('bracket'),(0,5.1315,0),.653,2.133,18,.058,inner=.32)
            g.cyl(m('housing'),(0,7.663,0),.393,3.686,18,.032,inner=.247)
            g.cyl(m('fan'),(0,10.383,0),.539,2.138,18,.074,inner=.274)
    # Staggered, individual rolled aluminium plates. Notches at the corners
    # leave the four mounting posts clear, down to the board.
    for j in range(49):
        z=(j-24)*.209
        width=7.343 if abs(z)>3.619 else 10.477
        top=10.274-((j%3)*.037)
        q.box(m('housing'),(0,(top+6.16)*.5,z),(width,top-6.16,.064),.017)
        for sign in [-1,1]:
            q.box(m('nickel'),(sign*width*.471,top+.027,z),(.411,.063,.082),.014)
    for sign in [-1,1]:
        q.box(m('nickel'),(sign*4.836,9.947,0),(.119,.324,7.199),.046)
        q.box(m('rail'),(0,10.171,sign*4.353),(7.161,.196,.223),.061)
    # Square fan shell with open inlet, four real post holes and a turned lip.
    radial=4.893
    hole=circle(0,0,radial,68)
    holes=[circle(4.23*sx,4.23*sz,.523,16) for sx in [-1,1] for sz in [-1,1]]
    q.extrude(m('fan'),round_rect(10.491,10.491,.661,7),10.479,13.228,[hole,*holes],smooth=True)
    q.lathe(m('fan'),(0,0,0),[(4.981,10.414),(5.127,10.467),(5.193,10.636),
        (5.174,13.176),(5.116,13.314),(5.032,13.377),(4.918,13.392),(4.843,13.333),
        (4.789,13.243),(4.776,13.067),(4.821,10.627),(4.903,10.467),(4.981,10.414)],68,smooth=True)
    q.cyl(m('ink'),(0,10.719,0),1.728,.393,28,.057)
    for j in range(4):
        g=q.sub((0,0,0),ry(j*Q+.776))
        g.box(m('abs'),(3.034,10.618,0),(3.866,.248,.514),.069)
        for side in (-1,1):
            g.box(m('graphite'),(5.719,13.244,.791*side),(.951,.101,.139),.047)
    for j,(x,z) in enumerate(POSTS):
        g=p.sub((x,0,z))
        g.cyl(m('ink'),(0,12.591,0),.652,1.599,24,.098,inner=.411)
        g.cyl(m('bracket'),(0,13.013,0),.458,.314,20,.044,inner=.273)
        g.cyl(m('rail'),(0,12.619,0),.309,.691,20,.021,inner=.228)
        s=m.part('Screw'+str(j)).sub((x,0,z))
        s.cyl(m('screw'),(0,8.548,0),.181,9.468,12,.017)
        a=np.linspace(0,2*pi*9,103)
        s.cable(m('screw'),np.column_stack((.244*np.cos(a),np.linspace(9.342,12.833,len(a)),
                                          .244*np.sin(a))),.046,5)
        s.cyl(m('housing'),(0,13.181,0),.432,.113,18,.026)
        screw(s,0,13.49,0,.423,'nickel','cross',count=24)
    rotor=m.part('Rotor').sub((CPU_X,10.963,CPU_Z))
    impeller(rotor,4.702,8,2.266)
    # Cable emerges from the outside of the shell. It bends past the lower
    # DIMM latch and terminates at an exposed four-pin board socket.
    for name,loose in [('Lead',False),('LooseLead',True)]:
        wire=m.part(name)
        pos=(3.11,4.36,1.63) if loose else (4.64,3.87,1.49)
        fan_plug(wire,pos,4,loose)
        for i,k in enumerate(['blue','ochre','red','wire']):
            dx=(i-1.5)*.172
            dz=(i-1.5)*.286
            path=[(2.337+dx,11.747,-1.649),(2.625+dx,11.161,-.927),
                  (2.682+dx,8.973,-.323),(2.619+dx,6.923,.341)]
            if loose:
                path.extend([(2.087+dx,5.874,1.007+dz*.53),
                    (1.929,4.859,1.512+dz),(pos[0]-.499,pos[1],pos[2]+dz-.084)])
            else:
                path.extend([(2.738+dx,5.137,1.046+dz*.453),
                    (3.214,4.021,1.466+dz),(pos[0]-.493,pos[1],pos[2]+dz)])
            cable(wire,k,path,.083,5,8)
        # Woven jacket over the descending parallel run.
        cable(wire,'braid',[(2.411,11.701,-1.562),(2.636,11.152,-.911),
              (2.683,8.958,-.315),(2.611,6.974,.325)],.349,7,12)
        for y,z in [(10.719,-.738),(7.247,.238)]:
            wire.cyl(m('rubber'),(2.658,y,z),.381,.277,14,.047,rx(-.284))


def c1_graphics(m):
    p=m.part('Inside')
    # Small dual-fan card on a right-angle riser. Mounted below the socket so
    # the CPU fan header can still be serviced without disturbing the card.
    x,z=-2.5315,8.558
    g=p.sub((x,0,z))
    bevelrect(g,m('mask'),(0,6.192,0),(18.296,.239,7.896),.241,.042)
    bevelrect(g,m('graphite'),(0,5.904,0),(18.156,.339,7.715),.329,.086)
    for j in range(14):
        g.box(m('solder'),((j-7)*.216,6.269,-3.933),(.156,.153,.183))
    for s in [-1,1]:
        bevelrect(g,m('chip'),(s*3.298,6.641,0),(4.816,.619,4.831),.276,.091)
        bevelrect(g,m('copper'),(s*3.298,7.003,0),(5.371,.199,5.344),.249,.051)
        for j in range(3):
            g.box(m('ferrite'),(s*6.866,6.955,(j-1)*2.139),(1.379,1.233,1.192),.091)
        for t in [-1,1]:
            g.cyl(m('bracket'),(s*7.951,9.117,t*3.079),.231,5.646,14,.031)
        for j in range(2):
            a=(1.857+j*.764)*s
            path=[(-7.451,8.088,a),(-5.36,7.493,a),(-1.403,7.521,a),(.71,8.491,a),
                  (4.29,8.517,a),(7.683,8.156,a)]
            cable(g,'nickel',path,.224,3,8)
    bevelrect(g,m('bracket'),(0,7.963,0),(17.128,.22,6.527),.294,.079)
    for i in range(55):
        u=(i-27)*.302
        d=6.618 if abs(u)<7.368 else 5.661
        g.box(m('rail'),(u,9.54,0),(.061,3.327,d),.0)
        g.box(m('housing'),(u,11.257,0),(.067,.141,d-.096),.0)
    # Rear card I/O aligns with the three HDMI fittings on the -X case wall.
    io=p.sub((-11.948,0,8.61))
    io.box(m('rail'),(.121,10.327,0),(.193,11.373,7.484),.071)
    io.box(m('housing'),(.361,16.037,0),(.721,.194,7.698),.063)
    for j in [-1,1]:
        screw(io,.362,16.257,j*3.22,.223,'housing')
        for i in range(11):
            io.box(m('deep'),(.231,6.289+i*.764,j*2.078),(.042,.283,1.389),.026)
    for h in [7.3,9.6,11.9]:
        io.box(m('housing'),(.386,h,0),(.983,.882,1.923),.053)
        io.box(m('bracket'),(.878,h,0),(.138,.799,1.931),.041)
    # Raised edges and vent windows in the injection-moulded shroud.
    centers=[-4.4525,4.4525]
    body=np.asarray([(-8.989,-2.691),(-7.891,-3.714),(-1.273,-3.714),
        (0.,-3.158),(1.273,-3.714),(7.891,-3.714),(8.989,-2.691),
        (8.989,2.697),(7.898,3.819),(1.374,3.819),(0,3.179),
        (-1.374,3.819),(-7.898,3.819),(-8.989,2.697)])
    holes=[circle(u,0,3.548,60) for u in centers]
    g.extrude(m('graphite'),body,11.794,14.679,holes)
    g.extrude(m('fan'),body*np.array([.999,.999]),14.683,14.936,holes)
    for sign in [-1,1]:
        for t in [-1,1]:
            q=g.sub((sign*8.106,0,t*2.786))
            q.cyl(m('ink'),(0,14.954,0),.279,.082,18,.027)
            screw(q,0,15.037,0,.197,'rail',slot='torx',count=14)
            # Angular cheek ribs remain outside the circular fan openings.
            outline=np.array([(7.791,1.72),(8.917,1.131),(8.917,1.493),(7.221,2.543)])
            g.extrude(m('bracket'),outline*[sign,t],14.934,15.004)
            outline=np.array([(.013,2.421),(1.319,3.394),(2.639,3.54),
                              (1.969,3.108),(1.199,2.064),(.013,1.327)])
            g.extrude(m('bracket'),outline*[sign,t],14.932,15.054)
    for u in centers:
        fan=g.sub((u,0,0))
        torus(fan,'ink',(0,14.934,0),3.556,.068,54,5)
        fan.cyl(m('bracket'),(0,12.129,0),1.396,1.039,24,.12)
        for j in range(3):
            q=fan.sub(R=ry(j*(2*pi/3)+.233))
            q.box(m('ink'),(2.017,12.064,0),(3.236,.247,.331),.04)
        impeller(fan.sub((0,12.464,0)),3.389,8,2.154,small=True)
    g.box(m('housing'),(0,11.741,-3.513),(16.956,.172,.286),.036)
    g.box(m('ink'),(9.013,8.799,.091),(.648,2.486,1.631),.093)
    g.box(m('abs'),(9.361,8.798,.094),(.391,2.373,1.476),.053)
    for x0 in [-10.857,5.873]:
        for z0 in [5.542,11.693]:
            standoff(p,x0,z0,3.129 if z0<6. else 1.069,5.889,.302,'bracket')


def cable_bundle(p,path,r=.163,spread=.313,count=7,straps=None):
    """Individually sleeved conductors, transported cross-section and fabric ties."""
    m=p.file
    curve=spline(path,5)
    tangent=unit(np.gradient(curve,axis=0))
    basis=align_y(tangent[0])[:,0]
    sides=[];up=[]
    for t in tangent:
        u=unit(np.cross(t,basis))
        basis=unit(np.cross(u,t))
        sides.append(basis)
        up.append(u)
    side=np.array(sides);up=np.array(up)
    for j in range(count):
        angle=(j-1)*2*pi/(count-1)+np.linspace(.177,.643,len(curve))
        v=side*np.cos(angle)[:,None]+up*np.sin(angle)[:,None]
        p.cable(m('braid' if j%4 else 'wire'),curve+v*(spread if j else 0.),r,7)
    for ratio in straps or []:
        i=int((len(curve)-1)*ratio)
        g=p.sub(curve[i],align_y(tangent[i]))
        g.cyl(m('fabric'),(0,0,0),r+spread+.088,.743,20,.062,inner=r+spread-.119)
        for v in [-1,1]:
            g.cyl(m('rubber'),(0,.331*v,0),r+spread+.102,.082,20,.018,
                  inner=r+spread+.055)


def c1_power(m):
    p=m.part('Inside')
    g=p.sub((9.947,0,5.724))
    # Tall, perforated PSU cover. Viewed through the actual cutouts are a
    # yellow transformer, copper choke, bus capacitors and cooling plates.
    w,d=3.714,13.621
    shell_ring(g,'graphite',(0,0,0),w,d,.331,.153,1.551,18.587)
    bevelrect(g,m('ink'),(0,8.437,0),(w-.216,13.967,d-.231),.334,.106)
    holes=[]
    for j in range(24):
        for i in range(5+j%2):
            x=(i-(4+j%2)*.5)*.531
            z=(j-11.5)*.436
            holes.append(circle(x,z,.206,10))
    g.extrude(m('bracket'),round_rect(w,d,.315,5),18.575,18.727,holes)
    for side in [-1,1]:
        for t in [-1,1]:
            g.cyl(m('ink'),(1.267*side,18.733,t*6.118),.334,.057,18,.024)
            screw(g,1.267*side,18.899,t*6.118,.237,'screw','hex',count=16)
    for sign in (-1,1):
        g.box(m('graphite'),(sign*1.427,15.914,0),(.243,.746,11.959),.067)
    g.box(m('ink'),(0,16.136,-2.608),(2.902,1.263,4.367),.166)
    g.box(m('ochre'),(0,17.192,-2.608),(2.166,1.486,3.198),.177)
    for v in [-1,1]:
        g.box(m('abs'),(0,17.652,-2.608+1.554*v),(2.514,.457,.363),.094)
        g.box(m('jack'),(0,17.921,-2.608+.779*v),(2.106,.062,.102),.021)
        g.cyl(m('abs'),(.717*v,16.344,.067),.539,1.799,18,.042)
        g.cyl(m('bracket'),(.717*v,17.285,.067),.483,.117,18,.041)
    for j in range(10):
        g.box(m('rail'),(0,16.463,3.971+j*.173),(2.446,1.921,.053))
    g.cyl(m('ferrite'),(0,16.908,2.248),1.201,1.491,24,.148,inner=.497)
    loop=np.arange(24*8+1)*2*pi/(24*8)
    rho=.863+.421*np.cos(loop*24)
    g.cable(m('copper'),np.column_stack((rho*np.cos(loop),16.994+.835*np.sin(loop*24),
                                          2.248+rho*np.sin(loop))),.094,6)
    # Higher cable run follows the right sidewall into the ATX plug. Straps
    # are aligned to the route tangent, visibly looping around all the wires.
    g.box(m('abs'),(.267,15.718,-6.831),(2.483,2.039,.588),.153)
    cable_bundle(p,[(10.234,15.671,-1.346),(10.314,15.844,-3.738),
                   (10.249,16.084,-6.658),(9.973,15.119,-8.379),
                   (8.867,13.896,-9.233),(7.318,11.783,-8.648),
                   (6.973,9.872,-7.38),(6.599,7.666,-6.454),
                   (6.581,5.176,-6.477)],.245,.625,9,[.117,.687])
    for side in (-1,1):
        q=p.sub((6.581,.0,-6.477))
        for j in range(9):
            u=(j-4)
            path=[(.228*side,5.213,.436*u),(.257*side,5.736,.419*u),
                  (.266*side,6.059,.296*u),(.301*side,6.741,.107*u)]
            cable(q,'wire',path,.128,3,6)
    cable_bundle(p,[(11.619,13.632,-1.113),(11.433,13.573,-4.734),
                   (11.131,11.473,-10.561),(10.784,8.178,-12.043),
                   (10.32,4.863,-12.912),(8.051,2.491,-12.441),
                   (7.886,1.954,-10.926)],.142,.276,7,[.129,.672])
    # Thick graphics power feed runs through the narrow gap between both
    # housings and bends out of sight below the expansion card.
    g.box(m('abs'),(-1.856,6.321,-2.057),(.371,1.821,1.834),.119)
    cable_bundle(p,[(8.126,6.312,3.647),(7.502,6.421,3.673),
                (7.268,7.516,4.632),(7.306,8.928,6.491),
                (7.302,9.131,7.932),(6.923,8.821,8.661)],.173,.327,7,[.426,.821])
    # Additional loom follows the rear opening to the front power board.
    cable_bundle(p,[(10.652,7.224,-1.114),(10.552,7.318,-3.964),
                 (10.926,6.483,-6.631),(10.691,5.44,-10.016),
                 (9.114,3.22,-10.649),(8.772,1.347,-9.348)],.193,.383,7,[.187,.821])
    cable_bundle(p,[(8.932,2.147,9.096),(7.583,2.926,10.078),
                (7.317,4.817,11.945),(7.515,6.716,12.668),
                (8.134,7.421,12.976),(10.616,7.989,12.964),
                (11.977,8.104,12.331)],.122,.237,7,[.393,.796])


def pc():
    m=Electronics('pc')
    c1_frame(m)
    c1_board(m)
    c1_cooler(m)
    c1_graphics(m)
    c1_power(m)
    m.finish()


# Lumen T22 portable television. The flat back of the LCD sits at y=1.597.
# Its shallow stamped carrier and all closed connectors fit under y=2.38.
TOP_Y=1.93
ZIF=((11.06,-3.46),(.29,11.438))
PANEL_W=48.744
PANEL_D=28.542


def tin_surface(m):
    # Repeatable zinc finish with fine roll lines, dull islands and hairlines.
    w,h=1152,684
    rng=np.random.default_rng(6481)
    speck=rng.normal(0.,1.,(h,w)).astype('f4')
    grain=mask_noise((w,h),787,(.641,12.7))
    cloud=mask_noise((w,h),788,7.4)
    roughgrain=mask_noise((w,h),790,1.712)
    stains=mask_noise((w,h),792,33.8)
    marks=Image.new('L',(w,h),127)
    pen=ImageDraw.Draw(marks)
    for i in range(814):
        x,z=rng.uniform(-3,w),rng.uniform(-4,h)
        l=rng.uniform(1.183,9.16)
        a=rng.normal(-.59,.961)
        if i%7==1:l*=2.873
        pen.line([(x,z),(x+cos(a)*l,z+sin(a)*l)],fill=int(rng.uniform(21,218)))
    scratches=(np.asarray(marks,dtype='f4')-127)/127
    value=speck*3.269+grain*14.36+cloud*69.+roughgrain*12.38+stains*211.+scratches*23.
    img=image_bytes(value[:,:,None]+np.array([181,179,176]))
    height=grain*.661+speck*.062+cloud*6.23+roughgrain*.314+scratches*.83
    norm=normal_texture(height,.764,False)
    rough=135.+grain*28+roughgrain*19+stains*115.+scratches*42.
    orm=image_bytes(np.dstack((np.full_like(rough,255),rough,np.full_like(rough,193))))
    return m.material('T22 formed zinc tray','ffffff',1.,1.,albedo=img,
        normal=norm,orm=orm,normal_scale=.557,quality=96)


def positive_path(q):
    pts=np.asarray(q)
    a=np.sum(pts[:,0]*np.roll(pts[:,1],-1)-pts[:,1]*np.roll(pts[:,0],-1))
    return pts if a>0 else pts[::-1]


def tv_pressed(p,mat,shape,outer=.375,height=.217):
    """Emboss a positive narrow rib with a doubly rolled, burnished edge."""
    q=positive_path(shape)
    rim=normal_rim(q)
    rings=[];values=[]
    for t,k,v in [(0,0,.643),(.14,.016,.71),(.29,.107,.79),(.393,.27,.86),
                  (.481,.553,.913),(.551,.796,.947),(.687,.908,.993),
                  (.832,.989,1.),(1.,1.,1.)]:
        pts=q-outer*t*rim
        rings.append(lift(pts,1.657+k*height))
        values.append(v)
    map_uv=lambda v:plane_uv(v,PANEL_W,PANEL_D)
    sweep(p,mat,rings,uv=map_uv,shading=values)
    face(p,mat,pts,1.657+height,uv=map_uv)


def stamp_curve(p,mat,path,r=.889,b=.449):
    # Cut an embossing die along a smooth spline and remove small coplanar
    # bends before making a rolled profile with constant vertex order.
    curve=spline(path,5)
    shape=LineString(curve).buffer(r,quad_segs=8,cap_style='round',join_style='round')
    shape=shape.simplify(.031)
    tv_pressed(p,mat,np.asarray(shape.exterior.coords)[:-1],b)


def t22_sheet(m):
    p=m.part('Inside')
    mat=tin_surface(m)
    cuts=[]
    for x in [-23.48,23.48]:
        for z in [-13.71,13.71]:
            cuts.append((x,z))
    from shapely.geometry import Point
    shape=Polygon(round_rect(PANEL_W,PANEL_D,.837,10))
    for x,z in cuts:shape=shape.difference(Point(x,z).buffer(.656,quad_segs=8))
    for sign in [-1,1]:
        for x in [-20.346,-14.249,.177,11.64,20.31]:
            shape=shape.difference(polygon_box(x-.877,sign*13.959,x+.877,sign*14.491))
        for z in [-10.25,-6.099,5.688,9.873]:
            shape=shape.difference(polygon_box(sign*24.61,z-.73,sign*23.929,z+.73))
    p.extrude(mat,np.asarray(shape.exterior.coords)[:-1],1.603,1.661,
              smooth=True,uv=lambda v:plane_uv(v,PANEL_W,PANEL_D))
    # Folded lip and locking tabs around the edge of the display panel.
    shell_ring(p,'bracket',(0,0,0),48.996,29.083,.807,.147,1.603,1.886,n=8)
    for sign in [-1,1]:
        for x in [-20.346,-14.249,.177,11.64,20.31]:
            p.box(m('abs'),(x,1.771,sign*14.171),(1.494,.271,.729),.079)
            p.box(m('graphite'),(x,1.928,sign*14.068),(1.511,.151,.503),.054)
        for z in [-10.25,-6.099,5.688,9.873]:
            p.box(m('abs'),(sign*24.146,1.777,z),(.641,.269,1.268),.071)
            p.box(m('graphite'),(sign*24.161,1.939,z),(.686,.109,1.046),.042)
    # Formed stiffness channels leave flat clearances for speaker enclosures,
    # screw heads, both circuit boards and the two groups of retaining clips.
    stamp_curve(p,mat,[(-19.973,-11.711),(-17.253,-11.711),(-15.557,-11.392),
        (-14.468,-10.269),(-14.182,-8.491),(-14.183,-4.431),
        (-14.178,1.927),(-14.479,5.053),(-15.911,7.403),(-17.169,8.529),
        (-18.718,8.779),(-20.427,8.789),(-21.461,9.417),(-21.924,11.446)],1.093,.463)
    stamp_curve(p,mat,[(-7.022,-11.831),(-3.606,-11.831),(-1.144,-11.812),
        (.494,-11.471),(1.376,-10.291),(1.433,-8.707),(1.443,-6.166),
        (1.476,-4.207),(1.121,-2.542),(-.329,-1.457),(-2.104,-1.368),
        (-5.732,-1.303),(-8.718,-1.301),(-10.622,-.682),
        (-11.114,.374),(-11.177,2.683),(-11.146,4.605)],1.016,.449)
    tv_pressed(p,mat,np.asarray(round_rect(9.919,3.32,1.363,8))+[-5.927,-6.712],.562)
    tv_pressed(p,mat,np.asarray(round_rect(15.817,2.949,1.358,7))+[-1.738,2.484],.557)
    stamp_curve(p,mat,[(8.348,-2.336),(8.352,.611),(8.237,2.498),
        (7.551,4.173),(7.346,5.531),(7.968,7.652),(9.371,8.973),
        (11.441,9.172),(14.834,9.153),(18.597,9.137),(20.121,9.169)],.883,.428)
    stamp_curve(p,mat,[(16.523,-2.523),(16.559,.138),(16.47,1.672),
        (15.998,3.317),(15.846,4.593),(15.953,5.881)],.671,.337)
    tv_pressed(p,mat,np.asarray(round_rect(.877,8.747,.411,7))+[-18.384,-.109],.231,.127)
    for x,z,r in [(-22.304,-13.541,.471),(-10.681,-13.201,.492),(4.115,-13.403,.478),
            (-17.844,-7.108,.487),(-12.599,-.749,.414),(-10.737,6.221,.43),
            (12.772,6.258,.398),(-22.823,12.377,.479),(22.937,12.411,.452),
            (-13.161,9.737,.246),(6.545,9.718,.294),(-17.372,-5.121,.226)]:
        standoff(p,x,z,1.66,2.061,r,'housing',r*.397)
        torus(p,'screw',(x,2.055,z),r*.724,.061 if r>.4 else .037,18,5)


def t22_speakers(m):
    p=m.part('Inside')
    # Each racetrack loudspeaker has a formed rubber surround and a separate
    # paper diaphragm. The two enclosures mount flush against the zinc tray.
    paper=m.material('T22 fibre diaphragms','3c3430',.044,.67,
              normal=pebbles(192,.517),normal_scale=.631)
    for side in [-1,1]:
        x=21.284*side
        q=p.sub((x,0,-.036))
        bevelrect(q,m('ink'),(0,1.832,0),(4.417,.341,10.414),.497,.131)
        bevelrect(q,m('abs'),(0,2.025,0),(4.297,.299,10.231),.491,.121)
        shell_ring(q,'rail',(0,0,0),4.088,9.996,.463,.078,2.102,2.158,6)
        oval=[]
        for w,d,y in [(3.941,8.86,2.154),(3.866,8.793,2.231),(3.754,8.659,2.299),
                (3.567,8.466,2.309),(3.43,8.317,2.246),(3.329,8.221,2.194)]:
            oval.append(lift(round_rect(w,d,w*.492,10),y))
        sweep(q,m('graphite'),oval,shading=[.53,.659,.926,1.,.836,.611])
        oval=[]
        for w,d,y in [(3.329,8.221,2.198),(3.191,8.096,2.297),(3.089,7.993,2.321),
              (2.921,7.814,2.312),(2.716,7.613,2.218),(2.633,7.516,2.177)]:
            oval.append(lift(round_rect(w,d,w*.491,10),y))
        sweep(q,m('rubber'),oval,shading=[.693,.994,1.,.912,.798,.575])
        oval=[]
        for w,d,y in [(2.659,7.541,2.191),(2.608,7.49,2.213),(2.001,6.386,2.207),
                (1.816,4.091,2.198),(1.693,1.718,2.193)]:
            oval.append(lift(round_rect(w,d,w*.491,10),y))
        sweep(q,paper,oval,shading=[.518,.98,1.,.936,.652])
        torus(q,'ink',(0,2.204,0),.837,.061,28,7)
        taper(q,paper,(0,2.183,0),[(.817,0),(.791,.045),(.674,.083),
              (.539,.118),(.324,.141),(.161,.152),(0,.154)],28)
        for sx in [-1,1]:
            for sz in [-1,1]:
                x,z=sx*1.653,sz*4.563
                q.cyl(m('rubber'),(x,2.163,z),.364,.121,18,.046,inner=.191)
                q.cyl(m('housing'),(x,2.211,z),.271,.057,16,.023,inner=.145)
                screw(q,x,2.349,z,.224,'screw',count=16)
        q.box(m('ink'),(0,1.935,5.172),(.759,.347,.427),.073)
        for sz in [-1,1]:
            q.cyl(m('rubber'),(.106*sz,1.957,5.414),.106,.212,12,.024,FLAT)


def twisted_pair(p,path,twists,r=.073):
    m=p.file
    points=spline(path,7)
    length=np.cumsum(np.r_[0.,np.linalg.norm(np.diff(points,axis=0),axis=1)])
    n=twists*10+1
    s=np.linspace(0,length[-1],n)
    path=CubicSpline(length,points,axis=0)(s)
    tangent=unit(np.gradient(path,axis=0))
    side=unit(np.cross(tangent,Y))
    up=unit(np.cross(side,tangent))
    a=np.linspace(.144,2*pi*twists+.144,n)
    places=(side*np.cos(a)[:,None]+up*np.sin(a)[:,None])*r*1.041
    p.cable(m('wire'),path-places,r,6)
    p.cable(m('red'),path+places,r,6)


def t22_wires(m):
    p=m.part('Inside')
    # The long left loom passes below the flex. Its three black adhesive
    # retainer tabs remain fixed during ribbon service.
    twisted_pair(p,[(-21.284,1.965,5.324),(-21.213,1.963,5.868),
             (-20.724,1.967,6.514),(-19.735,1.969,6.923),(-16.638,1.966,7.009),
             (-13.89,1.968,6.887),(-9.735,1.942,6.913),(-6.729,1.965,6.896),
             (-4.121,1.912,6.607),(-1.431,1.91,6.542),(.937,1.932,6.519),
             (2.697,1.948,6.351),(3.642,1.971,5.887),(4.068,1.988,4.989),
             (4.155,2.03,3.311),(4.146,2.03,1.384),(4.128,2.026,-1.713),
             (4.038,1.99,-4.178),(4.266,2.039,-5.203),(5.624,2.069,-5.552)],
             22,.081)
    twisted_pair(p,[(21.284,1.966,5.336),(21.166,1.944,5.897),
             (20.669,1.956,6.526),(19.508,1.956,6.923),(17.591,1.974,6.969),
             (15.589,1.984,6.918),(13.067,1.963,6.991),(11.132,1.969,6.962),
             (9.846,1.987,6.419),(9.718,1.937,5.757),(10.824,1.924,5.396),
             (13.776,1.968,5.533),(16.438,1.973,5.567),(17.577,1.969,5.161),
             (17.892,1.976,4.009),(17.87,1.987,1.391),(17.821,2.021,-.724),
             (17.748,2.078,-3.747)],17,.077)
    # Pressed fabric ties wrap over the cable pair. Adjacent edges taper
    # back to the plate instead of hovering at the height of the wires.
    for x,y,z,angle,w,d in [(-16.724,1.668,6.98,.019,1.346,3.142),
         (-6.895,1.669,6.89,-.037,1.362,2.908),(4.128,1.797,-.636,Q,1.671,1.766),
         (16.857,1.734,6.276,.023,1.423,3.774),(17.871,1.672,.343,Q,.671,1.334)]:
        g=p.sub((x,y,z),ry(angle))
        rise=2.225-y
        half=.282 if d>3.6 else .128
        profile=[(-d*.5,.017),(-d*.413,.043),(-d*(half+.083),rise*.753),(-d*half,rise*.994),
             (0,rise),(d*half,rise*.994),(d*(half+.083),rise*.733),(d*.413,.04),(d*.5,.016)]
        profile+=[(u,v-.051) for u,v in reversed(profile)]
        g.sub((0,0,0),rz(-Q)@ry(-Q)).extrude(m('fabric'),profile,-w*.5,w*.5,smooth=True)


def television_io(p,x,z,kind):
    """Low-profile shield cans and original side-facing board-edge ports."""
    m=p.file
    q=p.sub((x,TOP_Y,z))
    if kind=='dc':
        bevelrect(q,m('ink'),(0,.189,0),(1.934,.374,2.079),.158,.067,steps=4)
        q.cyl(m('bracket'),(0,.382,-.166),.619,.071,24,.019,inner=.49)
        q.cyl(m('deep'),(0,.374,-.166),.509,.054,24,.013)
        q.cyl(m('brass'),(0,.406,-.166),.086,.045,12,.013)
        for sign in [-1,1]:
            q.box(m('solder'),(sign*.958,.084,.377),(.281,.107,.382),.021)
        return
    w=2.561 if kind=='hdmi' else 1.853
    d=1.682
    bevelrect(q,m('bracket'),(0,.201,0),(w,.337,d),.122,.073,steps=4)
    q.box(m('housing'),(0,.391,.033),(w-.026,.054,d-.143),.023)
    q.box(m('ink'),(0,.148,-.836),(w-.219,.214,.049),.023)
    q.box(m('blue' if kind=='usb' else 'chip'),(0,.137,-.848),(w-.526,.069,.083),.012)
    for side in [-1,1]:
        q.box(m('rail'),(side*w*.307,.423,-.236),(.118,.024,.317),.011)
        q.box(m('solder'),(side*w*.481,.071,.342),(.276,.124,.423),.023)
    for j in range(12 if kind=='hdmi' else 4):
        xx=(j-(5.5 if kind=='hdmi' else 1.5))*(.147 if kind=='hdmi' else .263)
        q.box(m('lead'),(xx,.071,.89),(.064,.112,.261),.012)
    q.box(m('rail'),(0,.428,.479),(w*.642,.023,.084),.009)


def t22_boards(m):
    p=m.part('Inside')
    # Main decoder board, notched at lower right around the loudspeaker.
    x0,z0=13.875,-7.845
    b=PCB(p,'T22 decoder',(x0,TOP_Y,z0),17.65,9.89,'225536',69)
    edge=Polygon(round_rect(17.65,9.89,.351,7))
    notch=Polygon(np.asarray(round_rect(5.613,4.794,.391,7))+[7.426,4.393])
    edge=edge.difference(notch)
    b.reserve(6.799,3.554,4.512,3.221)
    def uv(x,z):return x-x0,z-z0
    def mark(x,z,w,d):b.mark(*uv(x,z),w,d)
    for x,z in [(5.968,-12.124),(5.996,-3.579),(17.552,-6.294),
                (16.688,-3.639),(22.001,-6.637)]:
        b.hole(*uv(x,z),.142,.456)
        standoff(p,x,z,1.666,1.838,.371,'brass',.145)
        if x<21.:
            p.cyl(m('housing'),(x,1.996,z),.318,.057,18,.016,inner=.169)
            screw(p,x,2.119,z,.251,'screw',count=16)
    for x,k in [(14.877,'hdmi'),(18.067,'hdmi'),(21.361,'dc')]:
        z=-11.819 if k=='hdmi' else -11.612
        television_io(p,x,z,k)
        mark(x,z,2.887 if k=='hdmi' else 2.186,2.242)
    # Printed controller, memory packages, regulator controllers and filters.
    for x,z,w,d,n,quad,txt in [(11.388,-7.747,3.081,3.154,25,True,'LUMEN   D22'),
        (15.137,-8.632,2.396,1.171,10,True,''),(15.137,-6.869,2.398,1.161,9,True,''),
        (7.032,-6.749,.754,.824,6,False,''),(8.396,-9.746,.711,.883,6,False,''),
        (8.797,-11.716,.883,.829,5,False,''),(17.656,-8.677,.868,.671,4,False,''),
        (19.819,-6.888,.948,.812,5,False,''),(21.119,-9.093,.916,.634,6,False,''),
        (7.34,-4.128,.721,.814,4,False,''),(15.547,-4.428,1.033,.916,7,True,'')]:
        b.chip(*uv(x,z),w,d,.304,n,quad,txt,low=True)
    for x,z,w,h in [(6.64,-10.343,1.226,.292),(6.684,-8.637,1.042,.289),
                    (8.52,-6.363,.931,.247),(18.819,-9.271,.868,.286)]:
        b.choke(*uv(x,z),w,w*.913,h)
    for x,z in [(7.886,-10.327),(19.923,-9.369),(21.997,-7.936),
            (9.722,-10.921),(14.059,-9.879),(8.03,-8.011)]:
        if b.free(*uv(x,z),.761,.763):b.capacitor(*uv(x,z),.337,.296)
    for j in range(8):
        b.passive(10.219+j*.357-x0,-10.061-z0,.245,True,res=j%3==1)
    for j in range(10):
        b.passive(12.701+j*.232-x0,-5.431-z0,.151,True,res=j%2==1)
    b.word(10.536-x0,-11.837-z0,'LUMEN   T22    /   D',.194)
    b.word(13.972-x0,-3.914-z0,'LVDS',.184)
    # Board connectors for both speaker harnesses.
    for x,z,turn in [(5.438,-5.581,-Q),(17.79,-3.419,0)]:
        c=p.sub((x,TOP_Y,z),ry(turn))
        c.box(m('ivory'),(0,.169,0),(1.473,.347,.833),.064)
        c.box(m('jack'),(0,.316,.027),(1.119,.115,.557),.034)
        for j in range(4):
            c.box(m('ivory'),((j-1.5)*.268,.371,.017),(.204,.076,.557),.021)
            c.box(m('lead'),((j-1.5)*.268,.093,-.464),(.093,.158,.331),.022)
        mark(x,z,1.692 if not turn else 1.066,1.039 if not turn else 1.756)
    mark(11.06,-3.711,5.413,1.486)
    b.populate([(-8.643,-4.769,8.458,1.807),(-8.646,1.423,4.326,4.788)],2.26,231)
    b.complete(shape=np.asarray(edge.exterior.coords)[:-1],thick=.111,r=.343)
    # Full-width panel driver and exposed plated test pads feeding the glass.
    b=PCB(p,'T22 panel',(0,TOP_Y,12.365),41.44,2.69,'235934',58)
    for x in [-19.683,-5.437,8.336,19.878]:
        b.hole(x,.381,.128,.401)
        standoff(p,x,12.746,1.664,1.835,.36,'brass',.128)
        p.cyl(m('housing'),(x,1.995,12.746),.312,.061,18,.014,inner=.151)
        screw(p,x,2.129,12.746,.239,'screw',count=16)
    for x in (-15.661,-11.517,-8.21,4.409,10.711,14.978):
        large=x in (-11.517,14.978)
        b.chip(x,.041,1.29 if large else .942,.932 if large else .788,.297,
               8 if large else 5,quad=True,low=True)
    for x in [-17.922,18.017]:
        b.mark(x,.731,1.52,.438)
        b.p.box(m('gold'),(x,.031,.731),(1.52,.067,.438),.011)
    for j in range(8):
        x=-18.211+j*5.172
        for i in range(18):
            xx=x+(i-8.5)*.158
            b.p.box(m('gold'),(xx,.019,-1.166),(.089,.046,.211))
            b.route([(xx,-1.228),(xx,-.96),(xx+.091,-.803),(xx+.091,-.512)],.031)
    for i in range(31):
        x=.29+(i-15)*.129
        b.land(x,.719,.084,.341)
        b.route([(x,-.397),(x,.276),(x+.053,.352),(x+.053,.721)],.037)
    b.mark(.29,-.764,5.341,1.481)
    b.populate([(-20.41,-.883,20.428,1.143)],2.009,136)
    b.complete(thick=.111,r=.258)


def t22_zif(m,i):
    x,z=ZIF[i]
    axis=ry(i*pi)
    p=m.part('Inside').sub((x,0,z),axis)
    # Shallow static body under the flex, two gold latching pins, a dark
    # opening and the thirty-one contacts visible with the flex removed.
    p.box(m('ivory'),(0,1.998,-.073),(5.067,.122,1.015),.033)
    p.box(m('ink'),(0,2.051,-.132),(3.977,.044,.666),.017)
    p.box(m('jack'),(0,2.092,-.538),(4.721,.29,.16),.043)
    p.box(m('ivory'),(0,2.199,-.489),(4.776,.168,.194),.033)
    for sign in [-1,1]:
        p.box(m('ivory'),(2.396*sign,2.104,-.011),(.286,.361,1.012),.049)
        p.box(m('brass'),(2.598*sign,2.015,-.047),(.244,.17,.936),.037)
        p.box(m('solder'),(2.729*sign,1.991,-.116),(.157,.111,.77),.02)
        p.box(m('ivory'),(2.173*sign,2.101,.336),(.457,.222,.231),.042)
        p.cyl(m('brass'),(2.456*sign,2.179,-.185),.128,.397,12,.024,ACROSS)
    for j in range(31):
        v=(j-15)*.11
        p.box(m('gold'),(v,2.083,-.131),(.072,.042,.604))
        p.box(m('lead'),(v,2.034,-.619),(.062,.164,.233))
        p.box(m('solder'),(v,1.965,-.788),(.081,.071,.293))
    # The opened pose uses the same axle and profile as the locked bar. Its
    # upper tip remains beneath the 2.68 cm open-assembly envelope.
    for opened in [False,True]:
        name=('Open' if opened else 'Latch')+str(i)
        q=m.part(name).sub((x,2.175,z),axis).sub((0,0,-.185),rx(-.851 if opened else 0))
        q.box(m('ivory'),(0,.065,.185),(4.94,.136,.70),.041)
        q.box(m('jack'),(0,.129,.372),(4.269,.036,.092),.011)
        q.box(m('ink'),(0,.048,.514),(3.982,.101,.064),.019)
        for sign in [-1,1]:
            q.box(m('ivory'),(2.206*sign,.07,.231),(.332,.155,.561),.046)
            q.box(m('jack'),(2.163*sign,.153,.256),(.127,.025,.253),.012)
            q.cyl(m('ivory'),(2.307*sign,.018,0),.121,.204,16,.014,ACROSS)
            for j in range(3):
                q.box(m('ivory'),((1.946-j*.103)*sign,.139,.127),(.041,.043,.238),.012)


def flex_surface(m,bad,center_fraction,total):
    # Thirty-one buried copper tracks with rolled bonding lines and a clear
    # polyimide top layer. The texture follows the length of the swept strip.
    w,h=528,1384
    y,x=np.mgrid[:h,:w].astype('f4')
    u=(x+.5)/w
    v=(y+.5)/h
    rng=np.random.default_rng(34650+int(bad))
    # Pin centres have a 1.1 mm pitch. The outer pair is 1.1 mm in from
    # the edge, leaving just enough margin for the insulating coverlay.
    r=(u-.5)*32.
    di=np.abs(r-np.round(r))
    lane=(np.abs(r)<15.394)
    trace=np.clip((.329-di)*24+.567,0.,1.)*lane
    grain=mask_noise((w,h),913,(8.1,.623))
    speck=rng.normal(0,1,(h,w)).astype('f4')
    age=np.sin(v*26.92+u*2.3)*2.46
    clearcoat=grain*16.2+speck*2.3+age
    height=trace*.867+grain*.179+speck*.032
    metal=trace*.31+.277
    rough=.311-trace*.071+grain*.064
    film=np.array([159.,75.,9.],dtype='f4')
    copper=np.array([232.,154.,43.],dtype='f4')
    base=film+(copper-film)*trace[:,:,None]+clearcoat[:,:,None]
    ends=np.minimum(v,1-v)*total
    gold=(ends<.683)&lane&(trace>.487)
    base[gold]=[236.,176.,80.]
    metal[gold]=.733
    rough[gold]=.258
    if bad:
        # A ragged split in the polymer with exposed traces, dark corrosion
        # and tiny lifted strands near the left edge. A crease runs right
        # across the remaining conductors at the adhesive position.
        q=(v-center_fraction)*total
        split=.293*(u-.51)+.088*np.sin(22*u)+.017*np.cos(73*u)
        tear=np.abs(q-split)
        chips=mask_noise((w,h),240,.969)
        burn=np.clip((.518-tear+chips*.152)*1.819,0,1)*np.clip(1.385-u*.953,.156,1)
        base*=1.-burn[:,:,None]*.538
        crease=np.exp(-(tear/.169)**2)
        height+=crease*1.372+chips*burn*.72
        rough+=burn*.354
        gap=(tear<.077+chips*.114)&(u<.777+chips*.219)
        base[gap]=[52,30,17]
        height[gap]-=3.162
        edge=(tear>.071+chips*.097)&(tear<.143+chips*.121)&(u<.834)&(trace>.422)
        base[edge]=[235,187,122]
        metal[edge]=.713
        rough[edge]=.313
        height[edge]+=1.87
        base+=chips[:,:,None]*burn[:,:,None]*22.
    orm=image_bytes(np.dstack((np.full_like(metal,255),255*rough,255*metal)))
    key='T22 fractured flex' if bad else 'T22 copper flex'
    return m.material(key,'ffffff',1.,1.,albedo=image_bytes(base),normal=normal_texture(height,.658,False),
                      orm=orm,normal_scale=.826,quality=97)


def ribbon_arrays(bad=False):
    control=np.asarray([(11.06,2.129,-3.754),(11.06,2.129,-2.616),(11.055,2.167,.162),
            (10.63,2.193,2.413),(9.469,2.201,3.956),(7.676,2.204,4.886),
            (5.42,2.207,5.34),(3.233,2.195,5.804),(1.714,2.184,6.624),
            (.778,2.162,7.812),(.353,2.146,9.314),(.29,2.13,10.589),(.29,2.13,11.732)])
    chord=np.r_[0,np.cumsum(np.linalg.norm(np.diff(control,axis=0),axis=1))]
    path=CubicSpline(chord,control,axis=0,bc_type=((1,[0,0,1]),(1,[0,0,1])))
    stride=np.unique(np.round(np.r_[np.linspace(0,chord[-1],91),chord,
                np.linspace(chord[6]-.931,chord[6]+.917,41)],6))
    arc=path(stride)
    tangent=unit(path(stride,1))
    side=unit(np.cross(Y,tangent))
    along=stride/chord[-1]
    u=np.linspace(0.,1.,25 if bad else 9)
    s,t=np.meshgrid(along,u,indexing='ij')
    pos=arc[:,None,:]+side[:,None,:]*((t-.5)*3.52)[:,:,None]
    vv=(s-chord[6]/chord[-1])*chord[-1]
    # A restrained transverse arch and pressure rolls at both shoulders.
    roll=np.exp(-((vv-5.932)/.627)**2)+np.exp(-((vv+5.428)/.833)**2)
    pos[:,:,1]+=roll*.092-.033*np.sin(pi*s)**2*((t-.5)*2.0)**2
    if bad:
        split=.293*(t-.51)+.088*np.sin(22*t)+.017*np.cos(73*t)
        crease=np.exp(-((vv-split)/.196)**2)
        pos[:,:,1]+=crease*.038
        pos+=side[:,None,:]*(.243*np.exp(-((vv+.146)/.096)**2)*np.exp(-t*14.92))[:,:,None]
    # Small pressure rolls leave the ZIF sockets level. Clamp both ends.
    for ff,pt in [(stride<1.114,control[0]),(stride>chord[-1]-1.114,control[-1])]:
        pos[ff,:,0]=pt[0]+(t[ff]-.5)*3.52
        pos[ff,:,1]=pt[1]
    return pos,s,t,chord


def t22_ribbon(m,bad):
    p=m.part('Damaged' if bad else 'Ribbon')
    pos,s,t,chord=ribbon_arrays(bad)
    rows,cols=s.shape
    grid=np.arange(rows*cols).reshape(rows,cols)
    a=grid[:-1,:-1].reshape(-1)
    tri=np.column_stack((a,a+1,a+cols,a+1,a+cols+1,a+cols))
    uv=np.stack((t,s),axis=2).reshape(-1,2)
    mat=flex_surface(m,bad,chord[6]/chord[-1],chord[-1])
    n=unit(np.cross(np.gradient(pos,axis=0),np.gradient(pos,axis=1)))
    assert n[:,:,1].min()>.671, 'Rolled flex has a fold through itself'
    upper=(pos+n*.025).reshape(-1,3)
    lower=(pos-n*.025).reshape(-1,3)
    p.batch(mat,upper,n.reshape(-1,3),tri,uv=uv)
    p.batch(m('orange'),lower,-n.reshape(-1,3),tri,uv=uv)
    for edge in [grid[0,:],grid[:,-1],grid[-1,::-1],grid[::-1,0]]:
        f,b=upper[edge],lower[edge]
        norm=unit(np.cross(f-b,np.gradient(f,axis=0)))
        i=np.arange(len(edge)-1)
        count=len(edge)
        p.batch(m('orange'),np.vstack((f,b)),np.vstack((norm,norm)),
            np.column_stack([i,i+1,i+count,i+1,i+count,i+count+1]))
    # Two blue PET stiffeners. Gold fingers remain visible at their ends.
    for j,(x,z) in enumerate(ZIF):
        g=p.sub((x,2.128,z),ry(j*pi))
        g.box(m('blue'),(0,.029,.722),(3.557,.049,.568),.021)
        g.box(m('ink'),(0,.007,1.023),(3.468,.042,.042),.011)
        for ix in range(31):
            u=(ix-15)*.11
            g.box(m('gold'),(u,.029,.077),(.066,.011,.682))
        for side in [-1,1]:
            g.box(m('silk'),(1.544*side,.057,.846),(.134,.013,.061))
    if bad:
        # A handful of torn conductors, standing just proud of the crease.
        for j in range(7):
            low=(j+1)*.043
            v=low*3.521-1.76
            x,z=5.42+.209*v,5.34+.978*v
            dx=(j%3-1)*.072
            path=[(x-.296,2.235,z+.054),(x-.136,2.261,z+.038+dx),
                  (x-.039,2.283,z+dx),(x+.089,2.272,z-.018+dx*.519)]
            cable(p,'lead' if j%3==0 else 'copper',path,.013,3,5)


def t22_tape(m):
    # A short translucent service strip. Serrated ends and a raised folded
    # tab make its boundary distinct from the longer flexible conductor.
    p=m.part('Tape').sub((5.42,2.233,5.34),ry(.207))
    n=256
    grain=mask_noise((n,n),543,(.641,5.6))
    flecks=mask_noise((n,n),132,.872)
    y,x=np.mgrid[:n,:n].astype('f4')
    edge=np.minimum(x,255-x)
    crease=np.exp(-((edge-10)/3.6)**2)
    value=grain*27+flecks*14+crease*22
    tint=image_bytes(value[:,:,None]+np.array([255,174,48]))
    mat=m.material('T22 amber Tape','ffffff',.032,.289,albedo=tint,
                normal=normal_texture(.357*grain+.206*flecks+crease*.661,.649),
                normal_scale=.427,double=True,quality=95)
    m.j['materials'][mat]['alphaMode']='BLEND'
    m.j['materials'][mat]['pbrMetallicRoughness']['baseColorFactor'][3]=.682
    u,v=np.meshgrid(np.linspace(-.78,.78,25),np.linspace(-1.845,1.845,19))
    v[-1,1::2]-=.047
    v[0,1::2]+=.041
    height=.077+.011*np.cos(v*4.06+u*2.881)+.022*np.cos(u*2.36)
    height+=np.clip((v-1.635)*.167,0,.047)
    verts=np.stack((u,height,v),axis=2)
    normals=unit(np.cross(np.gradient(verts,axis=0),np.gradient(verts,axis=1)))
    a=np.arange(u.size).reshape(u.shape)[:-1,:-1].ravel();w=u.shape[1]
    inds=np.column_stack([a,a+1,a+w,a+1,a+w,a+w+1])
    p.batch(mat,verts.reshape(-1,3),normals.reshape(-1,3),inds,
            uv=np.column_stack([u.ravel()/1.56+.5,v.ravel()/3.69+.5]))
    # A folded lip casts its own shadow and gives the tweezers a clean grip.
    p.box(m('ochre'),(0,.107,1.778),(1.54,.031,.101),.014)
    p.box(m('brass'),(0,.114,-1.795),(1.528,.024,.063),.011)


def tv():
    m=Electronics('tv')
    t22_sheet(m)
    t22_speakers(m)
    t22_wires(m)
    t22_boards(m)
    for i in range(2):t22_zif(m,i)
    for bad in [True,False]:t22_ribbon(m,bad)
    t22_tape(m)
    m.finish()


# Geometry checks are independent of the Godot importer. They also allow a
# staged GLB to be checked without a rendering device or an AO build.
NAMES={
    'console':{'Inside','Fan','Rotor','Lead','LooseLead','Lint'},
    'pc':{'Inside','Cooler','Rotor','Lead','LooseLead','OldPaste','FreshPaste',
          'Screw0','Screw1','Screw2','Screw3'},
    'tv':{'Inside','Open0','Open1','Latch0','Latch1','Damaged','Ribbon','Tape'},
}
LIMITS={'console':(14.25,.832,5.41,10.793),
        'pc':(12.752,.731,20.48,14.65),
        'tv':(24.555,1.597,2.38,14.58)}


def inspect_geometry(key,path):
    """Read the authored GLB subset, validating topology and named poses."""
    raw=Path(path).read_bytes()
    magic,version,size,count,kind=struct.unpack_from('<4sIIII',raw)
    assert magic==b'glTF' and version==2 and len(raw)==size and kind==0x4e4f534a
    data=json.loads(raw[20:20+count])
    start=28+count
    def read(ident):
        a=data['accessors'][ident]
        b=data['bufferViews'][a['bufferView']]
        dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        width={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
        count=a['count']
        base=start+b.get('byteOffset',0)+a.get('byteOffset',0)
        return np.frombuffer(raw,width,count*dim,base).reshape(count,dim)
    assert {v['name'] for v in data['nodes']}==NAMES[key] and len(data['nodes'])==len(NAMES[key])
    assert len(data['scenes'][0]['nodes'])==len(data['nodes'])
    bounds={};count=0
    x,y0,y1,z=LIMITS[key]
    for node in data['nodes']:
        name=node['name']
        assert set(node)=={'name','mesh'}, (key,name,'node must be an identity')
        mesh=data['meshes'][node['mesh']]
        assert name==mesh['name'] and mesh['primitives']
        bb=[]
        for prim in mesh['primitives']:
            attrs=prim['attributes']
            v=read(attrs['POSITION']);n=read(attrs['NORMAL'])
            uv=read(attrs['TEXCOORD_0'])
            assert len(v)==len(n)==len(uv)
            assert np.isfinite(v).all() and np.isfinite(n).all() and np.isfinite(uv).all()
            tri=read(prim['indices']).reshape(-1,3)
            assert len(tri)>0 and tri.max()<len(v)
            assert np.max(abs(np.linalg.norm(n,axis=1)-1))<.0001,(key,name,'bad normals')
            if 'COLOR_0' in attrs:
                color=read(attrs['COLOR_0'])
                assert len(color)==len(v) and np.isfinite(color).all()
                assert color.min()>=0 and color.max()<=1.0001
            bb.extend([v.min(0),v.max(0)])
            count+=len(tri)
        lo=np.min(bb,axis=0);hi=np.max(bb,axis=0)
        ceiling=2.68 if name in {'Open0','Open1'} else y1
        assert (lo>=[-x,y0,-z]).all() and (hi<=[x,ceiling,z]).all(),(key,name,lo,hi)
        bounds[name]=(lo,hi)
    if key in {'pc','console'}:
        axis=np.array((CPU_X,CPU_Z) if key=='pc' else (-6.206,-.271))
        low,high=bounds['Rotor']
        assert np.linalg.norm((low+high)[[0,2]]*.5-axis)<.02
    if key=='pc':
        support=bounds['Cooler'][0][1]
        assert bounds['LooseLead'][0][1]>=support
        for i,at in enumerate(POSTS):
            a,b=bounds['Screw'+str(i)]
            assert np.linalg.norm((a+b)[[0,2]]*.5-at)<.012
            assert abs(b[1]-13.49)<.001
            assert a[1]+.26>=support
    if key=='tv':
        for i,(x,z) in enumerate(ZIF):
            a,b=bounds['Latch'+str(i)]
            assert np.linalg.norm((a+b)[[0,2]]*.5-[x,z])<.01
            assert abs(b[0]-a[0]-4.94)<.001
        assert bounds['Open0'][1][1]>bounds['Latch0'][1][1]+.22
        assert any(s.get('alphaMode')=='BLEND' for s in data['materials'])
    print(path.name,'OK',len(bounds),'poses,',count,'exported triangles,',
          len(data['materials']),'materials')


if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('devices',nargs='*',metavar='device',help='console, pc, tv. Default is all three.')
    parser.add_argument('--ao-dir',type=Path,help='Optional package directory containing embreex.')
    parser.add_argument('--check',action='store_true',help='Verify existing exports without regenerating them.')
    parser.add_argument('--output',type=Path,default=DEVICE,help='Output folder for the three interior GLBs.')
    args=parser.parse_args()
    if args.ao_dir:sys.path.insert(0,str(args.ao_dir.resolve()))
    DEVICE=args.output
    builders={'console':console,'pc':pc,'tv':tv}
    for key in args.devices or list(builders):
        if key not in builders:parser.error('unknown device '+key)
        if not args.check:builders[key]()
        inspect_geometry(key,DEVICE/(key+'_inside.glb'))

