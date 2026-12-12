"""Six-metre spectrometer mast, guyed tripod and pan/tilt optical head."""
from pathlib import Path
import sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True);MATS.clear();finishes()
for key in ['basecolor','normal','orm']:
    im=bpy.data.images.load(str(HERE/'finishes'/f'survey_mast_{key}.png'))
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack()
    for mat in MATS:
        for node in mat.node_tree.nodes:
            if node.type=='TEX_IMAGE' and '_'+key in node.image.name:node.image=im
dust=MATS[DUST];dust.surface_render_method='DITHERED'
nt=dust.node_tree;tex=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and '_basecolor' in n.image.name)
nt.links.new(tex.outputs['Alpha'],nt.nodes.get('Principled BSDF').inputs['Alpha'])
base=collection('01 | Anchored tripod');mast=collection('02 | Telescoping mast');head=collection('03 | Pan tilt instruments');solar=collection('04 | Solar and power')
feet=[(-.5,-.5),(.5,-.5),(0,.5)]
A=Assembly('Tripod_frame_metal',base)
for x,y in feet:
    deck(A,x,y,.013,.20,.20,.026,SEAL,.025)
    deck(A,x,y,.043,.20,.20,.034,FRAME,.025)
    deck(A,x,y,.061,.17,.17,.003,DUST,.020,.0005)
    beam(A,(x,y,.06),(x,y,.15),.026,ALLOY,20)
    for z in [.08,.095,.11,.125]:beam(A,(x,y,z),(x,y,z+.004),.029,FRAME,16)
    a=Vector((x,y,.15));b=Vector((0,0,1.03))
    beam(A,a,a.lerp(b,.57),.022,FRAME,16)
    beam(A,a.lerp(b,.49),b,.017,ALLOY,16)
    beam(A,a.lerp(b,.54),a.lerp(b,.58),.026,GRAPH,16)
    for dx,dy in [(-.064,-.064),(.064,.064)]:
        bolt(A,(x+dx,y+dy,.061),(0,0,1),.012)
        beam(A,(x+dx,y+dy,.024),(x+dx,y+dy,.068),.008,ALLOY,12)
    beam(A,(x,y,.10),(0,0,.18),.014,FRAME,12)
beam(A,(0,0,.04),(0,0,.23),.092,FRAME,40)
for z in [.07,.20,1.03]:beam(A,(0,0,z),(0,0,z+.032),.075,GRAPH,32)
for i in range(6):
    t=i*tau/6;bolt(A,(.074*cos(t),.074*sin(t),.237),(0,0,1),.008)
A.finish()
A=Assembly('Mast_tubes_shell_metal',mast)
beam(A,(0,0,.23),(0,0,2.70),.056,SHELL,40)
beam(A,(0,0,2.65),(0,0,5.20),.043,ALLOY,40)
for z in [1.05,2.62,3.62,5.15]:
    beam(A,(0,0,z),(0,0,z+.045),.069,FRAME,40)
    beam(A,(0,0,z+.015),(0,0,z+.024),.071,SEAL,40)
    for x in [-.076,.076]:
        deck(A,x,0,z+.022,.022,.055,.044,FRAME,.006)
        bolt(A,(x,.031,z+.022),(0,1,0),.008)
beam(A,(0,0,2.69),(0,0,2.71),.058,ACCENT,40)
for z in [.40,.80,1.20,1.60,2.0,2.4,3.0,3.6,4.2,4.8]:
    deck(A,0,-.063,z,.035,.021,.029,FRAME,.004)
    bolt(A,(.018,-.071,z),(1,0,0),.004)
