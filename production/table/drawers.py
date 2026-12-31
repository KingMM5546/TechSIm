"""Parts drawers with removable inserts and accessory bins.
The mouth of a closed drawer is at Z=14.26. Face mesh origin is its centre.
The interior mesh origin is on the same vertical datum, at open Z=22.04.
"""
from tablelib import *
from casework import worn_finish
from instruments import rosin
from consumables import drawer_stock
from shapely.geometry import Point, Polygon, box as rect

PITCH=6.625
BAY_WIDTH=6.125
DEPTH=12.54
FLANK=16.816


def divider(p,k=0):
    """Reconfigurable drilled hardwood fin."""
    m=p.file
    g=p.sub((k,0,0))
    g.box(m('poplar'),(0,-.202,0),(.482,1.564,13.06),.038)
    for n in range(-7,8):
        g.cyl(m('oxide'),(0,.581,n*.809),.114,.029,10)
        g.cyl(m('cut'),(0,.596,n*.809),.084,.018,10)


def bin_shell(p,w,d,base=-.59,top=.54,black=False):
    m=p.file
    color=m('foam' if black else 'bay')
    rim(p,color,w,d,.43,
        [(.113,base-.34,.47),(.041,base,.71),(.011,top-.12),
         (.019,top-.057),(.046,top-.018),(.101,top),
         (.147,top),(.204,top-.027),(.222,top-.105),
         (.276,base+.179,.79),(.325,base+.054,.71),(.412,base,.65)],6)
    cabochon(p,m('felt' if black else 'bay'),(0,base-.167,0),(w-.651,.334,d-.651),.185,.081,steps=5)


def carrier(p,original=False):
    """Wooden drawer bottom and full-throw runners. The rear member sits
    inside the case, leaving clearance under the upper drawer handle.
    """
    m=p.file
    if original:
        p.box(m('case'),(0,-1.79,-.39),(42.11,.461,15.751),.113)
        p.box(m('poplar'),(0,-1.311,0),(40.873,.518,14.328),.065)
        p.box(m('poplar'),(0,-.378,-6.908),(40.46,1.45,.54),.077)
        p.box(m('poplar'),(0,-.344,6.852),(40.46,1.467,.613),.077)
        for sign in (-1,1):
            p.box(m('case'),(sign*20.44,-.39,-.15),(.551,3.115,15.012),.097)
            p.box(m('rim'),(sign*20.425,1.168,-.148),(.59,.119,15.028),.054)
            p.box(m('black_metal'),(sign*21.039,-.089,-1.494),(.666,2.522,17.84),.071)
            p.box(m('steel'),(sign*20.941,.787,-1.029),(.494,.529,16.565),.041)
            p.box(m('bright'),(sign*21.051,1.103,-.391),(.238,.139,15.399),.043)
            p.box(m('steel_dark'),(sign*21.09,1.165,-2.952),(.079,.049,8.218),.016)
            for z in (-6.5,-2.21,3.029,6.28):
                screw(p,(sign*20.834,1.067,z),.122,angle=z*.54)
            p.box(m('cut'),(sign*20.004,-.293,0),(.222,1.151,13.213),.034)
            for z in (-6.805,6.876):
                p.box(m('poplar'),(sign*FLANK,-.158,z),(6.224,1.436,.387),.034)
    else:
        cabochon(p,m('case'),(0,-1.522,0),(27.571,.691,13.594),.483,.101)
        cabochon(p,m('poplar'),(0,-1.038,0),(27.152,.447,13.276),.372,.071)
        for sign in (-1,1):
            p.box(m('poplar'),(0,-.12,sign*6.498),(26.613,1.364,.321),.046)
    for j in range(5):
        if original:
            divider(p,(j-2)*PITCH)
        else:
            p.box(m('poplar'),((j-2)*PITCH,-.202,0),(.482,1.564,13.06),.038)


