extends SceneTree
const BUILDER=preload('res://scripts/build_controller.gd')
const SURVEY=preload('res://scripts/survey_console.gd')
var failures:=0
class World extends Node:
    var opened:=0
    var builder:Node
    var known:Node
    func open_survey():opened+=1
class MastList extends Node:
    var placed_surface:Array=[]
class Known extends Node:
    var things:Dictionary={'manual:beacon':{}}
    var origin:=Vector2.ZERO
    func learn(id,kind,at,label_text,who,source):things[id]={'kind':kind,'at':at,'label':label_text,'who':who,'source':source}
class Outcrops extends Node:
    var spots:Array=[{'id':'near','kind':'basalt','at':Vector3(400,0,0)},{'id':'far','kind':'basalt','at':Vector3(1000,0,0)},{'id':'outside','kind':'basalt','at':Vector3(1600,0,0)},{'id':'spent','kind':'basalt','at':Vector3(200,0,0)},{'id':'salt','kind':'salt','at':Vector3(300,0,0)}]
    func _ready():add_to_group('outcrops')
    func spent(id):return id=='spent'
    func label(kind):return kind.capitalize()
func check(ok:bool,label_text:String):
    print(('PASS ' if ok else 'FAIL ')+label_text)
    if not ok:failures+=1
func _initialize():run.call_deferred()
func run():
    var entry=EquipmentCatalog.get_entry('survey_console')
    check(entry.asset_scene=='res://assets/models/loop/survey_console.glb','catalogue selects delivered survey GLB')
    var builder=BUILDER.new()
    var holder=builder.free_interior_visual('survey_console',Vector3.ZERO,0.0)
    holder.set_meta('interior_placement_id','survey_asset_validation');holder.set_meta('equipment_id','survey_console');root.add_child(holder)
    var model=holder.find_child('Model',true,false)
    check(model!=null and model.find_child('Main_display_shell',true,false)!=null,'production placement loads survey model')
    check(model.find_children('screen*','MeshInstance3D',true,false).size()==3,'three independent screen meshes')
    check(holder.find_children('*','CollisionShape3D',true,false).size()==1,'existing placement collision retained')
    var world=World.new();world.builder=MastList.new();world.known=Known.new()
    world.add_child(world.builder);world.add_child(world.known);world.add_child(Outcrops.new());root.add_child(world)
    var survey=SURVEY.new().setup(world);world.add_child(survey);survey.set_process(false)
    await physics_frame
    await physics_frame
    var ray=PhysicsRayQueryParameters3D.create(Vector3(0,1.1,-2),Vector3(0,1.1,1))
    var hit=holder.get_world_3d().direct_space_state.intersect_ray(ray)
    check(not hit.is_empty(),'front reticle ray reaches the console')
    if not hit.is_empty():
        check(survey.claim(hit.collider,'interact'),'existing survey interaction claims the console')
        check(world.opened==1,'interaction dispatches survey UI')
    check(survey.reach(Vector3.ZERO)==500.0,'standard survey range retained')
    check(survey.sweep('basalt',Vector3.ZERO).size()==1,'standard scan excludes distant and spent outcrops')
    world.builder.placed_surface=[{'id':'survey_mast','position':Vector3(30,0,0)}]
    check(survey.reach(Vector3.ZERO)==1500.0,'nearby mast increases range')
    check(survey.sweep('basalt',Vector3.ZERO).size()==2,'extended scan finds the second outcrop')
    survey.sweep('salt',Vector3.ZERO)
    check(world.known.things.has('survey:salt') and not world.known.things.has('survey:near') and world.known.things.has('manual:beacon'),'new sweep replaces survey marks and preserves manual marks')
    world.builder.placed_surface=[]
    check(survey.start('basalt'),'survey job starts')
    survey._process(survey.SWEEP_SECONDS)
    check(survey.last.get('found')==1 and survey.sweeping=='','survey job completes with the expected result')
    var restored=SURVEY.new();restored.load_state(survey.export_state())
    check(restored.last==survey.last,'survey result survives save-state round trip');restored.free()
    if DisplayServer.get_name()!='headless':
        var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color('#343e46')
        env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color('#dce5ed');env.ambient_light_energy=.65
        var we=WorldEnvironment.new();we.environment=env;root.add_child(we)
        var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-40,-30,0);light.light_energy=1.6;light.shadow_enabled=true;root.add_child(light)
        var ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(20,20);ground.mesh=plane
        var mat=StandardMaterial3D.new();mat.albedo_color=Color('#606d75');mat.roughness=.85;ground.material_override=mat;root.add_child(ground)
        var cam=Camera3D.new();root.add_child(cam);cam.position=Vector3(2.7,2.4,-4);cam.look_at(Vector3(0,.95,0));cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.5;cam.current=true
        for i in 20:await process_frame
        await RenderingServer.frame_post_draw
        var err=root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
        check(err==OK and RenderingServer.get_current_rendering_method()=='forward_plus','Forward+ production placement screenshot')
    print('Survey console integration failures ',failures)
    holder.queue_free();world.queue_free();builder.free();await process_frame
    quit(failures)
