"""Deterministic, Y-up tools for authored, bevelled game parts.
Coordinates are expressed in centimetres in workbench files, metres for architecture.
Binary glTFs keep separate PBR materials but batch static geometry by surface.
"""
from pathlib import Path
import io,json,math,struct
import numpy as np
import mapbox_earcut
from PIL import Image,ImageDraw,ImageFont
from math import pi,cos,sin,radians,sqrt

OUTPUT=Path('assets')
def unit(v):
    a=np.array(v,dtype=float)
    return a/np.maximum(1.e-12,np.linalg.norm(a,axis=-1,keepdims=True))
def rgb(c):
    if type(c)!=str:return c
    return tuple(bytes.fromhex(c.lstrip('#')))
def linear(c):
    return [((v/255+.055)/1.055)**2.4 if v>10 else v/3294.6 for v in rgb(c)]
def rx(t):return np.array([[1.,0,0],[0,cos(t),-sin(t)],[0,sin(t),cos(t)]])
def ry(t):return np.array([[cos(t),0,sin(t)],[0,1.,0],[-sin(t),0,cos(t)]])
def rz(t):return np.array([[cos(t),-sin(t),0],[sin(t),cos(t),0],[0,0,1.]])
def align_y(axis):
    y=unit(axis)
    z=unit(np.cross([1,0,0] if abs(y[0])<.97 else [0,1,0],y))
    return np.array([np.cross(y,z),y,z]).T
def plane_uv(p,w,d):
    return np.array(p)[:,[0,2]]/[w,d]+.5
def font(px,kind='consolab'):
    return ImageFont.truetype('C:/Windows/Fonts/'+kind+'.ttf',max(4,int(px)))
class File:
    def __init__(self):
        self.buf=bytearray()
        self.j={'asset':{'version':'2.0','generator':'TechSim • shop fabrication'},'scenes':[{'nodes':[]}],'scene':0,
        'nodes':[],'meshes':[],'accessors':[],'bufferViews':[],'materials':[]}
        self.textures={}
    def put(self,k,v):
        dest=self.j.setdefault(k,[])
        dest.append(v)
        return len(dest)-1
    def block(self,b):
        offset=len(self.buf)
        self.buf.extend(b);self.buf.extend(bytes((-len(b))%4))
        return self.put('bufferViews',{'buffer':0,'byteOffset':offset,'byteLength':len(b)})
    def data(self,values,dtype='f4',target=None):
        a=np.asarray(values,dtype=dtype)
        dim=a.shape[1] if a.ndim>1 else 1
        ac={'bufferView':self.block(a.tobytes()),'count':len(a),'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4',16:'MAT4'}[dim],
            'componentType':{'f4':5126,'u2':5123,'u4':5125,'u1':5121}[dtype]}
        if target=='POSITION':
            ac['min']=a.min(0).tolist();ac['max']=a.max(0).tolist()
        return self.put('accessors',ac)
    def texture(self,image,key,quality=94):
        if key in self.textures:return self.textures[key]
        stream=io.BytesIO()
        if isinstance(image,(str,Path)):image=Image.open(image)
        if quality==100 or image.mode=='RGBA':
            image.save(stream,'PNG',compress_level=4)
            mime='image/png'
        else:
            image.convert('RGB').save(stream,'JPEG',quality=quality,subsampling=0)
            mime='image/jpeg'
        tex=self.put('textures',{'source':self.put('images',{'bufferView':self.block(stream.getvalue()),'name':key,'mimeType':mime})})
        self.textures[key]=tex
        return tex
    def material(self,name,color,metal=0.,rough=.5,albedo=None,normal=None,orm=None,normal_scale=.55,quality=95,emission=None,double=False):
        p={'metallicFactor':metal,'roughnessFactor':rough,'baseColorFactor':linear(color)+[1.]}
        m={'name':name,'pbrMetallicRoughness':p,'doubleSided':double}
        if albedo is not None:p['baseColorTexture']={'index':self.texture(albedo,name+'_Base',quality)}
        if normal is not None:m['normalTexture']={'index':self.texture(normal,name+'_Normal',93),'scale':normal_scale}
        if orm is not None:
            tex=self.texture(orm,name+'_ORM',94)
            p['metallicRoughnessTexture']={'index':tex};m['occlusionTexture']={'index':tex}
        if emission is not None:m['emissiveFactor']=linear(emission)
        return self.put('materials',m)
    def save(self,path):
        path=Path(path)
        path.parent.mkdir(exist_ok=True,parents=True)
        self.j['buffers']=[{'byteLength':len(self.buf)}]
        raw=json.dumps(self.j,ensure_ascii=True,separators=(',',':')).encode()
        raw+=b' '*((-len(raw))%4)
        with path.open('wb') as f:
            f.write(struct.pack('<4sIIII',b'glTF',2,28+len(raw)+len(self.buf),len(raw),0x4e4f534a))
            f.write(raw);f.write(struct.pack('<II',len(self.buf),0x004e4942));f.write(self.buf)
        print(path.name,len(self.j['materials']),'materials',round(path.stat().st_size/1.e6,2),'MB')
