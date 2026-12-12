"""Section lofts, pressed plates, profile turns and tube bends for the trike."""
import math
from math import sin,cos,pi,tau
from pathlib import Path
import bpy,bmesh
from mathutils import Vector,Matrix
import numpy as np

HERE=Path(__file__).resolve().parent
SHELL,GRAPH,ALLOY,TYRE,SEAT,FRAME,SEAL,DUST,ACCENT,GLASS,LIGHT,TAIL,DISPLAY,CELL=range(14)
NAMES=["shell_white_ceramic","graphite_powdercoat","metal_satin_alloy","rubber_tyre","graphite_seat_weave","frame_anodised","rubber_seal","regolith_oxide","orange_enamel","dark_glass_optical","led_work","led_tail_red","screen_teal","solar_glass"]
MATS=[]
def finishes():
    images={}
    for key in ("basecolor","orm","normal"):
        im=bpy.data.images.load(str(HERE/"finishes"/f"cargo_trike_{key}.png"))
        if key!="basecolor": im.colorspace_settings.name="Non-Color"
        im.pack(); images[key]=im
    group=bpy.data.node_groups.new("glTF Material Output","ShaderNodeTree")
    group.interface.new_socket(name="Occlusion",in_out="INPUT",socket_type="NodeSocketFloat")
    for i,name in enumerate(NAMES):
        mat=bpy.data.materials.new(name); mat.use_nodes=True; MATS.append(mat)
        nt=mat.node_tree; bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
        if i<8:
            nodes={}
            for j,(k,im) in enumerate(images.items()):
                node=nt.nodes.new("ShaderNodeTexImage"); node.image=im; nodes[k]=node;node.location=(-680,300-j*305)
            nt.links.new(nodes["basecolor"].outputs[0],bs.inputs["Base Color"])
            separate=nt.nodes.new("ShaderNodeSeparateColor");separate.location=(-340,-80)
            nt.links.new(nodes["orm"].outputs[0],separate.inputs[0])
            for ch,key in ((1,"Roughness"),(2,"Metallic")): nt.links.new(separate.outputs[ch],bs.inputs[key])
            ao=nt.nodes.new("ShaderNodeGroup");ao.node_tree=group;ao.location=(-100,-310);nt.links.new(separate.outputs[0],ao.inputs["Occlusion"])
            bump=nt.nodes.new("ShaderNodeNormalMap");bump.location=(-310,-480);bump.inputs["Strength"].default_value=.35
            nt.links.new(nodes["normal"].outputs[0],bump.inputs["Color"]);nt.links.new(bump.outputs[0],bs.inputs["Normal"])
        else:
            color,metal,rough,emission=[
                ((.815,.254,.060),.19,.46,0),((.033,.065,.075),.56,.17,0),
                ((.92,.84,.63),.13,.19,2.1),((.59,.044,.016),.12,.25,1.25),
                ((.31,.72,.74),.16,.25,.60),((.023,.054,.096),.58,.22,0)][i-8]
            for key,val in (("Base Color",(*color,1)),("Metallic",metal),("Roughness",rough),("Emission Color",(*color,1)),("Emission Strength",emission)): bs.inputs[key].default_value=val
            mat.diffuse_color=(*color,1)

def collection(name):
    c=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(c);return c
