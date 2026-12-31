"""Opening ritual, sectional door, delivery parcel and counter fittings."""
from street_kit import *


def ring(p, center, radius, thin, mat, n=32, B=None):
    q=p.sub(center,B)
    q.cyl(mat,(0.,0.,0.),radius,thin,n,thin*.12,inner=radius-thin*1.23)


def arm_tray(p):
    # Sleeve that straddles the upholstered arm. The cup sits in a cork recess.
    p.box(oak('e2daca'),(0.,.011,0.),(.309,.022,.349),.008)
    for sign in [-1.,1.]:
        p.box(oak('dfcab4'),(0.,-.041,sign*.166),(.303,.105,.015),.005)
        p.box(brass('be8f54'),(0.,.018,sign*.154),(.303,.009,.007),.002)
    for sign in [-1.,1.]:
        p.box(oak(),(sign*.145,.028,0.),(.013,.024,.337),.004)
    for x in (-.116,.116):
        for z in (-.13,.13):
            p.screw((x,.022,z),.006,brass('ad8048'),rx(-pi*.5))
    p.cyl(('leather','734d33'),(0,.024,0),.099,.005,36,.002)
    ring(p,(0,.026,0),.084,.0017,brass(),40)


def morning_cup(p):
    ivory=plastic('f9ddab')
    enamel=paint('2d635c')
    p.lathe(enamel,(0,0,0),[(0,.001),(.037,.001),(.042,.004),(.049,.014),
            (.053,.058),(.054,.102),(.054,.108),(.053,.112),(.051,.114),
            (.049,.112)],52,smooth=True)
    p.lathe(ivory,(0,0,0),[(.049,.112),(.048,.109),(.047,.068),(.043,.019),(.038,.012),(0,.012)],52,smooth=True)
    p.cable(enamel,[(.047+.052*sin(a),.061+.038*cos(a),0) for a in np.linspace(0,pi,25)],.0075,14)
    p.cyl(brass('d6a462'),(0,.106,0),.0542,.003,52,.00031,inner=.0529)
    p.cyl(ivory,(0,.013,0),.0493,.004,52,.00037,inner=.0482)
    # Inlaid house emblem. Repeated on Kit's van and the door switch.
    z=.0531
    for sign in (-1,1):
        p.rod(ivory,(sign*.017,.071,z-.002),(0.,.084,z),.0012,8)
        p.rod(ivory,(sign*.013,.047,z-.001),(sign*.013,.072,z-.001),.0012,8)
    p.rod(ivory,(-.013,.047,z-.001),(.013,.047,z-.001),.0012,8)
    for side in (-1,1):
        for row in (0,1):
            p.box(brass(),(side*.003,.059+row*.006,z+.00056),(.004,.004,.001))
    p.rod(ivory,(.011,.076,z-.001),(.011,.083,z-.001),.0014,8)


def brew(p):
    p.cyl(glass('472014'),(0.,0.,0.),.0471,.002,52,.00025)
    p.cyl(('matte','b97a46'),(0.,.001,0.),.0472,.002,52,.0002,inner=.0417)
    # Small bubbles and a crema swirl, intentionally asymmetric.
    rng=random.Random(4402)
    for i in range(58):
        a=rng.random()*2*pi
        r=rng.uniform(.038,.044)
        p.bead(plastic(rng.choice(['ac673a','ebc388','8d4722','eee0ac'])),
            (r*cos(a),.00191,r*sin(a)),rng.uniform(.0002,.0013),6,scale=(1,.56,1))
    spiral=np.linspace(-1.4,3.91,48)
    for k in (0,1):
        path=[((.03+.007*k-.004*a)*cos(a),.00115,(.03+.007*k-.004*a)*sin(a)) for a in spiral]
        p.cable(paper('905131'),path,.00062,5)


