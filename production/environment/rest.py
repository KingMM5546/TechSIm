"""Couch, espresso corner and the founder's vintage hardware display."""
from kit import *
from upholstery import couch
from workwall import cabinet,books,archive

def rest(f):
    sofa=couch(f)
    arcade(sofa.sub((.334,.581,.18),ry(-.169)))
    mug(sofa.sub((-.162,.586,.29),ry(.126)),'eed1a3',False)
    coffee(f)
    collection(f)


def artprint(p):
    """Original two-colour mountain screenprint and a bevelled walnut frame."""
    im,d=ink((704,832),'244635')
    d.ellipse((242,91,465,314),fill='#df9931')
    d.polygon([(0,514),(226,322),(418,525),(704,392),(704,832),(0,832)],fill='#8d9453')
    d.polygon([(176,365),(226,322),(299,398),(263,385),(240,400),(211,365)],fill='#d8bd81')
    d.polygon([(130,683),(495,306),(704,527),(704,832),(0,832)],fill='#6b834d')
    d.polygon([(412,393),(495,306),(603,421),(517,386),(486,410),(472,369)],fill='#efd8a1')
    d.polygon([(0,689),(197,526),(330,647),(477,498),(704,655),(704,832),(0,832)],fill='#36523c')
    d.polygon([(0,804),(249,682),(336,694),(462,699),(704,597),(704,832),(0,832)],fill='#1d4233')
    panel=p.file.label('Blue Ridge print',im,.86)
    p.box(oak('a77955'),(0,0,0),(1.341,1.532,.076),.007)
    p.frame(oak('ab8058'),(0,0,.041),1.338,1.529,.052,.042)
    p.frame(brass('995e2c'),(0,0,.06),1.234,1.425,.009,.011)
    p.box(paper('efe0bb'),(0,0,.048),(1.211,1.401,.014))
    p.plate(panel,(0,0,.057),1.009,1.194,FRONT)

def mug(p,color,coffee=True,saucer=False):
    if saucer:
        p.lathe(plastic(color),(0,0,0),[(0,.001),(.067,.001),(.099,.011),(.111,.021),(.104,.022),(.068,.009),(0,.009)],24)
        p=p.sub((0,.009,0))
    p.lathe(plastic(color),(0,0,0),[(0,.001),(.043,.001),(.054,.006),(.063,.023),(.068,.052),(.07,.114),(.066,.118),(.061,.116),(.059,.051),(.044,.016),(0,.016)],24,smooth=True)
    p.cable(plastic(color),[(.058+.049*sin(a),.066+.039*cos(a),0) for a in np.linspace(0,pi,13)],.008,8)
    p.cyl(brass('af7e47'),(0,.106,0),.07,.003,24,.001,inner=.067)
    if coffee:
        p.cyl(glass('54301a'),(0,.099,0),.061,.006,24)
        p.cyl(paper('ba8252'),(0,.101,0),.061,.004,24,inner=.056)
    # A small paw stamp on the dog's empty mug, separate from the beverage area.
    if color=='eed1a3':
        p.bead(plastic(DEEP),(0,.059,.067),.013,10,scale=(1.2,.87,.19))
        for x in (-.017,-.006,.006,.017):
            p.bead(plastic(DEEP),(x,.082-abs(x)*.601,.067-x*x*5),.005,8,scale=(.843,1.34,.31))

