"""Running dogs and small garden birds. Shapes share a single textile-like
vertex color surface. The shoulder, tail, head and four legs articulate in-game.
"""
from street_kit import *


def fur(tint):
    return paper(tint)


def mound(p,color,at,radii,detail=10,rot=None):
    p.bead(fur(color),at,1.,detail,scale=radii,R=rot)


def dog(p,tone,white,dark,breed):
    rump=dark if breed==1 else tone
    mound(p,tone,(0.,.336,.008),(.139,.143,.299),15)
    mound(p,rump,(0.,.338,-.191),(.147,.153,.162),14)
    mound(p,tone,(0.,.359,.191),(.153,.174,.184),14)
    mound(p,white,(0.,.323,.235),(.139,.135,.136),11)
    mound(p,white,(0.,.426,.243),(.136,.168,.126),12,rx(.698))
    if breed==1:
        mound(p,dark,(0.,.411,-.039),(.146,.119,.267),13)
        mound(p,tone,(0.,.369,.138),(.154,.152,.096),10)
    else:
        mound(p,white,(0.,.484,.218),(.121,.113,.134),11,rx(.621))
        # Soft folded undercoat at the chest.
        for i in range(6):
            a=-1.34+i*.524
            mound(p,white,(sin(a)*.116,.309,.227+.093*cos(a)),(.049,.097,.049),8,rx(-.226))
    belt='be412a' if breed==0 else '14736b'
    p.cyl(fur(belt),(0.,.482,.297),.131,.054,20,.006,rx(.857))
    mount=p.sub((0.,.482,.297),rx(.857))
    for sign in [-1.,1.]:
        mount.box(fur('eac88b'),(.128*sign,.004,.026),(.013,.029,.029))
    mount.cyl(fur('d3ab68'),(0.,-.032,.132),.026,.012,10,R=FRONT)


def head(p,tone,white,dark,breed):
    mound(p,tone,(0.,.064,.076),(.151,.145,.154),15)
    mound(p,white,(0.,.05,.143),(.121,.096,.171),13,rx(.161))
    mound(p,tone,(0.,.072,.147),(.126,.104,.132),13,rx(.146))
    # Lower jaw, mouth corners and tongue.
    mound(p,'422921',(0.,.001,.198),(.096,.056,.099),12,rx(.113))
    mound(p,white,(0.,-.023,.189),(.091,.034,.097),10,rx(.113))
    mound(p,'d47269',(0.,-.047,.276),(.042,.018,.069),10,rx(.721))
    mound(p,white,(0.,.027,.227),(.099,.052,.089),12)
    mound(p,'211d1a',(0.,.063,.305),(.054,.039,.038),10,rx(.159))
    mound(p,'6a6156',(0.,.084,.328),(.033,.009,.009),8)
    if breed==1:
        mound(p,white,(0.,.137,.147),(.036,.08,.066),9,rx(-.263))
    for s in [-1.,1.]:
        mound(p,white,(s*.097,.095,.178),(.035,.036,.029),10)
        mound(p,'231d19',(s*.108,.099,.191),(.031,.033,.029),10)
        mound(p,'fff4d5',(s*.119,.113,.211),(.008,.009,.008),7)
        mound(p,dark,(s*.091,.137,.176),(.044,.013,.017),9,rz(-s*.288))


def ear(p,tone,white,dark,breed):
    if breed==1:
        p.cyl(fur(dark),(0.,.071,0.),.069,.173,10,.014,rx(-.21),top=.017)
        p.cyl(fur('ae684c'),(0.,.058,.029),.049,.124,10,.009,rx(-.21),top=.009)
    else:
        mound(p,dark,(0.,-.073,-.029),(.052,.131,.083),11,rx(.179))
        mound(p,tone,(0.,-.044,-.048),(.049,.098,.081),10,rx(.351))


def tail(p,tone,white,dark,breed):
    q=p.sub((0.,0.,0.))
    path=[(0.,.011,.009),(0.,.044,-.086),(0.,.118,-.179),(0.,.208,-.246),
          (0.,.284,-.269),(0.,.355,-.265),(0.,.393,-.229)]
    color=tone if breed==0 else dark
    for i in range(len(path)-1):
        c=color if i<4 else white
        a=np.array(path[i]);b=np.array(path[i+1])
        r=[.058,.059,.052,.048,.042,.032,.02]
        q.cyl(fur(c),(a+b)*.5,r[i],np.linalg.norm(a-b)+.021,9,.004,align_y(b-a),top=r[i+1])
        mound(q,c,b,(r[i+1],r[i+1],r[i+1]),8)


def leg(p,tone,white,front,upper,breed):
    # Local +Y runs from the joint to the paw. Joint-midpoint pivot.
    if upper:
        color=tone
        w=.063 if front else .087
        q=.046 if front else .063
    else:
        color=white
        w=.039
        q=.029
    p.cyl(fur(color),(0.,0.,0.),w,.21,9,.014,top=q)
    mound(p,color,(0.,.096,0.),(q,q*.989,q),8)
    if upper:
        mound(p,color,(0.,-.073,0.),(w*1.156,w*1.596,w*1.188),8)
    else:
        p.cyl(fur(tone),(0.,-.079,0.),w*1.097,.071,9,.009,top=.041)
        mound(p,tone,(0.,-.101,0.),(w*1.128,w*1.181,w*1.113),8)


def paw(p,white):
    mound(p,white,(0.,.011,.023),(.051,.037,.076),9)
    for x in (-.021,0.,.021):
        mound(p,'dbc39c',(x,-.002,.081),(.017,.018,.018),6)


def robin(p):
    mound(p,'8f6342',(0.,.083,0.),(.076,.074,.123),11,rx(.408))
    mound(p,'d87d3a',(0.,.081,.069),(.066,.071,.074),12)
    mound(p,'574531',(0.,.155,.092),(.068,.069,.066),11)
    mound(p,'51422e',(0.,.099,-.131),(.036,.021,.116),10,rx(.427))
    p.cyl(fur('bc8a4a'),(0.,.137,.168),.026,.069,7,R=FRONT,top=.003)
    for s in [-1.,1.]:
        mound(p,'f6e7c6',(s*.05,.163,.126),(.014,.013,.015),8)
        mound(p,'1e1914',(s*.057,.166,.131),(.012,.011,.012),7)
        p.rod(fur('574132'),(s*.027,.045,.012),(s*.033,0.,.029),.006,5)


def wing(p):
    mound(p,'7c6143',(.087,0.,-.035),(.137,.015,.066),9,ry(.257))
    for i in range(4):
        mound(p,'4e4534',(.153,0.,-.016-i*.029),(.111-i*.006,.011,.022),7,ry(.248+i*.172))


def build(rays):
    f=Parts('Mornings')
    for i,breed in enumerate([('cf8844','f0d59b','9a5329'),('b06839','f6e8cf','42342c')]):
        t,w,d=breed
        for name,func in [('Body',dog),('Head',head),('Ear',ear),('Tail',tail)]:
            func(f.movable(name+str(i)),t,w,d,i)
        leg(f.movable('Shoulder'+str(i)),t,w,True,True,i)
        leg(f.movable('Haunch'+str(i)),t,w,False,True,i)
        leg(f.movable('Shank'+str(i)),t,w,False,False,i)
        paw(f.movable('Paw'+str(i)),w)
    robin(f.movable('Robin'))
    wing(f.movable('Wing'))
    f.write(rays)


if __name__=='__main__':
    build(command().rays)
