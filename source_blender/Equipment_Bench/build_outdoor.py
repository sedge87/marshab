"""Robot field variant of the inspected suit equipment bench."""
from pathlib import Path
import sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.open_mainfile(filepath=str(HERE/'Equipment_Bench.blend'))
keep=['Bench_shell_frame','Printer_shell_and_motion','Printer_window_glass','screen']
for ob in list(bpy.data.objects):
    if ob.name not in keep:bpy.data.objects.remove(ob,do_unlink=True)
# Retain the shared printer and tabletop; replace the indoor support and tools.
shell=bpy.data.objects['Bench_shell_frame']
bm=bmesh.new();bm.from_mesh(shell.data)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<.832],context='VERTS')
for v in bm.verts:
    if v.co.z>.92:v.co.z=.92+(v.co.z-.92)*.65
bm.to_mesh(shell.data);bm.free()
bpy.data.objects['screen'].location.z=-.14
MATS.clear();finishes()
# Use 1024-pixel weathered stocks, with dust also represented by its own surfaces.
images={}
for key in ['basecolor','orm','normal']:
    im=bpy.data.images.load(str(HERE/'field_finishes'/f'kit_equipment_bench_{key}.png'),check_existing=False)
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack();images[key]=im
for mat in bpy.data.materials:
    if not mat.use_nodes:continue
    for node in mat.node_tree.nodes:
        if node.type=='TEX_IMAGE' and node.image:
            for key in images:
                if '_'+key in node.image.name:node.image=images[key];break
    bs=mat.node_tree.nodes.get('Principled BSDF')
    if bs:
        bs.inputs['Emission Strength'].default_value=0
        if 'glass' in mat.name.lower():bs.inputs['Roughness'].default_value=.33
dustmat=MATS[DUST];dustmat.surface_render_method='DITHERED'
dust_bs=dustmat.node_tree.nodes.get('Principled BSDF')
dust_image=next(n for n in dustmat.node_tree.nodes if n.type=='TEX_IMAGE' and '_basecolor' in n.image.name)
dustmat.node_tree.links.new(dust_image.outputs['Alpha'],dust_bs.inputs['Alpha'])
col=collection('05 | Robot field hardware')
A=Assembly('Foldaway_legs_frame',col)
for s in [-1,1]:
    x=s*.65
    for end in [-1,1]:
        y=end*.37
        deck(A,x,y,-.022,.23,.20,.096,FRAME,.035)
        deck(A,x,y,.029,.20,.17,.007,DUST,.025)
        beam(A,(x,y,.025),(x,end*.22,.83),.023,FRAME,16)
        beam(A,(x,y,.025),(x,end*.29,.47),.018,ALLOY,16)
        beam(A,(x-.03,end*.22,.82),(x+.03,end*.22,.82),.032,GRAPH,16)
        bolt(A,(x+s*.035,end*.22,.82),(s,0,0),.018)
    beam(A,(x,-.22,.80),(x,.22,.80),.020,FRAME,16)
    beam(A,(x-.015,-.33,.24),(x-.015,.21,.78),.013,ALLOY,12)
    beam(A,(x+.015,.33,.24),(x+.015,-.21,.78),.013,ALLOY,12)
    bolt(A,(x+s*.015,0,.51),(s,0,0),.014)
    deck(A,x,0,.51,.050,.085,.030,GRAPH,.008)
beam(A,(-.65,-.34,.18),(.65,-.34,.18),.018,FRAME,12)
for x in [-.61,.61]:beam(A,(x,-.30,.22),(x*.55,-.30,.83),.010,ALLOY,12)
A.finish()
# Dust hood: pressed lid, turned perimeter, gasket and two locking props.
A=Assembly('Dust_hood_shell',col,origin=(0,-.42,1.43))
deck(A,0,-.08,1.43,1.49,.72,.028,SHELL,.020)
for x in [-.724,.724]:deck(A,x,-.08,1.414,.025,.70,.025,FRAME,.007)
for y in [-.425,.265]:deck(A,0,y,1.414,1.43,.025,.025,FRAME,.007)
for x in [-.68,.68]:deck(A,x,-.08,1.397,.012,.65,.010,SEAL,.004)
for x in [-.52,0,.52]:
    beam(A,(x-.04,-.43,1.43),(x+.04,-.43,1.43),.018,FRAME,12)
    for xx in [x-.025,x+.025]:bolt(A,(xx,-.415,1.45),(0,0,1),.007)
