"""Run with Blender in background. Authored in metres, nose towards Blender -Y."""
from pathlib import Path
import sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from fabrication import *
from running_gear import wheel,fender
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
finishes()
chassis=collection("01   |   Weldment and traction")
body=collection("02   |   Power and rider")
front=collection("03   |   Steering head")
wheels=collection("04   |   Running gear")
cargo=collection("05   |   Load carrier")
head=(0,-.73,1.02)
# Double cradle. Both spars meet a transverse seat and rack crossmember.
A=Assembly("Twin_cradle_frame",chassis)
for s in [-1,1]:
    tube(A,[(s*.055,-.72,1.06),(s*.092,-.66,.91),(s*.18,-.41,.42),(s*.19,-.32,.31),(s*.19,.35,.31),(s*.35,.63,.53),(s*.52,1.19,.69)],.032,GRAPH,12)
    tube(A,[(s*.075,-.70,.99),(s*.14,-.47,.79),(s*.21,-.04,.74),(s*.225,.29,.77),(s*.53,.56,.82),(s*.54,1.27,.84)],.026,FRAME)
    beam(A,(s*.19,.30,.32),(s*.215,.11,.74),.021,GRAPH)
    for bottom,top in [((s*.345,.63,.535),(s*.55,.47,.849)),((s*.52,1.18,.686),(s*.55,1.24,.849))]:
        beam(A,bottom,top,.027,FRAME)
for yy,zz,ww in [(-.29,.32,.195),(.25,.33,.20),(.31,.75,.23),(.54,.80,.53),(1.22,.82,.53)]:
    beam(A,(-ww,yy,zz),(ww,yy,zz),.027,GRAPH)
beam(A,(0,-.75,.92),(0,-.69,1.15),.058,GRAPH,20)
A.finish()

A=Assembly("Controller_cradle_and_sump_frame",chassis)
yz_shell(A,[(.43,.19,.59,.738),(.52,.27,.547,.771),(.74,.265,.555,.775),(.85,.203,.606,.76)],GRAPH)
for s in [-1,1]:
    for j in range(7):
        yy=.51+j*.040
        extrusion(A,[(yy,.589),(yy+.014,.582),(yy+.041,.716),(yy+.025,.722)],0,s*.254,s*.278,FRAME)
    beam(A,(s*.21,.47,.61),(s*.305,.57,.504),.023,FRAME)
    tube(A,[(s*.19,.72,.61),(s*.22,.766,.57),(s*.203,.803,.475),(s*.177,.903,.45)],.020,SEAL,10)
    tube(A,[(s*.205,-.22,.309),(s*.231,-.13,.301),(s*.233,.25,.305),(s*.288,.434,.418)],.020,ALLOY)
A.finish()

A=Assembly("Transaxle_and_reduction_frame",chassis)
turn(A,(0,.95,.42),[(-.20,.055),(-.17,.114),(-.10,.126),(.10,.126),(.17,.112),(.20,.055)],FRAME,28)
for s in [-1,1]:
    beam(A,(s*.17,.95,.42),(s*.67,.95,.42),.040,ALLOY,16)
    # Trailing arms triangulated into an upright, with inboard spring mounts.
    for y,z in [(.23,.37),(.46,.54)]:
        tube(A,[(s*.255,y,z),(s*.44,y+.15,z-.035),(s*.595,.95,.42)],.029,GRAPH,10)
    for i in range(6):
        x=s*(.52+i*.015)
        turn(A,(x,.95,.42),[(-.008,.041),(-.003,.060),(.004,.060),(.008,.041)],SEAL,14)
    a=(s*.49,.85,.41);b=(s*.46,.60,.79)
    beam(A,a,b,.027,ALLOY,12)
    axis=(Vector(b)-Vector(a)).normalized();u=axis.orthogonal().normalized();v=axis.cross(u)
    spring=[]
    for i in range(55):
        t=i/54;a0=t*tau*6
        spring.append(tuple(Vector(lerp(a,b,.13+.74*t))+.040*(u*cos(a0)+v*sin(a0))))
    tube(A,spring,.009,GRAPH,6)
    for t in [.10,.86]:beam(A,lerp(a,b,t),lerp(a,b,t+.06),.052,FRAME,12)
    deck(A,s*.605,.99,.55,.075,.105,.105,GRAPH)
    beam(A,(s*.49,.83,.46),(s*.59,.99,.55),.020,FRAME)
for k in range(7):
    xx=-.09+k*.030
    turn(A,(xx,.95,.42),[(-.003,.125),(-.003,.137),(.003,.137),(.003,.125)],GRAPH,20)
