extends SceneTree
const BUILDER=preload('res://scripts/build_controller.gd')
const BENCH=preload('res://scripts/equipment_bench.gd')
var failures:=0
class World extends Node:
    var opened:=0
    func open_equipment_bench():opened+=1
func check(ok:bool,label:String):
    print(('PASS ' if ok else 'FAIL ')+label)
    if not ok:failures+=1
func _initialize():run.call_deferred()
func run():
    var entry=EquipmentCatalog.get_entry('equipment_bench')
    check(entry.asset_scene=='res://assets/models/loop/equipment_bench.glb','catalogue selects delivered GLB')
    var builder=BUILDER.new()
    var holder=builder.free_interior_visual('equipment_bench',Vector3.ZERO,0.0)
    holder.set_meta('interior_placement_id','asset_validation')
    holder.set_meta('equipment_id','equipment_bench')
    root.add_child(holder)
    var model=holder.find_child('Model',true,false)
    check(model!=null and model.find_child('Optics_test_fixture_metal',true,false)!=null,'production placement loads detailed model')
    check(holder.find_children('*','CollisionShape3D',true,false).size()==1,'existing box collision retained')
    check(model.find_child('screen',true,false)!=null and model.find_child('lamp',true,false)!=null,'screen and lamp meshes retained')
    var world=World.new();root.add_child(world)
    var bench=BENCH.new().setup(world);world.add_child(bench);bench.set_process(false)
    await physics_frame
    await physics_frame
    var query=PhysicsRayQueryParameters3D.create(Vector3(0,1.1,-2),Vector3(0,1.1,1))
    var hit=holder.get_world_3d().direct_space_state.intersect_ray(query)
    check(not hit.is_empty(),'front reticle ray hits placed bench')
    if not hit.is_empty():
        check(bench.claim(hit.collider,'interact'),'existing interaction claims bench')
        check(world.opened==1,'interaction opens equipment bench UI handler')
    if DisplayServer.get_name()!='headless':
        var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color('#343e46')
        env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color('#dce5ed');env.ambient_light_energy=.65
        var we=WorldEnvironment.new();we.environment=env;root.add_child(we)
        var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-40,-30,0);light.light_energy=1.6;light.shadow_enabled=true;root.add_child(light)
        var ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(20,20);ground.mesh=plane
        var mat=StandardMaterial3D.new();mat.albedo_color=Color('#606d75');mat.roughness=.85;ground.material_override=mat;root.add_child(ground)
        var cam=Camera3D.new();root.add_child(cam);cam.position=Vector3(2.7,2.4,-4);cam.look_at(Vector3(0,.90,0));cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.25;cam.current=true
        for i in 20:await process_frame
        await RenderingServer.frame_post_draw
        var err=root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
        check(err==OK and RenderingServer.get_current_rendering_method()=='forward_plus','Forward+ production placement screenshot')
    print('Equipment bench integration failures ',failures)
    holder.queue_free();world.queue_free();builder.free();await process_frame
    quit(failures)
