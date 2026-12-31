"""ARC R1 housing, controls & hardware. Bake both bench cm and hand-held metre LODs."""
from arc_common import *
from shapely.geometry import Polygon
from shapely import affinity
import sys

def hull_path(n):
    parts=[
     [(0,-3.94),(1.1,-3.94),(4.53,-4.16),(5.34,-4.08)],
     [(5.34,-4.08),(6.83,-3.93),(7.28,-2.44),(7.75,-.60)],
     [(7.75,-.60),(8.19,.98),(8.55,3.21),(7.92,4.58)],
     [(7.92,4.58),(7.38,5.76),(6.18,5.56),(5.58,4.66)],
     [(5.58,4.66),(4.32,2.65),(4.26,2.37),(2.92,2.32)],
     [(2.92,2.32),(2.07,2.29),(.87,2.27),(0,2.27)]]
    def at(t):
        r=1-t
        return [r**3,3*t*r**2,3*r*t*t,t**3]
    pts=np.vstack([np.asarray([at(t) for t in np.linspace(0,1,n+1)[:-1]])@np.asarray(ctrl) for ctrl in parts])
    return np.vstack([pts,[0,2.27],pts[-1:0:-1]*[-1,1]])

def plastic(f,far):
    w,h=(640,400) if far else (2048,1280)
    rng=np.random.default_rng(4123)
    x=np.abs(np.linspace(-8.6,8.6,w,dtype='float32'))[None,:]
    z=np.linspace(-4.565,6.185,h,dtype='float32')[:,None]
    # Co-moulded grips follow the curve of the wrist and taper out at the seam.
    line=abs(x)-(6.72-.78*np.tanh((z-1.98)*1.52)+.044*(z-2.91)**2)
    edge=np.clip(6.-np.abs(line)*158,0,1)*.52
    mask=np.clip(line*w*.10+.5,0,1)
    value=rng.standard_normal((h,w),dtype='float32')
    g=blur(value,1.52)
    colour=np.empty((h,w,3),dtype='uint8')
    for i,(a,b) in enumerate(zip(rgb('f5e8cf'),rgb('3b3938'))):
        colour[:,:,i]=np.clip(((1.-mask)*a+mask*b+(value+4*g)*(1.37+mask*3.77))*(1.-edge),0,255)
    normal=None if far else normal_texture((.21*value+2.65*g)*(.28+.8*mask)+mask*1.3-edge*8,.65)
    orm=np.empty_like(colour)
    orm[:,:,0]=255
    orm[:,:,1]=np.clip(119+mask*49+value*5,65,220)
    orm[:,:,2]=6
    return f.material('ARC Ivory overmould','ffffff',1,1,Image.fromarray(colour),normal,Image.fromarray(orm),.58,95)

def cover_label(f,far):
    im=Image.new('RGB',(900,354),'#383537')
    pen=ImageDraw.Draw(im)
    for x,s,t in [(74,'A R C',62),(603,'R1',58)]:
        pen.text((x,38),s,font=font(t,'arialbd'),fill='#eee4c8')
    pen.text((78,124),'WIRELESS   /   MODEL  01         3.7 V  DC',font=font(30),fill='#e6dcce')
    bar(pen,81,182,730,75,'#efebda','TSC246810031A0043')
    pen.text((80,278),'S/N   2468 1003 1A00 43     ·     REV. 1',font=font(31),fill='#e3decf')
    return f.material('Product ID','ffffff',rough=.53,albedo=im.resize((360,142)) if far else im)

def draw_cross(p,m,center,a,h,y0,y1,b):
    x,y,z=center
    q=np.array([(a,h),(h,h),(h,a),(-h,a),(-h,h),(-a,h),(-a,-h),(-h,-h),(-h,-a),(h,-a),(h,-h),(a,-h)])
    q=Polygon(q).buffer(-b*.91,join_style=2).buffer(b,quad_segs=4)
    outline=np.array(q.exterior.coords)[-2::-1]
    profile(p.sub(center),m,outline,y0,y1,min(b,.071))

