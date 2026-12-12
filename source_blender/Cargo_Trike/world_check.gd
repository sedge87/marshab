extends SceneTree
# In-game test. Selects a throwaway save location and uses the normal world
# factory, locker keeper, driver boarding tween and wheel controller.
const PAGE = preload("res://scripts/pack_page.gd")
var failures := 0
func check(ok:bool, label:String) -> void:
    print(("PASS " if ok else "FAIL ")+label)
    if not ok: failures+=1
func _initialize() -> void:
    run.call_deferred()
func run() -> void:
    MHGame.site_id="plains"; MHGame.save_directory="user://trike_art_smoke_test"
    MHChapterOne.reset()
    MHGame.game_mode="freedom"; MHGame.pending_save_state={"site_id":"plains","builder":{},"chapter_one":MHChapterOne.export_state()}
    var world=load("res://scenes/mars_world.tscn").instantiate()
    root.add_child(world)
    for i in 12: await process_frame
    var spot:=Vector3(32,0,32)
    spot.y=world.builder._terrain_height(spot)
    var trike=world.build_vehicle("trike",spot,0)
    if trike==null:
        push_error("Garage spawn failed"); quit(1); return
    for i in 5: await physics_frame
    var visual=trike._model.get_child(0)
    check(visual.find_child("Controller_cradle_and_sump_frame",true,false)!=null,"production replacement loaded via Garage path")
    check(trike._field and trike._wheels.size()==3 and trike._boards.size()==2 and trike._yoke!=null,"all controller bindings present")
    check(is_equal_approx(absf(visual.rotation.y),PI),"field model receives its half turn")
    check(trike._hull.shape.size.is_equal_approx(Vector3(1.7,1,2.8)),"existing collision envelope")
    check(trike.open_rack() and world.pda.is_open and PAGE.at_locker=="trike_rack","rack opens real pack UI")
    world.pda.close()
    var player=world.player
    for side in [-1.0,1.0]:
        player.global_position=spot+Vector3(1.5*side,.15,0)
        for i in 4: await physics_frame
        check(signf(trike._nearest_board(player.global_position).x)==side,"nearest footboard %s" % side)
        check(trike.interact(player) and trike.driving,"board %s" % side)
        await create_timer(2.0).timeout
        check(not trike._boarding and bool(player.get_meta("driving",false)),"boarding completes")
        if side<0:
            var start_pos:Vector3=trike.global_position
            var start_yaw:float=trike.rotation.y
            Input.action_press("throttle");Input.action_press("move_left",.4)
            for frame in 42: await physics_frame
            Input.action_release("throttle");Input.action_release("move_left")
            var distance:=Vector2(start_pos.x,start_pos.z).distance_to(Vector2(trike.global_position.x,trike.global_position.z))
            check(distance>.1 and absf(trike.rotation.y-start_yaw)>.001,"drive and turn through input actions (%.2f m)" % distance)
            Input.action_press("handbrake")
            for frame in 45: await physics_frame
            Input.action_release("handbrake")
            check(absf(trike.speed)<.01,"handbrake stops trike")
        var fork=visual.find_child("Steer_FC",true,false)
        var wheel=visual.find_child("Wheel_FC",true,false)
        var rear=visual.find_child("Wheel_RL",true,false)
        var rest:Basis=fork.basis;var wr:Basis=wheel.basis;var rr:Basis=rear.basis;var bars:Basis=trike._yoke.basis
        trike.steer=.22;trike._spin_wheels(.016,.23)
        check(not fork.basis.is_equal_approx(rest) and not wheel.basis.is_equal_approx(wr) and not rear.basis.is_equal_approx(rr) and not trike._yoke.basis.is_equal_approx(bars),"fork, bars and front/rear axles animate")
        trike.steer=0;trike._spin_wheels(.016,0)
        trike._exit_pressed()
        await create_timer(1.8).timeout
        check(not trike.driving and player.visible,"dismount %s" % side)
    print("Trike world test: ",failures," failures")
    quit(failures)
