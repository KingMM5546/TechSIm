"""Second assembly series for the TechSim field notebook.

All dimensions are in the original model's centimetres. Extract the seated
mesh and substrate once with production/seat_plates.gd and --fixture. This
file moves only the selected removable assembly, or its lifted corner, and
builds macro details in the normally hidden seat. The two photos of each
device share the same source materials, optics and color transform.

blender -b -t 2 --factory-startup --disable-autoexec --python-exit-code 1 -P production/seat_plates.py -- --sample --joint --width 560 pad pc
blender -b -t 2 --factory-startup --disable-autoexec --python-exit-code 1 -P production/seat_plates.py -- --publish --joint --small-tiles --samples 3

The identity comes from bench/modules.gd. Physical source transforms use
the same deck and height compression as the game. The desktop side panel
and speaker retainer are cut away in these views to show their otherwise
hidden seats. On flexible cables, one end remains fixed at its original
plug while the opposite end follows the moving assembly. Added contacts,
liners, guide posts and carriers belong only to this teaching illustration.
Use production/seat_plates_check.py --source for the two completed series.
"""
from pathlib import Path
import sys
import math
from collections import defaultdict
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
sys.dont_write_bytecode=True
import model_plates as camera

camera.DATA=camera.ROOT/"build/three/seat_sources"
camera.PREVIEW=camera.ROOT/"build/three/seat_previews"
camera.PUBLISH=camera.ROOT/"assets/plates/seats"

GOLD=("e7a93b",.81,.32)
BRASS=("ad7840",.77,.41)
TIN=("c8ced0",.78,.34)
PEWTER=("7a8589",.67,.41)
COPPER=("c86b33",.77,.32)
INK=("172129",.06,.57)
HOLE=("09151c",.02,.86)
FELT=("23383a",.02,.82)
BLACK=("2b3133",.08,.56)
CREAM=("e2d8ba",.09,.43)
MINT=("82c5af",.13,.49)
AMBER=("e09638",.14,.38)
SILK=("d9cdae",.05,.66)
RED=("da5635",.08,.42)
COBALT=("2e5773",.19,.53)
GREEN=("205e4c",.21,.58)
CELL=("bdc6cb",.24,.39)
CM=camera.CM
rad=math.radians