A.finish()
# Under-seat exchangeable battery. Separate sealed cover, over-centre latches,
# extraction grip, insulated power loom and impact protection.
A=Assembly("Traction_module_shell_white",body)
yz_shell(A,[(-.34,.145,.365,.59),(-.26,.223,.315,.71),(.18,.225,.315,.72),(.31,.17,.36,.66)],GRAPH)
for s in [-1,1]:
    outline=[(-.275,.40),(-.21,.365),(.19,.365),(.278,.425),(.256,.635),(.194,.687),(-.195,.687),(-.272,.613)]
    extrusion(A,outline,0,s*.217,s*.232,SHELL)
    extrusion(A,[(-.206,.405),(.155,.405),(.201,.437),(-.182,.437)],0,s*.232,s*.236,ACCENT)
    # Side access cartridge with raised surround and recessed cooling slots.
    extrusion(A,[(-.17,.50),(-.14,.475),(.145,.475),(.184,.511),(.175,.606),(-.14,.606)],0,s*.232,s*.241,GRAPH)
    for j in range(6):
        yy=-.125+j*.049
        extrusion(A,[(yy,.498),(yy+.014,.498),(yy+.042,.581),(yy+.028,.581)],0,s*.241,s*.248,FRAME)
    for yy,zz in [(-.213,.46),(.199,.46),(-.188,.64),(.197,.636)]: bolt(A,(s*.233,yy,zz),(s,0,0),.011)
    for yy in [-.149,.131]:
        deck(A,s*.234,yy,.686,.021,.045,.082,GRAPH,.006)
        beam(A,(s*.250,yy-.018,.702),(s*.250,yy+.018,.702),.008,ALLOY)
    tube(A,[(s*.203,-.17,.376),(s*.257,-.16,.343),(s*.26,.14,.343),(s*.214,.17,.374)],.013,ALLOY)
    tube(A,[(s*.15,.29,.55),(s*.19,.37,.50),(s*.205,.52,.47),(s*.13,.75,.49),(s*.099,.90,.49)],.014,SEAL)
    beam(A,(s*.15,.275,.55),(s*.15,.32,.55),.023,FRAME,8)
yz_shell(A,[(-.30,.16,.657,.68),(-.22,.233,.687,.729),(.20,.231,.695,.734),(.28,.18,.656,.683)],SHELL)
A.finish()

A=Assembly("Saddle_and_lumbar_graphite",body)
# A tapered saddle with segmented, crowned squabs. Back pad is narrowed for an EVA pack.
yz_shell(A,[(-.23,.115,.843,.877),(-.15,.204,.829,.896),(.12,.267,.835,.91),(.31,.231,.87,.926)],FRAME)
yz_shell(A,[(-.236,.107,.866,.887),(-.16,.188,.857,.886),(.09,.246,.872,.902),(.248,.231,.890,.920),(.30,.207,.904,.93)],SEAL)
# Tailored saddle with a rounded nose, raised side bolsters and shallow
# stitched channels pressed into one uninterrupted upholstery skin.
sections=[(-.230,.108,.910),(-.212,.151,.923),(-.166,.190,.936),(-.106,.212,.938),
          (-.098,.216,.932),(-.087,.220,.940),(.020,.240,.947),(.028,.242,.940),
          (.039,.244,.949),(.154,.247,.956),(.164,.246,.950),(.176,.244,.959),
          (.252,.232,.970),(.286,.213,.965),(.301,.198,.952)]
seat_sections=[]
for yy,w,zz in sections:
    profile=[(-.88,-.048),(.88,-.048),(.99,-.034),(1,-.020),(.97,-.006),(.86,.005),(.72,.007),(.53,.001),(0,-.004),(-.53,.001),(-.72,.007),(-.86,.005),(-.97,-.006),(-1,-.020),(-.99,-.034)]
    seat_sections.append([(w*u,yy,zz+v) for u,v in profile])
loft(A,seat_sections,SEAT,True)
for s in [-1,1]:
    tube(A,[(s*.16,.15,.845),(s*.222,.272,.887),(s*.216,.335,1.045),(s*.18,.343,1.064)],.015,ALLOY)
yz_shell(A,[(.247,.183,.949,1.018),(.269,.211,.935,1.090),(.314,.207,.942,1.103),(.342,.178,.974,1.076)],SEAT)
for y in [-.10,.155]: beam(A,(-.157,y,.764),(.157,y,.764),.024,GRAPH)
for s in [-1,1]:
    beam(A,(s*.15,-.10,.76),(s*.15,-.09,.861),.029,FRAME)
    beam(A,(s*.15,.175,.76),(s*.15,.20,.86),.031,FRAME)
    tube(A,[(s*.116,-.219,.892),(s*.201,-.145,.898),(s*.243,.027,.908),(s*.247,.134,.918),(s*.222,.262,.933)],.004,SEAL,6)
    extrusion(A,[(-.102,.761),(-.054,.759),(.015,.844),(-.137,.854)],0,s*.145,s*.172,GRAPH)
    bolt(A,(s*.174,-.078,.791),(s,0,0),.018)
