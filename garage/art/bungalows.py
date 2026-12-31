"""Craftsman homes along the service street. Each is a real walkaround shell.
Front elevations face +Z. Every lot is 10.4 m across and reaches the curb.
"""
from street_kit import *

# Siding, contrast woodwork, shutters, roof, entrance and flowers
PALETTE = [
    ('f2d8aa','fff0cd','254438','414851','205349','fff1d3'),
    ('brick','ffe7be','61392a','46515a','893121','f5b995'),
    ('b2d4c3','fff1d2','26493f','435562','c89449','fff3d9'),
    ('dea46f','ffebbd','2e5154','465050','2a6469','f19c80')]
PITCH=10.4
PORCH=.574
CURB=7.426
ROOF_TRIM='d2ba95'


def face(p,c,x,y,z,w,h):
    p.batch(c,[(x-w/2,y-h/2,z),(x+w/2,y-h/2,z),(x+w/2,y+h/2,z),(x-w/2,y+h/2,z)],
            [0,0,1],[0,1,2,0,2,3])


def plane(q,m,a,b,c,d):
    n=unit(np.cross(np.array(b)-a,np.array(c)-a))
    if n[2]<0:n=-n
    q.batch(m,[a,b,c,d],n,[0,1,2,0,2,3])


def beam(p, color, a, b, width, depth=None):
    a,b=np.asarray(a),np.asarray(b)
    v=b-a
    p.box(color,(a+b)*.5,(width,np.linalg.norm(v),depth or width),R=align_y(v))


def branch_spray(p,rng,center,size,petals='f0d49c',count=14):
    # Lobed leaves and clustered flowers catch the sun at the garden edge.
    h=size*.66
    q=p.sub(center)
    for i in range(count):
        a=i*2.3997+rng.random()*.34
        d=np.array([cos(a),rng.uniform(.22,.83),sin(a)])
        d*=rng.uniform(.49,1.21)*size
        tip=d*.97
        tip[1]*=.56
        rib=np.array([-sin(a),0.,cos(a)])*size*.127
        mid=d*.594+[0.,.229*size,0.]
        norm=unit(np.array([cos(a)*.3,1,sin(a)*.3]))
        q.batch(('foliage',str(rng.choice(['47642b','4d662e','7a9542','365322','6d872d']))),
            [[0,0,0],mid-rib,tip,mid+rib,mid+.14*size*norm],
            norm,[0,1,4,1,2,4,2,3,4,3,0,4],c=[.44,.82,1.,.95,.91])
    for i in range(4):
        a=i*1.57
        d=np.array([cos(a),rng.uniform(.62,.97),sin(a)])
        center=d*[size*.505,h,size*.505]
        q.bead(('foliage',petals),center,size*.133,6,scale=(1,.87,1))
        q.bead(('foliage','f0bc65'),center+np.array([0.,.078,.12])*size,size*.054,5)


def hydrangea(p,rng,x,z,w,h,palette):
    origin=np.array([x,0.,z])
    radii=np.array([w,h*.56,w*.857])
    leaves(p,rng,origin+[0.,h*.47,0.],radii,74,w*.245,
           ['437028','587e34','326428','4c8534','5d7831'])
    count=6
    sides=7
    # Small irregular clusters mixed through the canopy.
    for j in range(count):
        a=j*2.399
        r=rng.uniform(.146,.83)
        bud=origin+[w*r*cos(a),h*(1.-.28*r),w*r*sin(a)]
        color=palette[j%len(palette)]
        radius=rng.uniform(.079,.145)
        for k in range(sides):
            b=k*2.399
            center=bud+[radius*.7*cos(b),k*.22*radius,radius*.7*sin(b)]
            q=p.sub(center,ry(b*.8))
            # Folded flowers, complementary center shadows.
            q.batch(('foliage',color),np.array([[-.62,.14,0.],[0.,.68,.22],[.64,.13,0.],
                      [.71,-.45,.11],[0.,-.56,.27],[-.81,-.29,.36],[0.,0.,.69]])*radius,
                      unit([0.,.41,1.]),[0,1,6,1,2,6,2,3,6,3,4,6,4,5,6,5,0,6],
                      c=[.76,1.,.97,.81,.46,.63,.84])


