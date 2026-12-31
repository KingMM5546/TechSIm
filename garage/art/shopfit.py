"""Build 3. Components for a hand-me-down workshop that grows in place.
From the project root use production's Python venv and garage/art/cook.gd.
All movable pivots are in metres. Forward +Z faces the player at a worktop.
No texture writes. The kit reuses the approved local material and mesh recipes.
"""
from street_kit import *
from workwall import cabinet, archive, books, wear
import rest
RUST='ad4b27'
FOG='d3d8cf'
OIL='213331'
INK='142825'
MINT='70ebc9'
SUN='f5b830'
SHADE='31433e'
COAL='222623'


def steel(c='9aafa6'):return metal(c)
def ink(c=INK):return paint(c)
def glow(c=MINT):return ('aqua',c)


def fasteners(q,x,y,z,r=.006):
    for s in [-1.,1.]:
        for t in [-1.,1.]:
            q.screw((x*s,y*t,z),r,metal('9b9680'))


def oakpanel(q,span,height,d):
    q.box(oak('b6895c'),(0,0,0),(span,height,d),.006)
    for j in range(5):
        y=(j-2)*height*.2
        q.box(oak(['9e744d','a4734d','875c38','b28f6f','a77752'][j]),(0,y,d*.5),(span-.018,height*.2-.003,.027),.003)
    for side in [-1,1]:
        for y in [-.399*height,.399*height]:
            q.screw((side*(span*.5-.044),y,d*.5+.014),.01,metal('817a6c'))


def vinyl(q):
    q.cyl(cable('262420'),(0,.008,0),.196,.016,40,.002)
    for i in range(8):
        q.cyl(cable('444340' if i%2 else '282722'),(0,.015+i*.0002,0),.192-i*.016,.005,40)
    q.cyl(paper('b3472e'),(0,.021,0),.066,.003,24)
    q.cyl(paper('e3c571'),(0,.022,0),.036,.005,24)
    q.box(paper('f9df98'),(.005,.023,.037),(.052,.002,.011),.0005)
    q.cyl(metal(),(0,.027,0),.009,.018,12)