class Fixture:
    """Socket hardware batched by finish, no duplicate copies of devices."""
    def __init__(self,sc,kind):
        self.kind=kind
        self.sc=sc
        self.nodes=[]
        self.groups=defaultdict(lambda: [[],[]])
        self.spec,self.palette=camera.unpack(sc,kind,lambda obj,row:self.nodes.append((obj,row)))
        self.part=self.spec["purpose"]
        self.scale=self.spec["lift"]
        self.level=self.spec["deck"]+.127*self.scale if self.spec["deck"] else 0.
        self.offset=Matrix.Identity(4)
        self.attached=None
        self.also=[]
        self.fixed_materials=[]
        self.focus_offset=0.
        self.skip=[]
        self.cutaway=[]
        self.drift=None

    def point(self,x,z,h):
        return Vector((x,-z,self.level+h*self.scale))*CM

    def pose(self,at,lean_x=0.,lean_z=0.,yaw=0.,shift=(0.,0.,0.),only=None):
        # Hinge in the original device's local space, so the low edge stays
        # in registration and the opposite edge reveals the contacts.
        turn=lambda a,axis: Matrix.Rotation(-rad(a),4,axis)
        origin=self.point(*at)
        p=self.point(*shift)-self.point(0.,0.,0.)
        self.offset=(Matrix.Translation(origin+p) @ turn(yaw,"Z") @
                     turn(lean_x,"Y") @ turn(lean_z,"X") @ Matrix.Translation(-origin))
        self.attached=only

    def layers(self,tint,levels,ride=False):
        verts,faces=self.groups[(tint,ride)]
        base=len(verts)
        n=len(levels[0])
        for loop in levels:
            assert len(loop)==n
            verts.extend(loop)
        faces.append(tuple(range(base+n-1,base-1,-1)))
        for i in range(len(levels)-1):
            for j in range(n):
                a=base+i*n+j
                b=base+i*n+(j+1)%n
                faces.append((a,b,b+n,a+n))
        top=base+n*(len(levels)-1)
        faces.append(tuple(range(top,top+n)))

    def slab(self,x,z,h,w,d,t,col,r=.025,ride=False,yaw=0):
        # A real rolled bevel retains a narrow strip-light highlight at 2K.
        radii=r if isinstance(r,tuple) else (r,)*4
        radii=[max(.0001,min(a,w*.48,d*.48)) for a in radii]
        edge=min(min(radii)*.56,t*.39,.041)
        C,S=math.cos(rad(yaw)),math.sin(rad(yaw))
        n=12 if max(radii)>.78 else 6 if max(radii)>.09 else 3
        def ring(u,inset):
            output=[]
            for corner,r in enumerate(radii):
                cx=(w*.5-r)*(1 if corner in (0,3) else -1)
                cy=(d*.5-r)*(1 if corner<2 else -1)
                for k in range(n+1):
                    a=(corner+k/n)*math.pi*.5
                    px,py=cx+(r-inset)*math.cos(a),cy+(r-inset)*math.sin(a)
                    output.append(self.point(x+C*px+S*py,z+S*px-C*py,h+u))
            return output
        self.layers(col,[ring(0,edge),ring(edge,0.),ring(t-edge,0.),ring(t,edge)],ride)

    def stud(self,x,z,h,r,t,col,ride=False):
        edge=min(r*.088,t*.29,.026)
        n=48 if r>.18 else 24
        def loop(u,R):
            return [self.point(x+R*math.cos(k*math.tau/n),z-R*math.sin(k*math.tau/n),h+u) for k in range(n)]
        self.layers(col,[loop(0.,r-edge),loop(edge,r),loop(t-edge,r),loop(t,r-edge)],ride)

    def screw(self,x,z,h,r=.22,ride=False):
        self.stud(x,z,h,r*1.32,.049,BLACK,ride)
        self.stud(x,z,h+.039,r*1.22,.031,PEWTER,ride)
        self.stud(x,z,h+.056,r,.085,TIN,ride)
        for angle in (24,114):
            self.slab(x,z,h+.139,r*1.36,r*.32,.012,INK,r*.084,ride,angle)

    def peg(self,x,z,h=0.,t=.38,r=.192):
        self.stud(x,z,h,r*1.41,.076,BLACK)
        self.stud(x,z,h+.057,r,.103,BRASS)
        self.stud(x,z,h+.144,r*.82,t-.128,GOLD)
        self.stud(x,z,h+t+.008,r*.47,.019,INK)
        self.stud(x,z,h+t+.024,r*.31,.007,HOLE)

    def via(self,x,z,h,r=.118,ride=True):
        self.stud(x,z,h,r,.024,GOLD,ride)
        self.stud(x,z,h+.018,r*.63,.011,BLACK,ride)
        self.stud(x,z,h+.027,r*.42,.006,HOLE,ride)

    def smd(self,x,z,h,n,step=.31,ride=True,side=False):
        for i in range(n):
            u=(i-(n-1)*.5)*step
            X=x+(0 if side else u)
            Z=z+(u if side else 0)
            self.slab(X,Z,h,.285 if side else .161,.161 if side else .285,.052,TIN,.016,ride)
            self.slab(X,Z,h+.046,.163,.139,.060,BLACK if i%3==1 else ("a68660",.06,.53),.011,ride)

    def teeth(self,x,z,h,count=9,pitch=.203,side=False,ride=False,deep=.47):
        for i in range(count):
            u=(i-(count-1)*.5)*pitch
            self.slab(x+(0. if side else u),z+(u if side else 0.),h,
                      deep if side else pitch*.57,pitch*.57 if side else deep,.033,GOLD,.025,ride)

    def header(self,x,z,h=0.,count=8,side=False,body=INK,pitch=.224):
        w=count*pitch+.307
        def lay(w,d,t,u,col,bevel):
            self.slab(x,z,h+u,d if side else w,w if side else d,t,col,bevel)
        lay(w,.644,.148,0.,body,.057)
        lay(w-.16,.435,.064,.144,HOLE,.034)
        self.teeth(x,z,h+.205,count,pitch,side,False,.32)
        for i in (-1,1):
            u=i*(w*.5-.103)
            self.slab(x+(0 if side else u),z+(u if side else 0),h+.14,
                      .55 if side else .17,.17 if side else .55,.14,TIN,.028)

    def mat(self,x,z,w,d,h=.02,r=.17):
        self.slab(x,z,h,w,d,.103,FELT,r)
        inset=tuple(max(.022,a-.08) for a in r) if isinstance(r,tuple) else max(.022,r-.08)
        self.slab(x,z,h+.094,w-.16,d-.16,.038,HOLE,inset)

    def deform(self,obj,weight):
        # Preserve the fixed end of a cable while its other end follows a
        # tilted module. No changes are made to the source mesh or UVs.
        for v in obj.data.vertices:
            x,y,z=v.co/CM
            t=max(0.,min(1.,weight(x,-y,z)))
            t=t*t*(3.-2.*t)
            if t>.00001: v.co=v.co.lerp(self.offset@v.co,t)
        obj.data.update()
        return True

    def end(self,shot):
        moved=0
        for obj,row in self.nodes:
            name=row["name"]
            if name in self.skip:
                obj.hide_render=True
                continue
            if any(name.startswith(n) for n in self.cutaway):
                obj.visible_camera=False
                obj.visible_shadow=False
            if not row["moving"] and not any(name.startswith(n) for n in self.also): continue
            if row.get("tag","") in self.fixed_materials: continue
            if self.attached and not any(name.startswith(prefix) for prefix in self.attached): continue
            if self.drift and self.drift(obj,name):
                moved+=1
                continue
            obj.matrix_world=self.offset
            moved+=1
        assert moved,(self.kind,self.part,self.attached)
        for (color,ride),(points,faces) in self.groups.items():
            mesh=bpy.data.meshes.new("Seat detail")
            mesh.from_pydata(points,[],faces)
            mesh.update()
            col,metal,rough=color
            mat=camera.material(dict(albedo=col,metal=metal,rough=rough),self.palette)
            mesh.materials.append(mat)
            obj=bpy.data.objects.new(("Carrier " if ride else "Seat ")+col,mesh)
            self.sc.collection.objects.link(obj)
            if ride: obj.matrix_world=self.offset
        width,az,el,aim,aperture=shot
        x,z,h=aim
        self.spec["focus"]=[x,self.level+self.scale*h,z]
        self.spec["focus_offset"]=self.focus_offset
        print("Lifted",moved,"source surfaces",self.part,"for",self.kind,flush=True)
        return self.spec,self.palette,(width,az,el,(0.,0.,0.),aperture)


