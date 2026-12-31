"""Second-bay authoring. Build from the repo root with the approved shop kit."""
from pathlib import Path
import sys
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'production/environment'))
import kit
from kit import *
from workwall import cabinet,books,spools,archive,blueprint
from rest import pothos,mug,amber_lamp
from hashlib import sha256
import argparse

DIR = ROOT / 'garage/fittings'
SURFACE = ROOT / 'assets/environment/surface'
DARK = '192822'
JADE = '215348'
TAB = 'e5a442'
WHITE = 'ded8c7'
RUST = 'ad5630'

class Region(Part):
    # Moving groups bake their own internal occlusion away from the room.
    def flush(self):
        if self.name in self.file.origins:
            shift=self.file.origins[self.name]
            for vs,*_ in self.groups.values():
                for v in vs: v-=shift
        super().flush()

class Bay(Shop):
    def __init__(self):
        super().__init__(DIR)
        self.origins={}
    def group(self,name,at=(0,0,0),rot=None):
        assert name not in [r.name for r in self.regions]
        g=Region(self,name,at,rot)
        self.regions.append(g)
        return g
    def movable(self,name):
        origin=np.array([32.+len(self.origins)*6.,0,0])
        self.origins[name]=origin
        return self.group(name,origin)
    def texture(self,image,key,quality=94):
        # Never write an existing reference texture. Import by relative path.
        base=re.sub('[^a-z0-9]+','_',key.lower()).strip('_')
        for ext in ['.jpg','.png']:
            name=base+ext
            if (SURFACE/name).is_file():
                if key not in self.textures:
                    uri='../../assets/environment/surface/'+name
                    self.textures[key]=self.put('textures',{'source':self.put('images',{'name':key,'uri':uri})})
                return self.textures[key]
        return super().texture(image,key,quality)

def make(name,build,rays):
    f=Bay()
    build(f)
    f.bake(rays)
    path=DIR/(name+'.glb')
    f.save(path)
    print(sha256(path.read_bytes()).hexdigest(),flush=True)
    opt=path.with_suffix('.glb.import')
    if not opt.exists():
        opt.write_text('[remap]\nimporter="scene"\ntype="PackedScene"\n[params]\nmeshes/generate_lods=false\nmeshes/light_baking=1\nmeshes/force_disable_compression=true\n',encoding='utf8')

def wheels(p,w,d):
    for x in [-w/2,w/2]:
        for z in [-d/2,d/2]:
            g=p.sub((x,.046,z),ry(.16 if x*z>0 else -.21))
            g.box(metal('888b89'),(0,.029,0),(.073,.058,.063),.006)
            for side in [-1,1]:
                h=g.sub((side*.037,0,0),rz(pi/2))
                h.cyl(cable(),(0,0,0),.046,.029,16,.004)
                h.cyl(metal(),(0,0,0),.032,.033,12,.003)
                h.cyl(brass(),(0,0,0),.012,.04,12,.003)

def drawer_cart(p):
    wheels(p,.438,.392)
    cabinet(p.sub((0,.094,0)),.604,.542,.708,GREEN)
    for s in (-1,1):
        h=p.sub((s*.283,.7,0),ry(s*pi/2))
        h.pull((0,0,0),.251,metal('7b8078'))
    p.box(cable(),(0,.808,-.037),(.511,.013,.368),.005)
    for i,tint in enumerate(['693922','cb8139','345d4a']):
        cover=p.sub((-.058,.818+i*.049,-.021),ry((i-1)*.13-.12))
        cover.box(paper('e7d5b5'),(0,.021,0),(.238,.039,.303),.004)
        for h in (0,.042):cover.box(cloth(tint),(0,h,0),(.249,.006,.318),.002)
        cover.box(cloth(tint),(0,.021,.155),(.249,.045,.014),.005)
        cover.box(paper(PAPER),(-.043,.022,.163),(.099,.018,.002))
        for s in (-1,1):cover.box(brass(),(s*.101,.022,.163),(.005,.038,.002))
    p.cyl(brass('b88b4b'),(.18,.867,-.089),.041,.098,16,.004,inner=.038)
    for i in range(4):
        g=p.sub((.166+i*.009,.825,-.097+.011*(i%2)),rz(.176-.13*i))
        g.cyl(['dc5424','27564c','d89b2c','512d23'][i],(0,.089,0),.005,.17,8)
        g.cyl(oak(),(0,.178,0),.005,.011,8,top=.001)
        g.cyl(cable(),(0,.184,0),.001,.004,6)

