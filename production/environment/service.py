"""Restored intake desk, brass bell, register, receipt printer and stationery."""
from kit import *

def desk(f):
    intake_trolley(f)
    p=f.group('Intake and pickup',(-4.945,0,0),ry(pi/2))
    # Walnut carcass, painted bolection mouldings and recessed tongue-and-groove fronts.
    p.box(oak('d2a680'),(0,.489,0),(3.619,.954,.834),.014,step=.15)
    p.box(paint(DEEP),(0,.078,0),(3.646,.156,.87),.008)
    p.box(paint(INK),(0,.04,0),(3.49,.08,.76),.004)
    p.box(oak('c79269'),(0,.954,0),(3.711,.036,.93),.008)
    for side in (-1,1):
        p.box(oak('f2d4b3'),(1.811*side,.555,0),(.018,.784,.823),.003)
        for z in [-.342,-.172,0,.172,.342]:
            p.box(grain('dcbb9f'),(side*1.822,.552,z),(.019,.787,.169),.003)
        p.box(oak('c8966f'),(1.819*side,.104,0),(.025,.114,.814),.003)
        p.box(brass('b28448'),(side*1.834,.133,0),(.004,.012,.844),.001)
    for back in (False,True):
        g=p.sub((0,0,0),ry(pi) if back else None)
        g.box('102725',(0,.557,.421),(3.629,.794,.01))
        for i in (-1,1):
            for j in range(8):
                x=i*.893+(j-3.5)*.205
                g.box(paint(['2b483d','2d4c3f','2e4c40','284639'][j%4]),(x,.549,.431),(.203,.726,.019),.002,step=.088)
            g.frame('355245',(i*.893,.553,.44),1.715,.789,.04,.033,.005)
            g.frame(brass('a78054'),(i*.893,.553,.445),1.624,.702,.006,.01,.002)
            if not back:
                sign(g,(i*.893,.575,.471),1.405,.419,'PICKUP' if i<0 else 'DROP-OFF','efdbb7',DEEP if i<0 else '89391e','ROCKB',False)
            else:
                sign(g,(i*.893,.575,.471),1.405,.385,'TECHSIM',DEEP,PAPER,'ROCKB',False)
        for y,h in [(.093,.137),(.935,.093)]:
            g.box('253f33',(0,y,.442),(3.648,h,.048),.004)
            g.box(brass('a77c49'),(0,y+h/2-.012,.466),(3.624,.006,.002))
        for x in (-1.78,0,1.78):
            g.box('263b33',(x,.533,.449),(.097,.803,.057),.007)
            if not x:
                g.box(brass('ab7e46'),(0,.533,.479),(.024,.801,.007),.002)
            for y,h in [(.113,.136),(.924,.098)]:
                g.box(brass('c79655'),(x,y,.479),(.117,h,.017),.004)
                if x:
                    g.box(brass('bc8b53'),(np.sign(x)*1.831,y,.382),(.016,h,.196),.003)
                for dx in (-.034,.034):g.screw((x+dx,y,.491),.009,brass('8a6038'))
    # Two edge profiles around the worktop, centre surface Y=1.050 m.
    p.box(oak(),(0,.999,0),(3.753,.074,.988),.018,step=.095)
    p.box(oak('dbb486'),(0,1.014,0),(3.758,.009,.99),.003)
    p.box(oak(),(0,1.036,0),(3.742,.028,.977),.010)
    p.skin(oak(),(0,1.0509,0),3.72,.956,step=.042)
    # Leather desktop pads with double row of embossing.
    for x,w in [(-.795,.925),(1.046,1.297)]:
        p.rounded(('leather','3c3028'),(x,1.057,-.01),(w,.010,.586),.025)
        p.rounded(('leather','71533a'),(x,1.062,-.01),(w-.016,.003,.57),.022)
        p.rounded(('leather','302c26'),(x,1.064,-.01),(w-.023,.003,.563),.020)
    register(p.sub((-1.537,1.051,.075),ry(.052)))
    printer(p.sub((-.118,1.051,.085),ry(-.109)))
    pencils(p.sub((.171,1.051,-.088)))
    bell(p.sub((.316,1.051,.273)))

