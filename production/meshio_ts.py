"""Small binary GLTF pipeline for the single-mesh Runway handoff.
Run from the repository root with Python 3.13. One unit is one meter.
"""
from pathlib import Path
import io,struct,json,sys,math
import numpy as np
from PIL import Image,ImageDraw

class Raw:
    def __init__(self,path):
        self.path=Path(path)
        f=self.path.open('rb')
        assert f.read(4)==b'glTF'
        f.seek(12)
        n,t=struct.unpack('<II',f.read(8))
        self.j=json.loads(f.read(n))
        n,t=struct.unpack('<II',f.read(8))
        self.b=f.read(n)
        f.close()
        self.p=self.j['meshes'][0]['primitives'][0]
        self.verts=self.attr('POSITION')
        self.normal=self.attr('NORMAL')
        self.uv=self.attr('TEXCOORD_0')
        self.faces=self.read(self.p['indices']).reshape((-1,3)).astype(np.int32)
        node=next(n for n in self.j['nodes'] if 'mesh' in n)
        matrix=np.array(node.get('matrix',np.eye(4))).reshape(4,4).T
        self.verts=self.verts @ matrix[:3,:3].T+matrix[:3,3]
        self.v=self.verts.copy()
    def attr(self,name):
        return self.read(self.p['attributes'][name])
    def read(self,i):
        a=self.j['accessors'][i]
        view=self.j['bufferViews'][a['bufferView']]
        typ=np.dtype({5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'}[a['componentType']])
        size={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        v=np.ndarray((a['count'],size),dtype=typ,buffer=self.b,offset=view.get('byteOffset',0)+a.get('byteOffset',0),strides=(view.get('byteStride',size*typ.itemsize),typ.itemsize))
        if a.get('normalized'):
            return np.maximum(v.astype(np.float32)/np.iinfo(typ).max,-1)
        return v.copy()
    def img(self,i):
        src=self.j['images'][self.j['textures'][i]['source']]
        bf=self.j['bufferViews'][src['bufferView']]
        off=bf.get('byteOffset',0)
        return Image.open(io.BytesIO(self.b[off:off+bf['byteLength']]))
    def orient(self,turn=0,height=None):
        a=math.radians(turn)
        self.rot=np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])
        self.v=self.verts @ self.rot.T
        if height: self.v*=height/np.ptp(self.v[:,1])
        self.v-=(self.v.min(0)+self.v.max(0))*.5
        self.v[:,1]-=self.v[:,1].min()
        return self
    def render(self,name,views=(90,-90,0),size=640,bounds=None,grid=False):
        import cv2
        col=self.img(0)
        col.thumbnail((2048,2048))
        tex=np.asarray(col.convert('RGB'))
        uv=np.mod(self.uv,1)
        color=tex[(uv[:,1]*tex.shape[0]).astype(int),(uv[:,0]*tex.shape[1]).astype(int)]
        v=self.v
        if bounds is None: bounds=(0,v[:,1].max()/2, max(np.ptp(v,axis=0))*1.06)
        cx,cy,width=bounds
        whole=Image.new('RGB',(len(views)*size,size))
        for n,deg in enumerate(views):
            img=np.full((size,size,3),225,dtype=np.uint8)
            r=math.radians(deg)
            front=np.array([-math.sin(r),0,math.cos(r)])
            right=np.array([math.cos(r),0,math.sin(r)])
            xy=(np.stack((v@right-cx,cy-v[:,1]),1)/width+.5)*size
            proj=xy[self.faces]
            ok=(proj.max(1)>=0).all(1)&(proj.min(1)<size).all(1)
            f=self.faces[ok]
            z=(v@front)[f].mean(1)
            normals=self.normal @ self.rot.T
            light=(0.66+0.38*np.maximum(0,normals@(front*.68-right*.32+[0,.58,0])))
            colors=np.minimum(255,(color*light[:,None])[f].mean(1)).astype(int).tolist()
            pts=(proj[ok]*8+.5).astype(np.int32)
            for i in z.argsort():
                cv2.fillConvexPoly(img,pts[i],colors[i],shift=3)
            if grid:
                for k in range(-12,24):
                    x,y=((np.array([k*.1-cx,cy-k*.1])/width+.5)*size).astype(int)
                    if x in range(size):
                        img[:,x]=img[:,x]*.72+[55,10,10]
                        cv2.putText(img,str(k),(x+1,14),0,.34,(60,0,10))
                    if y in range(size):
                        img[y]=img[y]*.72+[55,10,10]
                        cv2.putText(img,str(k),(2,y-2),0,.34,(60,0,10))
            whole.paste(Image.fromarray(img),(n*size,0))
        whole.save(name)
if __name__=='__main__':
    for path in sys.argv[1:]:
        obj=Raw(path).orient()
        print(path,obj.v.min(0),obj.v.max(0),[obj.img(i).size for i in range(len(obj.j['textures']))])
        obj.render(Path(path).with_suffix('.jpg'),grid=True)