def espresso(p):
    # Cast thermoblock, portafilter, fluted hotplate, gauge and steam wand.
    p.box(paint('33352e'),(0,.047,0),(.462,.079,.462),.017)
    p.box(metal('a99477'),(0,.291,-.089),(.441,.486,.272),.036)
    p.box(metal('b49667'),(0,.322,.046),(.379,.362,.029),.012)
    p.box(paint('262720'),(0,.317,.059),(.341,.359,.016),.008)
    p.box(metal('b0956f'),(0,.461,.079),(.469,.167,.335),.034)
    p.box(metal('927557'),(0,.459,.244),(.414,.136,.019),.006)
    p.box(metal('cdb390'),(0,.094,.098),(.434,.058,.311),.012)
    p.box(cable(),(0,.125,.154),(.392,.011,.161),.003)
    for j in range(15):
        p.box(metal(),((j-7)*.025,.133,.154),(.013,.007,.144),.002)
    p.cyl(brass(),(-.036,.347,.166),.071,.077,22,.004)
    p.cyl(metal(),(-.036,.313,.166),.064,.024,22,.003)
    p.cyl(metal('bca886'),(-.036,.285,.166),.024,.027,14)
    p.rod(metal(),(-.036,.339,.207),(-.102,.339,.298),.017,10)
    p.rod(oak(),(-.102,.339,.298),(-.208,.339,.422),.022,14,.005)
    p.cable(metal(),[(.149,.365,.126),(.19,.312,.148),(.193,.226,.218),(.176,.202,.261)],.011,8)
    p.cyl(brass('c28545'),(.177,.196,.262),.018,.024,10)
    for x in (-.154,.154):
        p.cyl(metal('694527'),(x,.459,.267),.031,.031,18,.003,R=FRONT)
        p.cyl(brass('d59b47'),(x,.459,.286),.024,.023,14,.003,R=FRONT)
    p.cyl(brass('86512d'),(0,.459,.261),.066,.028,24,.003,R=FRONT)
    p.cyl(metal(),(0,.459,.274),.061,.022,24,.002,R=FRONT)
    p.cyl(paper('e8dbbc'),(0,.459,.289),.053,.006,24,R=FRONT)
    for a in np.linspace(-2.15,2.15,16):
        p.box(paper('4c493a'),(sin(a)*.044,.459+cos(a)*.044,.294),(.002,.009,.002),R=rz(-a))
    p.rod('8b2417',(0,.459,.297),(.015,.492,.298),.002,6)
    p.cyl('34352d',(0,.459,.298),.007,.009,8,R=FRONT)
    p.cyl(cable(),(.083,.589,-.086),.096,.103,22,.006)
    p.cyl(oak('b87b52'),(.083,.645,-.086),.1,.018,22,.003)
    p.cyl(brass(),(.083,.664,-.086),.018,.027,16,.003)
    mug(p.sub((-.033,.136,.144)),IVORY)
    for x in (-1,1):
        for z in (-1,1):p.cyl(metal('88623f'),(x*.183,.021,z*.185),.025,.041,10,.003)
    for i in range(9):
        p.box(cable(),(-.222,.349,-.171+.019*i),(.004,.067,.006))

def amber_lamp(p):
    p.cyl(brass('9b693a'),(0,.032,0),.112,.063,24,.008)
    p.cyl(cable(),(0,.065,0),.083,.012,20,.002)
    p.cyl(brass(),(0,.086,0),.054,.042,18)
    p.lathe(bulb(),(0,.091,0),[(0,0),(.061,0),(.093,.026),(.11,.074),(.106,.136),(.073,.182),(.026,.205),(0,.205)],24,smooth=True)
    for a in np.arange(16)*pi/8:
        p.cable(brass('a86e2e'),[(cos(a)*r,h+.091,sin(a)*r) for r,h in ((.062,0),(.096,.023),(.114,.071),(.109,.135),(.076,.182),(.028,.205))],.006,6)
    p.cyl(brass(),(0,.296,0),.054,.014,18,.004)

