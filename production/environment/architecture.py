"""The 11 m × 9 m workshop shell, raised sectional door and practical lights."""
from kit import *

def floor(f):
    p=f.group('Slab and runner')
    # The working floor is continuous at Y=0. Shallow saw cuts separate concrete pours.
    p.skin(('floor','ffffff'),(0,0,0),11.02,9.02,step=.07)
    rng=random.Random(1996)
    for x0,z0,yaw,l in [(-2.55,0,0,9.),(.865,0,0,9.),(4.26,0,0,9.),(0,-2.78,pi/2,11.),(0,.64,pi/2,11.),(0,4.07,pi/2,11.)]:
        q=p.sub((x0,.00058,z0),ry(yaw))
        q.box(stone('7b6856'),(0,0,0),(.008,.00085,l))
        q.box(stone('eee2cd'),(.0057,0,0),(.002,.0007,l))
        for i in range(round(l*3)):
            z=rng.uniform(-l*.48,l*.48)
            q.box(stone('a18e72'),(rng.uniform(-.004,.004),0,z),(rng.uniform(.004,.019),.00085,rng.uniform(.012,.09)),R=ry(rng.uniform(-.12,.12)))
    # Jagged old hairline cracks, strongest near the expansion seams.
    for x,z,a in [(-2.55,-2.25,1.0),(4.26,2.6,-1.28),(.865,.41,1.32),(-.13,.64,2.4),(-1.51,-2.78,1.14)]:
        width=.005
        for i in range(rng.randint(19,38)):
            span=rng.uniform(.021,.088)
            t=a+rng.uniform(-.84,.84)
            dx=span*sin(t); dz=span*cos(t)
            p.box(stone('6f675d'),(x+dx*.5,.00066,z+dz*.5),(width,.0004,span+.002),R=ry(t))
            x+=dx;z+=dz;width*=.963
    textile=ART.parent/'ArtReview/assets/E02-rug.png'
    carpet=f.material('Burgundy kilim','ead7bd',rough=.948,albedo=textile,normal=texture('Fabric036','NormalGL'),normal_scale=.66)
    for x,z,w,d,theta in [(-3.219,0,1.94,3.65,.004),(3.021,1.137,2.14,3.427,-.013)]:
        q=p.sub((x,0,z),ry(theta))
        q.box(cloth('7d3823'),(0,.005,0),(w,.009,d),.003)
        q.skin(carpet,(0,.0108,0),w-.005,d-.005,step=.085,uv=True)
        for s in (-1,1):
            q.box(cloth('d6ad73'),(0,.004,s*(d/2+.009)),(w,.006,.019),.001)
            # Twisted, unevenly worn tassels share one draw call with cloth trim.
            count=round(w/.011)
            for i in range(count):
                x=-w/2+(i+.5)*w/count
                l=.032+rng.random()*.029
                t=rng.uniform(-.22,.22)
                q.plate(cloth(rng.choice(['b69a73','ccad83','e0bd8e','dfcb9f'])),
                        (x,.004+s*.0001,s*(d/2+l*.5+.01)),rng.uniform(.005,.011),l,ry(t))

def wall(g,length,upper,wainscot=True):
    g.skin(upper,(0,1.85,0),length,3.7,FRONT,.102)
    # Tongue-and-groove wainscoting carries across the work and display walls.
    if wainscot:
        n=round(length/.147)
        w=length/n
        g.box(paint('14251f'),(0,.635,.014),(length,1.27,.026))
        for i in range(n):
            c=('244234','284637','294737','234533')[i%4]
            g.box(paint(c),((i+.5)*w-length/2,.642,.035),(w-.003,1.198,.023),.002,step=.163)
        for y,h,z,d,c in [(1.182,.054,.051,.025,'263627'),(1.226,.099,.052,.041,'294535'),(1.289,.037,.061,.058,'34503d')]:
            g.box(c,(0,y,z),(length,h,d),.004)
        g.box(brass('a27542'),(0,1.251,.073),(length,.006,.005))
    g.box(paint('1e352c'),(0,.085,.055),(length,.171,.049),.004)
    g.box('345245',(0,.17,.058),(length,.026,.056),.003)
    g.box(oak('ab866e'),(0,.024,.079),(length,.048,.034),.004)