class Assembly:
    """A functional, editable mesh. Independent solids retain their own UV islands."""
    def __init__(self,name,col,origin=(0,0,0),parent=None):
        self.name=name;self.col=col;self.origin=Vector(origin);self.parent=parent
        self.verts=[];self.faces=[];self.uv=[];self.ids=[];self.smooth=[]
    def part(self,verts,faces,mat,smooth=False):
        off=len(self.verts);v=np.array(verts,dtype=float); lo=v.min(0);span=np.maximum(v.max(0)-lo,.028)
        self.verts.extend([tuple(Vector(p)-self.origin) for p in v])
        for fi,f in enumerate(faces):
            if len(f)<3: continue
            finish=mat[fi] if isinstance(mat,list) else mat
            norm=np.cross(v[f[1]]-v[f[0]],v[f[-1]]-v[f[0]])
            axis=int(np.argmax(np.abs(norm))); a,b=[(1,2),(0,2),(0,1)][axis]
            tile=min(finish,7)*2 + int(norm[2]>.45*max(np.linalg.norm(norm),1e-12))
            self.faces.append(tuple(off+i for i in f));self.ids.append(finish);self.smooth.append(smooth)
            self.uv.append([((tile%4+.008+.984*(v[i,a]-lo[a])/span[a])/4,1-(tile//4+.992-.984*(v[i,b]-lo[b])/span[b])/4) for i in f])
    def finish(self):
        me=bpy.data.meshes.new(self.name); me.from_pydata(self.verts,[],self.faces);me.update()
        ob=bpy.data.objects.new(self.name,me);self.col.objects.link(ob)
        if self.parent: ob.parent=self.parent
        ob.location=self.origin-(self.parent.matrix_world.translation if self.parent else Vector((0,0,0)))
        ids=sorted(set(self.ids))
        for idx in ids: me.materials.append(MATS[idx])
        uv=me.uv_layers.new(name="Finish atlas")
        for p,m,s,uvs in zip(me.polygons,self.ids,self.smooth,self.uv):
            p.material_index=ids.index(m);p.use_smooth=s
            for k,xy in zip(p.loop_indices,uvs): uv.data[k].uv=xy
        bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
        me.set_sharp_from_angle(angle=math.radians(43));me.update()
        bpy.context.view_layer.update()
        return ob
def bridge(rings,closed=False,caps=True):
    n=len(rings[0]); v=[p for ring in rings for p in ring]; f=[]
    for j in range(len(rings) if closed else len(rings)-1):
        k=(j+1)%len(rings)
        f.extend([(j*n+i,j*n+(i+1)%n,k*n+(i+1)%n,k*n+i) for i in range(n)])
    if caps and not closed: f.extend([tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))])
    return v,f
def loft(A,rings,mat,smooth=False,closed=False,caps=True):
    A.part(*bridge(rings,closed,caps),mat,smooth)
def cham(x,y,w,d,c):
    c=min(c,w*.44,d*.44);a=w/2;b=d/2
    return [(x+u,y+v) for u,v in [(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),(a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)]]
def deck(A,x,y,z,w,d,h,mat,c=.018,edge=.004):
    e=min(edge,h*.40,w*.1,d*.1)
    if h<=.016 or min(w,d)<.057:
        if min(w,d)<.012:
            outline=[(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]
        else:
            outline=cham(x,y,w,d,c)
        loft(A,[[(a,b,Z) for a,b in outline] for Z in [z-h/2,z+h/2]],mat)
        return
    rings=[[(a,b,Z) for a,b in cham(x,y,w-2*t,d-2*t,c)] for Z,t in [(z-h/2,e),(z-h/2+e,0),(z+h/2-e,0),(z+h/2,e)]]
    loft(A,rings,mat)
def extrusion(A,outline,axis,low,high,mat):
    def p(u,v,w): return (w,u,v) if axis==0 else ((u,w,v) if axis==1 else (u,v,w))
    loft(A,[[p(u,v,w) for u,v in outline] for w in [low,high]],mat)
def beam(A,a,b,r,mat,n=10,r2=None):
    if r<.014: n=min(n,8)
    a,b=Vector(a),Vector(b);axis=(b-a).normalized();u=axis.orthogonal().normalized();v=axis.cross(u)
    loft(A,[[tuple(p+rad*(u*cos(i*tau/n)+v*sin(i*tau/n))) for i in range(n)] for p,rad in [(a,r),(b,r if r2 is None else r2)]],mat,n>7)
def tube(A,points,r,mat,n=8,closed=False):
    pts=[Vector(p) for p in points]; rings=[];u=None
    for i,p in enumerate(pts):
        a=pts[(i-1)%len(pts)] if i or closed else p
        b=pts[(i+1)%len(pts)] if i<len(pts)-1 or closed else p
        t=((p-a).normalized()+(b-p).normalized()).normalized()
        u=t.orthogonal().normalized() if u is None else (u-t*u.dot(t)).normalized()
        v=t.cross(u);rings.append([tuple(p+r*(u*cos(j*tau/n)+v*sin(j*tau/n))) for j in range(n)])
    loft(A,rings,mat,True,closed,not closed)
def turn(A,ctr,profile,mat,n=48):
    x,y,z=ctr
    if max(r for s,r in profile)<.28: n=min(n,32)
    loft(A,[[(x+s,y+r*sin(i*tau/n),z+r*cos(i*tau/n)) for i in range(n)] for s,r in profile],mat,True,True,False)
def bolt(A,p,axis,size=.012):
    p=Vector(p); d=Vector(axis).normalized()
    beam(A,p,p+d*size*.3,size,GRAPH,10)
    beam(A,p+d*size*.3,p+d*size*.70,size*.82,ALLOY,6)
    beam(A,p+d*size*.70,p+d*size*.75,size*.37,SEAL,6)
def yz_shell(A,sections,mat):
    # Each transverse section describes a pressed shell with turned shoulders.
    rings=[]
    for y,w,low,high in sections:
        h=high-low
        rings.append([(x,y,z) for x,z in [(-w*.78,low),(w*.78,low),(w,low+.25*h),(w,high-.35*h),(w*.78,high),(-w*.78,high),(-w,high-.35*h),(-w,low+.25*h)]])
    loft(A,rings,mat)
def lerp(a,b,t): return tuple(Vector(a).lerp(Vector(b),t))
