"""Original profile-turned optical, soldering and test equipment at their contact planes."""
from tablelib import *


def lamp():
    m=Craft()
    p=m.mesh("Balanced task lamp")
    yellow=m('saffron')
    base_y=1.68
    p.lathe(m('ebony'),(0,0,0),[(0,0),(5.12,0),(5.27,.14),(5.28,.34),(0,.34)],64)
    p.lathe(yellow,(0,0,0),[(5.19,.22),(5.27,.25),(5.33,.36),(5.29,1.34),(5.23,1.47),
            (5.12,1.55),(4.9,1.6),(2.2,1.66),(0,base_y)],76,smooth=True)
    ring(p,m('gold_edge'),(0,.38,0),5.31,.031,count=72)
    rand=random.Random(71)
    for j in range(27):
        # Rubbed-through lip on the side most often touched.
        angle=rand.choice([.36,1.04,1.71,1.83,2.517,2.81])+rand.gauss(0,.061)
        h=rand.uniform(1.37,1.443)
        p.lathe(m('steel_dark' if j%3==0 else 'oxide'),(0,0,0),
                [(5.301-(h-1.34)*.47,h),(5.292-(h-1.34)*.47,h+.018),
                 (5.281-(h-1.34)*.47,h+.031)],4,angle=rand.uniform(.004,.047),start=angle,smooth=True)
    for r,y,h,k in [(1.33,1.72,.29,'ebony'),(1.07,1.96,.32,'brass'),
                    (.91,2.26,.45,'yellow')]:
        p.cyl(yellow if k=='yellow' else m(k),(0,y,-.37),r,h,32,.064)
    # Sculpted rocker switch with I and O marks.
    g=p.sub((2.98,1.66,1.52),ry(.5))
    cabochon(g,m('ebony'),(0,.04,0),(1.53,.22,2.12),.28)
    cabochon(g,m('black_metal'),(0,.21,0),(1.18,.25,1.84),.18,R=rx(.13))
    ring(g,m('abs'),(0,.28,.39),.17,.03,rx(.13),16,4)
    g.box(m('abs'),(0,.39,-.38),(.073,.02,.39),R=rx(.13))
    p.cable(m('coil'),bend([(0,.65,-4.9),(.26,.2,-6.3),(-.92,.19,-7.8),(-4.7,.19,-9.3),
                              (-4.1,.21,-12.4),(-3,.45,-15.6),(-4.5,.56,-21.6)]),.17)
    # Bell shell and recessed reflector. Vents open onto a dark inner cylinder.
    axis=unit([-.54,.416,-.78])
    bell_at=np.array([9.2,13.42,5.31])
    shade=p.sub(bell_at,align_y(axis))
    shade.lathe(yellow,(0,0,0),[(5.23,0),(5.3,.11),(5.27,.26),(5.18,.82),(5.05,1.28),
               (4.77,1.95),(4.4,2.53),(3.86,3.13),(3.25,3.62),(2.74,3.92),(2.14,4.13),
               (2.05,4.3),(2.04,4.49),(0,4.49)],88,smooth=True)
    reflector=m.material('Warm enamel','fff6dc',.11,.29,emission='daac63')
    shade.lathe(reflector,(0,0,0),[(1.1,4.1),(2.07,4.01),(3.06,3.55),(4.1,2.57),
                (4.74,1.57),(5.04,.67),(5.12,.28),(5.18,.08)],64,smooth=True)
    ring(shade,m('gold_edge'),(0,.087,0),5.226,.102,count=88,k=8)
    ring(shade,m('honey'),(0,4.29,0),2.04,.054,count=48)
    shade.cyl(m('cut'),(0,6.06,0),1.759,3.22,48,.09)
    shade.cyl(yellow,(0,4.8,0),1.91,.74,48,.09)
    shade.cyl(yellow,(0,7.6,0),1.9,.8,48,.105)
    shade.cyl(m('coil'),(0,8.16,0),.82,.42,32,.07)
    for i in range(12):
        shade.lathe(yellow,(0,0,0),[(1.75,5.04),(1.91,5.1),(1.91,7.35),(1.75,7.38)],
                    count=6,start=i*pi/6,angle=pi*.118)
    # The open lamp has its own softly glowing bulb.
    lit=m.material("Opal 2700 K","fff3d6",.0,.35,emission="ffe2a1")
    shade.lathe(lit,(0,0,0),[(0,-.31),(.47,-.23),(.88,-.04),(1.18,.31),
                (1.34,.78),(1.31,1.48),(1.21,1.77),(.82,2.42),(.65,3.6)],40,smooth=True)
    # Parallel linkage. The offset rods, clips, pivot bolts, extension springs
    # and power lead all run between the actual centres of the three joints.
    joints=np.array([[0,2.69,-.37],[-3.18,10.84,-2.3],bell_at+axis*6.34])
    for i in range(2):
        a,b=joints[i],joints[i+1]
        vec=unit(b-a)
        u=unit(np.cross(vec,Z))
        side=unit(np.cross(u,vec))
        local=np.array([u,vec,side]).T
        for sign in (-1,1):
            g=p.sub((a+b)*.5+u*sign*.63,local)
            g.box(yellow,(0,0,0),(.46,np.linalg.norm(b-a)+.41,.76),.09)
            g.box(m('honey'),(0,0,-.355),(.22,np.linalg.norm(b-a)-.09,.061),.016)
        for d in (.1,.9):
            pivot=a+(b-a)*d
            p.rod(m('steel_dark'),pivot-u*.78+Z*.42,pivot+u*.78+Z*.42,.1,10)
        lo=a+(b-a)*.18+Z*.49+u*.58
        hi=a+(b-a)*.77+Z*.49-u*.64
        for t in (.0,.97):
            centre=lo+(hi-lo)*t
            p.rod(m('steel'),centre-.1*Z,centre+.18*Z,.127,12,.02)
        p.rod(m('steel_dark'),lo,hi,.093,10)
        coil(p,m('nickel'),lo+(hi-lo)*.1,hi-(hi-lo)*.1,.177,.056,24,12)
    for i,pivot in enumerate(joints):
        p.cyl(yellow,pivot,.9 if i<2 else .72,1.07,28,.064,FRONT)
        for sign in (-1,1):
            p.cyl(m('ebony'),pivot+Z*.58*sign,.546,.19,24,.03,FRONT)
            p.cyl(m('brass'),pivot+Z*.69*sign,.36,.18,6,.021,FRONT)
        screw(p,pivot+Z*.78,.22,FRONT,angle=.24+i*.6)
    p.cable(m('coil'),bend([(.36,1.83,-.82),(.89,3.2,-1.1),(-2.34,10.22,-2.9),
        (-2.48,11.68,-2.28),joints[2]+[-1.5,.12,-.86],bell_at+axis*8.88,bell_at+axis*8.05]),.155,8)
    m.finish(p)
    m.write("lamp")


