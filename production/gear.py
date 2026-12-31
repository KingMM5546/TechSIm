"""Workshop hardware kit for the S2 console, Grove desktop, and Lumen portable TV.
In-hand and open chasses share profiles, external I/O and screw centres.
"""
from arc_common import *
import sys

def tile(w,h):
    return lambda p:p[:,[0,2]]/[w,h]+.5

def perf(f,key,base,dim=6,rad=.35):
    s=512
    x,y=np.mgrid[0:s,0:s].astype('float32')
    x=(x+.5)*dim/s
    y=(y+.5)*dim/s
    x+=np.floor(y)%2*.5
    r=np.hypot(x%1.-.5,y%1.-.5)
    relief=np.clip((r-rad)*19+.4,0,1)
    value=.2+.8*relief
    rgbf=np.array(rgb(base))
    im=image_bytes(value[:,:,None]*rgbf+[2,2,2])
    return f.material(key,'ffffff',.29,.47,albedo=im,normal=normal_texture(relief,2.7),normal_scale=.66)

def border(p,m,x,y,z,w,d,r,t,h,n=10):
    sub=p.sub((x,y,z))
    sub.extrude(m,round_rect(w,d,r,n),0,h,[round_rect(w-2*t,d-2*t,max(.01,r-t),n)],smooth=True)

