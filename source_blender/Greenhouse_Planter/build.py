"""Weathered robot greenhouse planter, rebuilt from the game's mechanical reference."""
from pathlib import Path
import sys,math,shutil
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE.parent.parent/'assets/equipment/mars_habitat_martian_hailmary_room_refresh_v2/models/greenhouse_planter.glb'))
for ob in list(bpy.data.objects):
    if ob.type=='MESH' and 'Harvest_Crops_' in ob.name:bpy.data.objects.remove(ob,do_unlink=True)
# The source's high-cylinder tessellation is unnecessary at outpost viewing range.
for ob in [o for o in bpy.data.objects if o.type=='MESH' and len(o.data.polygons)>300]:
    bpy.context.view_layer.objects.active=ob
    mod=ob.modifiers.new('Field mesh reduction','DECIMATE');mod.ratio=.53
    bpy.ops.object.modifier_apply(modifier=mod.name)
# Keep recognizable trough, valves, pump and service framework from the reference.
role={'steel':'metal','darksteel':'frame','gunmetal':'frame','cream':'shell','bone':'white','graphite':'graphite','rubber':'rubber','teal':'teal','ochre':'orange','bronze':'metal','acrylic':'glass','inner':'graphite','amber':'amber','white_light':'glow'}
for mat in list(bpy.data.materials):
    suffix=mat.name.split('__')[-1].split('.')[0]
    mat.name=f'Reference_{role.get(suffix,"shell")}_{suffix}'
    if mat.use_nodes:
        bs=mat.node_tree.nodes.get('Principled BSDF')
        if bs:
            bs.inputs['Roughness'].default_value=max(.68,bs.inputs['Roughness'].default_value)
            bs.inputs['Emission Strength'].default_value=0
MATS.clear();finishes()
finish_dir=HERE/'finishes';finish_dir.mkdir(exist_ok=True)
for key in ['basecolor','normal','orm']:
    target=finish_dir/f'kit_greenhouse_planter_{key}.png'
    if not target.exists():shutil.copy2(HERE.parent/'Equipment_Bench/field_finishes'/f'kit_equipment_bench_{key}.png',target)
    im=bpy.data.images.load(str(target),check_existing=False);im.name=f'kit_greenhouse_planter_{key}'
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack()
    for mat in MATS:
        for node in mat.node_tree.nodes:
            if node.type=='TEX_IMAGE' and node.image and '_'+key in node.image.name:node.image=im
MATS[DUST].surface_render_method='DITHERED'
nt=MATS[DUST].node_tree;tex=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and '_basecolor' in n.image.name)
nt.links.new(tex.outputs['Alpha'],nt.nodes.get('Principled BSDF').inputs['Alpha'])
glass=bpy.data.materials.new('Dust_hazed_glass');glass.use_nodes=True
bs=glass.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.32,.40,.40,1);bs.inputs['Metallic'].default_value=.02;bs.inputs['Roughness'].default_value=.62;bs.inputs['Alpha'].default_value=.58
glass.surface_render_method='DITHERED';MATS.append(glass);HAZE=len(MATS)-1
dead=bpy.data.materials.new('Dead_plant_grey');dead.use_nodes=True
bs=dead.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.30,.31,.27,1);bs.inputs['Roughness'].default_value=.95
MATS.append(dead);PLANT=len(MATS)-1
soil=bpy.data.materials.new('Dry_soil_regolith');soil.use_nodes=True
bs=soil.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.15,.105,.075,1);bs.inputs['Roughness'].default_value=1
MATS.append(soil);SOIL=len(MATS)-1
col=collection('05 | Weathered greenhouse conversion')
# Deep dry grow troughs, irrigation manifold and dead crop rows.
A=Assembly('Dry_planting_beds_regolith',col)
for y in [-.30,-.04,.22]:
    deck(A,0,y,1.14,1.72,.21,.035,SOIL,.016)
    for x in [-.87,.87]:deck(A,x,y,1.15,.027,.22,.057,FRAME,.004)
for x in [-.80,.80]:
    tube(A,[(x,-.43,1.09),(x,.37,1.09)],.012,SEAL,10)
    for y in [-.30,-.04,.22]:
        beam(A,(x,y,1.10),(x*.94,y,1.10),.008,ALLOY,10)
A.finish()
A=Assembly('Dead_crops_plant',col)
for row,y in enumerate([-.30,-.04,.22]):
    for j in range(7):
        x=(j-3)*.245+(row%2)*.03
        height=.20+.09*math.sin((j+row*5)*2.3)**2
        lean=.038*math.sin(j*1.7+row)
        tube(A,[(x,y,1.15),(x+lean*.3,y+.01,1.15+height*.48),(x+lean,y+.025,1.15+height)],.0045,PLANT,6)
        for k,z in enumerate([.07,.13,.18]):
            if z>height-.03:continue
            s=-1 if k%2 else 1
            tube(A,[(x+lean*.3,y+.01,1.15+z),(x+s*.037,y+.017,1.15+z+.028),(x+s*.053,y+.023,1.15+z+.012)],.0027,PLANT,6)
            beam(A,(x+s*.036,y+.017,1.15+z+.025),(x+s*.057,y+.020,1.15+z+.014),.010,PLANT,8,.001)
A.finish()
# Insulated lower skirt and service access at robot height.
A=Assembly('Insulated_skirt_shell',col)
for y in [-.55,.48]:deck(A,0,y,.53,2.12,.055,.57,SHELL,.020)
for x in [-1.02,1.02]:deck(A,x,-.035,.53,.052,1.03,.57,SHELL,.018)
for y in [-.56,.49]:deck(A,0,y,.24,2.13,.025,.033,FRAME,.007)
for x in [-.91,.91]:
    for y in [-.48,.39]:bolt(A,(x,y,.84),(0,0,1),.009)
