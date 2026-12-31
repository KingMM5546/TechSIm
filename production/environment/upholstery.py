"""Corduroy upholstery, stitched piping, a knitted throw and lounge wall light."""
from kit import *

def corduroy(f):
    # Procedural raised wales over a reserved fabric scan, at a 7 mm repeat.
    N=512
    yy,xx=np.meshgrid(np.arange(N),np.arange(N),indexing='ij')
    rng=np.random.default_rng(64007)
    weave=np.asarray(texture('Fabric036').resize((N,N)),dtype=float)
    a=(xx+.097*np.sin(yy*.117)+.185*np.cos(yy*.034))*2*pi/10.6666667
    roll=(np.maximum(0,.5+.5*np.cos(a)))**.36
    wool=weave*(.72+.264*roll)[:,:,None]+rng.normal(0,7,(N,N,1))
    wool=Image.fromarray(np.clip(wool,0,255).astype('u1'))
    field=3.4*roll+.17*np.sin(yy*pi/3)+rng.normal(0,.17,(N,N))
    z,x=np.gradient(field)
    n=unit(np.stack([-x,z,np.ones_like(x)],axis=2))
    nm=Image.fromarray(np.clip(127.5*(n+1),0,255).astype('u1'))
    m=f.material('Corduroy','d67236',rough=.887,albedo=wool,normal=nm,normal_scale=.65)
    f.sizes[m]=.361
    return m

def cushion(g,material,center,size,rad,R=None,axis=1,seam=True,warp=.009):
    """Rounded cuboid with welded normals, compressible faces and edge piping."""
    p=g.sub(center,R)
    half=np.asarray(size)*.5
    rad=min(rad,np.min(half)*.928)
    for i in range(3):
        j=(i+1)%3;k=(i+2)%3
        def samples(h):
            return np.unique(np.r_[np.linspace(-h,-h+rad,5),np.linspace(-h+rad,h-rad,int(np.ceil(h/.079))+3),np.linspace(h-rad,h,5)])
        a,b=np.meshgrid(samples(half[j]),samples(half[k]))
        aN=a.shape[1]
        tri=np.arange(a.size).reshape(a.shape)[:-1,:-1].ravel()
        tris=np.stack([tri,tri+1,tri+aN,tri+1,tri+aN+1,tri+aN],1)
        for sign in (-1,1):
            xyz=np.zeros((a.size,3));xyz[:,i]=sign*half[i]
            xyz[:,j]=a.ravel();xyz[:,k]=b.ravel()
            base=np.clip(xyz,-half+rad,half-rad)
            norm=unit(xyz-base)
            pts=base+norm*rad
            swell=(1-(a.ravel()/half[j])**2)*(1-(b.ravel()/half[k])**2)
            pts[:,i]+=sign*warp*swell
            norm[:,j]+=2*warp*a.ravel()/half[j]**2
            norm[:,k]+=2*warp*b.ravel()/half[k]**2
            # Follow the natural seam orientation instead of projecting world UV.
            uv=np.stack((pts[:,0] if i!=0 else pts[:,2],pts[:,2] if i==1 else -pts[:,1]),1)
            p.batch(material,pts,unit(norm),tris,uv)
    if not seam:return
    i=axis;j=(i+1)%3;k=(i+2)%3
    edge=round_rect(2*half[j]-rad*.44,2*half[k]-rad*.44,rad*.795,6)
    for side in (-1,1):
        # Piping tracks the rounded shoulder of every cushion.
        path=[]
        for x,y in edge+edge[:1]:
            v=[0,0,0];v[i]=side*(half[i]-.333*rad)
            v[j]=x;v[k]=y
            path.append(v)
        p.cable(cloth('a64a25'),path,.0063,6)

