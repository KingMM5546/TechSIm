"""V03. A directly connected assembly room, plantings and packing furniture.
Moveable machinery uses machine.py. This module contains only static parts."""
from forge import *
from architecture import walls,wall

Z0,Z1=-3.18,-1.42
TOP=2.84

def portal(f):
    # Rebuild the one architectural group containing the east wall. Strip
    # the continuous east slab, plaster and trim, then join shorter sections.
    walls(f)
    f.regions=[g for g in f.regions if g.name!='Door jambs']
    original=next(g for g in f.regions if g.name=='Plaster and joinery')
    original.name='East opening'
    cuts=0
    for mat,(vs,ns,ts,uvs,cs,n) in original.groups.items():
        for i,v in enumerate(vs):
            if v[:,0].min()>5.36 and v[:,2].min()<-3.7 and v[:,2].max()>3.7 and v[:,1].min()<TOP:
                ts[i]=np.empty((0,3),dtype=np.int32)
                cuts+=1
    assert cuts>=4, 'The shell changed. Check the aperture against the starter room.'
    # Keep all vertices in actual triangles. Suppress fully cut faces.
    for key,batch in list(original.groups.items()):
        if sum(map(len,batch[2]))==0: del original.groups[key]
    for zlo,zhi in [(-4.51,Z0),(Z1,4.51)]:
        length=zhi-zlo
        center=(zhi+zlo)*.5
        frame=original.sub((5.50,0,center),ry(-pi/2))
        wall(frame,length,plaster('203d32'),False)
        frame.box(stone('927e5e'),(0,1.844,-.081),(length,3.732,.132))
        frame.skin(plaster('e0cba9'),(0,1.85,-.153),length,3.7,rx(-pi/2),.124)
        frame.box(paint(DEEP),(0,.09,-.172),(length,.18,.054),.006)
    p=original.sub((5.568,0,-2.30),ry(-pi/2))
    p.box(paint('203d32'),(0,3.271,0),(1.772,.868,.161),.004)
    p.box(oak(),(0,TOP+.057,0),(2.049,.136,.317),.006)
    p.box(metal('323539'),(0,TOP-.018,0),(1.84,.074,.259),.003)
    for s in (-1.,1.):
        p.box(grain('d9b8a3'),(s*.946,1.424,0),(.135,2.849,.341),.004)
        p.box(metal('25302d'),(s*.891,1.39,0),(.068,2.77,.274),.004)
        p.box(brass('997849'),(s*.932,.168,0),(.176,.336,.349),.006)
        for t in (-1.,1.):
            for y in [.17,1.249,2.517,2.899]:
                p.screw((s*.944,y,.176*t),.013,metal(),rx(t*pi/2))
            p.box(brass(),(s*.888,1.537,t*.174),(.014,2.38,.008),.002)
    p.box(metal('8f8a76'),(0,.003,0),(1.751,.006,.487),.002)
    for i in range(4):p.box(brass(),(0,.006,(i-1.5)*.12),(1.67,.002,.011))
    sign(p,(0,3.127,.153),1.454,.237,'STUDIO',GREEN,PAPER,'GILB____')
    sign(p.sub((0,0,0),ry(pi)),(0,3.127,.153),1.454,.237,'GARAGE',RUST,PAPER,'GILB____')
    # Preserve the contact of the old work wall furniture with the new section.
    for xyz,size in [((.64,.449,-3.9),(3.15,.91,1.01)),((4.96,.467,1.045),(.923,.912,2.83)),
                     ((-2.45,1.18,-4.075),(2.45,2.38,.681)),((3.05,.391,-3.99),(1.24,.81,.814)),
                     ((3.81,.596,4.046),(2.66,1.138,.787)),((-.524,.512,4.04),(5.36,1.014,.798))]:
        f.proxy(xyz,size)

