"""Survey console: optical-band controls, articulated screens and sample drawer."""
from pathlib import Path
import sys,shutil
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from fabrication import *
HERE=Path(__file__).resolve().parent
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True);MATS.clear();finishes()
for key in ['basecolor','normal','orm']:
    (HERE/'finishes').mkdir(exist_ok=True)
    target=HERE/'finishes'/f'survey_console_{key}.png'
    shutil.copy2(HERE.parent/'Equipment_Bench/finishes'/f'equipment_bench_{key}.png',target)
    im=bpy.data.images.load(str(target))
    im.name=f'survey_console_{key}'
    if key!='basecolor':im.colorspace_settings.name='Non-Color'
    im.pack()
    for mat in MATS:
        for node in mat.node_tree.nodes:
            if node.type=='TEX_IMAGE' and '_'+key in node.image.name:node.image=im
MATS[DISPLAY].name='screen';bs=MATS[DISPLAY].node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.018,.035,.043,1);bs.inputs['Emission Strength'].default_value=0
MATS[LIGHT].name='lamp'
caps=[]
for name,rgb in [('teal',(.27,.55,.59)),('amber',(.83,.55,.16)),('white',(.8,.83,.8)),('orange',(.81,.25,.06)),('graphite',(.07,.10,.12))]:
    mat=bpy.data.materials.new('Sample_cap_'+name);mat.diffuse_color=(*rgb,1);mat.use_nodes=True
    bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*rgb,1);bs.inputs['Roughness'].default_value=.48
    MATS.append(mat);caps.append(len(MATS)-1)
frame=collection('01 | Adjustable desk');screens=collection('02 | Instrument displays');controls=collection('03 | Physical controls');service=collection('04 | Samples and harness')
A=Assembly('Desk_shell_frame',frame)
deck(A,0,-.05,.871,1.4,.90,.058,SHELL,.035)
deck(A,0,-.052,.903,1.36,.86,.006,GRAPH,.028)
deck(A,0,.388,.875,1.32,.032,.057,FRAME,.012)
for s in [-1,1]:
    x=s*.545
    deck(A,x,-.04,.031,.25,.87,.062,GRAPH,.035)
    for y in [-.37,.30]:deck(A,x,y,.012,.18,.12,.024,SEAL,.025)
    deck(A,x,-.16,.39,.14,.20,.68,SHELL,.023)
    deck(A,x,-.16,.72,.094,.143,.22,ALLOY,.015)
    deck(A,x,-.16,.63,.15,.21,.032,GRAPH,.018)
    for z in [.15,.56]:
        for y in [-.225,-.095]:bolt(A,(x+s*.073,y,z),(s,0,0),.009)
    deck(A,x,-.05,.819,.16,.68,.047,FRAME,.017)
    for y in [-.32,.23]:bolt(A,(x,y,.844),(0,0,1),.009)
    beam(A,(x,-.13,.31),(x,.22,.80),.016,FRAME,12)
deck(A,0,-.17,.70,1.05,.12,.06,FRAME,.013)
deck(A,0,-.39,.62,1.02,.16,.033,GRAPH,.011)
for x in [i*.075 for i in range(-6,7)]:deck(A,x,-.39,.644,.008,.15,.026,ALLOY,.003)
for s in [-1,1]:
    x=s*.32
    deck(A,x,-.335,1.03,.075,.12,.25,FRAME,.010)
    deck(A,x,-.335,.924,.15,.19,.032,SHELL,.012)
    for dx in [-.05,.05]:bolt(A,(x+dx,-.27,.944),(0,0,1),.008)
A.finish()
# Curved main chassis. The display follows a shallow horizontal arc and tilts back.
def surface_y(x,z):return -.26+.055*(x/.45)**2-(z-1.13)*.24
def curved(A,xlo,xhi,zlo,zhi,offset,thick,mat,n=32):
    xs=[xlo+(xhi-xlo)*i/n for i in range(n+1)]
    verts=[(x,surface_y(x,z)+offset+d,z) for d in [0,-thick] for z in [zlo,zhi] for x in xs]
    N=n+1;faces=[]
    for i in range(n):
        faces.extend([(i,i+1,N+i+1,N+i),(2*N+i,3*N+i,3*N+i+1,2*N+i+1),(i,2*N+i,2*N+i+1,i+1),(N+i,N+i+1,3*N+i+1,3*N+i)])
    faces.extend([(0,N,3*N,2*N),(n,2*N+n,3*N+n,N+n)])
    A.part(verts,faces,mat,True)