def pad(f):
    # The right eccentric motor and its two moulded rails are the original
    # controller parts. Expose the rubber isolator and spring contacts below.
    f.pose((5.6,.38,1.91),lean_x=3.2,lean_z=13.,yaw=4.,shift=(-.11,-.03,.23))
    f.slab(5.997,1.731,1.737,1.469,2.558,.186,FELT,.212,False,-17.36)
    for u in (-1,1):
        f.slab(5.997+u*.563,1.731-u*.176,1.87,.197,1.493,.526,BLACK,.077,False,-17.36)
        f.slab(6.36+u*.313,2.833-u*.105,2.239,.263,.622,.166,BRASS,.085,False,-17.36)
        f.slab(6.36+u*.313,2.89-u*.105,2.385,.177,.257,.059,GOLD,.035,False,-17.36)
    f.focus_offset=-.432
    return (7.27,-52,43,(5.72,1.84,2.773),10.7)

def gpu(f):
    # Three memory packages travel together on the removable bank.
    f.pose((12.58,.1,.02),lean_x=-13.6,lean_z=1.1,yaw=-2.1,shift=(.09,-.06,.328))
    # Both outer corners clear the pillars at x=12.35, z=±5.24.
    f.mat(10.11,.05,5.736,10.45,.02,(2.417,.272,.272,2.417))
    f.slab(10.14,.079,-.139,5.618,10.311,.173,COBALT,(2.292,.265,.265,2.292),True)
    f.slab(10.14,.079,.012,5.497,10.173,.026,GREEN,(2.231,.216,.216,2.231),True)
    for x in (7.62,11.837):
        for z in ((-4.689,4.791) if x<10. else (-4.205,4.311)):
            f.via(x,z,.047,.16)
            f.peg(x,z,.161,.429,.163)
    for z in (-3.3,.07,3.417):
        f.smd(11.189,z,.049,7,.317,True,True)
        f.teeth(7.55,z,.049,9,.261,True,True,.323)
        f.header(7.486,z,.15,9,True,INK,.261)
    return (14.1,-69,35,(9.31,.052,1.045),7.)

