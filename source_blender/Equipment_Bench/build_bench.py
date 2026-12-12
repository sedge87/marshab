"""Suit equipment bench: fabrication, optics testing and helmet servicing."""
from pathlib import Path
import sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True);MATS.clear();finishes()
for key in ['basecolor','normal','orm']:
    old=next(im for im in bpy.data.images if im.name==f'cargo_trike_{key}.png')
    new=bpy.data.images.load(str(HERE/'finishes'/f'equipment_bench_{key}.png'))
    if key!='basecolor':new.colorspace_settings.name='Non-Color'
    new.pack()
    for mat in MATS:
        for n in mat.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image==old:n.image=new
MATS[DISPLAY].name='screen';MATS[LIGHT].name='lamp'
screen_bs=MATS[DISPLAY].node_tree.nodes.get('Principled BSDF')
screen_bs.inputs['Base Color'].default_value=(.018,.035,.043,1)
screen_bs.inputs['Emission Strength'].default_value=0
glass=bpy.data.materials.new('glass_tinted');glass.use_nodes=True
bs=glass.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.19,.32,.35,1)
bs.inputs['Transmission Weight'].default_value=.65;bs.inputs['Roughness'].default_value=.13
bs.inputs['Alpha'].default_value=.24;glass.surface_render_method='DITHERED';MATS.append(glass);CLEAR=len(MATS)-1
visor_mat=glass.copy();visor_mat.name='Visor_glass'
visor_bs=visor_mat.node_tree.nodes.get('Principled BSDF')
visor_bs.inputs['Base Color'].default_value=(.065,.18,.22,1)
visor_bs.inputs['Alpha'].default_value=.62;visor_bs.inputs['Transmission Weight'].default_value=.28
MATS.append(visor_mat);VISOR=len(MATS)-1
frame=collection('01 | Bench frame');printbay=collection('02 | Enclosed print bay');rig=collection('03 | Optical test rig');tools=collection('04 | Service tools')
A=Assembly('Bench_shell_frame',frame)
deck(A,0,0,.877,1.5,.9,.046,SHELL,.028)
deck(A,0,.005,.901,1.454,.854,.004,ALLOY,.021)
deck(A,0,.421,.867,1.40,.025,.059,GRAPH,.012)
for x in [-.665,.665]:
    for y in [-.33,.33]:
        deck(A,x,y,.435,.047,.047,.78,FRAME,.007)
        beam(A,(x,y,.03),(x,y,.075),.016,ALLOY,12)
        for z in [.04,.05,.06]:beam(A,(x,y,z),(x,y,z+.003),.020,FRAME,12)
        deck(A,x,y,.017,.095,.095,.034,SEAL,.018)
        for z in [.15,.79]:bolt(A,(x,y+.025,z),(0,1,0),.008)
    deck(A,x,0,.19,.035,.69,.035,FRAME,.006)
    beam(A,(x,-.31,.22),(x,.31,.76),.010,ALLOY)
deck(A,0,-.33,.19,1.33,.035,.035,FRAME,.006)
deck(A,0,-.30,.60,1.30,.17,.022,GRAPH,.008)
for x in [i*.095 for i in range(-6,7)]:deck(A,x,-.30,.615,.006,.17,.020,ALLOY,.002)
for j in range(3):tube(A,[(-.58,-.30+j*.02,.63),(.58,-.30+j*.02,.63),(.65,-.28+j*.02,.58),(.665,-.28+j*.02,.14)],.006,SEAL)
tube(A,[(.665,-.31,.62),(.665,-.31,.12),(.69,-.27,.03),(.66,-.12,.012),(.57,-.08,.012)],.010,SEAL)
deck(A,0,-.427,1.288,1.45,.035,.747,SHELL,.018)
for x in [-.69,.69]:
    deck(A,x,-.397,1.29,.025,.026,.72,FRAME,.007)
    for z in [1,1.32,1.61]:bolt(A,(x,-.38,z),(0,1,0),.007)
deck(A,0,-.404,1.658,1.45,.079,.024,GRAPH,.008)
for x in [-.25,.25]:
    deck(A,x,-.36,1.645,.115,.034,.014,LIGHT,.005)
A.finish()
# Glass-fronted additive manufacturing chamber with complete visible motion system.
A=Assembly('Printer_shell_and_motion',printbay)
px=-.46;py=-.10
deck(A,px,py,.934,.45,.45,.060,GRAPH,.021)
deck(A,px,py+.226,.943,.35,.003,.009,ACCENT,.003)
deck(A,px,py,1.34,.45,.45,.028,SHELL,.018)
deck(A,px,py-.215,1.14,.43,.020,.39,SHELL,.010)
for x in [px-.205,px+.205]:
    for y in [py-.205,py+.205]:deck(A,x,y,1.14,.026,.026,.39,FRAME,.006)
    beam(A,(x,py-.16,.97),(x,py-.16,1.31),.007,ALLOY,12)
    deck(A,x,py-.15,1.236,.023,.028,.055,GRAPH,.005)