def register(g):
    for x in (-.222,.222):
        for z in (-.182,.182):g.cyl(cable(),(x,.008,z),.034,.016,10)
    g.rounded(cable(),(0,.029,0),(.573,.035,.493),.021)
    g.box(paint('273936'),(0,.087,0),(.567,.112,.488),.011)
    g.box(paint('303931'),(0,.093,.238),(.513,.085,.028),.004)
    g.frame(brass('ae8151'),(0,.093,.256),.494,.071,.007,.006,.002)
    g.cyl(brass(),(0,.092,.261),.023,.009,24,.001,FRONT)
    g.box('151816',(0,.092,.266),(.004,.026,.003))
    for x in (-.26,.26):
        g.screw((x,.09,.245),.008)
        for z in (-.211,.211):
            g.box(brass('bc8d56'),(x,.108,z),(.058,.082,.08),.006)
            g.screw((x,.094,z+np.sign(z)*.04),.006)
    g.box('383f36',(0,.153,0),(.531,.024,.439),.005)
    g.sub(R=rz(-pi/2)).extrude('293531',[(-.153,-.21),(-.234,-.21),(-.398,.003),(-.398,.19),(-.153,.19)],-.218,.218)
    g.box('202c29',(0,.279,.048),(.481,.241,.336),.024)
    head=g.sub((0,.296,.165),rx(-.08))
    head.box('38423a',(0,0,0),(.461,.278,.139),.024)
    head.rounded(brass('997849'),(0,.005,.072),(.421,.011,.203),.035,FRONT)
    head.rounded('132621',(0,.005,.082),(.405,.014,.188),.033,FRONT)
    head.rounded(glass('1c3925'),(0,.005,.091),(.382,.012,.164),.025,FRONT)
    for x in (-.204,.204):
        for y in (-.11,.11):head.screw((x,y,.07),.006)
    head.box(brass('9e7652'),(0,-.11,.074),(.09,.007,.005))
    for x in (-1,1):
        # Vent louvres under the raised screen
        for j in range(10):
            g.box('0e1614',(x*.241,.265,-.085+.012*j),(.004,.056,.005))
        g.screw((x*.242,.198,.141),.009,R=rz(-x*pi/2))
    keys=g.sub((0,.246,-.152),rx(.49))
    keys.box('202321',(0,-.018,.035),(.41,.029,.184),.006)
    for row in range(4):
        for j in range(9):
            keys.box(plastic((IVORY if (j+row)%4==0 else PEWTER) if j<8 else RED),
                     ((j-4)*.041,.005,row*.039-.03),(.033,.021,.031),.003)
    # Thick cloth-braided power cord disappearing through a grommet.
    g.cable(cable(),[(-.18,.12,-.224),(-.21,.11,-.273),(-.231,.065,-.31),
                     (-.231,.031,-.352),(-.221,.008,-.403)],.007)
    g.cyl('282824',(-.221,.002,-.403),.028,.005,12)

def printer(g):
    g.rounded('3b3b32',(0,.013,0),(.267,.025,.266),.025)
    g.rounded(plastic('e1cfab'),(0,.067,0),(.25,.109,.264),.022)
    g.box(plastic('ebdab9'),(0,.113,-.035),(.244,.076,.179),.019)
    g.box(cable(),(0,.156,.027),(.197,.019,.031),.004)
    g.box(paint(IVORY),(0,.142,.084),(.249,.032,.085),.008)
    g.box(cable(),(0,.148,.124),(.25,.004,.01))
    g.rounded('294539',(.082,.162,.085),(.049,.017,.023),.005)
    g.cyl(bulb(),(.034,.158,.086),.004,.004,10)
    im,d=ink((368,530),'f2ebd9')
    line_text(d,(23,17,320,61),'TechSim','ROCKB','485047')
    line_text(d,(25,93,317,31),'R E P A I R   D E S K','consolab','52554d')
    for i in range(7):
        d.line((42,161+i*36,218+(i*39%103),161+i*36),'#828478',width=4)
    for i in range(48):
        d.line((44+i*6,430,44+i*6,491),'#44473a',width=1+(i*17%5))
    m=g.file.label('Receipt stock',im,double=True)
    path=np.linspace(-.8,1.96,17)
    coords=np.array([[side*.082,.173+.086*cos(a),.097+.079*sin(a)] for a in path for side in (-1,1)])
    coords[:2,1]=.151
    n=[[0,cos(a),sin(a)] for a in path for side in (-1,1)]
    uv=[[i,j/16] for j in range(17) for i in (0,1)]
    tri=[[2*i,2*i+1,2*i+2,2*i+2,2*i+1,2*i+3] for i in range(16)]
    g.batch(m,coords,n,tri,uv)

