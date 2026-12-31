"""A three-dimensional forecourt with trees, flower borders and a distant neighborhood backing."""
from kit import *

def street(f):
    # Local coordinates match visitors.gd. The sidewalk is centred on local z=-8.
    q=f.group('Street',(-5.79,0,0),ry(pi/2))
    q.skin(('lawn','e7d8a5'),(0,-.041,-3.45),72.,8.7,step=.88)
    q.skin(('road','ffffff'),(0,-.103,-11.91),72.,6.42,step=.61,
           uv=lambda v:np.stack([v[:,2]+3.4,v[:,0]],1))
    for i in range(-19,19):
        x=1.932*i+.966
        q.box(stone('e7dac2'),(x,-.048,-8),(1.925,.094,1.362),.006)
        q.box(stone('d4c7ae'),(x,-.088,-8.751),(1.929,.157,.14),.008)
    # Slabs, expansion joints and concrete curbs around the planted strip.
    for i in range(3):
        for j in range(4):
            x=(i-1)*2.054
            z=.28-(j+.5)*1.898
            q.box(stone(['c4b6a3','c7b8a7','cabaac'][(i+j)%3]),(x,-.052,z),(2.049,.103,1.893),.008)
            q.skin(stone(['c5b8ab','c9bba7','c8b9a2'][(i+j)%3]),(x,.00026,z),2.03,1.875,step=.119)
    q.box(metal('6e624e'),(0,-.037,.251),(6.21,.075,.132))
    for side in (-1,1):
        q.box(stone('c2b69d'),(side*3.095,.018,-3.5),(.097,.121,7.256),.009)
        q.skin(('soil','978163'),(side*3.809,.012,-3.5),1.331,7.136,step=.29)
        q.box(stone('aa9e88'),(side*4.47,.013,-3.5),(.087,.113,7.249),.006)
        q.box(stone('aa9e88'),(side*3.771,.009,-7.127),(1.443,.119,.073),.005)
    # Leaf litter, scattered near the borders and in the driveway joints.
    rng=random.Random(1765)
    for _ in range(152):
        x=rng.choice((-1,1))*rng.uniform(1.29,3.017)
        z=rng.uniform(-7.8,.13)
        leaf=q.sub((x,.0028,z),ry(6.283*rng.random()))
        w=rng.uniform(.007,.024)
        leaf.batch(paper(rng.choice(['a26124','7b521d','c6a44b','be8337'])),
                   [[-w,0,0],[0,.004,-w*2.13],[w,0,.005],[0,0,w*1.73],[0,.003,0]],
                   [[0,1,0]]*5,[[0,1,4],[1,2,4],[2,3,4],[3,0,4]])
    # A distant fold at the curbstone carries the original approved painted plate.
    backdrop=ART.parent/'ArtReview/assets/E01-neighborhood.png'
    sky=f.label('Distant neighborhood',backdrop,.99,quality=96)
    f.unlit.add(sky)
    g=f.group('Sky neighborhood',(-5.79,0,0),ry(pi/2))
    # Perspective-appropriate scale. Pavement edge in E01 is 805px from the top.
    w=25.35;h=w*1024/1536
    ground=-.103
    for i in (-2,-1,0,1):
        x0=(i-.5)*w+3.62
        u0,u1=(1,0) if i%2 else (0,1)
        g.batch(sky,[(x0,ground,-15.104),(x0+w,ground,-15.104),(x0+w,ground+h*805/1024,-15.104),(x0,ground+h*805/1024,-15.104)],
                [0,0,1],[0,1,2,2,3,0],[(u0,805/1024),(u1,805/1024),(u1,0),(u0,0)])

def branch(g,rng,a,b,r,tip,sides=7):
    a,b=np.asarray(a),np.asarray(b)
    up=unit(b-a);R=align_y(up);length=np.linalg.norm(b-a)
    points=[];norms=[];uv=[];tri=[];tints=[]
    for i in range(sides+1):
        angle=2*pi*i/sides
        u=R@np.array([cos(angle),0,sin(angle)])
        for k in range(2):
            points.append((a if k==0 else b)+u*(r if k==0 else tip))
            norms.append(unit(u+up*(r-tip)/length))
            uv.append((i*2*pi*r/sides,k*length))
            tints.append((.76+.21*abs(sin(angle*2.17)))*(1 if k else .84))
        if i:
            t=i*2;tri.extend([t-2,t-1,t,t-1,t,t+1])
    g.batch(('bark','ede6d9'),points,norms,tri,uv,tints)

