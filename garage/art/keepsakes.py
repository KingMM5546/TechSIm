"""A letterpress house portrait, rent calendar and indoor planter for the lounge.

Made entirely from layered paper cut shapes and three-dimensional parts. Faces
are in +Z. The shared lounge transform places this against the plaster wall.
"""
from street_kit import *
from workwall import books

INK='203c36'
MOSS='416552'
HONEY='edb250'
MILK='f3deb4'
RUST='b84c2b'
PAPER='f9ecc6'
RED='b63828'


def shape(p,c,z,points):
    n=len(points)
    p.batch(('ink',c),[(x,y,z) for x,y in points],[0,0,1],[(0,j,j+1) for j in range(1,n-1)])


def tile(p,c,z,x,y,w,h):
    shape(p,c,z,[(x-w/2,y-h/2),(x+w/2,y-h/2),(x+w/2,y+h/2),(x-w/2,y+h/2)])


def sun(p,c,z,x,y,w,h,tilt=0.,n=19):
    pts=[]
    for i in range(n):
        a=i*2*pi/n
        u=w*cos(a)
        v=h*sin(a)
        pts.append((x+u*cos(tilt)-v*sin(tilt),y+u*sin(tilt)+v*cos(tilt)))
    shape(p,c,z,pts)


def print_art(q):
    # The raised layers of a small print catch a grazing wall light. Narrow
    # strips carry the dark ink instead of extruding a bevel for each line.
    p=q.sub((0,0,.041))
    tile(p,'ddc593',0.,0.,0.,.884,.394)
    tile(p,'f7deae',.0004,0.,0.,.881,.391)
    sun(p,'e79334',.0008,.215,.078,.082,.082,n=39)
    for x,y in [(-.337,.116),(.129,.123),(-.224,.072),(.29,.031)]:
        sun(p,PAPER,.0012,x,y,.044,.008)
        sun(p,PAPER,.0014,x-.016,y+.007,.022,.011)
    hill='c89a54'
    for x,y,w,h in [(-.319,-.062,.102,.082),(.222,-.032,.128,.083),(.086,-.004,.119,.056)]:
        shape(p,hill,.0017,[(x-w,y-.069),(x,y+h),(x+w,y-.069)])
    tile(p,'9aa053',.0021,0.,-.125,.879,.139)
    for i,x in enumerate([-.392,-.347,.295,.361,.398]):
        height=[.143,.206,.19,.103,.166][i]
        col='567049' if i%2 else MOSS
        for j in range(3):
            y=height*(j*.214)-.083
            w=.033*(1.-j*.141)
            shape(p,col,.0025+j*.0003,[(x-w,y),(x,y+height*.5),(x+w,y)])
        tile(p,INK,.0038,x,-.083,.007,.055)
        sun(p,'6b7f48',.004,x,-.117,.037,.005)
    shape(p,PAPER,.0043,[(-.136,-.194),(.062,-.194),(-.064,-.068),(-.16,-.072)])
    home=p.sub((-.076,-.085,0.))
    tile(home,INK,.0049,0.,.086,.347,.191)
    tile(home,MILK,.0053,0.,.084,.326,.165)
    tile(home,INK,.0057,-.129,.226,.041,.042)
    tile(home,RUST,.006,-.129,.226,.028,.037)
    for j in range(9):
        tile(home,'dfb167',.0063,0.,.022+j*.016,.325,.0023)
    shape(home,INK,.0067,[(-.196,.146),(.187,.146),(.121,.241),(-.141,.241)])
    shape(home,RUST,.0071,[(-.177,.16),(.169,.16),(.112,.23),(-.132,.23)])
    tile(home,INK,.0074,-.065,.064,.147,.134)
    tile(home,MOSS,.0077,-.065,.058,.13,.102)
    for i in range(4):
        tile(home,'71926a',.0081,-.065,.027+.021*i,.128,.0041)
    for i in range(3):
        tile(home,'edc372',.0085,-.105+i*.039,.087,.032,.017)
    shape(home,INK,.009,[(.016,.132),(.195,.132),(.104,.226)])
    shape(home,MILK,.0093,[(.033,.132),(.178,.132),(.104,.21)])
    sun(home,MOSS,.0097,.104,.165,.014,.014)
    tile(home,INK,.0101,.063,.045,.037,.093)
    tile(home,RUST,.0104,.064,.043,.026,.079)
    tile(home,INK,.0105,.128,.059,.048,.067)
    for i in range(2):
        for j in range(2):
            tile(home,HONEY,.0109,.118+.02*i,.045+.028*j,.014,.022)
    for x in [-.202,-.166,.153,.182,.204,.237]:
        sun(home,MOSS,.0114,x,.008,.025,.023)
        sun(home,'687e42',.0118,x+.003,.01,.017,.016)
    for i in range(47):
        x=.413*sin(i*5.2)
        if -.21<x<.277: continue
        y=-.137+.038*sin(i*3.63)
        tile(p,HONEY,.0121,x,y,.011,.003)
    # Bean, recognisable from the saddle, the long ears and green collar.
    dog=p.sub((.24,-.119,.013))
    sun(dog,'657442',.0004,0.,-.045,.097,.011)
    sun(dog,'ab6325',.0008,.054,.038,.011,.044,-.77)
    sun(dog,MILK,.0012,.075,.063,.011,.016,-.77)
    for x in [-.035,-.016,.026,.046]:
        tile(dog,'8c4b25',.0016,x,-.022,.014,.048)
        sun(dog,PAPER,.002,x-.003,-.04,.01,.007)
    sun(dog,'c57a33',.0024,0.,.005,.065,.036)
    sun(dog,'5b3a27',.0028,.015,.018,.044,.024)
    sun(dog,PAPER,.0032,-.044,.005,.021,.033)
    tile(dog,MOSS,.0036,-.05,.032,.059,.018)
    sun(dog,HONEY,.004,-.07,.018,.007,.007)
    sun(dog,'c16c27',.0044,-.056,.062,.038,.035)
    sun(dog,PAPER,.0048,-.081,.053,.031,.014)
    sun(dog,INK,.0052,-.108,.058,.008,.008)
    sun(dog,INK,.0056,-.073,.072,.006,.006)
    sun(dog,'8e4420',.006,-.035,.054,.017,.033,.19)


def picture(p):
    p.box(oak('693f29'),(0.,0.,.018),(1.062,.566,.036),.007)
    p.box(paper('f2e5ce'),(0.,0.,.038),(.985,.502,.004))
    for s in [-1.,1.]:
        for c,z,w,b,d in [('a06b46',.043,.042,.009,.039),('e1a860',.051,.006,.001,.012)]:
            material=oak(c) if b>.002 else brass(c)
            off=.012 if b>.002 else -.012
            p.box(material,(0.,s*(.25+off),z),(1.054,w,d),b)
            p.box(material,(s*(.495+off),0.,z),(w,.487,d),b)
    print_art(p)