def walls(f):
    p=f.group('Plaster and joinery')
    # Continuous exterior masses prevent bright leaks through single-sided walls.
    for s in (-1,1):
        p.box(stone('a59277'),(0,1.845,s*4.586),(11.117,3.732,.143))
    p.box(stone('927e5e'),(5.581,1.845,0),(.132,3.732,9.19))
    for s in (-1,1):
        q=p.sub((0,0,s*4.5),ry(pi) if s==1 else None)
        # An exposed half bay of old brick returns around the garage opening.
        wall(q.sub((-s*.68,0,0)),9.64,plaster('f5e3c8'))
        q.skin(('brick','e2c0a8'),(s*4.82,1.85,.001),1.36,3.7,FRONT,.116)
        q.box(oak('b88a6b'),(s*4.131,1.818,.047),(.106,3.636,.091),.005)
        for x in (5.401,-5.401):
            q.box(grain('ab8062'),(x,1.817,.084),(.161,3.634,.162),.004)
            q.box(brass('986a3e'),(x,.139,.091),(.174,.278,.18),.002)
        q.box(grain('bb9474'),(0,3.459,.077),(11.01,.259,.149),.006)
    q=p.sub((5.5,0,0),ry(-pi/2))
    wall(q,9.01,plaster('203d32'),False)
    q.box(oak('aa845e'),(0,3.446,.061),(9.01,.218,.122),.004)
    west=f.group('Door jambs',(-5.5,0,0),ry(pi/2))
    for s in (-1,1):
        west.skin(('brick','eac9ae'),(s*3.855,1.85,0),1.293,3.7,FRONT,.089)
        west.box(oak('bc8f6b'),(s*3.233,1.56,.04),(.146,3.12,.205),.009,step=.174)
        west.box('35322b',(s*3.139,1.58,-.045),(.049,3.16,.23),.003)
        for y in (.162,1.03,1.941,2.739):
            west.box(metal('817460'),(s*3.237,y,.153),(.183,.088,.031),.004)
            for k in (-1,1):west.screw((s*3.237+k*.056,y,.172),.013,metal('a89877'))
        west.box(stone('af9b83'),(s*3.868,.084,.069),(1.233,.168,.138),.006)
    west.box(oak('b28763'),(0,3.402,0),(7.632,.63,.176),.009)
    west.box(metal('454239'),(0,3.109,-.122),(6.443,.132,.123),.009)
    west.box(metal('9a8768'),(0,.004,-.056),(6.421,.008,.124),.002)

def ceiling(f):
    p=f.group('Fir ceiling')
    p.box(oak('77503b'),(0,3.81,0),(11.23,.192,9.19))
    p.skin(('boards','deb795'),(0,3.704,0),11.16,9.1,rx(pi),.179)
    beam=grain('b5855f')
    for i in range(-8,9):
        x=i*.636
        p.box(beam,(x,3.614,0),(.092,.183,9.02),.004)
        for s in (-1,1):
            p.box(oak('995f42'),(x+s*.041,3.552,0),(.015,.012,8.93),.003)
    for z in (-4.287,-2.079,.131,2.341,4.286):
        p.box(grain('d4a574'),(0,3.424,z),(11.02,.231,.155),.007,step=.49)
        for x in (-5.128,5.128):
            p.box('323630',(x,3.423,z),(.085,.256,.172),.003)
            for s in (-1,1):
                for y in (3.353,3.486):p.screw((x,y,z+s*.086),.011,metal('716758'),rx(s*pi/2))
    # Fixed ceiling feeds, workshop lights, rosettes and turned shades.
    for z in (-2.079,2.341):
        for x in (-.37,2.84):
            q=p.sub((x,3.295,z))
            q.cyl(paint(BLACK),(0,0,0),.076,.039,20,.005)
            q.cyl(brass(),(0,-.018,0),.049,.017,20,.003)
            q.cyl(cable(),(0,-.134,0),.009,.239,10)
            q.cyl(brass('b47d44'),(0,-.235,0),.036,.08,16,.005)
            shade(q,(0,-.422,0),.209,.152,'294736')
    # A workshop power conduit with offset elbows and regularly spaced clips.
    for s in (-1,1):
        z=s*4.358
        p.rod(metal('786b5a'),(-5.25,3.182,z),(5.372,3.182,z),.022,10)
        for i in range(-5,6):
            p.cyl(brass('886849'),(i,3.182,z),.027,.032,12,R=rz(pi/2))
            p.box(metal('96826c'),(i,3.185,z+s*.068),(.029,.036,.111))
    return p