def face(p,skin):
    m=p.file
    g=p.sub((0,0,.018),FRONT)
    cabochon(g,m('case'),(0,0,0),(43.61,1.038,4.777),.308,.128,steps=7,cap=skin)
    rim(g,m('rim'),43.549,4.716,.34,
        [(.017,.392),(.031,.438),(.055,.486),(.107,.518)],6)
    # The gilded leading edge wears away in small clusters.
    rand=random.Random(831)
    for k in range(77):
        x=rand.uniform(-21.37,21.37)
        z=rand.uniform(-.313,.409)
        s=rand.triangular(.021,.31,.036)
        p.box(m('rustic' if k%3 else 'oxide'),(x,2.395,z),(s,.021,s*.3),.009,ry(.27))
    cabochon(g,m('brass_dark'),(0,.593,0),(10.113,.168,2.27),.292,.072)
    cabochon(g,m('brass'),(0,.692,0),(10.069,.201,2.207),.25,.069)
    cabochon(g,m('brass_dark'),(0,.811,0),(9.157,.186,1.663),.229,.051)
    for x in (-3.32,3.32):
        cabochon(g,m('brass'),(x,1.18,-.13),(1.81,1.03,1.199),.228,.092)
    # A hollow grip with bevel highlights and dark finger clearance below.
    cabochon(g,m('brass'),(0,1.82,-.074),(8.702,1.486,1.301),.299,.172)
    g.box(m('brass_edge'),(0,2.526,-.584),(8.141,.041,.043),.012)
    cabochon(g,m('brass_dark'),(0,1.678,.489),(6.966,.877,.283),.12,.075)
    for x in (-4.691,4.691):
        for z in (-.731,.731):
            screw(g,(x,.805,z),.19,light=False,angle=x*.351+z*.52)
    # Small brass label holder, face number supplied by the existing row ID.
    cabochon(g,m('brass_dark'),(-9.187,.616,.015),(3.119,.181,1.861),.182,.052)
    cabochon(g,m('black_metal'),(-9.187,.726,.015),(2.731,.143,1.54),.139,.051)
    for sign in (-1,1):
        screw(g,(-9.187+sign*1.384,.709,.015),.098,light=False)


def foam_profile(name):
    def trapezoid(bands):
        return Polygon([(-x,z) for z,x in bands]+[(x,z) for z,x in bands[::-1]])
    if name in ['Driver','Power']:
        if name=='Driver':
            shape=trapezoid([(-5.291,.14),(-2.06,.192),(-1.857,.56),(-.717,.622),
                             (-.344,.735),(3.992,.746),(4.109,.658),(4.735,.738),(5.189,.724)])
        else:
            shape=trapezoid([(-5.301,.162),(-2.56,.198),(-2.273,.467),(-1.541,.881),
                            (-1.236,.933),(5.073,.937)])
        centre=1.227
    elif name=='Tweezers':
        shape=trapezoid([(-5.31,.173),(-4.386,.565),(-3.442,.789),(-.1,.959),
                         (1.416,.797),(3.047,.628),(5.098,.53)])
        centre=.806
    elif name=='Pick':
        shape=Polygon([(-.075,-3.356),(-.533,-2.486),(-1.227,-.623),(-1.44,.671),
                   (-1.159,2.199),(-.646,2.958),(.187,3.318),(.927,3.106),
                   (1.378,2.484),(1.529,1.51),(1.064,.12),(.384,-2.007)]).buffer(.088)
        centre=.391
    elif name=='Probes':
        shape=trapezoid([(-5.311,.664),(-3.36,.73),(-1.31,1.016),(-.624,.922),
                         (3.828,.914),(5.212,.737)])
        centre=.617
    else:
        shape=rect(-1.544,-5.067,1.544,5.067)
        centre=1.26
    r=.741 if name!='Pick' else .853
    thumb=rect(-1.661,centre-r,1.661,centre+r).union(Point(-1.661,centre).buffer(r,quad_segs=6))
    thumb=thumb.union(Point(1.661,centre).buffer(r,quad_segs=6))
    channel=shape.union(thumb).buffer(.121,quad_segs=4)
    if not channel.is_valid:raise ValueError(f'invalid insert for {name}')
    return list(channel.exterior.coords)[:-1]


