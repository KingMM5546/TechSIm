"""Check authored centimetre geometry, material dependencies and mesh pickup pivots."""
import json
from pathlib import Path
import struct
import numpy as np
from PIL import Image

root=Path("assets/table")
required={
    "drawer":{'Front','Runner','Rack','Cleaning','Supplies','Empty',
              'HomeDriver','HomePower','HomePick','HomeTweezers','HomeBits'},
    "tools":{'Driver','Power','Pick','Tweezers','Bits','Probes'},
    "stock":{'Swab','Tape','Paste','Ribbon'},
    "mat":{'Grid','Trays'},
    "wide":{'Wide'}
}
expected={'Driver':10.52,'Power':10.59,'Pick':6.54,'Tweezers':10.52,
          'Bits':10.116,'Probes':10.51,'Swab':6.71,'Paste':8.35,
          'Tape':4.13,'Ribbon':3.43}
textures=set()


def validate(fpath):
    data=fpath.read_bytes()
    magic,version,length,jsonlen,tag=struct.unpack_from('<4sIIII',data)
    assert magic==b'glTF' and version==2 and len(data)==length
    doc=json.loads(data[20:20+jsonlen])
    def array(index):
        a=doc['accessors'][index]
        start=doc['bufferViews'][a['bufferView']]['byteOffset']+28+jsonlen
        dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
        dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        return np.frombuffer(data,dtype,dim*a['count'],start).reshape(-1,dim)
    for t in doc.get('images',[]):
        path=root/t['uri']
        assert path.exists(),path
        assert 'mipmaps/generate=true' in Path(str(path)+'.import').read_text(),path
        textures.add(path)
    names={k['name'] for k in doc['nodes']}
    assert len(names)==len(doc['meshes'])
    if fpath.stem in required:assert required[fpath.stem]==names,(fpath,names)
    count=0
    for mesh in doc['meshes']:
        key=mesh['name']
        extents=[]
        for p in mesh['primitives']:
            pos=array(p['attributes']['POSITION'])
            normal=array(p['attributes']['NORMAL'])
            uv=array(p['attributes']['TEXCOORD_0'])
            index=array(p['indices'])
            assert len(index)%3==0 and index.max()<len(pos),(key,index.max(),len(pos))
            assert len(normal)==len(uv)==len(pos)
            assert all(np.isfinite(v).all() for v in (pos,normal,uv))
            assert (np.linalg.norm(normal,axis=1)>.992).all(),(key,"degenerate normals")
            count+=len(index)//3
            extents.append(np.vstack((pos.min(0),pos.max(0))))
        all_limits=np.vstack(extents)
        lo,hi=all_limits.min(0),all_limits.max(0)
        if key in expected:
            assert abs(lo[2])<.06 and abs(hi[2]-expected[key])<.06,(key,lo,hi)
            assert max(abs(lo[0]),abs(hi[0]))<=1.62,(key,lo,hi)
        if key in ['Grid','Wide']:
            assert np.allclose(hi,[30.5705,0,13.0705],atol=.01),hi
        if key=='Trays':
            assert 1.2<hi[1]<1.24 and -.001<=lo[1]<.1,(key,lo,hi)
    print(f'{fpath.stem:12s} {len(names):3d} nodes  {count:6d} triangles')
    return count


if __name__=='__main__':
    count=sum(validate(f) for f in sorted(root.glob('*.glb')))
    assert count>150000
    for f in textures:
        with Image.open(f) as im: im.verify()
    unused={f for f in (root/'surface').glob('*') if f.suffix!='.import'}-textures
    assert not unused,unused
    print(f'OK   {count} triangles, {len(textures)} shared maps')