A=Assembly('Main_display_shell',screens)
curved(A,-.45,.45,1.12,1.65,0,.060,SHELL)
curved(A,-.426,.426,1.145,1.623,.002,.009,GRAPH)
for x in [-.41,.41]:
    for z in [1.14,1.63]:bolt(A,(x,surface_y(x,z)+.004,z),(0,1,0),.006)
for x in [i*.047 for i in range(-7,8)]:
    deck(A,x,surface_y(x,1.57)-.063,1.57,.027,.005,.060,GRAPH,.004)
curved(A,-.18,.18,1.225,1.375,-.063,.014,FRAME,12)
for x in [-.14,.14]:
    for z in [1.255,1.345]:bolt(A,(x,surface_y(x,z)-.079,z),(0,-1,0),.006)
A.finish()
A=Assembly('screen',screens)
curved(A,-.408,.408,1.16,1.605,.005,.001,DISPLAY)
A.finish()
# Two articulated side displays with their own hinge and cable service loops.
for s in [-1,1]:
    x=s*.565;origin=(x,-.10,1.34)
    A=Assembly('Side_display_shell_'+str(s),screens,origin)
    deck(A,x,-.12,1.34,.249,.061,.365,SHELL,.018)
    deck(A,x,-.086,1.34,.224,.011,.335,GRAPH,.013)
    for z in [1.185,1.495]:bolt(A,(x,-.076,z),(0,1,0),.005)
    for i in range(5):deck(A,x+(i-2)*.035,-.154,1.435,.024,.005,.035,GRAPH,.003)
    shell=A.finish();shell.rotation_euler.z=s*math.radians(17)
    A=Assembly('screen_'+('L' if s>0 else 'R'),screens,origin)
    extrusion(A,cham(x,1.345,.203,.295,.009),1,-.079,-.077,DISPLAY)
    pane=A.finish();pane.rotation_euler.z=s*math.radians(17)
    A=Assembly('Screen_arm_metal_'+str(s),screens)
    beam(A,(s*.32,-.34,1.23),(s*.50,-.24,1.23),.020,FRAME,16)
    beam(A,(s*.50,-.24,1.23),(x,-.17,1.34),.018,ALLOY,16)
    for xx,y,z in [(s*.32,-.34,1.23),(s*.50,-.24,1.23),(x,-.17,1.34)]:
        beam(A,(xx,y-.025,z),(xx,y+.025,z),.032,GRAPH,20)
        bolt(A,(xx,y+.028,z),(0,1,0),.016)
    tube(A,[(x,-.16,1.29),(x+s*.04,-.23,1.23),(s*.50,-.29,1.16),(s*.39,-.34,1.12),(s*.32,-.34,1.20)],.006,SEAL)
    A.finish()
# Front control surface: knurled band selector, five guarded toggles and trackball.
A=Assembly('Control_surface_shell',controls)
deck(A,0,.177,.935,.94,.30,.058,SHELL,.020)
deck(A,0,.177,.967,.901,.264,.007,GRAPH,.015)
for x in [-.426,.426]:
    for y in [.073,.281]:bolt(A,(x,y,.974),(0,0,1),.006)
beam(A,(.30,.17,.969),(.30,.17,.982),.082,FRAME,48)
beam(A,(.30,.17,.981),(.30,.17,1.023),.063,GRAPH,48)
for i in range(36):
    t=i*tau/36;beam(A,(.30+.061*cos(t),.17+.061*sin(t),.99),(.30+.061*cos(t),.17+.061*sin(t),1.017),.0025,ALLOY,6)
beam(A,(.30,.17,1.023),(.30,.17,1.026),.053,ALLOY,40)
deck(A,.30,.203,1.029,.007,.021,.003,ACCENT,.002)
for i in range(5):
    x=.12-i*.062
    deck(A,x,.125,.980,.043,.061,.012,FRAME,.006)
    beam(A,(x,.125,.987),(x,.136,1.022),.004,ALLOY,8)
    beam(A,(x,.136,1.018),(x,.138,1.030),.007,GRAPH,10)
    for xx in [x-.021,x+.021]:tube(A,[(xx,.10,.98),(xx,.10,1.025),(xx,.15,1.025),(xx,.15,.98)],.0025,FRAME,6)
