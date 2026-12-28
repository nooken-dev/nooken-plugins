extends Node3D
## Deterministic ballistic dust and incandescent sparks. A single instanced
## draw per material, with no particle simulation left behind on landing.
const Models := preload("res://plugins/external/moon/models.gd")
var _dust: MultiMesh
var _sparks: MultiMesh
var _exhaust: MeshInstance3D
var _glow: OmniLight3D


func _ready() -> void:
    _dust = _cloud(48,Color("ddd8df"),0.)
    _sparks = _cloud(56,Color("ffb32e"),4.)
    _exhaust = MeshInstance3D.new()
    _exhaust.mesh = Models.mesh(&"exhaust")
    _exhaust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var paint := ShaderMaterial.new()
    paint.shader=preload("res://plugins/external/moon/plume.gdshader")
    _exhaust.material_override=paint
    add_child(_exhaust)
    _glow=OmniLight3D.new()
    _glow.light_color=Color("ff9a41")
    _glow.omni_range=5.
    add_child(_glow)


func _cloud(count: int, color: Color, energy: float) -> MultiMesh:
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    instances.instance_count = count
    instances.mesh = Models.mesh(&"ember" if energy > 0. else &"dust_clump")
    var mat := StandardMaterial3D.new()
    mat.albedo_color=color
    if energy>0.:
        mat.emission_enabled=true
        mat.emission=color
        mat.emission_energy_multiplier=energy
    var cloud := MultiMeshInstance3D.new()
    cloud.multimesh=instances
    cloud.material_override = mat
    cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(cloud)
    return instances


func fire(t: float, lift: float, throttle: float, clock: float) -> void:
    var length := throttle * (2.85+.32*sin(126.*clock))
    _exhaust.visible = length>.01
    _exhaust.scale = Vector3(1.,maxf(.01,length),1.)
    _exhaust.position.y = .36+lift-.5*length
    _glow.position.y = .28+lift
    _glow.light_energy = 3.6 * throttle
    for batch: MultiMesh in [_dust,_sparks]:
        var hot := batch == _sparks
        var count := 0
        for i in batch.instance_count:
            var age := t-fmod(i*.0731,.145)
            var life := (.34 if hot else .46) + fmod(i*.079,.24)
            if age<=0. or age>=life: continue
            var radial := Vector3(cos(i*2.4),0.,sin(i*2.4))
            var distance := (.92 if hot else .34) + (1.-exp(-age*4.))*(1.34+fmod(i*1.79,2.21))
            var p := radial*distance
            p.y = .18+age*(1.+fmod(i*.29,1.65))
            if hot: p.y = maxf(.01,.3+age*(1.9+fmod(i*.7,6.)-13.*age))
            var size := sin(PI*pow(age/life,.68))
            var basis := Basis(Vector3.UP,i*2.4)
            if hot: basis = basis.scaled_local(Vector3(.065,.18,.054)*size)
            else: basis = basis.scaled_local(Vector3(1.,.83,1.)*size*(.75+fmod(i*.753,.69)))
            batch.set_instance_transform(count,Transform3D(basis,p))
            count += 1
        batch.visible_instance_count=count
