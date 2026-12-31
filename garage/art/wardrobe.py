"""Lightweight character kit. Eyes lie on +Z, headwear is centered on the brow.
Distinctive details for local neighbors, the supplier and the owner of the house.
"""
from street_kit import *


def satchel(p):
    leather=('leather','b36d3f')
    # Zippered canvas running bag and diagonal strap, fixed to the chest.
    p.box(cloth('814627'),(-.081,.018,.146),(.241,.172,.081),.023)
    p.box(leather,(-.081,.032,.187),(.226,.126,.025),.014)
    p.box(brass('d2a769'),(-.081,.002,.204),(.059,.024,.012),.005)
    for x in (-.144,-.021):
        p.box(leather,(x,.069,.207),(.019,.087,.014),.005)
    p.cable(cloth('945b32'),[(-.197,.046,.152),(-.136,.112,.139),(.011,.161,.141),
             (.132,.236,.063),(.147,.222,-.046)],.017,9)


def lens(p,mat,shade=False):
    for s in (-1,1):
        center=(s*.047,.004,0.)
        p.cyl(mat,center,.043,.006,28,.001,FRONT,inner=.038)
        if shade:
            p.cyl(paper('332f33'),(s*.047,.004,-.003),.039,.002,24,R=FRONT)
            p.rod(paper('5d6c78'),(s*.047-.023,.021,.001),(s*.047+.005,.028,.001),.002,6)
        p.cable(mat,[(s*.085,.018,.001),(s*.108,.016,-.026),
                        (s*.116,.012,-.087),(s*.111,.006,-.131)],.0041,6)
        p.bead(brass('d2ad6d'),(s*.086,.018,.003),.006,7)
    p.cable(mat,[(-.008,.012,0.),(0.,.019,.004),(.008,.012,0.)],.003,7)


def headphones(p):
    dark=plastic('243137')
    bright=plastic('cc8a39')
    p.cable(dark,[(.153*cos(a),.171*sin(a),-.068) for a in np.linspace(-.131,pi+.131,26)],.013,8)
    for s in (-1,1):
        q=p.sub((s*.134,-.014,-.074),rz(-s*pi*.5))
        q.cyl(('leather','432e24'),(0.,0.,0.),.069,.041,20,.009)
        q.cyl(dark,(0.,.027,0.),.061,.042,20,.006)
        q.cyl(bright,(0.,.048,0.),.053,.013,24,.002)
        q.cyl(dark,(0.,.055,0.),.026,.005,18,.001)


def knitted(p):
    # Cable hat, with folded crown, ribbing and ochre tag at the seam.
    yarn=cloth('a85329')
    p.lathe(yarn,(0.,0.,0.),[(0.,.005),(.113,.004),(.144,.013),(.151,.08),
            (.139,.156),(.117,.193),(.056,.205),(0.,.192)],26,smooth=True)
    p.cyl(cloth('b56231'),(0.,.029,0.),.154,.072,32,.009)
    for j in range(42):
        a=j*2*pi/42
        p.rod(cloth('a35327'),(.151*cos(a),.002,.151*sin(a)),
              (.151*cos(a),.061,.151*sin(a)),.004,5)
    p.box(('leather','c89854'),(.063,.023,.142),(.042,.045,.008),.003,R=ry(.419))
    p.box(brass(),(.064,.023,.146),(.025,.015,.006),.002,R=ry(.419))


def beret(p):
    wine=cloth('692735')
    p.lathe(wine,(0.,0.,0.),[(0.,.003),(.132,.003),(.139,.024),
        (.167,.064),(.168,.09),(.153,.102),(.121,.115),(.056,.125),(0.,.123)],26,smooth=True)
    p.cyl(cloth('47252c'),(0.,.013,0.),.139,.026,30,.004)
    p.cyl(wine,(0.,.137,0.),.009,.03,7,.001)
    p.bead(brass(),(.076,.043,.128),.014,9)


