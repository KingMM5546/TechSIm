"""Pine Street Parts van, local vehicle and moving accessories. +X is the grille."""
from street_kit import *
from bungalows import beam


WHITE='f8e4bb'
TEAL='216051'
DARK='23332e'
BURN='ce6c35'
INK='16302c'


def wheel(p):
    tire=cable('282a28')
    p.cyl(tire,(0.,0.,0.),.318,.206,26,.027,FRONT)
    for sign in (-1,1):
        wheel=p.sub((0.,0.,sign*.108),ry((1.-sign)*pi*.5))
        wheel.cyl(metal('41433b'),(0.,0.,0.),.216,.038,24,.006,FRONT)
        wheel.cyl(paint('e6d7b2'),(0.,0.,.021),.181,.036,24,.005,FRONT)
        wheel.cyl(metal('8f8676'),(0.,0.,.043),.137,.028,20,.006,FRONT)
        wheel.cyl(paint('42574b'),(0.,0.,.062),.067,.023,18,.003,FRONT)
        for j in range(5):
            a=j*2*pi/5.
            wheel.cyl(brass('ac9269'),(.097*cos(a),.097*sin(a),.063),.011,.022,6,R=FRONT)


def handle(p, pos):
    q=p.sub(pos)
    q.box(cable(),(0.,0.,0.),(.143,.052,.012),.004)
    q.box(metal(),(0.,.011,.019),(.139,.019,.034),.005)


def logo(p, s=1.):
    for k in [-1.,1.]:
        p.rod(paint(TEAL),(k*.329*s,.047*s,.024),(0.,.294*s,.024),.032*s,8)
        p.box(paint(TEAL),(k*.237*s,-.099*s,.021),(.055*s,.279*s,.038),.004)
    p.box(paint(TEAL),(0.,-.242*s,.021),(.528*s,.056*s,.038),.004)
    p.box(paint(BURN),(0.,-.129*s,.023),(.141*s,.181*s,.052),.004)
    p.box(paint(TEAL),(.192*s,.17*s,.021),(.065*s,.142*s,.039),.004)
    p.cyl(brass('ccab76'),(.036*s,-.129*s,.053),.017*s,.017,10,R=FRONT)
    for k in range(3):
        p.box(brass('ceab69'),(-.486*s,-k*.076*s,.021),(.228*s-.045*k*s,.026*s,.031),.004)


def panel(p):
    p.box(paint(WHITE),(0.,.186,0.),(1.186,.807,.069),.029)
    p.box(paint(TEAL),(0.,-.466,0.),(1.186,.521,.068),.028)
    p.box(paint(BURN),(0.,-.187,.037),(1.173,.051,.027),.006)
    p.box(metal('b7a683'),(0.,-.227,.035),(1.162,.024,.018),.006)
    logo(p.sub((-.056,.188,.041)),.866)
    handle(p,(.448,-.291,.046))


