"""Small replaceable tools. The working point of each part is (0,0,0).
The grip extends along +Z. The active faces look up the +Y axis.
"""
from tablelib import *


def knurl(g,material,r,y0,y1,num=46,notch=.023):
    """Straight-cut radial brass knurl. Each tooth has a burnished crest."""
    n=num*3
    a=np.arange(n)*2*pi/n
    c=np.column_stack([np.sin(a),np.zeros(n),np.cos(a)])
    radii=np.where(np.arange(n)%3==1,r-notch,r)
    v=c*radii[:,None]
    up=np.array([0.,1.,0.])
    normals=unit(np.cross(up,np.roll(v,-1,axis=0)-v))
    verts=np.empty((n,4,3))
    verts[:,0]=v+y0*up
    verts[:,1]=np.roll(v,-1,axis=0)+y0*up
    verts[:,2]=np.roll(v,-1,axis=0)+y1*up
    verts[:,3]=v+y1*up
    tri=4*np.arange(n)[:,None]+np.array([0,1,2,0,2,3])
    g.batch(material,verts.reshape(-1,3),np.repeat(normals,4,axis=0),tri)


def cross_tip(g,mat,y,r,length):
    """Tapered PH cruciform tip with real flutes."""
    v=[];t=[];n=[]
    for i in range(4):
        arm=g.sub((0,y,0),ry(i*pi/2))
        p=np.array([[-.25,.0,.08],[.25,0,.08],[.25,0,.54],[-.25,0,.54],
                    [-.32,.71,.04],[.32,.71,.04],[.32,.71,.96],[-.32,.71,.96]])
        p*=np.array([r,length,r])
        for loop in [[0,1,2,3],[0,3,7,4],[1,5,6,2],[3,2,6,7],[4,7,6,5]]:
            pt=p[loop]
            out=unit(np.cross(pt[1]-pt[0],pt[2]-pt[0]))
            if np.dot(out,pt.mean(0)-p.mean(0))<0:out=-out
            arm.batch(mat,pt,out,[0,1,2,2,3,0])
    g.lathe(mat,(0,y,0),[(r*.21,0),(r*.39,length*.54),
            (r*.92,length*.76),(r,length),(r,length*1.17)],18)


def driver(p,powered=False):
    m=p.file
    g=p.sub((0,0,0),FRONT)
    cross_tip(g,m('steel_dark'),0,.138,.438)
    # The bits use the same ground tip in both drivers.
    stem=3.026 if powered else 3.62
    g.lathe(m('nickel'),(0,0,0),[(.129,.38),(.15,.5),(.152,stem-.612),
             (.172,stem-.56),(.174,stem-.52),(.143,stem-.47),
             (.143,stem-.39),(.182,stem-.32),(.182,stem)],30)
    g.cyl(m('steel_dark'),(0,stem-.42,0),.171,.068,24,.012)
    g.cyl(m('cut'),(0,stem-.023,0),.354,.233,6,.021)
    if not powered:
        # Domed rotating cap, dark green knurled barrel and brass ferrule.
        g.lathe(m('brass'),(0,stem,0),[(0,-.096),(.322,-.082),(.424,-.057),(.479,.0),
                 (.528,.165),(.529,.77),(.567,.802),(.579,.962),(.557,1.062),
                 (.441,1.12),(.429,1.51)],32,smooth=True)
        knurl(g,m('brass_edge'),.539,stem+.162,stem+.728,38,.033)
        g.cyl(m('brass_dark'),(0,stem+.821,0),.586,.055,32,.017)
        g.lathe(m('juniper'),(0,0,0),[(.531,4.66),(.583,4.71),(.664,4.88),(.68,5.18),
              (.673,8.95),(.663,9.11),(.59,9.35),(.524,9.41)],32,smooth=True)
        g.cyl(m('ph00'),(0,7.04,0),.704,3.86,44,.047)
        for k in (4.911,5.023,9.031,9.144):
            ring(g,m('ebony'),(0,k,0),.67,.032,count=32,k=5)
        g.cyl(m('coil'),(0,9.396,0),.557,.277,28,.042)
        g.cyl(m('brass'),(0,9.63,0),.611,.267,32,.061)
        g.cyl(m('cut'),(0,9.799,0),.5,.21,24,.038)
        g.lathe(m('brass'),(0,0,0),[(.38,9.829),(.595,9.853),(.681,9.913),
             (.719,10.019),(.719,10.398),(.686,10.461),(.47,10.506),(0,10.506)],34,smooth=True)
        knurl(g,m('brass_edge'),.728,10.031,10.362,44)
        g.cyl(m('brass_dark'),(0,10.491,0),.31,.051,28,.019)
        g.cyl(m('brass_edge'),(0,10.52,0),.236,.023,24,.011)
    else:
        g.lathe(m('black_metal'),(0,0,0),[(.32,2.842),(.418,2.907),(.503,3.21),
              (.522,3.432),(.772,3.98),(.773,4.071),(.638,4.12)],32,smooth=True)
        knurl(g,m('steel_dark'),.513,3.234,3.434,32)
        g.cyl(m('nickel'),(0,3.65,0),.681,.123,32,.029)
        g.cyl(m('saffron'),(0,7.007,0),.883,6.187,38,.154)
        for k in (4.092,4.201,9.867):
            ring(g,m('cut'),(0,k,0),.883,.04,count=32,k=5)
        for j in range(2):
            for k in range(12):
                r=g.sub((0,0,0),ry(pi*j+(.041*k-.226)))
                r.cyl(m('grip'),(.847,6.202,0),.048,3.384,6,.025)
        cabochon(p,m('ebony'),(0,.879,5.92),(.841,.226,2.437),.409,.081)
        for y in (-1,1):
            cabochon(p,m('grip'),(0,1.006,5.921+y*.504),(.589,.172,.872),.234,.069)
            for sign in (-1,1):
                p.rod(m('chalk'),(-sign*.167,1.096,5.92+y*.432),
                      (0,1.096,5.92+y*.614),.028,6)
        cabochon(p,m('black_metal'),(0,.88,8.402),(.632,.161,1.059),.223,.06)
        indicator=m.material("Charge","90efd2",.02,.36,emission="7af7c7")
        for j in range(3):
            p.box(indicator,(0,.973,8.12+j*.277),(.345,.047,.134),.022)
        g.cyl(m('black_metal'),(0,10.218,0),.883,.553,38,.104)
        g.cyl(m('ebony'),(0,10.503,0),.723,.095,36,.044)
        cabochon(g,m('cut'),(0,10.561,0),(.712,.053,.269),.127,.021)
        cabochon(g,m('nickel'),(0,10.59,0),(.562,.031,.142),.063,.013)