A.finish()
# Step pans have real drain openings between cross-cleats. Named origins are
# the original boarding points, independent of each pan's outward extension.
for s,n in [(-1,"Board_Left"),(1,"Board_Right")]:
    A=Assembly(n,body,(s*.20,-.30,.275))
    x=s*.315
    path=cham(x,-.265,.265,.655,.06)
    tube(A,[(u,v,.287) for u,v in path],.017,FRAME,8,True)
    for j in range(9):
        y=-.512+j*.062
        deck(A,x,y,.285,.237,.043,.027,GRAPH,.012,.003)
        for k in range(4):
            deck(A,x+(k-1.5)*.053,y,.302,.035,.019,.009,SEAL,.005,.002)
    for yy in [-.45,-.04]:
        beam(A,(s*.12,yy,.375),(s*.395,yy,.273),.021,FRAME)
    A.finish()
# Narrow forward spine cowling carries the steering bearings and leaves the knees clear.
A=Assembly("Headstock_cowling_shell_white",body)
yz_shell(A,[(-.732,.073,.877,1.069),(-.632,.117,.758,1.035),(-.477,.141,.627,.900),(-.335,.128,.546,.725),(-.283,.105,.552,.65)],GRAPH)
yz_shell(A,[(-.722,.070,.94,1.079),(-.63,.119,.821,1.055),(-.475,.145,.696,.922),(-.341,.13,.635,.748)],SHELL)
for s in [-1,1]:
    extrusion(A,[(-.59,.865),(-.568,.847),(-.432,.735),(-.452,.761)],0,s*.14,s*.143,GRAPH)
A.finish()

A=Assembly("Steer_FC",front,head)
for s in [-1,1]:
    a=(s*.158,-.95,.42);b=(s*.158,-.705,1.093)
    beam(A,a,lerp(a,b,.45),.033,FRAME,16)
    beam(A,lerp(a,b,.38),b,.024,ALLOY,16)
    for t in [.02,.35,.405,.79,.93]: beam(A,lerp(a,b,t),lerp(a,b,t+.037),.038,GRAPH,12)
    for j in range(7):
        t=.46+j*.043
        beam(A,lerp(a,b,t),lerp(a,b,t+.020),.033,SEAL,12,.037)
        beam(A,lerp(a,b,t+.020),lerp(a,b,t+.040),.037,SEAL,12,.032)
    bolt(A,a,(s,0,0),.023)
    tube(A,[(s*.15,-.925,.51),(s*.168,-1.0,.63),(s*.14,-1.15,.815)],.011,FRAME)
for yy,zz in [(-.754,.96),(-.71,1.077)]:deck(A,0,yy,zz,.369,.093,.042,FRAME,.029)
# Opposed piston brake caliper stays with fork.
extrusion(A,[(-.88,.497),(-.847,.491),(-.812,.529),(-.842,.574),(-.905,.566),(-.92,.539)],0,-.160,-.111,GRAPH)
tube(A,[(-.157,-.851,.548),(-.191,-.830,.657),(-.186,-.84,.81),(-.172,-.768,.977),(-.135,-.733,1.077)],.008,SEAL)
fender(A,0,-.95,.139,True)
# Faceted twin-projector nacelle. An elastomer reveal follows the white casting.
yz_shell(A,[(-.94,.135,1.000,1.130),(-.911,.183,.978,1.164),(-.82,.192,.970,1.177),(-.74,.143,.983,1.145)],SHELL)
yz_shell(A,[(-.956,.132,1.008,1.124),(-.941,.151,.997,1.136),(-.922,.158,.994,1.138)],GRAPH)
def fascia(x,w,z,h,front_y,back_y,material,corner=.012):
    extrusion(A,cham(x,z,w,h,corner),1,front_y,back_y,material)
fascia(0,.269,1.07,.088,-.963,-.943,SEAL)
fascia(0,.246,1.074,.060,-.968,-.960,ALLOY)
fascia(0,.237,1.074,.052,-.971,-.966,GLASS)
for j in range(6):
    xx=(j-2.5)*.038
    fascia(xx,.032,1.076,.039,-.973,-.970,ALLOY,.005)
    fascia(xx,.022,1.076,.027,-.975,-.973,LIGHT,.004)
# The service chin bridges the headlight and fork crown, with louvres and a
# tubular impact hoop bolted back to the fork ears.
yz_shell(A,[(-.94,.095,.956,1.011),(-.908,.143,.923,1.023),(-.810,.140,.905,1.037),(-.755,.088,.936,1.016)],GRAPH)
for j in range(4):
    fascia((j-1.5)*.044,.029,.983,.016,-.944,-.939,FRAME,.004)