deck(A,1.065,-.03,.72,.022,.43,.45,FRAME,.008)
deck(A,1.08,-.03,.72,.017,.36,.37,GRAPH,.005)
for y in [-.16,.10]:
    for z in [.59,.86]:bolt(A,(1.09,y,z),(1,0,0),.007)
beam(A,(1.10,-.03,.72),(1.15,-.03,.72),.042,ALLOY,24)
beam(A,(1.15,-.03,.72),(1.16,-.03,.72),.026,SEAL,24)
A.finish()
# Rear hinges and a half-open transparent lid with a dust-softened panel.
A=Assembly('Lid_hinge_frame',col)
for x in [-.90,.90]:
    beam(A,(x,-.48,1.29),(x,-.48,1.36),.028,FRAME,16)
    beam(A,(x-.045,-.48,1.36),(x+.045,-.48,1.36),.025,ALLOY,16)
    bolt(A,(x+.045,-.48,1.36),(1,0,0),.010)
A.finish()
A=Assembly('Clear_lid_frame',col,origin=(0,-.49,1.35))
for x in [-.95,.95]:deck(A,x,-.02,1.35,.045,.97,.045,FRAME,.009)
for y in [-.49,.45]:deck(A,0,y,1.35,1.94,.045,.045,FRAME,.009)
for x in [-.46,.46]:deck(A,x,-.02,1.35,.020,.92,.025,ALLOY,.005)
deck(A,0,-.02,1.345,1.86,.89,.009,HAZE,.013)
for x in [-.91,.91]:
    for y in [-.43,.39]:bolt(A,(x,y,1.377),(0,0,1),.006)
lid=A.finish();lid.rotation_euler.x=math.radians(42)
A=Assembly('Lid_gas_stays_metal',col)
for x in [-.88,.88]:
    beam(A,(x,-.45,1.22),(x,-.35,1.48),.015,FRAME,12)
    beam(A,(x,-.35,1.48),(x,-.27,1.66),.010,ALLOY,12)
    for y,z in [(-.45,1.22),(-.27,1.66)]:bolt(A,(x,y,z),(1,0,0),.011)
A.finish()
# A long grow-lamp board folded down along the rear of the cover.
A=Assembly('Folded_grow_lamp_frame',col)
beam(A,(-.83,-.59,1.33),(.83,-.59,1.33),.026,FRAME,12)
deck(A,0,-.62,1.37,1.68,.11,.08,SHELL,.018)
deck(A,0,-.57,1.37,1.61,.012,.049,GLASS,.004)
for x in [-.77,-.25,.25,.77]:
    bolt(A,(x,-.622,1.42),(0,0,1),.008)
for x in [-.78,.78]:beam(A,(x,-.56,1.23),(x,-.60,1.37),.013,FRAME,12)
A.finish()
# Ground anchors, fiducial, grab point and trailing service cable.
A=Assembly('Grounded_robot_service_frame',col)
for x in [-.93,.93]:
    for y in [-.48,.42]:
        deck(A,x,y,-.037,.22,.22,.07,FRAME,.022)
        deck(A,x,y,.003,.21,.21,.005,DUST,.015)
        for dx in [-.065,.065]:bolt(A,(x+dx,y,.008),(0,0,1),.007)
deck(A,.75,.505,.66,.14,.020,.14,SHELL,.004)
for row in range(5):
    for j in range(5):
        if (row+j)%2:deck(A,.75+(j-2)*.025,.518,.66+(row-2)*.025,.024,.002,.024,GRAPH,.001)
beam(A,-.0 if False else (.90,.51,.43),(.90,.56,.43),.031,FRAME,20)
beam(A,(.90,.56,.43),(.90,.61,.43),.025,ALLOY,20)
tube(A,[(-.72,.50,.50),(-.75,.58,.24),(-.79,.58,.045),(-.92,.62,.012),(-1.00,.61,.012)],.012,SEAL,10)
beam(A,(-1.00,.61,-.06),(-1.00,.61,.10),.012,ALLOY,12)
A.finish()
A=Assembly('Settled_dust_regolith',col)
for x,y,z,w,d in [(-.74,.37,1.19,.16,.12),(.52,.33,1.19,.18,.10),(-.90,-.44,.022,.21,.17),(.90,-.44,.022,.21,.17)]:deck(A,x,y,z,w,d,.002,DUST,.014)
A.finish()
bpy.context.view_layer.update()
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
for ob in obs:ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
# Fit the exact outdoor envelope while keeping feet 7 cm below grade.
pts=[v.co for ob in obs for v in ob.data.vertices];lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
for ob in obs:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(hi[0]+lo[0])/2)*2.2/(hi[0]-lo[0])
        v.co.y=(v.co.y-(hi[1]+lo[1])/2)*1.25/(hi[1]-lo[1])
        v.co.z*=1.6/hi[2]
for d in ['candidate','previews']:(HERE/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/kit_greenhouse_planter.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=12;sc.render.resolution_x=1050;sc.render.resolution_y=1050
sc.camera.location=(4,5,3);aim(sc.camera,(0,0,.8));sc.camera.data.ortho_scale=3.1
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Kit_Greenhouse_Planter.blend'),compress=True)
for name,pos,target,zoom in [('front',(4,5,3),(0,0,.8),3.1),('rear',(-4,-5,3),(0,0,.8),3.1),('side',(4,0,2.1),(0,0,.8),3.1),('plants',(1.8,3,3),(0,0,1.25),1.7),('service',(4,2,1.7),(.9,.1,.65),1.5),('lid',(-2,3,2.9),(0,-.3,1.40),1.8)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
