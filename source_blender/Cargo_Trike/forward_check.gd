extends SceneTree

# Run in the isolated Forward+ test project after importing the staged GLB.
func _initialize() -> void:
    verify.call_deferred()

func verify() -> void:
    var scene := load("res://assets/models/field/cargo_trike.glb") as PackedScene
    if scene == null:
        quit(1)
        return
    var vehicle := scene.instantiate() as Node3D
    root.add_child(vehicle)
    var mesh_count := vehicle.find_children("*","MeshInstance3D",true,false).size()
    var expected := {"Wheel_FC":Vector3(0,.42,.95),"Wheel_RL":Vector3(-.80,.42,-.95),"Wheel_RR":Vector3(.80,.42,-.95),"Steer_FC":Vector3(0,1.02,.73),"Steering_Yoke":Vector3(0,1.22,.67),"Board_Left":Vector3(-.2,.275,.3),"Board_Right":Vector3(.2,.275,.3),"Cargo_Rack":Vector3.ZERO}
    for id in expected:
        var part := vehicle.find_child(id,true,false) as MeshInstance3D
        if part == null or part.global_position.distance_to(expected[id]) > .00001:
            push_error("Incorrect imported pivot: "+str(id)); quit(1); return
    var fc := vehicle.find_child("Wheel_FC",true,false)
    if str(fc.get_parent().name)!="Steer_FC":
        quit(1); return
    print("Imported %d meshes. All eight pivots and the front wheel parent passed." % mesh_count)
    if DisplayServer.get_name()=="headless":
        quit(0); return
    var method := RenderingServer.get_current_rendering_method()
    if method!="forward_plus":
        push_error("Renderer mismatch: "+method); quit(1); return
    var env := Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("#4d555a")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("#dadbd8"); env.ambient_light_energy=.68
    var world_env := WorldEnvironment.new();world_env.environment=env;root.add_child(world_env)
    var lamp := DirectionalLight3D.new();lamp.rotation_degrees=Vector3(-52,-37,0);lamp.light_energy=1.8;lamp.shadow_enabled=true;root.add_child(lamp)
    var floor_mesh:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(200,200);floor_mesh.mesh=plane
    var floor_mat:=StandardMaterial3D.new();floor_mat.albedo_color=Color("#555c61");floor_mesh.material_override=floor_mat;root.add_child(floor_mesh)
    var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.25;root.add_child(cam)
    cam.position=Vector3(-3.2,2.35,4.2);cam.look_at(Vector3(0,.62,0),Vector3.UP);cam.current=true
    for i in 14: await process_frame
    await RenderingServer.frame_post_draw
    var err := root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
    print("Viewport: ",method," / ",RenderingServer.get_video_adapter_name()," / screenshot ",error_string(err))
    quit(0 if err==OK else 1)
