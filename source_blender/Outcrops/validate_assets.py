"""Validate embedded glTF payloads and geometry without relying on Blender state."""
import json,struct,math
from pathlib import Path
HERE=Path(__file__).resolve().parent
contract=json.loads((HERE/'production_contract.json').read_text(encoding='utf-8-sig'))
reports=[]
for p in sorted((HERE/'candidate').glob('*.glb')):
    raw=p.read_bytes();length=struct.unpack_from('<I',raw,12)[0]
    d=json.loads(raw[20:20+length]);blob=raw[28+length:]
    triangles=sum(d['accessors'][pr['indices']]['count']//3 for m in d['meshes'] for pr in m['primitives'])
    chunk=p.stem.startswith('chunk_');kind=p.stem.split('_',1)[1]
    target=contract['chunk'] if chunk else contract['rubble'] if kind=='rubble' else contract['outcrops'][kind]
    max_tri=2000 if chunk else 6000 if kind=='rubble' else 15000
    assert triangles<=max_tri,(p.name,triangles)
    lo=[math.inf]*3;hi=[-math.inf]*3
    for n in d['nodes']:
        assert n.get('translation',[0,0,0])==[0,0,0],n
        assert n.get('scale',[1,1,1])==[1,1,1],n
        assert n.get('rotation',[0,0,0,1])==[0,0,0,1],n
    for m in d['meshes']:
        for pr in m['primitives']:
            a=d['accessors'][pr['attributes']['POSITION']]
            for j in range(3):lo[j]=min(lo[j],a['min'][j]);hi[j]=max(hi[j],a['max'][j])
            assert 'TEXCOORD_0' in pr['attributes'] and 'NORMAL' in pr['attributes']
    buried=0 if chunk else .15
    assert abs(lo[1]+buried)<.001,(p.name,lo)
    measured=[hi[0]-lo[0],hi[1],hi[2]-lo[2]]
    assert all(abs(a-b)<.001 for a,b in zip(target,measured)),(p.name,target,measured)
    for m in d['materials']:
        assert any(s in m['name'] for s in ['rock','sand','regolith','soil']),m['name']
        assert 'baseColorTexture' in m['pbrMetallicRoughness']
        assert 'metallicRoughnessTexture' in m['pbrMetallicRoughness'] and 'normalTexture' in m and 'occlusionTexture' in m
    sizes=[]
    for im in d['images']:
        assert 'uri' not in im
        bv=d['bufferViews'][im['bufferView']];w,h=struct.unpack_from('>II',blob,bv.get('byteOffset',0)+16)
        assert max(w,h)<=(1024 if chunk else 2048)
        sizes.append([w,h])
    reports.append(dict(file=p.name,triangles=triangles,bounds=[lo,hi],dimensions=measured,images=sizes))
(HERE/'VALIDATION.json').write_text(json.dumps(reports,indent=2))
print('Validated',len(reports),'assets')
