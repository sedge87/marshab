extends SceneTree
func _initialize():run.call_deferred()
func run():
    var kinds=['basalt','haematite','salt','silica','gypsum','clay','magnetite','rubble']
    var count:=0
    for i in kinds.size():
        var kind:String=kinds[i]
        for prefix in ['outcrop_','chunk_']:
            if kind=='rubble' and prefix=='chunk_':continue
            var path='res://assets/models/loop/'+prefix+kind+'.glb'
            var packed=load(path) as PackedScene
            if packed==null:push_error(path);quit(1);return
            var ob=packed.instantiate() as Node3D;root.add_child(ob)
            ob.position=Vector3((i%4)*4.2,0,(i/4)*4.0)
            if prefix=='chunk_':ob.position+=Vector3(1.3,.05,-1.1)
            count+=1
    print('Imported geological assets ',count)
    if count!=15:quit(1);return
    if DisplayServer.get_name()=='headless':quit(0);return
    var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color('#424b50')
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color('#e8d8c6');env.ambient_light_energy=.65
    var we=WorldEnvironment.new();we.environment=env;root.add_child(we)
    var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-51,-25,0);light.light_energy=1.25;light.shadow_enabled=true;root.add_child(light)
    var ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(200,200);ground.mesh=plane
    var mat=StandardMaterial3D.new();mat.albedo_color=Color('#8e5e43');mat.roughness=.96;ground.material_override=mat;root.add_child(ground)
    var cam=Camera3D.new();root.add_child(cam);cam.position=Vector3(7,14,-17);cam.look_at(Vector3(6.3,.3,1.5));cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=15.7;cam.current=true
    for i in 20:await process_frame
    await RenderingServer.frame_post_draw
    var method=RenderingServer.get_current_rendering_method()
    var err=root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
    print('Renderer ',method,' screenshot ',error_string(err))
    cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=60
    cam.position=Vector3(6.3,1.7,-100);cam.look_at(Vector3(6.3,.65,2))
    for i in 5:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].get_basename()+'_100m.png')
    quit(0 if method=='forward_plus' and err==OK else 1)