deck(A,-.32,.18,.982,.15,.17,.025,FRAME,.016)
beam(A,(-.32,.18,.993),(-.32,.18,1.001),.052,SEAL,40)
# A lathed spherical cap gives the ball a smooth, visible crown.
r=.044;levels=9;n=40
loft(A,[[(-.32+r*cos(t)*cos(i*tau/n),.18+r*cos(t)*sin(i*tau/n),.998+r*sin(t)) for i in range(n)] for t in [j*pi/2/levels for j in range(levels)]],ALLOY,True)
for x in [-.37,-.27]:deck(A,x,.25,.998,.035,.038,.016,GRAPH,.006)
A.finish()
# Open sample drawer under the front edge; colour-only vial caps.
A=Assembly('Sample_drawer_shell',service)
deck(A,-.05,.32,.756,.57,.36,.018,FRAME,.012)
for x in [-.325,.225]:deck(A,x,.32,.80,.020,.36,.082,SHELL,.007)
deck(A,-.05,.49,.795,.59,.020,.091,SHELL,.009)
deck(A,-.05,.155,.795,.55,.020,.078,GRAPH,.007)
for x in [-.35,.25]:
    deck(A,x,.24,.78,.019,.34,.025,ALLOY,.005)
    for y in [.12,.35]:bolt(A,(x,y,.796),(0,0,1),.005)
tube(A,[(-.14,.502,.80),(-.14,.523,.80),(.04,.523,.80),(.04,.502,.80)],.006,FRAME)
deck(A,-.05,.438,.781,.46,.088,.028,GRAPH,.008)
for i in range(7):
    x=-.245+i*.065
    beam(A,(x,.438,.789),(x,.438,.848),.016,GLASS,20)
    beam(A,(x,.438,.849),(x,.438,.863),.018,caps[i%5],20)
    beam(A,(x,.438,.81),(x,.438,.82),.017,FRAME,20)
A.finish()
# Rear harness, strain reliefs, access cover and paired lamp apertures.
A=Assembly('Rear_harness_rubber',service)
for i in range(4):
    x=(i-1.5)*.035
    tube(A,[(x,-.40,.63),(x,-.45,.78),(x,-.46,1.08),(x,-.455,1.60),(x,-.455,1.90)],.015,SEAL,10)
for z in [.80,1.05,1.49,1.83]:
    deck(A,0,-.455,z,.17,.057,.022,FRAME,.007)
    for x in [-.072,.072]:bolt(A,(x,-.424,z),(0,1,0),.005)
deck(A,0,-.44,.79,.25,.085,.10,GRAPH,.012)
for x in [-.08,0,.08]:beam(A,(x,-.489,.79),(x,-.50,.79),.019,ALLOY,16)
deck(A,0,-.38,1.67,.45,.06,.04,FRAME,.012)
for x in [-.18,.18]:
    beam(A,(x,-.369,1.68),(x,-.347,1.68),.014,FRAME,20)
A.finish()
A=Assembly('lamp',screens)
for x in [-.18,.18]:beam(A,(x,-.346,1.68),(x,-.343,1.68),.010,LIGHT,16)
A.finish()
bpy.context.view_layer.update()
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
for ob in obs:ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4)
pts=[v.co for ob in obs for v in ob.data.vertices]
lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
for ob in obs:
    for v in ob.data.vertices:
        v.co.x=(v.co.x-(hi[0]+lo[0])/2)*1.4/(hi[0]-lo[0])
        v.co.y=(v.co.y-(hi[1]+lo[1])/2)*1.0/(hi[1]-lo[1])
for d in ['candidate','previews']:(HERE/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(HERE/'candidate/survey_console.glb'),export_format='GLB',use_selection=True,export_yup=True)
setup();sc=bpy.context.scene;sc.cycles.samples=16;sc.render.resolution_x=1200;sc.render.resolution_y=1200
sc.camera.location=(3,4,2.5);aim(sc.camera,(0,0,.95));sc.camera.data.ortho_scale=2.55
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Survey_Console.blend'),compress=True)
for name,pos,target,zoom in [('front',(3,4,2.5),(0,0,.95),2.55),('rear',(-3,-4,2.5),(0,0,.95),2.55),('controls',(1.8,3,2.4),(0,.15,1.02),1.25),('screens',(-2,4,2.0),(0,-.2,1.4),1.65),('samples',(-1.4,3,1.5),(-.05,.43,.80),.80),('frame',(3,4,1.1),(0,0,.43),1.9)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