def leaves(p,rng,center,radii,count,size,palette,down=.0):
    """Folded sprays sampled from the approved four-cluster E04 atlas."""
    center=np.asarray(center)
    count=round(count*.36)
    size*=1.78
    k=np.arange(count)
    # Quasi random positions keep silhouette coverage uniform.
    phase=rng.uniform(0,pi*2)
    a=k*2.39996+phase
    h=np.linspace(-.84,.998,count)
    radial=np.sqrt(1-h*h)
    d=np.stack([np.cos(a)*radial,h,np.sin(a)*radial],1)
    v0=center+radii*d*(rng.uniform(.48,1.02,(count,1)))
    side=unit(np.stack([-np.sin(a),rng.uniform(-.45,.43,count),np.cos(a)],1))
    forward=unit(d+[0,.44-down,0]+rng.normal(0,.45,d.shape))
    n=unit(np.cross(forward,side))
    n=np.where((n[:,1]<0)[:,None],-n,n)
    v=rng.uniform(.58,1.135,(count,1))*size
    side*=v*.929
    forward*=v
    verts=np.stack([v0-forward-side,v0-forward+side,v0+forward+side,v0+forward-side,v0+n*v*.31],1)
    n=unit(.52*n+.57*d+[0,.31,0])
    norms=np.stack([unit(n-side),unit(n+side),unit(n+side),unit(n-side),n],1)
    colors=np.asarray([linear(c) for c in palette])[rng.integers(len(palette),size=count)]
    colors=np.minimum(1,colors*1.519+.646)*np.clip(.828+.28*h,.49,1.)[:,None]
    col=colors[:,None,:]*np.array([.54,.58,1.,.99,.895])[None,:,None]
    tris=(k[:,None]*5+np.array([0,1,4,1,2,4,2,3,4,3,0,4])).reshape(-1,3)
    uv=rng.integers(0,2,size=(count,1,2))*.5+np.array([[.007,.493],[.493,.493],[.493,.007],[.007,.007],[.25,.25]])
    atlas=p.file.label('Oak twigs',ART.parent/'ArtReview/assets/E04-oak-twigs.png',.945,double=True)
    p.file.j['materials'][atlas].update(alphaMode='MASK',alphaCutoff=.727)
    p.file.unlit.add(atlas)
    p.batch(atlas,verts.reshape(-1,3),norms.reshape(-1,3),tris,uv=uv.reshape(-1,2),c=col.reshape(-1,3))

def oak_tree(f,index,x,z,size,steps):
    p=f.group('Oak '+str(index),(-5.79+z,0,-x))
    rng=np.random.default_rng(3017+index)
    origin=np.array([0,-.084,0])
    trunk=np.array([rng.uniform(-.24,.24),2.08,rng.uniform(-.31,.31)])*size
    split=trunk+[.11,1.25,-.09]
    branch(p,rng,origin,trunk,.283*size,.196*size,12)
    branch(p,rng,trunk,split,.205*size,.166*size,10)
    for j in range(8):
        a=j*2.3999
        branch(p,rng,[cos(a)*.67,-.052,sin(a)*.67],[0,.37,0],.035,.17)
    for i in range(steps):
        a=i*2.3999
        base=split if i%3 else trunk
        v=np.array([cos(a),rng.uniform(.55,1.48),sin(a)])
        u=np.array([-sin(a),.2,cos(a)])
        mid=base+v*size*rng.uniform(.68,1.25)
        end=mid+v*size*rng.uniform(.32,.91)+u*rng.uniform(-.44,.32)
        branch(p,rng,base,mid,.137*size,.091*size)
        branch(p,rng,mid,end,.093*size,.047*size)
        for j in range(3):
            root=mid if j==0 else end
            tip=root+unit(v+u*(j-1)*1.29)*rng.uniform(.55,1.34)*size
            branch(p,rng,root,tip,.039*size,.011*size,6)
            leaves(p,rng,tip,np.array([1.162,.869,1.234])*size,155,.163*size,
                   ['61772a','9aa944','587629','b1bc4d','92a339','b3c34e'])
    return p

def flowers(p,rng,pos,color):
    center=np.array(pos)
    # Individual sepals form small clusters around a shared stem.
    k=np.arange(17)
    a=k*2.39996
    h=np.linspace(-.21,1,17)
    norm=np.stack([np.cos(a)*np.sqrt(1-h*h),h,np.sin(a)*np.sqrt(1-h*h)],1)
    mid=center+norm*rng.uniform(.057,.087,(17,1))
    side=unit(np.stack([-np.sin(a),h*.17,np.cos(a)],1))*.031
    fwd=unit(np.cross(norm,side))*.029
    verts=np.stack([mid-.7*side+fwd,mid-side,mid-.7*side-fwd,mid+.7*side-fwd,mid+side,mid+.7*side+fwd,mid-.011*norm],1)
    n=unit(np.broadcast_to(norm[:,None,:],verts.shape)+.35*(mid[:,None]-verts)/.03)
    t=(k[:,None]*7+np.array([0,1,6,1,2,6,2,3,6,3,4,6,4,5,6,5,0,6])).reshape(-1,3)
    colors=(np.asarray(linear(color))[None,None,:]*(.74+.26*h[:,None,None])*np.array([1,.95,.9,.86,.94,1,.68])[None,:,None])
    p.batch(p.file.mat('foliage'),verts.reshape(-1,3),n.reshape(-1,3),t,c=colors.reshape(-1,3))

def garden(f):
    street(f)
    for i,(x,z,s) in enumerate([(-4.354,-4.61,.835),(4.672,-3.791,1.22),(-9.32,-6.451,1.1),(10.145,-5.881,1.03)]):
        oak_tree(f,i,x,z,s,8 if i<2 else 6)
    for side in (-1,1):
        p=f.group('Garden '+str(side),(-5.79,0,0),ry(pi/2))
        rng=np.random.default_rng(7900+side)
        for i in range(10):
            center=np.array([side*rng.uniform(3.37,3.71),rng.uniform(.19,.37),-.31-i*.71])
            leaves(p,rng,center,np.array([.46,.392,.57]),124,.141,['59742d','566722','6e8a30','355521','749135'])
            # At eye level these are distinct cream, coral, rose and ochre clusters.
            col=['fab18a','fcedd3','f7ce85','dc714f','f8eee3','ffa575'][i%6]
            for j in range(4):
                a=j*2.3999
                tip=center+np.array([cos(a)*.29,rng.uniform(.248,.439),sin(a)*.34])
                branch(p,rng,center,tip,.009,.006,4)
                flowers(p,rng,tip,col)
        for i in range(7):
            center=np.array([side*(5.13+i*1.104),.393,-5.223])
            leaves(p,rng,center,np.array([1.,.95,1.67]),117,.26,['344a26','4c6828','70872b','597024'])
