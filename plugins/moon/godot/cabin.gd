extends RefCounted
const Models := preload("res://plugins/external/moon/models.gd")
const Kit := preload("res://plugins/external/moon/kit.gd")
const Heavens := preload("res://plugins/external/moon/heavens.gd")


class Porthole extends MeshInstance3D:
    func refresh_sky(weather) -> void:
        Heavens.set_weather(material_override,weather)


static func furnish(db, room: String) -> Array:
    var plan := preload("res://runtime/seed.gd").new()
    plan.db = db
    plan.where = room
    plan.add("","bed",4.,-2.4,0.,4)
    plan.add("","sofa",-3.7,-2.18,.22,1)
    plan.add("","rug",-3.,-.32,.22,4)
    plan.add("","plant",-5.,-4.,0.,2)
    plan.station(room+"_control",.1,-3.76,0.,4,db.active)
    plan.add("","shelf",5.28,2.6,-PI*.5,4)
    return plan.items


# Pressure hull sections use the host's normal wall cutaway and floor brush.
static func build(stage, app) -> void:
    var size: Vector2 = stage.db.dimensions(stage.db.area)
    var style: int = stage.db.objects[stage.db.area].style
    # The camera can see over the cutaway hull. Use the same star field
    # as the portholes, owned by the room so it leaves with the walls.
    var backdrop := Heavens.firmament()
    backdrop.material_override.set_shader_parameter("above_hull",true)
    stage.room_shell.add_child(backdrop)
    var deck := _part(stage, &"cabin_base", style)
    # The authored plinth fits the 12 by 10 m room with a 16 cm lip on each edge.
    deck.scale = Vector3((size.x*2. + .32) / 12.32, 1., (size.y*2. + .32) / 10.32)
    for i in 4:
        var rot := Basis(Vector3.UP,i*PI*.5)
        var span := int(size.x if i%2==0 else size.y)
        var depth := size.y if i%2==0 else size.x
        for j in range(-span+1,span,2):
            var at := rot*Vector3(j,0.,-depth-.1)
            if i==2 and abs(j)==1:
                if j<0: stage._panel("arch",style,Vector2(0.,depth+.08),PI)
                stage._panel("wall",style,Vector2(j*1.5,depth+.08),PI,.5)
                continue
            var window := absi(j) == 3
            var panel := _part(stage, &"cabin_window" if window else &"cabin_locker", style)
            panel.transform = Transform3D(rot, at)
            panel.set_meta("normal", Vector2(rot.z.x, rot.z.z))
            if not window: continue
            var port := Porthole.new()
            port.name = "Porthole"
            port.mesh = Models.mesh(&"cabin_lens")
            port.transform = Transform3D(Basis(Vector3.RIGHT, PI*.5), Vector3(0.,1.64,.181))
            port.material_override = Heavens.material()
            port.material_override.set_shader_parameter("porthole",true)
            port.material_override.set_shader_parameter("port_yaw",float(i)*PI*.5+(.93 if j>0 else 0.))
            port.refresh_sky(stage.weather)
            app.applied_settings.connect(port.refresh_sky.bind(stage.weather))
            panel.add_child(port)


static func _part(stage, part: StringName, style: int) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = Models.mesh(part)
    node.material_override = Kit._paint(style)
    stage.room_shell.add_child(node)
    return node