def reading_lamp(p):
    p.lathe(paint('23423a'),(0,0,0),[(0,0),(.197,0),(.204,.009),(.204,.029),(.196,.041),(.15,.046),(.082,.059),(.057,.102),(0,.105)],28)
    p.cyl(brass(),(0,.035,0),.201,.008,28)
    p.cyl(brass('b88149'),(0,.717,0),.022,1.362,18,.002)
    for y in (.117,.169,1.362,1.401):
        p.cyl(brass(),(0,y,0),.035,.022,16,.003)
    p.cyl(oak(),(0,.264,0),.031,.18,20,.005)
    p.cable(brass(),[(0,1.417+.147*sin(a),.115*(1-cos(a))) for a in np.linspace(0,pi,18)],.017)
    q=p.sub((0,1.42,.23),rx(-.218))
    shade(q,(0,-.172,0),.183,.129,'32604f')
    q.cyl(brass(),(0,0,0),.049,.071,20,.004)
    for i in range(12):
        q.bead(brass(),(.084,-.105-.018*i,-.032),.005,8)
    q.bead(oak(),(.084,-.319,-.032),.009,12,scale=(1,2,1))

def mini_table(p):
    p.box(oak(),(0,.681,0),(.636,.057,.616),.014)
    p.box(brass('bd8b4b'),(0,.639,0),(.592,.029,.573),.005)
    for x in (-1,1):
        for z in (-1,1):
            q=p.sub((x*.241,0,z*.232))
            q.cyl(oak('b4906c'),(0,.333,0),.023,.614,12,.004,top=.033)
            q.cyl(brass(),(0,.028,0),.026,.056,12,.003)
    p.box(paint('28483b'),(0,.559,0),(.55,.144,.542),.008)
    p.box(oak('b8926d'),(0,.557,.274),(.478,.103,.031),.006)
    p.pull((0,.557,.283),.117)
    p.box(oak('bd9578'),(0,.156,0),(.531,.027,.518),.006)
    books(p,(-.181,.17,0),4,81,.289)

def full_arcade(p):
    # Same original cabinet silhouette, extended to a freestanding floor model.
    p.box(cable(),(0,.036,0),(.581,.072,.544),.012)
    p.box(oak(),(0,.385,0),(.565,.69,.499),.013)
    p.box(DEEP,(0,.389,.252),(.484,.64,.026),.008)
    p.frame(brass('a4723d'),(0,.389,.268),.441,.58,.007,.006)
    p.box(cable(),(0,.478,.269),(.203,.227,.029),.011)
    for x in (-.047,.047):
        p.box(metal(),(x,.483,.289),(.071,.143,.015),.005)
        p.box('b84231',(x,.529,.298),(.051,.04,.018),.002)
        p.box(cable(),(x,.529,.309),(.032,.005,.005))
        p.box(cable(),(x,.437,.299),(.046,.038,.016),.002)
    for x in (-1,1):
        q=p.sub((x*.282,.36,0),ry(x*pi/2))
        q.box(paint(TEAL),(0,0,0),(.442,.552,.009),.004)
        for j,c in enumerate([RUST,YELLOW,IVORY]):
            q.box(c,(0,(j-1)*.035,.011),(.392,.024,.012),.002,rz(.53))
    # Manufacture the same deck at full-size, keeping surface grain in metres.
    from rest import arcade
    q=p.sub((0,.73,0))
    before={m:len(g[0]) for m,g in q.groups.items()}
    arcade(q)
    for m,g in q.groups.items():
        for v in g[0][before.get(m,0):]:
            v[:]=(v-q.origin)*1.70+q.origin
    p.box(paint('153132'),(0,1.482,-.083),(.61,.153,.337),.012)
    sign(p,(0,1.484,.092),.562,.125,'ORBIT',DEEP,'ffda80','GILB____',False)
    p.box(bulb(),(0,1.403,.082),(.503,.009,.012))

