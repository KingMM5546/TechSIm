"""Work wall: chest, tagged storage, bench hardware and rotary-era supply cabinet."""
from kit import *

def wear(p,w,h,seed):
    # Short chips concentrate at grasp points and cabinet edges.
    rng=random.Random(seed)
    pts=[];tris=[];colors=[]
    for i in range(round(33*w)):
        s=rng.choice((-1,1))
        x=rng.uniform(-w*.481,w*.481)
        y=s*(h/2-.009-rng.random()**4*.062)
        r=rng.uniform(.0012,.0056)
        k=len(pts)
        pts.extend([(x-1.75*r,y,.0),(x-r,y-r*.45,.0),(x+r*1.3,y-r,.0),(x+1.92*r,y+r*.33,.0),(x-.39*r,y+r*.64,.0)])
        tris.extend([k,k+1,k+4,k+1,k+2,k+3,k+1,k+3,k+4])
        colors.extend([linear(rng.choice(['ba8548','865437','917252','d1ab74']))]*5)
    p.batch(p.file.mat('enamel'),pts,[0,0,1],tris,c=colors)

def cabinet(p,w,d,h,color,sections=1,aged=True,three=True):
    # h denotes the actual top surface, not the carcass.
    rng=random.Random(int(w*719))
    p.box(paint('171e18'),(0,h*.5,-.013),(w-.145,h-.12,d-.143),.009,step=.21)
    p.box(paint(color),(0,h-.092,-.011),(w-.066,.072,d-.048),.005)
    p.box(paint(color),(0,.113,-.018),(w-.066,.081,d-.06),.005)
    p.box(cable(),(0,.052,-.009),(w-.199,.035,d-.166),.006)
    for s in (-1,1):
        p.box(color,(s*(w*.5-.058),h*.5-.014,0),(.061,h-.071,d-.084),.006)
        for i in (-1,1):
            x=s*(w*.5-.056);z=i*(d*.5-.062)
            p.box(color,(x,h*.5,z),(.085,h-.055,.085),.004)
            p.box(brass('836349'),(x,.033,z),(.089,.063,.088),.004)
            p.box('241c16',(x,.006,z),(.081,.012,.081),.002)
            p.screw((x,h-.106,z+.043),.007,metal('97734a'))
    p.box(oak('c89c72'),(0,h-.079,0),(w-.052,.029,d-.043),.005)
    p.box(oak(),(0,h-.036,0),(w,.072,d),.009)
    p.skin(oak(),(0,h+.00035,0),w-.021,d-.021,step=.056)
    for i in range(sections):
        span=(w-.207)/sections
        x=(i-(sections-1)*.5)*span
        if sections>1 and i:
            p.box(color,(x-span*.5,(h-.041)/2,d/2-.046),(.027,h-.232,.048),.003)
        for j in range(3 if three else 2):
            slot=(h-.281)/(3 if three else 2)
            y=.152+slot*(j+.5)
            drawer=p.sub((x,y,d*.5-.056))
            front=span-.031 if sections>1 else span-.008
            drawer.box(paint(color),(0,0,0),(front,slot-.007,.067),.005,step=.189)
            drawer.frame(paint('39473a' if color==GREEN else '804129'),(0,0,.035),front-.034,slot-.038,.007,.009,.002)
            drawer.box(brass('9f794e'),(0,-slot*.5+.018,.035),(front-.015,.007,.004))
            if aged:wear(drawer.sub((0,0,.039)),front,slot-.036,rng.randrange(30001))
            # Recessed brass cup handles.
            pull=drawer.sub((0,.021,.037))
            pw=min(.294,front*.29)
            pull.box(brass('96643d'),(0,0,.004),(pw+.055,.074,.024),.005)
            pull.box(cable(),(0,-.005,.017),(pw,.044,.006),.003)
            pull.box(brass('daa760'),(0,.016,.035),(pw+.012,.039,.066),.007,rx(.112))
            for s in (-1,1):
                pull.screw((s*(pw/2+.011),0,.016),.006,brass('886141'))

