"""Weather-mast robot instrument bench, based on the game's science bench."""
from pathlib import Path
import sys,math,shutil
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE.parent.parent/'assets/equipment/mars_science_geology_ice_martian_hailmary_v1/models/science_workbench.glb'))
role={'steel':'metal','aluminium':'metal','silver':'metal','shell':'shell','ceramic':'white','ivory':'white','graphite':'graphite','recess':'graphite','rubber':'rubber','teal':'teal','orange':'orange','glass':'glass','clear':'glass','light':'lamp','ice':'ice','rock':'regolith'}
for mat in list(bpy.data.materials):
    suffix=mat.name.split('__')[-1].split('_')[-1].split('.')[0]
    key=next((v for k,v in role.items() if suffix.startswith(k)),'frame')
    mat.name='Reference_'+key+'_'+suffix
    if mat.use_nodes:
        bs=mat.node_tree.nodes.get('Principled BSDF')
        if bs:
            bs.inputs['Emission Strength'].default_value=0
            bs.inputs['Roughness'].default_value=max(.62,bs.inputs['Roughness'].default_value)
MATS.clear();finishes()
finish_dir=HERE/'finishes';finish_dir.mkdir(exist_ok=True)
for key in ['basecolor','normal','orm']:
    target=finish_dir/f'kit_science_workbench_{key}.png'
    if not target.exists():shutil.copy2(HERE.parent/'Equipment_Bench/field_finishes'/f'kit_equipment_bench_{key}.png',target)
    im=bpy.data.images.load(str(target),check_existing=False);im.name=f'kit_science_workbench_{key}'
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack()
    for mat in MATS:
        for n in mat.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image and '_'+key in n.image.name:n.image=im
MATS[DUST].surface_render_method='DITHERED';nt=MATS[DUST].node_tree
tex=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and '_basecolor' in n.image.name)
nt.links.new(tex.outputs['Alpha'],nt.nodes.get('Principled BSDF').inputs['Alpha'])
col=collection('05 | Robot field instruments')
# Hooded working area, recessed sample tray and dark status display.
A=Assembly('Hooded_sample_tray_frame',col)
deck(A,.27,.09,1.055,.66,.40,.035,GRAPH,.017)
deck(A,.27,.09,1.077,.60,.34,.009,FRAME,.012)
for x in [-.02,.56]:deck(A,x,.09,1.092,.020,.34,.037,ALLOY,.006)
for y in [-.07,.25]:deck(A,.27,y,1.092,.59,.020,.037,ALLOY,.006)
for i in range(6):
    x=.045+i*.09
    deck(A,x,.07,1.088,.07,.21,.018,GRAPH,.006)
    bolt(A,(x,.07,1.101),(0,0,1),.012)
deck(A,0,-.30,1.32,.47,.035,.31,FRAME,.013)
deck(A,0,-.276,1.32,.41,.005,.25,GLASS,.008)
for x in [-.18,.18]:
    for z in [1.21,1.43]:bolt(A,(x,-.267,z),(0,1,0),.006)
A.finish()
# Fold-down pressed dust cover, supported half open over the samples.
A=Assembly('Fold_down_dust_cover_shell',col,origin=(.28,-.17,1.38))
deck(A,.28,.06,1.39,.79,.55,.025,SHELL,.018)
for x in [-.09,.65]:deck(A,x,.06,1.372,.023,.54,.029,FRAME,.006)
for y in [-.205,.325]:deck(A,.28,y,1.372,.76,.023,.029,FRAME,.006)
deck(A,.28,.06,1.405,.72,.45,.0015,DUST,.014,.0004)
cover=A.finish();cover.rotation_euler.x=math.radians(38)
A=Assembly('Dust_cover_hinges_metal',col)
for x in [0,.56]:
    beam(A,(x,-.22,1.32),(x,-.22,1.40),.017,FRAME,12)
    bolt(A,(x+.025,-.22,1.39),(1,0,0),.011)
    beam(A,(x,-.20,1.31),(x,-.08,1.53),.010,ALLOY,12)
A.finish()
# Rear tool rail and two very different robot arm exchange heads.
A=Assembly('Robot_tool_rail_frame',col)
for x in [-.60,.60]:
    beam(A,(x,-.36,1.07),(x,-.36,1.59),.025,FRAME,16)
    for z in [1.17,1.52]:bolt(A,(x,-.39,z),(0,-1,0),.010)