def gable(q,width,rise,eave,depth,trim,roof,wall,slate=False,shakes=False):
    # Main ridge runs away from the road. Rafters meet a continuous rake board.
    h=width*.5
    p=q.sub((0,eave,0))
    if wall:
        m=paper(wall) if wall!='brick' else ('brick','dcae90')
        for z,normal in [(0.,1.),(-depth,-1.)]:
            p.batch(m,[(-h,0,z),(0,rise,z),(h,0,z)],[0,0,normal],[0,1,2])
        if shakes:
            n=max(4,int(rise/.157))
            for j in range(n):
                height=rise/n
                y=j*height
                reach=h*(1-j/n)
                reach2=h*(1-(j+1)/n)
                plane(p,m,(-reach,y,.035),(reach,y,.035),(reach2,y+height,.012),(-reach2,y+height,.012))
                face(p,paper('69573e'),0,y,.038,reach*2,.016)
    theta=atan2(rise,h)
    diag=sqrt(h*h+rise*rise)
    over=.307 if depth>3 else .192
    thick=.12 if depth>3 else .078
    for s in (-1,1):
        r=rz(-s*theta)
        center=np.array([0.,rise,-depth*.5])
        length=diag+over
        run=depth+2*over
        base=p.sub(center,r)
        base.box(paper(roof),(s*length*.49,.012,0),(length*1.023,thick,run))
        base.box(paper(trim),(s*length*.5,-.051,run*.5),
                 (length,.194 if depth>3 else .146,.109))
        base.box(paper(ROOF_TRIM),(s*length*.5,-.126,run*.5-.033),
                 (length,.081,.108))
        base.box(paper('292f31'),(s*length*.5,.071,run*.5+.029),
                 (length+.013,.043,.072))
        base.box(paper(trim),(s*length,-.043,0),(.156,.181,run+.067))
        base.box(paper('615449'),(s*length,.039,0),(.171,.057,run+.097))
        if slate:
            # Courses of slate, real offsets to the edge of the roof.
            bands=max(3,int(length/.31))
            for i in range(bands):
                x=s*(i+.5)*length/bands
                base.box(paper(roof if i%3 else '596069'),(x,.077,0.),
                         (length/bands,.037,run-.015),R=rz(.048*s))
        for end in (-1.,1.):
            base.box(paper(trim),(s*length*.93,-.119,end*(run*.5-.122)),(.357,.122,.086))
    p.box(paper('4e5150'),(0,rise+.067,-depth*.5),(.189,.098,depth+2*over+.063))


def light(p, pos):
    lamp=p.sub(pos)
    bronze=paper('493b2a')
    lamp.box(bronze,(0.,0.,0.),(.114,.201,.103))
    lamp.box(bronze,(0.,.135,.14),(.237,.056,.211))
    lamp.box(bronze,(0.,-.135,.14),(.206,.04,.176))
    lamp.box(bulb(),(0.,0.,.14),(.152,.236,.149))
    lamp.cyl(bronze,(0.,.187,.14),.157,.084,6,top=.038)
    for s in (-1,1):
        lamp.box(bronze,(s*.077,0.,.213),(.018,.259,.02))
    p.file.light(lamp.origin+lamp.R@np.array([0.,0.,.226]),1.36,3.61)