def blueprint(f,style):
    im,d=ink((640,522),'efdfbc')
    graphite='#6e624e'
    g='#a79371'
    for y in range(13,520,22):d.line((8,y,630,y),fill='#e3d2b2')
    for x in range(17,640,22):d.line((x,8,x,514),fill='#e3d2b2')
    d.rectangle((19,19,620,499),outline=graphite,width=2)
    def ring(x,y,r,w=3):d.ellipse((x-r,y-r,x+r,y+r),outline=graphite,width=w)
    if style==0:
        line_text(d,(41,44,561,36),'ARC  R1    •    GENERAL ASSEMBLY','consolab','564c3f')
        # Battery-first R1 back. Four fastener positions, carrier and pack.
        body=[(121,154),(137,133),(188,114),(246,131),(393,131),(449,114),(501,130),(519,151),(569,364),(555,392),(522,402),(497,390),(412,297),(227,297),(142,390),(114,402),(85,392),(69,360),(121,154)]
        d.line(body,fill=graphite,width=4,joint='curve')
        for s in (-1,1):
            for x,y in ((169,157),(128,328)):
                ring(320+s*x,y,10)
                d.line((313+s*x,y,327+s*x,y),fill=graphite,width=2)
            ring(320+s*132,243,23,2)
            d.line((320+s*149,154,320+s*175,302),fill=g,width=2)
        d.rounded_rectangle((237,158,403,262),radius=9,outline=graphite,width=3)
        d.rectangle((245,167,395,253),outline=g,width=2)
        line_text(d,(253,182,131,51),'PACK','consolab','6c5d46')
        d.line((403,224,438,224,438,178),fill=graphite,width=3)
        d.rectangle((423,159,452,178),outline=graphite,width=2)
        d.line((68,422,565,422),fill=graphite,width=2)
        for x in (68,565):d.line((x,407,x,437),fill=graphite,width=2)
        line_text(d,(112,441,415,34),'REAR    /    4 FASTENERS','consolab','584f3d')
    else:
        line_text(d,(41,44,550,34),'SERVICE    /    CONTACTS','consolab','564c3f')
        d.rounded_rectangle((156,144,492,324),radius=29,outline=graphite,width=4)
        for x in (254,389):
            d.rectangle((x-38,194,x+38,264),outline=graphite,width=4)
            for i in range(6):
                d.line((x-29+i*12,201,x-29+i*12,257),fill=g,width=2)
            d.line((x,263,x,379),fill=graphite,width=3)
            ring(x,390,9)
        for y in range(156,287,34):d.line((105,y,155,y,105,y+23,155,y+23),fill=graphite,width=2)
        d.line((180,325,180,365,105,365),fill=g,width=2)
        d.line((388,142,388,111,550,111),fill=g,width=2)
        line_text(d,(115,437,432,36),'J1    /    BATTERY LEAD','consolab','584f3d')
    return f.label('Service plan '+str(style),im,.85)