lid=A.finish();lid.rotation_euler.x=math.radians(18)
A=Assembly('Hood_locking_props_metal',col)
for s in [-1,1]:
    x=s*.70
    beam(A,(x,-.02,.92),(x,.19,1.60),.009,ALLOY,12)
    beam(A,(x,-.02,.92),(x,.085,1.26),.014,GRAPH,12)
    for y,z in [(-.02,.92),(.19,1.60)]:bolt(A,(x+s*.012,y,z),(s,0,0),.009)
A.finish()
A=Assembly('Robot_tool_rail_and_screen_shell',col)
deck(A,.055,-.369,1.33,.31,.042,.22,GRAPH,.015)
beam(A,(-.65,-.37,1.30),(-.18,-.37,1.30),.014,FRAME,12)
for i,x in enumerate([-.53,-.30]):
    deck(A,x,-.36,1.25,.072,.066,.052,GRAPH,.009)
    beam(A,(x,-.34,1.26),(x,-.34,1.37),.023,ALLOY,20)
    for z in [1.28,1.31]:beam(A,(x,-.34,z),(x,-.34,z+.012),.030,FRAME,20)
    if i==0:
        beam(A,(x,-.34,1.23),(x,-.34,1.10),.014,GRAPH,16,.007)
        beam(A,(x,-.34,1.10),(x,-.34,1.07),.007,ALLOY,12,.003)
    else:
        deck(A,x,-.34,1.16,.077,.08,.09,SHELL,.012)
        beam(A,(x,-.295,1.16),(x,-.28,1.16),.026,GLASS,24)
for x in [-.25,-.53]:
    deck(A,x,-.33,1.03,.24,.17,.11,SHELL,.012)
    deck(A,x,-.239,1.03,.218,.018,.089,GRAPH,.008)
    beam(A,(x,-.221,1.03),(x,-.191,1.03),.016,ALLOY,12)
    beam(A,(x-.028,-.188,1.03),(x+.028,-.188,1.03),.009,FRAME,12)
# Robot-gripper docking pin and an actual detachable locking collar.
deck(A,-.69,.18,.96,.07,.12,.08,GRAPH,.009)
beam(A,(-.71,.18,.98),(-.76,.18,.98),.014,ALLOY,16)
beam(A,(-.76,.135,.98),(-.76,.225,.98),.013,FRAME,16)
A.finish()
# Floodlight fixture with large glass optic, heat fins and an accessible rear loom.
A=Assembly('Floodlight_test_rig_metal',col)
deck(A,-.025,.10,.922,.37,.32,.035,GRAPH,.018)
for x in [-.16,.11]:beam(A,(x,-.03,.946),(x,.22,.946),.007,ALLOY,12)
beam(A,(-.025,.06,.94),(-.025,.06,1.13),.017,ALLOY,16)
deck(A,-.025,.06,1.12,.075,.069,.048,FRAME,.010)
for x in [-.145,.095]:
    deck(A,x,.035,1.18,.025,.10,.11,FRAME,.008)
    bolt(A,(x+(-.018 if x<0 else .018),.03,1.20),(-1 if x<0 else 1,0,0),.017)
