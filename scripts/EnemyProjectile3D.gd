extends Node3D
class_name EnemyProjectile3D

var player: Player3D
var state: GameStateData
var vel: Vector3
var damage: int = 5
var life: float = 2.4
var hit_radius: float = 0.55

func setup(kind: String, dir: Vector3, p_damage: int, p_player: Player3D, p_state: GameStateData) -> void:
	var def: Dictionary = EnemyDb.PROJECTILES[kind]
	player = p_player
	state = p_state
	damage = p_damage
	vel = dir.normalized() * float(def["speed"])
	var col: Color = def["color"]
	var size: float = def["size"]
	hit_radius = 0.42 + size * 0.5

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.5 if def.has("bolt") else 2.4
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, 0.75) if def.has("bolt") else Vector3.ONE * size
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.y = atan2(vel.x, vel.z)
	if not def.has("bolt"):
		mi.rotation.x = 0.7
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = 1.6
		light.omni_range = 3.2
		add_child(light)
	add_child(mi)

func _physics_process(delta: float) -> void:
	if state.ui_open:
		return
	life -= delta
	position += vel * delta
	var to := player.global_position - global_position
	if Vector2(to.x, to.z).length() < hit_radius and player.receive_hit(damage, global_position - vel):
		queue_free()
	elif life <= 0.0:
		queue_free()