def blanket(q):
    # Lengthwise cloth path folds over the left arm. A woven check is tangent to
    # the path while the free edge settles into staggered fringe bundles.
    im,d=ink((512,512),'d4af7f')
    for a in range(0,512,128):
        for w,off,c in [(47,0,'c59668'),(25,3,'9e5237'),(7,38,'623f31'),(5,83,'f2dab7')]:
            d.rectangle((a+off,0,a+off+w,511),fill='#'+c)
    for a in range(0,512,128):
        for w,off,c in [(47,0,'986a50'),(24,4,'82452f'),(8,36,'704336'),(5,78,'eac393')]:
            for i in range(a+off,a+off+w,2):d.line((0,i,512,i),'#'+c,width=1)
    tex=q.file.material('Throw','fff4dc',rough=.95,albedo=im,normal=texture('Fabric036','NormalGL'),normal_scale=.84,double=True)
    path=np.array([[-.904,.593],[-.966,.609],[-1.042,.62],[-1.117,.636],[-1.145,.687],[-1.154,.744],[-1.168,.811],[-1.184,.873],[-1.217,.918],[-1.26,.952],[-1.323,.969],[-1.377,.967],[-1.436,.942],[-1.478,.903],[-1.501,.847],[-1.52,.788],[-1.524,.728],[-1.531,.621],[-1.548,.551],[-1.556,.454],[-1.572,.371]])
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
    n=41
    v=[];norm=[];t=[];uv=[]
    for i,(x,y) in enumerate(path):
        dx,dy=np.gradient(path,axis=0)[i]
        d=unit(np.array([dy,-dx,0]))
        for j in range(n):
            u=j/(n-1)
            r=.013*sin(u*26.8+i*.08)+.008*cos(35.2*u+i*.114)+.003*sin(u*76.1)
            z=-.143+u*.554+.016*sin(.11*i+u*3)+.021*sin(.43*i)
            pt=np.array([x,y,z])+d*r
            if i==len(path)-1:pt[1]+=.027*cos(13*u)+.019*sin(41*u)
            v.append(pt);norm.append(unit(d+[0,0,-.32*cos(u*26.8+i*.08)]))
            uv.append([u*1.08,dist[i]*1.87])
            if i and j:
                a=i*n+j;t.extend([a,a-1,a-n,a-1,a-n-1,a-n])
    q.batch(tex,v,norm,t,uv)
    for i,pt in enumerate(v[-n:]):
        q.cable(cloth('e7c293'),[pt,pt+[-.003,-.06,.004*cos(i)],pt+[-.012,-.109+.017*sin(i),.011*sin(i)]],.003,5)

def pillow(p):
    q=p.sub((.907,.867,.009),ry(-.33)@rz(-.18)@rx(-.209))
    cushion(q,cloth('f1dea7'),(0,0,0),(.51,.536,.247),.09,axis=2,seam=False,warp=.041)
    # Chain-stitched chevrons and a doubled welt.
    for i in range(8):
        x=(i-3.5)*.052
        pts=[]
        for j in range(14):
            y=(j-6.5)*.031
            z=.126+.041*(1-(x/.255)**2)*(1-(y/.268)**2)
            pts.append((x+(.009 if j%2 else -.009),y,z))
        q.cable(cloth('e3c082'),pts,.004,5)
    path=round_rect(.485,.51,.076,5)
    q.cable(cloth('f4d69e'),[(x,y,.092) for x,y in path+path[:1]],.0074,6)

def couch(f):
    sofa=f.group('Reading corner',(4.86,0,1.13),ry(-pi/2))
    velvet=corduroy(f)
    for x in (-1.337,1.337):
        for z in (-.392,.449):
            sofa.cyl(oak(),(x,.103,z),.043,.195,10,.003,top=.071)
            sofa.cyl(brass(),(x,.031,z),.049,.032,10,.002)
    cushion(sofa,velvet,(0,.251,.02),(2.843,.251,1.001),.068,axis=1,warp=.004)
    cushion(sofa,velvet,(0,.737,-.443),(2.734,.962,.234),.061,axis=2,warp=.003)
    for side in (-1,1):
        cushion(sofa,velvet,(side*.591,.469,.099),(1.177,.214,.902),.074,axis=1,warp=.008)
        cushion(sofa,velvet,(side*.597,.909,-.308),(1.189,.712,.302),.091,rx(-.116),axis=2,warp=.012)
        cushion(sofa,velvet,(side*1.337,.549,.029),(.318,.739,1.057),.102,axis=2,warp=.012)
    blanket(sofa)
    pillow(sofa)
    # Brass goose-neck sconce above the center cushion.
    lamp=sofa.sub((0,2.228,-.599))
    lamp.cyl(brass('ac7341'),(0,0,.022),.118,.052,24,.005,FRONT)
    lamp.cyl(brass(),(0,0,.054),.101,.03,24,.004,FRONT)
    lamp.cyl(metal('773d1b'),(0,0,.069),.043,.054,20,.006,FRONT)
    lamp.cable(brass(),[(0,.176*sin(a),.089+.148*(1-cos(a))) for a in np.linspace(0,pi,17)],.016,10)
    lamp.cyl(brass(),(0,.013,.384),.064,.093,20,.005)
    shade(lamp,(0,-.161,.384),.204,.138,brass('d29b52'))
    return sofa
