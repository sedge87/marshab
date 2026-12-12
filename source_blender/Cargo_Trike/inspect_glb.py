"""Inspect triangle primitives and world-space vertices in the exported GLB (stdlib only)."""
import json,math,struct,sys
from pathlib import Path
path=Path(sys.argv[1])
data=path.read_bytes()
length=struct.unpack_from("<I",data,12)[0]
doc=json.loads(data[20:20+length]);binary=data[28+length:]
nodes=doc["nodes"]
def positions(accessor):
    ac=doc["accessors"][accessor];bv=doc["bufferViews"][ac["bufferView"]]
    assert ac["componentType"]==5126 and ac["type"]=="VEC3"
    return [struct.unpack_from("<3f",binary,bv.get("byteOffset",0)+ac.get("byteOffset",0)+i*bv.get("byteStride",12)) for i in range(ac["count"])]
bounds=[[float("inf")]*3,[-float("inf")]*3]; pivots={}; counts={}; radii={}
def visit(index,offset=(0,0,0),parent=None):
    n=nodes[index]
    assert "matrix" not in n and n.get("scale",[1,1,1])==[1,1,1] and n.get("rotation",[0,0,0,1])==[0,0,0,1],n["name"]
    offset=tuple(a+b for a,b in zip(offset,n.get("translation",[0,0,0])))
    pivots[n["name"]]=(parent,offset)
    if "mesh" in n:
        counts[n["name"]]=0
        for p in doc["meshes"][n["mesh"]]["primitives"]:
            assert p.get("mode",4)==4 and "TEXCOORD_0" in p["attributes"]
            counts[n["name"]]+=doc["accessors"][p["indices"]]["count"]//3
            for v in positions(p["attributes"]["POSITION"]):
                if n["name"] in ("Wheel_FC","Wheel_RL","Wheel_RR"):
                    radii[n["name"]]=max(radii.get(n["name"],0),math.hypot(v[1],v[2]))
                for j in range(3):
                    a=v[j]+offset[j];bounds[0][j]=min(bounds[0][j],a);bounds[1][j]=max(bounds[1][j],a)
    for k in n.get("children",[]):visit(k,offset,n["name"])
for i in doc["scenes"][doc.get("scene",0)]["nodes"]:visit(i)
contract={"Wheel_FC":(0,.42,.95),"Wheel_RL":(-.80,.42,-.95),"Wheel_RR":(.80,.42,-.95),"Steer_FC":(0,1.02,.73),"Steering_Yoke":(0,1.22,.67),"Board_Left":(-.2,.275,.3),"Board_Right":(.2,.275,.3),"Cargo_Rack":(0,0,0)}
for name,p in contract.items():assert math.dist(pivots[name][1],p)<.00001,(name,pivots[name])
assert pivots["Wheel_FC"][0]=="Steer_FC"
sizes=[bounds[1][j]-bounds[0][j] for j in range(3)]
assert all(abs(a-b)<.00001 for a,b in zip(sizes,(1.93,1.30,2.74))),sizes
assert abs(bounds[0][1])<.00001 and all(abs(r-.42)<.00001 for r in radii.values())
assert sum(counts.values())<=30000
for m in doc["materials"]:
    pbr=m["pbrMetallicRoughness"]
    if "baseColorTexture" in pbr:
        assert "metallicRoughnessTexture" in pbr and "normalTexture" in m and "occlusionTexture" in m,m["name"]
textures=[]
for im in doc["images"]:
    assert "uri" not in im
    v=doc["bufferViews"][im["bufferView"]];start=v.get("byteOffset",0); w,h=struct.unpack_from(">II",binary,start+16)
    assert max(w,h)<=2048
    textures.append((im["name"],w,h))
print(json.dumps(dict(file=path.name,triangles=sum(counts.values()),triangles_by_part=counts,extent_XYZ=sizes,bounds=bounds,wheel_radii=radii,pivots={k:pivots[k] for k in contract},materials=[m["name"] for m in doc["materials"]],embedded_images=textures),indent=2))