beam(A,(px-.18,py-.14,1.251),(px+.18,py-.14,1.251),.009,ALLOY,16)
beam(A,(px-.18,py-.105,1.25),(px+.18,py-.105,1.25),.006,ALLOY,12)
deck(A,px+.04,py-.121,1.24,.060,.062,.062,GRAPH,.009)
beam(A,(px+.04,py-.12,1.212),(px+.04,py-.12,1.18),.012,ALLOY,16,.003)
deck(A,px,py,1.04,.326,.31,.018,ALLOY,.012)
deck(A,px,py,1.051,.315,.30,.005,GRAPH,.008)
for x in [px-.13,px+.13]:
    for y in [py-.12,py+.12]:
        beam(A,(x,y,.965),(x,y,1.029),.005,ALLOY)
        for j in range(5):beam(A,(x,y,.98+j*.007),(x,y,.982+j*.007),.009,FRAME,12)
tube(A,[(px+.04,py-.12,1.27),(px+.06,py-.07,1.31),(px+.13,py+.04,1.31),(px+.185,py+.05,1.24)],.005,SEAL)
for z in [1.0,1.27]:beam(A,(px-.22,py+.216,z-.025),(px-.22,py+.216,z+.025),.012,FRAME,12)
for z in [.969,1.318]:deck(A,px,py+.218,z,.41,.016,.020,FRAME,.005)
tube(A,[(px+.174,py+.225,1.08),(px+.174,py+.255,1.09),(px+.174,py+.255,1.19),(px+.174,py+.225,1.20)],.007,GRAPH)
for i in range(8):deck(A,px+(i-3.5)*.038,py-.207,1.29,.025,.004,.008,GRAPH,.002)
A.finish()
A=Assembly('Printer_window_glass',printbay)
extrusion(A,cham(px,1.145,.389,.329,.008),1,py+.217,py+.220,CLEAR)
for x in [px-.205,px+.205]:extrusion(A,cham(py,1.145,.365,.329,.008),0,x-.001,x+.001,CLEAR)
A.finish()
# Test fixture: three-axis clamp, actual lamp optics and matte calibration plate.
A=Assembly('Optics_test_fixture_metal',rig)
deck(A,.035,.075,.920,.31,.32,.032,GRAPH,.016)
for x in [-.08,.15]:
    beam(A,(x,-.045,.944),(x,.19,.944),.007,ALLOY)
    for y in [-.045,.19]:bolt(A,(x,y,.951),(0,0,1),.008)
beam(A,(.02,.05,.94),(.02,.05,1.13),.014,ALLOY,16)
deck(A,.02,.05,1.095,.066,.053,.044,FRAME,.008)
beam(A,(-.035,.05,1.095),(.07,.05,1.095),.008,ALLOY)
beam(A,(.074,.05,1.095),(.083,.05,1.095),.019,GRAPH,20)
for x in [-.048,.088]:deck(A,x,.043,1.16,.020,.10,.075,FRAME,.006)
beam(A,(.02,.097,1.17),(.02,-.047,1.17),.054,GRAPH,32)
for y in [-.015,.012,.039]:beam(A,(.02,y,1.17),(.02,y+.009,1.17),.058,ALLOY,32)
beam(A,(.02,-.048,1.17),(.02,-.058,1.17),.051,FRAME,32)
beam(A,(.02,-.059,1.17),(.02,-.062,1.17),.044,GLASS,32)
deck(A,.02,-.387,1.184,.16,.012,.16,GRAPH,.011)
for z in [1.11,1.26]:bolt(A,(.02,-.374,z),(0,1,0),.005)
tube(A,[(.02,.11,1.17),(.06,.17,1.15),(.12,.20,.95),(.20,.16,.92),(.23,-.20,.915)],.004,SEAL)
# Visor holder's pads leave the gently curved optical insert visible.
deck(A,.245,.08,.918,.13,.16,.025,GRAPH,.012)
beam(A,(.245,.08,.93),(.245,.08,1.048),.009,ALLOY)
for s in [-1,1]:
    beam(A,(.245,.08,1.035),(.245+s*.069,.08,1.084),.006,FRAME)
    deck(A,.245+s*.069,.08,1.084,.018,.025,.025,SEAL,.006)
A.finish()
A=Assembly('Visor_insert_glass',rig)
rings=[]
for z in [1.07,1.171]:
    rings.append([(.245+.09*sin(t),.08+.09*(1-cos(t)),z-.014*abs(sin(t))) for t in [(-.95+i*1.9/16) for i in range(17)]])
verts=rings[0]+rings[1]
A.part(verts,[(i,i+1,18+i,17+i) for i in range(16)],VISOR,True)
for j in [0,16]:beam(A,verts[j],verts[17+j],.0015,FRAME,6)
A.finish()
# Bench vice, moving jaw guide, threaded spindle and tommy bar.
A=Assembly('Vice_and_helmet_stand_metal',tools)
deck(A,.53,.255,.931,.20,.23,.055,FRAME,.025)
beam(A,(.53,.255,.94),(.53,.255,.97),.077,GRAPH,32)
for x in [.456,.604]:
    for y in [.18,.33]:bolt(A,(x,y,.965),(0,0,1),.009)