def roof(f):
    p=f.group('Studio shell')
    p.skin(('floor','ece2d5'),(9.614,.0,0),8.222,9.028,step=.092)
    p.box(stone('76634d'),(9.614,-.075,0),(8.222,.149,9.028))
    for z in [-2.78,.64,4.07]:
        p.box(stone('73604a'),(9.61,.0006,z),(8.22,.0011,.007))
        p.box(stone('f3e4ca'),(9.61,.0007,z+.006),(8.22,.0012,.004))
    for x in [7.67,11.07]:
        p.box(stone('786b5a'),(x,.0006,0),(.007,.0011,9.))
        p.box(stone('efe0ca'),(x+.006,.0007,0),(.004,.0012,9.))
    # Plaster, panelling and old timber continue into the new space.
    for s in [-1,1]:
        q=p.sub((9.667,0,s*4.497),ry(pi if s>0 else 0))
        wall(q,8.05,plaster('f1dfc2'))
        q.box(stone('a78256'),(0,1.84,-.075),(8.3,3.73,.137))
        q.box(oak('b38962'),(0,3.426,.072),(8.17,.279,.157),.009)
        for i in [-1,0,1]:
            q.box(grain('b28e69'),(3.913*i,1.858,.058),(.178,3.714,.15),.006)
            q.box(metal('353c38'),(3.913*i,.136,.068),(.189,.272,.154),.004)
        q.rod(metal('66584b'),(-3.94,3.176,.126),(3.94,3.176,.126),.016)
        for i in range(-3,4):
            q.box(brass('a18453'),(i*1.146,3.176,.082),(.044,.051,.123),.004)
    end=p.sub((13.70,0,0),ry(-pi/2))
    end.box(stone('a58e71'),(0,1.844,-.069),(9.19,3.738,.121))
    wall(end,9.03,plaster('366054'))
    for z in [-4.31,-2.28,.0,2.28,4.31]:
        end.box(grain('bf9770'),(z,1.851,.078),(.146,3.703,.179),.004)
        end.box(metal('334139'),(z,.128,.084),(.159,.256,.186),.004)
    p.box(oak('6f4938'),(9.673,3.793,0),(8.131,.174,9.13))
    p.skin(('boards','d8b69a'),(9.669,3.699,0),8.132,9.064,rx(pi),.194)
    for i in range(13):
        x=5.87+i*.636
        p.box(grain('d2a981'),(x,3.615,0),(.086,.174,9.03),.004)
    for z in [-4.287,-2.079,.131,2.341,4.286]:
        p.box(grain('d4a574'),(9.677,3.418,z),(8.176,.237,.157),.006,step=.55)
        for x in [5.87,9.686,13.46]:
            p.box(metal('27322f'),(x,3.415,z),(.117,.259,.171),.007)
            for t in (-1.,1.):
                for y in (3.349,3.487): p.screw((x,y,z+t*.084),.012,brass('967045'),rx(t*pi/2))
    # Recessed frosted daylight panels. Their cool diffused shade is independent
    # from the amber pendant lamps so one can read both ends of the room.
    sky=f.material('Frosted daylight','b7dce1',.1,.41,emission='c6e3e5')
    for x in [7.46,10.005,12.548]:
        for z in [-.989,1.239]:
            q=p.sub((x,3.527,z),rx(pi/2))
            q.box(metal('294438'),(0,0,0),(1.21,1.71,.082),.012)
            q.box(sky,(0,0,.047),(1.147,1.635,.014))
            q.frame(metal('30403e'),(0,0,.064),1.18,1.69,.049,.032)
            q.box(metal('344c47'),(0,0,.059),(.026,1.656,.023))
            for y in [-.284,.284]:
                q.box(metal('344c47'),(0,y,.059),(1.144,.027,.023))
    for x in (7.847,11.846):
        for z in (-2.079,2.341):
            q=p.sub((x,3.304,z))
            q.cyl(paint(DARK),(0,0,0),.082,.047,18,.007)
            q.cyl(brass(),(0,-.022,0),.052,.018,18,.003)
            q.cyl(cable(),(0,-.159,0),.009,.303,10)
            q.cyl(brass(),(0,-.291,0),.038,.089,16,.006)
            shade(q,(0,-.52,0),.215,.166,'214136')

def drafting_lamp(p):
    p.cyl(paint(GREEN),(0,.013,0),.134,.026,32,.006)
    p.cyl(brass(),(0,.029,0),.093,.012,32,.004)
    path=[(0,.055,0),(-.173,.451,-.101),(.228,.649,.007)]
    for pt in path:
        p.cyl(DEEP,pt,.031,.096,18,.003,FRONT)
        p.cyl(brass(),pt,.022,.111,18,.003,FRONT)
    for a,b in zip(path,path[1:]):
        for s in [-1,1]:
            p.rod(brass(),np.array(a)+[0,0,s*.026],np.array(b)+[0,0,s*.026],.012,10)
    p.cable(cable(),[(0,.031,-.039),(-.141,.114,-.056),(-.209,.429,-.109),(-.203,.51,-.109),(.091,.6,0),(.243,.639,0)],.006)
    q=p.sub(path[-1],rz(.36))
    q.cyl(brass('ad7d42'),(0,-.032,0),.024,.071,16,.003)
    shade(q,(0,-.151,0),.128,.096,'ed9f28')