def pothos(p):
    """Trailing pothos. Small bent heart-shaped leaves and a highlighted midrib."""
    p.lathe(paint('3e503c'),(0,0,0),[(0,.001),(.109,.001),(.13,.027),(.168,.219),(.176,.251),(.17,.267),(.157,.267),(.136,.211),(0,.21)],19)
    p.cyl(brass(),(0,.222,0),.172,.023,19,.003,inner=.161)
    rng=random.Random(316)
    for x in range(7):
        a=x*2.399
        lateral=sin(a)*.21
        path=[(0,.215,0),(lateral*.27,.359,-.012),(lateral*.72,.365,.067),(lateral,.327,.193),(lateral,.225,.29),(lateral,.108,.335)]
        l=rng.uniform(.328,.924) if x<5 else .19
        for j in range(1,9):
            t=j/8
            path.append((lateral+.04*cos(t*6.08+x),.102-l*t,.36+.026*sin(t*8.01)))
        p.cable(paint('68712e'),path,.004,5)
        for j in range(1,len(path)):
            v=p.sub(path[j],ry(rng.uniform(-.893,.681))@rz(rng.uniform(.26,1.181)*(-1 if j%2 else 1))@rx(-.41))
            width=rng.uniform(.047,.081)
            h=width*2.34
            verts=np.array([(0,-.95,.2),(-.73,-.6,.221),(-.91,-.298,.12),(-.682,.023,.089),(-.38,.061,.09),(0,0,0),(.38,.06,.091),(.682,.023,.089),(.91,-.298,.12),(.73,-.6,.221),(0,-.411,.34)])*[width,h,width]
            tri=[(10,k,(k+1)%10) for k in range(10)]
            ns=unit(np.stack([verts[:,0]/width,np.zeros(11),np.ones(11)],1))
            tint=linear(rng.choice(['7a892f','426b28','809030','70942f','4c761e','5d7723']))
            colors=np.array(tint)*np.array([.66,.84,.72,.93,.87,1,.99,.97,.9,.81,1.45])[:,None]
            v.batch(p.file.mat('foliage'),verts,ns,tri,c=colors)
            v.cable(paint('9aaa45'),[(0,0,0),(0,-.411*h,.34*width),(0,-.93*h,.202*width)],.0013,4)

def arcade(p):
    # A mini cabinet left beside the pillow. Original pixel art made for the case.
    outline=[(-.14,0),(.164,.0),(.171,.095),(.136,.137),(.091,.163),(-.022,.323),(.012,.377),(-.014,.419),(-.14,.419)]
    for s in (-1,1):
        g=p.sub((s*.165,0,0),rz(-pi/2))
        g.extrude(oak(),[(-h,z) for z,h in outline],-.014,.014)
        for y,z in [(.039,-.106),(.039,.111),(.383,-.098)]:
            g.cyl(brass(),(-y,.018*s,z),.008,.009,8)
    p.box(oak('b48158'),(0,.054,.004),(.325,.102,.283),.009)
    p.box(paint('292518'),(0,.219,-.066),(.318,.298,.117))
    p.box(oak(),(0,.384,-.062),(.339,.062,.141),.014)
    p.box(brass('bc7d37'),(0,.368,.001),(.309,.024,.018),.004)
    q=p.sub((0,.244,.04),rx(-.507))
    q.box(cable(),(0,0,0),(.329,.253,.034),.01)
    q.frame(brass('8e603a'),(0,0,.021),.288,.221,.012,.012)
    im,d=ink((264,190),'13222b')
    rng=random.Random(1319)
    for _ in range(48):
        x=rng.randrange(264);y=rng.randrange(190)
        d.rectangle((x,y,x+1,y+1),'#afbdd1')
    for i in range(4):
        for j in range(2):
            x=32+i*58;y=29+j*43
            d.polygon([(x-13,y),(x-8,y-5),(x-4,y-10),(x+4,y-10),(x+8,y-5),(x+13,y),(x+13,y+5),(x-13,y+5)],fill='#e0652b')
            d.rectangle((x-4,y-4,x+5,y),'#ffdbc2')
            d.rectangle((x-7,y+6,x+6,y+8),'#6bbec3')
    d.polygon([(113,166),(132,130),(151,166),(134,159),(112,166)],fill='#dfd9ba')
    d.rectangle((129,149,135,169),'#e76a22')
    d.rectangle((130,101,134,117),'#f5b665')
    q.plate(p.file.label('Orbit cabinet',im,.32),(0,0,.028),.264,.191,FRONT)
    deck=p.sub((0,.114,.121),rx(.17))
    deck.box(oak(),(0,0,0),(.342,.043,.139),.007)
    deck.cyl(cable(),(-.101,.029,0),.037,.015,14)
    deck.cyl(metal(),(-.101,.06,0),.007,.067,12)
    deck.bead('c5391b',(-.101,.098,0),.027,14)
    for i in range(3):
        deck.cyl(cable(),(.031+.044*i,.023,.021-.013*i),.02,.014,12,.002)
        deck.cyl([RED,YELLOW,TEAL][i],(.031+.044*i,.034,.021-.013*i),.017,.017,12,.003)


