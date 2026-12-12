"""Robot-serviced Relay Mast survey console, derived from the indoor display assembly."""
from pathlib import Path
import sys, math, bmesh, shutil
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.open_mainfile(filepath=str(HERE/'Survey_Console.blend'))
keep={'Main_display_shell','screen','Side_display_shell_-1','Side_display_shell_1','screen_L','screen_R','Screen_arm_metal_-1','Screen_arm_metal_1','lamp'}
for ob in list(bpy.data.objects):
    if ob.name not in keep:bpy.data.objects.remove(ob,do_unlink=True)
MATS.clear();finishes()
finish_dir=HERE/'field_finishes';finish_dir.mkdir(exist_ok=True)
for key in ['basecolor','normal','orm']:
    target=finish_dir/f'kit_survey_console_{key}.png'
    if not target.exists():shutil.copy2(HERE.parent/'Equipment_Bench/field_finishes'/f'kit_equipment_bench_{key}.png',target)
    im=bpy.data.images.load(str(target),check_existing=False);im.name=f'kit_survey_console_{key}'
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack()
    for mat in bpy.data.materials:
        if not mat.use_nodes:continue
        for n in mat.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image and '_'+key in n.image.name:n.image=im
MATS[DUST].surface_render_method='DITHERED'
nt=MATS[DUST].node_tree
tex=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and '_basecolor' in n.image.name)
nt.links.new(tex.outputs['Alpha'],nt.nodes.get('Principled BSDF').inputs['Alpha'])
for mat in bpy.data.materials:
    if mat.use_nodes:
        bs=mat.node_tree.nodes.get('Principled BSDF')
        if bs:bs.inputs['Emission Strength'].default_value=0
col=collection('05 | Robot field rebuild')
# Deep sealed console cabinet with a distinct robot service face.
A=Assembly('Robot_cabinet_shell',col)
deck(A,0,-.05,.67,1.13,.70,1.12,SHELL,.045)
deck(A,0,-.415,.67,1.09,.025,1.05,FRAME,.014)
deck(A,0,.309,.67,1.08,.018,1.04,GRAPH,.012)
for x in [-.48,.48]:
    for z in [.22,.69,1.12]:bolt(A,(x,.327,z),(0,1,0),.009)
for x in [-.43,.43]:
    deck(A,x,.318,.73,.065,.022,.83,ALLOY,.008)
    for z in [.39,1.06]:bolt(A,(x,.336,z),(0,1,0),.010)
deck(A,0,.311,.62,.64,.015,.56,FRAME,.018)
deck(A,0,.324,.62,.57,.015,.48,GRAPH,.012)
for x in [-.20,0,.20]:
    beam(A,(x,.333,.61),(x,.357,.61),.045,ALLOY,24)
    beam(A,(x,.36,.61),(x,.365,.61),.031,GLASS,24)
    for dx in [-.043,.043]:bolt(A,(x+dx,.347,.53),(0,1,0),.004)
for x in [-.33,.33]:
    deck(A,x,.335,.32,.13,.025,.07,GRAPH,.009)
    for z in [.305,.335]:bolt(A,(x,.351,z),(0,1,0),.006)
deck(A,0,-.05,1.25,1.17,.75,.055,FRAME,.025)
A.finish()
# Rear service cassette: visible maintenance access, cooling path and sealed plugs.
A=Assembly('Rear_service_cassette_frame',col)
deck(A,0,-.433,.77,.88,.030,.64,FRAME,.017)
deck(A,0,-.454,.77,.80,.015,.56,SHELL,.012)
for x in [-.39,.39]:
    for z in [.53,1.01]:bolt(A,(x,-.466,z),(0,-1,0),.009)
for x in [-.35,.35]:
    beam(A,(x,-.467,.69),(x,-.501,.69),.020,ALLOY,16)
    beam(A,(x,-.501,.69),(x,-.501,.85),.018,ALLOY,16)
    beam(A,(x,-.501,.85),(x,-.467,.85),.020,ALLOY,16)
deck(A,0,-.472,.77,.21,.013,.31,GRAPH,.007)
for i in range(8):deck(A,0,-.482,.64+i*.036,.17,.006,.010,ALLOY,.002)
for x in [-.28,.28]:
    beam(A,(x,-.47,.45),(x,-.484,.45),.045,GRAPH,24)
    beam(A,(x,-.484,.45),(x,-.492,.45),.026,ALLOY,24)
    beam(A,(x,-.492,.45),(x,-.496,.45),.016,SEAL,24)
deck(A,0,-.447,.31,.56,.03,.14,GRAPH,.009)
for i in range(14):deck(A,(i-6.5)*.034,-.467,.31,.018,.007,.098,FRAME,.002)
A.finish()
# Skids, cross ties, ballast shells, exposed service bolts and buried feet.
A=Assembly('Ballasted_skid_frame',col)
for x in [-.61,.61]:
    deck(A,x,0,-.033,.16,1.02,.085,FRAME,.028)
    for y in [-.38,.38]:
        deck(A,x,y,.024,.20,.22,.038,SEAL,.022)
        for dx in [-.055,.055]:bolt(A,(x+dx,y,.046),(0,0,1),.008)
    for y in [-.32,.32]:
        beam(A,(x,y,.05),(x*.82,y*.72,.35),.033,ALLOY,16)
        bolt(A,(x*.82,y*.72,.35),(1 if x>0 else -1,0,0),.013)
for y in [-.40,.40]:beam(A,(-.61,y,.055),(.61,y,.055),.027,FRAME,12)
for x in [-.43,.43]:deck(A,x,.17,.13,.27,.35,.20,GRAPH,.025)
for x in [-.46,.46]:
    for y in [.04,.28]:bolt(A,(x,y,.237),(0,0,1),.008)