A.finish()
# Three tensioned guys, each with a threaded, open-body turnbuckle at its anchor.
A=Assembly('Guy_wires_and_tensioners_metal',mast)
for x,y in feet:
    bottom=Vector((x*.90,y*.90,.12));top=Vector((x*.07,y*.07,3.66));axis=(top-bottom).normalized()
    side=axis.cross(Vector((0,0,1))).normalized()
    a=bottom+axis*.09;b=bottom+axis*.22
    beam(A,b,top,.0025,ALLOY,8)
    beam(A,bottom,a,.005,ALLOY,8)
    for sign in [-1,1]:beam(A,a+side*.010,b+side*.010,.003,FRAME,8)
    for pt in [a,b]:
        beam(A,pt-axis*.007,pt+axis*.007,.014,ALLOY,6)
    for j in range(6):
        p=bottom+axis*(.025+j*.009);beam(A,p,p+axis*.003,.007,FRAME,8)
    deck(A,x*.90,y*.90,.10,.060,.060,.022,FRAME,.006)
    bolt(A,(x*.90,y*.90,.114),(0,0,1),.010)
    beam(A,top-axis*.025,top+axis*.020,.012,FRAME,12)
A.finish()
# Ballast and electrical enclosure with service seals, captive fasteners and sockets.
A=Assembly('Ballast_and_power_shell',base)
deck(A,.235,-.04,.14,.30,.31,.22,GRAPH,.025)
deck(A,.235,-.04,.16,.28,.29,.20,SHELL,.019)
deck(A,.235,-.04,.265,.30,.31,.018,FRAME,.018)
deck(A,.235,-.04,.275,.25,.26,.002,DUST,.014,.0004)
for x in [.13,.34]:
    for y in [-.14,.06]:bolt(A,(x,y,.278),(0,0,1),.008)
deck(A,.235,.109,.15,.22,.013,.13,GRAPH,.010)
deck(A,.235,.118,.15,.20,.006,.112,SHELL,.008)
for x in [.16,.31]:
    for z in [.11,.19]:bolt(A,(x,.123,z),(0,1,0),.005)
for x in [.17,.30]:
    beam(A,(x,-.193,.15),(x,-.218,.15),.017,ALLOY,16)
    beam(A,(x,-.218,.15),(x,-.23,.15),.020,GRAPH,16)
tube(A,[(.17,-.23,.15),(.17,-.28,.12),(.10,-.25,.09),(0,-.08,.17),(0,-.08,.35)],.009,SEAL)
tube(A,[(.30,-.23,.15),(.32,-.32,.13),(.28,-.45,.06),(.28,-.55,.04),(.28,-.55,0)],.009,SEAL)
A.finish()
# Yaw bearing, sealed pitch trunnions and fork support the optical head.
A=Assembly('Pan_tilt_frame_metal',head)
for z,r,h,mat in [(5.20,.078,.030,FRAME),(5.23,.081,.014,SEAL),(5.244,.085,.039,ALLOY),(5.283,.083,.012,GRAPH)]:
    beam(A,(0,0,z),(0,0,z+h),r,mat,48)
for i in range(8):
    t=i*tau/8;bolt(A,(.067*cos(t),.067*sin(t),5.298),(0,0,1),.006)
deck(A,0,0,5.319,.60,.18,.045,FRAME,.014)
for s in [-1,1]:
    deck(A,s*.285,0,5.448,.030,.15,.258,FRAME,.012)
    beam(A,(s*.252,0,5.55),(s*.313,0,5.55),.049,GRAPH,32)
    beam(A,(s*.310,0,5.55),(s*.325,0,5.55),.040,ALLOY,32)
    bolt(A,(s*.327,0,5.55),(s,0,0),.014)
A.finish()
A=Assembly('Instrument_head_shell',head)
deck(A,0,0,5.56,.50,.34,.31,SHELL,.025)
deck(A,0,.176,5.56,.47,.020,.28,GRAPH,.018)
deck(A,0,.190,5.56,.448,.013,.26,SHELL,.015)
for x in [-.215,.215]:
    for z in [5.45,5.67]:bolt(A,(x,.199,z),(0,1,0),.006)
deck(A,0,.045,5.729,.52,.45,.020,SHELL,.018)
deck(A,0,.11,5.741,.39,.20,.002,DUST,.012,.0004)
deck(A,0,-.179,5.555,.40,.022,.215,FRAME,.014)
for i in range(10):deck(A,(i-4.5)*.035,-.196,5.56,.012,.025,.18,ALLOY,.003)
for x in [-.18,.18]:
    for z in [5.46,5.65]:bolt(A,(x,-.211,z),(0,-1,0),.005)