def camera_slot(f):
    f.pose((5.638,1.172,.02),lean_x=1.8,lean_z=15.7,yaw=-4.,shift=(.075,-.063,.173))
    f.mat(5.735,2.356,2.137,2.614)
    f.header(5.743,3.498,.147,8,False,CREAM,.19)
    f.slab(5.714,2.341,-.115,2.02,2.486,.15,GREEN,.159,True)
    for x in (4.919,6.509):
        for z in (1.307,3.354):
            f.via(x,z,.044,.107)
            f.peg(x,z,.13,.207,.093)
    f.slab(5.708,3.166,.086,1.297,.301,.123,HOLE,.034,True)
    f.slab(5.67,3.268,.142,1.106,.334,.071,COBALT,.034,True)
    f.teeth(5.627,3.398,.209,7,.12,False,True,.093)
    f.slab(5.694,1.86,.302,.842,.321,.026,PEWTER,.032,True)
    f.slab(5.694,1.86,.318,.719,.172,.009,BLACK,.017,True)
    for i in range(4):
        f.slab(5.336+i*.245,2.338,.3,.12,.461,.016,PEWTER,.04,True)
    f.focus_offset=-.258
    return (5.323,-52,47,(5.646,2.678,.57),12.2)

def keyboard(f):
    f.pose((9.201,3.74,.012),lean_x=11.9,lean_z=2.65,yaw=-3.5,shift=(.0,-.094,.355))
    f.mat(11.712,3.805,5.567,4.33)
    f.slab(11.752,3.827,-.128,5.419,4.188,.177,GREEN,.387,True)
    for x in (9.494,14.009):
        for z in (2.193,5.47):
            f.via(x,z,.058,.207)
            f.peg(x,z,.165,.425,.169)
    f.screw(9.496,2.188,.084,.169,True)
    f.header(14.127,3.829,.14,9,True,CREAM)
    f.smd(9.496,3.842,.055,7,.3,True,True)
    f.smd(14.006,3.823,.055,7,.311,True,True)
    f.slab(11.733,5.451,.083,2.641,1.041,.641,TIN,.182,True)
    f.slab(11.733,5.982,.402,2.315,.089,.391,INK,.042,True)
    f.slab(11.733,6.033,.522,2.106,.042,.112,COBALT,.017,True)
    f.teeth(11.733,6.05,.605,12,.158,False,True,.042)
    for x in (11.152,12.342):
        f.slab(x,5.33,.723,.335,.251,.019,BLACK,.035,True)
    f.focus_offset=-.454
    return (9.82,32,32,(11.767,4.063,.801),10.2)

def pc(f):
    # Show through the chassis opening. The second board inclines with
    # its chip and contact surfaces, while both socket bodies stay level.
    f.cutaway=["Base","frame","aux3","aux6","aux7","stud_aux3","stud_aux6","stud_aux7"]
    f.fixed_materials=["pc ivory","pc jack"]
    f.pose((5.071,-12.491,3.66),lean_z=7.1,shift=(.021,.028,.06))
    for i in range(68):
        z=-12.359+i*.175
        if -6.46<z<-5.958: continue
        f.slab(5.163,z,3.647,.034,.125,.53,GOLD,.015,True)
        f.slab(5.166,z+.075,3.654,.028,.041,.51,GREEN,.011,True)
        if i%2==0:
            f.slab(5.266,z,3.543,.386,.154,.063,PEWTER,.012)
    for z in (-12.23,-6.19,-.617):
        f.slab(5.426,z,3.524,.212,.391,.251,CREAM,.055)
    return (16.59,79,31,(5.025,-5.852,5.849),8.64)

def tv(f):
    # Frame the right-hand end of the driver. The middle-mounted ribbon
    # remains cabled and the screw travels with its own mounting hole.
    f.pose((.313,12.37,1.816),lean_x=3.79,lean_z=.32)
    f.also=["stud_aux0"]
    f.drift=lambda obj,name:f.deform(obj,lambda x,z,h:(x-.1)/5.)
    f.mat(13.641,12.272,14.251,2.883,1.709)
    for x in (8.336,19.878):
        f.peg(x,12.746,1.822,.472,.244)
    for i in range(3):
        f.header(11.148+i*2.781,13.472,1.841,14,False,BLACK,.157)
    return (15.88,18,28,(14.521,12.138,2.473),7.56)

