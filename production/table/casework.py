"""Oak slab, enamel casework, wall and floor around the repair station."""
from tablelib import *


def tiles(im,size):
    layer=Image.new(im.mode,size)
    for y in range(0,size[1],im.height):
        for x in range(0,size[0],im.width): layer.paste(im,(x,y))
    return layer


def oak_finish(face=False):
    # Top UVs cover X -64..64, Z -29..15. The front edge is a separate
    # end-grain abrasion treatment. Source map is a CC0 fine oak scan.
    size=(2560,96 if face else 880)
    w,h=size
    rnd=random.Random(1251 if face else 354)
    grain=tiles(scan('Wood066','Color'),size)
    if face:
        grain=tiles(scan('Wood066','Color').crop((0,600,1024,696)),size)
    scratches=streaks(Image.new('L',size),520 if face else 3200,
                       339,[5,6,8,9,13,18,26],(4,112))
    dents=Image.new('L',size)
    smudges=Image.new('L',size)
    dent=ImageDraw.Draw(dents)
    mark=ImageDraw.Draw(smudges)
    for i in range(600 if face else 380):
        x=rnd.randrange(w)
        y=rnd.choice([rnd.randrange(12),rnd.randrange(h-18,h)]) if i%3 else rnd.randrange(h)
        dx=rnd.triangular(1,36,2)
        dy=rnd.triangular(1,11,1)
        dent.ellipse((x,y,x+dx,y+dy),fill=rnd.randrange(36,224))
    if face:
        # Patchy lacquer worn off by wrist contact.
        for _ in range(43):
            x=rnd.randrange(w)
            dx=rnd.randint(30,200)
            mark.ellipse((x,rnd.randint(-15,4),x+dx,rnd.randint(4,17)),fill=rnd.randrange(18,111))
    else:
        for cx,cy in [(2048,672),(532,442),(910,144),(2128,458)]:
            for r in [67,72,76]:
                mark.arc((cx-r,cy-r,cx+r,cy+r),rnd.randrange(20,120),rnd.randrange(220,360),fill=56,width=3)
        for x in [296,453,1206,1805,2114]:
            for i in range(9):
                y=835+rnd.randrange(42)
                u=x+rnd.randrange(48)
                mark.ellipse((u,y,u+rnd.randint(6,28),y+rnd.randint(1,7)),fill=rnd.randint(30,91))
    # Warm asymmetrical amber streaks that follow the grain of the wood.
    scatter=noise(size,(119,max(7,int(h*.83))),337)
    falloff=noise(size,(14,12 if face else 53),113)
    pits=np.asarray(dents,dtype='f4')*np.clip(1.-scatter*.69,0,1.28)
    mask=np.asarray(smudges.filter(ImageFilter.GaussianBlur(1.7)),dtype='f4')
    if not face:
        ao=Image.new('L',size)
        g=ImageDraw.Draw(ao)
        def mapped(x,z,width,depth):
            return ((64+x-width*.5)*20,(29+z-depth*.5)*20,(64+x+width*.5)*20,(29+z+depth*.5)*20)
        for x,z,r in [(-36.8,-7.15,5.29),(-7,-18.7,2.84),(2.6,-18.3,2.16),(7.12,-17.49,1.94),
                      (7.23,-21.69,2.03)]:
            g.ellipse(mapped(x,z,r*2,r*2),fill=225)
        for x,z,width,depth,rad in [(0,-.5,61.34,27.22,12),(-19,-15.93,7.51,1.59,4),
                                    (-19,-22.6,5.7,1.51,6),(35.8,-10.3,7.42,11.21,8),
                                    (14.327,-19.726,9.35,8.17,12),
                                    (0,-28,128,2.7,0),(-51.25,-19.08,12.51,11.25,9)]:
            g.rounded_rectangle(mapped(x,z,width,depth),radius=rad,fill=249)
        shade=1-np.asarray(ao.filter(ImageFilter.GaussianBlur(5)),dtype='f4')*.0019
        shade-=np.asarray(ao.filter(ImageFilter.GaussianBlur(20)),dtype='f4')*.0013
        # Variation in the old finish, with a brighter strip where the
        # task lamp washes the left edge of the work surface.
        z,x=np.ogrid[0:h,0:w]
        shade+=(np.exp(-((x-630)/235.)**2-((z-674)/344.)**2)*.121).astype('f4')
        pane=np.clip(.7*np.sin((x-z*.621)/24.3)+.69,0,1)
        pane*=np.exp(-((x-457)/163.)**2-((z-676)/362.)**2)
        shade+=(pane*.179).astype('f4')
    else:
        shade=np.linspace(.99,.77,h)[:,None]
    source=np.asarray(grain,dtype='f4')
    variation=scatter*4+falloff*7+np.asarray(scratches,dtype='f4')-.392*pits
    for i,(gain,lift) in enumerate([(1.16,42),(1.09,32),(1.02,24)]):
        change=(source[:,:,i]*gain+lift+variation-mask*.49)*shade
        source[:,:,i]=change
    base=png(source)
    del source
    rough=tiles(scan('Wood066','Roughness'),size)
    rough=np.asarray(rough,dtype='f4')*.55+26+mask*.54+pits*.31+falloff*8
    half=(w//2,h//2)
    normal=tiles(scan('Wood066','NormalGL'),size).resize(half)
    return dict(albedo=base,normal=normal,normal_scale=.625,
                orm=orm(rough).resize(half),quality=95)


def worn_finish(w,h):
    """Sprayed enamel over a scratched steel lip, with bare-metal edge chips."""
    size=(w,h)
    yy,xx=np.ogrid[:h,:w]
    edge=np.minimum(np.minimum(xx,w-xx),np.minimum(yy,h-yy))
    dust=noise(size,(w,h),23)
    orange=noise(size,(w//3,h//3),24)
    chips=noise(size,(w//9,max(2,h//9)),25)
    cloud=noise(size,(w//25,max(2,h//28)),26)
    cracks=np.asarray(streaks(Image.new('L',size),w//3,29,[2,3,6,11,33,51],(2,32)),dtype='f4')
    wear=orange*.44+dust*.287+cloud*.275+chips*.279+cracks*.017+np.maximum(0,1-edge/11)*1.48
    metal=np.clip((wear-1.88)*5.5,0,1)
    brush=np.clip((wear-1.50)*4,0,1)
    raw=dust*5+orange*2+cloud*3+chips*2+cracks
    base=raw[:,:,None]+np.array([31,64,55])
    base+=np.power(np.clip(1-edge/3,0,1),1.5)[:,:,None]*22
    base+=brush[:,:,None]*np.array([83,14,-13])+metal[:,:,None]*np.array([76,90,74])
    rough=134+cloud*15+chips*13+dust*9+brush*71-metal*106
    return dict(albedo=png(base),normal=relief(.123*dust+.092*orange-.58*metal-.18*brush),
                normal_scale=.58,orm=orm(rough,68+metal*172),quality=96)


def board_tile():
    size=(256,256)
    grain=noise(size,244,517)
    chips=noise(size,67,518)
    shadow=noise(size,18,516)
    y,x=np.mgrid[0:256,0:256]
    r=np.hypot(32-x%64,32-y%64)
    t=np.clip((r-8.37)/1.13,0,1)
    raw=(grain*9.4+chips*6.9+shadow*6)[:,:,None]+np.array([156,95,48])
    raw=raw*t[:,:,None]+np.array([34,24,21])*(1-t[:,:,None])
    raw+=np.clip(1-np.abs(r-10.72),0,1)[:,:,None]*41
    return dict(albedo=png(raw),normal=relief(2.58*t+.112*grain),normal_scale=.94,quality=95)


def schematic():
    # Fictional bench paperwork. Original line drawing uses the same four-boss
    # service geometry as the in-game ARC controller.
    w,h=768,416
    im=Image.new('RGB',(w,h),'#e5c492')
    pen=ImageDraw.Draw(im)
    tint='#403930'
    pen.rectangle((15,15,w-15,h-15),outline='#846950',width=2)
    pen.text((39,27),'A R C     /     R1    •    S E R V I C E',fill=tint,font=font(21))
    pen.text((559,360),'SIDE  B    01',fill=tint,font=font(19))
    def xy(x,z):
        return round(384+x*33),round(196+z*31)
    half=[(0,-3.66),(4.81,-4.13),(5.66,-4.02),(6.71,-3.59),(7.25,-2.89),
          (8.12,.14),(8.31,2.33),(8.17,4.34),(7.69,5.03),(6.83,5.39),
          (5.94,4.92),(4.35,2.41),(3.86,2.24),(0,2.13)]
    for side in (-1,1):
        pen.line([xy(side*x,z) for x,z in half],fill=tint,width=4,joint='curve')
        for x,z in [(5.7,-2.96),(6.6,3.25)]:
            for r in (.16,.43):
                pen.ellipse((*xy(x*side-r,z-r),*xy(x*side+r,z+r)),outline=tint,width=3)
            pen.line([xy(x*side,z),xy(x*side,-5 if z<0 else 5.95)],fill=tint,width=1)
        pen.rectangle((*xy(4.16*side-.69,-2.39),*xy(4.16*side+.69,.75)),outline=tint,width=3)
    for box in [(-5.43,-3.2,5.43,1.39),(-2.75,-1.94,2.75,1.58),(2.98,-1.81,3.86,-1.09)]:
        pen.rectangle((*xy(*box[:2]),*xy(*box[2:])),outline=tint,width=3)
    for n in range(13):
        pen.line((xy(-1.62+n*.257,-2.33),xy(-1.62+n*.257,-3.04)),fill=tint,width=4)
    pen.line([xy(-8.67,-3.17),xy(8.66,-3.17)],fill=tint,width=1)
    pen.line([xy(-5.7,-4.7),xy(5.7,-4.7)],fill=tint,width=1)
    pen.text(xy(0,-.37),'3.7 V',fill=tint,font=font(22),anchor='mm')
    return png(np.asarray(im,dtype='f4')+noise(im.size,(w,h),25)[:,:,None]*4.5)


def pegboard(p):
    m=p.file
    wall=p.sub((0,-.3,-29.51))
    # Sealed overscan at the limits of the player's look controls.
    wall.box(m('case'),(0,7.,-1.82),(196,151,1.59))
    wall.box(m('cut'),(0,2.81,-.465),(136,6.88,.917))
    for sign in (-1,1):
        wall.box(m('case'),(66.9*sign,-1.35,25.062),(5.8,103,51.75),.16)
    for i in range(-18,19):
        wall.box(m('case'),(i*3.56,2.82,.09),(3.509,5.97,1.12),.093)
    wall.box(m('case'),(0,5.79,.29),(133,1.71,1.77),.177)
    wall.box(m('rim'),(0,6.31,.23),(133,.27,1.84),.068)
    wall.box(m('cut'),(0,23,-.24),(136,34,1.21))
    peg=m.material("Pegboard","ffffff",.023,.85,**board_tile())
    wall.plate(peg,(0,23,.387),136,34,FRONT,uv=[(0,0),(0,6.25),(25,6.25),(25,0)])
    wall.box(m('poplar'),(0,40.24,1.27),(136,2.18,3.26),.197)
    wall.box(m('case'),(0,41.84,.87),(136,2.03,2.41),.166)
    wall.box(m('black_metal'),(0,2.884,.615),(90.71,3.34,.657),.211)
    for i in range(-5,6):
        a=wall.sub((i*8.46,2.96,.829),FRONT)
        cabochon(a,m('abs'),(0,.194,0),(3.158,.564,2.396),.319,.098,steps=3)
        for sign in (-1,1):
            a.box(m('cut'),(.497*sign,.472,-.286),(.139,.022,.659),.008)
        a.cyl(m('cut'),(0,.483,.522),.177,.04,12)
        if i in (-5,5):
            a.cyl(m('black'),(0,.703,0),1.016,.632,18,.075)
            a.cyl(m('coil'),(0,1.402,0),.463,1.092,16,.123)
            a.cable(m('coil'),bend([(0,1.843,0),(.671,2.089,.264),(1.122,1.994,.852),
                                  (1.676,1.166,2.041),(1.276,.716,2.786)]),.178,7)
    for i in (-1,1):
        wall.box(m('case'),(44.28*i,2.921,.94),(1.317,3.406,.641),.131)
        screw(wall,(44.28*i,2.932,1.268),.141,FRONT)
    drawing=m.material("Wiring reference","ffffff",.02,.86,albedo=schematic())
    wall.plate(drawing,(-3.6,11.66,.569),15.46,8.403,FRONT@ry(-.009))
    for x in (-10.86,3.66):
        for y in (7.87,15.43):
            wall.cyl(m('brass'),(x,y,.61),.235,.361,14,.081,FRONT)
    # Folded mounting hooks and coiled cable.
    for j in range(4):
        ring(wall,m('coil'),(-18.99+j*.104,11.03,.66+j*.27),3.54-j*.134,.191,FRONT,42,8)
    wall.rod(m('nickel'),(-18.81,14.11,.41),(-18.81,14.11,2.11),.141)
    wall.rod(m('steel_dark'),(-18.81,14.11,2.09),(-18.81,14.64,2.17),.127)
    for i in range(7):
        x=15.1+i*3.16
        hanger=wall.sub((x,7.1+.28*(i%3),1.16),rz(.023*(i-3)))
        hanger.cyl(m('steel'),(0,3.27,0),.129,5.84,12,.027)
        hanger.cyl(m('steel_dark'),(0,.39,0),.097,.51,6,.014)
        hanger.cyl(m('black_metal' if i%2 else 'juniper'),(0,7.71,0),.518,4.99,18,.138)
        for y in [5.24,9.78]:
            hanger.cyl(m('brass'),(0,y,0),.566,.61,16,.058)
        hanger.rod(m('steel_dark'),(-.55,5.05,-.91),(-.55,5.05,.71),.094)
        hanger.rod(m('nickel'),(-.55,5.05,.69),(.55,5.05,.69),.094)
        hanger.rod(m('steel_dark'),(.55,5.05,-.91),(.55,5.05,.71),.094)


def cabinet_floor(p):
    m=p.file
    im=scan("Concrete034","Color").convert('L')
    shade=Image.new('L',im.size,154)
    d=ImageDraw.Draw(shade)
    # Afternoon window bands on the floor under the cabinet.
    for x in range(-800,1024,245):
        d.polygon([(x,0),(x+182,0),(x+974,1024),(x+792,1024)],fill=235)
    for y in range(-70,1024,460):
        d.polygon([(0,y),(0,y+58),(1024,y-190),(1024,y-248)],fill=154)
    shade=shade.filter(ImageFilter.GaussianBlur(11))
    floor=ImageChops.multiply(im,shade)
    base=Image.new('RGB',im.size)
    base.paste(Image.merge('RGB',(floor,floor.point(lambda x:x*.91),floor.point(lambda x:x*.78))))
    concrete=m.material("Workshop floor","ffffff",0,.85,albedo=base,
            normal=scan("Concrete034","NormalGL").resize((512,512)),normal_scale=.57)
    p.plate(concrete,(0,-48,34),310,234,uv=[(-1,-1),(-1,1.512),(2.33,1.512),(2.33,-1)])
    for x in (-40.12,39.9):
        p.box(m('steel_dark'),(x,-47.96,30),(.16,.04,202))
    for z in (21.36,85.27):
        p.box(m('steel_dark'),(0,-47.95,z),(231,.042,.16))


def cabinet():
    m=Craft()
    p=m.mesh("Oak worktop")
    wood=m.material("Oak slab","ffffff",.041,.79,**oak_finish())
    end=m.material("Oak nosing","ffffff",.04,.75,**oak_finish(face=True))
    oak=m.material("Oak edges","804220",.023,.52)
    # A rolled-over front edge and a separate grain map are important in the
    # low drawer view, where the edge of the wood catches the key light.
    p.box(oak,(0,-1.355,-7),(128,2.15,43.98),.158,ao=.75)
    p.plate(wood,(0,-.276,-7.05),127.71,43.817)
    profile=[(14.706,-.275,.0,-.003),(14.877,-.28,.026,.021),
             (14.975,-.36,.069,.234),(15.018,-.48,.117,.615),
             (15.018,-2.17,.853,1.54),(14.967,-2.321,.941,1.97),
             (14.824,-2.41,.99,2.63)]
    verts=[];norms=[];uv=[];colors=[];indices=[]
    for i,(z,y,v,a) in enumerate(profile):
        for x in (-63.87,63.87):
            verts.append((x,y,z))
            norms.append((0,cos(a),sin(a)))
            uv.append((.001 if x<0 else .999,v))
            colors.append(.63 if i==6 else .91 if i>3 else 1.)
        if i>0:
            v=2*i
            indices.extend([v-2,v-1,v,v,v-1,v+1])
    p.batch(end,verts,norms,indices,uv,colors)
    m.finish(p,samples=0)
    p=m.mesh("Cabinet")
    aged=m.material("Side panels","ffffff",.51,1.,**worn_finish(704,384))
    # The two upper drawer openings are real cavities and telescopic slides
    # rather than false fronts clipped through a closed cabinet.
    p.box(m('case'),(0,-27.94,-6.98),(126,30.91,41.16),.35)
    p.box(m('cut'),(0,-7.516,-12.077),(46,10.36,30.194),.073)
    for sign in (-1,1):
        side=sign*42.5
        p.box(m('case'),(side,-8,-6.96),(40.92,11.18,41.286),.17)
        p.box(m('black_metal'),(sign*21.77,-7.48,7.38),(.54,10.15,12.17),.07)
        p.box(m('case'),(sign*22.47,-22.95,13.84),(1.31,40.87,.96),.127)
        p.box(m('case'),(sign*60.92,-22.95,13.84),(1.87,40.87,.96),.15)
        for x in [sign*22.42,sign*60.87]:
            for y in [-3.37,-11.29,-38.6]:
                screw(p,(x,y,14.332),.184,FRONT,angle=.42)
        p.box(m('case'),(side,-45,0),(39,6.11,18.81),.15)
        g=p.sub((41.431*sign,-22.24,13.74),FRONT)
        cabochon(g,m('case'),(0,.19,0),(36.617,.656,39.312),.431,.187,cap=aged)
        # Stamped ventilation slots, not extra openable handles.
        for i in range(6):
            vent=p.sub((38.65*sign,-5.81-i*1.06,14.309),FRONT)
            vent.rounded(m('cut'),(0,0,0),(14.75,.15,.497),.211,steps=4)
            vent.rounded(m('rim'),(0,.076,-.159),(14.78,.228,.306),.138,steps=4)
        for i in range(2):
            p.box(m('steel_dark'),(21.371*sign,-4.62-i*5,9.93),(.42,1.84,8.21),.054)
    # Upper and lower lips. A recessed base makes the low angle feel grounded.
    p.box(m('cut'),(0,-2.46,13.663),(125.9,.24,.673),.041)
    p.box(m('case'),(0,-13.01,13.78),(43.67,.65,.801),.076)
    p.box(m('case'),(0,-43.13,13.489),(125.1,1.47,.741),.17)
    for i in range(2):
        cabinet=p.sub((0,-20.22-i*14.2,13.76),FRONT)
        cabochon(cabinet,m('case'),(0,.19,0),(43.28,.88,13.86),.47,.153,cap=aged)
        cabinet.box(m('brass_dark'),(0,.73,-3.8),(10.12,.17,1.72),.076)
        cabinet.box(m('brass'),(0,.99,-3.88),(9.51,.661,1.32),.115)
    m.finish(p,1.92,14)
    p=m.mesh("Back panel")
    pegboard(p)
    # Parts chest on the far return. Visible only at the wider framing.
    storage=p.sub((-51.25,-.28,-19.08))
    cabochon(storage,m('case'),(0,6.38,0),(12.51,12.76,11.25),.363,.128)
    for i in range(3):
        for j in range(4):
            g=storage.sub(((i-1)*4.001,1.81+2.972*j,5.49),FRONT)
            cabochon(g,m('black_metal'),(0,.364,0),(3.901,.681,2.914),.157,.065,steps=3)
            cabochon(g,m('steel_dark'),(0,.691,0),(3.49,.181,2.517),.151,.062,steps=3)
            g.box(m('paper'),(0,.818,-.378),(2.486,.062,.874),.028)
            g.box(m('steel'),(0,.966,.452),(2.521,.424,.369),.089)
    storage.box(m('case'),(0,12.784,.194),(12.752,.591,11.736),.126)
    storage.box(m('brass_dark'),(0,12.694,6.086),(12.761,.228,.226),.036)
    m.finish(p,.95,12)
    p=m.mesh("Concrete")
    cabinet_floor(p)
    m.finish(p,samples=0)
    m.write("casework")