def window(p,rng,at,kind,wide=False,shutter=True,blooms=False,small=False):
    siding,trim,accent,roof,door,pink=PALETTE[kind]
    q=p.sub(at)
    width=1.67 if wide else 1.122
    if small:width*=.788
    height=1.513 if not small else .942
    frame=paper(trim)
    shade=paper('5c5443')
    dark=paper('292e2e')
    # Recess, sash, inner curtains and sky reflections.
    q.box(shade,(0.,0.,.007),(width+.198,height+.168,.093))
    q.box(dark,(0.,0.,.076),(width,height,.054))
    count=6 if wide else 4
    for row in range(4):
        for col in range(count):
            w=width/count
            h=height*.25
            x=-width*.5+w*(col+.5)
            y=-height*.5+h*(row+.5)
            color=rng.choice(['293433','303930','393932','373123'])
            if col in (0,count-1) and row<3:
                color=rng.choice(['8e795c','968162','77654a'])
            if row==3:
                color=rng.choice(['536465','5c675f','495553'])
            face(q,paper(str(color)),x,y,.105,w-.015,h-.019)
    for i in range(1,count):
        q.box(frame,(width*(i/count-.5),0.,.131),(.027 if i!=count//2 else .054,height,.061))
    for i in range(1,4):
        q.box(frame,(0.,height*(i/4-.5),.134),(width,.029 if i!=2 else .064,.056))
    for sign in (-1,1):
        q.box(frame,(sign*(width+.075)*.5,0.,.088),(.096,height+.142,.169))
        q.box(frame,(0.,sign*(height+.078)*.5,.105),(width+.178,.091,.193))
    q.box(frame,(0.,height*.5+.119,.091),(width+.327,.076,.266))
    q.box(frame,(0.,-height*.5-.086,.151),(width+.344,.113,.317))
    if shutter:
        for sign in (-1,1):
            x=sign*(width*.5+.307)
            q.box(paper(accent),(x,0.,.069),(.363,height+.112,.086))
            q.box(paper('242d26'),(x,0.,.115),(.274,height-.02,.015))
            for i in range(10):
                face(q,paper(accent),x,height*(i/10-.451),.129,.26,height*.085)
    if blooms:
        t=q.sub((0.,-height*.5-.183,.238))
        t.box(paper(accent),(0,0,0),(width+.126,.207,.261))
        t.box(paper(trim),(0,.086,0),(width+.181,.051,.301))
        for i in range(5):
            branch_spray(t,rng,((i-2)*width*.192,.115,0.),.237,pink,10)


def doorway(p,kind):
    siding,trim,accent,roof,door,pink=PALETTE[kind]
    q=p.sub((0.,PORCH,0.))
    frame=paper(trim)
    q.box(paper('4e4634'),(0.,1.101,.029),(1.145,2.201,.148))
    q.box(paper(door),(0.,1.087,.128),(.995,2.162,.089))
    for s in (-1,1):
        q.box(frame,(s*.58,1.108,.143),(.14,2.233,.172))
        for h in (.42,1.044):
            q.box(paper('35291f'),(s*.211,h,.174),(.324,.492,.019))
            q.box(paper(door),(s*.211,h,.187),(.286,.439,.032))
    for j in range(3):
        for i in range(2):
            q.box(paper(['705236','a26e37','674d2a'][(j+i)%3]),((j-1)*.271,1.62+i*.256,.18),(.238,.219,.048))
    q.box(frame,(0,2.237,.167),(1.427,.164,.217))
    q.box(frame,(0,2.351,.143),(1.569,.081,.268))
    q.box(paper('bd8b47'),(.39,1.001,.204),(.09,.223,.044))
    q.bead(paper('f7c479'),(.39,1.019,.268),.058,8)
    q.box(paper('927248'),(0,1.376,.215),(.419,.083,.057))
    for sign in (-1,1):
        light(q,(sign*.863,1.831,.084))


def pillar(p,x,z,kind):
    q=p.sub((x,PORCH,z))
    trim=paper(PALETTE[kind][1])
    q.box(('brick','daac90'),(0.,.377,0.),(.482,.754,.453))
    q.box(stone('fff4d8'),(0.,.777,0.),(.552,.124,.546))
    q.box(trim,(0.,1.564,0.),(.226,1.555,.226))
    for y,r,h in [(.891,.344,.108),(.959,.291,.082),(2.243,.28,.091),(2.326,.359,.118)]:
        q.box(trim,(0.,y,0.),(r,h,r))
    for s in (-1,1):
        beam(q,trim,(s*.073,1.933,0.),(s*.454,2.349,0.),.083,.113)


def portico(p, rng, kind):
    siding,trim,accent,roof,door,pink=PALETTE[kind]
    width=[2.754,5.37,2.68,6.707][kind]
    depth=[1.331,1.661,1.359,1.872][kind]
    h=PORCH
    q=p.sub((0,0,.032))
    q.box(('brick','deb795'),(0,h*.5,depth*.5),(width+.461,h,depth+.093))
    q.box(stone('f1dfc1'),(0,h-.031,depth*.5),(width+.549,.079,depth+.137))
    for i in range(3):
        lift=(i+1)*h/4
        z=depth+1.036-i*.34
        q.box(('brick','daaa86'),(0,lift*.5,z-.21),(1.967,lift,.441))
        q.box(stone('ead6b3'),(0,lift-.014,z-.203),(2.017,.041,.445))
    for sign in (-1,1):
        if width>3:
            for x in (1.154,width*.5):
                pillar(q,sign*x,depth-.112,kind)
            length=width*.5-1.135
            a=q.sub((sign*(1.134+length*.5),h,depth-.127))
            for y in (.132,.843):a.box(paper(trim),(0,y,0),(length,.091,.103))
            for x in np.arange(-length*.5+.12,length*.5-.081,.155):
                a.box(paper(trim),(x,.469,0),(.049,.709,.067))
        else:
            pillar(q,sign*1.186,depth-.104,kind)
        # Terracotta pots and a hanging planter under the porch rafters.
        pot=q.sub((sign*.834,h,depth-.338))
        pot.cyl(paper('a75635'),(0,.166,0),.126,.341,10,top=.195)
        pot.cyl(paper('cc8053'),(0,.316,0),.218,.056,10)
        branch_spray(pot,rng,(0,.346,0),.364,pink,14)
    q.box(paper(trim),(0,2.99,depth*.5),(width+.571,.161,depth+.35))
    q.box(paper('715e42'),(0,2.929,depth+.036),(width+.573,.061,.129))
    if kind in (1,3):
        slope=atan2(.511,depth+.47)
        q.box(paper(roof),(0,3.317,depth*.469),(width+.861,.122,depth+.595),R=rx(slope))
        q.box(paper(trim),(0,3.064,depth+.301),(width+.872,.097,.106))
        q.box(paper('4b4232'),(0,3.145,depth+.357),(width+.903,.074,.077))
        for s in (-1,1):
            q.box(paper(trim),(s*(width+.79)*.5,3.273,depth*.448),(.109,.138,depth+.568),R=rx(slope))
    else:
        gable(q.sub((0,0,depth+.139)),width+.257,.626,3.042,depth+.27,trim,roof,siding)
    q.box(('matte','846442'),(0,PORCH+.024,.714),(.959,.012,.579))

def shell(p,kind,rng):
    siding,trim,accent,roof,door,pink=PALETTE[kind]
    w=[7.842,7.61,7.234,8.123][kind]
    d=[6.95,7.318,7.883,6.913][kind]
    h=[3.516,3.687,3.763,3.674][kind]
    rise=[2.529,2.763,2.841,2.395][kind]
    brick=('brick','fedfbc')
    wall=brick if siding=='brick' else paper(siding)
    base=q=p.sub((0.,0.,0.))
    base.box(('brick','e0c1a7'),(0.,.189,-d*.5),(w+.183,.587,d+.139))
    base.box(stone('d8caaf'),(0.,.501,-d*.5),(w+.222,.122,d+.173))
    # The material is not a flat elevation. Clapboards include their lower reveal,
    # angled main planes and rake cuts. Brick is the existing scanned masonry.
    p.box(wall,(0.,(h+.55)*.5,-d*.5),(w,h-.55,d))
    if siding!='brick':
        plank=.166
        for y in np.arange(.562,h-.004,plank):
            top=min(y+plank+.008,h+.032)
            x=w*.5
            plane(p,wall,(-x,y,.042),(x,y,.042),(x,top,.01),(-x,top,.01))
            face(p,paper('83694f' if kind!=2 else '3b615d'),0.,y+.008,.044,w,.019)
            for sign in (-1,1):
                flank=p.sub((sign*x,y,-d*.5),ry(sign*pi*.5))
                face(flank,paper('675643'),0.,.011,.011,d,.019)
    for side in (-1,1):
        p.box(paper(trim),(side*(w*.5-.035),2.014,.038),(.154,3.023,.116))
        p.box(paper(trim),(side*(w*.5-.071),h-.038,-d*.5),(.21,.116,d+.232))
        # Small windows, plumbing and fascia visible in oblique views.
        flank=p.sub((side*w*.5,0,-d*.5),ry(side*pi*.5))
        for k in (-1,1):window(flank,rng,(k*1.654,2.16,0.),kind,False,False,False,True)
        p.cyl(paper(trim),(side*(w*.5-.031),1.778,.149),.042,3.516,7)
        for y in (.897,2.586):
            p.box(paper('76634a'),(side*(w*.5-.031),y,.138),(.137,.063,.108))
    gable(p,w,rise,h,d,trim,roof,siding,True,True)
    # Gable vent, paired attic pane or timber truss.
    if kind in (0,1):
        v=p.sub((0.,h+rise*.527,.074))
        v.box(paper(trim),(0.,0.,0.),(.748,.769,.082))
        v.box(paper(accent),(0.,0.,.054),(.558,.593,.041))
        for i in range(6):
            v.box(paper('c6ad8a'),(0.,.234-i*.093,.092),(.526,.047,.099),R=rx(.277))
    elif kind==2:
        window(p,rng,(0.,h+rise*.457,.085),kind,False,True,False,True)
    else:
        p.box(paper(accent),(0.,h+.123,.091),(w,.151,.137))
        for s in (-1,1):
            beam(p,paper(accent),(0,h+.121,.094),(s*1.61,h+rise*.59,.094),.103,.097)
        p.box(paper(accent),(0.,h+rise*.5,.084),(.112,rise,.132))
    # Crowned chimney.
    side=1 if kind%2==0 else -1
    stack=p.sub((side*(w*.5-.861),0.,-2.12-kind*.596))
    high=h+.63*rise+(.51 if kind in (1,3) else .27)
    stack.box(('brick','fae8d4'),(0.,high*.5,0.),(.621,high,.687))
    for i in [0,1]:
        stack.box(paper('8a6348'),(0.,high-.127*i,0.),(.735,.076,.781))
    stack.box(stone('c6a780'),(0.,high+.103,0.),(.813,.117,.819))
    stack.box(paper('703d2d'),(0.,high+.216,0.),(.416,.203,.402))
    for side in (-1,1):
        wpos=side*[2.427,2.626,2.357,2.635][kind]
        window(p,rng,(wpos,2.188,.054),kind,kind in (0,1),kind!=1,kind in (0,2))
        for j in range(3):
            a=q.sub((side*(w*.5-.274),h-.064,j*-.041))
            a.box(paper(trim),(side*j*.041,-j*.066,.096),(.187,.11,.199))
    doorway(p,kind)
    portico(p,rng,kind)


def mailbox(p,kind):
    color=paper(PALETTE[kind][2])
    p.box(paper('c6b491'),(0.,.541,0.),(.105,1.097,.104))
    p.box(paper('ebcb99'),(0.,1.087,.106),(.116,.132,.439))
    beam(p,paper('a58b6d'),(0.,.811,0.),(0.,1.031,.268),.063)
    q=p.sub((0.,1.148,.156))
    q.box(color,(0,.098,0.),(.293,.196,.44))
    q.cyl(color,(0,.187,0.),.147,.446,12,R=FRONT)
    q.box(paper('c3432c'),(.156,.259,.114),(.023,.27,.021))
    q.box(paper('d95732'),(.157,.379,.066),(.023,.078,.097))
    q.box(paper('c9a86b'),(0,.135,.224),(.119,.038,.013))


def fence(p, width, color, posts=True):
    for height in (.234,.739):
        p.box(paper(color),(0,height,0.),(width,.098,.051))
    n=max(2,int(width/.197))
    for i in range(n):
        x=(i/(n-1)-.5)*(width-.175)
        p.box(paper(color),(x,.527,.038),(.116,.937,.055))
        p.box(paper(color),(x,.988,.038),(.082,.082,.055),R=rz(pi*.25))
    if posts:
        for sign in (-1,1):
            x=sign*width*.5
            p.box(paper(color),(x,.573,.04),(.181,1.154,.171))
            p.box(paper(color),(x,1.162,.04),(.216,.072,.219))


def frontyard(p, kind, rng):
    siding,trim,accent,roof,door,pink=PALETTE[kind]
    # The sidewalk is continuous. A concrete edge protects each planting strip.
    w=PITCH
    p.skin(('lawn',['e4d792','e8e4b2','d6e8a2','e5d996'][kind]),(0.,-.029,-.974),w,16.69,step=.206)
    p.box(stone('e9d6b6'),(0.,-.077,CURB-.079),(w,.165,.158))
    for i in range(6):
        x=(i-2.5)*w/6
        p.box(stone('f5ebd6'),(x,-.045,5.949),(w/6-.007,.102,1.239))
    for i in range(3):
        p.box(stone('f9e5cd'),(0.,-.04,4.769-i*1.107),(1.439,.101,1.093))
    p.box(stone('e2cfb3'),(0.,-.042,6.931),(1.439,.101,.759))
    side=1 if kind in (0,2) else -1
    if kind!=3:mailbox(p.sub((side*1.09,0.,6.821)),kind)
    if kind==2:
        for s in (-1,1):
            fence(p.sub((s*3.23,0.,4.363)),3.427,'fff1cf')
    if kind in (1,3):
        fence(p.sub((side*5.087,0.,.176),ry(pi*.502)),7.386,'cab68f')
    for sign in (-1,1):
        q=p.sub((sign*2.786,0.,1.392))
        q.box(('soil','6c492d'),(0.,-.023,0.),(2.832,.053,1.955))
        for i in (-1,0,1):
            x=sign*(2.657+i*.875)
            y=rng.uniform(.513,.854)
            z=rng.uniform(.755,1.175) if kind in (0,2) else rng.uniform(1.811,2.055)
            hydrangea(p,rng,x,z,.625,y,[pink,'ebc99e','ffdda1'])
            hydrangea(p,rng,x-.29*sign,z+.588,.421,.469,[pink,'f7deb2','ee9573'])
        for i in range(4):
            z=2.452+i*.593
            branch_spray(p,rng,(sign*1.114,.017,z),rng.uniform(.263,.422),pink,10)
        for i in range(5):
            center=np.array([sign*4.341,.611,-2.719+i*.853])
            leaves(p,rng,center,np.array([.684,1.313,.926]),81,.264,['315224','456928','5d7031'])
        x=sign*3.989
        z=3.679
        hydrangea(p,rng,x,z,.851,rng.uniform(.657,1.08),[pink,'efaf84'])
    # Small tufts at the pavement instead of an abrupt clipped grass edge.
    for i in range(118):
        x=rng.choice([-1.,1.])*rng.uniform(.826,w*.5-.018)
        z=rng.choice([rng.uniform(4.986,5.356),rng.uniform(6.592,7.224)])
        y=rng.uniform(.029,.104)
        p.batch(('foliage',str(rng.choice(['869547','687c33','96a155']))),
            [(x-.047,-.027,z),(x+.019,y,z-.021),(x+.064,-.027,z)],unit([0.,.75,1.]),[0,1,2])


def house(kind,rays):
    file=Parts(['Cedar','Rowan','Willow','Honey'][kind],True)
    q=file.group('Residence')
    rng=np.random.default_rng(421501+kind)
    shell(q,kind,rng)
    frontyard(q,kind,rng)
    file.write(rays)


if __name__=='__main__':
    args=command()
    for k in range(4):
        if not args.only or str(k) in args.only:
            house(k,args.rays)