def console(f):
    f.pose((-10.5,-4.692,2.97),lean_x=4.5,lean_z=7.8,yaw=-1.7,shift=(.06,-.264,.2))
    f.also=["stud_aux3"]
    f.drift=lambda obj,name:name=="Lead" and f.deform(obj,lambda x,z,h:1.-(x+2.479)/2.842)
    for x in (-10.627,-1.785):
        for z in (-4.692,4.15):
            f.peg(x,z,2.794,.646,.413)
    f.slab(-5.942,4.778,2.719,7.112,.907,.247,BLACK,.162)
    f.header(-4.447,4.978,2.981,5,False,CREAM,.37)
    f.focus_offset=-.618
    return (18.92,28,32,(-5.21,1.761,4.58),9.47)

def radio(f):
    f.pose((-6.212,-3.471,.05),lean_x=-1.57,lean_z=10.3,yaw=2.1,shift=(.11,-.106,.272))
    f.stud(-5.319,-.502,.031,3.76,.127,FELT)
    f.stud(-5.319,-.502,.142,3.59,.096,INK)
    for theta in (-54,54,127,214):
        x,z=-5.319+math.sin(rad(theta))*3.685,-.502+math.cos(rad(theta))*3.685
        f.peg(x,z,.051,.364,.202)
        f.stud(x,z,.088,.319,.137,PEWTER,True)
        f.via(x,z,.217,.169)
    f.header(-5.424,2.987,.163,3,False,BLACK,.378)
    f.focus_offset=-.626
    return (13.38,-19,31,(-5.298,-.016,.981),10.19)

def mouse(f):
    f.pose((-1.824,-.326,.121),lean_x=9.13,lean_z=12.3,yaw=4.68,shift=(.033,-.12,.225))
    f.mat(-.944,.713,2.504,2.691,.018,.386)
    f.slab(-1.024,.731,-.13,2.439,2.597,.157,COBALT,.314,True)
    for x in (-2.022,-.054):
        for z in (-.361,1.807):
            f.via(x,z,.033,.143)
            f.peg(x,z,.148,.217,.112)
    f.header(-.949,1.839,.154,7,False,INK,.211)
    f.focus_offset=-.379
    return (6.221,26,34,(-.944,.827,.537),12.48)

def router(f):
    # Pin each end at the antenna feed. Only the right-end snap and
    # its short, flexible last section are dislodged.
    f.pose((3.76,-2.611,.433),lean_x=-14.7,lean_z=13.8,yaw=-5.7,
           shift=(.596,.034,.27),only=["router_wire1","router_stud1"])
    f.drift=lambda obj,name:name.startswith("router_wire") and f.deform(obj,lambda x,z,h:(5.01-x)/1.342)
    f.stud(2.659,-2.631,.116,.486,.069,PEWTER)
    for i in range(12):
        a=math.tau*i/12.
        f.stud(2.659+.426*math.cos(a),-2.631+.426*math.sin(a),.18,.038,.017,TIN)
    return (6.23,17,36,(3.293,-2.711,.756),12.33)

def player(f):
    f.pose((1.105,2.56,.039),lean_x=13.1,lean_z=3.2,yaw=-7.,shift=(.14,-.159,.261))
    f.also=["player_belt"]
    f.drift=lambda obj,name:name.startswith("player_belt") and f.deform(obj,lambda x,z,h:(x+.738)/2.64)
    f.stud(2.317,2.521,.032,1.583,.138,INK)
    f.stud(2.317,2.521,.155,1.439,.069,PEWTER)
    for a in (-36,84,201):
        x,z=2.317+math.sin(rad(a))*1.694,2.521+math.cos(rad(a))*1.694
        f.peg(x,z,.074,.35,.175)
        f.stud(x,z,.071,.364,.135,TIN,True)
        f.via(x,z,.187,.18)
        f.slab((x+2.317)*.5,(z+2.521)*.5,.074,.465,1.703,.117,PEWTER,.151,True,-a)
    f.header(3.603,3.305,.076,3,False,CREAM,.239)
    f.focus_offset=-.278
    return (7.81,36,39,(2.293,2.651,.629),11.8)

