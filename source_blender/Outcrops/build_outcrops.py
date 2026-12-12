"""Build each mineral as a distinct geological form, then its fracture chunk."""
import sys,json
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from geology import *
CONTRACT=json.loads((HERE/'production_contract.json').read_text(encoding='utf-8-sig'))
for directory in ['candidate','previews','blend']:(HERE/directory).mkdir(exist_ok=True)

def construct(kind,chunk=False):
    rng=random.Random(801+sum(map(ord,kind)))
    mat=material(kind);sand=material('sand');parts=[]
    def add(at,size,seed,sub=3,roundness=.8,m=None):
        ob=rock(kind+'_rock',at,size,m or mat,seed,sub,roundness);parts.append(ob);return ob
    if chunk:
        ob=add((0,0,.09),(.30,.22,.20),31,4,.66)
        for v in ob.data.vertices:
            if v.co.x>.055:v.co.x=.055+.19*(v.co.z-.08)
        if kind in ('salt','clay'): 
            for v in ob.data.vertices:v.co.z*=.65
        if kind=='silica':
            for i in range(7):add((rng.uniform(-.11,.1),rng.uniform(-.07,.07),.10),(.07,.065,.08),i+60,2,.96)
        if kind=='haematite':
            berry=material('magnetite')
            for i in range(32):add((rng.uniform(-.10,.07),-.072,rng.uniform(.03,.14)),(.005,.005,.005),i+90,1,1,m=berry)
        if kind=='gypsum':
            vein=material('salt')
            for j in range(6):
                z=.023+j*.021;x=-.064+j*.016
                ob=slab('Fracture_vein_rock',[(x-.003,-.075),(x+.006,-.074),(x+.024,-.064),(x+.017,-.067)],z,z+.026,vein);parts.append(ob)
        if kind in ('salt','clay'):
            for i in range(6):
                a=i*math.tau/6;x=.065*math.cos(a);y=.047*math.sin(a)
                ob=slab('Fracture_flake_rock',[(x-.04,y-.027),(x+.032,y-.024),(x+.040,y+.012),(x+.004,y+.031),(x-.034,y+.019)],.070,.080+rng.uniform(0,.013),mat);parts.append(ob)
        return parts
    if kind=='basalt':
        for i,(at,sz) in enumerate([((-.45,.08,.64),(1.30,1.31,1.62)),((.58,.24,.47),(1.12,1.05,1.13)),((.16,-.63,.22),(.94,.79,.65)),((-.85,-.57,.16),(.66,.59,.49))]):
            add(at,sz,i+44,4,.58)
    elif kind=='haematite':
        for i,(at,sz) in enumerate([((-.29,.13,.45),(1.62,1.30,1.01)),((.73,.04,.29),(.98,1.18,.70)),((-.70,-.51,.14),(.90,.72,.38))]):
            ob=add(at,sz,i+22,5,.64)
            for v in ob.data.vertices:
                z=v.co.z;phase=z*81+math.sin(v.co.x*3)*.55
                erosion=.013*math.sin(phase)+.009*math.sin(phase*2.4)
                v.co.y+=erosion;v.co.x+=erosion*.6
        # Five millimetre spherules weather out of the ledge and collect in the apron.
        sphere_mat=material('magnetite')
        for i in range(340):
            x=rng.uniform(-1.15,1.1);y=rng.uniform(-.85,.76);z=.035
            if i<210:
                y=-.76+rng.uniform(-.035,.025);z=rng.uniform(.1,.9)
            add((x,y,z),(.0055,.0055,.0055),i+200,1,1,m=sphere_mat)
    elif kind in ('salt','clay'):
        add((0,0,.12),(2.6,2.2,.47),45,4,.99)
        # Individually lifted crust plates create true cracks and shadowed joints.
        seeds=[]
        for i in range(100):
            x,y=rng.uniform(-1.32,1.32),rng.uniform(-1.07,1.07)
            if (x/1.32)**2+(y/1.07)**2<.98:seeds.append((x,y))
        for outline in cells(seeds):
            top=[];bottom=[]
            offset=rng.uniform(-.009,.016)
            for x,y in outline:
                radial=(x/1.35)**2+(y/1.1)**2
                z=.10+.32*max(0,1-radial)**.6+offset
                top.append(z+rng.uniform(0,.016));bottom.append(z-.045)
            ob=slab('Crust_plate_'+kind,outline,bottom,top,mat);parts.append(ob)
        for i in range(15):add((rng.uniform(-1.1,1.1),rng.choice([-1,1])*.95,.04),(.23,.19,.07),i+88,2,.45)
    elif kind=='silica':
        dark=material('basalt')
        add((0,0,.05),(1.8,1.5,.40),12,4,.58,m=dark)
        for i in range(19):
            angle=i*2.399;r=.76*math.sqrt((i+.5)/19)
            x=r*math.cos(angle);y=r*.8*math.sin(angle);h=rng.uniform(.24,.72)*(1.2-r*.4)
            add((x,y,h*.36),(.30,.27,h*.80),i+45,3,.95)
            for j in range(10):
                a=j*2.4;s=rng.uniform(.12,.24)
                add((x+math.cos(a)*.12,y+math.sin(a)*.1,h*.57+rng.uniform(-.08,.16)),(s,s*.86,s*.83),i*19+j,2,1.0)
    elif kind=='gypsum':
        # A single inclined mudstone slab, with lamination cut into its exposed
        # face. Its veins are sampled onto the same face function.
        def face_y(x,z):
            erosion=noise.fractal(Vector((x*5,z*5,4.71)),.8,2.1,3)*.055
            return -.40+.25*z+.005*math.sin(z*95+x*.6)+erosion
        verts=[];faces=[];nx=68;nz=42
        for side in [0,1]:
            for j in range(nz+1):
                z=1.46*j/nz
                width=.95-.10*z+.075*math.sin(z*7)+.025*math.sin(z*29)
                for i in range(nx+1):
                    x=width*(2*i/nx-1)
                    zz=z+(j/nz)**6*(.085*math.sin(x*4)+.031*math.sin(x*18))
                    verts.append((x,face_y(x,zz)+side*(.54+.03*math.sin(x*13+z*6)),zz))
        count=(nx+1)*(nz+1)
        for side in [0,1]:
            for j in range(nz):
                for i in range(nx):
                    k=side*count+j*(nx+1)+i
                    f=(k,k+1,k+nx+2,k+nx+1);faces.append(f if side==0 else tuple(reversed(f)))
        edge=list(range(nx+1))+[j*(nx+1)+nx for j in range(1,nz+1)]+[nz*(nx+1)+i for i in range(nx-1,-1,-1)]+[j*(nx+1) for j in range(nz-1,0,-1)]
        for a,b in zip(edge,edge[1:]+edge[:1]):faces.append((a,b,b+count,a+count))
        me=bpy.data.meshes.new('Inclined_mudstone_rock');me.from_pydata(verts,[],faces);me.update();me.materials.append(mat)
        ob=bpy.data.objects.new('Inclined_mudstone_rock',me);bpy.context.collection.objects.link(ob);parts.append(ob)
        for p in me.polygons:p.use_smooth=True
        me.set_sharp_from_angle(angle=.65)
        vein=material('salt')
        # Veins traverse the exposed front face and continue over the top edge.
        for path in [[(-.79,.13),(-.61,.47),(-.39,.73),(-.23,1.13),(.01,1.42)],[(.72,.09),(.44,.40),(.13,.70),(-.10,.87),(-.46,1.12)],[(-.90,.76),(-.46,.82),(-.12,.76),(.22,.87),(.63,1.04)]]:
            for j in range(len(path)-1):
                a,b=path[j:j+2];dx=b[0]-a[0];dz=b[1]-a[1];ll=math.hypot(dx,dz);width=.009
                nx=-dz/ll*width;nz=dx/ll*width
                outline=[(a[0]+nx,a[1]+nz),(b[0]+nx,b[1]+nz),(b[0]-nx,b[1]-nz),(a[0]-nx,a[1]-nz)]
                # slab helper is XY, then turn its face into the vertical XZ plane.
                for step in range(12):
                    t0=step/12;t1=(step+1)/12
                    x0=a[0]+dx*t0;z0=a[1]+dz*t0;x1=a[0]+dx*t1;z1=a[1]+dz*t1
                    poly=[(x0+nx,z0+nz),(x1+nx,z1+nz),(x1-nx,z1-nz),(x0-nx,z0-nz)]
                    ob=slab('Gypsum_vein_rock',poly,-.005,.005,vein)
                    for v in ob.data.vertices:
                        x,z,d=v.co;v.co=(x,face_y(x,z)-.013+d,z)
                    parts.append(ob)
    elif kind=='magnetite':
        add((-.93,.1,.24),(.65,.72,.64),18,3,.54)
        vertices=[];faces=[];nx=94;ny=46
        for j in range(ny+1):
            y=-.85+1.7*j/ny
            for i in range(nx+1):
                x=-1.5+3*i/nx
                end=max(0,1-(x/1.5)**4)
                ridge=max(0,1-abs(y)/.85)
                z=-.16+end*1.15*ridge**.65
                z+=.019*math.sin((y+.06*math.sin(x*3))*69)*end*ridge
                vertices.append((x,y,z))
        for j in range(ny):
            for i in range(nx):
                k=j*(nx+1)+i;faces.append((k,k+1,k+nx+2,k+nx+1))
        me=bpy.data.meshes.new('Rippled_sand');me.from_pydata(vertices,[],faces);me.update();me.materials.append(mat)
        ob=bpy.data.objects.new('Magnetite_ripple_sand',me);bpy.context.collection.objects.link(ob);parts.append(ob)
        for p in me.polygons:p.use_smooth=True
    elif kind=='rubble':
        for i in range(51):
            r=.59*math.sqrt(rng.random());a=rng.random()*math.tau;s=rng.uniform(.07,.26)
            add((r*math.cos(a),r*.8*math.sin(a),s*.26),(s,s*.82,s*.65),i,2,.54)
    if kind!='rubble':
        for i in range(17):
            a=rng.uniform(0,math.tau);r=rng.uniform(.8,1.1);s=rng.uniform(.07,.19)
            add((r*math.cos(a),r*.75*math.sin(a),s*.18),(s,s*.81,s*.63),i+799,2,.62)
    add((.13,.08,-.065),(2.50 if kind!='rubble' else 1.4,1.96 if kind!='rubble' else 1.2,.23),19,4,.98,m=sand)
    return parts