tube(A,[(-.173,-.815,1.018),(-.174,-.906,1.004),(-.126,-.965,.983),(.126,-.965,.983),(.174,-.906,1.004),(.173,-.815,1.018)],.008,FRAME)
for s in [-1,1]: bolt(A,(s*.183,-.86,1.044),(s,0,0),.011)
for s in [-1,1]:
    tube(A,[(s*.144,-.745,1.02),(s*.175,-.79,1.036),(s*.17,-.856,1.051)],.019,GRAPH)
fork=A.finish()
wheel(wheels,"Wheel_FC",(0,-.95,.42),.108,fork)
wheel(wheels,"Wheel_RL",(-.8,.95,.42),.165)
wheel(wheels,"Wheel_RR",(.8,.95,.42),.165)

A=Assembly("Steering_Yoke",front,(0,-.67,1.22))
beam(A,(0,-.70,1.085),(0,-.67,1.213),.030,ALLOY,14)
bar=[(-.409,-.456,1.248),(-.256,-.526,1.261),(-.204,-.561,1.256),(-.14,-.643,1.215),(-.09,-.67,1.211),(.09,-.67,1.211),(.14,-.643,1.215),(.204,-.561,1.256),(.256,-.526,1.261),(.409,-.456,1.248)]
tube(A,bar,.018,FRAME,12)
for s in [-1,1]:
    a=(s*.265,-.523,1.263);b=(s*.418,-.454,1.247)
    beam(A,a,b,.025,SEAL,16)
    for j in range(10):beam(A,lerp(a,b,j/10),lerp(a,b,j/10+.038),.028,TYRE,12)
    deck(A,s*.245,-.54,1.254,.076,.071,.056,GRAPH,.016)
    deck(A,s*.244,-.545,1.292,.023,.033,.016,ACCENT,.006)
    tube(A,[(s*.246,-.569,1.25),(s*.272,-.601,1.236),(s*.358,-.562,1.229),(s*.399,-.531,1.231)],.008,ALLOY)
    tube(A,[(s*.24,-.564,1.244),(s*.224,-.660,1.204),(s*.13,-.731,1.155),(s*.09,-.75,1.08)],.006,SEAL)
    bolt(A,(s*.062,-.671,1.232),(0,0,1),.010)
# Glove-readable instrument with a recessed lens and unlettered bar graph.
deck(A,0,-.656,1.239,.184,.127,.051,GRAPH,.024)
deck(A,0,-.653,1.269,.151,.095,.010,GLASS,.013)
for j in range(6):
    deck(A,-.054+j*.016,-.636,1.275,.011,.011+j*.003,.002,DISPLAY,.002,.0005)
A.finish()
from carrier import carrier
from studio import setup
carrier(cargo)
# Keep the complete fabrication geometry editable. Tune the evaluated game
# mesh per assembly, reserving silhouettes on sheetwork and rider surfaces.
for ob in list(bpy.context.scene.objects):
    ob.data.calc_loop_triangles()
    source_tris=len(ob.data.loop_triangles)
    ratio=(.54 if ob.name.startswith("Wheel_") else .59)
    if source_tris<1500: ratio=.71
    if ob.name.startswith(("Headstock","Saddle","Outboard_PV")): ratio=.96
    modifier=ob.modifiers.new("Game mesh | silhouette reduction","DECIMATE")
    modifier.ratio=ratio
    if ob.name in ("Wheel_FC","Wheel_RL","Wheel_RR"):
        # Finish the manufactured contact surface after reduction. The wheel
        # reference axes and the nominal rolling radius are gameplay inputs.
        evaluated=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        me=bpy.data.meshes.new_from_object(evaluated,preserve_all_data_layers=True,depsgraph=bpy.context.evaluated_depsgraph_get())
        original=ob.data
        ob.modifiers.clear();ob.data=me;bpy.data.meshes.remove(original);me.name=ob.name
        for vertex in me.vertices:
            p=vertex.co
            if ob.name!="Wheel_FC" and p.x*ob.location.x>0:
                p.x=max(-.165,min(.165,p.x))
            radius=math.hypot(p.y,p.z)
            if radius>.415:
                angle=math.atan2(p.y,p.z)
                cardinal=round(angle/(pi/2))*pi/2
                if abs(angle-cardinal)<.035: angle=cardinal
                p.y=.42*sin(angle);p.z=.42*cos(angle)
        me.update()
stage=HERE/"candidate"
stage.mkdir(exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(stage/"cargo_trike.glb"),export_format="GLB",use_selection=True,export_apply=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials="EXPORT",export_cameras=False,export_lights=False)
bpy.ops.object.select_all(action="DESELECT")
setup()
bpy.context.scene.unit_settings.system="METRIC"
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"Cargo_Trike_Final.blend"),compress=True)
