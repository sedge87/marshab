"""Geological masses, fracture surfaces and embedded PBR surface atlases."""
import bpy, bmesh, math, random
import numpy as np
from pathlib import Path
from mathutils import Vector, noise
ROOT=Path(__file__).resolve().parent
PALETTE={'basalt':(.22,.215,.205),'haematite':(.34,.18,.145),'salt':(.83,.80,.70),'silica':(.66,.65,.59),'gypsum':(.47,.27,.19),'clay':(.52,.49,.42),'magnetite':(.105,.105,.112),'rubble':(.38,.32,.27),'sand':(.55,.365,.26)}

def image(name,data):
    h,w=data.shape[:2]
    rgba=np.ones((h,w,4),np.float32);rgba[:,:,:3]=data
    im=bpy.data.images.new(name,width=w,height=h,alpha=False)
    im.pixels.foreach_set(rgba.ravel());im.pack()
    return im

def material(kind,res=1024):
    rng=np.random.default_rng(sum(map(ord,kind)))
    y,x=np.mgrid[0:res,0:res]/res
    # Multi-scale harmonics provide stable physical grain without external media.
    field=np.zeros((res,res));layers=np.zeros_like(field)
    for i in range(28):
        freq=2**rng.uniform(1,8);angle=rng.uniform(0,math.tau)
        field+=np.sin((x*np.cos(angle)+y*np.sin(angle))*freq*math.tau+rng.uniform(0,6))/(freq**.48)
    field=(field-field.mean())/(field.std()+1e-9)
    grain=rng.normal(0,1,(res,res))
    layers=np.sin(y*math.tau*57+np.sin(x*13)*.8+field*.25)
    height=field*.07+grain*.018
    if kind in ('haematite','gypsum'):height+=layers*.025
    if kind=='magnetite':height+=np.sin((y+.015*np.sin(x*22))*math.tau*24)*.19
    # Isolated vesicles have dark floors, rounded rims and rough dust-filled pockets.
    pits=np.zeros_like(field)
    if kind=='basalt':
        for i in range(340):
            px,py=rng.random(2);r=rng.uniform(.002,.018)
            xa,xb=max(0,int((px-r*1.3)*res)),min(res,int((px+r*1.3)*res)+1)
            ya,yb=max(0,int((py-r*1.3)*res)),min(res,int((py+r*1.3)*res)+1)
            q=((x[ya:yb,xa:xb]-px)/r)**2+((y[ya:yb,xa:xb]-py)/(r*.72))**2
            pits[ya:yb,xa:xb]+=np.exp(-q*3)*rng.uniform(.25,.8)
        height-=pits
    stock=np.array(PALETTE[kind]);value=np.clip(1+field*.15+grain*.035, .3,1.6)
    colour=np.clip(stock[None,None,:]*value[:,:,None],0,1)
    if kind in ('gypsum','haematite'):colour*=1+layers[:,:,None]*.035
    colour*=1-np.minimum(pits[:,:,None],.64)
    dust=np.clip((field+.4)*.11,0,.33)
    if kind=='sand':dust*=0
    colour=colour*(1-dust[:,:,None])+np.array(PALETTE['sand'])*dust[:,:,None]
    dy,dx=np.gradient(height)
    strength=38 if kind=='basalt' else 20
    normal=np.stack((-dx*strength,-dy*strength,np.ones_like(dx)),axis=2)
    normal/=np.linalg.norm(normal,axis=2)[:,:,None]
    orm=np.stack((np.clip(1-pits*.45,.4,1),np.clip(.78+field*.055+grain*.015,.35,.96),np.full_like(x,.12 if kind=='magnetite' else 0)),axis=2)
    ims=[image(kind+'_basecolor',colour),image(kind+'_normal',normal*.5+.5),image(kind+'_orm',orm)]
    for im in ims[1:]:im.colorspace_settings.name='Non-Color'
    mat=bpy.data.materials.new(kind+'_rock' if kind!='sand' else 'Drift_sand');mat.use_nodes=True
    nt=mat.node_tree;bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    nodes=[]
    for j,im in enumerate(ims):
        n=nt.nodes.new('ShaderNodeTexImage');n.image=im;n.location=(-650,250-j*270);nodes.append(n)
    nt.links.new(nodes[0].outputs[0],bs.inputs['Base Color'])
    normal_node=nt.nodes.new('ShaderNodeNormalMap');normal_node.inputs['Strength'].default_value=.65
    nt.links.new(nodes[1].outputs[0],normal_node.inputs['Color']);nt.links.new(normal_node.outputs[0],bs.inputs['Normal'])
    sep=nt.nodes.new('ShaderNodeSeparateColor');nt.links.new(nodes[2].outputs[0],sep.inputs[0])
    nt.links.new(sep.outputs[1],bs.inputs['Roughness']);nt.links.new(sep.outputs[2],bs.inputs['Metallic'])
    group=bpy.data.node_groups.get('glTF Material Output')
    if group is None:
        group=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree');group.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
    ao=nt.nodes.new('ShaderNodeGroup');ao.node_tree=group;nt.links.new(sep.outputs[0],ao.inputs[0])
    return mat

