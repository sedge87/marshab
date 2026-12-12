from pathlib import Path
import struct,json,io,sys
from PIL import Image
HERE=Path(__file__).resolve().parent
OUTDOOR='--outdoor' in sys.argv
NAME='kit_equipment_bench' if OUTDOOR else 'equipment_bench'
b=(HERE/'candidate'/f'{NAME}.glb').read_bytes()
n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);binary=b[28+n:]
lo=[1e9]*3;hi=[-1e9]*3;tris=0
for node in g['nodes']:
    if 'mesh' not in node:continue
    assert node.get('translation',[0,0,0])==[0,0,0]
    assert node.get('rotation',[0,0,0,1])==[0,0,0,1]
    assert node.get('scale',[1,1,1])==[1,1,1]
    for p in g['meshes'][node['mesh']]['primitives']:
        a=g['accessors'][p['attributes']['POSITION']]
        tris+=g['accessors'][p['indices']]['count']//3
        for i in range(3):lo[i]=min(lo[i],a['min'][i]);hi[i]=max(hi[i],a['max'][i])
dims=[round(hi[i]-lo[i],5) for i in range(3)]
assert abs(dims[0]-(1.6 if OUTDOOR else 1.5))<.001 and abs(dims[2]-(1.0 if OUTDOOR else .9))<.001
if OUTDOOR:assert -.11<lo[1]<-.05 and abs(hi[1]-1.6)<.001
else:assert abs(lo[1])<.001 and abs(dims[1]-1.7)<.1
assert tris<=20000,tris
maps=[]
for im in g['images']:
    v=g['bufferViews'][im['bufferView']];start=v.get('byteOffset',0)
    img=Image.open(io.BytesIO(binary[start:start+v['byteLength']]))
    assert img.size==(1024,1024),img.size
    maps.append(dict(name=im.get('name'),size=img.size))
assert all(any(im.get('name','').endswith('_'+key) for im in g['images']) for key in ['basecolor','normal','orm']), 'Missing required PBR map'
for mat in g['materials']:
    if 'normalTexture' in mat:
        tex=g['textures'][mat['normalTexture']['index']]
        assert g['images'][tex['source']]['name'].endswith('_normal'), 'Incorrect normal texture binding'
for mat in g['materials']:
    pbr=mat.get('pbrMetallicRoughness',{})
    for slot,suffix in [('baseColorTexture','_basecolor'),('metallicRoughnessTexture','_orm')]:
        if slot in pbr:
            tex=g['textures'][pbr[slot]['index']]
            assert g['images'][tex['source']]['name'].endswith(suffix), 'Incorrect PBR texture binding'
names=[m['name'] for m in g['materials']]
if OUTDOOR:assert any('regolith' in n for n in names)
else:assert 'screen' in names and 'lamp' in names
result=dict(dimensions=dims,minimum=lo,triangles=tris,images=maps,materials=names,applied_transforms=True)
(HERE/('OUTDOOR_VALIDATION.json' if OUTDOOR else 'VALIDATION.json')).write_text(json.dumps(result,indent=2));print(json.dumps(result))