def solder_spool(p,x=0,z=0,r=2.13,h=4.02,green=False):
    g=p.sub((x,0,z));m=g.file
    plastic=m('juniper' if green else 'abs')
    g.cyl(m('steel_dark'),(0,h*.5,0),.95,h,32,.06,inner=.71)
    g.cyl(m('steel'),(0,h*.5,0),r-.45,h-.3,40,.06,inner=.91)
    for y in [.155,h-.155]:
        g.cyl(plastic,(0,y,0),r,.285,48,.058,inner=.8)
    ring(g,m('honey' if not green else 'mint'),(0,h,.0),r*.86,.019,count=44,k=5)
    ring(g,m('brass_dark'),(0,h,.0),r*.61,.018,count=40,k=5)
    for i in range(8):
        a=2*pi*i/8
        g.cyl(m('cut'),(r*.735*cos(a),h-.003,r*.735*sin(a)),.065,.032,8)
    coil(g,m('bright'),(0,.38,0),(0,h-.37,0),[r-.41,r-.38,r-.416,r-.37],.101,
         max(5,round((h-.7)/.195)),30,6)
    g.cable(m('nickel'),bend([(r-.39,.61,0),(r-.41,.51,1.08),(r-.92,.344,1.87),
            (.18,.16,2.43),(-1.6,.12,2.13),(-1.92,.19,2.24)]),.077,6)