def speaker(f):
    # Look under the fabric retainer, at the split of the two crossover
    # conductors. Keep the original lead attached to the left driver.
    f.skip=["speaker_strap"]
    f.pose((-1.212,-2.651,.481),lean_x=18.,lean_z=3.6,yaw=-7.8,
           shift=(-.127,-.131,.224),only=["speaker_pair","speaker_plug"])
    f.drift=lambda obj,name:name.startswith("speaker_pair") and f.deform(obj,lambda x,z,h:(x+2.793)/1.609)
    f.teeth(-.619,-2.515,.488,6,.193,False,False,.416)
    for x in (-1.467,.235):
        f.slab(x,-2.608,.023,.163,1.058,.38,PEWTER,.071)
        f.slab(x,-2.362,.394,.145,.397,.113,TIN,.063)
    return (5.317,14,31,(-1.003,-2.39,.664),11.6)

def reader(f):
    f.pose((-5.529,-2.169,.067),lean_x=7.54,lean_z=.794,yaw=2.9,shift=(-.176,-.101,.611))
    f.mat(-1.196,-2.142,9.146,11.605)
    f.slab(-1.19,-2.198,-.146,8.983,11.37,.194,GREEN,.233,True)
    for z in (-7.182,3.048):
        f.slab(-1.205,z,.166,8.398,.243,.196,BLACK,.089)
        for x in (-5.298,2.767):
            f.peg(x,z,.18,.451,.205)
            f.via(x,z,.323,.184)
    for i in range(3):
        z=-5.113+3.132*i
        f.header(3.224,z,.193,14,True,INK,.185)
        f.teeth(3.131,z,-.127,14,.185,True,True,.139)
    f.slab(1.634,-1.896,.354,.168,4.237,.08,PEWTER,.069,True)
    f.focus_offset=-.814
    return (17.6,67,31,(.74,-1.44,1.46),8.8)

def phone(f):
    f.pose((2.42,4.432,.0),lean_x=-13.55,lean_z=4.3,yaw=-5.2,shift=(.081,-.205,.457))
    f.mat(.0,5.27,5.899,3.143)
    f.slab(.0,5.239,-.022,5.789,3.123,.19,GREEN,.226,True)
    f.slab(.0,6.533,.22,2.447,.444,.54,PEWTER,.165,True)
    f.slab(.0,6.761,.289,2.249,.078,.354,INK,.036,True)
    f.slab(.0,6.817,.418,1.996,.064,.122,COBALT,.031,True)
    f.teeth(0,6.849,.506,10,.174,False,True,.054)
    for u in (-1,1):
        f.smd(2.56*u,5.281,.176,5,.304,True,True)
        for z in (4.139,6.389):
            f.peg(2.542*u,z,.163,.524,.182)
            f.via(2.542*u,z,.177,.178)
        f.screw(1.714*u,4.524,1.035,.139,True)
    f.header(-2.936,5.263,.145,8,True,CREAM,.214)
    f.focus_offset=-.627
    return (9.876,-61,39,(-.458,5.271,1.27),11.6)

def tablet(f):
    # A skewed pouch in its own well. Leave the adjacent cell seated for a
    # direct comparison and expose the amber contact strip on the lifted side.
    f.pose((5.682,1.763,.073),lean_x=-10.5,lean_z=1.47,yaw=-3.32,shift=(.153,-.234,.551))
    f.mat(3.102,2.513,5.846,15.218,.028,.235)
    for z in (-4.461,9.417):
        f.slab(3.123,z,.154,5.616,.611,.196,BLACK,.123)
        f.slab(3.123,z,.329,3.412,.216,.135,AMBER,.067)
        f.slab(3.123,z,.405,3.429,.384,.043,PEWTER,.064,True)
    for z in (-2.387,.929,4.256,7.571):
        f.header(.42,z,.161,5,True,INK,.393)
        f.slab(.618,z,.383,.309,1.983,.089,COPPER,.092,True)
    return (17.898,-72,36,(2.285,2.263,1.665),7.18)

def arcade(f):
    # The return spring is healthy. Show a gate ear missing its locating
    # post, with the actual switch stack and stick still fitted underneath.
    f.pose((-3.291,1.617,.798),lean_x=11.38,lean_z=1.63,yaw=-5.371,
           shift=(.012,.072,.066),only=["arcade_gate"])
    for x in (-3.291,3.291):
        f.peg(x,1.617,.184,.627,.312)
        f.stud(x,1.617,1.117,.411,.052,PEWTER,True)
        if x<0: f.screw(x,1.617,1.169,.246,True)
        else: f.via(x,1.617,1.164,.305)
    f.focus_offset=-.506
    return (11.953,32,29,(.692,1.55,1.112),9.77)

