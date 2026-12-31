"""Give the original workshop meter a working selector, preserving its exact finish.

Run from the source root with Python + NumPy. Only the moving surfaces
are detached. Their vertices, normals, textures, colours and contact
shadow come from the same immutable original. See table/instruments.py.
"""
from pathlib import Path
import copy
import json
import struct
from math import cos, sin, radians
import numpy as np

table = Path('assets/table')
data = (table/'meter.glb').read_bytes()
assert data[:4]==b'glTF' and len(data)==struct.unpack_from('<I',data,8)[0]
jp = 20 + struct.unpack_from('<I',data,12)[0]
doc = json.loads(data[20:jp])
assert data[jp+4:jp+8]==b'BIN\0' and len(doc['nodes'])==len(doc['meshes'])==1
binary = bytearray(data[jp+8:])
def read(index):
    accessor=doc['accessors'][index]
    view=doc['bufferViews'][accessor['bufferView']]
    offset=view['byteOffset']+accessor.get('byteOffset',0)
    width={'VEC3':3,'VEC2':2,'SCALAR':1}[accessor['type']]
    dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[accessor['componentType']]
    assert 'byteStride' not in view
    v=np.frombuffer(binary,dtype=dtype,count=accessor['count']*width,offset=offset)
    return v.reshape(-1,width).copy()
def add(buf,index,attr):
    buf=np.ascontiguousarray(buf)
    binary.extend(bytes(-len(binary)%4))
    a=doc['accessors'][index].copy()
    a.update(bufferView=len(doc['bufferViews']),byteOffset=0,count=len(buf))
    if 'min' in a or attr=='POSITION':
        a.update(min=buf.min(axis=0).tolist(),max=buf.max(axis=0).tolist())
    doc['bufferViews'].append(dict(buffer=0,byteOffset=len(binary),byteLength=buf.nbytes))
    binary.extend(buf.tobytes())
    doc['accessors'].append(a)
    return len(doc['accessors'])-1
angle=radians(57)
face=np.array([[1.,0.,0.],[0.,cos(angle),-sin(angle)],[0.,sin(angle),cos(angle)]])
grip=.67
zero=np.array([[cos(grip),0.,sin(grip)],[0.,1.,0.],[-sin(grip),0.,cos(grip)]])
center=[0,4.90,.43]+face@np.array([0.,1.128,1.38])
fixed,moving=[],[]
total=0
for prim in doc['meshes'][0]['primitives']:
    material=doc['materials'][prim['material']]['name']
    tri=read(prim['indices']).reshape(-1,3)
    total+=len(tri)
    if material not in ['black_metal','grip','gold_edge']:
        fixed.append(prim)
        continue
    verts=read(prim['attributes']['POSITION'])
    p=(verts-center)@face@zero
    inside=(np.linalg.norm(p[:,[0,2]],axis=1)<1.65)&(p[:,1]>-.02)&(p[:,1]<.90)
    assert (inside[tri].any(axis=1)==inside[tri].all(axis=1)).all()
    mask=inside[tri[:,0]]
    print(material,int(mask.sum()),len(mask))
    assert mask.any()
    if material=='grip':assert mask.all()
    if material=='gold_edge':
        assert np.allclose(p[inside].min(axis=0)+p[inside].max(axis=0),[0.,1.66,-2.218],atol=.001)
    for select,assembly in ((mask,moving),(~mask,fixed)):
        if not select.any():continue
        idx,inverse=np.unique(tri[select].reshape(-1),return_inverse=True)
        child=copy.deepcopy(prim)
        for attr,index in prim['attributes'].items():
            v=read(index)[idx]
            if assembly is moving:
                if attr=='POSITION':v=p[idx].astype(v.dtype)
                if attr=='NORMAL':v=(v@face@zero).astype(v.dtype)
            child['attributes'][attr]=add(v,index,attr)
        child['indices']=add(inverse.reshape(-1,1).astype(tri.dtype),prim['indices'],'')
        assembly.append(child)
assert sum(doc['accessors'][prim['indices']]['count'] for prim in fixed+moving)==total*3
doc['meshes'][0]['primitives']=fixed
doc['meshes'].append({'name':'Range selector','primitives':moving})
doc['nodes'].append({'name':'Selector','mesh':1,'translation':center.tolist(),
                     'rotation':[sin(angle/2),0,0,cos(angle/2)]})
doc['scenes'][0]['nodes'].append(1)
# Drop superseded interleaved storage and leave all new views aligned.
indices={}
def keep(index):
    if index not in indices:indices[index]=len(indices)
    return indices[index]
for prim in fixed+moving:
    prim['attributes']={k:keep(v) for k,v in prim['attributes'].items()}
    prim['indices']=keep(prim['indices'])
doc['accessors']=[doc['accessors'][i] for i in indices]
out=bytearray()
views=[]
for segment in doc['accessors']+doc['images']:
    if 'bufferView' not in segment:continue
    view=doc['bufferViews'][segment['bufferView']].copy()
    segment['bufferView']=len(views)
    start=view['byteOffset']
    view['byteOffset']=len(out)
    views.append(view)
    out+=binary[start:start+view['byteLength']]
    out+=bytes(-len(out)%4)
doc['buffers']=[{'byteLength':len(out)}]
doc['bufferViews']=views
meta=json.dumps(doc,separators=(',',':')).encode()
meta+=b' '*(-len(meta)%4)
raw=struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(out),len(meta),b'JSON')+meta+struct.pack('<I4s',len(out),b'BIN\0')+out
(table/'dm220.glb').write_bytes(raw)
print('Preserved',total,'triangles.',len(raw),'bytes.')