def soft_curve(p, points, radii, color, detail=10, ratio=1.):
    # Radius-varying Catmull-Rom swept tube. A continuous frame preserves
    # creases around the wrist and fingers without beads at the knuckles.
    knots=np.column_stack((np.asarray(points,float),np.array(radii,float)))
    knots=np.concatenate([knots[:1],knots,knots[-1:]])
    trace=[]
    for i in range(len(knots)-3):
        a,b,c,d=knots[i:i+4]
        for t in np.linspace(0,1,5,endpoint=False):
            trace.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
    trace.append(knots[-2])
    path=np.array(trace)
    tangents=unit(np.gradient(path[:,:3],axis=0))
    side=np.array([1.,0.,0.]) if abs(tangents[0,0])<.87 else np.array([0.,1.,0.])
    vertices=[];normals=[];tris=[];shade=[]
    for i,tangent in enumerate(tangents):
        axis=unit(np.cross(tangent,side))
        side=unit(np.cross(axis,tangent))
        r=max(.00005,path[i,3])
        for j in range(detail):
            a=pi*2*j/detail
            normal=side*cos(a)+axis*sin(a)
            v=path[i,:3]+r*(side*cos(a)+axis*ratio*sin(a))
            vertices.append(v)
            normals.append(normal)
            shade.append(.85+.13*normal[1])
            if i==0:continue
            k=i*detail+j
            l=i*detail+(j+1)%detail
            tris.extend([k,l,l-detail,l-detail,k-detail,k])
    p.batch(color,vertices,normals,tris,c=shade)


def hand(p):
    # Work shirt and cuff. Relaxed right hand around the ceramic handle.
    skin=('skin','c58354')
    q=p.sub((0.,0.,0.))
    # The knitted forearm is a separate mesh aimed at the moving elbow in-engine.
    soft_curve(q,[(.145,.046,.044),(.156,.046,.069),(.168,.041,.086),(.176,.037,.103)],
                 [.032,.034,.033,.032],skin,18,1.16)
    q.bead(skin,(.139,.048,.04),.039,24,scale=(.77,1.22,1.38),R=ry(.513))
    q.bead(skin,(.122,.061,.011),.037,24,scale=(.76,1.21,1.28),R=ry(.447))
    q.bead(skin,(.131,.033,.014),.029,22,scale=(.91,.991,1.57),R=ry(.49))
    # Thumb crosses over the handle and lies on the upper bend.
    soft_curve(q,[(.147,.067,.043),(.134,.082,.038),(.111,.094,.031),(.093,.105,.019),
                  (.077,.107,.011),(.065,.105,.006),(.06,.103,.002)],
                  [.017,.022,.017,.014,.013,.008,.0001],skin,18)
    q.bead(('skin','e4b594'),(.075,.115,.019),.008,14,scale=(1.19,.29,.796),R=rx(.596))
    # Three fingers nest inside the ring, the little finger supports the base.
    for i in range(4):
        y=.083-i*.0197
        z=-.012+i*.006
        length=[.002,-.002,.002,.015][i]
        width=[.0103,.011,.0101,.0083][i]
        pts=[(.124,y+.003,.004),(.113,y,-.019+z),(.094,y,-.025+z),(.082+length,y,-.012+z),
             (.077+length,y,.005),(.082+length,y,.018),(.095+length,y,.018),(.1+length,y,.018)]
        radii=np.array([1.61,1.23,1.061,.984,1.,.894,.741,.1])*width
        soft_curve(q,pts,radii,skin,13)
        q.bead(('skin','d79d73'),(.092+length,y+.001,.024),.0057,12,scale=(1.23,.91,.26))


def sleeve(p):
    sleeve=cloth('3e625b')
    p.lathe(sleeve,(0.,0.,0.),[(.034,-.025),(.041,-.019),(.045,.004),
          (.044,.048),(.052,.062),(.057,.093),(.053,.129),(.063,.168),(.07,.242),
          (.067,.318),(.081,.358),(.072,.43),(.089,.525),(.09,.65)],28,smooth=True)
    for off,r,w,color in [(.006,.049,.065,'3d5f53'),(-.014,.05,.004,'bd9a65'),(-.005,.05,.004,'bd9a65'),(.034,.05,.005,'294237')]:
        p.cyl(cloth(color),(0.,off,0.),r,w,28,.001)
    for i in range(32):
        a=i*pi/16
        p.rod(cloth('36554d'),(.049*cos(a),-.016,.049*sin(a)),(.049*cos(a),.04,.049*sin(a)),.0017,6)