def pick(p):
    """Curved nylon separator. The back stiffens where the thumb presses."""
    m=p.file
    body=m('nylon')
    edge=m.material("Moulded nylon bevel","55bd96",.012,.39)
    # Weighted oval sections sweep the asymmetric leaf blade.
    sections=[(0,-.025,.041,.027),(.09,-.038,.124,.033),(.33,-.074,.224,.043),
              (.85,-.171,.375,.056),(1.61,-.255,.579,.087),(2.59,-.284,.851,.124),
              (3.49,-.222,1.143,.16),(4.33,-.09,1.289,.185),(5.068,.051,1.311,.19),
              (5.694,.17,1.203,.191),(6.09,.239,.982,.164),
              (6.28,.26,.831,.146),(6.429,.279,.565,.107),(6.52,.26,.23,.081),
              (6.54,.24,.057,.039)]
    profile=np.array([[-.994,-.11],[-.94,-.51],[-.65,-.88],[0,-1],[.65,-.88],
                      [.94,-.52],[.998,-.09],[.995,.13],[.93,.43],[.53,.877],
                      [0,1.],[ -.53,.877],[-.93,.43],[-.997,.127]])
    rings=np.array([np.column_stack([x+profile[:,0]*r,profile[:,1]*h,
                                     np.full(len(profile),z)]) for z,x,r,h in sections])
    norms=unit(np.cross(np.roll(rings,-1,axis=1)-np.roll(rings,1,axis=1),
                        np.gradient(rings,axis=0)))
    for j in range(len(profile)):
        k=(j+1)%len(profile)
        a=np.arange((len(sections)-1))*2
        idx=np.column_stack([a,a+1,a+2,a+1,a+3,a+2])
        p.batch(edge if j in (0,6,7,12,13) else body,
                rings[:,[j,k]].reshape(-1,3),norms[:,[j,k]].reshape(-1,3),idx)
    # Fine raised friction ribs and a moulded locating dot on the grip.
    for j in range(7):
        z=3.978+j*.208
        offset=(z-4.3)*.18-.09
        path=np.array([(.76*s+offset,.178-.033*s*s,z+.157*s*s) for s in np.linspace(-1,1,12)])
        p.cable(m('juniper'),path,.034,7)
    ring(p,m('mint'),(.189,.172,5.911),.188,.026,count=20,k=6)