class Part:
    def __init__(self,file,name,origin=(0,0,0),rotation=None):
        self.file=file
        self.name=name
        self.groups={}
        self.origin=np.array(origin)
        self.R=np.eye(3) if rotation is None else rotation
    def sub(self,center=(0,0,0),R=None):
        sub=Part(self.file,self.name,self.origin+self.R@center,self.R if R is None else self.R@R)
        sub.groups=self.groups
        return sub
    def batch(self,material,v,n,t,uv=None,c=None):
        v=np.array(v,dtype=float)@self.R.T+self.origin
        n=unit(n)@self.R.T
        t=np.asarray(t,dtype=int).reshape(-1,3)
        if len(t)==0:return
        if len(n.shape)==1:n=np.broadcast_to(n,v.shape)
        assert len(n)==len(v)
        if uv is None:
            # Absolute coordinate planar unwrap on each dominant face
            ix=np.argmax(abs(n),axis=1)
            uv=np.stack([np.where(ix==0,v[:,2],v[:,0]),np.where(ix==1,v[:,2],-v[:,1])],axis=1)
        if c is None:c=np.ones_like(v)
        if np.isscalar(c):c=np.full_like(v,c)
        c=np.array(c)
        if len(c.shape)==1:c=np.repeat(c[:,None],3,axis=1)
        if material not in self.groups:self.groups[material]=[[],[],[],[],[],0]
        g=self.groups[material]
        g[0].append(v);g[1].append(n);g[2].append(t+g[5]);g[3].append(uv);g[4].append(c)
        g[5]+=len(v)
    def flush(self):
        prim=[]
        for m,(vs,ns,ts,uvs,cs,n) in self.groups.items():
            if not n:continue
            v,nrm,t,uv,col=[np.concatenate(x) for x in (vs,ns,ts,uvs,cs)]
            # Orient outward to match the smoothed normals. Use CCW winding for glTF.
            p=v[t]
            face=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
            d=(face*nrm[t].mean(1)).sum(1)<0
            t[d]=t[d,::-1]
            t=t[np.linalg.norm(face,axis=1)>1.e-12]
            if not len(t):continue
            attr={'POSITION':self.file.data(v,target='POSITION'),'NORMAL':self.file.data(nrm),'TEXCOORD_0':self.file.data(uv)}
            if col.min()<.999:attr['COLOR_0']=self.file.data(col)
            indices=self.file.data(t.flatten(),'u2' if len(v)<65536 else 'u4')
            prim.append({'attributes':attr,'indices':indices,'material':int(m)})
        if prim:
            idx=self.file.put('meshes',{'name':self.name,'primitives':prim})
            self.file.j['scenes'][0]['nodes'].append(self.file.put('nodes',{'mesh':idx,'name':self.name}))
        self.groups={}
    def lathe(self,m,center,profile,count=28,R=None,shade=None,angle=2*pi,start=0,smooth=False):
        # profile contains (radius,height) pairs relative to the principal axis
        g=self.sub(center,R)
        arc=np.linspace(start,start+angle,count+1)
        spoke=np.stack((np.cos(arc),np.zeros_like(arc),np.sin(arc)),axis=1)
        up=np.array([0,1,0])
        pts=np.asarray(profile,dtype=float)
        change=np.diff(pts,axis=0)
        norm=unit(np.stack([change[:,1],-change[:,0]],1))
        normal=np.concatenate((norm[:1],unit(norm[:-1]+norm[1:]),norm[-1:]))
        if shade is None:shade=np.ones(len(pts))
        inds=np.arange(count)
        tri=np.stack([inds,inds+1,inds+count+1,inds+1,inds+count+2,inds+count+1],axis=1).reshape(-1,3)
        v=[];n=[];t=[];uv=[];c=[]
        for i in range(len(pts)-1):
            if np.linalg.norm(change[i])<1.e-7:continue
            t.append(tri+len(v)*(count+1))
            for k in (i,i+1):
                r,y=pts[k]
                v.append(r*spoke+up*y)
                nx,ny=normal[k] if smooth else norm[i]
                n.append(spoke*nx+up*ny)
                c.extend([shade[k]]*(count+1))
                uv.append(np.stack([arc*max(r,.001),np.full_like(arc,-y)],axis=1))
        g.batch(m,np.vstack(v),np.vstack(n),np.vstack(t),np.vstack(uv),c)
    def cyl(self,m,center,r,h,count=24,b=.0,R=None,inner=0,top=None,ao=.82):
        top=r if top is None else top
        y=h*.5
        b=min(b,(min(top,r)-inner)*.45,h*.45)
        p=[(inner,-y),(r-b,-y),(r,-y+b),(top,y-b),(top-b,y),(inner,y)]
        sh=[ao,ao,.94,1,1,1]
        if inner:p.append((inner,-y));sh.append(.64)
        self.lathe(m,center,p,count,R,sh)
    def rod(self,m,a,b,r,count=10,bevel=.0):
        a,b=np.array(a),np.array(b)
        self.cyl(m,(a+b)*.5,r,np.linalg.norm(b-a),count,bevel,align_y(b-a))
    def cable(self,m,path,r,steps=10):
        path=np.asarray(path)
        tangent=unit(np.gradient(path,axis=0))
        last=align_y(tangent[0])[:,0]
        v=[];n=[];t=[]
        for i,fwd in enumerate(tangent):
            right=unit(np.cross(fwd,last))
            last=unit(np.cross(right,fwd))
            for j in range(steps):
                a=2*pi*j/steps
                d=cos(a)*right+sin(a)*last
                v.append(path[i]+r*d);n.append(d)
                if i:
                    x=i*steps+j;y=i*steps+(j+1)%steps
                    t.extend([x,x-steps,y,y,x-steps,y-steps])
        self.batch(m,v,n,t)
    def box(self,m,center,size,b=.0,R=None,ao=.9):
        # Six main faces with bevelled rims and corner normals
        g=self.sub(center,R)
        half=np.asarray(size)*.5
        b=min(min(half)*.95,b)
        verts=[];normals=[];tri=[]
        for ax in range(3):
            for sign in [-1,1]:
                for i,j in [(-1,-1),(-1,1),(1,1),(1,-1)]:
                    q=np.roll([sign,i,j],ax)
                    d=np.roll([sign,0,0],ax)
                    verts.append(q*(half-b)+d*b)
                    normals.append(d)
                k=len(verts)-4
                tri.extend([k,k+1,k+2,k+2,k+3,k])
        if b>0:
            def find(ax,q):return ax*8+(4 if q[ax]==1 else 0)+[(-1,-1),(-1,1),(1,1),(1,-1)].index((q[(ax+1)%3],q[(ax+2)%3]))
            for k in range(8):
                q=[1 if k & (1<<axis) else -1 for axis in range(3)]
                tri.extend([find(a,q) for a in range(3)])
                for a in range(3):
                    if q[a]>0:continue
                    b0=(a+1)%3;b1=(a+2)%3
                    q2=q.copy();q2[a]=1
                    i,j,l,h=find(b0,q),find(b1,q),find(b1,q2),find(b0,q2)
                    tri.extend([i,j,l,l,h,i])
        g.batch(m,verts,normals,tri,c=np.where(np.array(verts)[:,1]<0,ao,1))
    def plate(self,m,center,w,d,R=None,uv=None):
        q=np.array([[-1,0,-1],[-1,0,1],[1,0,1],[1,0,-1]])*[w/2,1,d/2]
        self.sub(center,R).batch(m,q,[0,1,0],[0,1,2,2,3,0],uv if uv is not None else plane_uv(q,w,d))
    def extrude(self,m,outline,y0,y1,holes=None,top=None,uv=None,bottom=None,smooth=False,ao=.77):
        if holes is None:holes=[]
        verts=[];rings=[]
        for ring in [outline]+list(holes):
            poly=np.array(ring,dtype=float)
            area=np.sum(poly[:,0]*np.roll(poly[:,1],-1)-poly[:,1]*np.roll(poly[:,0],-1))
            if (area>0)!= (len(rings)==0): poly=poly[::-1]
            verts.extend(poly)
            rings.append(len(verts))
            edge=np.roll(poly,-1,axis=0)-poly
            normals=unit(np.stack([edge[:,1],np.zeros(len(edge)),-edge[:,0]],axis=1))
            n2=unit(normals+np.roll(normals,1,axis=0))
            vs=[];ns=[];ts=[]
            for k,(x,z) in enumerate(poly):
                l=(k+1)%len(poly)
                x1,z1=poly[l]
                vs.extend([[x,y0,z],[x1,y0,z1],[x1,y1,z1],[x,y1,z]])
                ns.extend([n2[k],n2[l],n2[l],n2[k]] if smooth else [normals[k]]*4)
                ts.extend(np.array([0,1,2,2,3,0])+4*k)
            self.batch(m,vs,ns,ts,c=[ao,ao,1,1]*len(poly))
        pts=np.array(verts)
        t=mapbox_earcut.triangulate_float64(pts,np.asarray(rings,dtype=np.uint32))
        for y,h,mat in [(y1,1,top),(y0,-1,bottom)]:
            v=np.stack((pts[:,0],np.full(len(pts),y),pts[:,1]),1)
            self.batch(m if mat is None else mat,v,[0,h,0],t,uv(v) if uv else None)
    def rounded(self,m,center,size,r,R=None,steps=5,top=None):
        w,h,d=size
        self.sub(center,R).extrude(m,round_rect(w,d,r,steps),-h/2,h/2,smooth=True,top=top,uv=lambda p:plane_uv(p,w,d))
def circle(x,z,r,count=20):
    return [(x+cos(a*2*pi/count)*r,z+sin(a*2*pi/count)*r) for a in range(count)]
def round_rect(w,d,r,steps=5):
    r=min(r,w*.4999,d*.4999)
    out=[]
    for i,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
        for a in np.linspace(i*pi/2,(i+1)*pi/2,steps+1):
            out.append((sx*(w*.5-r)+cos(a)*r,sy*(d*.5-r)+sin(a)*r))
    return out