def sailor(p):
    clothbase=cloth('dfc58c')
    p.cyl(clothbase,(0.,.045,0.),.147,.119,28,.01,top=.117)
    p.cyl(clothbase,(0.,-.013,0.),.223,.019,29,.005)
    p.cyl(cloth('326054'),(0.,.015,0.),.152,.042,32,.003,top=.143)
    for s in (-1,1):
        p.cyl(brass(),(.147*s,.011,.006),.011,.005,8,R=rz(pi*.5))


def visor(p,kit=False):
    shade=cloth('357366') if kit else cloth('392e3d')
    p.lathe(shade,(0.,0.,0.),[(0.,0.),(.143,0.),(.154,.024),(.149,.076),
             (.12,.131),(.091,.15),(.046,.16),(0.,.159)],24,smooth=True)
    p.cyl(cloth('233c39'),(0.,.018,0.),.157,.026,30,.002)
    p.bead(shade,(0.,.003,.136),.106,14,scale=(1.256,.096,.953),R=rx(.096))
    p.box(cloth('fbdb94'),(0.,.064,.151),(.097,.068,.012),.005,rx(-.146))
    for s in (-1,1):
        p.rod(paper('24493e'),(s*.031,.067,.157),(0.,.086,.158),.004,6)
        p.rod(paper('24493e'),(s*.023,.042,.157),(s*.023,.069,.157),.003,6)
    p.box(paper('24493e'),(0.,.041,.157),(.053,.007,.003))
    p.box(paper('c55b39'),(0.,.054,.158),(.014,.021,.003))


def scarf(p,c):
    col=cloth(c)
    p.cyl(col,(0.,.008,0.),.118,.072,22,.014,inner=.054)
    for s in (-1.,1.):
        p.box(col,(s*.047,-.073,.114),(.066,.179,.045),.019,rz(-s*.273))
        p.box(cloth('f4cb93'),(s*.033,-.136,.143),(.059,.013,.015),.004,rz(-s*.273))
    p.bead(col,(0.,-.015,.127),.046,12,scale=(1.,.84,.715))


def earring(p):
    for s in (-1.,1.):
        p.cyl(brass(),(s*.117,-.053,-.078),.022,.0045,14,.001,FRONT,inner=.018)
        p.bead(brass(),(s*.117,-.034,-.078),.008,7)


def flower(p):
    for i in range(5):
        a=i*2*pi/5
        p.bead(cloth('efc45f'),(.019*cos(a),.019*sin(a),0.),.015,8,scale=(1.11,.87,.45))
    p.bead(paper('b65c3f'),(0.,0.,.006),.013,7)


def card(p):
    # Rosa's envelope and embossed green key stamp.
    p.box(paper('f4e0bc'),(0.,0.,0.),(.229,.004,.147),.002)
    p.box(paper('ab8d64'),(0.,.0022,0.),(.216,.001,.135))
    p.box(paper('edcd91'),(0.,.0031,0.),(.207,.001,.127))
    for s in (-1,1):
        p.rod(paper('957552'),(s*.103,.0041,.062),(0.,.0042,-.004),.001,5)
    p.cyl(paper('ac5534'),(0.,.0044,.001),.015,.002,14)
    p.cyl(paper('e8ad65'),(0.,.0056,.003),.006,.001,9,inner=.003)


def main(rays):
    f=Parts('Wardrobe')
    for name,func in [('Satchel',satchel),('Brass',lambda p:lens(p,brass('bf8c53'))),
                      ('Sun',lambda p:lens(p,plastic('352a24'),True)),
                      ('Audio',headphones),('Knit',knitted),('Beret',beret),
                      ('Straw',sailor),('Team',lambda p:visor(p,True)),
                      ('Rose',lambda p:scarf(p,'a0484b')),('Teal',lambda p:scarf(p,'2e675b')),
                      ('Hoops',earring),('Flower',flower),('Envelope',card)]:
        func(f.movable(name))
    f.write(rays)


if __name__=='__main__':
    main(command().rays)