def van(p):
    teal=paint(TEAL)
    ivory=paint(WHITE)
    dark=paint(DARK)
    window=glass('334943')
    metalwork=metal('a49c84')
    # Tapered bonnet, boxy shoulders and roof crown.
    p.box(cable(),(.011,.319,0.),(3.854,.128,1.26),.037)
    p.box(teal,(-.613,.697,0.),(2.853,.651,1.657),.054)
    p.box(teal,(1.327,.681,0.),(1.327,.605,1.671),.097)
    p.box(teal,(1.749,.679,0.),(.671,.667,1.663),.103)
    p.box(ivory,(1.649,1.034,0.),(.878,.187,1.663),.064,R=rz(-.091))
    p.box(ivory,(-.419,1.799,0.),(3.313,.241,1.761),.099)
    p.box(teal,(-.527,1.963,0.),(2.758,.122,1.606),.055)
    p.box(ivory,(-1.613,1.361,0.),(.837,.761,1.671),.047)
    p.box(cable('243a33'),(-.429,1.341,0.),(1.657,.757,1.636),.027)
    p.box(dark,(.789,1.374,0.),(1.007,.777,1.609),.054)
    # Split windscreen with a glazed upper band and two short wipers.
    face=p.sub((1.36,1.395,0.),ry(pi*.5)@rx(-.417))
    face.box(metalwork,(0.,0.,0.),(1.657,.751,.127),.053)
    face.box(window,(0.,0.,.067),(1.513,.592,.055),.021)
    face.box(dark,(0.,0.,.09),(.047,.624,.041),.006)
    for s in (-1,1):
        face.rod(cable(),(.177*s,-.246,.138),(.407*s,-.193,.138),.011,6)
        face.rod(cable(),(.279*s,-.213,.144),(.581*s,-.181,.144),.015,6)
    for s in [-1.,1.]:
        q=p.sub((0.,0.,.837*s),ry(pi if s<0 else 0))
        # Symmetric cabin and rear quarter.
        q.box(ivory,(.831*s,1.354,0.),(1.102,.821,.107),.048)
        q.box(cable(),(.819*s,1.406,.054),(.917,.593,.061),.026)
        q.box(window,(.818*s,1.411,.086),(.862,.529,.032),.014)
        q.box(metal('8a8473'),(1.104*s,1.394,.11),(.029,.526,.022))
        q.box(ivory,(-1.472*s,1.39,.007),(.962,.847,.091),.039)
        q.box(dark,(-1.507*s,1.42,.06),(.797,.591,.029),.013)
        q.box(window,(-1.505*s,1.417,.083),(.735,.522,.026),.011)
        q.box(ivory,(-1.504*s,1.179,.103),(.738,.031,.014))
        q.box(teal,(.762*s,.711,.02),(1.061,.526,.113),.027)
        q.box(teal,(-1.531*s,.713,.02),(1.012,.521,.111),.026)
        for x,w in [(.749,1.016),(-1.52,.999),(1.646,.7)]:
            q.box(paint(BURN),(x*s,.979,.081),(w,.052,.021),.004)
            q.box(metalwork,(x*s,.936,.083),(w,.026,.019),.004)
        handle(q,(.448*s,.834,.088))
        q.rod(metalwork,(1.236*s,1.187,.11),(1.321*s,1.306,.231),.022,8)
        q.box(teal,(1.316*s,1.357,.248),(.119,.167,.113),.023)
        for k in range(5):
            q.box(metalwork,((-1.826+.076*k)*s,.827,.093),(.039,.082,.022),.006)
        for x in (-1.334,1.354):
            q.cyl(cable('171c1b'),(x*s,.318,.112),.369,.109,22,R=FRONT)
            q.cable(ivory,[(x*s+.371*cos(a),.316+.371*sin(a),.169)
                            for a in np.linspace(0.,pi,21)],.039,7)
        q.box(metalwork,(-.052,.369,.056),(1.647,.061,.177),.011)
        q.box(paint(BURN),(1.863*s,.849,.091),(.117,.056,.057),.012)
        q.box(paint('a43a24'),(-1.978*s,.743,.082),(.073,.204,.057),.016)
        if s<0:panel(q.sub((.44,1.166,.118)))
    # Grille with horizontal ribs. Soft enamel strip and brass emblems.
    f=p.sub((2.087,.671,0.),ry(pi*.5))
    f.box(cable(),(0.,0.,0.),(.857,.348,.077),.023)
    for k in range(5):f.box(metalwork,(0.,-.132+.066*k,.057),(.841,.022,.031),.004)
    f.box(metalwork,(0.,-.289,.031),(1.861,.16,.177),.048)
    f.box(dark,(0.,-.301,.118),(1.692,.061,.037),.009)
    f.box(ivory,(0.,-.245,.143),(.388,.127,.025),.006)
    f.cyl(brass(),(0.,.034,.081),.083,.029,20,.004,FRONT)
    for s in (-1,1):
        f.cyl(metalwork,(s*.618,.087,.023),.126,.069,20,.009,FRONT)
        f.cyl(bulb(),(s*.618,.087,.059),.093,.034,20,.003,FRONT)
        f.box(paint(BURN),(s*.618,-.093,.037),(.18,.061,.035),.011)
    rear=p.sub((-2.047,1.008,0.),ry(-pi*.5))
    for s in (-1,1):
        x=s*.379
        rear.box(ivory,(x,.327,0.),(.719,.653,.035),.017)
        rear.box(window,(x,.353,.025),(.624,.52,.029),.011)
        rear.box(teal,(x,-.283,.008),(.716,.53,.032),.015)
        rear.box(paint('ab4534'),(s*.764,-.281,.024),(.062,.313,.062),.01)
    rear.box(metalwork,(0.,-.591,0.),(1.809,.157,.185),.037)
    for x in (-1.537,.689):
        p.box(metalwork,(x,2.068,0.),(.082,.041,1.69),.007)
        for s in (-1,1):p.box(dark,(x,2.044,.681*s),(.111,.108,.093),.011)
    for s in (-1,1):
        p.box(oak(),(-.42,2.114,.318*s),(2.629,.044,.521),.007)
        p.rod(metalwork,(-1.721,2.217,.72*s),(.829,2.217,.72*s),.021,8)
        for x in (-1.697,.796):p.box(metalwork,(x,2.138,.723*s),(.044,.186,.051),.011)
    # A tied toolbox and small crate tell the van's story in silhouette.
    chest=p.sub((-.389,2.151,0.))
    chest.box(paint('984327'),(0.,.12,0.),(.918,.239,.732),.031)
    chest.box(paint('bb5429'),(0.,.279,0.),(.943,.104,.784),.027)
    for s in (-1,1):
        chest.box(brass(),(.309*s,.215,.39),(.067,.09,.034),.005)
        chest.box(cloth('c9954e'),(.231*s,.153,0.),(.055,.371,.812),.011)


