"""The ARC family. Local units are cm. Assembly origin is the mould split."""
from fabrication import *
from scipy.ndimage import gaussian_filter as blur
from scipy.interpolate import CubicSpline

HOLES=[(-5.7,-2.96),(5.7,-2.96),(-6.6,3.25),(6.6,3.25)]
DEVICE=Path('assets/device')

def spline(ctrl,n=8):
    p=np.array(ctrl,dtype=float)
    s=np.cumsum(np.r_[0.,np.linalg.norm(np.diff(p,axis=0),axis=1)**.5])
    return CubicSpline(s,p,axis=0,bc_type='natural')(np.linspace(0,s[-1],len(p)*n))

def normal_texture(height,weight=1.,tile=True):
    def gradient(x,i):
        if tile:return .5*(np.roll(x,1,i)-np.roll(x,-1,i))
        return -np.gradient(x,axis=i)
    u=gradient(height,1)*weight
    v=-gradient(height,0)*weight
    n=np.sqrt(u*u+v*v+1.)
    return Image.fromarray((np.dstack((u/n,v/n,1/n))*127.4+127.5).astype('uint8'))

def pebbles(n,amount=1.,seed=91):
    rng=np.random.default_rng(seed)
    grain=rng.normal(size=(n,n)).astype('float32')
    return normal_texture(.33*grain+2*blur(grain,1.,mode='wrap'),amount)

def satin(n,axis=1):
    rng=np.random.default_rng(302)
    grain=rng.normal(size=(n,n)).astype('float32')
    return normal_texture(.11*grain+3*blur(grain,(.7,9) if axis==1 else (9,.7),mode='wrap'),.5)

def bar(pen,x,y,w,h,col,code):
    bits='10110'+''.join(format(ord(c),'07b')+'0' for c in code)+'110101'
    for i,b in enumerate(bits):
        if b=='1':pen.rectangle((int(x+w*i/len(bits)),y,int(x+w*(i+1)/len(bits))-.2,y+h),fill=col)

def normal_rim(points):
    edge=np.roll(points,-1,axis=0)-points
    n=unit(np.column_stack((edge[:,1],-edge[:,0])))
    return unit(n+np.roll(n,1,axis=0))

def sweep(p,m,rings,uv=None,shading=None):
    # Closed cross sections, with a variable silhouette and a continuous rounded profile.
    count=len(rings[0])
    v=np.array(rings,dtype=float)
    t=np.roll(v,-1,axis=1)-np.roll(v,1,axis=1)
    n=unit(np.cross(np.gradient(v,axis=0),t))
    ix=np.arange(count)
    t=[]
    for i in range(len(v)-1):
        a=i*count+ix
        b=i*count+(ix+1)%count
        t.append(np.stack((a,b,a+count,b,b+count,a+count),axis=1).reshape(-1,3))
    v=v.reshape(-1,3)
    if uv is None:uv=v[:,[0,2]]
    else:uv=uv(v)
    p.batch(m,v,n.reshape(-1,3),np.vstack(t),uv=uv,c=None if shading is None else np.repeat(shading,count))

def face(p,m,outline,y,holes=(),up=1,uv=None,shade=1.):
    pts=np.vstack([outline]+list(holes))
    inds=mapbox_earcut.triangulate_float64(pts,np.cumsum([len(outline)]+list(map(len,holes))).astype('uint32'))
    v=np.column_stack((pts[:,0],y+np.zeros(len(pts)),pts[:,1]))
    p.batch(m,v,[0,up,0],inds,uv=uv(v) if uv else None,c=shade)

def lift(ring,y):
    r=np.asarray(ring)
    return np.column_stack((r[:,0],np.zeros(len(r))+y,r[:,1]))

def bevelrect(p,m,center,size,r,b,top=None,steps=6,R=None):
    x,h,z=size
    b=min(b,r*.94,h*.49)
    g=p.sub(center,R)
    path=[]
    for u,j in [(b,-h/2),(.31*b,-h/2+.226*b),(0,-h/2+b),(0,h/2-b),(.21*b,h/2-.4*b),(.57*b,h/2-.09*b),(b,h/2)]:
        path.append(lift(round_rect(x-2*u,z-2*u,r-u,steps),j))
    sweep(g,m,path,shading=[.57,.67,.88,.99,1.,1.,1.])
    inner=path[0][:,[0,2]]
    face(g,m,inner,-h/2,up=-1,shade=.71)
    face(g,m if top is None else top,inner,h/2,uv=lambda v:plane_uv(v,x-2*b,z-2*b))
    
def profile(p,m,rect,y0,y1,depth,steps=5):
    q=np.asarray(rect);n=normal_rim(q)
    path=[]
    for t in np.linspace(0,pi/2,steps):
        path.append(lift(q-depth*(1-cos(t))*n,y0+(y1-y0)*sin(t)))
    sweep(p,m,path)
    face(p,m,path[-1][:,[0,2]],y1)

def image_bytes(array):
    return Image.fromarray(np.clip(array,0,255).astype('uint8'))

def labelmat(f,key,size,bg,ink,caption,ratio=.62,family='arialbd',rough=.42):
    w,h=size
    field=Image.new('RGB',(w,h),'#'+bg)
    g=ImageDraw.Draw(field)
    g.text((w*.5,h*.47),caption,fill='#'+ink,font=font(h*ratio,family),anchor='mm')
    return f.material(key,'ffffff',rough=rough,albedo=field,quality=98)