def monitor(p):
    shell=plastic('d8c5a2')
    p.box(shell,(0,.193,-.023),(.424,.367,.336),.024)
    p.box(shell,(0,.196,.15),(.438,.362,.081),.013)
    p.rounded(plastic('857968'),(-.022,.231,.199),(.343,.029,.23),.034,FRONT)
    p.rounded(cable(),(-.022,.231,.217),(.337,.013,.218),.03,FRONT)
    p.rounded(glass('273b33'),(-.022,.231,.226),(.313,.011,.203),.029,FRONT)
    p.box(cable(),(-.036,.071,.192),(.291,.018,.022),.002)
    p.box(metal('837563'),(.066,.069,.201),(.044,.023,.018),.003)
    p.box('36845c',(.154,.066,.196),(.024,.013,.009))
    for i in range(8):
        p.box('766353',(.174,.149+i*.017,.192),(.037,.006,.003))
    for side in (-1,1):
        for i in range(15):
            p.box('846e55',(side*.212,.219,-.133+i*.015),(.004,.118,.006))
    keyboard=p.sub((0,.04,.293),rx(.144))
    keyboard.box(shell,(0,0,0),(.425,.054,.147),.008)
    keyboard.box(cable(),(0,.025,0),(.398,.006,.126))
    for i in range(12):
        for j in range(4):
            if j==3 and i in (4,5,6,7):continue
            keyboard.box(plastic('d8cbb3' if i<10 else 'ad9c82'),((i-5.5)*.032+(0.064 if i==3 and j==3 else 0),.036,(j-1.5)*.029),(.151 if i==3 and j==3 else .028,.016,.024),.002)

def handheld(p):
    q=p.sub((0,.161,.024),rx(-.288))
    q.box(oak('8d6943'),(0,-.023,-.063),(.159,.224,.02),.007,rx(.81))
    q.box(plastic('ded0ac'),(0,0,0),(.208,.319,.058),.013)
    q.box('716556',(0,.059,.031),(.182,.154,.013),.003)
    q.box(glass('748055'),(0,.061,.039),(.145,.119,.005))
    q.box(cable(),(-.049,-.066,.04),(.074,.024,.016),.002)
    q.box(cable(),(-.049,-.066,.041),(.022,.073,.016),.002)
    for i in range(2):
        q.cyl('963527',(.034+.038*i,-.071+.019*i,.041),.015,.022,14,.002,FRONT)
        q.box('646155',(-.021+.036*i,-.122,.033),(.031,.009,.014),.002,rz(.217))
    for i in range(5):q.box(cable(),(.04+i*.008,-.124,.03),(.003,.031,.004),R=rz(.342))