def commuter(p):
    body=paint('a44431')
    roof=paint('eac795')
    glass=paint('28403c')
    p.box(body,(0.,.561,0.),(3.927,.51,1.585),.119)
    p.box(body,(0.,.817,0.),(3.571,.217,1.566),.061)
    p.box(glass,(-.22,1.119,0.),(1.691,.529,1.434),.121)
    p.box(glass,(.633,1.101,0.),(.399,.591,1.422),.081,R=rz(-.579))
    p.box(glass,(-1.142,1.081,0.),(.311,.509,1.379),.089,R=rz(.522))
    p.box(roof,(-.183,1.382,0.),(1.813,.117,1.517),.057)
    for s in (-1.,1.):
        q=p.sub((0.,0.,s*.747))
        for x in (-1.314,1.319):
            q.cyl(cable(),(x,.323,0.),.341,.176,18,.032,R=FRONT)
            q.cyl(metal('968d78'),(x,.323,.081*s),.204,.045,14,R=FRONT)
            q.cyl(roof,(x,.323,.111*s),.146,.028,14,R=FRONT)
        for x,h,a in [(-1.191,.47,.511),(-.198,.487,.112),(.749,.526,-.579)]:
            q.box(body,(x,1.112,-.017*s),(.081,h,.057),R=rz(a))
        q.box(roof,(0.,.85,.034*s),(3.479,.039,.026))
        for x in (-.943,-.009):q.box(metal(),(x,.737,.055*s),(.141,.036,.031),.006)
        p.cyl(bulb(),(1.932,.628,s*.559),.123,.061,12,R=ry(pi*.5)@FRONT)
        p.box(paint('94312a'),(-1.958,.655,s*.54),(.054,.156,.273),.019)
    for x in (-1.951,1.963):
        p.box(metal('817568'),(x,.342,0.),(.181,.106,1.563),.026)


def build(rays):
    kit=Parts('Transport')
    van(kit.movable('Van'))
    panel(kit.movable('Side'))
    wheel(kit.movable('Wheel'))
    commuter(kit.movable('Wagon'))
    kit.write(rays)


if __name__=='__main__':
    build(command().rays)