def terminal(p):
    p.box(metal('acb5ac'),(0,.017,0),(.391,.028,.242),.012)
    p.box(metal('77827c'),(0,.234,-.091),(.117,.416,.046),.012)
    q=p.sub((0,.428,.013),rx(-.067))
    q.box('17292b',(0,0,0),(.927,.559,.065),.018)
    q.frame(paint('233631'),(0,0,.032),.919,.552,.022,.024)
    q.box(brass(),(0,-.256,.039),(.896,.011,.006))
    q.box(bulb(),(.392,-.268,.042),(.031,.004,.006))
    # The engineering dashboard is a procedural raster of an axonometric
    # chassis drawing and swatches, distinct from the playable configurator.
    im,d=ink((1024,568),'112e36')
    for x in range(4,1024,24): d.line((x,0,x,568),fill='#1d414a')
    for y in range(4,568,24): d.line((0,y,1024,y),fill='#1d414a')
    d.rectangle((0,0,1024,65),fill='#244953')
    line_text(d,(22,16,330,32),'CABINET   /   01','consolab','9ee0cf')
    line_text(d,(728,17,267,29),'COMPACT SERIES','consolab','ffcd6e')
    def v(x,y,z):
        return (round(308+190*x-194*z),round(411+64*x-276*y+75*z))
    for i in range(2):
        for j in range(2):
            for a,b in [((0,i,j),(1,i,j)),((i,0,j),(i,1,j)),((i,j,0),(i,j,1))]:
                d.line([v(*a),v(*b)],fill='#8ce3d6',width=4)
    for i in range(12):
        t=.053+.079*i
        d.line([v(t,.08,1),v(t,.9,1)],fill='#d4b170',width=4)
    for i in range(6):
        d.line([v(1,.35+i*.041,.21),v(1,.35+i*.041,.67)],fill='#76b2ad',width=3)
    d.line([v(1.02,.85,.77),(511,177),(551,177)],fill='#fed886',width=2)
    d.rectangle((566,104,984,519),fill='#16373e',outline='#3e6871',width=2)
    for i,(key,value) in enumerate([('CHASSIS','220'),('HEIGHT','340'),('DEPTH','360')]):
        y=141+62*i
        line_text(d,(589,y,152,26),key,'consolab','a8d7cd')
        line_text(d,(769,y,182,26),value+' MM','consolab','f2c76d')
        d.line((589,y+41,953,y+41),fill='#35565c')
    for i,tint in enumerate([GREEN,'d4913d','bd5833','d1d9c5','355671']):
        d.rounded_rectangle((591+75*i,401,652+75*i,462),radius=6,fill='#'+tint,outline='#93b5aa',width=2)
    panel=p.file.label('Chassis outline',im,.55,emission='447e81')
    q.plate(panel,(0,.006,.036),.873,.488,FRONT)
    keys=p.sub((-.031,.019,.307),rx(.091))
    keys.box(metal('b5b4a4'),(0,0,0),(.497,.029,.174),.011)
    keys.box(cable(),(0,.015,0),(.484,.012,.159),.005)
    for y in range(5):
        for x in range(15):
            if y==4 and x in range(5,10):continue
            tint=IVORY if x<13 else '788780'
            if [x,y] in [[0,0],[14,3]]:tint='d29337'
            keys.box(plastic(tint),((x-7+(2.5 if x==4 and y==4 else 0))*.031,.026,(y-2)*.029),(.182 if x==4 and y==4 else .027,.017,.026),.002)
    mouse=p.sub((.357,.012,.288),ry(-.19))
    mouse.bead(plastic(IVORY),(0,.012,0),.048,20,scale=(.88,.59,1.35))
    mouse.bead(cable(),(0,.037,-.015),.012,10,scale=(.5,.6,1.3))
    p.cable(cable(),[(-.051,.034,.253),(-.137,.011,.154),(-.32,.009,.086),(-.343,.009,-.154),(-.059,.023,-.289)],.006)

