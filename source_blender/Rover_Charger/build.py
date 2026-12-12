"""Heavy hauler field charger with parked plug arm and worn reversing pad."""
from pathlib import Path
import sys,math,shutil
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE.parent.parent/'assets/equipment/mars_rover_dock_v1/models/rover_charger.glb'))
for ob in list(bpy.data.objects):
    if 'colonly' in ob.name.lower():bpy.data.objects.remove(ob,do_unlink=True)
for ob in list(bpy.data.objects):
    if 'colonly' in ob.name.lower():bpy.data.objects.remove(ob,do_unlink=True)
for mat in list(bpy.data.materials):
    old=mat.name.lower();role=next((r for r in ['rubber','graphite','metal','frame','shell','white','orange','amber','glass','lamp','screen'] if r in old),'frame')
    mat.name='Reference_'+role+'_'+mat.name[:34]
    if mat.use_nodes:
        bs=mat.node_tree.nodes.get('Principled BSDF')
        if bs:
            bs.inputs['Roughness'].default_value=max(.65,bs.inputs['Roughness'].default_value)
            bs.inputs['Emission Strength'].default_value=0
MATS.clear();finishes()
fd=HERE/'finishes';fd.mkdir(exist_ok=True)
for key in ['basecolor','normal','orm']:
    target=fd/f'kit_rover_charger_{key}.png'
    if not target.exists():shutil.copy2(HERE.parent/'Equipment_Bench/field_finishes'/f'kit_equipment_bench_{key}.png',target)
    im=bpy.data.images.load(str(target),check_existing=False);im.name=f'kit_rover_charger_{key}'
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack()
    for mat in MATS:
        for n in mat.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image and '_'+key in n.image.name:n.image=im
MATS[DUST].surface_render_method='DITHERED';nt=MATS[DUST].node_tree
tex=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and '_basecolor' in n.image.name)
nt.links.new(tex.outputs['Alpha'],nt.nodes.get('Principled BSDF').inputs['Alpha'])
col=collection('05 | Hauler outdoor rebuild')
# Heavier anti-skid landing pad, bolted subframe and interrupted tyre grooves.
A=Assembly('Ballasted_pad_frame',col)
deck(A,0,.22,-.043,1.18,1.13,.067,FRAME,.029)
for x in [-.49,.49]:
    beam(A,(x,-.35,.028),(x,.75,.028),.025,ALLOY,12)
    for y in [-.26,.16,.58]:
        deck(A,x,y,.014,.16,.14,.017,GRAPH,.012)
        for dx in [-.04,.04]:bolt(A,(x+dx,y,.024),(0,0,1),.007)
for y in [-.31,.75]:beam(A,(-.53,y,.028),(.53,y,.028),.025,FRAME,12)
for x in [-.37,.37]:
    for j in range(10):
        y=-.11+j*.085
        deck(A,x,y,.048,.11,.036,.004,GRAPH,.007,.0005)
        deck(A,x,y+.026,.048,.095,.012,.002,DUST,.003,.0002)
for y in [.03,.14,.25,.36,.47,.58]:
    for x in [-.25,.25]:deck(A,x,y,.046,.17,.012,.002,DUST,.004,.0002)
deck(A,0,.78,.024,1.13,.10,.023,ALLOY,.009)
for x in [-.48,-.24,0,.24,.48]:deck(A,x,.789,.038,.011,.11,.003,GRAPH,.002)
A.finish()
# Reinforced outer chassis panels, access seams, heat-exchanger grilles and bolts.
A=Assembly('Pylon_reinforced_shell',col)
for x in [-.52,.52]:
    deck(A,x,-.56,.49,.05,.45,.88,FRAME,.012)
    for z in [.14,.48,.83]:
        for y in [-.73,-.40]:bolt(A,(x+(1 if x>0 else -1)*.028,y,z),(1 if x>0 else -1,0,0),.008)
deck(A,0,-.79,.56,.97,.022,.70,SHELL,.017)
deck(A,0,-.803,.57,.84,.008,.52,GRAPH,.008)
for x in [-.38,.38]:
    for z in [.36,.80]:bolt(A,(x,-.810,z),(0,-1,0),.008)
deck(A,0,-.807,.55,.25,.010,.32,FRAME,.009)
for j in range(8):deck(A,0,-.814,.41+j*.039,.18,.004,.012,GRAPH,.003)
for z in [.20,.86]:deck(A,0,-.56,z,1.14,.48,.041,ALLOY,.011)
for x in [-.43,.43]:
    deck(A,x,-.25,.70,.11,.032,.24,GRAPH,.010)
    for z in [.62,.78]:bolt(A,(x,-.230,z),(0,1,0),.009)
