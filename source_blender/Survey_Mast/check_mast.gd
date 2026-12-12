extends SceneTree
const BUILDER=preload('res://scripts/build_controller.gd')
const SURVEY=preload('res://scripts/survey_console.gd')
var failures:=0
class World extends Node:
    var builder:Node
func check(ok:bool,label_text:String):
    print(('PASS ' if ok else 'FAIL ')+label_text)
    if not ok:failures+=1
func _initialize():run.call_deferred()
func run():
    MHChapterOne.older_rules=false;MHGame.showcase=false
    MHGame.rules['cargo']='crates';MHGame.rules['plans']='found'
    MHChapterOne.known={};MHChapterOne.made={};MHChapterOne.stock={};MHChapterOne.paid={}
    MHMaterials.metal_kg=100;MHMaterials.salvage_kg=100
    var builder=BUILDER.new()
    builder.surface_furnishing=Node3D.new();root.add_child(builder.surface_furnishing)
    var at=Vector3(30,0,30);at.y=builder._terrain_height(at)
    check(EquipmentCatalog.get_entry('survey_mast').asset_scene=='res://assets/models/loop/survey_mast.glb','catalogue selects delivered GLB')
    check(not builder.surface_invalid_reason('survey_mast',at).is_empty(),'unknown plan blocks placement')
    MHChapterOne.known['survey_mast']='scanned'
    check(builder.surface_invalid_reason('survey_mast',at).contains('Print'),'known plan requires first printed copy')
    MHChapterOne.stock['survey_mast']=1;MHChapterOne.made['survey_mast']=true
    check(builder.surface_invalid_reason('survey_mast',at).is_empty(),'printed mast can be placed outdoors')
    var holder=builder.surface_visual('survey_mast',at,0)
    check(holder.get_node_or_null('Model/Tripod_frame_metal')!=null,'placement loads detailed mast geometry')
    check(builder.place_surface_equipment('survey_mast',at,0,holder),'normal placement succeeds')
    check(MHChapterOne.available('survey_mast',builder)==0 and MHMaterials.metal_kg==100,'printed copy counted without double charge')
    var world=World.new();world.builder=builder;root.add_child(world)
    var survey=SURVEY.new().setup(world);world.add_child(survey);survey.set_process(false)
    check(survey.reach(at)==1500.0,'placed mast enables 1500 m survey range')
    check(survey.reach(at+Vector3(61,0,0))==500.0,'distant console retains 500 m range')
    await physics_frame;await physics_frame
    var ray=PhysicsRayQueryParameters3D.create(at+Vector3(0,1,-3),at+Vector3(0,1,3))
    check(not holder.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),'mast collision responds to ray')
    var second=at+Vector3(4,0,0);second.y=builder._terrain_height(second)
    var copy=builder.surface_visual('survey_mast',second,0)
    check(builder.place_surface_equipment('survey_mast',second,0,copy),'additional copy uses existing material rules')
    check(MHMaterials.metal_kg==88 and MHMaterials.salvage_kg==92,'additional copy costs 12 iron and 8 salvage')
    var saved=builder.export_habitat_state()
    check(saved.placed_surface.size()==2 and saved.placed_surface[0].id=='survey_mast','save includes mast identity and placement')
    check(builder.remove_surface_equipment(str(builder.placed_surface[1].placement_id)),'additional mast removes normally')
    check(MHMaterials.metal_kg==100 and MHMaterials.salvage_kg==100,'removal refunds only additional copy cost')
    if DisplayServer.get_name()!='headless':
        var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color('#343e46')
        env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color('#dce5ed');env.ambient_light_energy=.65
        var we=WorldEnvironment.new();we.environment=env;root.add_child(we)
        var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-40,-30,0);light.light_energy=1.6;root.add_child(light)
        var cam=Camera3D.new();root.add_child(cam);cam.position=at+Vector3(6,5,-9);cam.look_at(at+Vector3(0,3,0));cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=7;cam.current=true
        for i in 20:await process_frame
        await RenderingServer.frame_post_draw
        check(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])==OK,'Forward+ screenshot saved')
    check(builder.remove_surface_equipment(str(builder.placed_surface[0].placement_id)),'printed mast removes normally')
    check(MHChapterOne.available('survey_mast',builder)==1 and survey.reach(at)==500.0,'removal restores stock and standard range')
    check(builder.surface_entry('camera_mast').asset.ends_with('camera_mast.tscn'),'existing camera mast remains available')
    print('Survey mast integration failures ',failures)
    world.queue_free();builder.surface_furnishing.queue_free();builder.free();await process_frame
    quit(failures)
