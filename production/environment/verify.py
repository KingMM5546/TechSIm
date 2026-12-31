"""Static validation for baked room and driveway GLBs. Run before a clean import."""
import argparse
import json
import struct
import hashlib
from pathlib import Path
import numpy as np
from PIL import Image

parser=argparse.ArgumentParser()
parser.add_argument('--out',type=Path,default=Path('assets/environment'))
parser.add_argument('--compare',type=Path,help='optional independent second bake')
params=parser.parse_args()
textures=set()

def inspect(path):
    with path.open('rb') as f:
        magic,version,length,size,chunk=struct.unpack('<4s4I',f.read(20))
        assert (magic,version,length,chunk)==(b'glTF',2,path.stat().st_size,0x4e4f534a)
        doc=json.loads(f.read(size))
        n,chunk=struct.unpack('<II',f.read(8))
        assert chunk==0x004e4942 and n==doc['buffers'][0]['byteLength']
        data=f.read(n)
        assert len(data)==n
    def accessor(index):
        entry=doc['accessors'][index]
        view=doc['bufferViews'][entry['bufferView']]
        dt={5123:'<u2',5125:'<u4',5126:'<f4'}[entry['componentType']]
        dims={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[entry['type']]
        array=np.ndarray((entry['count'],dims),dtype=dt,buffer=data,offset=view['byteOffset'])
        assert np.isfinite(array).all() and array.nbytes==view['byteLength']
        return array
    names=set()
    triangles=0
    surfaces=0
    vertex_count=0
    for mesh in doc['meshes']:
        assert mesh['name'] not in names and not mesh['name'].startswith('Proxy')
        names.add(mesh['name'])
        for surface in mesh['primitives']:
            attrs=surface['attributes']
            pos=accessor(attrs['POSITION'])
            uv=accessor(attrs['TEXCOORD_0'])
            normal=accessor(attrs['NORMAL'])
            assert len(pos)==len(uv)==len(normal)
            assert np.allclose(np.linalg.norm(normal,axis=1),1.,atol=.002)
            if 'COLOR_0' in attrs:
                color=accessor(attrs['COLOR_0'])
                assert len(color)==len(pos) and color.min()>=0.
            indices=accessor(surface['indices']).reshape(-1,3)
            assert indices.max()<len(pos) and indices.min()>=0
            assert surface['material']<len(doc['materials'])
            triangles+=len(indices)
            vertex_count+=len(pos)
            surfaces+=1
    for asset in doc['images']:
        tex=Path(asset['uri'])
        assert tex.parent==Path('surface') and tex.suffix in ('.jpg','.png')
        with Image.open(path.parent/tex) as im:
            assert max(im.size)<=2048 and min(im.size)>0
            im.verify()
        textures.add(tex)
    if path.stem=='garage':
        assert {'Intake and pickup','Tagged storage','Repair bench','Supply','Reading corner',
                'Supply clock','Intake tray','Espresso and display','Founders collection'}<=names
    else:
        assert {'Sky neighborhood','Oak 0','Garden -1','Garden 1'}<=names
    print(path.name, len(names),'zones,',surfaces,'surfaces,',vertex_count,'vertices,',triangles,'triangles')

for model in ('garage.glb','street.glb'):
    inspect(params.out/model)
assert (params.out/'atelier.hdr').is_file()
print(len(textures),'unique textures, 1 HDR panorama')
for path in [Path('garage.glb'),Path('street.glb'),Path('atelier.hdr')]+sorted(textures):
    data=(params.out/path).read_bytes()
    if params.compare:
        assert data==(params.compare/path).read_bytes(),'different bake output '+str(path)
    if not path.parent.name:print(path,hashlib.sha256(data).hexdigest())
if params.compare:print('Independent bakes match byte-for-byte')