deck(A,.53,.235,.985,.12,.18,.040,FRAME,.012)
for y in [.18,.27]:
    deck(A,.53,y,1.032,.14,.034,.073,FRAME,.012)
    deck(A,.53,y+(.020 if y<.2 else -.020),1.053,.13,.008,.026,ALLOY,.004)
    for i in range(9):beam(A,(.475+i*.013,y+(.025 if y<.2 else -.025),1.043),(.475+i*.013,y+(.025 if y<.2 else -.025),1.064),.0015,GRAPH,4)
beam(A,(.53,.17,1.00),(.53,.381,1.00),.009,ALLOY,16)
for i in range(11):beam(A,(.53,.295+i*.006,1.00),(.53,.298+i*.006,1.00),.012,FRAME,12)
beam(A,(.53,.384,.949),(.53,.384,1.051),.005,ALLOY)
for z in [.949,1.051]:beam(A,(.53,.384,z-.005),(.53,.384,z+.005),.009,GRAPH,12)
deck(A,.54,-.19,.916,.22,.22,.022,GRAPH,.015)
beam(A,(.54,-.19,.929),(.54,-.19,1.152),.012,ALLOY,16)
for s in [-1,1]:
    tube(A,[(.54,-.19,1.13),(.54+s*.055,-.19,1.18),(.54+s*.09,-.19,1.20)],.012,FRAME)
    tube(A,[(.54+s*.09,-.25,1.20),(.54+s*.095,-.19,1.212),(.54+s*.09,-.13,1.20)],.014,SEAL)
A.finish()
# Tool rail, serviceable bins, screen and harness connections.
A=Assembly('Back_panel_tools_and_bins',tools)
beam(A,(-.13,-.375,1.48),(.65,-.375,1.48),.010,FRAME,12)
for i in range(5):
    x=.22+i*.09
    tube(A,[(x,-.38,1.49),(x,-.34,1.49),(x,-.34,1.46)],.003,ALLOY)
    beam(A,(x,-.341,1.46),(x,-.341,1.36),.007,ALLOY,12)
    beam(A,(x,-.341,1.40),(x,-.341,1.33),.012,GRAPH,12)
    if i%2:beam(A,(x-.019,-.341,1.46),(x+.019,-.341,1.46),.008,ALLOY,12)
    else:deck(A,x,-.341,1.465,.025,.012,.022,FRAME,.005)
for x in [.27,.54]:
    deck(A,x,-.33,1.10,.25,.17,.15,SHELL,.012)
    deck(A,x,-.239,1.10,.229,.018,.126,GRAPH,.008)
    deck(A,x,-.227,1.10,.212,.008,.112,SHELL,.007)
    tube(A,[(x-.04,-.22,1.11),(x-.04,-.199,1.11),(x+.04,-.199,1.11),(x+.04,-.22,1.11)],.005,ALLOY)
deck(A,-.055,-.369,1.47,.31,.042,.22,GRAPH,.015)
for x in [-.17,.06]:bolt(A,(x,-.344,1.38),(0,1,0),.005)
tube(A,[(-.06,-.42,1.35),(-.12,-.42,1.12),(-.15,-.42,.68),(.40,-.33,.63)],.009,SEAL)
for x in [.40,.48]:beam(A,(x,-.39,1.23),(x,-.36,1.23),.012,FRAME,12)
A.finish()
A=Assembly('screen',tools);extrusion(A,cham(-.055,1.48,.274,.166,.009),1,-.345,-.343,DISPLAY);A.finish()
A=Assembly('lamp',tools)
for x in [.61,.65]:beam(A,(x,-.40,1.58),(x,-.389,1.58),.009,LIGHT,12)
A.finish()
# Foot origin and exact outer footprint, including fittings.
objects=list(bpy.context.scene.objects)
pts=[ob.matrix_world@v.co for ob in objects for v in ob.data.vertices]
mins=[min(v[i] for v in pts) for i in range(3)];maxs=[max(v[i] for v in pts) for i in range(3)]
scale=[1.5/(maxs[0]-mins[0]),.9/(maxs[1]-mins[1]),1]
for ob in objects:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(maxs[0]+mins[0])/2)*scale[0];v.co.y=(v.co.y-(maxs[1]+mins[1])/2)*scale[1]
# Mirror the work zones into the operator's view: printer left, vice right.
for ob in objects:
    for v in ob.data.vertices:v.co.x=-v.co.x
    bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.reverse_faces(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free()
for d in ['candidate','previews']:(HERE/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/equipment_bench.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=20
sc.render.resolution_x=1200;sc.render.resolution_y=1200
sc.camera.location=(3,4,2.7);aim(sc.camera,(0,0,.91));sc.camera.data.ortho_scale=2.45
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Equipment_Bench.blend'),compress=True)
for name,pos,target,zoom in [('front',(3,4,2.7),(0,0,.91),2.45),('rear',(-3,-4,2.7),(0,0,.90),2.45),('optics',(1.8,3,2.3),(.05,0,1.14),1.1)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
