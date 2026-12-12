extends SceneTree
const OUTPOSTS=preload('res://scripts/outposts_opening.gd')
var failures:=0
class World extends Node3D:
    var region_map:Node=null
func check(ok:bool,label:String):
    print(('PASS ' if ok else 'FAIL ')+label)
    if not ok:failures+=1
func _initialize():run.call_deferred()
func run():
    var world=World.new();root.add_child(world)
    var manager=OUTPOSTS.new();manager.world=world
    var data=JSON.parse_string(FileAccess.get_file_as_string('res://data/outposts.json'))
    var entry=data.kit_finds.list.filter(func(k):return k.scan=='kit_science_workbench')
    check(entry.size()==1,'existing robot science workbench find is present')
    manager.data={'kit_finds':{'list':entry}}
    manager._build_kit_finds()
    var holder=world.get_node('KitFind_kit_science_workbench')
    check(holder.find_child('Fold_down_dust_cover_shell',true,false)!=null,'normal outpost loader selects outdoor GLB')
    check(holder.is_in_group('scannable') and holder.get_meta('scan_id')=='kit_science_workbench','scan group and plan identity retained')
    check(holder.find_children('*','CollisionShape3D',true,false).size()==1,'existing outpost box collision retained')
    check(holder.find_child('Robot_service_and_fiducial_shell',true,false)!=null and holder.find_child('Settled_dust_regolith',true,false)!=null,'robot service details present')
    holder.position=Vector3.ZERO;holder.rotation=Vector3.ZERO
    await physics_frame
    await physics_frame
    var ray=PhysicsRayQueryParameters3D.create(Vector3(0,1.0,-2),Vector3(0,1.0,1))
    var hit=holder.get_world_3d().direct_space_state.intersect_ray(ray)
    check(not hit.is_empty(),'scanner reticle ray reaches the machine')
    if DisplayServer.get_name()!='headless':
        var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color('#55515a')
        env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color('#dfc3ad');env.ambient_light_energy=.65
        var we=WorldEnvironment.new();we.environment=env;root.add_child(we)
        var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-40,-30,0);light.light_energy=1.5;light.shadow_enabled=true;root.add_child(light)
        var ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(20,20);ground.mesh=plane
        var mat=StandardMaterial3D.new();mat.albedo_color=Color('#8e5e43');mat.roughness=.96;ground.material_override=mat;root.add_child(ground)
        var cam=Camera3D.new();root.add_child(cam);cam.position=Vector3(2.7,2.2,-4);cam.look_at(Vector3(0,.82,0));cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.4;cam.current=true
        for i in 20:await process_frame
        await RenderingServer.frame_post_draw
        var err=root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
        check(err==OK and RenderingServer.get_current_rendering_method()=='forward_plus','Forward+ outdoor placement screenshot')
    print('Science workbench integration failures ',failures)
    world.queue_free();manager.free();await process_frame
    quit(failures)