def system_board(p):
    q=p.sub((0,.179,.034),rx(-.286))
    for s in (-1,1):
        q.rod(brass(),(.142*s,-.147,.021),(.142*s,.084,-.034),.005,7)
        p.rod(brass(),(.142*s,.151,.013),(.142*s,.004,-.084),.005,7)
    q.box(paint('873a25'),(0,0,0),(.466,.373,.009),.003)
    q.box(metal('ab9982'),(-.028,.054,.019),(.138,.143,.031),.003)
    q.box(cable(),(-.028,.054,.036),(.113,.112,.008))
    q.box(metal(),(-.028,.054,.042),(.094,.095,.007),.003)
    for i in range(9):
        q.box('52554f',(-.071+i*.011,.054,.048),(.003,.087,.008))
    q.box(INK,(-.135,.033,.019),(.045,.108,.032),.002)
    for i in range(3):
        q.box('d8c6a5',(.089+i*.029,.049,.021),(.016,.232,.036),.002)
        q.box(cable(),(.089+i*.029,.049,.039),(.007,.217,.004))
        q.box('d8c6a5',(-.046,-.086-i*.033,.021),(.249,.024,.035),.002)
        q.box(cable(),(-.046,-.086-i*.033,.039),(.229,.007,.004))
    for i in range(5):
        q.box(metal(),(-.213,-.063+i*.051,.024),(.06,.041,.044),.003)
        q.box('2d3434',(-.245,-.061+i*.051,.027),(.005,.026,.023))
    for i in range(12):
        q.cyl(cable(),(-.159+.018*i,.155,.026),.008,.041,8,R=FRONT)
        q.cyl(metal(),(-.159+.018*i,.155,.047),.008,.003,8,R=FRONT)
    for i in range(4):
        q.box(cable(),(.186,-.134+i*.075,.012),(.035,.057,.018),.002)
        for j in range(8):q.box(metal(),(.186,-.159+i*.075+j*.007,.012),(.049,.003,.009))
    for x in (-.217,.217):
        for y in (-.171,.171):q.cyl(brass(),(x,y,.008),.009,.007,10,inner=.005,R=FRONT)

def tower(p):
    p.box(metal('c0b195'),(0,.193,0),(.415,.331,.284),.014)
    p.box(paint('343127'),(0,.184,.143),(.406,.316,.02),.004)
    p.frame(metal('c7b89b'),(0,.183,.161),.412,.314,.017,.019)
    for x in (-.132,.132):
        for z in (-.082,.082):p.cyl('4b443a',(x,.018,z),.027,.037,10)
    p.cyl(brass(),(.053,.209,.156),.115,.019,28,.003,R=FRONT)
    p.cyl(cable(),(.053,.209,.165),.109,.014,28,R=FRONT)
    g=p.sub((.053,.209,.175))
    for i in range(7):
        blade=g.sub(R=rz(i*2*pi/7))
        blade.box(metal('bd6b29'),(.062,0,.004),(.075,.028,.008),.003,rz(.385))
    g.cyl(brass('a2622e'),(0,0,.013),.034,.011,16,.004,R=FRONT)
    for j in range(8):
        p.box('2c2e29',(.053,.111+j*.028,.192),(.223,.004,.005))
    p.box(metal('d1bf99'),(-.138,.193,.168),(.108,.261,.037),.006)
    p.cyl('b97533',(-.138,.263,.191),.026,.012,16,.003,R=FRONT)
    for i in range(7):
        p.box('65665b',(-.138,.091+i*.014,.188),(.077,.008,.007))