def rosin(p,x,z,r,height):
    m=p.file
    g=p.sub((x,0,z))
    g.cyl(m('brass'),(0,height*.5,0),r,height,40,.075,inner=r-.119)
    g.cyl(m('brass_dark'),(0,.1,0),r-.04,.19,40,.05)
    ring(g,m('brass_edge'),(0,height-.08,0),r-.035,.05,count=46)
    for i in range(2): ring(g,m('brass_dark'),(0,height-.18-i*.12,0),r,.03,count=36,k=5)
    # Cast amber rosin with small, irregular, light-catching flakes.
    resin=m.material("Gum rosin","c87812",.16,.24)
    gold=m.material("Colophony fracture","eea626",.22,.19)
    g.cyl(resin,(0,height*.46,0),r-.11,height*.79,40,.05)
    rand=random.Random(421)
    for i in range(55):
        a=rand.uniform(0,2*pi)
        radial=(r-.36)*sqrt(rand.random())
        s=rand.uniform(.072,.24)
        g.box(gold if i%5==0 else resin,(radial*cos(a),height*.85,radial*sin(a)),
              (s*1.37,s*.93,s),.018,ry(a)@rz(rand.uniform(-.9,.9))@rx(.3))


def solder():
    m=Craft()
    p=m.mesh("Wire and rosin")
    solder_spool(p)
    rosin(p,4.52,.81,1.95,1.38)
    # Tin lid resting next to the jar with a pad-printed maker's label.
    g=p.sub((4.63,0,-3.39),ry(-.28))
    g.cyl(m('brass'),(0,.31,0),2.02,.55,48,.074)
    for i in range(3):ring(g,m('brass_edge'),(0,.13+i*.1,0),2.022,.015,count=46,k=4)
    im=Image.new("RGB",(256,256),"#ac6023")
    d=ImageDraw.Draw(im)
    for inset,width in [(12,4),(22,1),(104,2)]:
        d.ellipse((inset,inset,256-inset,256-inset),outline="#f7daa4",width=width)
    d.rectangle((25,93,231,163),fill="#ac6023")
    d.text((128,128),"FLUX",font=font(63,'arialbd'),fill="#f9e0a6",anchor='mm')
    d.text((128,71),"R O S I N",font=font(18),fill="#f9e0a6",anchor='mm')
    d.text((128,178),"A  •  30 g",font=font(16),fill="#f9e0a6",anchor='mm')
    ink=m.material("Rosin label","ffffff",.13,.54,albedo=im)
    g.extrude(m('letter'),circle(0,0,1.73,46),.581,.604,top=ink,uv=lambda v:plane_uv(v,3.46,3.46))
    m.finish(p)
    m.write("solder")


