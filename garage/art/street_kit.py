"""Local mesh workshop. +X right from the counter, +Y up and +Z toward the garage.
Uses the approved production geometry tools and material names. No image writes.
The uncompressed geometry staging file is consumed by cook.gd, never by the game.
"""
from pathlib import Path
import argparse
import struct
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'production/environment'))
from kit import *
from garden import branch,leaves,flowers

STAGE = Path(__file__).resolve().parent / '.scratch'
OUT = ROOT / 'garage/fittings'


class Mesh(Part):
    def __init__(self, file, name, at=(0,0,0), rot=None):
        super().__init__(file, name, at, rot)
        self.recenter = np.zeros(3)


class Parts(Shop):
    def __init__(self, name, sunlight=False):
        super().__init__(STAGE)
        self.pack = name
        self.shaded = sunlight
        self.names = {}
        self.spill = []

    def mat(self, name):
        if name in self.surfaces:
            return self.surfaces[name]
        i = len(self.surfaces)
        self.names[i] = name
        self.surfaces[name] = i
        opts = RECIPES.get(name,(0,.74))[2:]
        self.sizes[i] = opts[1] if opts else 1.
        if name in ('bulb','foliage','glazing','Oak twigs','flash'):
            self.unlit.add(i)
        self.j.setdefault('materials',[]).append({})
        return i

    def label(self,name,*args,**kw):
        assert name == 'Oak twigs',name
        return self.mat(name)

    def group(self, name, at=(0,0,0), rot=None):
        assert name not in (g.name for g in self.regions)
        g = Mesh(self,name,at,rot)
        self.regions.append(g)
        return g

    def movable(self, name):
        # Put unrelated pieces apart in bake space to avoid false contact shadows.
        point = np.array([30.*len(self.regions),0.,0.])
        p = self.group(name, point)
        p.recenter = point
        return p

    def light(self, pos, radius, energy):
        self.spill.append((np.array(pos),radius,energy))

    def _light(self, scene, g, i, v, n, col, rays):
        surface = self.names[i]
        if i in self.unlit:
            return
        # Ambient occlusion is sampled at local geometry vertices. Short rays
        # darken the meeting lines of concrete, windowsills, planks and jambs.
        if scene:
            origin = np.ascontiguousarray(v+.0023*n,dtype='f4')
            shade = np.zeros(len(v),dtype='f4')
            total = np.zeros(len(v),dtype='f4')
            for k in range(rays):
                a=k*2.399963
                y=1-2*(k+.5)/rays
                r=sqrt(1-y*y)
                d=np.array((cos(a)*r,y,sin(a)*r),dtype='f4')
                w=np.maximum((n*d).sum(axis=1),0)
                good=w>.003
                if not good.any():continue
                o=origin[good]
                length=2.52 if self.shaded else 1.1
                dist=scene.run(o,np.broadcast_to(d,o.shape).copy(),dists=length,query='DISTANCE')
                shade[good]+=w[good]*(1-dist/length)**1.72/(1+dist*.837)
                total += w
            occlusion=np.clip(shade/np.maximum(total,.01),0,1)
            col*=np.maximum(.155,(1-.87*occlusion)**1.29)[:,None]**np.array([[.94,1.,1.074]],'f4')
        if self.shaded:
            # Across the road the porch hoods, cast shadows and filtered skylight
            # are outside the moving garage shadow map. Bake them once at build.
            sun=np.asarray(unit([.704,.968,.551]),dtype='f4')
            lambert=np.maximum(n@sun,0.)
            lit=np.ones(len(v),dtype='f4')
            if scene:
                dist=scene.run(origin,np.broadcast_to(sun,origin.shape).copy(),dists=13.,query='DISTANCE')
                lit=np.where(dist>12.99,1.,.049)
            overhead=np.maximum(n[:,1],0.)
            dark=np.maximum(-n[:,1],0.)
            tint=np.ones_like(col)*np.array([.648,.661,.700])
            tint*=1.+.428*overhead[:,None]-.212*dark[:,None]
            tint+=(lambert*lit)[:,None]*np.array([1.251,1.091,.794])
            if surface=='lawn':
                # Falling patches of shade around each pair of street trees.
                for trunk in [-4.65,4.87]:
                    d=((v[:,0]-trunk)/2.99)**2+((v[:,2]-3.3)/2.16)**2
                    tint*=np.minimum(1.,.451+d[:,None]*.584)
            for pos,r,k in self.spill:
                d=pos-v
                m=np.maximum(.08,np.linalg.norm(d,axis=1))
                sel=m<r
                if not np.any(sel):continue
                f=np.maximum(0,(d[sel]*n[sel]).sum(axis=1)/m[sel])
                strength=(1.-m[sel]/r)**1.72*(.125+f)*k
                tint[sel]+=strength[:,None]*np.array([1.,.604,.211])
            col*=tint
        else:
            col*=np.array([1.068,1.031,.989])

    def write(self, rays=20):
        started=time.time()
        STAGE.mkdir(parents=True,exist_ok=True)
        target=STAGE/(self.pack+'.buf')
        surfaces=[]
        vertex_count=0
        triangle_count=0
        for g in self.regions:
            for i,(vs,ns,ts,uvs,cs,count) in list(g.groups.items()):
                v,n,t,uv,col=[np.ascontiguousarray(np.concatenate(x),dtype='i4' if x is ts else 'f4')
                              for x in (vs,ns,ts,uvs,cs)]
                assert np.isfinite(v).all() and np.isfinite(n).all() and np.isfinite(uv).all()
                assert len(v)==len(n)==len(col)==len(uv) and t.max()<len(v)
                # Godot consumes clockwise front faces.
                p=v[t]
                face=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
                flip=(face*n[t].mean(1)).sum(1)>0
                t[flip]=t[flip,::-1]
                t=t[np.linalg.norm(face,axis=1)>1e-12]
                if not len(t):
                    del g.groups[i]
                    continue
                g.groups[i]=(v,n,t,uv,col)
                surfaces.append((g,i,v,n,t,uv,col))
                vertex_count+=len(v)
                triangle_count+=len(t)
        print(self.pack,len(self.regions),'pieces,',vertex_count,'vertices,',triangle_count,'triangles',flush=True)
        scene=None
        if rays:
            sys.path.insert(0,str(ART/'ao'))
            from embreex.rtcore_scene import EmbreeScene
            from embreex.mesh_construction import TriangleMesh
            scene=EmbreeScene()
            trace=[TriangleMesh(scene,v,t) for g,i,v,n,t,uv,col in surfaces if i not in self.unlit]
        def string(f,s):
            data=s.encode('utf8')
            f.write(struct.pack('<I',len(data)))
            f.write(data)
        with target.open('wb') as out:
            out.write(struct.pack('<III',0x324D5354,int(self.shaded),len(self.regions)))
            for g in self.regions:
                string(out,g.name)
                out.write(struct.pack('<I',len(g.groups)))
                for i,(v,n,t,uv,col) in g.groups.items():
                    self._light(scene,g,i,v,n,col,rays)
                    v=v-g.recenter
                    srgb=np.where(col<.0031308,col*12.92,1.055*np.maximum(col,0)**(1/2.4)-.055)
                    rgba=np.ones((len(v),4),dtype='f4')
                    rgba[:,:3]=np.clip(srgb,0,1)
                    string(out,self.names[i])
                    out.write(struct.pack('<II',len(v),len(t)*3))
                    for a in (v,n,uv,rgba,t):
                        out.write(np.asarray(a,dtype='<i4' if a is t else '<f4').tobytes())
        print('Staged',target.name,round(time.time()-started,2),'s',flush=True)


def command():
    parser=argparse.ArgumentParser()
    parser.add_argument('--rays',type=int,default=24)
    parser.add_argument('--only',default='')
    args=parser.parse_args()
    assert 0<=args.rays<=128
    return args