def coffee(f):
    p=f.group('Espresso and display',(3.81,0,4.04),ry(pi))
    p.box(paint('1b3329'),(0,.087,0),(2.619,.169,.741),.008)
    p.box(paint('23382a'),(0,.641,-.312),(2.596,1.02,.073),.008,step=.123)
    for x in (-1.261,1.261):
        p.box('2b4335',(x,.629,.007),(.076,1.001,.684),.008)
        p.box(brass('99714a'),(x,.625,.365),(.045,1.009,.035),.005)
    p.box(oak(),(0,1.13,0),(2.707,.076,.844),.007)
    p.skin(oak(),(0,1.1684,0),2.69,.823,step=.087)
    for h in (.168,.631):
        p.box(paint('3b4939'),(0,h,.014),(2.474,.037,.669),.004)
        p.box(brass('caa163'),(0,h,.362),(2.473,.024,.026),.003)
    p.frame(brass('bf9353'),(0,.627,.389),2.538,.949,.017,.034)
    for x in (-.017,.017):
        p.box(brass('94653c'),(x,.63,.374),(.009,.918,.041))
        p.cyl(brass(),(x*2.63,.573,.407),.016,.031,12,.004,FRONT)
    glazing=f.material('Cabinet glazing','b7d1c9',.67,.147,double=True)
    f.j['materials'][glazing]['pbrMetallicRoughness']['baseColorFactor'][3]=.116
    f.j['materials'][glazing]['alphaMode']='BLEND'
    f.unlit.add(glazing)
    for x in (-.621,.621):
        p.plate(glazing,(x,.628,.38),1.231,.913,FRONT)
        p.frame(brass('b4844c'),(x,.628,.374),1.237,.927,.009,.024)
        for y in (.595,1.055):
            p.box(bulb(),(x,y,.31),(1.134,.009,.012),.003)
            p.box(brass(),(x,y+.012,.31),(1.142,.019,.024),.003)
            for s in (-1.,1.):
                p.box(brass(),(x+s*.57,y+.005,.31),(.018,.026,.024),.002)
        for y in (.292,.948):
            edge=2.006*x
            p.box(brass('b78854'),(edge,y,.406),(.036,.056,.009),.002)
            p.cyl(brass(),(edge,y,.413),.007,.067,12,.002)
            for side in (-1.,1.):
                p.screw((edge+side*.012,y,.410),.003)
    p.box(brass(),(0,.624,.317),(.022,.896,.086),.002)
    monitor(p.sub((-.734,.65,-.042),ry(.161)))
    handheld(p.sub((.606,.65,.047),ry(.16)))
    system_board(p.sub((-.683,.189,.086),ry(-.137)))
    tower(p.sub((.536,.19,.022),ry(.202)))
    artprint(p.sub((.1,2.352,-.393)))
    espresso(p.sub((-.881,1.169,-.073),ry(-.06)))
    mug(p.sub((-.197,1.17,.142),ry(.246)),IVORY,True,True)
    mug(p.sub((.074,1.17,.158),ry(.17)),TEAL,True,True)
    for i in range(3):
        mug(p.sub((-.063,1.174+.093*i,-.096),ry(-.61+i*.26)),GREEN,False)
    amber_lamp(p.sub((.455,1.17,.052)))
    pothos(p.sub((1.091,1.17,.089)))

def radio(p):
    p.box(oak('bf915e'),(0,.202,0),(.728,.399,.363),.028)
    p.rounded('29251b',(0,.204,.182),(.667,.017,.324),.028,FRONT)
    p.box(brass('ac7b46'),(0,.204,.196),(.606,.016,.014))
    p.box(paper('f3d7a4'),(0,.272,.197),(.491,.062,.022))
    for i in range(23):
        p.box('65503c',((i-11)*.019,.264,.211),(.003,.013+.007*(i%3),.003))
    for s in (-1,1):
        x=.224*s
        p.cyl(metal('806045'),(x,.117,.217),.057,.054,20,.006,FRONT)
        p.cyl(brass('e0b469'),(x,.117,.246),.041,.014,20,.002,FRONT)
        p.box('3c2b1d',(x,.141,.257),(.004,.023,.006),R=rz(.17))
    for i in range(5):p.box(plastic(IVORY),((i-2)*.052,.118,.216),(.042,.033,.052),.004,rx(.14))
    for x in (-.293,.293):
        p.cyl(cable(),(x,.019,0),.035,.037,12)
        p.cyl(brass(),(x,.409,-.092),.019,.043,12)
    p.cable(metal('957d57'),[(-.297,.417,-.099),(-.297,.489,-.099),(-.254,.52,-.099),(.254,.52,-.099),(.297,.489,-.099),(.297,.417,-.099)],.009)