def loupe():
    """Third hand with removable spring clips and a convex coated glass element."""
    m=Craft()
    p=m.mesh("Helping hand")
    p.cyl(m('ebony'),(0,.158,0),2.86,.316,48,.062)
    p.lathe(m('brass'),(0,0,0),[(2.84,.21),(2.9,.28),(2.87,.79),(2.76,.93),
          (2.5,1.03),(1.68,1.13),(.81,1.19),(.77,1.29),(.74,1.52),(.44,1.57),(0,1.57)],48,smooth=True)
    ring(p,m('brass_edge'),(0,.8,0),2.81,.027,count=48)
    p.cyl(m('brass_dark'),(0,2.8,0),.29,2.94,24,.021)
    for y in (1.49,2.1,3.67):
        p.cyl(m('brass'),(0,y,0),.51,.28,18,.047)
    p.rod(m('brass'),(-4.94,3.89,0),(3.71,3.89,0),.207,16)
    pts=[(-4.46,3.89,0),(-4.43,5.32,0),(-3.83,6.3,.34)]
    for a,b in zip(pts[:-1],pts[1:]):
        p.rod(m('brass'),a,b,.249,14)
    p.rod(m('brass'),pts[-1],(-2.59,6.66,.47),.24,14)
    for j,at in enumerate([(0,3.89,0),(3.26,3.89,0),*pts]):
        g=p.sub(at,rz(.17*j))
        g.lathe(m('brass'),(0,0,0),[(0,-.53),(.28,-.46),(.46,-.31),(.55,0),
                (.46,.32),(.28,.44),(0,.53)],20,smooth=True)
        for s in (-1,1):
            g.cyl(m('brass_dark'),(0,0,.49*s),.319,.25,20,.033,FRONT)
            g.cyl(m('brass'),(0,0,.645*s),.272,.135,6,.051,FRONT)
        screw(g,(0,0,.707),.16,FRONT,angle=j*.71)
    # Spring clip with opposed stamped jaws.
    clip=p.sub((3.26,3.91,0),rx(1.15)@ry(.42))
    clip.cyl(m('steel_dark'),(0,-.66,0),.188,1.42,16,.027)
    for s in (-1,1):
        g=clip.sub((0,-1.27,.105*s),rx(-.16*s))
        g.box(m('nickel'),(0,-.57,0),(.49,1.55,.119),.047)
        g.box(m('steel_dark'),(0,-1.33,.073*s),(.45,.26,.16),.034)
        g.box(m('grip'),(0,.65,.026*s),(.65,1.12,.28),.095)
    clip.cyl(m('brass'),(0,-1.44,0),.22,.82,12,.05,AXLE)
    lens=p.sub((-.24,7.69,1.49),rx(.18)@rz(.15))
    lens.lathe(m('brass'),(0,0,0),[(3.52,-.32),(3.64,-.32),(3.74,-.23),
               (3.74,.153),(3.69,.28),(3.58,.33),(3.41,.32),(3.32,.19),(3.34,-.27),(3.52,-.32)],68,smooth=True)
    ring(lens,m('brass_edge'),(0,.3,0),3.54,.048,count=72)
    ring(lens,m('brass_dark'),(0,.2,0),3.38,.062,count=72)
    # Fresnel, transparency and highlights are provided by a small Godot
    # surface override in furniture.gd. Opaque fallback for the garage.
    glass=m.material("OpticalGlass","6c8382",.56,.16)
    lens.lathe(glass,(0,0,0),[(0,-.51),(1.4,-.48),(2.9,-.31),(3.4,-.14),
            (3.4,.17),(3.12,.28),(2.85,.38),(2.32,.52),(1.63,.66),(.86,.73),(0,.76)],64,smooth=True)
    m.finish(p)
    m.write("loupe")