def insert(p,key):
    m=p.file
    rim(p,m('black_metal'),BAY_WIDTH,DEPTH,.511,
        [(.066,-.901),(.021,.302),(.044,.373),(.087,.402),
         (.131,.381),(.166,.301),(.182,-.111)],7)
    cabochon(p,m('felt'),(0,-.528,0),(BAY_WIDTH-.221,.78,DEPTH-.167),.403,.081)
    p.extrude(m('foam'),round_rect(BAY_WIDTH-.232,DEPTH-.219,.49,8),
            -.14,.349,holes=[foam_profile(key)],smooth=True)
    # Low edge contrast, enough to see the reserved slot after equipping.
    rim(p,m('grip'),BAY_WIDTH-.251,DEPTH-.224,.459,
        [(0,.246),(.07,.357),(.121,.367),(.166,.344)],5)


def supply_strap(p):
    """Woven strap, snap, ground lead and alligator clip."""
    m=p.file
    g=p.sub((0,0,0),ry(.137))
    # Compressed loop of conductive fabric and rough clasp.
    rim(g,m('foam'),4.396,1.824,.67,[(0,.04),(.011,.855),
                (.171,.856),(.218,.13)],8)
    g.box(m('ebony'),(-.504,.484,.133),(3.22,.886,1.248),.163)
    g.cyl(m('nickel'),(-1.312,.978,.084),.319,.183,20,.054)
    g.cyl(m('cut'),(-1.312,1.056,.084),.179,.075,16,.031)
    cabochon(g,m('brass_dark'),(.113,.965,.053),(1.239,.124,1.027),.14,.048)
    ink=Image.new('RGB',(176,138),'#edac12')
    pen=ImageDraw.Draw(ink)
    pen.polygon([(88,9),(164,128),(13,128)],fill='#191a17')
    pen.polygon([(91,44),(66,88),(86,86),(81,112),(119,65),(98,67),(103,47)],fill='#f7bd25')
    symbol=m.material('Ground strap','ffffff',.04,.61,albedo=ink)
    g.plate(symbol,(.113,1.031,.053),1.045,.831)
    coil(g,m('coil'),(-2.097,.511,-1.009),(2.107,.529,-1.002),.316,.094,20,10)
    g.cable(m('coil'),bend([(2.102,.521,-.974),(2.388,.42,-.316),(2.139,.427,.558),
                            (1.815,.334,.998)]),.091,7)
    jaws=g.sub((1.127,.493,1.193),ry(.137))
    jaws.cyl(m('grip'),(.585,0,0),.179,1.308,13,.023,AXLE)
    for sign in [-1,1]:
        jaws.box(m('nickel'),(-.521,.092*sign,0),(1.361,.109,.312),.045,rz(.097*sign))
    jaws.cyl(m('steel_dark'),(-.083,.038,0),.166,.487,12,.039,FRONT)


def swabs(p):
    m=p.file
    for j in range(4):
        g=p.sub((-.76,.223+(j%2)*.086,(j-1.5)*.593),ry(.073*(j%3-1)))
        g.cyl(m('paper'),(0,0,0),.061,3.178,10,.017,AXLE)
        for sign in (-1,1):
            g.lathe(m('chalk'),(1.437*sign,0,0),[(0,-.343),(.124,-.319),(.164,-.203),
                   (.171,-.053),(.139,.176),(.077,.289),(0,.323)],10,AXLE,smooth=True)
    cloth=m.material("Microfiber","ffffff",0,.86,**finish('fiber','flannel','d9cfbf'))
    m.uv_scale[cloth]=2.29
    for j in range(3):
        g=p.sub((1.535,.184+j*.169,0),ry(.086*(j-1)))
        shape=[(-.653,-1.419),(.756,-1.419)]
        for u in range(18):
            shape.extend([(.903,-1.412+.154*u),(.777,-1.338+.154*u)])
        shape.extend([(.742,1.421),(-.636,1.421),(-.767,1.198),(-.767,-1.238)])
        g.extrude(cloth,shape,-.084,.085)