def handheld(f):
    f.pose((6.817,-.589,.232),lean_x=6.6,lean_z=11.34,yaw=-6.93,
           shift=(.071,-.128,.203),only=["handheld_module","handheld_ribbon"])
    f.drift=lambda obj,name:name.startswith("handheld_ribbon") and f.deform(obj,lambda x,z,h:(x-5.002)/1.816)
    f.slab(8.729,1.216,.182,3.945,3.736,.084,GREEN,.382,True)
    f.header(8.692,2.947,.209,7,False,INK,.191)
    for x in (7.311,10.142):
        f.via(x,2.611,.593,.279)
    f.focus_offset=-.508
    return (8.671,-7,36,(8.327,1.524,.806),11.63)

def synth(f):
    # The four capacitors and voice chip belong to bank B together.
    f.pose((11.01,-6.108,.182),lean_x=1.34,lean_z=10.01,yaw=3.91,shift=(.101,-.071,.435))
    f.mat(11.062,-2.055,9.019,8.902)
    f.slab(11.06,-2.033,-.143,8.919,8.888,.171,GREEN,.327,True)
    for x in (7.041,15.078):
        for z in (-6.137,2.033):
            f.peg(x,z,.171,.429,.172)
            f.via(x,z,.034,.185)
    for i in range(3):
        x=8.322+i*1.376
        f.smd(x,-4.677,.057,4,.307)
        f.smd(x,-.182,.057,4,.307)
    f.slab(9.625,.833,.033,4.197,.921,.115,INK,.109,True)
    f.teeth(9.649,1.744,.033,19,.227,False,True,.741)
    f.header(9.649,2.198,.131,19,False,BLACK,.227)
    f.screw(7.049,-6.138,.031,.189,True)
    f.screw(15.078,-6.138,.031,.189,True)
    for z in (-4.37,-1.333,.916):
        f.smd(12.017,z,.044,6,.278,True,True)
    f.focus_offset=-.612
    return (15.828,21,37,(10.953,-1.17,1.064),9.61)

def laptop(f):
    # The fan and its perimeter are part of the same removable cooling
    # assembly as the two copper pipes. Deflect the housing at the gasket
    # without disturbing the adjacent board components.
    x,z=10.663,-4.322
    f.pose((7.296,-6.342,.029),lean_x=6.536,lean_z=5.021,yaw=4.35,shift=(-.171,-.206,.241))
    f.drift=lambda obj,name:f.deform(obj,lambda u,v,h:(4.416-math.hypot(u-x,v-z))/.287)
    f.stud(x,z,.013,4.186,.147,FELT)
    f.stud(x,z,.148,4.048,.069,HOLE)
    for a in (-44,34,125,212):
        u=x+4.186*math.cos(rad(a))
        v=z+4.186*math.sin(rad(a))
        f.peg(u,v,.165,.396,.213)
        f.stud(u,v,.109,.416,.149,BLACK,True)
        f.via(u,v,.246,.196)
    f.header(x+.291,z+3.911,.192,5,False,CREAM,.291)
    f.focus_offset=-.686
    return (15.041,24,33,(10.471,-3.923,.836),9.71)

def mini(f):
    f.pose((-4.991,-3.691,.601),lean_x=4.121,lean_z=8.54,yaw=3.118,
           shift=(.0,-.169,.213),only=["mini_pod","mini_wire"])
    f.drift=lambda obj,name:name.startswith("mini_wire") and f.deform(obj,lambda x,z,h:(.331-x)/3.573)
    for x in (-6.484,-.817):
        for z in (-3.523,1.973):
            f.peg(x,z,.378,.342,.193)
            f.via(x,z,.752,.168)
    f.header(-.357,.783,.421,5,True,CREAM,.235)
    f.focus_offset=-.741
    return (11.903,27,28,(-3.023,.125,1.114),9.7)

STAGES={"pad":pad,"camera":camera_slot,"gpu":gpu,"keyboard":keyboard,
        "pc":pc,"tv":tv,"console":console,"radio":radio,
        "mouse":mouse,"router":router,"player":player,
        "speaker":speaker,"reader":reader,"phone":phone,"tablet":tablet,
        "arcade":arcade,"handheld":handheld,"synth":synth,"laptop":laptop,"mini":mini}

def stage(sc,kind):
    fixture=Fixture(sc,kind)
    return fixture.end(STAGES[kind](fixture))

if __name__=="__main__": camera.run(STAGES,stage)