def iron():
    m=Craft()
    p=m.mesh("Iron stand")
    g=p.sub((0,0,0),ry(-.122))
    # A folded sheet stand with inclined rear panel and recessed sponge cup.
    base=g.sub((0,0,0),rz(-pi/2))
    profile=[(-.29,-5.62),(-.16,-5.56),(-.12,5.53),(-.26,5.68),
             (-1.31,5.68),(-1.48,5.51),(-1.48,.29),(-1.56,-.11),
             (-3.02,-3.8),(-3.06,-5.38),(-2.96,-5.58)]
    base.extrude(m('black_metal'),profile,-3.56,3.56)
    for side in (-1,1):
        for z in (-4.71,4.6):
            g.cyl(m('coil'),(side*2.93,.17,z),.47,.34,16,.046)
        g.box(m('steel_dark'),(side*3.47,1.5,2.92),(.21,.23,5.52),.069)
        g.rod(m('steel_dark'),(side*3.47,1.51,.26),(side*3.47,3.081,-3.8),.112)
        g.box(m('steel_dark'),(side*3.47,3.061,-4.61),(.22,.22,1.84),.064)
        screw(g,(side*2.9,1.509,.61),.145,angle=.31)
    g.box(m('black'),(0,.53,5.63),(6.74,.42,.131),.062)
    g.box(m('grip'),(0,.917,5.69),(2.59,.49,.16),.063)
    for k in (-1,1):screw(g,(1.1*k,.93,5.79),.139,FRONT)
    rim(g.sub((0,1.5,2.87)),m('black_metal'),6.4,4.66,.42,
        [(0,-.16),(.01,.47),(.06,.54),(.19,.54),(.24,.48),(.29,0)])
    cabochon(g,m('sponge'),(0,1.967,2.83),(5.71,.87,3.82),.27,.1)
    rand=random.Random(94)
    for j in range(62):
        # A few burnt specks on the wetted sponge.
        x,z=rand.gauss(0,.69),rand.gauss(2.73,.53)
        r=rand.triangular(.022,.156,.027)
        g.cyl(m('honey' if j%4 else 'oxide'),(x,2.4,z),r,.016,6)
    g.box(m('black_metal'),(0,3.08,-4.65),(6.67,.32,1.91),.101)
    for x in (-2.76,2.76):screw(g,(x,3.26,-4.6),.17)
    # Hardwood handle resting in a real steel helix.
    direction=unit([.414,.916,.11])
    shaft=g.sub((-.65,2.61,-3.12),align_y(direction))
    shaft.cyl(m('cut'),(0,.73,0),1.87,.97,36,.093)
    shaft.cyl(m('black_metal'),(0,1.19,0),1.67,.29,36,.079,inner=1.07)
    shaft.cyl(m('steel'),(0,1.24,0),1.56,.114,36,.021,inner=1.36)
    coil(shaft,m('bright'),(0,1.43,0),(0,7.01,0),[1.48,1.39,1.46,1.61],.118,8.48,32,7)
    ring(shaft,m('nickel'),(0,7.01,0),1.61,.121,count=38)
    shaft.lathe(m('steel'),(0,0,0),[(.19,.25),(.27,1.21),(.5,1.62),(.53,4.93),
         (.62,5.03),(.64,5.62),(.76,5.88),(.78,6.05),(.7,6.23)],24,smooth=True)
    for i in range(6):
        vent=shaft.sub((0,0,0),ry(i*pi/3))
        for y in (2.67,3.17,3.67):
            vent.cyl(m('cut'),(0,y,.528),.113,.028,10,0,FRONT)
    shaft.cyl(m('black_metal'),(0,6.28,0),.92,.63,28,.091)
    shaft.cyl(m('black'),(0,6.88,0),1.135,.82,28,.121)
    shaft.cyl(m('ebony'),(0,7.35,0),1.45,.29,32,.092)
    ring(shaft,m('brass_edge'),(0,7.56,0),1.08,.064,count=36)
    wood=m.material("Turned hardwood","ffffff",.04,.47,**finish('fiber','handle','b8682c'))
    m.uv_scale[wood]=4.1
    shaft.lathe(wood,(0,0,0),[(.89,7.36),(1.08,7.51),(1.11,7.89),(1,8.14),(.87,8.63),
         (.84,9.26),(.96,10.8),(.99,11.9),(.96,12.33),(.78,13.15),(.66,13.29),(0,13.34)],36,smooth=True)
    shaft.cyl(m('brass'),(0,13.26,0),.71,.21,24,.056)
    shaft.lathe(m('coil'),(0,0,0),[(.62,13.31),(.66,13.41),(.59,13.65),(.39,14.22),(.29,14.51)],24)
    for i in range(6):
        ring(shaft,m('black'),(0,13.47+i*.16,0),.593-i*.046,.037,count=24,k=5)
    origin=np.array([-.65,2.61,-3.12])+direction*14.42
    cable=bend([origin,origin+direction*.7,(6.19,16.87,-1.15),(7.39,16.31,-.73),
             (7.81,11.19,.41),(7.57,3.01,1.25),(6.08,.29,-1.92),
             (4.89,.19,-6.76),(6.47,.18,-11.76),(5.53,.39,-19.8)],9)
    g.cable(m('coil'),cable,.184,10)
    m.finish(p)
    m.write("iron")