def speaker(p):
    p.box(oak('aa704e'),(0,.336,0),(.428,.651,.361),.009)
    p.box(paint('332d22'),(0,.336,.183),(.386,.611,.017),.004)
    for h,r in ((.224,.151),(.497,.081)):
        p.cyl('171e1c',(0,h,.194),r,.021,24,.004,FRONT)
        p.cyl(metal('ad8b61'),(0,h,.205),r*.935,.008,24,.001,FRONT)
        p.lathe(cable('343933'),(0,h,.211),[(0,-.009),(r*.63,-.012),(r*.71,.004),(r*.8,.011),(r*.91,.002),(r*.919,-.004)],24,FRONT)
        p.bead(cable('1b2422'),(0,h,.224),r*.321,12,scale=(1,1,.427))
    for x in (-.172,.172):
        for y in (.068,.604):p.screw((x,y,.194),.007,metal())

def collection(f):
    p=f.group('Founders collection',(-.524,0,4.04),ry(pi))
    cabinet(p,5.396,.811,1.014,GREEN,4,True)
    sign(p,(0,2.28,-.358),2.014,.59,'TechSim',DEEP,'f7e5bb','ROCKB')
    for s in (-1,1):
        speaker(p.sub((s*1.63,1.016,-.033),ry(s*-.112)))
        for y in (2.08,2.691):
            x=s*1.936
            p.box(oak(),(x,y,-.151),(1.36,.042,.408),.004)
            for k in (-1,1):
                xx=x+k*.511
                p.box(brass('907347'),(xx,y-.117,-.31),(.023,.226,.026))
                p.rod(brass('bc904d'),(xx,y-.209,-.296),(xx,y-.019,.016),.009,7)
        books(p,(s*1.948-.319,2.102,-.147),8,903+s,.377)
        archive(p.sub((s*1.696,2.713,-.134)),.58,.334,.288,paint('42503c'))
    pothos(p.sub((-2.369,2.714,-.119)))
    pothos(p.sub((2.346,1.016,.064)))
    radio(p.sub((0,1.016,.028)))
    # Exposed-reel deck and a brass counterweight turntable.
    deck=p.sub((-.863,1.016,-.031))
    deck.box(metal('897d69'),(0,.281,0),(.693,.542,.301),.012)
    deck.box(metal('bbb29f'),(0,.282,.156),(.631,.498,.021),.005)
    for x in (-.147,.147):
        deck.cyl(cable(),(x,.356,.183),.137,.047,24,.002,FRONT)
        deck.cyl(metal('d2b98b'),(x,.356,.213),.141,.018,24,.002,FRONT)
        reel=deck.sub((x,.356,.227))
        for i in range(5):
            q=reel.sub(R=rz(2*pi*i/5+x*2))
            q.rounded(cable(),(0,.077,0),(.052,.007,.082),.017,FRONT,steps=2)
        reel.cyl(brass(),(0,0,.003),.026,.018,12,.003,FRONT)
        deck.box(paper('eace97'),(x,.131,.176),(.135,.068,.021),.003)
        for i in range(4):deck.box('242420',(x+(i-1.5)*.04,.067,.181),(.031,.027,.029),.003)
    t=p.sub((.853,1.016,.015))
    t.box(oak(),(0,.091,0),(.711,.153,.535),.009)
    t.box('27231e',(0,.16,0),(.667,.031,.499),.006)
    for i in range(8):t.cyl(cable('1f201c' if i%2 else '33332c'),(-.063,.178+.002*i,0),.231-.018*i,.012,36)
    t.cyl(paper('a33923'),(-.063,.199,0),.066,.006,18)
    t.cyl(metal(),(-.063,.205,0),.008,.027,8)
    t.cyl(metal('9e927e'),(.23,.214,-.173),.041,.079,16,.003)
    t.rod(metal(),(.23,.246,-.173),(.156,.221,.143),.009,8)
    t.box(brass(),(.151,.218,.149),(.033,.038,.064),.003,ry(-.251))
