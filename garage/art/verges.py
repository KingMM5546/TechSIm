"""Street canopy and the side gardens. Local tree bases sit just below lawn level."""
from bungalows import *


def oak(p, seed, size, density, palette):
    rng=np.random.default_rng(seed)
    trunk=np.array([rng.uniform(-.26,.26),2.014,rng.uniform(-.27,.27)])*size
    crotch=trunk+np.array([.166,1.131,-.137])*size
    branch(p,rng,[0,-.085,0],trunk,.262*size,.191*size,10)
    branch(p,rng,trunk,crotch,.202*size,.163*size,9)
    for j in range(6):
        a=j*2.3999
        branch(p,rng,[cos(a)*.56,-.051,sin(a)*.56],[0,.343,0],.033,.144,5)
    for j in range(density):
        a=j*2.3999
        base=trunk if j%3==0 else crotch
        drift=np.array([cos(a),rng.uniform(.599,1.43),sin(a)])
        side=np.array([-sin(a),.257,cos(a)])
        fork=base+drift*size*rng.uniform(.797,1.213)
        tip=fork+drift*size*rng.uniform(.418,1.04)+side*rng.uniform(-.436,.374)
        branch(p,rng,base,fork,.138*size,.091*size,7)
        branch(p,rng,fork,tip,.096*size,.045*size,6)
        for n in range(3):
            b=fork if n==0 else tip
            end=b+unit(drift+side*(n-1)*1.357)*rng.uniform(.604,1.393)*size
            branch(p,rng,b,end,.037*size,.013*size,5)
            leaves(p,rng,end,np.array([1.179,.914,1.261])*size,123,.221*size,palette)


def hedge(p, rng):
    for x in range(-4,5):
        h=rng.uniform(1.721,2.308)
        leaves(p,rng,[x*.843,h*.47,0.],np.array([.902,h*.5,1.019]),105,.266,
               ['3c6528','3f602a','54702a','638031'])
        p.box(paper('203817'),(x*.843,h*.433,-.194),(.911,h*.816,.603))
    for i in range(7):
        hydrangea(p,rng,-3.+i,.696,.604,rng.uniform(.493,.826),['f6cca2','ffcd75','f9a169'])
    fence(p.sub((0.,0.,1.126)),7.583,'d4ba8d')


def back_hill(p,rng):
    # Layer of faceted, tree-covered foothills behind the roofline.
    for i,x in enumerate(range(-8,10,2)):
        h=rng.uniform(6.493,11.487)
        p.bead(paper(str(rng.choice(['35482d','354f2f','344e38','435d39']))),(x,h*.343,-rng.uniform(.5,1.49)),1.,8,
               scale=(3.21,h*.702,2.491))
        leaves(p,rng,[x,h*.868,0.],np.array([2.731,h*.293,1.693]),107,.791,['487132','33532d','638741','859441'])


def side_garden(p,rng):
    # White picket fence, vine arch and hedge gate along the service property.
    for j in range(2):
        q=p.sub(((j-.5)*3.462,0.,0.))
        fence(q,3.417,'eeddbb')
    for x in range(-3,4):
        hydrangea(p,rng,float(x),.53,.736,rng.uniform(.56,.859),['f7b68e','eabe6a','f6a992'])
    for k in (-1,1):
        p.box(paper('937048'),(k*2.826,.934,-.175),(.146,1.945,.152))
        p.box(paper('bb8756'),(k*2.826,1.948,-.163),(.198,.096,.192))
    for h in (1.749,1.919):
        p.box(paper('946445'),(0.,h,-.132),(6.031,.117,.139))
    for x in np.arange(-2.929,3.1,.273):
        p.box(paper('916e4b'),(x,1.354,-.181),(.046,.907,.051))
    for x in range(-3,4):
        leaves(p,rng,[x*.891,1.618,-.062],np.array([.783,.69,.451]),101,.163,
            ['5d7334','436832','849538','668036'])
        for j in range(2):
            branch_spray(p,rng,[x*.871+j*.337,1.616+j*.237,.145],.281,'ffe8ba',8)


def lamppost(p):
    dark=paper('263733')
    bronze=paper('936434')
    p.cyl(dark,(0,.248,0.),.159,.494,9,top=.117)
    p.cyl(dark,(0,1.809,0.),.073,2.909,9,top=.048)
    for h,r in ((.407,.114),(.493,.111),(2.95,.109),(3.089,.148)):
        p.cyl(bronze,(0,h,0.),r,.07,9)
    p.cyl(paper('312f20'),(0,3.173,0.),.217,.091,6)
    p.cyl(bulb(),(0.,3.456,0.),.159,.541,6,top=.214)
    for i in range(6):
        a=i*pi/3.
        beam(p,dark,[cos(a)*.167,3.201,sin(a)*.167],[cos(a)*.228,3.721,sin(a)*.228],.031)
    p.cyl(dark,(0.,3.791,0.),.311,.197,6,top=.083)
    p.cyl(bronze,(0.,3.687,0.),.291,.034,6)
    p.bead(bronze,(0.,3.963,0.),.073,6)


def separator(p):
    rng=np.random.default_rng(85478)
    # End the road at a perpendicular treelined cross street, past both walk routes.
    p.skin(('lawn','c6d594'),(0.,-.04,-.711),24.1,6.287,step=.467)
    p.box(stone('dcceaf'),(0.,-.076,1.802),(24.1,.167,.298))
    p.box(stone('fee5be'),(0.,-.041,1.187),(24.1,.108,1.157))
    for k in range(-9,10):
        height=rng.uniform(1.483,2.118)
        leaves(p,rng,[k*1.215,height*.362,-1.19],np.array([1.278,height*.712,1.289]),117,.476,
               ['355724','3d6431','647b3b','739441'])
        p.box(paper('344a21'),(k*1.215,height*.42,-1.514),(1.222,height*.847,1.253))


def build(rays=20):
    f=Parts('Verges',True)
    for i,(name,size,density,colors) in enumerate([
            ('Elm',1.312,8,['4b792b','7a9a42','658339','8fa346','a2a93a']),
            ('Alder',1.111,7,['517d33','779636','7fa436','97862d','acbb3d']),
            ('Birch',.821,5,['789933','71862b','869838','abb73f','bfbc36'])]):
        p=f.movable(name)
        oak(p,1198+i,size,density,colors)
    rng=np.random.default_rng(60929)
    hedge(f.movable('Hedge'),rng)
    back_hill(f.movable('Hills'),rng)
    side_garden(f.movable('Fence'),rng)
    lamppost(f.movable('Post'))
    separator(f.movable('Turn'))
    f.write(rays)


if __name__=='__main__':
    build(command().rays)