def cabinet_rail(p):
    for i in range(5):
        x=(i-2)*.628
        p.box('183028',(x,0,0),(.626,.408,.385),.006)
        p.box(GREEN,(x,0,.2),(.614,.383,.024),.004)
        p.frame(paint('31604c'),(x,.002,.212),.582,.352,.012,.011)
        p.pull((x,-.117,.22),.209)
    p.box(oak('ebc399'),(0,-.224,0),(3.173,.042,.422),.005)
    p.box(brass(),(0,-.253,.157),(3.073,.019,.051),.004)
    p.box(bulb(),(0,-.266,.157),(3.025,.008,.027),.003)

def lounge(f):
    from upholstery import couch
    from rest import arcade
    sofa=couch(f)
    mug(sofa.sub((-.162,.586,.39),ry(.126)),'eed1a3',False)
    f.proxy((4.817,.715,.634),(.433,.231,.29))
    mini=f.movable('Arcade')
    mini_table(mini)
    arcade(mini.sub((0,.711,0),ry(-.064)))
    full_arcade(f.movable('Upright'))
    reading_lamp(f.movable('Lamp'))
    drawer_cart(f.movable('Chest'))
    foam=f.movable('Foam')
    foam.cyl(paper('f4e8cb'),(0,.109,0),.06,.013,28)
    for i in range(24):
        a=i*2.399
        r=.047*sqrt(i/23)
        foam.bead(paper(['fff4db','ffe6c2','f8dfba'][i%3]),(r*cos(a),.123-.009*i/23,r*sin(a)),.017,10,scale=(1,.74,1))
    cabinet_rail(f.group('Builtins',(.64,3.093,-4.18)))
    drawer=f.group('Mail rack',(-2.45,0,-4.075))
    for x in (-.287,.512):
        q=drawer.sub((x,.379,.29))
        q.box(brass('99703c'),(0,0,0),(.581,.134,.019),.005)
        q.box(GREEN,(0,0,.011),(.538,.103,.008),.004)
        for s in (-1,1): q.screw((s*.281,0,.012),.007)
    for h in (1.71,1.185,.653):
        drawer.box(bulb(),(0,h,.344),(2.44,.009,.017))
        drawer.box(brass(),(0,h+.011,.34),(2.451,.014,.024))
    espresso=f.group('Cafe',(3.81,0,4.04),ry(pi))
    for i in range(3):
        q=espresso.sub((.72+i*.169,1.174,-.19))
        q.cyl(paint([GREEN,RUST,IVORY][i]),(0,.118,0),.071,.231,20,.008)
        q.cyl(brass(),(0,.223,0),.074,.018,20,.003)
        q.cyl(oak(),(0,.243,0),.073,.022,16,.003)
        q.bead(brass(),(0,.26,0),.017,12)
        q.box(paper(PAPER),(0,.119,.069),(.078,.063,.007),.003)
        for j in range(3):q.box(paint(GREEN),(.0,.128-.009*j,.073),(.047-.005*j,.004,.002))
    showcase=f.group('Exhibit',(3.81,0,4.04),ry(pi))
    for i,(x,y,name) in enumerate([(-.734,.606,'CIRCA 84'),(.606,.606,'MICRO'),(-.683,.143,'BOARD'),(.536,.143,'TOWER')]):
        sign(showcase,(x,y,.414),.268,.059,name,DEEP,'f8dc91','GILB____',False)
    for h in (.643,1.068):
        showcase.box(bulb(),(0,h,.386),(2.48,.006,.015))

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--only',choices=['lounge','studio','machine','carry'])
    parser.add_argument('--rays',type=int,default=48)
    args=parser.parse_args()
    assert 0<=args.rays<=144
    DIR.mkdir(parents=True,exist_ok=True)
    if not args.only or args.only=='lounge':make('lounge',lounge,args.rays)
    if not args.only or args.only=='studio':
        from studio import studio
        make('studio',studio,args.rays)
    if not args.only or args.only=='machine':
        from machine import machine
        make('machine',machine,args.rays)
    if not args.only or args.only=='carry':
        from carry import carry
        make('carry',carry,args.rays)

if __name__=='__main__':main()