def door_panel(p, glazed=False):
    metalwork=metal('937e5b')
    panel=paint('c3b291')
    edge=paint('948568')
    # Slat face +Z, rear side outdoors. Bronze seals bridge hinged joints.
    if glazed:
        for sign in (-1,1):
            p.box(panel,(0,sign*.231,0),(6.183,.065,.071),.005)
        for j in range(5):
            p.box(panel,((j-2)*1.522,0,0),(.094,.406,.072),.006)
    else:
        p.box(panel,(0,0,0),(6.183,.529,.071),.004)
    for j in range(4):
        x=(j-1.5)*1.522
        if glazed:
            p.frame(metal('574c3e'),(x,0,.018),1.465,.411,.032,.058)
            p.frame(brass('967e50'),(x,0,.051),1.429,.377,.011,.018)
            p.box(('glazing','c1d6cb'),(x,0,.014),(1.422,.369,.004))
            for i in (-1,1):
                p.box(metalwork,(x+i*.346,0,.027),(.017,.371,.024),.002)
        else:
            p.box(edge,(x,0,.034),(1.432,.412,.019),.006)
            p.box(plaster('e0cfac'),(x,0,.045),(1.397,.373,.011),.005)
            p.box(paint('d2bf9c'),(x,0,.051),(1.365,.344,.006),.003)
    p.box(metal('715d45'),(0,.256,.023),(6.189,.025,.053),.004)
    for j in range(5):
        x=(j-2)*1.522
        p.box(metal('948567'),(x,0,.042),(.059,.506,.019),.003)
        for s in (-1,1):
            p.box(metal('736850'),(x,.207*s,.056),(.084,.103,.011),.003)
            for b in (-1,1):
                p.screw((x+b*.022,.184*s,.063),.007,brass('c5a776'))
        p.rod(metal('b5a17e'),(x-.052,.248,.062),(x+.052,.248,.062),.012,10,.002)


def service_window(p, top):
    # Top and bottom glazing sections omit the center transom. A small sliding
    # pair at the service end makes a real opening for parcels while closed.
    side=1 if top else -1
    s=side*.229
    p.box(paint('c3b291'),(0.,s,0.),(6.183,.066,.071),.004)
    p.box(metal('9f855e'),(0.,s-.038*side,.047),(6.173,.025,.022),.003)
    p.box(metal('584435'),(0.,s+.027*side,.064),(6.181,.021,.036),.002)
    for j in range(4):
        x=(j-1.5)*2.029
        p.box(paint('c3b291'),(x,0.,0.),(.086,.532,.091),.005)
        p.box(metal('8f7952'),(x,0.,.053),(.058,.526,.029),.002)
        for k in (-1.,1.):
            p.box(metal('5c4f3a'),(x,k*.206,.078),(.083,.102,.026),.004)
            for b in (-1,1):
                p.screw((x+b*.022,.21*k,.09),.008,brass('c7b68d'))
            p.box(brass('8b7048'),(x+k*.048,0.,.038),(.012,.531,.021),.003)
    p.box(('glazing','e1e6d7'),(-1.009,-.034*side,0.),(3.983,.472,.011))
    for x in (-2.47,-1.593,-.529,.529):
        p.box(metal('65503b'),(x,-.032*side,.022),(.019,.47,.024),.002)


def slide_window(p):
    p.box(('glazing','e5e7dc'),(0.,0.,0.),(1.952,.472,.011))
    for s in (-1,1):
        p.box(metal('776043'),(s*.956,0.,.013),(.021,.464,.016),.002)


def arrow(p):
    for s in (-1,1):
        for y in (-.014,.014):
            p.rod(plastic('fff0bd'),(0.,y+.011,0.),(s*.035,y-.009,0.),.005,10)