# Meter origin and tilt repeated exactly by the dynamic Label3D in furniture.gd.
METER_CENTER = (0,4.90,.43)
METER_ANGLE = 57


def printed_dial():
    w,h=640,1000
    image=Image.new('RGB',(w,h),'#282727')
    d=ImageDraw.Draw(image)
    gold='#ffc65d'; ivory='#fff0d7'
    def word(x,z,s,color=ivory,size=28):
        d.text((320+100*x,500+100*z),s,font=font(size,'arialbd'),anchor='mm',fill=color)
    def stroke(x,z,x1,z1,color=ivory,width=3):
        d.line([320+x*100,500+100*z,320+x1*100,500+100*z1],fill=color,width=width)
    word(-1.88,-4.55,"ARC",gold,35)
    word(.94,-4.55,"DM-220     DIGITAL",ivory,22)
    for i,txt in enumerate(("HOLD","RANGE","MAX", "LIGHT")):
        word((i-1.5)*1.43,-1.52,txt,gold if i==3 else ivory,21)
    x,z=0,1.38
    for i,txt in enumerate(("OFF","DC V","V~","mV","Ω","kΩ","MΩ","Hz","°C","hFE","mA","A")):
        a=radians(-154+i*18.7)
        c=gold if i in [1,2,3,8] else ivory
        word(2.23*cos(a),z+2*sin(a),txt,c,25)
        stroke(1.68*cos(a),z+1.68*sin(a),1.83*cos(a),z+1.83*sin(a),c,5)
    for x,txt in [(-1.98,"10A"),(0,"COM"),(1.98,"VΩ")]:
        word(x,3.24,txt,gold if x>0 else ivory,25)
        stroke(x-.37,3.43,x+.37,3.43,gold if x>0 else ivory,3)
    word(-.99,4.67,"FUSED",ivory,16)
    word(.99,4.67,"CAT II",ivory,16)
    a=np.array(image,dtype='f4')
    a+=noise(image.size,(640,1000),17)[:,:,None]*4
    return png(a)