def cutters(p):
    m=p.file
    handle=m.material("Yellow soft grip","f5bd31",.049,.463)
    g=p.sub((0,-.004,-2.541))
    for s in [-1,1]:
        jaw=g.sub((0,.526+s*.133,0))
        outline=[(-.035,-2.46),(.207,-2.31),(.66,-1.31),(.763,-.391),
                 (.701,.1),(-.197,2.442),(-1.01,2.147),(-.39,.171),(-.047,-.479)]
        jaw.extrude(m('black_metal'),[(s*x,z) for x,z in outline],-.164,.147)
        jaw.extrude(m('nickel'),[(s*x,z) for x,z in [(.047,-2.415),(.312,-1.676),
                    (.442,-.927),(.097,-1.145)]],.15,.183)
        handle_path=bend([(-.53*s,.623,1.681),(-1.268*s,.571,3.027),(-1.775*s,.506,4.711),
                          (-1.867*s,.469,6.447),(-1.476*s,.497,7.836)],7)
        g.cable(handle,handle_path,.481,13)
        g.lathe(handle,handle_path[-1],[(.48,-.041),(.428,.152),(.279,.282),(0,.362)],
                14,align_y(handle_path[-1]-handle_path[-2]),smooth=True)
        g.rod(m('black_metal'),handle_path[0],handle_path[0]+[.108*s,0,-.363],.373,12,.05)
    g.cyl(m('black_metal'),(0,.608,0),.821,.841,22,.101)
    g.cyl(m('steel_dark'),(0,1.036,0),.41,.238,18,.042)
    screw(g,(0,1.15,0),.279,angle=.563)
    coil(g,m('steel'),(-.919,.514,2.323),(.919,.514,2.323),.153,.047,8,9)


def supplies(p,upper=True):
    if not upper:
        g=p.sub((-FLANK,0,0))
        bin_shell(g,6.197,12.64,base=-.527,top=.664)
        drawer_stock(g)
    for j in range(3 if upper else 0):
        g=p.sub((-FLANK,0,(j-1)*4.282))
        bin_shell(g,6.197,4.181,base=-.521,top=.671)
        g=g.sub((0,-.517,0))
        if j==0:
            supply_strap(g)
        elif j==1:
            g1=g.sub((-1.475,0,-.158))
            # A small sideways bobbin. Do not let the free wire cross the bin.
            g1.cyl(g.file('steel'),(0,.983,0),.887,1.984,26,.044,FRONT)
            for z in (-.981,.981):
                g1.cyl(g.file('juniper'),(0,.987,z),1.081,.212,26,.045,FRONT)
            coil(g1,g.file('nickel'),(0,.98,-.827),(0,.98,.831),.91,.064,14,24)
            rosin(g,1.361,.09,1.201,1.347)
        else:
            swabs(g)
    right=p.sub((FLANK,0,0))
    if upper:
        insert(right,'Probes')
        for sign in (-1,1):
            coil(right,p.file('red' if sign>0 else 'coil'),(2.064*sign,.667,-3.169),
                 (2.064*sign,.667,3.013),.291,.081,22,9)
            right.cable(p.file('red' if sign>0 else 'coil'),bend([(2.064*sign,.686,2.98),
                         (2.181*sign,.692,4.868),(1.364*sign,.49,5.448),
                         (.482*sign,.247,5.344)]),.082,6)
    else:
        bin_shell(right,6.2,12.64,base=-.547,top=.671)
        cutters(right.sub((0,-.536,0)))


def drawers():
    m=Craft()
    p=m.mesh("Front")
    skin=m.material("Drawer enamel","ffffff",.87,.84,**worn_finish(1280,152))
    face(p,skin)
    m.finish(p,1.31,20)
    for name,full in [("Runner",True),("Rack",False)]:
        p=m.mesh(name)
        carrier(p,full)
        m.finish(p,1.21,16)
    for name,upper in [("Cleaning",True),("Supplies",False)]:
        p=m.mesh(name)
        supplies(p,upper)
        m.finish(p,1.227,20)
    p=m.mesh("Empty")
    bin_shell(p,BAY_WIDTH,DEPTH,base=-.29,top=.391,black=False)
    m.finish(p,1.324,16)
    for name in ("Driver","Power","Pick","Tweezers","Bits"):
        p=m.mesh("Home"+name)
        insert(p,name)
        m.finish(p,1.162,20)
    m.write("drawer")