def bell(g):
    g.lathe(cable(),(0,0,0),[(0,0),(.11,.001),(.116,.006),(.117,.016),(.11,.024),(.105,.031),(.093,.033),(0,.033)],32,smooth=True)
    g.cyl(brass('a6743c'),(0,.029,0),.103,.01,32,.003)
    g.cyl(cable(),(0,.041,0),.088,.02,24,.004)
    g.lathe(brass('ffd26f'),(0,.05,0),[(.096,0),(.097,.006),(.092,.013),(.089,.029),(.082,.045),(.073,.056),(.06,.067),(.04,.075),(.014,.08),(0,.08)],36,smooth=True)
    g.cyl(brass('edac5b'),(0,.138,0),.009,.029,14,.001)
    g.cyl(cable(),(0,.151,0),.024,.009,22,.002)
    g.cyl(brass('fad479'),(0,.157,0),.027,.01,20,.003)

def pencils(g):
    g.lathe(brass('bc9051'),(0,0,0),[(0,0),(.067,0),(.074,.008),(.075,.017),(.07,.023),(.077,.159),(.08,.164),(.077,.174),(.071,.174),(.066,.038),(0,.038)],26)
    rng=random.Random(857)
    for i in range(9):
        a=i*2.399
        stem=g.sub((cos(a)*.014,.036,sin(a)*.014),ry(-a)@rz(-.28-rng.random()*.107))
        h=.213+.147*rng.random()
        stem.cyl(paint([YELLOW,RED,TEAL,COFFEE,STEEL][i%5]),(0,h/2,0),.009,h,7)
        if i%2:
            stem.cyl(oak(),(0,h+.013,0),.009,.026,7,top=.002)
            stem.cyl(cable(),(0,h+.029,0),.003,.007,7,top=.0005)
        else:
            stem.cyl(metal(),(0,h-.01,0),.011,.021,9)
            stem.cyl(plastic('bf6951'),(0,h+.005,0),.009,.012,9,.002)


def intake_trolley(f):
    """Sheltered incoming tray on a rail-bound two-shelf caster trolley."""
    p=f.group('Intake tray',(-4.956,0,-2.319),ry(pi/2))
    for i in (-1,1):
        for s in (-1,1):
            x=.309*i;z=.321*s
            p.cyl(cable(),(x,.064,z),.061,.039,14,.003,R=rz(pi/2))
            p.cyl(metal(),(x,.064,z),.038,.047,12,.004,R=rz(pi/2))
            p.box(brass('a77c47'),(x,.127,z),(.058,.069,.073),.006)
            p.cyl(metal('4f4b40'),(x,.506,z),.021,.732,12)
            p.cyl(brass(),(x,.176,z),.03,.043,12,.004)
            p.cyl(brass(),(x,.823,z),.03,.046,12,.004)
    p.box(paint('355343'),(0,.202,0),(.694,.063,.706),.006)
    p.box(paint('204638'),(0,.838,0),(.714,.102,.728),.012)
    p.box(brass('b88a54'),(0,.892,0),(.735,.029,.745),.008)
    p.box(cable(),(0,.907,0),(.701,.016,.716),.004)
    for s in (-1,1):
        p.box(brass('cb9d5a'),(.357*s,.916,0),(.016,.048,.74),.005)
        p.box(brass('c69958'),(0,.916,.362*s),(.71,.048,.016),.005)
    # Incoming stock below the active tray.
    for j in range(2):
        y=.333+j*.199
        p.box(paper('b58b5b'),(0,y,-.023),(.526,.183,.474),.004)
        p.box(paper('cda374'),(0,y+.069,-.023),(.538,.048,.49),.005)
        p.box(paper('eed9b8'),(0,y,.218),(.124,.051,.009))
    sign(p,(0,.796,.369),.58,.123,'IN TRAY',DEEP,PAPER,'GILB____',False)