def meter():
    m=Craft()
    p=m.mesh("Digital meter")
    # Impact jacket, back-shell seam, printed fascia and folding kickstand.
    g=p.sub(METER_CENTER,rx(radians(METER_ANGLE)))
    cabochon(g,m('saffron'),(0,0,0),(7.55,1.86,10.69),.72,.212,steps=8)
    cabochon(g,m('black'),(0,-.98,0),(6.46,.24,9.5),.52,.089)
    cabochon(g,m('honey'),(0,.916,0),(6.83,.186,10.16),.58,.08)
    front=m.material("DM-220 dial","ffffff",.04,.49,albedo=printed_dial())
    cabochon(g,m('ebony'),(0,.965,0),(6.56,.26,10.055),.481,.104,cap=front)
    for sign in (-1,1):
        for i in range(8):
            g.box(m('gold_edge'),(3.72*sign,0,i*.357-.36),(.17,1.18,.172),.067)
    # Recessed display with a lightly tinted window. Digits are assigned by the live bench.
    cabochon(g,m('steel_dark'),(0,1.134,-3.07),(5.99,.175,2.59),.202,.07)
    cabochon(g,m('cut'),(0,1.219,-3.07),(5.66,.116,2.285),.167,.05)
    lcd=Image.new("RGB",(512,192),"#c5c89f")
    d=ImageDraw.Draw(lcd)
    d.text((29,25),"DC",font=font(26),fill='#333c2e')
    d.line((32,57,54,57),fill="#333c2e",width=3)
    d.text((460,104),"V",font=font(48),anchor="mm",fill="#333c2e")
    d.rectangle((439,23,476,42),outline="#414e3b",width=2)
    for i in range(4):
        d.rectangle((443+i*8,27,448+i*8,38),fill="#414e3b")
    d.rectangle((477,28,481,36),fill="#414e3b")
    for j in range(42):
        d.line((28+j*11,170,28+j*11,170-(8 if j%5 else 13)),fill="#414e3b",width=3)
    a=np.array(lcd,dtype='f4')
    a-=np.exp(np.linspace(-.01,-9,192))[:,None,None]*44
    face=m.material("LCD polarizer","ffffff",.03,.39,albedo=png(a),emission="464936")
    cabochon(g,m('black'),(0,1.287,-3.07),(5.458,.044,2.093),.069,.016,cap=face)
    for j in range(4):
        x=(j-1.5)*1.43
        cabochon(g,m('cut'),(x,1.135,-1.097),(.99,.187,.419),.19,.055)
        cabochon(g,m('brass' if j==3 else 'steel_dark'),(x,1.244,-1.097),(.73,.179,.329),.127,.049)
    selector=g.sub((0,1.128,1.38),ry(.67))
    selector.cyl(m('cut'),(0,0,0),1.669,.21,48,.04)
    selector.cyl(m('black_metal'),(0,.19,0),1.578,.358,40,.096)
    for j in range(29):
        r=selector.sub((0,0,0),ry(j*2*pi/29))
        r.box(m('grip'),(1.554,.192,0),(.071,.215,.164),.038)
    cabochon(selector,m('grip'),(0,.54,0),(.721,.56,3),.295,.105)
    cabochon(selector,m('gold_edge'),(0,.83,-1.109),(.292,.051,.51),.105,.025)
    # Shrouded sockets and cable ends.
    for x in (-1.96,0,1.96):
        at=g.sub((x,1.172,4.03))
        at.cyl(m('steel_dark'),(0,0,0),.548,.176,26,.042)
        at.cyl(m('cut'),(0,.064,0),.446,.143,24,.039)
        if x<0:
            at.cyl(m('nickel'),(0,.125,0),.291,.079,20,.019,inner=.216)
            continue
        sleeve=m('red' if x>0 else 'coil')
        at.lathe(sleeve,(0,0,0),[(.32,.108),(.437,.16),(.437,.739),(.391,.899),
                 (.217,1.013),(.18,1.018)],24,smooth=True)
        at.cyl(sleeve,(0,.798,.304),.274,.794,20,.057,FRONT)
        for i in range(5):
            at.cyl(sleeve,(0,.798,.716+i*.111),.23-i*.019,.081,14,.015,FRONT)
        start=np.array(METER_CENTER)+g.R@[x,1.97,5.18]
        path=[start,start+[.14,-.573,.399],start+[.41,-1.173,.627],
             (x+1.27,.31,5.37),(x+3.58,.201,5.28),(6.29+x*.7,.203,4.419),
             (7.08+x*.56,.223,2.94),(6.44+x*.56,.174,2.02),
             (4.23+x*.51,.187,2.76),(4.36+x*.64,.211,4.238),
             (6.2+x*.72,.422,4.67),(7.32+x*.69,.274,3.78),
             (7.29+x*.71,.194,.18),(6.62+x*.66,.211,-2.13),
             (4.32+x*.49,.322,-3.32),(2.68+x*.49,.433,-3.99)]
        # The red lead rides over the black loop at the crossing.
        if x>0:
            path=[q if i<2 or i>12 else np.asarray(q)+[0,.26,0] for i,q in enumerate(path)]
        p.cable(sleeve,bend(path,7),.12,8)
    # Hinged kickstand from the back panel to the worktop.
    hinge=np.array(METER_CENTER)+g.R@[0,-1.12,-.41]
    foot=np.array([0,.176,-4.39])
    dy=hinge-foot
    for s in (-1,1):
        p.box(m('black_metal'),(hinge+foot)*.5+X*2.221*s,(.45,np.linalg.norm(dy),.255),.061,align_y(dy))
        p.cyl(m('steel_dark'),hinge+X*2.211*s,.308,.643,18,.043,AXLE)
    p.box(m('black'),foot,(4.887,.35,.39),.066)
    m.finish(p)
    m.write("meter")