deck(A,-.025,.025,1.22,.216,.122,.17,GRAPH,.019)
for j in range(7):deck(A,-.025,.045+j*.011,1.22,.222,.005,.173,ALLOY,.016)
deck(A,-.025,-.045,1.22,.228,.023,.184,FRAME,.016)
deck(A,-.025,-.059,1.22,.197,.004,.153,GLASS,.014)
for x in [-.09,.04]:
    for z in [1.154,1.286]:bolt(A,(x,-.063,z),(0,-1,0),.005)
tube(A,[(-.025,.115,1.22),(-.09,.17,1.15),(-.13,.23,.97),(-.25,.20,.925),(-.29,-.20,.925)],.007,SEAL)
deck(A,-.025,-.383,1.20,.18,.012,.18,GRAPH,.012)
A.finish()
# A geometric fiducial, without lettering, carried on a replaceable plate.
A=Assembly('Fiducial_target_shell',col)
deck(A,-.59,.452,.86,.13,.010,.13,SHELL,.007)
pattern=['11111','10001','10111','11001','11111']
for row,line in enumerate(pattern):
    for j,c in enumerate(line):
        if c=='1':deck(A,-.59+(j-2)*.020,.459,.86+(2-row)*.020,.0198,.002,.0198,GRAPH,.001)
A.finish()
A=Assembly('Ground_power_cable_rubber',col)
tube(A,[(.65,-.33,.84),(.69,-.37,.66),(.69,-.39,.20),(.61,-.42,.03),(.48,-.45,.01),(.34,-.43,.01),(.28,-.37,.01)],.012,SEAL,10)
beam(A,(.28,-.37,-.07),(.28,-.37,.085),.012,ALLOY,12)
beam(A,(.24,-.37,.07),(.32,-.37,.07),.010,FRAME,12)
A.finish()
# Thin settled patches and windward drifts remain explicitly regolith material.
A=Assembly('Settled_dust_regolith',col)
def patch(x,y,z,rx,ry,thick=.002):
    n=48;outline=[]
    for i in range(n):
        t=i*tau/n;f=1+.045*sin(i*.9)+.025*cos(i*1.7)
        outline.append((x+rx*cos(t)*f,y+ry*sin(t)*f))
    loft(A,[[(xx,yy,z-thick) for xx,yy in outline],[(x+(xx-x)*.82,y+(yy-y)*.82,z+thick) for xx,yy in outline]],DUST)
for p in [(-.61,.27,.904,.12,.10),(.60,.27,.904,.10,.10),(.25,.30,.904,.11,.05),(.46,-.12,1.355,.15,.14)]:patch(*p)
for x in [-.65,.65]:
    for y in [-.37,.37]:patch(x-.035,y,.006,.15,.11,.014)
A.finish()
A=Assembly('Hood_dust_regolith',col,origin=(0,-.42,1.43))
patch(0,-.08,1.446,.71,.33,.0008)
ob=A.finish();ob.rotation_euler.x=lid.rotation_euler.x
# Bake independent transforms and set the requested footprint; buried feet remain.
bpy.context.view_layer.update()
obs=[ob for ob in bpy.context.scene.objects if ob.type=='MESH']
for ob in obs:
    ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
pts=[v.co for ob in obs for v in ob.data.vertices]
lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
for ob in obs:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(hi[0]+lo[0])/2)*1.6/(hi[0]-lo[0])
        v.co.y=(v.co.y-(hi[1]+lo[1])/2)*1.0/(hi[1]-lo[1])
        v.co.z*=1.6/hi[2]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/kit_equipment_bench.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=16;sc.render.resolution_x=1200;sc.render.resolution_y=1200
sc.camera.location=(3,4,2.5);aim(sc.camera,(0,0,.82));sc.camera.data.ortho_scale=2.55
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Kit_Equipment_Bench.blend'),compress=True)
for name,pos,target,zoom in [('front',(3,4,2.5),(0,0,.82),2.55),('rear',(-3,-4,2.5),(0,0,.82),2.55),('lamp',(1.8,3,1.8),(0,.05,1.1),1.1)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'kit_{name}.png');bpy.ops.render.render(write_still=True)
