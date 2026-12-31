"""Screen-printed mat, rolled steel parts trays and metric callouts."""
from tablelib import *

# Item origin is always a horizontal (X,Z) point in centimetres on the mat.
# The contact plane for every parked item is 0.58 cm above the mat.
TRAYS=(
    ('Housing',-18.50,.82,19.37,12.68,1.48),
    ('Logic',-23.0,-9.99,13.46,6.89,.94),
    ('Battery',-12.0,-9.99,8.15,6.89,.97),
    ('Motors',11.23,-9.86,8.40,6.41,.93),
    *((f'Fastener{i}',(i-1.5)*3.45,-9.4,3.29,4.19,.75) for i in range(4))
)
MAT_SIZE=(61,27)
Z0=-.5


def mat_texture(clean=False):
    # Grid rendered at 40 samples per cm. The scale matches the physical
    # repair layout including the four numbered positions in controller.gd.
    px=40
    w,d=MAT_SIZE
    w*=px;d*=px
    size=(w,d)
    tile=Image.new('RGB',size,'#1f4b43')
    pen=ImageDraw.Draw(tile)
    def pos(x,z):
        return round((x+30.5)*px),round((z+14)*px)
    def line(x,z,x1,z1,col='#719384',width=2):
        pen.line((*pos(x,z),*pos(x1,z1)),fill=col,width=width)
    def text(x,z,word,h,color='#a4b39a',bold=True):
        pen.text(pos(x,z),word,fill=color,anchor='mm',font=font(px*h,'consolab' if bold else 'consola'))
    def frame(x,z,w,d,r,outline='#719281',width=2,fill=None):
        pen.rounded_rectangle((*pos(x-w*.5,z-d*.5),*pos(x+w*.5,z+d*.5)),
                              radius=round(r*px),outline=outline,width=width,fill=fill)
    # Subtle screenprint variation. Scuffs are applied below the graphics.
    scratches=streaks(Image.new('L',size),1350,1287,[5,8,12,17,17,24,31],(7,198))
    n=np.asarray(scratches,dtype='f4')
    pixels=np.zeros((d,w),dtype='f4')
    pixels+=noise(size,(w,d),701)*4.6
    pixels+=noise(size,(300,160),702)*1.72
    pixels+=noise(size,(79,45),703)*1.83
    pixels+=noise(size,(15,7),704)*2.1
    # Aged calibration grid.
    major='#53796c';minor='#44675e'
    for x in range(-29,30):
        line(x,-13,x,12,major if x%5==0 else minor,width=2)
    for z in range(-12,12):
        line(-30,z,30,z,major if z%5==0 else minor,width=2)
    frame(0,-.5,60.04,25.04,.33,'#819d87',3)
    for x in range(-295,296):
        h=.11
        if x%5==0:h=.217
        if x%10==0:h=.37
        if x%50==0:h=.565
        line(x*.1,12,x*.1,12+h,'#9da88c',width=2 if x%5==0 else 1)
        line(x*.1,-13,x*.1,-13-h*.65,'#819786',width=2 if x%5==0 else 1)
    for i in range(-120,120):
        h=.3 if i%10==0 else .16 if i%5==0 else .09
        for s in (-1,1):
            line(30*s,i*.1,(30+h)*s,i*.1,'#9da88c',width=2 if i%5==0 else 1)
    for x in range(-25,26,5):
        frame(x,11.55,1.08,.62,.18,outline=None,fill='#24483e')
        text(x,11.55,f'{x+30:02}',.48)
    # Sparse fiducials are useful when zoomed in under the instrument.
    for x in (-10,0,10):
        for z in (-5,0,5):
            pen.ellipse((*pos(x-.098,z-.098),*pos(x+.098,z+.098)),fill='#7b9480')
            line(x-.31,z,x+.31,z)
            line(x,z-.31,x,z+.31)
    for i in range(0 if clean else 4):
        # Four open corner registrations for staging on the rubber surface.
        x=16.1+i*3.72
        for s in (-1,1):
            for t in (-1,1):
                u=x+1.57*s;v=.8+5.76*t
                line(u-.47*s,v,u,v,'#82a88f',3)
                line(u,v,u,v-.48*t,'#82a88f',3)
        frame(x,7.28,.94,.84,.26,outline='#638c77',fill='#1b443e')
        text(x,7.26,str(i+1),.683,'#b3bc9c')
        # Fastener markings use the same numbering as the rear case.
        x=(i-1.5)*3.45
        frame(x,-13.06,1.36,1.236,.38,outline='#cfbe8c',width=2,fill='#1a3b33')
        text(x,-13.096,str(i+1),1.105,'#f3dfae')
    for x,z,word in ([] if clean else [(-18.5,7.99,'H O U S I N G'),(21.68,8.3,'S T A G I N G')]):
        frame(x,z,6.24,.851,.21,outline=None,fill='#1f4b43')
        text(x,z,word,.617,'#aec0a6')
    frame(-23.8,10.48,10.76,.958,.231,'#73907c',2,'#1b4139')
    text(-23.8,10.44,'A R C   /   S E R V I C E',.533,'#acc0a1')
    frame(25.5,10.48,7.12,.958,.231,'#73907c',2,'#1b4139')
    text(25.5,10.45,'CM   1 : 1   600',.53,'#a1bb9d')
    # Slits, oxidation, tiny solder spits. Keep them away from the active PCB.
    rand=random.Random(9301)
    height=Image.new('L',size)
    marks=ImageDraw.Draw(height)
    for i in range(156):
        x=rand.uniform(-29.5,29.5)
        z=rand.uniform(-4.75,11.36)
        if abs(x)<7 and abs(z)<4:continue
        r=rand.triangular(.018,.11,.035)
        a,b=pos(x-r,z-r);c,e=pos(x+r,z+r)
        marks.ellipse((a,b,c,e),fill=rand.randint(32,138))
        pen.ellipse((a,b,c,e),outline='#4c6251',fill=rand.choice(['#2d493c','#263c34','#594f39','#17382f']))
    # Bake soft contact shadows around the stationary feet only. Dynamic
    # components and movable tools continue to use real direction lighting.
    occ=Image.new('L',size)
    aopen=ImageDraw.Draw(occ)
    if clean:
        base=np.asarray(tile,dtype='f4')+(pixels+.62*n)[:,:,None]
        return png(base).resize((1536,680))
    for label,x,z,width,depth,radius in TRAYS:
        aopen.rounded_rectangle((*pos(x-width*.5+.044,z-depth*.5+.05),
                                  *pos(x+width*.5-.041,z+depth*.5-.038)),
                                 radius=round(radius*px),fill=238)
    aopen.rounded_rectangle((*pos(20.43,-15),*pos(27.73,-6.83)),radius=33,fill=168)
    shadow=np.asarray(occ.filter(ImageFilter.GaussianBlur(10)),dtype='f4')*.00146
    shadow+=np.asarray(occ.filter(ImageFilter.GaussianBlur(30)),dtype='f4')*.00117
    hardness=np.array(height,dtype='f4')
    base=np.asarray(tile,dtype='f4')
    for i in range(3):
        base[:,:,i]=(base[:,:,i]+pixels+n*.735)*(1.-shadow)
    rock=Image.fromarray(np.clip(base,0,255).astype('u1'))
    del base
    rough=orm((191+pixels*3.5+n-hardness*.44))
    # Halve the normal resolution to keep the upload budget small.
    height=np.array(Image.fromarray(pixels-.4*n-hardness*.13).resize((w//2,d//2)),dtype='f4')
    return dict(albedo=rock,normal=relief(height,.067),
                orm=rough.resize((w//2,d//2)),normal_scale=.37,quality=96)


def pressed_pan(g,w,d,r,h=1.22,pad=.58,small=False,housing=False):
    m=g.file
    # Single-piece press with sloping wall, bead rolled to the outside, and
    # a matte backing. Contact heights cannot change between screw states.
    rim(g,m('steel'),w,d,r,[
        (.48,.045,.32),(.32,.052,.45),(.237,.133,.61),(.179,.255,.84),
        (.041,h-.204),(.008,h-.116),(0,h-.053),(.019,h-.019),
        (.054,h),(.114,h),(.144,h-.029),(.148,h-.078),
        (.173,h-.161),(.286,pad+.125,.78),(.356,pad+.046,.55),
        (.417,pad,.47),(.54,pad-.021,.42)],8)
    # Separate burnished highlight on the outermost roll.
    rim(g,m('bright'),w,d,r,[(.016,h-.026),(.021,h-.004),(.057,h+.004),(.095,h+.001)],8)
    cabochon(g,m('steel_dark'),(0,pad*.432,0),(w-.716,pad*.835,d-.716),
             r-.336,.083,steps=6)
    if housing:
        finish=m('felt')
    elif small:
        finish=m('pan')
    else:
        finish=m('pan')
    inset=.371
    rr=max(.12,r-inset)
    # A low-contrast darkened rim approximates the deep drawn transition.
    cabochon(g,finish,(0,pad-.086,0),(w-inset*2,.172,d-inset*2),rr,.044,steps=8)
    if housing:
        rim(g,m('steel_dark'),w-.96,d-.96,r-.48,
            [(0,pad-.038),(.041,pad+.006),(.13,pad+.005),(.171,pad-.03)],6)


def mat():
    m=Craft()
    p=m.mesh("Grid")
    top=m.material("Cutting mat","ffffff",.019,.91,**mat_texture())
    edge=m.material("Bonded rubber","143f34",.04,.723)
    cabochon(p,edge,(0,-.14,Z0),(61.141,.28,27.141),.657,.0705,steps=9,cap=top)
    # Bake the flat surface AO in its texture; per-vertex interpolation
    # across this single broad plane would introduce long artifacts.
    m.finish(p,samples=0)
    p=m.mesh("Trays")
    for label,x,z,w,d,r in TRAYS:
        g=p.sub((x,0,z))
        small=label.startswith("Fastener")
        pressed_pan(g,w,d,r,h=1.03 if small else 1.149 if label=='Housing' else 1.219,
                    small=small,housing=label=='Housing')
    # A divider stops the two parked motors from rolling together.
    sep=p.sub((11.046,0,-9.86))
    cabochon(sep,m("steel"),(0,.795,0),(.181,.488,5.782),.086,.071)
    m.finish(p,.883,24)
    m.write("mat")
    m=Craft()
    p=m.mesh("Wide")
    edge=m.material("Bonded rubber","143f34",.04,.723)
    wide=m.material("Plain rubber","ffffff",.019,.789,albedo=mat_texture(True))
    cabochon(p,edge,(0,-.14,Z0),(61.141,.28,27.141),.657,.0705,steps=9,cap=wide)
    m.finish(p,samples=0)
    m.write("wide")