class Hardware:
    def __init__(self,key,src,far):
        self.f=f=File()
        self.key=key
        self.src=src
        self.far=far
        self.fuse=Part(f,key.title()) if far else None
        self.d=16 if far else 32
        self.light=f.material('Warm enamel','eee0c8',.06,.42,normal=None if far else pebbles(144,.28))
        self.trim=f.material('Metal trim','cfaf88',.88,.24)
        self.ink=f.material('Inner apertures','111116',.02,.56)
        self.char=f.material('Black case','343437',.22,.48,normal=None if far else pebbles(126,.3))
        self.flat=f.material('TPU','262629',.04,.68)
        self.satin=f.material('Brushed steel','bab8ad',.82,.34,normal=None if far else satin(256))
        self.black=f.material('Gunmetal','515052',.82,.27)
        self.lens=f.material('LED off','7b846e',.04,.3)
        self.sage=f.material('Sage','a3a58e',.37,.45)
        self.blue=f.material('Data socket','246386',.12,.34)
        self.gold=f.material('Copper alloy','ebb46e',.84,.27)
        self.ports={}
    def part(self,name):
        return self.fuse if self.far else Part(self.f,name)
    def finish(self,p):
        if not self.far:p.flush()
    def save(self):
        if self.far:
            p=self.fuse
            matrix,origin={
             'console':(np.eye(3),[0,0,0]),
             'pc':(np.array([[0,-1.,0],[0,0,-1.],[1,0,0]]),[10.55,15.1,0]),
             'tv':(np.array([[-1.,0,0],[0,0,-1],[0,-1,0]]),[0,15,2.5])
            }[self.key]
            for m,g in p.groups.items():
                for i,v in enumerate(g[0]):
                    g[0][i]=(.01*(v@matrix.T+origin))
                    g[1][i]=g[1][i]@matrix.T
            p.flush()
            self.f.save(OUTPUT/'props'/(self.key+'.glb'))
        else:
            self.f.save(DEVICE/(self.key+'.glb'))
    def ports_row(self,p,typ):
        # Port normal along +Y, short dimension along Z.
        w,h={'usb':(1.48,.698),'hdmi':(1.69,.703),'typec':(1.02,.42),'lan':(1.58,1.35),'dc':(1.12,1.12),'jack':(.716,.716)}[typ]
        if typ in ('dc','jack'):
            p.cyl(self.flat,(0,-.7,0),w*.55,1.53,24,.038)
            p.cyl(self.satin,(0,.073,0),w*.43,.032,24,.012)
            p.cyl(self.ink,(0,.095,0),w*.38,.025,24,.008)
            if typ=='dc':p.cyl(self.gold,(0,.113,0),w*.097,.055,14,.016)
            return
        r=.18 if typ=='typec' else .064
        p.rounded(self.satin,(0,-.667,0),(w,1.408,h),r)
        if typ=='hdmi':
            p.extrude(self.ink,[(-.774,-.29),(.774,-.29),(.774,.105),(.587,.276),(-.587,.276),(-.774,.105)],.028,.054)
        else:p.rounded(self.ink,(0,.038,0),(w-.135,.042,h-.124),r*.71)
        p.box(self.blue if typ=='usb' else self.flat,(0,.063,0 if typ!='usb' else -.12),(w*.783,.044,.19 if typ=='usb' else .093),.016)
        for i in range(4 if typ=='usb' else 7):
            p.box(self.gold,((i-(1.5 if typ=='usb' else 3))*(.286 if typ=='usb' else w*.09),.091,-.071 if typ=='usb' else .032),(.086 if typ=='usb' else .037,.021,.065))
    def pushbutton(self,p,r):
        p.cyl(self.ink,(0,0,0),1.13*r,.086,28,.016)
        p.cyl(self.gold if self.key=='pc' else self.satin,(0,.078,0),r,.15,28,.039)
        p.lathe(self.ink,(0,.156,0),[(r*.62,0),(r*.62,.009),(r*.496,.012),(r*.496,0)],28,angle=1.676*pi,start=-.338*pi)
        p.box(self.ink,(0,.166,-r*.32),(.11*r,.018,.675*r))
    def bolt(self,p,x,y,z,r=.295):
        p.cyl(self.ink,(x,y,z),r*1.31,.061,self.d,.022)
        p.cyl(self.black,(x,y+.027,z),r,.098,self.d,.024)
        for a in [pi/6,pi/6+pi/2]:
            p.box(self.ink,(x,y+.084,z),(1.27*r,.019,.303*r),R=ry(a))
    def screws(self,p,sites,y):
        for x,z in sites:
            p.cyl(self.ink,(x,y-.037,z),.392,.095,20,.015)
            p.cyl(self.satin,(x,y+.013,z),.345,.04,20,inner=.255)
            if self.far:self.bolt(p,x,y+.017,z,.246)
    def console(self):
        p=self.part('Base')
        for x in [-11.07,11.07]:
            for z in [-7.81,7.81]:p.cyl(self.flat,(x,.119,z),1.27,.24,18,.06)
        bevelrect(p,self.char,(0,.52,0),(29.1,.625,22.18),3.93,.23)
        border(p,self.char,0,.64,0,29.4,22.4,3.94,.435,4.389,13)
        border(p,self.ink,0,5.021,0,29.27,22.27,3.86,.26,.201,13)
        border(p,self.light,0,5.151,0,29.392,22.398,3.94,.223,.271,13)
        for i,k in enumerate(['hdmi','hdmi','lan','usb','usb','typec','dc']):
            self.ports_row(p.sub(((i-3)*3.,3.25,-11.196),rx(-pi/2)),k)
        for x in [-9.16,-6.46]:
            self.ports_row(p.sub((x,2.63,11.207),rx(pi/2)),'usb')
        self.pushbutton(p.sub((4.43,2.63,11.213),rx(pi/2)),.735)
        p.rounded(self.lens,(0.,2.63,11.218),(1.86,.061,.229),.102,R=rx(pi/2))
        p.rounded(self.ink,(9.3,2.63,11.235),(3.165,.079,.318),.15,R=rx(pi/2))
        for side in [-1,1]:
            q=p.sub((14.706*side,2.946,0),rz(-side*pi/2))
            for j in range(32):q.rounded(self.ink,(0,0,(j-15.5)*.417),(2.37,.039,.196),.086,steps=2)
        sites=[(a*12.19,b*8.93) for a,b in [(-1,-1),(1,-1),(-1,1),(1,1)]]
        for x,z in sites:
            p.cyl(self.char,(x,3.034,z),.556,4.813,self.d,.041)
            p.cyl(self.gold,(x,5.424,z),.372,.099,self.d,inner=.15)
        if self.far:bevelrect(p,self.flat,(0,4.77,0),(28.98,.4,21.91),3.66,.056)
        self.finish(p)
        p=self.part('Lid')
        bevelrect(p,self.light,(0,5.877,0),(29.41,.93,22.4),3.958,.318,steps=14)
        border(p,self.trim,0,6.333,0,28.6,21.61,3.53,.046,.031)
        p.cyl(self.ink,(-6.206,6.323,-.271),7.477,.126,88,.047)
        p.cyl(self.char,(-6.206,6.38,-.271),7.308,.083,88,.029)
        grille=perf(self.f,'Air honeycomb','464445',12,.371)
        q=p.sub((-6.206,6.425,-.271))
        face(q,grille,circle(0,0,7.168,96),0,uv=tile(5.24,4.56))
        word=labelmat(self.f,'ARC S2',(420,138),'eee0c8','242322','ARC    S2',.57)
        p.plate(word,(8.207,6.347,7.924),4.99,1.63)
        self.screws(p,sites,6.365)
        self.finish(p)
    def pc(self):
        p=self.part('Base')
        w,d=26.4,29.11
        z=-.544
        for x in [-10.67,10.67]:
            for y in [1.85,19.21]:
                p.cyl(self.gold,(x,y,14.24),1.08,.64,18,.102,rx(pi/2))
                p.cyl(self.flat,(x,y,14.834),.973,.531,18,.103,rx(pi/2))
        bevelrect(p,self.sage,(0,.364,z),(w,.731,d),1.161,.246)
        border(p,self.sage,0,.55,z,w,d,1.153,.448,19.91,8)
        border(p,self.flat,0,19.789,z,w-.47,d-.49,.848,.46,.76,7)
        bevelrect(p,self.ink,(13.14,10.44,-2.462),(19.93,.27,24.81),.568,.133,R=rz(-pi/2))
        wood_path=next((self.src/'Wood049').glob('*Color*.jpg'))
        wood=self.f.material('Oiled slats','ffffff',.025,.467,albedo=wood_path,normal=None if self.far else next((self.src/'Wood049').glob('*NormalGL*.jpg')),normal_scale=.43)
        q=p.sub((13.30,10.52,-2.343),rz(-pi/2))
        for i in range(15):
            a=(i-7)*1.299
            c=q.sub((a,0,0))
            c.box(wood,(0,0,0),(.827,.606,24.235),.09)
            v=np.array([[-.335,.31,-12.02],[-.335,.31,12.02],[.335,.31,12.02],[.335,.31,-12.02]])
            c.batch(wood,v,[0,1,0],[0,1,2,2,3,0],uv=(v[:,[2,0]]+[15,i*1.63])/30)
        bevelrect(p,self.sage,(13.245,10.526,11.954),(19.81,.363,3.318),.421,.156,R=rz(-pi/2))
        q=p.sub((13.44,10.53,11.893),rz(-pi/2))
        self.pushbutton(q.sub((-1.215,0,0)),.72)
        q.cyl(self.lens,(1.487,.028,0),.164,.086,18,.021)
        for x in [4.63,7.43]:self.ports_row(q.sub((x,0,0)),'usb')
        name=labelmat(self.f,'Grove C1',(510,100),'a3a58e','242523','G R O V E    C 1',.629,'arialbd')
        q.plate(name,(-6.07,.006,.066),5.92,1.16)
        for i,k in enumerate(['usb','hdmi','typec','lan','usb','jack']):
            self.ports_row(p.sub((-13.175,4.39,-11.24+i*2.34),ry(-pi/2)@rx(pi/2)),k)
        for y in [7.3,9.6,11.9]:
            self.ports_row(p.sub((-13.175,y,8.61),ry(-pi/2)@rx(pi/2)),'hdmi')
        sites=[(-11.96,-13.871),(11.96,-13.871),(-11.96,12.726),(11.96,12.726)]
        for x,boss_z in sites:
            bevelrect(p,self.char,(x,19.623,boss_z),(2.14,1.92,2.139),.485,.116,steps=3)
            p.cyl(self.gold,(x,20.607,boss_z),.34,.15,self.d,inner=.147)
        self.finish(p)
        p=self.part('Lid')
        bevelrect(p,self.char,(0,20.791,z),(26.014,.604,28.769),1.012,.196)
        for i in range(19):
            for j in range(4):
                c=((i-9)*1.206,21.091,z+(j-1.5)*6.116)
                p.rounded(self.ink,c,(.383,.036,5.344),.191,steps=3)
        self.screws(p,sites,21.106)
        self.finish(p)
    def tv(self):
        p=self.part('Base')
        bevelrect(p,self.char,(0,.811,0),(50.,1.572,30.),.829,.32)
        border(p,self.trim,0,-.067,0,49.96,29.96,.802,.115,.234,9)
        bevelrect(p,self.ink,(0,.025,0),(49.73,.282,29.684),.708,.094,R=rz(pi))
        # Cool pearl bias and an oblique sheen under the inactive polarizer.
        v,u=np.mgrid[0:1:400j,0:1:720j]
        w=u+.374*v
        sheen=.36*(1-v)**2+.04+.46*np.exp(-21*(w-.31)**2)
        sheen+=.19*np.clip(245*(w-.24),0,1)*np.clip(245*(.421-w),0,1)
        sheen+=.08*np.clip(245*(w-.44),0,1)*np.clip(245*(.486-w),0,1)
        color=image_bytes([13,15,20]+sheen[...,None]*[43,51,63])
        self.glass=self.f.material('Polariser','ffffff',.16,.193,albedo=color,quality=98)
        p.rounded(self.ink,(0,-.144,-.793),(48.431,.101,27.185),.143,R=rz(pi),top=self.glass)
        grille=perf(self.f,'Stereo L R','494445',9,.373)
        for x in [-13.649,13.649]:
            a=p.sub((x,-.149,13.469),rz(pi))
            face(a,grille,round_rect(20.999,1.12,.32),0,uv=tile(1.66,1.574))
        word=labelmat(self.f,'Lumen',(440,86),'17171a','e6b777','L U M E N',.71,'arialbd')
        p.plate(word,(0,-.157,13.42),5.49,1.076,R=rz(pi))
        p.cyl(self.gold,(-21.689,-.168,13.432),.143,.037,16)
        self.pushbutton(p.sub((-22.804,-.179,13.432),rz(pi)),.64)
        border(p,self.char,0,1.468,0,49.91,29.87,.903,.379,.986)
        sites=[(x,z) for z in [-13.71,13.71] for x in [-23.48,23.48]]
        for x,z in sites:
            p.cyl(self.black,(x,2.311,z),.557,1.512,28,.12)
            p.cyl(self.gold,(x,3.01,z),.286,.185,26,inner=.148)
        self.finish(p)
        p=self.part('Lid')
        bevelrect(p,self.char,(0,2.751,0),(49.85,.741,29.768),.868,.321)
        bevelrect(p,self.flat,(0,3.453,2.011),(42.8,1.38,24.172),1.425,.641)
        for k in [-1,1]:
            for j in range(28):
                p.rounded(self.ink,(k*(5.61+j*.515),4.144,-7.13),(.267,.069,2.661),.123,steps=3)
            for x0 in [-4.94,4.94]:
                p.cyl(self.ink,(x0,4.145,1.151+4.94*k),.336,.064,26)
                p.cyl(self.satin,(x0,4.174,1.151+4.94*k),.253,.088,26,inner=.168)
        bevelrect(p,self.ink,(0,4.159,9.5),(16.18,.259,8.244),.622,.123)
        bevelrect(p,self.char,(0,4.283,9.566),(15.92,.66,7.913),.403,.171)
        p.cyl(self.black,(0,4.479,5.886),.337,15.96,18,.044,rz(pi/2))
        for i,kind in enumerate(['hdmi','hdmi','usb','dc']):
            self.ports_row(p.sub((9.38+i*2.913,4.15,.56)),kind)
        label=labelmat(self.f,'T22 Backplate',(640,190),'1d1d21','e4ddcc','LUMEN    T22    /    DC 12 V',.217,'consolab')
        p.plate(label,(-13.51,4.168,3.128),10.62,3.145)
        self.screws(p,sites,3.13)
        self.finish(p)
    def build(self):
        getattr(self,self.key)()
        self.save()

if __name__=='__main__':
    for key in ['console','pc','tv']:
        if len(sys.argv)<3 or key in sys.argv[2:]:
            for far in [True,False]:
                Hardware(key,Path(sys.argv[1]),far).build()