A.finish()
# Prominent amber caution band, mechanical socket bezel and visible contact pins.
A=Assembly('Pylon_caution_and_socket',col)
deck(A,0,-.33,.93,1.09,.12,.045,ACCENT,.010)
for x in [-.46,-.27,-.09,.09,.27,.46]:deck(A,x,-.268,.932,.060,.003,.041,GRAPH,.004)
for x in [-.46,.46]:bolt(A,(x,-.266,.945),(0,1,0),.007)
beam(A,(0,-.270,.53),(0,-.195,.53),.105,FRAME,40)
beam(A,(0,-.191,.53),(0,-.171,.53),.078,GRAPH,40)
beam(A,(0,-.169,.53),(0,-.160,.53),.057,ALLOY,40)
for x,z in [(-.025,.50),(.025,.50),(-.025,.55),(.025,.55)]:
    beam(A,(x,-.158,z),(x,-.148,z),.009,ACCENT,12)
for a in range(12):
    t=a*tau/12
    bolt(A,(.089*math.cos(t),-.177,.53+.089*math.sin(t)),(0,1,0),.004)
A.finish()
# Parked plug on a two-stage arm and cable loop; its tip faces the hauler.
A=Assembly('Parked_plug_arm_metal',col)
beam(A,(.37,-.29,.62),(.50,-.22,.65),.036,FRAME,24)
beam(A,(.50,-.22,.65),(.52,-.02,.68),.029,ALLOY,24)
beam(A,(.52,-.02,.68),(.42,.06,.67),.028,FRAME,24)
for x,y,z in [(.37,-.29,.62),(.50,-.22,.65),(.52,-.02,.68)]:
    beam(A,(x,y-.018,z),(x,y+.018,z),.045,GRAPH,24)
    bolt(A,(x+.042,y,z),(1,0,0),.013)
beam(A,(.42,.06,.67),(.35,.10,.67),.061,GRAPH,32)
beam(A,(.35,.10,.67),(.31,.115,.67),.046,ALLOY,32)
beam(A,(.31,.115,.67),(.305,.120,.67),.031,GRAPH,32)
for x,y,z in [(.33,.12,.655),(.33,.12,.685)]:beam(A,(x,y,z),(x-.016,y+.012,z),.005,ALLOY,8)
tube(A,[(.38,-.33,.61),(.56,-.35,.53),(.64,-.24,.48),(.61,-.03,.55),(.49,.03,.66)],.021,SEAL,12)
for y in [-.27,-.10]:
    beam(A,(.61,y,.50),(.61,y+.022,.50),.026,FRAME,20)
A.finish()
# Rear power trunk, earth stake, robot handle and geometric scanner target.
A=Assembly('Armoured_ground_cable_rubber',col)
tube(A,[(-.28,-.82,.34),(-.40,-.89,.22),(-.48,-.91,.07),(-.59,-.88,.01),(-.64,-.73,.01)],.027,SEAL,14)
for i in range(16):
    t=i/15;beam(A,(-.45-t*.15,-.90+t*.10,.04-t*.027),(-.45-t*.15,-.90+t*.10,.04-t*.027+.009),.029,FRAME,10)
beam(A,(-.64,-.73,-.07),(-.64,-.73,.11),.014,ALLOY,12)
beam(A,(-.69,-.73,.08),(-.59,-.73,.08),.012,FRAME,12)
A.finish()
A=Assembly('Robot_grab_and_fiducial_frame',col)
deck(A,-.42,-.32,.77,.15,.035,.20,SHELL,.009)
beam(A,(-.42,-.300,.76),(-.42,-.22,.76),.031,FRAME,20)
beam(A,(-.42,-.22,.76),(-.42,-.19,.76),.024,ALLOY,20)
deck(A,-.27,-.28,.69,.15,.022,.15,SHELL,.005)
for row in range(5):
    for j in range(5):
        if (row+j)%2:deck(A,-.27+(j-2)*.026,-.266,.69+(row-2)*.026,.025,.002,.025,GRAPH,.001)
A.finish()
A=Assembly('Settled_dust_regolith',col)
for x,y,z,w,d in [(-.49,.25,.056,.11,.35),(.49,.25,.056,.11,.35)]:deck(A,x,y,z,w,d,.0018,DUST,.020,.0002)
A.finish()
bpy.context.view_layer.update()
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
for ob in obs:ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
pts=[v.co for ob in obs for v in ob.data.vertices];lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
for ob in obs:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(hi[0]+lo[0])/2)*1.2/(hi[0]-lo[0])
        v.co.y=(v.co.y-(hi[1]+lo[1])/2)*1.6/(hi[1]-lo[1])
        v.co.z=(v.co.z-lo[2])*(1.05+.07)/(hi[2]-lo[2])-.07
for d in ['candidate','previews']:(HERE/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/kit_rover_charger.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=12;sc.render.resolution_x=1050;sc.render.resolution_y=1050
sc.camera.location=(3,4,2.6);aim(sc.camera,(0,0,.5));sc.camera.data.ortho_scale=2.4
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Kit_Rover_Charger.blend'),compress=True)
for name,pos,target,zoom in [('front',(3,4,2.6),(0,0,.5),2.4),('rear',(-3,-4,2.6),(0,0,.5),2.4),('side',(4,0,1.7),(0,0,.5),2.3),('plug',(2,2,1.7),(.33,-.1,.65),1.1),('pad',(1,3,2.5),(0,.25,.1),1.5),('pylon',(-2,2,1.7),(0,-.4,.6),1.4)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