def rock(name,at,size,mat,seed,sub=3,roundness=.8):
    rng=random.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1)
    ob=bpy.context.object;ob.name=name
    shift=Vector((rng.random()*20,rng.random()*20,rng.random()*20))
    for vert in ob.data.vertices:
        v=vert.co.copy();n=noise.fractal(v*2.4+shift,.85,2.0,3)
        # Convex wind facets with small irregular breaks across the exposed face.
        for axis in range(3):v[axis]=math.copysign(abs(v[axis])**roundness,v[axis])
        vert.co=Vector((v.x*size[0],v.y*size[1],v.z*size[2]))*(1+n*.14)*.5+Vector(at)
    ob.data.materials.append(mat)
    for p in ob.data.polygons:p.use_smooth=roundness>.90
    return ob

def cells(seeds):
    """Clipped Voronoi cells form nonrepeating geological fractures."""
    polygons=[]
    boundary=[(1.32*math.cos(i*math.tau/40),1.07*math.sin(i*math.tau/40)) for i in range(40)]
    for px,py in seeds:
        poly=boundary[:]
        for qx,qy in seeds:
            if (px,py)==(qx,qy):continue
            nx,ny=qx-px,qy-py;limit=(qx*qx+qy*qy-px*px-py*py)/2
            clipped=[]
            for a,b in zip(poly,poly[1:]+poly[:1]):
                da=a[0]*nx+a[1]*ny-limit;db=b[0]*nx+b[1]*ny-limit
                if da<=0:clipped.append(a)
                if (da<0)!=(db<0):
                    t=da/(da-db);clipped.append((a[0]+t*(b[0]-a[0]),a[1]+t*(b[1]-a[1])))
            poly=clipped
            if not poly:break
        if len(poly)>2:polygons.append([(px+(x-px)*.956,py+(y-py)*.956) for x,y in poly])
    return polygons

def slab(name,outline,bottom,top,mat):
    count=len(outline)
    verts=[(x,y,bottom[i] if isinstance(bottom,list) else bottom) for i,(x,y) in enumerate(outline)]
    verts.extend((x,y,top[i] if isinstance(top,list) else top) for i,(x,y) in enumerate(outline))
    faces=[tuple(reversed(range(count))),tuple(range(count,count*2))]
    faces.extend((i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count))
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);me.materials.append(mat)
    return ob

def unwrap(ob):
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.12,island_margin=.018)
    bpy.ops.object.mode_set(mode='OBJECT')

def normalize(objects,size,buried=.15):
    coords=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
    lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
    target=Vector((size[0],size[2],size[1]+buried));scale=Vector(tuple(target[i]/(hi[i]-lo[i]) for i in range(3)))
    centre=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
    for ob in objects:
        for v in ob.data.vertices:
            p=ob.matrix_world@v.co-centre;v.co=Vector((p.x*scale.x,p.y*scale.y,p.z*scale.z-buried))
        ob.matrix_world.identity()

def triangles(objects):
    n=0
    for ob in objects:ob.data.calc_loop_triangles();n+=len(ob.data.loop_triangles)
    return n