def tweezers(p):
    m=p.file
    # Ground, curved steel tips and two sprung steel arms meet only at the
    # spot-welded tail. A pair of offset jaws keeps the connector visible.
    for side in (-1,1):
        for mat,sections in [
            (m('nickel'),[(0,.104,.038,.042),(.334,.194,.047,.057),(.74,.344,.065,.082),
             (1.25,.498,.078,.131),(1.84,.605,.092,.161),(2.23,.635,.107,.185)]),
            (m('black_metal'),[(2.13,.632,.112,.19),(2.34,.649,.13,.216),
             (3.26,.67,.153,.233),(4.65,.699,.184,.248),(5.15,.682,.222,.26),
             (5.981,.57,.274,.269),(7.44,.395,.319,.258),(8.32,.283,.304,.248),
             (9.79,.267,.28,.207),(10.17,.209,.234,.186),(10.41,.139,.149,.133)])]:
            profile=np.array([(-.73,-1),(.71,-1),(1,-.72),(1,.68),(.696,1),
                               (-.71,1),(-1,.686),(-1,-.711)])
            v=np.array([np.column_stack((side*(center+profile[:,0]*w),profile[:,1]*h,
                                        np.full(len(profile),z))) for z,center,w,h in sections])
            n=unit(np.cross(np.roll(v,-1,axis=1)-np.roll(v,1,axis=1),
                    np.gradient(v,axis=0)))*side
            edges=len(profile)
            a=np.arange((len(sections)-1)*edges)
            b=np.where(a%edges==edges-1,a-edges+1,a+1)
            t=np.column_stack((a,b,a+edges,b,b+edges,a+edges))
            p.batch(mat,v.reshape(-1,3),n.reshape(-1,3),t)
        path=[(.621*side,4.72),(.743*side,4.81),(.81*side,5.11),
              (.703*side,6.34),(.599*side,7.34),(.44*side,7.531),
              (.187*side,7.512),(.12*side,7.311),(.264*side,6.16),(.488*side,5.051)]
        p.extrude(m('twill'),path,.222,.284,smooth=True)
    cabochon(p,m('black_metal'),(0,0,9.049),(.971,.367,2.93),.46,.102,steps=8)
    ring(p,m('steel_dark'),(0,.199,9.747),.171,.029,count=18,k=5)
    p.cyl(m('ebony'),(0,.203,9.75),.129,.034,18,.024)


def insert(p):
    m=p.file
    g=p.sub((0,0,5.058))
    cabochon(g,m('black_metal'),(0,.27,0),(3.049,.54,10.116),.339,.091)
    cabochon(g,m('grip'),(0,.538,0),(2.921,.216,9.893),.289,.072)
    for i in range(10):
        row=g.sub((0,0,(i-4.5)*.91))
        cabochon(row,m('cut'),(0,.673,0),(2.641,.09,.67),.29,.035)
        bit=row.sub((-1.203,.811,0),AXLE)
        bit.cyl(m('steel'),(0,.721,0),.274,1.431,6,.047)
        bit.cyl(m('nickel'),(0,1.568,0),.19,.349,14,.023)
        bit.cyl(m('brass_dark' if i%2 else 'steel_dark'),(0,.31,0),.27,.109,12,.016)
        if i<4:
            tip=bit.sub((0,2.415,0),rx(pi))
            cross_tip(tip,m('nickel'),0,.123+i*.009,.509)
            bit.cyl(m('nickel'),(0,1.778,0),.139,.437,14,.02)
        elif i<7:
            bit.cyl(m('nickel'),(0,2.028,0),.132+(i-4)*.026,.737,6,.024)
        else:
            bit.box(m('bright'),(0,2.018,0),(.253+(i-7)*.069,.723,.121),.026)
        for sign in (-1,1):
            row.box(m('ebony'),(-.489,.821,sign*.299),(.4,.497,.158),.059)


def probe(g,red=True):
    m=g.file
    body=m('red' if red else 'grip')
    g=g.sub((0,0,0),FRONT)
    g.lathe(m('nickel'),(0,0,0),[(.009,0),(.065,.165),(.078,.379),(.078,1.83)],16,smooth=True)
    g.cyl(m('brass'),(0,1.804,0),.115,.195,18,.038)
    g.lathe(body,(0,0,0),[(.097,1.87),(.137,1.886),(.207,2.227),(.311,3.44),
              (.386,3.792),(.454,4.008),(.454,4.128),(.318,4.28),
              (.389,4.593),(.403,6.857),(.376,8.61),(.257,8.94),(.186,9.076)],24,smooth=True)
    g.cyl(m('black_metal'),(0,4.064,0),.494,.163,24,.041)
    for j in range(9):
        ring(g,body,(0,4.811+j*.309,0),.402,.031,count=22,k=5)
    g.lathe(m('coil'),(0,0,0),[(.288,8.821),(.31,8.933),(.259,9.199),
                (.221,9.803),(.166,10.216),(.143,10.31),(0,10.336)],18)
    for j in range(6):
        ring(g,m('black'),(0,9.131+j*.177,0),.26-j*.014,.027,count=18,k=4)
    g.cyl(m('brass'),(0,10.399,0),.109,.211,16,.016)


def tools():
    m=Craft()
    for name,build in [('Driver',driver),('Power',lambda p:driver(p,True)),('Pick',pick),
                       ('Tweezers',tweezers),('Bits',insert),('Probes',None)]:
        p=m.mesh(name)
        if build:build(p)
        else:
            probe(p.sub((-.5,0,0)),False)
            probe(p.sub((.5,0,0)),True)
        m.finish(p,.623,26)
    m.write("tools")