def door(f):
    p=f.group('Sectional door',(-5.5,0,0),ry(pi/2))
    # Overhead sectional door rails with a curved steel return.
    for s in (-1,1):
        x=3.141*s
        path=[(x,0,.153),(x,2.661,.153)]
        for a in np.linspace(.06,pi/2,14):
            path.append((x,2.661+sin(a)*.47,.623-.47*cos(a)))
        path.append((x,3.131,3.868))
        p.cable(metal('6b6b62'),path,.042,12)
        p.cable(metal('b39d80'),[(a-.025*s,b,c+.024) for a,b,c in path],.017,9)
        for z in (.619,1.301,2.567,3.741):
            p.box(metal('493f33'),(x,3.336,z),(.08,.407,.05),.004)
            p.box(metal('766653'),(x,3.127,z),(.11,.082,.085),.004)
            p.screw((x,3.139,z+.042),.019,metal())
        p.box(metal('433e34'),(x,1.39,.109),(.099,2.781,.06),.005)
        p.box(metal('827360'),(x,3.125,2.173),(.094,.063,3.209),.006)
    for i in range(6):
        z=.362+i*.54
        p.box(paint('b7a98f'),(0,3.185,z),(6.183,.071,.536),.004)
        for j in range(4):
            x=(j-1.5)*1.526
            p.box(paint('a3967e'),(x,3.146,z),(1.445,.023,.423),.008)
            p.box(plaster('d0bfa4'),(x,3.134,z),(1.396,.011,.376),.005)
        p.box(metal('79725f'),(0,3.124,z+.269),(6.212,.044,.05),.004)
        for j in range(5):
            x=(j-2)*1.521
            p.box(metal('817664'),(x,3.121,z),(.059,.067,.523),.005)
            p.box(metal('72644f'),(x,3.092,z+.269),(.09,.031,.179),.004)
            p.rod(metal('b39a78'),(x-.051,3.086,z+.269),(x+.051,3.086,z+.269),.018,10,.001)
            for k in (-1,1):p.screw((x,3.076,z+.269+k*.062),.009,metal('93806b'),rx(pi))
    # Inboard lighting bar clear of both roller tracks.
    p.box(metal('363730'),(0,3.024,2.397),(6.319,.063,.069),.005)
    for x in (-3.102,3.102):p.box(metal('443d34'),(x,3.079,2.397),(.081,.131,.107),.004)
    for x in (-1.389,1.389):
        p.cyl(cable(),(x,2.914,2.397),.017,.194,12)
        p.cyl(brass('95673c'),(x,2.942,2.397),.037,.101,12,.006)
        shade(p,(x,2.763,2.397),.153,.105,'2e312b')

def cage_lamp(q):
    q.cyl(paint('252c26'),(0,.16,.033),.112,.069,24,.007,FRONT)
    q.cyl(brass('ab763c'),(0,.16,.069),.088,.024,18,.005,FRONT)
    q.cable(paint('393029'),[(0,.162,.059),(0,.188,.117),(0,.213,.19),(0,.213,.243),(0,.188,.266),(0,.135,.266)],.019)
    q.cyl(metal('564135'),(0,.145,.266),.074,.094,20,.004)
    q.cyl(brass(),(0,.108,.266),.098,.028,20,.004)
    q.cyl(bulb(),(0,-.014,.266),.059,.233,24,.024)
    for a in np.arange(8)*pi/4:
        q.cable('493222',[(cos(a)*r,y,sin(a)*r+.266) for r,y in [(.082,.103),(.079,-.127),(.058,-.17),(.022,-.182)]],.004,6)
    for y in (.075,-.087,-.132):
        q.cyl(metal('62513b'),(0,y,.266),.083,.012,24,.001,inner=.076)
    q.cyl(brass('9a613b'),(0,-.184,.266),.036,.022,16,.003)

def shell(f):
    floor(f);walls(f);ceiling(f);door(f)
    for s in (-1,1):
        q=f.group('Cage lamp '+str(s),(-5.45,2.295,s*3.753),ry(pi/2))
        cage_lamp(q)