class Arc:
    def __init__(self,far=False):
        self.f=f=File()
        self.far=far
        self.path=hull_path(7 if far else 17)
        self.detail=20 if far else 48
        self.bone=plastic(f,far)
        self.shell=f.material('Warm injection ABS','f3e4ca',.035,.46)
        self.insert=f.material('Gasket','1e1c1a',.05,.49)
        self.rubber=f.material('TPU','353434',.015,.65,normal=None if far else pebbles(192,.8))
        self.black=f.material('Microswitch','212124',.04,.34)
        self.letter=f.material('Recess','0b0d11',.03,.71)
        self.reveal=f.material('ABS lip','a6977d',.085,.45)
        self.steel=f.material('Stamped cap','999b9c',.87,.29)
        self.chrome=f.material('Thread cold rolled','615f5b',.88,.25)
        self.gold=f.material('Insert brass','eeb66d',.87,.26)
        self.label=cover_label(f,far)
        self.name=labelmat(f,'Touch surface',(620,144),'2e2b2b','f1c587','A  R  C',.54,'arialbd',.39)
        self.neutral=f.material('Lightpipe','979981',.11,.37)
        self.active=f.material('Power signal','91e6ae',.01,.27,emission='73fcb3')
        if far:
            self.whole=Part(f,'Gamepad',(0,.01995,-.00385),np.eye(3))
    def part(self,n,where=(0,0,0),R=None):
        if not self.far:return Part(self.f,n)
        return self.whole.sub(where,R)
    def push(self,p):
        if not self.far:p.flush()
    def height(self,rear):
        return 1.89 if rear else 1.62
    def case(self,rear):
        outline=self.path
        outside=normal_rim(outline)
        h=self.height(rear)
        p=self.part('Rear' if rear else 'Front',(0,0,0),rz(pi) if rear else None)
        steps=self.detail
        def rim(d,y):
            # Tighten the rolled edge by the two upper screw pillars.
            inset=1-.295*np.exp(-((np.abs(outline[:,0])-5.88)**2+(outline[:,1]+3.82)**2)/1.66)
            r=outline-outside*(d*inset[:,None])
            return lift(r,y*h)
        def uv(v):
            return (v[:,[0,2]]-[0,.810])/[17.2,10.75]+.5
        # Smooth mould envelope with a dry fit around an undercut perimeter.
        key=[(.065,.015),(0,.063),(.008,.36),(.042,.58),(.11,.732),(.195,.844),(.32,.924),(.47,.974),(.66,.998),(.715,1)]
        if self.far:key=key[::2]+[key[-1]]
        contour=[rim(*k) for k in key]
        sweep(p,self.bone,contour,uv=uv,shading=np.linspace(.66,1,len(key)))
        lip=contour[-1][:,[0,2]]
        inner=outline-outside*.164
        holes=[]
        if rear:
            for j,(x,z) in enumerate(HOLES):
                r=min(.34,Polygon(lip).boundary.distance(__import__('shapely').Point(x,z))-.046)
                if r<.237:raise ValueError(('hole needs support',j,r))
                holes.append(circle(x,z,r,steps))
                c=(x,h,z)
                p.lathe(self.reveal,c,[(r,0),(r-.046,-.044),(r-.046,-.082)],steps)
                p.lathe(self.insert,c,[(r-.046,-.082),(r-.046,-.24),(.132,-.24),(.132,-.50)],steps)
                if not self.far:
                    p.cyl(self.letter,(x,h-.43,z),.144,.03,steps)
                    p.cyl(self.gold,(x,h-.238,z),.204,.017,steps,inner=.129)
                    # Contact relief directs the driver to the retaining pillar.
                    p.lathe(self.shell,(x,0,z),[(.332,1.66),(.33,1.27),(.325,1.21),(.302,1.18),(.196,1.18),(.17,1.22),(.17,1.63)],steps)
            bevelrect(p,self.insert,(0,h+.006,-.87),(4.53,.033,1.84),.19,.011,self.label,5)
        face(p,self.bone,lip,h,holes,uv=uv)
        if not self.far:
            # Enclose the hollow rear panel, with its real inner wall, bosses, ribs and clips.
            inner_path=[rim(.845,.897),rim(.582,.872),rim(.404,.817),rim(.27,.717),rim(.219,.55),rim(.186,.31),rim(.164,.015)]
            sweep(p,self.shell,inner_path,shading=[.84,.73,.62,.61,.71,.85,1.])
            face(p,self.shell,inner_path[0][:,[0,2]],h*.897,up=-1,shade=.84)
            face(p,self.shell,contour[0][:,[0,2]],h*.015,[inner],up=-1)
            if rear:
                for s in [-1,1]:
                    for z0,x0,w in [(-2.96,5.53,1.07),(-1.74,6.14,1.02),(-.62,6.45,1.18),(.34,6.97,.80),(1.57,7.12,.88),(3.25,6.65,1.32)]:
                        p.box(self.shell,(s*(x0+w/2),1.08,z0),(w,1.12,.115),.045,ry(.21*s))
                    for x,z in [(4.99,-2.98),(2.52,-3.04),(4.14,1.38)]:
                        p.cyl(self.shell,(s*x,1.174,z),.238,1.07,24,.021,inner=.117)
                        p.cyl(self.reveal,(s*x,1.396,z),.122,.028,24)
                        p.box(self.shell,(s*x,1.257,z+(.36 if z>0 else -.36)),(.109,.82,.68),.018)
                    for z in [1.68,-3.38]:
                        p.box(self.shell,(s*1.72,1.24,z),(.11,.74,.72),.02)
                    for x,z in [(2.3,-3.76),(4.0,-3.76),(3.,2.13)]:
                        p.box(self.shell,(s*x,.24,z),(.43,.62,.098),.024)
                        p.box(self.shell,(s*x,-.047,z),(.47,.14,.216),.038)
                felt=self.f.material('Foam anti rattle','484038',rough=.87,normal=pebbles(128,.93))
                bevelrect(p,felt,(-.4,1.60,-.46),(4.05,.22,1.70),.17,.064)
        if not rear:
            p.extrude(self.insert,outline-outside*.055,-.041,.046,holes=[outline-outside*.184],smooth=True)
            for s in [-1,1]:
                mount=p.sub((4.83*s,0,-3.98),ry(.04*s))
                bevelrect(mount,self.insert,(0,0,0),(2.94,1.92,1.31),.45,.26,steps=6)
                bevelrect(mount,self.black,(0,.485,-.24),(2.74,.785,1.11),.38,.184,steps=5)
                bevelrect(mount,self.rubber,(0,-.437,-.242),(2.61,.851,1.181),.39,.222,steps=5)
                if not self.far:
                    for k in range(6):
                        mount.box(self.rubber,(-.55+k*.21,-.44,-.83),(.043,.36,.015),.005)
            # USB-C receptacle and tongue.
            rs=rx(-pi/2)
            bevelrect(p,self.steel,(0,0,-3.953),(1.322,.28,.625),.289,.038,R=rs)
            bevelrect(p,self.letter,(0,0,-4.097),(1.076,.024,.419),.185,.01,R=rs)
            p.box(self.rubber,(0,0,-4.12),(.855,.079,.073),.025)
            for i in range(9):
                p.box(self.gold,((i-4)*.084,0,-4.16),(.044,.048,.012),.005)
            self.face_hardware(p,h)
        self.push(p)

    def face_hardware(self,p,h):
        n=self.detail
        bevelrect(p,self.letter,(0,h+.012,-2.668),(5.37,.058,1.28),.59,.027)
        bevelrect(p,self.black,(0,h+.066,-2.668),(5.25,.123,1.161),.56,.054,self.name)
        for k in range(7):
            x=(k-3)*.263
            bevelrect(p,self.reveal,(x,h+.009,-1.37),(.143,.04,.343),.069,.016,steps=3)
            p.rounded(self.insert,(x,h+.032,-1.37),(.112,.015,.301),.055,steps=3)
        for s in [-1,1]:
            c=p.sub((2.72*s,h,.84))
            c.lathe(self.shell,(0,0,0),[(1.414,0),(1.35,.03),(1.292,.101),(1.24,.145),(1.17,.161),(1.122,.162),(1.076,.13),(1.07,.011)],n,smooth=True)
            c.cyl(self.insert,(0,.061,0),1.087,.12,n,.034)
            c.lathe(self.rubber,(0,.103,0),[(1.01,0),(.99,.092),(.875,.244),(.77,.358),(.622,.418),(.51,.443),(.424,.452),(0,.452)],n,smooth=True)
            bevelrect(p,self.reveal,(s*3.69,h+.011,-2.656),(.582,.049,.759),.28,.017)
            bevelrect(p,self.black,(s*3.69,h+.091,-2.656),(.51,.186,.692),.239,.068)
            p.box(self.shell,(s*3.69,h+.191,-2.656),(.255,.013,.037),.005)
            if s>0:p.box(self.shell,(s*3.69,h+.193,-2.656),(.035,.014,.249),.005)
        for i in range(4):
            c=(5.36+cos(pi*i/2)*1.026,h,-1.23+sin(pi*i/2)*1.026)
            p.lathe(self.reveal,c,[(.613,0),(.584,.051),(.55,.054),(.544,.029)],n)
            p.cyl(self.letter,tuple(np.array(c)+[0,.036,0]),.566,.071,n,.012)
        draw_cross(p,self.letter,(-5.38,h,-1.17),1.363,.498,0,.053,.151)
        p.lathe(self.reveal,(0,h,.426),[(.702,0),(.668,.04),(.62,.066),(.58,.084),(.55,.086)],n,smooth=True)
        p.cyl(self.letter,(0,h+.052,.426),.568,.104,n,.012)
        bevelrect(p,self.reveal,(0,h+.019,1.54),(1.168,.052,.224),.11,.021)
        bevelrect(p,self.neutral,(0,h+.035,1.54),(1.046,.057,.14),.066,.022)
        if not self.far:
            # Interior carrier. Through holes line up with the four screw axes.
            inner=p.sub((0,0,0),rz(pi))
            for x,z in HOLES:
                inner.cyl(self.shell,(x,-.067,z),.389,2.36,28,.045,inner=.179)
                inner.cyl(self.gold,(x,1.119,z),.285,.112,28,.021,inner=.135)
                inner.cyl(self.letter,(x,.95,z),.145,.09,24)
            for s in [-1,1]:
                for x,z,w in [(5.76,-2.96,1.13),(5.69,-1.86,1.42),(5.95,-.91,1.49),(6.54,.08,1.207),(7.04,1.45,.985),(6.61,3.25,1.353)]:
                    inner.box(self.shell,(s*(x+w/2),-.568,z),(w,1.56,.11),.029,ry(.21*s))
                for x,z in [(3.,-3.372),(1.51,-3.32),(3.87,1.595),(1.59,1.601)]:
                    inner.box(self.shell,(s*x,-.65,z),(.12,1.68,.895),.025)
                bevelrect(inner,self.rubber,(s*6.59,-.779,3.74),(1.95,1.47,1.46),.601,.28,R=ry(.13*s))
                inner.box(self.shell,(s*4.45,-.635,1.031),(.161,1.651,1.882),.061,ry(.28*s))
                for x,z in [(4.121,-2.499),(2.56,.71)]:
                    inner.cyl(self.shell,(x*s,-.541,z),.31,1.97,26,.024)
                    inner.cyl(self.gold,(x*s,.625,z),.094,.383,24,.02)
                for x in [1.63,2.76]:
                    inner.box(self.shell,(x*s,.1,-3.65),(.57,.42,.23),.046)
                for z in [-.66,-1.76]:
                    inner.box(self.shell,(s*5.42,-.66,z),(.18,1.861,.681),.052)
            bevelrect(inner,self.shell,(0,-.612,-.822),(10.349,1.86,3.789),.57,.13)
            inner.box(self.shell,(0,-.112,1.59),(7.15,.621,.138),.048)
            bevelrect(inner,self.steel,(0,.19,-3.49),(1.176,.527,.79),.113,.06)
            for s in [-1,1]:
                for x,z in [(.94,1.79),(2.74,1.65),(1.41,-3.48)]:
                    inner.box(self.shell,(s*x,-.11,z),(.163,.693,.543),.031)
        if self.far:
            for x in [-2.72,2.72]:self.cap(p.sub((x,h,.84)))
            self.keys(p.sub((5.36,h,-1.23)))
            self.dpad(p.sub((-5.38,h,-1.17)))
            self.power(p.sub((0,h,.426)))
        else:
            for name,fn in [('Stick',self.cap),('DPad',self.dpad),('Power',self.power),('Keys',self.keys)]:
                child=self.part(name);fn(child);self.push(child)
    def dpad(self,p):
        draw_cross(p,self.black,(0,0,0),1.287,.422,.056,.365,.127)
        p.cyl(self.rubber,(0,.368,0),.334,.012,28)
        for i in range(4):
            part=p.sub(R=ry(i*pi/2))
            part.extrude(self.rubber,[(-.169,-.858),(0,-1.075),(.169,-.858)],.365,.379)
    def cap(self,p):
        n=self.detail
        p.lathe(self.black,(0,0,0),[(.442,.225),(.378,.672),(.624,.821),(.905,.897),(.929,.977)],n,smooth=True)
        p.lathe(self.rubber,(0,0,0),[(.869,.871),(.936,.929),(.967,1.033),(.962,1.113),(.926,1.18),(.854,1.218),(.768,1.211),(.704,1.169),(.615,1.127),(.384,1.097),(.004,1.08),(0,1.08)],n,smooth=True)
        if not self.far:
            for k in range(56):
                x=cos(2*pi*k/56);z=sin(2*pi*k/56)
                p.cyl(self.rubber,(x*.839,1.211,z*.839),.03,.037,6,.009)
            p.lathe(self.black,(0,0,0),[(.607,1.126),(.605,1.135),(.582,1.133),(.576,1.116)],n)
    def keys(self,p):
        for i,(name,ink) in enumerate(zip("BAXY",["ff957e","eec36c","a9ccea","a0dcb9"])):
            m=labelmat(self.f,"Key "+name,(124,124),'29292b',ink,name,.685,'arialbd',.28)
            c=(cos(i*pi/2)*1.026,0,sin(i*pi/2)*1.026)
            g=p.sub(c)
            g.lathe(self.black,(0,0,0),[(.514,.028),(.514,.273),(.505,.327),(.478,.364),(.405,.391),(.378,.397)],self.detail,smooth=True)
            face(g,m,circle(0,0,.378,self.detail),.397,uv=lambda v:plane_uv(v,.766,.766))
    def power(self,p):
        p.lathe(self.shell,(0,0,0),[(.479,.052),(.502,.14),(.497,.179),(.462,.214),(.384,.224),(0,.224)],self.detail,smooth=True)
        p.lathe(self.insert,(0,.224,0),[(.256,0),(.256,.009),(.212,.01),(.212,0)],self.detail,angle=1.65*pi,start=-.326*pi)
        p.cyl(self.black,(0,.232,-.136),.026,.274,12,.009,rx(pi/2))
    def fastener(self):
        p=self.part('Fastener')
        # A real recess with sloping walls and helical thread, distinct from its clamping flange.
        n=self.detail
        p.lathe(self.chrome,(0,0,0),[(.106,-.13),(.207,-.13),(.231,-.105),(.237,-.056),(.223,.004),(.186,.048),(.173,.05)],n,smooth=True)
        a=.136;b=.037
        cut=np.array([(a,b),(b,b),(b,a),(-b,a),(-b,b),(-a,b),(-a,-b),(-b,-b),(-b,-a),(b,-a),(b,-b),(a,-b)])
        face(p,self.chrome,circle(0,0,.173,n),.05,[cut])
        sweep(p,self.letter,[lift(cut,.05),lift(cut*.91,.021),lift(cut*.66,-.063)])
        face(p,self.letter,cut*.66,-.063)
        p.cyl(self.chrome,(0,-.596,0),.085,.941,16,.016)
        if not self.far:
            t=np.linspace(0,2*pi*10.78,211)
            path=np.stack((np.cos(t)*.09,-.153-t*.0131,np.sin(t)*.09),axis=1)
            p.cable(self.steel,path,.019,6)
        self.push(p)
    def export(self):
        self.case(False);self.case(True)
        if self.far:
            p=self.whole
            for x,z in HOLES:p.cyl(self.chrome,(-x,-1.775,z),.224,.14,14,.025)
            p.origin=np.zeros(3)
            for g in p.groups.values():
                for i,v in enumerate(g[0]):
                    g[0][i]=(v-[0,.01995,-.00385])*[.00966,.010,.010]+[0,.0193,-.00368]
            p.flush()
            self.f.save(OUTPUT/'props/gamepad.glb')
        else:
            self.fastener()
            self.f.save(DEVICE/'body.glb')
if __name__=='__main__':
    Arc(True).export()
    Arc(False).export()