def build(kind,chunk):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    name=('chunk_' if chunk else 'outcrop_')+kind
    objects=construct(kind,chunk)
    size=CONTRACT['chunk'] if chunk else CONTRACT['rubble'] if kind=='rubble' else CONTRACT['outcrops'][kind]
    normalize(objects,size,0 if chunk else .15)
    budget=1800 if chunk else 5400 if kind=='rubble' else 13200
    count=triangles(objects)
    if count>budget:
        for ob in objects:
            bpy.context.view_layer.objects.active=ob
            mod=ob.modifiers.new('Game surface reduction','DECIMATE');mod.ratio=budget/count
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for ob in objects:unwrap(ob)
    normalize(objects,size,0 if chunk else .15)
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join();model=bpy.context.object;model.name=name+'_rock'
    from mathutils import Matrix
    model.data.transform(Matrix.Rotation(math.pi,4,'Z'))
    bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate'/f'{name}.glb'),export_format='GLB',use_selection=True,export_yup=True)
    # Neutral studio for actual mesh review.
    sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
    from studio import setup,aim
    setup();sc=bpy.context.scene
    sc.camera.location=(-3.9,5.0,3.0) if not chunk else (-.48,.63,.42)
    aim(sc.camera,(0,0,size[1]*.38));sc.camera.data.ortho_scale=max(size[0],size[2])*1.55
    sc.render.resolution_x=1100;sc.render.resolution_y=850;sc.cycles.samples=12
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'blend'/f'{name}.blend'),compress=True)
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
    print('ASSET COMPLETE',name,triangles([model]),flush=True)

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for kind in args or list(CONTRACT['outcrops'])+['rubble']:
    if kind.startswith('chunk_'):
        build(kind.removeprefix('chunk_'),True)
        continue
    build(kind,False)
    if kind!='rubble':build(kind,True)