# Broad primary telescope and a 0.34 m stereo baseline, each with retaining rings.
for x,z,r in [(0,5.61,.086),(-.17,5.51,.032),(.17,5.51,.032)]:
    for y,d,rr,mat in [(.199,.016,r*1.22,FRAME),(.215,.025,r*1.13,GRAPH),(.240,.008,r*1.19,ALLOY),(.248,.008,r*1.05,GRAPH)]:
        beam(A,(x,y,z),(x,y+d,z),rr,mat,48)
    beam(A,(x,.257,z),(x,.260,z),r,GLASS,48)
    for j in range(4):
        t=j*tau/4;bolt(A,(x+r*1.12*cos(t),.258,z+r*1.12*sin(t)),(0,1,0),.0035)
# Short antenna and strain-relieved rear cable loop.
beam(A,(-.17,-.10,5.72),(-.17,-.10,5.76),.018,GRAPH,16)
beam(A,(-.17,-.10,5.76),(-.17,-.10,6.0),.004,ALLOY,8,.002)
tube(A,[(.10,-.18,5.45),(.13,-.24,5.38),(.10,-.26,5.25),(.02,-.18,5.18),(0,-.078,5.06)],.008,SEAL)
A.finish()
# Tilted photovoltaic panel: cells, bus bars, edge channels and cable service loop.
panel_origin=(.19,0,2.50)
A=Assembly('Solar_panel_glass_frame',solar,panel_origin)
deck(A,.19,0,2.50,.72,.44,.022,FRAME,.015)
deck(A,.19,0,2.514,.685,.405,.006,GRAPH,.011)
for row in range(4):
    for col in range(6):
        x=.19+(col-2.5)*.108;y=(row-1.5)*.098
        deck(A,x,y,2.519,.102,.091,.003,CELL,.004,.0004)
        for offset in [-.025,.025]:deck(A,x+offset,y,2.521,.0015,.087,.0007,ALLOY,.0002,.0001)
for x in [-.16,.54]:deck(A,x,0,2.520,.014,.42,.020,ALLOY,.004)
for y in [-.211,.211]:deck(A,.19,y,2.520,.69,.015,.020,ALLOY,.004)
deck(A,.19,.202,2.531,.53,.026,.0015,DUST,.004,.0003)
for x in [-.13,.51]:
    for y in [-.19,.19]:bolt(A,(x,y,2.532),(0,0,1),.004)
panel=A.finish();panel.rotation_euler.x=math.radians(-32)
A=Assembly('Solar_mount_metal',solar)
beam(A,(0,0,2.35),(.19,0,2.48),.018,FRAME,16)
beam(A,(0,-.045,2.20),(.19,-.10,2.53),.010,ALLOY,12)
beam(A,(.09,0,2.48),(.29,0,2.48),.025,GRAPH,24)
for x in [.08,.30]:bolt(A,(x,0,2.48),(-1 if x<.19 else 1,0,0),.012)
tube(A,[(.19,-.10,2.53),(.21,-.15,2.32),(.13,-.16,2.20),(0,-.078,2.20)],.006,SEAL)
tube(A,[(0,-.078,5.06),(0,-.078,3.0),(0,-.078,.35)],.008,SEAL)
A.finish()
bpy.context.view_layer.update()
for ob in list(bpy.context.scene.objects):
    ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
for d in ['candidate','previews']:(HERE/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/survey_mast.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=16;sc.render.resolution_x=1100;sc.render.resolution_y=1500
sc.camera.location=(6,9,5.5);aim(sc.camera,(0,0,3));sc.camera.data.ortho_scale=6.8
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Survey_Mast.blend'),compress=True)
for name,pos,target,zoom,wide in [('front',(6,9,5.5),(0,0,3),6.8,False),('rear',(-6,-9,5.5),(0,0,3),6.8,False),('side',(10,0,6),(0,0,3),6.8,False),('head',(1.6,2.5,6.2),(0,.04,5.55),1.02,True),('footing',(2,3,1.6),(0,0,.48),1.85,True),('solar',(1.9,2.2,3.3),(.17,0,2.50),1.25,True)]:
    sc.render.resolution_x=1200 if wide else 1100;sc.render.resolution_y=1200 if wide else 1500
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