def pegboard(p):
    # Individual perforations are recessed optically into the oak pegboard scan.
    im=texture('Wood049').resize((1024,1024))
    d=ImageDraw.Draw(im)
    for u in range(16,1024,32):
        for v in range(16,1024,32):
            d.ellipse((u-6,v-4,u+6,v+8),fill='#d49d63')
            d.ellipse((u-6,v-6,u+6,v+6),fill='#5f3c23')
            d.ellipse((u-4,v-5,u+4,v+5),fill='#352416')
    t=p.file.label('Tool board',im,.71)
    p.box(oak('bf8b60'),(0,0,0),(2.928,1.151,.078),.004)
    p.skin(t,(0,0,.041),2.899,1.121,FRONT,.063,uv=lambda v:fab.plane_uv(v,1.384,1.384)+.5)
    p.frame(oak('946a4c'),(0,0,.043),2.938,1.162,.021,.029)
    for x in (-1.423,1.423):
        for y in (-.538,.538):p.screw((x,y,.054),.009,brass('bb995f'))
    # Bent retaining clips, steel shanks, fluted insulated grips and cap rings.
    for i in range(17):
        x=-1.304+i*.136
        h=.39-(i//5)*.032
        c=[YELLOW,TEAL,GREEN,'c78624',DEEP,'96512c'][i%6]
        g=p.sub((x,.276,.112))
        g.cyl(metal(),(0,.056,0),.009,h-.034,10,.001)
        g.cyl(metal('c6c4bb'),(0,.031-h*.5,0),.007,.047,8,top=.01)
        g.lathe(paint(c),(0,0,0),[(0,.007),(.033,.007),(.037,.024),(.03,.048),(.033,.116),(.041,.158),(.039,.201),(.032,.219),(.022,.224),(0,.224)],12,smooth=True)
        g.cyl(cable(),(0,.003,0),.039,.027,12,.004)
        g.cyl(brass('b38f53'),(0,.048,0),.031,.008,12,.001)
        g.cyl(cable(),(0,.222,0),.023,.011,12,.003)
        for u in (-.019,0,.019):
            g.box(paint('473e2c'),(u,.149,.038-abs(u)*.35),(.005,.084,.005),.001)
        g.box(metal('806a4c'),(0,-.022,-.034),(.069,.014,.082),.002)
    for i in range(5):
        g=p.sub((1.019+i*.081,.337,.091))
        g.cyl(metal(),(0,.047,0),.012,.208,10,.002)
        g.cyl(cable(),(0,.161,0),.022,.067,10,.005)
        g.cyl(brass(),(0,.046,0),.016,.047,10)
        g.cyl(metal('c8ccca'),(0,-.103,0),.005,.139,8)
        g.box(brass('8e7143'),(0,.011,-.024),(.06,.017,.059),.003)
    for i in range(5):
        # Nose, pivot, two grips and a retaining pin.
        g=p.sub((.489+i*.195,-.155+.018*sin(i*3.),.105),rz(.084*cos(i)))
        g.cyl(metal(),(0,.047,0),.034,.038,14,.003,FRONT)
        g.cyl(brass(),(0,.047,.023),.017,.012,10,.001,FRONT)
        for s in (-1,1):
            g.rod(metal(),(.006*s,.041,0),(.021*s,.167-i*.011,0),.011,7)
            g.cable(metal('91948a'),[(0,.042,0),(.025*s,-.023,.001),(.038*s,-.054,.002),(.05*s,-.182,.002)],.013,8)
            g.cable([YELLOW,'bc6023',TEAL,YELLOW,RED][i],[(.031*s,-.031,.003),(.047*s,-.076,.004),(.052*s,-.144,.006),(.05*s,-.184,.009)],.021,8)
        g.cyl(brass(),(0,.073,-.019),.009,.075,9,R=FRONT)
    for i in range(2):
        g=p.sub((-.535+i*.619,-.221,.049+i*.003),rz(.021-i*.078))
        w=.572 if i==0 else .491;h=w*.82
        g.box(paper('dbc9a6'),(0,0,.002),(w,h,.003))
        g.plate(blueprint(p.file,i),(0,0,.005),w,h,FRONT)
        for s in (-1,1):
            for k in (-1,1):g.screw((s*(w/2-.026),k*(h/2-.026),.009),.009)
    for i in range(4):
        q=p.sub((-1.108,-.196,.084+.017*i),rz(sin(i)*.137))
        q.cable(cable(),[(.115*cos(a),.203*sin(a),0.) for a in np.linspace(0,2*pi+.08,27)],.009,7)
    p.cyl(metal(),(-1.104,.018,.107),.013,.132,12,R=FRONT)
    p.box(brass(),(-1.108,-.204,.159),(.054,.032,.017),.003)

def books(p,at,n,seed=43,max_h=.346):
    q=p.sub(at)
    rng=random.Random(seed)
    for i in range(n):
        x=i*.069
        h=max_h*rng.uniform(.81,1.)
        d=h*.83
        c=[INK,COFFEE,TEAL,IVORY,RED,'715038','5b6652'][rng.randrange(7)]
        g=q.sub((x,0,rng.uniform(-.018,.018)),rz(-.125) if i==n-1 else None)
        g.box(paper('d7c5a4'),(0,h/2,-.014),(.049,h-.011,d-.016))
        g.box(paper(c),(0,h/2,d/2-.011),(.062,h,.018),.003)
        for s in (-1,1):
            g.box(paper(c),(s*.028,h/2,-.012),(.004,h,d-.016))
        for y in (.041,.054,h-.036):
            g.box(paper('d6ae70'),(0,y,d/2+.001),(.046,.004,.002))
        g.box(paper('e3d6b9'),(0,h*.69,d/2+.001),(.039,.042,.002))
        for j in range(3):g.box(paper(COFFEE),(0,h*.69-.009+.007*j,d/2+.003),(.022,.002,.001))

def archive(p,w,d,h,c,flap=True):
    p.box(c,(0,h*.5,0),(w,h,d),.008,step=.14)
    if flap:
        p.box('1e241d',(0,h-.052,0),(w+.004,.008,d+.004))
        p.box(c,(0,h-.024,0),(w+.013,.053,d+.013),.004)
    fw=min(.221,w*.38)
    fh=min(.079,h*.42)
    base=p.sub((0,h*.54,d*.5+.004))
    base.box(brass('b49459'),(0,0,0),(fw,fh,.013),.003)
    base.box('3e3023',(0,0,.008),(fw-.018,fh-.017,.003))
    base.box(paper('ead9b9'),(0,0,.011),(fw-.027,fh-.022,.003))
    for s in (-1,1):base.screw((s*(fw*.5-.006),0,.008),.004)
    for yy in (-.009,.001,.011):
        base.box(paper('9e8460'),(yy,yy,.014),(fw*.444,.002,.002))

def spools(p):
    p.box('141919',(0,.171,-.086),(.578,.325,.082),.008)
    p.frame(metal('ad8c66'),(0,.171,.137),.588,.341,.022,.035)
    for j in range(2):
        for i in range(4):
            g=p.sub(((i-1.5)*.127,.098+.151*j,.047),rz(pi*.5))
            g.cyl([RED,TEAL,YELLOW,INK,STEEL,BLACK,'b66232',BRASS][i+j*4],(0,0,0),.058,.084,16)
            for s in (-1,1):
                g.cyl(metal('bca486'),(0,s*.047,0),.067,.009,16)
                g.cyl(metal(),(0,s*.058,0),.009,.022,8)

def shelf(f):
    p=f.group('Tagged storage',(-2.45,0,-4.075))
    sign(p,(0,2.638,-.326),2.064,.321,'DEVICE SHELF',DEEP,PAPER,'GILB____')
    # Open steel uprights, bolted across solid oiled planks.
    for side in (-1,1):
        for back in (-1,1):
            x=side*1.202;z=back*.269
            p.cyl(metal('443e36'),(x,1.179,z),.031,2.348,12,.004)
            p.cyl(brass('ac8254'),(x,.042,z),.044,.084,12,.004)
            p.cyl(metal('352d27'),(x,.009,z),.058,.018,12,.004)
            for j in range(5):
                p.cyl(metal('998160'),(x,.146+j*.529,z),.039,.089,12,.003)
        for j in range(4):
            p.rod(metal('574b37'),(side*1.202,.196+j*.529,-.266),(side*1.202,.673+j*.529,.266),.012,7)
    for i in range(5):
        y=.163+i*.529
        p.box(oak(),(0,y,0),(2.586,.071,.718),.006)
        p.skin(oak(),(0,y+.036,0),2.57,.7,step=.076)
        for x in (-1.202,0,1.202):p.screw((x,y,.361),.009,brass('84623b'))
    archive(p.sub((-.287,.201,-.019)),.732,.573,.344,paint('334537'))
    archive(p.sub((.512,.201,-.014)),.729,.571,.336,paper('b38a59'))
    books(p,(-1.082,.2,.076),5,71,.372)
    books(p,(.493,.73,.068),8,51,.391)
    archive(p.sub((.734,1.789,-.022)),.691,.542,.338,paint('2e4035'))
    spools(p.sub((.041,1.79,.054)))
    # Twelve labelled vintage parts drawers.
    h=p.sub((-.697,1.791,.061))
    h.box(metal('463d33'),(0,.169,0),(.756,.34,.441),.006)
    for i in range(4):
        for j in range(3):
            b=h.sub(((i-1.5)*.181,.065+j*.104,.223))
            b.box(paint('536052'),(0,0,0),(.169,.095,.018),.003)
            b.box(brass('ba9d6f'),(0,.009,.013),(.128,.052,.012),.003)
            b.box(paper('f1e5c9'),(0,.009,.021),(.103,.035,.004))
            b.box(cable(),(0,-.024,.021),(.079,.008,.013))
            for k in range(2):
                b.box(paper('a38c6d'),(.004*k,.002+.012*k,.024),(.061-.009*k,.002,.002))
    # Five order homes. The customer devices and labels are live scene nodes.
    for i in range(5):
        x=(i%3-1)*.758
        y=1.258 if i<3 else .729
        q=p.sub((x,y,.017))
        q.box('1d2b25',(0,.042,0),(.689,.084,.578),.009)
        q.box(cable(),(0,.09,-.003),(.642,.015,.527),.005)
        q.box(TEAL,(0,.169,-.259),(.67,.236,.029),.005)
        for s in (-1,1):
            q.box('395548',(s*.331,.108,0),(.027,.103,.544),.004)
            q.box(brass('91714a'),(s*.327,.159,0),(.028,.009,.533),.002)
        q.box('35483e',(0,.071,.288),(.696,.135,.027),.005)
        q.box(brass('af8552'),(0,.072,.306),(.603,.117,.018),.003)
        q.box('4f422c',(0,.072,.317),(.576,.101,.005))
        q.box(paper('f3e6c8'),(0,.072,.321),(.566,.092,.005))
        q.screw((-.32,.079,.305),.007)
        q.cyl(brass(),(.32,.079,.305),.021,.016,16,.002,FRONT)
        q.cyl(cable(),(.32,.079,.314),.016,.009,14,.001,FRONT)
        if i<2:
            # The first two order slots are fitted for the thin controller shells.
            q.box(cable(),(0,.121,-.025),(.161,.052,.069),.006)
            q.box(cable(),(0,.131,-.039),(.161,.036,.071),.005,rx(.695))
    from rest import pothos
    # A small trailing plant hangs off the far left rail, clear of the sign.
    pothos(p.sub((-1.116,2.317,.095),ry(-.31)))

def phone(f):
    p=f.group('Supply', (3.07,0,-3.982))
    cabinet(p,1.24,.854,.83,'913e25')
    sign(p,(0,1.875,-.382),1.026,.326,'SUPPLY','803620',PAPER,'GILB____')
    # Extended handset coil follows the existing Runway model round the front lip.
    chain=[(-.189,.856,.029),(-.211,.837,.046),(-.286,.837,.104),(-.314,.838,.192),(-.33,.837,.293),(-.35,.834,.419)]
    for i in range(167):
        u=i/166
        a=u*2*pi*19
        x=-.352+.071*u+.017*cos(a)
        y=.826-.194*sin(pi*u)
        z=.465+.016*sin(a)
        chain.append((x,y,z))
    chain.extend([(-.284,.838,.425),(-.227,.838,.341),(-.141,.837,.197),(-.071,.837,.122)])
    p.cable(paint('e09a23'),chain,.005,6)
    # A stock-order ledger, carbon copies and one clipped pencil.
    r=p.sub((.349,.833,.083),ry(.178))
    r.box(paper('4d3b2d'),(0,.008,0),(.263,.016,.309),.002)
    r.box(paper('eddcb9'),(0,.02,0),(.251,.021,.295))
    r.box(paint('3d5540'),(0,.034,0),(.266,.006,.311),.002)
    r.box(brass(),(-.103,.038,0),(.006,.003,.309))
    r.box(brass('d9aa63'),(.013,.039,-.055),(.151,.003,.053))
    r.cyl('e7b34e',(.041,.047,.044),.006,.211,7,R=rz(1.441)@ry(.1))
    r.cyl(metal(),(-.061,.056,.044),.007,.029,7,R=rz(1.441))

def workwall(f):
    shelf(f)
    phone(f)
    clock_case(f.group("Supply clock",(3.07,2.552,-4.499)))
    p=f.group('Repair bench',(.64,0,-3.9))
    cabinet(p,3.15,1.015,.92,GREEN)
    sign(p,(0,2.656,-.515),1.895,.309,'WORKBENCH',DEEP,PAPER,'GILB____')
    pegboard(p.sub((0,1.851,-.511)))
    # A brass-edged outlet raceway and individual sockets for bench equipment.
    p.box(paint('34382d'),(0,1.14,-.482),(2.911,.105,.056),.003)
    p.box(brass('8d794d'),(0,1.19,-.451),(2.911,.009,.008))
    for i in range(10):
        x=(i-4.5)*.261
        p.box(plastic('c8b99d'),(x,1.139,-.447),(.094,.074,.021),.004)
        for s in (-1,1):
            p.box(cable(),(x+s*.012,1.144,-.435),(.004,.016,.003))
        p.cyl(cable(),(x,1.123,-.435),.004,.004,8,R=FRONT)
    # Match both power leads to the end vertices of the shared instrument
    # meshes. Their local coordinates are centimetres in the close-up scene.
    for x,at,yaw,end,prev in [
            (-1.1745,(-36.8,-.28,-7.15),.637,(-4.5,.56,-21.6),(-3,.45,-15.6)),
            (.9135,(35.8,-.28,-2.35),0.,ry(-.122)@[5.53,.39,-19.8],ry(-.122)@[6.47,.18,-11.76])]:
        p.box(cable(),(x,1.14,-.411),(.048,.052,.046),.006)
        p.cyl(cable('353537'),(x,1.14,-.38),.011,.024,10,.001,FRONT)
        tail=np.array([0,.9274,.122])+.026*(np.asarray(at)+ry(yaw)@end)
        tangent=unit(ry(yaw)@(np.asarray(end)-prev))
        a=np.array([x,1.14,-.389])
        b=a+np.array([0,-.019,.128])
        c=tail+np.array([0,.073,.039])
        d=tail+tangent*.032
        path=[(1-t)**3*a+3*(1-t)**2*t*b+3*t*t*(1-t)*c+t**3*d for t in np.linspace(0,1,24)]
        p.cable(cable(),path+[tail],.00473,8)
        p.rod(cable('302f2b'),tail-.012*tangent,tail+.014*tangent,.0071,10,.001)
        p.rod(brass('a58453'),tail-.002*tangent,tail+.002*tangent,.0074,10)


def clock_case(p):
    # A brass-rimmed station clock. Hand pivots are updated by garage.set_clock.
    im,d=ink((768,768),'f3ead1')
    d.ellipse((14,14,754,754),outline='#83603c',width=5)
    for i in range(60):
        a=2*pi*i/60
        outer=354
        inner=323 if i%5==0 else 342
        d.line((384+outer*sin(a),384-outer*cos(a),384+inner*sin(a),384-inner*cos(a)),
               fill='#342d24',width=7 if i%5==0 else 3)
    for i in range(1,13):
        a=2*pi*i/12
        x,y=384+277*sin(a),384-277*cos(a)
        line_text(d,(x-53,y-39,106,78),str(i),'GILB____','303026')
    line_text(d,(262,237,244,46),'TechSim','ROCKB','294236')
    line_text(d,(242,491,284,26),'WORKSHOP','GILB____','9f6235',spacing=8)
    m=p.file.label('Clock dial',im,.613)
    p.cyl(paint('294234'),(0,0,.04),.286,.079,40,.009,FRONT)
    p.cyl(brass(),(0,0,.077),.287,.022,48,.003,FRONT,inner=.241)
    p.cyl(cable(),(0,0,.082),.25,.014,48,.003,FRONT)
    p.rounded(m,(0,0,.087),(.476,.005,.476),.237,FRONT,steps=11)
    p.cyl(brass('c78938'),(0,0,.117),.018,.019,18,.002,FRONT)
    p.cyl(paint('744b2e'),(0,0,.127),.008,.008,12,.002,FRONT)