A.finish()
# A pressed hood over the three screen faces, half shut on rear hinges.
A=Assembly('Hinged_dust_hood_shell',col,origin=(0,-.32,1.73))
deck(A,0,.025,1.72,1.46,.61,.034,SHELL,.019)
for x in [-.72,.72]:deck(A,x,.025,1.695,.025,.60,.035,FRAME,.006)
for y in [-.27,.31]:deck(A,0,y,1.695,1.40,.025,.035,FRAME,.006)
deck(A,0,.025,1.677,1.32,.50,.009,SEAL,.006)
for x in [-.56,.56]:
    beam(A,(x,-.27,1.72),(x,-.27,1.76),.021,FRAME,16)
    bolt(A,(x,-.27,1.755),(0,0,1),.010)
hood=A.finish();hood.rotation_euler.x=math.radians(34)
A=Assembly('Hood_hinges_and_stays_metal',col)
for x in [-.54,.54]:
    beam(A,(x,-.31,1.47),(x,-.31,1.71),.018,FRAME,12)
    beam(A,(x,-.31,1.47),(x,-.10,1.53),.012,ALLOY,12)
    bolt(A,(x,-.31,1.47),(1,0,0),.014)
A.finish()
# Short stowed stereo mast at right corner; optical head points toward ground.
A=Assembly('Stowed_instrument_mast_metal',col)
beam(A,(.52,-.30,.16),(.52,-.30,1.45),.033,ALLOY,24)
for z in [.25,.86,1.43]:
    beam(A,(.52,-.30,z-.023),(.52,-.30,z+.023),.042,FRAME,24)
    bolt(A,(.56,-.30,z),(1,0,0),.008)
deck(A,.52,-.30,1.49,.24,.24,.10,GRAPH,.018)
beam(A,(.52,-.30,1.51),(.52,-.30,1.63),.030,FRAME,24)
deck(A,.52,-.30,1.64,.31,.20,.19,SHELL,.020)
for x in [.43,.61]:
    beam(A,(x,-.30,1.54),(x,-.30,1.525),.046,GRAPH,24)
    beam(A,(x,-.30,1.520),(x,-.30,1.517),.036,GLASS,24)
beam(A,(.52,-.40,1.63),(.52,-.55,1.68),.012,ALLOY,12)
beam(A,(.52,-.55,1.68),(.52,-.55,1.70),.075,FRAME,32)
deck(A,.52,-.55,1.69,.125,.012,.040,GRAPH,.008)
tube(A,[(.52,-.41,1.50),(.57,-.46,1.33),(.58,-.39,.9),(.55,-.37,.28)],.008,SEAL)
A.finish()
# Field service handles, target plate, stake cable and separate translucent dust.
A=Assembly('Robot_grab_and_fiducial_frame',col)
beam(A,(-.47,.34,.86),(-.47,.39,.86),.032,FRAME,24)
beam(A,(-.47,.39,.86),(-.47,.45,.86),.026,ALLOY,24)
for z in [.76,.96]:deck(A,-.51,.327,z,.13,.023,.16,SHELL,.006)
deck(A,-.35,.33,1.05,.16,.018,.16,SHELL,.004)
for row in range(5):
    for j in range(5):
        if (row+j)%2:deck(A,-.35+(j-2)*.027,.343,1.05+(row-2)*.027,.026,.002,.026,GRAPH,.001)
A.finish()
A=Assembly('Ground_stake_cable_rubber',col)
tube(A,[(0,-.41,.34),(-.08,-.48,.19),(-.20,-.49,.035),(-.34,-.48,.01),(-.50,-.43,.01)],.012,SEAL,10)
beam(A,(-.50,-.43,-.071),(-.50,-.43,.09),.014,ALLOY,16)
beam(A,(-.55,-.43,.06),(-.45,-.43,.06),.012,FRAME,12)
A.finish()
A=Assembly('Settled_dust_regolith',col)
for x,y,z,w,d in [(-.39,-.16,1.284,.19,.12),(.31,.16,1.284,.20,.12),(-.42,.15,.242,.17,.14),(.43,.15,.242,.17,.14)]:deck(A,x,y,z,w,d,.0018,DUST,.025,.0002)
A.finish()
A=Assembly('Hood_dust_regolith',col,origin=(0,-.32,1.73))
deck(A,0,.045,1.741,1.25,.48,.001,DUST,.012,.0002)
ob=A.finish();ob.rotation_euler.x=hood.rotation_euler.x
bpy.context.view_layer.update()
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
for ob in obs:ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
pts=[v.co for ob in obs for v in ob.data.vertices]
lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
for ob in obs:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(hi[0]+lo[0])/2)*1.6/(hi[0]-lo[0])
        v.co.y=(v.co.y-(hi[1]+lo[1])/2)*1.1/(hi[1]-lo[1])
        v.co.z*=1.8/hi[2]
(HERE/'candidate').mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/kit_survey_console.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=12;sc.render.resolution_x=1050;sc.render.resolution_y=1050
sc.camera.location=(3,4,2.8);aim(sc.camera,(0,0,.88));sc.camera.data.ortho_scale=2.7
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Kit_Survey_Console.blend'),compress=True)
for name,pos,target,zoom in [('front',(3,4,2.8),(0,0,.88),2.7),('rear',(-3,-4,2.8),(0,0,.88),2.7),('side',(4,0,1.8),(0,0,.85),2.7),('hood',(1.8,3,2.3),(0,-.1,1.45),1.5),('robot',(3,2,2),(0,.2,.75),1.45),('skids',(3,4,1.1),(0,0,.27),1.7)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'kit_{name}.png');bpy.ops.render.render(write_still=True)