deck(A,0,-.36,1.57,1.31,.075,.075,FRAME,.015)
for x in [-.40,.40]:
    deck(A,x,-.30,1.53,.15,.12,.044,GRAPH,.008)
    beam(A,(x,-.26,1.53),(x,-.24,1.44),.026,ALLOY,16)
    beam(A,(x,-.24,1.44),(x,-.24,1.40),.019,GRAPH,16)
    bolt(A,(x,-.24,1.40),(0,0,-1),.014)
A.finish()
A=Assembly('Clamp_head_metal',col)
for x in [-.43,-.37]:
    beam(A,(x,-.24,1.40),(x,-.24,1.31),.010,ALLOY,10)
    deck(A,x,-.24,1.305,.038,.070,.013,FRAME,.005)
beam(A,(-.40,-.24,1.37),(-.40,-.24,1.31),.009,GRAPH,10)
A.finish()
A=Assembly('Sensor_head_glass',col)
deck(A,.40,-.24,1.34,.115,.10,.084,SHELL,.012)
beam(A,(.40,-.18,1.34),(.40,-.17,1.34),.036,GRAPH,24)
beam(A,(.40,-.17,1.34),(.40,-.166,1.34),.027,GLASS,24)
for x in [.34,.46]:bolt(A,(x,-.24,1.31),(0,0,-1),.006)
A.finish()
# Levelling feet and ground pads; braces and cable make outdoor construction credible.
A=Assembly('Levelling_feet_frame',col)
for x in [-.62,.62]:
    for y in [-.38,.34]:
        deck(A,x,y,-.064,.21,.20,.075,FRAME,.024)
        deck(A,x,y,-.020,.19,.18,.008,DUST,.016,.001)
        beam(A,(x,y,-.005),(x,y,.15),.024,ALLOY,16)
        beam(A,(x,y,.08),(x,y,.13),.045,GRAPH,20)
        for dx in [-.055,.055]:bolt(A,(x+dx,y,.011),(0,0,1),.007)
for y in [-.38,.34]:beam(A,(-.62,y,.095),(.62,y,.095),.020,FRAME,12)
A.finish()
A=Assembly('Robot_service_and_fiducial_shell',col)
deck(A,.49,.405,.72,.15,.020,.15,SHELL,.006)
for row in range(5):
    for j in range(5):
        if (row+j)%2:deck(A,.49+(j-2)*.026,.417,.72+(row-2)*.026,.025,.002,.025,GRAPH,.001)
beam(A,(.60,.405,.53),(.60,.46,.53),.032,FRAME,20)
beam(A,(.60,.46,.53),(.60,.50,.53),.026,ALLOY,20)
deck(A,-.52,.405,.56,.16,.025,.13,GRAPH,.006)
for x in [-.57,-.47]:bolt(A,(x,.42,.56),(0,1,0),.010)
A.finish()
A=Assembly('Ground_stake_cable_rubber',col)
tube(A,[(-.60,.30,.40),(-.68,.37,.24),(-.73,.39,.02),(-.79,.43,.007),(-.72,.55,.007)],.012,SEAL,10)
beam(A,(-.72,.55,-.07),(-.72,.55,.10),.012,ALLOY,12)
A.finish()
A=Assembly('Settled_dust_regolith',col)
for x,y,z,w,d in [(-.53,.25,1.075,.16,.11),(.50,.19,1.111,.15,.12),(-.62,-.38,-.017,.18,.16),(.62,-.38,-.017,.18,.16)]:deck(A,x,y,z,w,d,.0015,DUST,.018,.0002)
A.finish()
bpy.context.view_layer.update()
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
for ob in obs:ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
pts=[v.co for ob in obs for v in ob.data.vertices];lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
for ob in obs:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(hi[0]+lo[0])/2)*1.5/(hi[0]-lo[0])
        v.co.y=(v.co.y-(hi[1]+lo[1])/2)*.95/(hi[1]-lo[1])
        v.co.z=(v.co.z-lo[2])*(1.7+.07)/(hi[2]-lo[2])-.07
for d in ['candidate','previews']:(HERE/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/kit_science_workbench.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=12;sc.render.resolution_x=1050;sc.render.resolution_y=1050
sc.camera.location=(3,4,2.8);aim(sc.camera,(0,0,.88));sc.camera.data.ortho_scale=2.55
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Kit_Science_Workbench.blend'),compress=True)
for name,pos,target,zoom in [('front',(3,4,2.8),(0,0,.88),2.55),('rear',(-3,-4,2.8),(0,0,.88),2.55),('side',(4,0,1.8),(0,0,.85),2.55),('tray',(1.8,3,2.8),(.2,0,1.14),1.4),('tools',(-1.8,2.7,2.7),(0,-.33,1.46),1.35),('feet',(3,4,1.1),(0,0,.20),1.6)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
