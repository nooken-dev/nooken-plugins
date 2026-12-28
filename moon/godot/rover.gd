extends RefCounted
## The driven pose keeps a clear footprint and a place to step off.
## The saved rover stays available until its new parking spot is committed.
const Globe := preload("res://plugins/external/moon/globe.gd")
const Kit := preload("res://plugins/external/moon/kit.gd")
const Models := preload("res://plugins/external/moon/models.gd")
const Tracks := preload("res://plugins/external/moon/rover_tracks.gd")
var id: String
var at: Vector2
var _app
var _stage
var _model: Node3D
var _pose: Dictionary
var _half: Vector2
var _speed := 0.
var _travelled := 0.
var _turned := 0.
var _exit_side := Vector2.ZERO
var _next_tread := 0.
var _dust_wait := 0.


func _init(app, item_id: String) -> void:
    _app = app
    _stage = app.stage
    id = item_id
    _pose = app.db.objects[id].duplicate()
    _model = _stage.nodes[id]
    var size: Array = app.db.spec(id).size
    _half = Vector2(size[0],size[1])*.5
    at = Vector2(_pose.x,_pose.z)
    _stage.footpath.cancel()
    _stage.stand(true)
    _stage.velocity = Vector2.ZERO
    _stage.orbit = _pose.yaw + PI + .37
    _seat(0.)


func advance(delta: float, input: Vector2) -> void:
    if not _current():
        _stage.dismount()
        return
    var dt := minf(delta,.066)
    _dust_wait = maxf(0.,_dust_wait-dt)
    var rate := GameConfig.number("world.rover","speed",7.,3.,12.)
    var target := -input.y * rate * (.5 if input.y > 0. else 1.)
    _speed = move_toward(_speed,target,rate*3.*dt)
    var steering := GameConfig.number("world.rover","turn_rate",1.9,.5,4.)
    var turn := -input.x * steering * dt * (-1. if _speed < 0. else 1.)
    if _speed or turn:
        var yaw: float = _pose.yaw + turn
        var distance := _speed*dt
        var frame := Globe.step_frame(at,Vector2.DOWN.rotated(-yaw)*distance)
        var next := Globe.coordinates(frame.y) if distance else at
        if _try_pose(next,yaw,distance,turn,dt,Globe.transported_turn(frame,next)):
            _render()
        else:
            _speed = 0.
            if turn and distance and _try_pose(at,yaw,0.,turn,dt): _render()
    _seat(dt)


func _current() -> bool:
    return _app.db.area == _pose.area and is_instance_valid(_model) and _stage.nodes.get(id) == _model


func _try_pose(next: Vector2, yaw: float, distance: float, turn: float, dt: float, transport := 0.) -> bool:
    var db = _app.db
    var heading := yaw+transport
    var item := _pose.duplicate()
    item.merge({"x":next.x,"z":next.y,"y":0.,"yaw":wrapf(heading,-PI,PI)},true)
    # Keep a walkable step-off point with each accepted pose. Try the same
    # side first so the saved return position stays beside the driver.
    var sides := [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]
    if _exit_side:
        sides.erase(_exit_side)
        sides.push_front(_exit_side)
    var patch := {"put":[item],"drive_rover":id}
    for side: Vector2 in sides:
        var step: Vector2 = (side*(_half+Vector2.ONE*(_stage.RADIUS+.16))).rotated(-heading)
        var exit := Globe.coordinates(Globe.step_frame(next,step).y)
        if db.change(patch,false,true,false,{"player_position":exit}): continue
        db.player = exit
        _exit_side = side
        _leave_tracks(next,yaw,distance,turn,dt,transport)
        _stage.orbit += angle_difference(_pose.yaw,heading)
        _stage.yaw += transport
        if absf(next.x-at.x)>1. or absf(transport)>.1:
            var offset: Vector3 = _stage.look-Vector3(at.x,0.,at.y)
            _stage.look = Vector3(next.x,0.,next.y)+offset.rotated(Vector3.UP,transport)
        _pose = item
        _travelled += distance
        _turned += turn
        at = next
        return true
    return false


func _leave_tracks(next: Vector2, yaw: float, distance: float, turn: float, dt: float, transport: float) -> void:
    var sweep := absf(distance) + absf(turn)*Models.WHEEL_HALF_TRACK
    if is_zero_approx(sweep): return
    var axle_yaw := PI if distance < 0. else 0.
    var start := Globe.axes(at)
    var end := Globe.axes(next).y
    while _next_tread < sweep:
        var fraction := _next_tread/sweep
        var normal := start.y.slerp(end,fraction)
        var sample := Globe.coordinates(normal)
        var frame := Basis(Quaternion(start.y,normal))*start
        var heading := lerp_angle(_pose.yaw,yaw,fraction)+Globe.transported_turn(frame,sample)
        _stage.surface.rover_treads(sample,heading+axle_yaw)
        _next_tread += Tracks.SPACING
    _next_tread -= sweep
    var wheel_speed := sweep/dt
    if _dust_wait <= 0. and wheel_speed > .3:
        _stage.surface.rover_spray(next,yaw+transport+axle_yaw,wheel_speed)
        _dust_wait = .065


func _render() -> void:
    var pose: Transform3D = _app.db.world_transform(_pose)
    pose.origin.y += .011
    _stage.position_surface_prop(id,pose)
    Kit.roll_rover(_model,_travelled,_turned)


func _seat(dt: float) -> void:
    var rider = _stage.player
    var local := Globe.frame(Vector3(at.x,0.,at.y)).affine_inverse()
    rider.transform = local*_model.transform.translated_local(rider.seat_offset(Models.ROVER_SEAT))
    _app.db.heading = _pose.yaw
    if _stage.hands: _stage.hands.hide()
    rider.set_interest(Vector3.INF)
    rider.pose(0.,"sit",dt,true,1.)


func checkpoint() -> String:
    if not _current() or _pose == _app.db.objects[id]: return ""
    var problem: String = _app.db.change({"put":[_pose],"drive_rover":id})
    if problem.is_empty():
        _model = _stage.nodes[id]
        Kit.roll_rover(_model,_travelled,_turned)
    return problem


func park() -> void:
    _stage.footpath.cancel()
    var problem := checkpoint()
    if problem:
        _pose = _app.db.objects[id]
        _travelled = 0.
        _turned = 0.
        _render()
        _app.toast(L10n.text("Couldn’t park the rover.") + " " + problem,"location")
    var db = _app.db
    db.player = _stage.free_spot(db.area,db.player)
    _stage.player.position = Vector3(db.player.x,_stage.altitude(db.player),db.player.y)
    _stage.player.rotation = Vector3(0.,db.heading,0.)
    _stage.player.pose(0.,"",0.,false,0.)
    if absf(db.player.x-at.x)>4.: _stage.snap_view()
    _app.ui.shortcuts.rebuild()