def shutter_rail(p):
    for s in (-1,1):
        x=3.141*s
        path=[(x,.027,.24),(x,2.556,.24)]
        for a in np.linspace(.06,pi/2,15):
            path.append((x,2.556+sin(a)*.621,.861-.621*cos(a)))
        path.append((x,3.177,4.11))
        p.cable(metal('72695e'),path,.042,12)
        p.cable(metal('b39d80'),[(a-.025*s,b,c+.024) for a,b,c in path],.017,9)
        p.box(metal('584b3e'),(x,1.39,.295),(.072,2.781,.068),.004)
        for z in (.763,1.41,2.82,3.98):
            p.box(metal('564b3d'),(x,3.337,z),(.068,.356,.05),.004)
            p.box(metal('766653'),(x,3.166,z),(.11,.082,.085),.004)
            p.screw((x,3.179,z+.042),.019,metal())
    p.box(metal('55473c'),(0,2.936,.221),(6.313,.41,.083),.008)
    p.box(metal('66523b'),(0,2.764,.28),(6.26,.061,.062),.005)
    p.box(metal('363730'),(0,3.023,2.687),(6.319,.063,.069),.005)
    for x in (-3.102,3.102):p.box(metal('443d34'),(x,3.069,2.687),(.081,.138,.107),.004)
    for x in (-1.389,1.389):
        p.cyl(cable(),(x,2.914,2.687),.017,.194,12)
        p.cyl(brass('95673c'),(x,2.942,2.687),.037,.101,12,.006)
        shade(p,(x,2.763,2.687),.153,.105,'2e312b')


def door_post(p):
    jade=paint('214b40')
    p.cyl(metal('776340'),(0,.029,0),.177,.058,24,.006)
    p.cyl(jade,(0,.741,0),.061,1.432,24,.008)
    for h in (.099,.121,.847,1.2):
        p.cyl(brass(),(0,h,0),.067,.018,22,.002)
    p.box(oak(),(0,1.341,0),(.38,.587,.178),.021)
    p.box(jade,(0,1.341,.085),(.346,.546,.044),.012)
    p.frame(brass('bf9454'),(0,1.341,.108),.311,.514,.009,.01)
    for s in (-1,1):
        for h in (1.122,1.56):
            p.screw((s*.128,h,.112),.009,brass())
    p.cyl(brass(),(0,1.306,.126),.104,.038,34,.005,FRONT)
    p.cyl(cable(),(0,1.306,.149),.092,.029,32,.003,FRONT)
    p.cyl(paint('ca743c'),(0,1.306,.176),.079,.043,32,.007,FRONT)
    for h in (1.641,1.671):
        p.cyl(brass(),(0,h,0),.076,.035,28,.003)
    p.cyl(metal('69573b'),(0,1.834,0),.072,.034,20,.005)
    for a in range(6):
        x=.067*cos(a*pi/3)
        z=.067*sin(a*pi/3)
        p.rod(brass('a78a58'),(x,1.679,z),(x,1.825,z),.004,6)
    p.bead(metal('6f6041'),(0,1.851,0),.063,20,scale=(1,.473,1))


def parcel(p):
    kraft=paper('b78652')
    p.box(kraft,(0.,.113,0.),(.397,.224,.292),.005)
    p.box(paper('d3a269'),(0.,.21,0.),(.401,.032,.296),.002)
    for x in (-.122,.122):
        p.box(paint('245349'),(x,.114,0.),(.027,.229,.301),.002)
        p.box(brass('cfa463'),(x,.191,.152),(.017,.018,.003),.001)
    p.box(paper('fff1cd'),(-.013,.113,.151),(.158,.074,.002))
    for j in range(4):
        p.box(paper('694927'),(-.036,.129-j*.01,.153),(.088-.012*j,.003,.001))
    for j in range(14):
        p.box(paper('3f3929'),(.017+j*.00298,.117,.153),(.0011+.001*(j%2),.044,.001))
    p.box(paper('eedfbe'),(.026,.228,.04),(.15,.003,.117))
    for i in range(5):
        p.box(paper('5f4731'),(.011,.23,.012+.014*i),(.09-i*.008,.001,.004))


def build(rays):
    f=Parts('Porch')
    for name,func in [('Rails',shutter_rail),('Panel',door_panel),('Window',lambda p:door_panel(p,True)),
                       ('Upper',lambda p:service_window(p,True)),('Lower',lambda p:service_window(p,False)),
                       ('Pane',slide_window),('Arrow',arrow),
                       ('Switch',door_post),('Arm_tray',arm_tray),('Mug',morning_cup),('Brew',brew),
                       ('Hand',hand),('Sleeve',sleeve),('Parcel',parcel)]:
        func(f.movable(name))
    f.write(rays)


if __name__=='__main__':
    build(command().rays)