def music(f):
    p=f.movable('Stereo')
    for s in [-1,1]:
        p.box(paint(GREEN),(s*1.03,.507,0),(.105,.942,.769),.013)
        p.box(oak('cdac8b'),(s*1.027,.471,0),(.066,.844,.792),.005)
        p.box(paint(GREEN),(s*1.027,.465,.391),(.069,.868,.022),.002)
        for t in [-1,1]:
            p.box(oak('543927'),(s*1.038,.072,t*.32),(.11,.14,.12),.021)
            p.box(brass('887744'),(s*1.038,.039,t*.32),(.114,.052,.12),.014)
    p.box(oak(),(0,.98,0),(2.221,.072,.812),.009)
    p.box(brass('a7783c'),(0,.933,.36),(2.14,.021,.058),.005)
    p.box(cable('1b2822'),(0,.52,-.346),(2.041,.835,.04))
    for y in [.15,.542,.897]:
        p.box(paint('244539'),(0,y,0),(2.136,.041,.766),.004)
    for x in [-.471,.471,0]:
        p.box(ink('294135'),(x,.52,.018),(.012,.84,.69))
        p.box(brass('8d6437'),(x,.52,.369),(.012,.84,.014))
    for x in [-.955,-.405,.073,.54]:
        books(p,(x,.17,.18),6,857+int(x*222),.327)
    for s in [-1,1]:
        rest.speaker(p.sub((s*.758,1.016,-.03),ry(s*-.129)))
    rest.radio(p.sub((0,1.017,.016)))
    shelf=p.sub((0,1.919,-.185))
    shelf.box(oak(),(0,0,0),(2.142,.048,.432),.006)
    for s in [-1,1]:
        x=.884*s
        shelf.box(brass('9f713f'),(x,-.14,-.169),(.038,.31,.025))
        shelf.rod(brass(),(x,-.253,-.16),(x,-.011,.146),.014,8)
    # Record deck at left, labelled loft tape cases on either side.
    deck=p.sub((-.301,1.944,-.177))
    deck.box(oak('aa7a50'),(0,.071,0),(.624,.116,.402),.012)
    deck.box(cable('2a241d'),(0,.13,0),(.611,.017,.391),.006)
    deck.cyl(metal(),(.232,.188,-.115),.029,.113,12,.002)
    deck.rod(metal(),(.232,.242,-.113),(.096,.202,.113),.009,8)
    deck.box(brass(),(.09,.202,.119),(.032,.027,.071),.003,ry(-.46))
    # A printed type plate and equalizer lights are animated in engine.
    p.box(oak('a36e41'),(0,2.664,-.338),(1.939,.49,.054),.012)
    p.box(ink('193f37'),(0,2.664,-.302),(1.892,.443,.029),.006)
    p.frame(brass(),(0,2.663,-.283),1.839,.39,.008,.01)
    fasteners(p.sub((0,2.666,-.281)),.883,.165,.003,.008)
    p.box(ink('132622'),(0,1.647,-.301),(.724,.113,.041),.005)
    p.frame(brass('a67d44'),(0,1.647,-.277),.721,.117,.006,.008,.001)
    # A pair of small drawers with separate faces and real contents.
    drawer=f.movable("RecordDrawer")
    drawer.box(oak('a57047'),(0,.02,-.168),(.451,.037,.57),.003)
    for s in [-1,1]:
        drawer.box(oak('996d42'),(s*.21,.13,-.168),(.019,.231,.551),.003)
    drawer.box(paint('2c5245'),(0,.164,.128),(.452,.329,.041),.004)
    drawer.frame(brass('ad8448'),(0,.164,.151),.423,.296,.007,.007,.001)
    drawer.pull((0,.206,.161),.149)
    for i in range(8):
        col=[RUST,FOG,'91765a','315286','c78f4d'][i%5]
        drawer.box(plastic(col),((i%2-.5)*.17,.137,.042-(i//2)*.077),(.161,.185,.047),.005)
        drawer.box(paper('e8c38a'),((i%2-.5)*.17,.231,.042-(i//2)*.077),(.131,.003,.036))
    p=f.movable("Vinyl")
    vinyl(p)
    p=f.movable("TapeCase")
    archive(p,.356,.313,.283,paint('654232'))
    p=f.movable("Album")
    # A framed vinyl jacket. The inset print changes with the station.
    p.box(oak('83542f'),(0,.017,0),(.383,.034,.173),.006)
    p.box(brass(),(0,.013,.085),(.349,.013,.009),.002)
    for s in [-1.,1.]:
        p.box(cable(),(s*.148,.019,.008),(.041,.005,.081))
        p.rod(brass('946740'),(s*.12,.024,-.063),(s*.12,.256,.027),.006,8)
    p.box(paper('ede3cf'),(0,.207,.044),(.368,.367,.029),.003)
    p.box(paint('294943'),(0,.207,.06),(.348,.347,.002))
    p.cyl(ink('181d1d'),(0,.207,.061),.13,.001,30,R=FRONT)
    p.cyl(paper('c97537'),(0,.207,.0613),.047,.0006,16,R=FRONT)
    rest.pothos(f.movable("Trailing"))
    p=f.movable("Sleeves")
    for s in (-1,1):
        books(p,(s*.729-.185,.563,.207),6,551+s,.318)


def coffee(f):
    p=f.movable('Kitchen')
    p.box(ink('1b3329'),(0,.089,0),(2.623,.172,.745),.009)
    p.box(ink('213a2f'),(0,.641,-.313),(2.6,1.027,.074),.01,step=.127)
    for x in [-1.26,0,1.26]:
        p.box(ink('284638'),(x,.631,0),(.074,1.002,.693),.008)
        p.box(brass('896547'),(x,.623,.356),(.045,1.013,.035),.005)
    p.box(oak(),(0,1.13,0),(2.707,.076,.844),.007)
    p.skin(oak(),(0,1.1684,0),2.69,.823,step=.083)
    for h in (.169,.631):
        p.box(ink('3b4939'),(0,h,.014),(2.47,.036,.679),.004)
        p.box(brass('caa163'),(0,h,.364),(2.48,.025,.026),.003)
    p.frame(brass('bf9353'),(0,.638,.376),2.529,.963,.018,.032)
    for x in (-.62,.62):
        for y in (.597,1.059):
            p.box(bulb(),(x,y,.312),(1.135,.009,.012),.003)
            p.box(brass(),(x,y+.013,.31),(1.142,.019,.024),.003)
    # Existing recipes. Independent groups make the cabinet and contents usable.
    for side in (-1.,1.):
        door=f.movable('GlassL' if side>0 else 'GlassR')
        x=-.607*side
        door.plate(door.file.mat('glazing'),(x,.464,.008),1.193,.882,FRONT)
        door.frame(brass('b08643'),(x,.464,.006),1.218,.925,.022,.027,.002)
        door.cyl(brass(),(-1.16*side,.412,.043),.026,.052,16,.004,FRONT)
        for y in (.179,.771):
            door.box(brass('bc9b59'),(0,y,.021),(.047,.09,.018),.009)
            door.cyl(brass(),(0,y,.039),.013,.102,12,.002)
    rest.monitor(f.movable("Compact"))
    rest.handheld(f.movable("Pocket"))
    rest.system_board(f.movable("Circuit"))
    rest.tower(f.movable("CabinetFan"))
    # The mug from the opening skit is the only cup used for drinking.
    original=rest.mug
    rest.mug=lambda *a,**kw:None
    rest.espresso(f.movable("Brewer"))
    rest.mug=original
    original(f.movable("Saucer"),IVORY,False,True)
    original(f.movable("Cup"),TEAL,False)
    rest.amber_lamp(f.movable("Amber"))
    for i,tint in enumerate([GREEN,RUST,IVORY]):
        q=f.movable('Beans'+str(i))
        q.cyl(paint(tint),(0,.114,0),.069,.228,20,.008)
        q.cyl(brass(),(0,.221,0),.072,.017,20,.003)
        q.cyl(oak(),(0,.243,0),.071,.022,16,.003)
        q.bead(brass(),(0,.26,0),.017,12)
        q.box(paper(PAPER),(0,.121,.068),(.076,.061,.008),.003)
        for y in [.099,.143]:
            q.box(paint(GREEN),(.0,y,.073),(.053,.003,.002))
    q=f.movable("Poster")
    q.box(oak('a77955'),(0,0,0),(1.341,1.532,.076),.007)
    q.frame(oak('ab8058'),(0,0,.041),1.338,1.529,.052,.042)
    q.frame(brass('995e2c'),(0,0,.06),1.234,1.425,.009,.011)
    q.box(paper('efe0bb'),(0,0,.048),(1.211,1.401,.014))
    q.plate(q.file.mat('mountain'),(0,0,.057),1.009,1.194,FRONT)
    q=f.movable("Can")
    q.lathe(ink('436451'),(0,0,0),[(0,0),(.102,0),(.119,.01),(.117,.199),(.105,.227),(.1,.235),(.098,.224),(.101,.012),(0,.012)],24,smooth=True)
    for h in [.022,.043,.177,.199]:
        q.cyl(brass('9c6d34'),(0,h,0),.12,.008,24,.002,inner=.115)
    q.cyl(cable('172721'),(0,.207,0),.102,.004,24)
    q.cable(ink('415b4b'),[(.167*cos(t),.116+.138*sin(t),0) for t in np.linspace(-1.2,1.008,14)],.012,8)
    q.rod(paint('436451'),(-.069,.036,0),(-.298,.292,0),.028,12,.003)
    tip=q.sub((-.293,.291,0),rz(.815))
    tip.lathe(brass('b5863a'),(0,0,0),[(.02,0),(.057,.045),(.058,.054),(.0,.056)],16)
    for i in range(15):
        tip.cyl(cable(),(.011*sqrt(i)*sin(i*2.398),.057,.011*sqrt(i)*cos(i*2.398)),.004,.003,7)
    q.cable(paint('415b4b'),[(0,.195+.145*sin(t),.113*cos(t)) for t in np.linspace(0,pi,15)],.012,8)


def margin(g,w,h,rng):
    for j in range(5):
        u=rng.uniform(.074,.39)*w
        g.box(paper('74735b'),((u-w*.822)*.5,h*(.268-j*.059),.002),(u,.002,.001))


def blueprints(p):
    p.box(oak('8f6546'),(0,0,0),(1.717,1.057,.046),.012)
    p.box(cloth('957353'),(0,0,.026),(1.651,.977,.016),.005)
    p.frame(oak('b88659'),(0,0,.041),1.69,1.032,.045,.029)
    q=p.sub((-.096,.043,.041),rz(-.015))
    q.box(paper('24515c'),(0,0,0),(1.151,.813,.013),.004)
    q.frame(paper('cbdcc4'),(0,0,.008),1.102,.778,.005,.001)
    for i in range(13):
        q.box(paper('407077'),(0,(i-6)*.056,.00714),(1.095,.002,.0003))
    for j in range(19):
        q.box(paper('407077'),((j-9)*.056,0,.00714),(.002,.774,.0003))
    q=q.sub((0,-.042,.009))
    line=paper('e4e6be')
    q.box(line,(0,-.179,.001),(.898,.009,.002))
    q.box(line,(0,-.202,.001),(.865,.008,.002))
    q.frame(line,(0,-.155,.001),.264,.038,.006,.003,.001)
    for s in [-1,1]:
        a,b,c=(.302*s,-.17,.001),(.379*s,.205,.001),(.109*s,.072,.001)
        for u,v in ((a,b),(b,c),(c,(c[0],-.068,.001))): q.rod(line,u,v,.009,7)
        for point in [a,b,c]:
            q.cyl(line,point,.041,.007,18,R=FRONT,inner=.032)
            q.cyl(line,point,.017,.007,12,R=FRONT)
        q.box(line,(s*.109,-.081,.001),(.076,.011,.003))
        for offset in [-1,1]:
            q.box(line,(s*.109+offset*.025,-.094,.001),(.008,.048,.003))
    for x,y,rot in [(-.673,.185,.066),(-.702,-.184,-.073),(.62,.16,-.235),(.526,-.176,.154)]:
        tile=p.sub((x,y,.074),rz(rot))
        tile.box(paper('f6de9c' if x<0 else 'e5b859'),(0,0,0),(.269,.238,.002))
        tile.cyl(paint('a63526'),(.029,.095,.004),.013,.017,10,R=FRONT)
        for j in range(5):
            w=.204-((j*.145+x*3)%.111)
            tile.box(paper('775a3b'),((w-.19)*.5,.055-j*.024,.0015),(w,.006,.001))
    for s in (-1,1):
        p.rod(cable(),(s*.822,.498,-.01),(s*.774,1.306,-.006),.01,6)


def crt(p):
    p.box(metal('504e40'),(0,.056,0),(.351,.084,.329),.014)
    p.cyl(brass('886740'),(0,.155,-.023),.068,.172,24,.006)
    q=p.sub((0,.387,0),rx(-.114))
    q.box(plastic('cbb695'),(0,0,-.074),(.606,.386,.231),.019)
    q.box(plastic('f4d9b0'),(0,0,.078),(.685,.461,.157),.025)
    q.rounded(ink('2c342d'),(-.048,.007,.164),(.534,.023,.379),.046,FRONT,steps=4)
    q.rounded(glass('183131'),(-.048,.007,.179),(.498,.015,.347),.05,FRONT,steps=4)
    for i in range(7):
        q.box(cable('504d42'),(.274,.131-i*.021,.16),(.067,.01,.009),.002)
    q.cyl(ink('a05d2b'),(.278,-.119,.156),.042,.044,18,.004,FRONT)
    q.cyl(bulb(),(.278,-.048,.159),.01,.007,8,R=FRONT)
    for i in range(9):
        q.box(cable(),(-.144+i*.034,.207,-.083),(.012,.01,.11),.002)


def sheetmetal(p,w):
    p.box(ink('132629'),(0,.5,-.014),(w-.113,.96,.737),.045,step=.19)
    p.box(metal('526363'),(0,.848,0),(w-.041,.125,.811),.011)
    p.box(cable('1b2525'),(0,.922,0),(w-.029,.052,.791),.004)
    p.box(brass('947141'),(0,.945,0),(w-.011,.013,.785))
    p.box(ink(FOG),(0,.983,0),(w,.066,.834),.013)
    for s in (-1,1):
        p.box(steel('b2c0b4'),(s*(w*.5-.081),.432,0),(.127,.831,.76),.031)
        p.box(ink('365357'),(s*(w*.5-.081),.442,.383),(.099,.744,.018),.008)
        p.box(glow(),(s*(w*.5-.081),.584,.393),(.012,.368,.007),.002)
        for i in range(4):
            p.box(cable(),(s*(w*.5-.081),.282-i*.047,.394),(.057,.014,.004))
    for i in range(3):
        x=(i-1)*.889
        q=p.sub((x,.435,.362))
        q.box(metal('435a59'),(0,0,0),(.868,.724,.04),.009)
        q.frame(metal('a2afa4'),(0,0,.023),.834,.694,.008,.007)
        for j in range(3):
            drawer=q.sub((0,(j-1)*.211,.038))
            drawer.box(ink('284348'),(0,0,0),(.797,.201,.023),.009)
            drawer.box(steel('abb3a2'),(-.05,.056,.014),(.665,.012,.013),.003)
            drawer.box(cable(),(-.178,.02,.014),(.342,.016,.014),.002)
            drawer.box(glow('61efd8' if j!=1 else 'ffab51'),(.341,.038,.013),(.05,.023,.008),.003)
            for side in (-1,1):
                drawer.screw((side*.361,-.066,.012),.006,metal('506066'))


def salvage(f):
    floor=f.movable('Scavenged')
    # A homemade bench assembled on two odd sawhorses.
    for s in [-1,1]:
        horse=floor.sub((s*1.108,.0,0))
        tint='93533d' if s<0 else '71856c'
        for t in [-1,1]:
            leg=horse.sub((0,.446,t*.217),rx(-.26*t))
            leg.box(oak(tint),(0,0,0),(.154,.923,.096),.006)
            leg.box(metal('624c34'),(0,-.396,0),(.158,.067,.101),.002)
            for y in [-.232,.218,.293]:
                leg.screw((0,y,.049),.013,metal('695741'))
        horse.box(oak(tint),(0,.828,0),(.223,.182,.739),.009)
        horse.box(oak(),(0,.27,0),(.122,.083,.598),.004)
        horse.box(metal('8d744d'),(0,.743,.175),(.164,.217,.055),.008,rx(-.26))
        for line in [-1,1]:
            horse.rod(metal('776853'),(.0,.16,line*.288),(.0,.743,-line*.152),.014,8)
    floor.box(oak('99734e'),(0,.335,0),(2.58,.056,.642),.004)
    for i in range(4):
        span=[3.027,2.967,3.044,2.987][i]
        pos=(.017*(1 if i%2 else -1),.968,(i-1.5)*.204)
        col=['9c6039','ac7548','b78c61','a76e44'][i]
        floor.box(oak(col),pos,(span,.096,.201),.007,step=.154)
        for side in [-1,1]:
            floor.cyl(metal('776d5b'),(side*1.108,1.014,pos[2]),.012,.005,9)
    for s in (-1.,1.):
        floor.box(steel('a57a51'),(s*1.108,.964,0),(.131,.121,.827),.007)
        fasteners(floor.sub((s*1.108,.964,.417)),.038,.035,0)
    for i,r in enumerate([.094,.195,-.067]):
        b=floor.sub((-.819+i*.703,.364,-.023),ry(r))
        archive(b,.606,.435,.348+i*.046,paint(['a3774e','97785c','735134'][i]))
        for side in [-1.,1.]:
            b.box(paper('d7b374'),(side*.185,.177,.228),(.047,.338,.004),.001)
    clip=floor.sub((-.833,1.018,-.167))
    for z in [-.108,.142]: clip.box(oak(),(0,.202,z),(.282,.424,.037),.003)
    for i in range(5):
        s=clip.sub((0,.046+i*.079,.191))
        s.box(ink('663d2b'),(0,0,-.128),(.257,.073,.241),.004)
        s.box(ink('a86f46'),(0,0,.004),(.234,.051,.021),.003)
        s.pull((0,0,.017),.039)
    for i in range(3):
        roll=floor.sub((.771+.198*i,1.083,-.17))
        for h in [-.049,.049]:
            roll.cyl(plastic('ddbd84'),(0,h,0),.096,.019,24,.003)
        roll.cyl(paint(['a65026','2d4537','bca438'][i]),(0,0,0),.081,.087,24)
    floor.cable(cable(),[(1.28,1.011,-.351),(1.398,.855,-.386),(1.373,.508,-.315),(1.397,.111,-.182),(1.295,.03,.12),(.497,.01,.303),(.078,.011,.363),(-.448,.012,.243)],.012,10)
    blueprints(floor.sub((-.086,2.037,-.332)))
    # Blank clipboard is given a label in the scene.
    clipboard=floor.sub((.019,1.222,.136),rx(-.631))
    clipboard.box(oak('a27239'),(0,0,0),(.669,.494,.033),.012)
    clipboard.box(paper('f6db9a'),(0,0,.018),(.592,.417,.006))
    clipboard.box(steel('a09984'),(0,.187,.029),(.241,.061,.014),.003)
    for i in range(4):
        clipboard.box(paper('ac8963'),(.016,-.11+i*.036,.024),(.426,.005,.002))
        clipboard.box(paper('76523d'),(-.238,-.11+i*.036,.024),(.034,.021,.003))
    # Weighted crate and dog-eared service guides.
    p=f.movable("Parcel")
    archive(p,.363,.284,.265,paint('a97b4e'))
    for x in (-.096,.096):
        p.box(paper('dcb471'),(x,.271,0),(.036,.009,.309),.002)
        p.box(paper('e3bc7c'),(x,.213,.154),(.037,.118,.005))
    p=f.movable("Guide")
    p.box(paper('f3d6a4'),(0,.024,0),(.232,.037,.306),.004)
    for h in [.004,.045]:
        p.box(ink('1a483f'),(0,h,0),(.238,.008,.314),.003)
    p.box(ink('1f3930'),(-.119,.024,0),(.015,.051,.315),.005)
    for z in [-.135,-.108,.11,.121]:
        p.box(brass(),(.014,.05,z),(.149,.002,.005))
    for i in range(6):
        p.box(paper(PAPER),(.013,.0495,-.077+i*.017),(.113+i*.007,.002,.006))
    p.cyl(brass('daac65'),(.025,.05,.055),.028,.003,17,.001)


def restored(f):
    p=f.movable("Restored")
    cabinet(p,3.018,.807,1.016,'245340',3,False)
    crt(p.sub((0,1.016,-.086)))
    q=p.sub((0,2.077,-.383))
    q.box(oak('9b6839'),(0,0,0),(2.71,1.47,.043),.008)
    q.box(paint('467060'),(0,0,.022),(2.624,1.38,.019))
    for i in range(22):
        q.box(ink('385e47'),((i-10.5)*.113,0,.036),(.022,1.381,.019),.002)
    q.frame(oak('8a5837'),(0,0,.043),2.71,1.476,.042,.029)
    q.box(oak(),(0,.335,.204),(2.832,.042,.373),.006)
    q.box(bulb(),(0,.303,.341),(2.589,.017,.022),.003)
    for i in range(5):
        archive(q.sub(((i-2)*.521,.356,.22)),.482,.286,.274,paint(['a1552f','4f362c','826630','613729','396256'][i]))
    books(p,(-1.306,1.016,-.154),6,8733,.427)
    for i in range(3):
        box=p.sub((.694+i*.235,1.017,-.089))
        for j in range(5):
            b=box.sub((0,.056+j*.112,0))
            b.box(ink('38493f'),(0,0,0),(.222,.109,.286),.004)
            b.box(ink(['da8b42','d8c7b1','8d5337'][i]),(0,0,.142),(.202,.089,.026),.003)
            b.box(steel(),(0,.023,.167),(.093,.016,.037),.002)
            b.box(paper(PAPER),(0,-.014,.155),(.111,.028,.005))
    for i in range(6):
        tool=q.sub((-.852+.116*i,-.017,.091))
        tool.cyl(steel(),(0,.137,0),.008,.145,9)
        tool.rod(cable(),(0,.003,0),(0,.107,0),.024)
        tool.box(brass(),(.011,.033,0),(.093,.028,.089),.003)
        tool.lathe(ink(['b17d21','b94322','e2b04d'][i%3]),(0,0,0),[(.018,.0),(.032,-.023),(.031,-.174),(.02,-.185),(.0,-.185)],12)
    p.box(ink('1b2b2b'),(.41,2.136,-.285),(1.183,.316,.089),.029)
    p.frame(brass('a78246'),(.41,2.136,-.234),1.143,.279,.009,.007)


def gantry(f):
    p=f.movable("Base")
    sheetmetal(p,3.02)
    for side in [-1,1]:
        q=p.sub((side*1.389,1.02,-.246))
        q.box(metal('afbaaa'),(0,.724,0),(.165,1.448,.198),.017)
        q.box(cable('263030'),(0,.693,.099),(.104,1.283,.026),.003)
        q.box(glow(),(0,.697,.116),(.019,1.171,.007),.002)
        q.box(ink('34494a'),(0,.12,0),(.198,.184,.226),.006)
        q.box(ink('c5c8bb'),(0,1.352,0),(.231,.301,.248),.021)
        for h in (.079,.163,1.367):
            for s in [-1,1]:
                q.screw((s*.066,h,.128),.009,metal('555848'))
    p.box(ink('29464c'),(0,1.958,-.332),(2.838,1.583,.082),.037)
    for i in range(9):
        p.box(metal('2b3434'),((i-4)*.296,1.873,-.278),(.261,1.315,.056),.009)
        p.box(ink('193635'),((i-4)*.296,1.966,-.243),(.234,1.079,.029),.011)
    p.box(steel(),(0,2.531,-.159),(3.033,.274,.462),.027)
    p.box(ink('163a3d'),(0,2.518,.073),(2.937,.173,.019),.008)
    p.box(glow(),(0,2.422,.077),(2.739,.017,.023),.008)
    p.box(bulb(),(0,2.379,-.087),(2.583,.031,.203),.012)
    for side in [-1,1]:
        for i in range(5):
            p.box(metal('586965'),((1.032+i*.069)*side,2.513,.084),(.047,.119,.009),.002,rz(.271))
    # Service tray centered on the line.
    for z in [-.091,.343]:
        p.box(steel(),(0,1.042,z),(1.721,.051,.066),.013)
        p.box(cable(),(0,1.069,z),(1.512,.019,.027),.003)
        for i in range(11):
            p.box(ink('b6c6c1'),((i-5)*.132,1.077,z),(.022,.009,.027),.002)
    q=p.sub((0,1.903,-.217))
    q.box(ink('212f2d'),(0,0,.007),(1.398,.694,.047),.03)
    q.frame(steel('758e83'),(0,0,.037),1.381,.679,.013,.012)
    q.box(glass('182f31'),(0,0,.041),(1.316,.617,.007),.011)
    for side in [-1,1]:
        m=q.sub((side*1.018,.082,.018))
        m.box(ink('374a4d'),(0,0,0),(.453,.466,.118),.019)
        m.box(ink('a7afa4'),(0,0,.063),(.391,.427,.016),.003)
        for i in range(4):
            for j in range(5):
                col=MINT if (i+j)%3==1 else ('ff9d43' if j==0 and i==3 else '26322f')
                m.box(glow(col) if col!='26322f' else ink(col),((i-1.5)*.081,(j-2)*.068,.079),(.069,.052,.014),.008)
    p=f.movable("Bridge")
    for z in [0,.129]:
        p.rod(metal(),(-1.306,0,z),(1.306,0,z),.026,12)
    for i in range(32):
        p.box(steel('597474'),((i-15.5)*.081,0,.066),(.065,.021,.112),.004)
    for side in [-1,1]:
        p.box(ink('db813d'),(side*1.278,.014,.089),(.124,.191,.341),.016)
        p.box(cable(),(side*1.271,.059,.267),(.085,.038,.021),.004)
        p.box(glow(SUN),(side*1.27,-.05,.267),(.08,.051,.017),.006)
    p=f.movable("Reader")
    p.box(ink(FOG),(0,0,.112),(.332,.294,.315),.019)
    p.box(ink('b0532f'),(0,0,.27),(.291,.227,.051),.016)
    p.box(cable(),(0,.039,.3),(.237,.063,.03),.003)
    p.box(glow(),(0,.042,.319),(.169,.017,.012),.002)
    p.cyl(steel(),(0,-.191,.116),.087,.144,18,.003)
    p.cyl(cable(),(0,-.254,.116),.073,.063,18,.004)
    p.cyl(glow(),(0,-.288,.116),.066,.013,18,inner=.046)
    p=f.movable("Pallet")
    p.box(ink('1b2422'),(0,.008,0),(.659,.018,.387),.014)
    p.box(paint('2c6a54'),(0,.021,0),(.514,.013,.296),.012)
    for i in range(4):
        p.box(steel(),(-.207+i*.037,.033,0),(.022,.019,.218),.004)
    for i in range(6):
        p.box(brass(),(.216,.036,(i-2.5)*.049),(.037,.026,.042),.003)
        p.cyl(metal(),(.158,.047,(i-2.5)*.049),.019,.033,10,.002)
    p.box(cable(),(.048,.038,.029),(.168,.038,.164),.009)
    p.box(steel(),(.048,.06,.029),(.109,.009,.115),.004)
    for i in range(17):
        p.box(brass(),((i-8)*.022,.028,.137),(.012,.002,.021))
    for s in (-1,1):
        p.box(steel(),(s*.301,.031,0),(.037,.046,.317),.008)
        for j in (-1,1):p.cyl(ink('d67b30'),(s*.287,.048,j*.095),.028,.028,12,.004)


def robot(f):
    # Separate y-axis pivots for two-link kinematics and a vertical gripper.
    base=f.movable("Servo")
    for r,h,y,col in [(.219,.034,.017,steel()),(.187,.097,.082,ink('344847')),(.179,.024,.145,glow()),(.162,.092,.202,ink('c8cab7'))]:
        base.cyl(col,(0,y,0),r,h,24,.006)
    for i in range(8):
        a=pi*i/4
        base.cyl(steel('48534e'),(.192*sin(a),.036,.192*cos(a)),.013,.013,8)
    for name,length,breadth in [('Upper',.65,.171),('Lower',.644,.135)]:
        arm=f.movable(name)
        arm.box(metal('334440'),(0,length*.5,0),(breadth,length,breadth*.71),.028)
        arm.box(ink('eaebe0'),(0,length*.5,0),(breadth*1.049,length-.164,breadth*.928),.023)
        for side in [-1,1]:
            arm.box(ink('354044'),(0,length*.5,side*breadth*.456),(breadth*.747,length-.234,.016),.006)
            arm.box(glow(),(0,length*.5,side*breadth*.512),(.013,length-.291,.009),.003)
            arm.box(ink('ef7d35'),(0,.153,side*breadth*.508),(breadth*.68,.021,.011),.003)
        arm.cable(cable(),[(.057,.015,0),(.112,.103,0),(.132,.266,0),(.116,.467,0),(.042,length-.005,0)],.014,8)
        arm.cyl(steel(),(0,0,0),breadth*.77,breadth*1.116,20,.007,FRONT)
        for side in [-1,1]:
            for z,r,col in [(.562,.691,ink('d5893b')),(.617,.438,cable()),(.675,.231,steel())]:
                arm.cyl(col,(0,0,side*breadth*z),breadth*r,.021,20,.005,FRONT)
    hand=f.movable("Gripper")
    for y,r,d,col in [(0,.081,.071,steel()),(-.039,.068,.023,glow()),(-.094,.058,.086,ink('394a4b'))]:
        hand.cyl(col,(0,y,0),r,d,24,.006)
    hand.box(ink('e0d6b9'),(0,-.137,0),(.163,.071,.127),.013)
    for s in (-1,1):
        hand.box(steel(),(.064*s,-.193,0),(.017,.086,.052),.004)
        hand.box(cable(),(.052*s,-.229,0),(.046,.024,.047),.004)
    hand.cyl(brass(),(0,-.199,0),.012,.1,12,.003)


def duct(p,at,length,width,angle,tone='a39070'):
    q=p.sub(at,rz(angle))
    q.box(paper(tone),(0,0,0),(length,width,.004),.001)
    for d in [-1.,1.]:
        for i in range(8):
            q.box(paper(tone),((length*.5-.004)*d,(i-3.5)*width*.125,.0008),
                  ((.013+.005*((i*(5 if d>0 else 7))%4)),width*.124,.003))
    for i in range(6):
        q.box(paper('cbb08c'),((i-2.5)*length*.138,width*.35,.0026),
              (length*.07,.0014,.001))


def chips(q,rng,u,v,col,scale=1.):
    # Paint loss along the rail, a warm undercoat and smaller flakes of wood.
    for i in range(39):
        t=1 if i%2 else -1
        x=rng.uniform(-u,u)
        y=t*(v-rng.random()**2*.085)
        n=rng.randrange(1,5)
        for j in range(n):
            tint=col if (j+i)%4 else '72553b'
            q.box(paper(tint),(x+.009*j,y+rng.uniform(-.006,.006),.0003*j),
                  (rng.uniform(.007,.033)*scale,rng.uniform(.001,.009),.0006),.0,rz(rng.uniform(-.15,.15)))


def peeling(q,rng,x,y,w,h,colors):
    patch=q.sub((x,y,.006))
    n=38
    radial=[.729+rng.random()*.363 for i in range(n)]
    for k,r in enumerate([1.,.918,.778]):
        v=[(0,0,.001*k)];faces=[]
        for i in range(n):
            a=i*2*pi/n
            m=r*radial[i]*(1-.055*rng.random())
            v.append((cos(a)*w*m,sin(a)*h*m,.001*k))
            faces.append((0,i+1,(i+1)%n+1))
        patch.batch(paper(colors[k]),v,[(0.,0.,1.)]*(n+1),faces)
    # A small curled corner catches the light from the west.
    p=patch.sub((w*.41,h*.61,.009),rz(-.27))
    for i in range(4):
        p.box(paper(colors[0]),(w*i*.052,h*.053*i,.004*i),
              (w*(.317-i*.047),h*.089,.003),.001,rx(.096*i))
    for i in range(18):
        a=rng.random()*2*pi
        patch.box(paper(colors[i%3]),(cos(a)*w*1.09,sin(a)*h*1.09,.001),
                  (.023*rng.random()+.009,.011*rng.random()+.005,.002),.0,rz(a))


def crate(p):
    # A cut-down parts box full of coiled jumpers with ferrules and cable ties.
    p.box(paper('60422e'),(0,.014,0),(.375,.022,.409),.004)
    for s in [-1.,1.]:
        p.box(paper('ac7d43'),(.183*s,.089,0),(.015,.169,.391),.002)
        p.box(paper('b27f45'),(0,.089,.199*s),(.374,.172,.015),.002)
        p.box(paper('cea867'),(0,.175,.205*s),(.366,.003,.007))
        p.box(paper('ceaa68'),(.183*s,.176,0),(.014,.006,.391))
        p.box(paper('c19758'),(.197*s,.16,0),(.008,.057,.377),.001,rz(.561*s))
    p.box(paper('fae1ad'),(0,.089,.21),(.189,.068,.004))
    duct(p,(-.141,.085,.211),.214,.049,1.51,'926432')
    duct(p,(.158,.086,.211),.166,.041,1.486,'946641')
    for coil,x in enumerate([-.089,.082]):
        q=p.sub((x,.135,-.046),rz(.17 if coil==0 else -.286))
        group=['303131','c44c29','464b41','dbb54e','232527']
        for j in range(5):
            path=[]
            for k in range(28):
                a=2*pi*k/27
                path.append((.079*sin(a),.074*cos(a),.032*j+.01*sin(a*2)))
            q.cable(cable(group[(coil+j)%5]),path,.009,8)
        q.box(ink('efd5a7'),(0,.075,.064),(.029,.029,.151),.004)
        q.box(paint('bc8753'),(0,.077,.031),(.031,.031,.009),.001)
    for i,line in enumerate([[(-.139,.127,-.061),(-.176,.237,-.161),(-.141,.29,-.084),(-.053,.314,.03),(.113,.289,.118),(.147,.213,.181),(.119,.164,.231),(.131,.093,.232),(.101,.049,.232)],
                             [(.099,.119,-.031),(.085,.231,.059),(.015,.265,.103),(-.071,.243,.185),(-.084,.219,.229),(-.079,.139,.239),(-.071,.104,.243)],
                             [(.113,.137,-.168),(.153,.277,-.18),(.079,.308,-.057),(.027,.269,.065),(.088,.201,.109),(.12,.127,.127)]]):
        q=p.sub((0,0,0))
        tint=['272a31','bb4327','d59233'][i]
        q.cable(cable(tint),line,.007,8)
        u,v,w=line[-1]
        q.cyl(cable(tint),(u,v-.015,w),.012,.039,11,.003)
        q.cyl(brass(),(u,v-.047,w),.005,.039,9,.001)


def first_shift(p):
    rng=random.Random(293870)
    # The salvaged kitchen fronts are slightly crooked and painted in three
    # different primers. Their rails sit in front of the permanent cabinet.
    for side in [-1,1]:
        q=p.sub((-.369 if side<0 else 1.721,.604,-3.338),rz(.021 if side<0 else -.012))
        tint='426961' if side<0 else '98905a'
        w=.892 if side<0 else .856
        q.box(grain('785436'),(0.,0.,-.018),(w,.399,.036),.006)
        q.box(ink(tint),(.006,-.005,.001),(w-.021,.384,.018),.004,step=.06)
        q.frame(ink('577b75' if side<0 else 'aba270'),(.006,-.005,.011),w-.061,.351,.021,.012,.003)
        chips(q.sub((0,0,.01)),rng,w*.464,.187,'c8ab77')
        for dy in (-.126,.127):
            hinge=q.sub((side*w*.454,dy,.028))
            hinge.box(metal('835d38'),(0,0,0),(.103,.048,.01),.002)
            hinge.cyl(brass('ab7946'),(.021*side,0,.006),.008,.058,9)
            for x in [-.034,.034]: hinge.screw((x,0,.008),.006,metal('563c2f'))
        handle=q.sub((-.311*side,.026,.036))
        if side<0:
            handle.cyl(brass('866135'),(0,0,.029),.014,.077,13,.003,FRONT)
            handle.cyl(oak('c69251'),(0,0,.065),.032,.043,18,.007,FRONT)
            duct(q,(.102,.126,.023),.208,.056,.211)
            duct(q,(.11,.117,.027),.155,.039,-.476)
        else:
            handle.cable(cable('403b36'),[(0,.058,0),(.03,.031,.087),(.029,-.043,.091),(0,-.071,0)],.009,7)
            for dy in [-.071,.058]:handle.screw((0,dy,.001),.009,metal('654c34'))
    # Folding tape reinforces a torn lip without covering any instruments.
    for x in [-.687,1.94]:
        q=p.sub((x,.924,-3.402),ry(.047 if x>0 else -.061))
        q.box(paper('b1966e'),(0,0,-.083),(.109,.003,.184))
        q.box(paper('9c845f'),(0,-.041,.01),(.109,.084,.006))
        for i in range(4):
            q.box(paper('a88d67'),(-.039+i*.027,.001,-.179),(.025,.003,.021+.011*(i%3)))
    # A salvaged bin on the left of the work mat. The box is screwed down
    # at the rear, so it can be inspected without falling over the walkway.
    crate(p.sub((-.682,.925,-4.067),ry(.055)))
    # Thin laminated chips on one pegboard corner and a crooked corner strap.
    q=p.sub((1.821,1.414,-4.292),rz(-.061))
    duct(q,(0,0,0),.354,.064,-.183)
    duct(q,(-.083,.033,.006),.207,.039,.616,'9f8260')
    # One opaque replacement lens over a failed pendant. No edits to the
    # shared ceiling material or to a working fixture are required.
    q=p.sub((-.37,2.873,-2.079))
    q.cyl(ink('554837'),(0,-.01,0),.199,.013,32,.003)
    q.bead(paint('745d44'),(0,-.011,0),.051,18,scale=(1,1.32,1))
    for a in [.13,pi+.13]:
        q.rod(brass('987344'),(-.157*sin(a),-.018,-.157*cos(a)),(0,-.088,0),.004,7)
    # Broad flaked plaster at eye level. Keep the clock and wayfinding clear.
    bright=['ddb98b','9f7a57','73543a']
    dark=['7e7657','a3815b','6f523a']
    for x,y,w,h in [(-2.842,2.114,.231,.316),(-.35,1.625,.264,.181),(4.687,2.756,.25,.127),(-3.832,1.282,.296,.161)]:
        peeling(p.sub((x,y,4.463),ry(pi)),rng,0,0,w,h,bright)
    for z,y,w,h in [(-3.025,2.589,.153,.211),(-.249,1.904,.24,.127),(3.621,2.112,.223,.317)]:
        peeling(p.sub((5.444,y,z),ry(-pi/2)),rng,0,0,w,h,dark)
    # Reinforced painter's tape across the visible fractures.
    for at,rotation in [((5.428,2.19,-.231),ry(-pi*.5)),((-3.087,1.337,4.431),ry(pi))]:
        q=p.sub(at,rotation)
        duct(q,(.014,0,0),.302,.068,-.22,'c19f6e')
        duct(q,(.016,0,.005),.229,.053,.611,'b79560')


def renovation(f):
    # Local transformations leave the original garage, labels and lighting intact.
    p=f.movable("Before")
    first_shift(p)
    # Plywood wall repairs behind the old work bench, shelves and supplies.
    rng=random.Random(66031)
    bays=[(-4.41,.887),(-3.644,.587),(-2.593,1.476),(-1.433,.791),(-.494,1.033),(.516,.947),(1.751,1.483),(2.863,.711),(3.722,.978),(4.84,1.136)]
    for i,(x,width) in enumerate(bays):
        h=.936+rng.uniform(-.043,.126)
        q=p.sub((x,3.074,-4.437),rz(rng.uniform(-.006,.006)))
        q.box(grain(rng.choice(['a0805a','ac946d','af7c48','91754e'])),(0,0,0),(width,h,.034),.006,step=.094)
        fasteners(q,width*.455,h*.437,.019,.011)
        for j in range(5):
            q.box(oak('66452f'),(rng.uniform(-.303,.282)*width,-.3+j*.149,.017),(.013+rng.random()*.131,.005,.002))
    for x,span,col in [(-4.62,.635,'8a6040'),(-3.963,.561,'966b44'),(-1.123,.327,'b5935d'),(2.134,.576,'a58868'),(3.988,.557,'af8254'),(4.868,1.001,'907553')]:
        q=p.sub((x,1.865,-4.449))
        q.box(grain(col),(0,0,0),(span,1.467,.038),.006)
        fasteners(q,span*.421,.662,.021,.011)
    cablepath=[]
    for i in range(31):
        t=i/30
        y=3.492-.206*abs(sin(3*pi*t))+.029*cos(6*pi*t)
        cablepath.append((-4.5+9*t,y,-4.311))
    p.cable(cable(),cablepath,.018,8)
    for i in range(6):
        a=cablepath[i*5]
        p.box(brass(),a,(.044,.118,.058),.004)
        p.cyl(ink('292c28'),(a[0],a[1]-.105,a[2]),.046,.101,14,.005)
        p.bead(bulb() if i!=2 else ink('896e4b'),(a[0],a[1]-.198,a[2]),.052,12,scale=(1,1.107,1))
    # Bent panels, ad hoc lower cabinets and two mismatched drawer fronts.
    for x,w,h,z in [(-2.46,2.356,.371,-3.675),(.664,3.018,.334,-3.348),(3.107,1.072,.264,-3.535)]:
        q=p.sub((x,h*.52,z),rz(.013))
        oakpanel(q,w,h,.024)
        for side in [-1,1]:
            q.box(metal('9e8464'),(side*w*.413,0,.036),(.061,h*.973,.008),.001,rz(-.058))
            fasteners(q.sub((side*w*.413,0,.039)),.017,h*.372,.003,.006)
        for j in range(17):
            q.box(oak('62371f'),(rng.uniform(-.445,.445)*w,rng.uniform(-.445,.445)*h,.0275),(.052+rng.random()*.149,.003,.001),.0,rz(-.031))
    q=p.sub((.68,.574,-3.358),rz(.012))
    q.box(grain('8a6343'),(0,0,0),(1.151,.311,.048),.009)
    q.pull((0,.045,.032),.177,metal('7c634e'))
    fasteners(q,.522,.117,.027,.009)
    # Patches on the counter skirt with a loose strap on each end.
    q=p.sub((-4.407,.179,0),ry(pi/2))
    for i in range(7):
        x=(i-3)*.51
        q.box(oak(['905f3c','b2855c','a37c50'][i%3]),(x,0,0),(.505,.252,.041),.003,rz(rng.uniform(-.019,.019)))
        fasteners(q.sub((x,0,.022)),.203,.082,.003,.009)
    for x in [-1.795,0.,1.795]:
        q.box(steel('89785c'),(x,.31,.012),(.041,.912,.028),.004)
    # Scuffed bare concrete. Dulled contact patches sit off the kilims.
    for x,z in [(-1.12,-1.02),(.486,.487),(1.526,-2.835),(-.638,2.891),(-3.009,-2.77),(3.283,-1.718),(1.639,.045)]:
        q=p.sub((x,.002,z),ry(rng.uniform(-pi,pi)))
        for i in range(18):
            x0,z0=rng.uniform(-.16,.16),rng.uniform(-.143,.143)
            q.cyl(stone(rng.choice(['8e8474','9b907d','b19f85'])),(x0,i*.00006,z0),rng.uniform(.007,.053),.00068,9)
        path=[np.array([.025,.001,.026])]
        for i in range(7):
            path.append(path[-1]+[rng.uniform(-.092,.132),0,rng.uniform(.035,.135)])
        q.cable(stone('655f52'),path,.0032,5)
        q.cable(stone('bfb099'),[v+[.003,0,-.003] for v in path],.0028,5)
    # Visible repair seams in the older wall finishes.
    for slope,x,z,y,yaw in [(1,-4.021,-4.461,1.227,0),(-1,.668,4.464,2.109,pi),(1,5.448,.232,2.53,-pi*.5),(1,-3.062,4.461,1.711,pi),(-1,5.451,-3.074,2.976,-pi*.5)]:
        q=p.sub((x,y,z),ry(yaw))
        path=[np.array([0.,0.,0.])]
        for i in range(8):
            path.append(path[-1]+[slope*rng.uniform(-.161,.079),-.125,0])
        q.cable(paint('463e32'),path,.005,5)
        for t in [2,6]:
            u,v,r=path[t]
            q.cable(paint('5a4530'),[path[t],(u+.104*slope,v-.148,r),(u+.16*slope,v-.207,r)],.003,5)
        strip=q.sub((-.092*slope,-.312,.011),rz(-.227*slope))
        strip.box(paper('ae9068'),(0,0,0),(.248,.066,.006),.001)
        for edge in [-1.,1.]:
            for n in range(6):
                strip.box(paper('af9166'),(.127*edge,-.027+n*.011,.0007),(.019+(n%3)*.009,.01,.004))
        for n in range(5):
            strip.box(paper('bca076'),(-.075+n*.041,-.022,.0038),(.017,.002,.001))
    # Matching overhead rail and flush tiles appear only on invested runs.
    p=f.movable("NewWall")
    for x in [-2.454,.638,3.066]:
        q=p.sub((x,3.031,-4.195))
        span=3.118 if x>0 and x<2. else (2.507 if x<0 else 1.192)
        n=5 if span>3 else (4 if span>2 else 2)
        for i in range(n):
            j=q.sub(((i-(n-1)/2)*(span/n),0,0))
            j.box(ink('21423f'),(0,0,0),(span/n-.007,.411,.438),.014)
            j.box(metal('39504c'),(0,0,.223),(span/n-.039,.385,.019),.003)
            j.box(brass('986237'),(0,-.126,.241),(.197,.021,.029),.007)
            j.box(paper('d6b988'),(.161,.074,.237),(.12,.046,.014),.002)
        q.box(oak('ce985b'),(0,-.221,0),(span,.037,.444),.003)
        q.box(bulb(),(0,-.244,.131),(span-.092,.015,.068))
    p=f.movable("FutureWall")
    for s in [-1,1]:
        for x in [-2.464,.646,3.083]:
            span=3.155 if x>0 and x<2. else (2.558 if x<0 else 1.158)
            q=p.sub((x,3.088,s*3.912),ry(pi if s>0 else 0.))
            q.box(metal('566b6a'),(0,0,0),(span,.292,.239),.031)
            q.box(ink('293f44'),(0,.019,.119),(span-.092,.197,.038),.009)
            q.box(glow(),(0,-.093,.119),(span-.139,.027,.053),.007)
            for i in range(22):
                q.box(ink('17282b'),((i-10.5)*(span-.245)/22,.019,.139),((span-.25)/38,.107,.011),.002,rz(-.188))
        q=p.sub((.132,0,s*3.014),ry(pi if s>0 else 0.))
        q.box(metal('2e4a4a'),(0,.008,0),(3.461,.011,.722),.001)
        for i in range(16):
            q.box(cable('263939'),((i-7.5)*.209,.016,0),(.197,.005,.622),.001)
        q.box(glow('e5a552'),(0,.016,.344),(3.39,.005,.023),.001)
        for i in range(17):
            q.box(glow(),((i-8)*.194,.017,-.336),(.079,.005,.018),.001)
    # Slim, non-blocking trim, with usable tools still in the old locations.
    for x in [-3.848,-1.053,2.326,3.764]:
        p.box(metal('879c96'),(x,1.549,-4.119),(.097,2.843,.156),.011)
        p.box(ink('244041'),(x,1.593,-4.042),(.061,2.538,.013))
        p.box(glow(),(x,1.615,-4.03),(.017,2.149,.012))
    for x,w,z,y in [(-2.445,2.51,-3.664,2.439),(.643,3.14,-3.383,.866),(3.06,1.187,-3.538,.777)]:
        p.box(ink('194448'),(x,y,z),(w,.09,.049),.009)
        p.box(glow(),(x,y,z+.029),(w-.136,.017,.019),.002)


def hand(f):
    # Same shirt and skin as the breakfast animation. Wrist is the pivot.
    # Right palm faces down, with each fingertip curved toward the cushion.
    from porch import soft_curve
    q=f.movable("PetHand")
    skin=('skin','c58354')
    soft_curve(q,[(0,0,.03),(.003,0,0),(.004,-.003,-.05),
                  (.001,-.006,-.087),(.001,-.01,-.102)],
               [.03,.034,.045,.041,.009],skin,24,.61)
    q.bead(skin,(-.026,-.015,-.048),.026,13,scale=(.84,.71,1.29),R=ry(.21))
    soft_curve(q,[(-.031,-.013,-.04),(-.046,-.016,-.062),(-.063,-.027,-.084),
                  (-.068,-.032,-.104),(-.068,-.033,-.111)],
               [.018,.015,.012,.011,.004],skin,13,.9)
    q.bead(('skin','d69770'),(-.075,-.025,-.101),.008,10,scale=(.29,.71,.88),R=rz(-.72))
    for i,span in enumerate([.072,.081,.074,.056]):
        x=(i-1.5)*.021
        w=(.0115 if i<3 else .0095)
        end=-.087-span
        u=x*1.26
        soft_curve(q,[(x,-.004,-.073),(x,-.004,-.089),(x*1.16,-.011,-.087-span*.52),
                      (u,-.023,end+.011),(u,-.032,end),(u,-.036,end-.002)],
                   [w*1.07,w*1.03,w,w*.941,w*.8,w*.252],skin,14,.94)
        q.bead(('skin','d69770'),(u,-.022,end-.003),w*.55,10,scale=(.98,.34,1.24),R=rx(-.81))


def sprayer(f):
    # A brass extension wand for high shelves. The solver aims the middle
    # sections along local +Y, and the outlet back toward the soil.
    p=f.movable("Sprayer")
    for y,r,h,tint in [(-.023,.025,.109,'353f36'),(.049,.019,.117,'745c37'),
                       (.138,.026,.081,'395649'),(.177,.019,.069,'916849')]:
        p.cyl(paint(tint),(0,y,0),r,h,18,.004)
    for y in [-.073,-.042,.027,.098,.164,.188]:
        p.cyl(brass('d79553'),(0,y,0),.027,.009,17,.001)
    for y in range(8):
        p.cyl(cable('2e4532'),(0,.102+.008*y,0),.028,.003,18,.001)
    p.box(ink('425044'),(.016,.06,-.024),(.017,.111,.021),.005,rx(.231))
    p.cyl(ink('c26837'),(.014,.121,-.018),.018,.02,15,.003,FRONT)
    p.cable(cable('20372f'),[(0,-.046,0),(.003,-.171,0),(.071,-.226,.095),
                           (.193,-.332,.334),(.297,-.498,.744)],.009,9)
    p=f.movable('Extension')
    p.cyl(brass('c09251'),(0,.264,0),.016,.528,13)
    p.cyl(ink('315446'),(0,.744,0),.013,.513,13)
    for y in [.01,.5,.528,.971]:
        p.cyl(metal('a69c88'),(0,y,0),.019,.015,14,.002)
    p=f.movable('Sprinkler')
    p.bead(brass('e4bc77'),(0,0,0),.024,13)
    p.cyl(brass('946c3c'),(0,.018,0),.019,.062,14,.002)
    p.lathe(ink('385e4b'),(0,.045,0),[(.012,0),(.033,.002),(.05,.026),(.055,.052)],21)
    p.cyl(brass('cc9951'),(0,.099,0),.057,.016,21,.003)
    p.cyl(metal('867755'),(0,.108,0),.05,.003,21,.001)
    for i in range(19):
        p.cyl(cable('303533'),(.009*sqrt(i)*sin(i*2.393),.109,.009*sqrt(i)*cos(i*2.393)),.003,.002,6)


def family(f):
    # The house wall, centered at z=0, normal toward -X. A walnut picture
    # light, letter shelf and hooks for the house and garage keys.
    p=f.movable("Family")
    wall=p.sub((5.46,0,0),ry(-pi*.5))
    for i in range(27):
        if -1<=i-13<=8: continue
        q=wall.sub((.312*(i-13),.564,0))
        q.box(grain(['30483c','2c483f','365144'][i%3]),(0,0,0),(.304,.851,.035),.002)
        q.frame(ink('384c3d'),(0,0,.017),.272,.803,.019,.012,.002)
    for x,w in [(-2.404,3.589),(3.412,1.604)]:
        q=wall.sub((x,1.01,.014))
        q.box(oak('895e39'),(0,0,0),(w,.081,.09),.006)
        q.box(brass('8e653a'),(0,-.03,.048),(w,.009,.01),.002)
    q=wall.sub((-1.761,2.076,0))
    q.box(oak('75472c'),(0,0,.017),(1.781,1.126,.061),.009)
    q.box(paper('eadac2'),(0,0,.052),(1.693,1.047,.011))
    q.frame(oak('bf8854'),(0,0,.051),1.78,1.122,.043,.045,.009)
    q.frame(brass('ad7c43'),(0,0,.065),1.702,1.059,.013,.017,.004)
    q.box(ink('29483b'),(0,0,.061),(1.48,.833,.004))
    q.frame(paper('b1a083'),(0,0,.062),1.489,.842,.005,.005)
    # A folded envelope and a pair of keys give the ledger a physical home.
    keyrail=wall.sub((-1.76,1.407,.053))
    keyrail.box(oak('ad7a53'),(0,0,0),(1.59,.135,.066),.009)
    keyrail.box(brass('865d33'),(0,.058,.027),(1.529,.012,.032),.003)
    fasteners(keyrail,.739,.035,.037,.009)
    for idx,x in enumerate([-.604,-.443,-.207,.376,.566,.689]):
        hook=keyrail.sub((x,-.021,.034))
        hook.cyl(brass('9c7845'),(0,0,.013),.023,.026,13,.002,FRONT)
        hook.cable(brass('cda36d'),[(0,0,0),(0,-.046,.013),(0,-.062,.032),
                                    (0,-.058,.062),(0,-.031,.067)],.007,9)
        if idx in [2,5]: continue
        key=hook.sub((.008,-.087,.041),rz(.163 if idx%2 else -.212))
        key.cyl(brass('cfa553'),(0,0,0),.036,.007,20,.001,FRONT,inner=.031)
        key.cyl(steel('a5a695'),(0,-.042,.002),.02,.009,16,.001,FRONT,inner=.011)
        key.box(steel('9d9481'),(0,-.085,0),(.012,.083,.006),.001)
        for offset in [.119,.106,.093]:
            key.box(steel('b2a291'),(.006,-offset,0),(.019,.008,.007))
        fob=key.sub((.005,-.03,.017),rz((-1)**idx*.26))
        fob.box(ink(['ab4e2b','315645','b38c5a','174044','e8cca5'][idx]),(0,-.052,.0),(.041,.107,.012),.008)
        fob.cyl(brass(),(0,-.011,.006),.006,.005,9,R=FRONT)
        fob.box(paper(PAPER),(0,-.061,.008),(.027,.054,.003))
    note=keyrail.sub((.049,-.024,.036),rz(-.077))
    note.box(paper('c9a373'),(0,-.007,.004),(.317,.209,.008))
    note.box(paper('f0e1bd'),(.013,-.009,.012),(.279,.169,.008))
    for side in [-1,1]:
        note.rod(paper('bba98c'),(.143*side,.069,.016),(.017,-.027,.016),.002,5)
    note.cyl(ink('b54326'),(.015,.0,.016),.021,.009,15,.001,FRONT)
    note.box(brass('c39555'),(0,.083,.026),(.062,.039,.029),.007)
    # Slimline picture light with flexible swan neck.
    hook=wall.sub((-1.761,2.741,0))
    hook.cyl(brass(),(0,0,.033),.067,.067,24,.006,FRONT)
    hook.cable(brass(),[(0,0,.034),(0,.072,.079),(0,.073,.185),(0,.009,.225)],.014,10)
    hook.box(ink('263738'),(0,-.001,.218),(.667,.092,.123),.019)
    hook.box(brass('cc9859'),(0,-.02,.287),(.671,.023,.019),.006)
    hook.box(bulb(),(0,-.051,.214),(.587,.017,.092),.003)
    for d in [-1.,1.]:hook.box(brass('ae834d'),(.328*d,-.003,.221),(.025,.093,.138),.009)
    # Two personal prints flank the reading light. Silkscreen art is geometry
    # so the paw pads retain a clean silhouette at every render resolution.
    for d in [-1.,1.]:
        pic=wall.sub((1.13+.773*d,2.11,.023),rz(.023*d))
        pic.box(oak('a36f46'),(0,0,.021),(.504,.57,.051),.006)
        pic.box(paper('f3dfbf'),(0,0,.051),(.465,.528,.009))
        pic.frame(oak('bf8b55'),(0,0,.047),.505,.568,.024,.033,.004)
        pic.box(ink('b65a38' if d<0 else '255047'),(0,.028,.057),(.386,.397,.006))
        if d<0:
            paw=pic.sub((0,.028,.065),rz(-.19))
            paw.bead(paper(PAPER),(0,-.039,0),.071,19,scale=(1.089,.821,.062))
            for j in range(4):
                a=(j-1.5)*.647
                paw.bead(paper(PAPER),(.119*sin(a),.114*cos(a),0),.027,13,scale=(.936,1.273,.18),R=rz(-a*.481))
        else:
            ink1=paper('edcc94')
            for side in [-1.,1.]:
                pic.rod(ink1,(0,.149,.066),(.136*side,.031,.066),.011,9)
                pic.rod(ink1,(.101*side,.05,.066),(.101*side,-.084,.066),.012,9)
            for y in [.022,-.013,-.047]:
                pic.box(ink1,(0,y,.066),(.149,.015,.009))
            pic.cyl(paper('d08340'),(.101,.127,.063),.037,.008,14,R=FRONT)
        pic.box(brass('ae814d'),(0,-.216,.061),(.169,.026,.012),.003)
    # Conduit into the existing switch next to the couch.
    rail=wall.sub((2.8,1.491,-.002))
    rail.cyl(metal('705644'),(0,.981,0),.014,1.798,9)
    rail.box(brass('8d683f'),(0,.144,.006),(.058,.043,.032),.006)
    for h in [.359,1.188,1.577]:
        rail.cyl(brass('b78a51'),(0,h,0),.024,.044,11,.004)
    # Low-voltage fuse panel, power supply cable and warm pilot.
    panel=wall.sub((-3.504,2.138,.027))
    panel.box(ink('3b5249'),(0,0,0),(.529,.653,.112),.021)
    panel.box(steel('83745c'),(0,0,.062),(.483,.602,.031),.009)
    panel.box(ink('536358'),(0,0,.078),(.452,.569,.016),.007)
    panel.box(cable('363830'),(0,.035,.089),(.371,.312,.012))
    for x in [-.094,.094]:
        for j in range(4):
            y=-.067+j*.07
            panel.box(paper('d3b58d'),(x,y,.104),(.157,.052,.021),.002)
            panel.box(cable('252724'),(x-.031,y,.12),(.032,.038,.024),.004)
    panel.box(paper('e3c49b'),(0,.233,.09),(.338,.049,.013))
    panel.box(ink('8a3626'),(0,-.196,.099),(.319,.082,.036),.007)
    for x in [-.106,.117]:
        panel.cyl(steel('857863'),(x,.791,-.016),.024,.957,11)
        for h in [.486,.937]:panel.cyl(ink('754c32'),(x,h,-.016),.031,.031,11)


def saucer(f):
    p=f.movable('DripTray')
    p.lathe(paint('8f5137'),(0,0,0),[(0,.002),(.164,.002),(.182,.009),
            (.19,.026),(.189,.031),(.183,.032),(.175,.013),(.165,.008),
            (0,.008)],29,smooth=True)
    p.cyl(brass('c69568'),(0,.027,0),.191,.004,29,.001,inner=.182)


def main():
    args=command()
    f=Parts('StudioHome')
    for section in (music,coffee,salvage,restored,gantry,robot,renovation,hand,sprayer,family,saucer):
        if not args.only or args.only==section.__name__:
            section(f)
    f.write(args.rays)

if __name__=='__main__':
    main()

