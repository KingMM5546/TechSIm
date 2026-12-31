"""Cleaning and service supplies for R07. Working points match the other tools."""
from tablelib import *


def ink_label(m,key,w,h,base):
    background=Image.new("RGB",(w,h),base)
    d=ImageDraw.Draw(background)
    def word(y,s,px,col):
        d.text((w//2,y),s,font=font(px,'arialbd'),anchor='mm',fill=col)
    forest='#0b3734';cream='#efdbad';charcoal='#261e18'
    if key=="Cleaner":
        d.rounded_rectangle((4,4,w-5,h-5),radius=16,outline=cream,fill=forest,width=5)
        d.rectangle((8,h-77,w-8,h-8),fill=cream)
        for x,y,r in [(113,85,31),(154,58,22)]:
            d.polygon([(x,y-r),(x+7,y-6),(x+r*.71,y),(x+7,y+6),(x,y+r),
                       (x-7,y+6),(x-r*.71,y),(x-7,y-6)],fill=cream)
        word(152,'ELECTRONICS',28,cream)
        word(186,'CLEANER',32,cream)
        d.line((28,229,w-28,229),fill=cream,width=3)
        word(267,'PRECISION',20,cream)
        word(291,'SURFACE CLEANER',20,cream)
        word(h-39,'120 ml',30,forest)
    elif key=="Compound":
        d.rounded_rectangle((0,0,w-1,h-1),radius=5,outline=cream,width=3)
        d.rectangle((0,178,w,324),fill=cream)
        d.rectangle((0,336,w,h),fill=cream)
        d.rounded_rectangle((88,51,168,128),radius=9,outline=cream,width=5)
        d.rectangle((99,62,157,116),outline=charcoal,width=5)
        for i in range(4):
            for j in (0,1):
                x,y=103+i*16,46+j*85
                d.line((x,y,x,y+(8 if j else -8)),fill=charcoal,width=5)
                x,y=82+j*91,61+i*17
                d.line((x,y,x+(8 if j else -8),y),fill=charcoal,width=5)
        word(218,'THERMAL',40,charcoal)
        word(268,'COMPOUND',37,charcoal)
        word(382,'THERMAL GREASE',23,charcoal)
        word(434,'8.5 g',32,charcoal)
    elif key=='Ribbon':
        d.rounded_rectangle((6,6,w-6,h-6),radius=14,outline=charcoal,width=3)
        word(157,'FLEX CABLE',30,charcoal)
        word(223,'1 pc',24,charcoal)
        for y in [89,106]:
            d.line([(63,y),(91,y),(151,y-45),(185,y-45)],fill=charcoal,width=5,joint='curve')
            for x,z in [(63,y),(185,y-45)]:
                d.ellipse((x-6,z-6,x+6,z+6),outline=charcoal,width=4)
        d.line((23,185,w-22,185),fill=charcoal,width=2)
    else:
        raise KeyError(key)
    aged=np.asarray(background,dtype='f4')+noise((w,h),(w,h),18)[:,:,None]*3.19
    return m.material(key+' print','ffffff',.046,.58,albedo=png(aged))


def wrap(p,k,r,y0,y1,spread=1.11,over=False):
    # Overhead labels sit on the upper surface of a tool oriented along +Z.
    seg=28
    phi=np.linspace(-spread,spread,seg+1)
    v=[];n=[];uv=[];idx=[]
    for j,a in enumerate(phi):
        normal=np.array([sin(a),0,-cos(a) if over else cos(a)])
        for i,y in enumerate([y0,y1]):
            v.append(r*normal+Y*y)
            n.append(normal)
            uv.append([j/seg,i if over else 1-i])
        if j:
            i=2*j
            idx.extend([i-2,i-1,i,i-1,i+1,i])
    p.batch(k,v,n,idx,uv)


def syringe(p,capped=False):
    m=p.file
    g=p.sub((0,0,0),FRONT)
    # Nozzle, friction cap, translucent barrel, flange and cross-rib plunger.
    g.lathe(m('abs'),(0,0,0),[(0,0),(.071,0),(.136,.447),(.127,.57),
            (.254,.611),(.289,.799),(.497,.876)],20)
    if capped:
        g.cyl(m('black_metal'),(0,.42,0),.261,.838,16,.073)
        for i in range(12):
            a=i*pi/6
            g.cyl(m('grip'),(.239*cos(a),.511,.239*sin(a)),.049,.523,6,.014)
    g.lathe(m('steel_dark'),(0,0,0),[(.251,.73),(.402,.748),(.538,.956),(.544,1.849)],28,smooth=True)
    g.cyl(m('abs'),(0,3.665,0),.559,4.389,28,.051)
    orange=m.material("Thermal label","cb641c",.011,.44)
    g.cyl(orange,(0,3.601,0),.569,3.465,28,.018)
    wrap(g,ink_label(m,'Compound',256,476,'#cc6016'),.574,1.849,5.33,1.418,True)
    cabochon(g,m('abs'),(0,5.865,0),(1.968,.218,1.199),.531,.063)
    g.cyl(m('ashell'),(0,5.961,0),.447,.159,26,.041)
    for i in (0,1):
        g.box(m('chalk'),(0,7.102,0),(.161,2.273,.651),.033,ry(i*pi/2))
    g.cyl(m('abs'),(0,8.254,0),.601,.189,26,.068)


def tape(p,free_end=False):
    m=p.file
    honey=m.material("Amber polyimide","d47511",.542,.23)
    amber=m.material("Tape edge","fbb83c",.456,.284)
    g=p.sub((0,0,2.867)) if free_end else p
    g.cyl(m('poplar'),(0,0,0),.986,.772,42,.021,inner=.811)
    g.cyl(m('paper'),(0,0,0),.842,.779,42,.029,inner=.787)
    g.cyl(honey,(0,0,0),1.258,.761,46,.029,inner=.954)
    for j in range(5):
        r=1.002+j*.051
        ring(g,amber if j%2 else m('honey'),(0,.371,0),r,.017,count=42,k=4)
    if free_end:
        # A shallow strip unpeels from a single tangent on the roll.
        path=bend([(0,0,0),(.094,0,.56),(.751,0,1.341),(1.118,0,2.202),(1.251,0,2.881)])
        for a,b in zip(path[:-1],path[1:]):
            mid=.5*(a+b)
            p.box(honey,mid,(.046,.756,np.linalg.norm(a-b)+.019),.014,
                  align_y(b-a)@rx(pi/2))
            # The thin top edge picks up a warm reflection at grazing angles.
            p.rod(amber,a+Y*.368,b+Y*.368,.014,4)


def swab(p):
    m=p.file
    g=p.sub((0,0,0),FRONT)
    g.cyl(m('paper'),(0,3.317,0),.068,5.929,10,.026)
    for y in (.556,6.151):
        g.lathe(m('chalk'),(0,y,0),[(0,-.546),(.089,-.505),(.149,-.332),(.161,-.058),
             (.139,.242),(.106,.411),(.061,.533),(0,.554)],14,smooth=True)


def ribbon(p):
    m=p.file
    carrier=m.material("Flexible substrate","d9740d",.32,.32)
    tracks=m.material("Copper traces","f49a29",.641,.26)
    path=bend([(0,.035,0),(0,.04,.757),(.028,.069,.917),(.352,.15,1.49),
               (.357,.16,1.773),(.053,.074,2.322),(0,.045,2.593),(0,.036,3.419)],5)
    # A single bent dielectric strip with exposed contact combs at the ends.
    for j in range(8):
        offset=(j-3.5)*.071
        p.cable(tracks,path+[offset,.022,0],.019,4)
        for z in [.099,3.33]:
            p.box(m('brass_edge'),(offset,.058,z),(.052,.034,.219),.009)
    for i in range(2):
        v=[];idx=[]
        for k,u in enumerate(path):
            v.extend([u+[-.327,-.029*i,0],u+[.327,-.029*i,0]])
            if k:idx.extend(np.array([0,1,2,1,2,3])+2*k-2)
        p.batch(carrier,v,Y*(1-2*i),idx)
    stop=m.material("Blue stiffener","244784",.047,.516)
    for z in (.316,3.101):
        p.box(stop,(0,.051,z),(.699,.081,.172),.026)


def flex_sleeve(p):
    m=p.file
    # Kraft sleeve surrounding a recessed viewing slot.
    cabochon(p,m('poplar'),(0,.114,0),(1.641,.228,5.724),.111,.053)
    p.rounded(m('ashell'),(0,.251,.847),(1.297,.061,3.946),.119)
    punch=np.asarray(round_rect(1.303,3.977,.135))+[0,.726]
    p.extrude(m('paper'),round_rect(1.643,5.742,.134),.209,.439,holes=[punch],smooth=True)
    p.plate(ink_label(m,'Ribbon',256,256,'#f3d69e'),(0,.444,-2.046),1.366,1.344)
    ribbon(p.sub((-.127,.298,-.968)))


def fluid(p):
    m=p.file
    # The clear exterior and the liquid meniscus are separate volumes so
    # their two different reflection lobes remain visible through the neck.
    fluid=m.material("Cleaning fluid","50462e",.213,.275)
    glass=m.material("AmberGlass","ac8f5d",.31,.174)
    p.lathe(fluid,(0,0,0),[(0,.091),(1.111,.088),(1.283,.186),(1.282,4.422),
            (1.248,4.492),(1.134,4.469),(0,4.456)],38,smooth=True)
    p.lathe(glass,(0,0,0),[(0,.003),(1.099,.002),(1.261,.052),(1.324,.246),(1.326,4.783),
         (1.298,4.959),(1.202,5.126),(.877,5.424),(.689,5.479),(.683,5.702)],44,smooth=True)
    ring(p,m('brass_dark'),(0,5.514,0),.735,.047,count=36)
    ring(p,m('steel_dark'),(0,5.606,0),.726,.041,count=36)
    wrap(p,ink_label(m,'Cleaner',256,403,'#f6e3b4'),1.337,.623,4.121,1.117)
    ring(p,m('letter'),(0,.529,0),1.329,.015,count=38)
    p.cyl(m('abs'),(0,6.112,0),.801,1.027,34,.061)
    p.cyl(m('ashell'),(0,6.59,0),.771,.067,30,.021)
    p.cyl(m('chalk'),(0,6.771,0),.813,.331,32,.064)
    p.cyl(m('abs'),(0,6.931,0),.628,.026,32,.012)
    p.box(m('chalk'),(0,6.623,.749),(.543,.123,.198),.054)
    p.cyl(m('ashell'),(0,6.434,.793),.194,.034,16,.013,FRONT)


def swab_cup(p):
    m=p.file
    porcelain=m.material("Speckled stoneware","ffffff",.035,.469,**finish('paint','porcelain','e1d2b1'))
    m.uv_scale[porcelain]=1.67
    p.lathe(porcelain,(0,0,0),[(0,.021),(.967,.021),(1.107,.106),(1.142,.309),
        (1.139,2.756),(1.097,2.893),(.982,2.939),(.911,2.856),(.914,.243),(0,.243)],34,smooth=True)
    ring(p,m('ashell'),(0,.141,0),1.088,.053,count=32)
    rand=random.Random(887)
    for i in range(11):
        a=i*2*pi/11
        r=.975 if i%2 else .613
        top=np.array([r*cos(a),4.727+rand.uniform(-.447,.344),r*sin(a)])
        stem=np.array([r*cos(a)*.432,.267,r*sin(a)*.432])
        p.rod(m('paper'),stem,top,.059,8)
        p.lathe(m('chalk'),top,[(.06,-.422),(.12,-.313),(.15,-.149),
                (.15,.162),(.091,.364),(0,.439)],10,align_y(top-stem),smooth=True)


def cloth(p):
    m=p.file
    navy=m.material("Lint free wipe","ffffff",.01,.921,**finish('fiber','navy','405977'))
    m.uv_scale[navy]=1.23
    for i in range(4):
        g=p.sub((0,i*.21+.135,0),ry(.031*i))
        cabochon(g,navy,(0,0,0),(2.179,.259,1.499),.251,.096)
        g.cable(m('black'),bend([(-.937,0,.697),(-.826,0,.751),
                 (.781,0,.756),(.916,0,.681)],4),.018,5)


def desk():
    # Loose supplies sit on a cream ceramic catch tray. Its leading edge
    # leaves clearance for a 50 x 30 cm TV centred on the wide bench.
    m=Craft()
    p=m.mesh("Consumables")
    ceramic=m('bay')
    cabochon(p,ceramic,(0,.191,0),(9.241,.382,8.109),.577,.104)
    rim(p,ceramic,9.319,8.18,.579,[(.15,.109),(.061,.237),(.002,.731),
        (.033,.799),(.127,.826),(.189,.79),(.264,.509),(.342,.385)],7)
    g=p.sub((0,.389,0))
    fluid(g.sub((-2.789,0,-1.94),ry(.134)))
    swab_cup(g.sub((-.012,.011,-1.752)))
    tape(g.sub((-2.716,.419,.779),ry(.423)))
    cloth(g.sub((-.119,0,.722),ry(-.062)))
    flex_sleeve(g.sub((2.69,0,-.782),ry(-.093)))
    syringe(g.sub((-4.134,.617,2.848),ry(pi/2)),True)
    m.finish(p,1.176,20)
    m.write("supplies")
    m=Craft()
    for name,build in [('Paste',syringe),('Swab',swab),('Tape',lambda p:tape(p,True)),('Ribbon',ribbon)]:
        p=m.mesh(name)
        build(p)
        m.finish(p,.92,18)
    m.write("stock")


def drawer_stock(p):
    g=p.sub((0,-.524,0))
    syringe(g.sub((-1.676,.607,-5.452),ry(.027)),True)
    flex_sleeve(g.sub((1.027,0,-2.877),ry(-.047)))
    cloth(g.sub((1.015,.017,1.179),ry(.021)))
    tape(g.sub((-1.169,.437,4.271)))
    swab(g.sub((2.414,.168,-1.423),ry(.012)))
    swab(g.sub((2.297,.397,-1.178),ry(-.031)))
    m=p.file
    for j in range(3):
        g.cyl(m('brass'),(.621+j*.522,.341,3.097),.242,.581,6,.041,inner=.091)
        g.cyl(m('nickel'),(.694+j*.474,.058,3.946),.223,.101,18,.022,inner=.124)

