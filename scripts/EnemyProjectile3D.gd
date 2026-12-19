extends Node3D
class_name EnemyProjectile3D

## Bespoke HD-2D enemy spell & ranged projectiles — each caster mob has its own unique projectile mesh,
## flight physics (homing, parabolic acid lob + puddle, splitting parasitic bile, vertical dimensional wave,
## holy fire cross + flame pillar, bouncing magma boulder, accelerating eclipse claws) and impact VFX!

var player: Player3D
var state: GameStateData
var vfx: VfxManager3D
var kind: String = "wisp_bruxa"
var vel: Vector3
var damage: int = 5
var life: float = 2.4
var hit_radius: float = 0.55

var _def: Dictionary = {}
var _col: Color = Color.WHITE
var _edge: Color = Color.RED
var _visual: Node3D
var _outer: Node3D
var _age: float = 0.0
var _trail_acc: float = 0.0
var _bounces_left: int = 0
var _split_done: bool = false

func setup(p_kind: String, dir: Vector3, p_damage: int, p_player: Player3D, p_state: GameStateData, p_vfx: VfxManager3D = null) -> void:
	kind = p_kind
	_def = EnemyDb.PROJECTILES.get(kind, EnemyDb.PROJECTILES["wisp_bruxa"])
	player = p_player
	state = p_state
	vfx = p_vfx
	damage = p_damage
	_col = _def["color"]
	_edge = _def.get("edge", _col.darkened(0.45))
	life = float(_def.get("life", 2.2))
	var size: float = float(_def.get("size", 0.32))
	hit_radius = 0.44 + size * 0.45
	_bounces_left = int(_def.get("bounces", 0))

	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		flat = Vector3.RIGHT
	flat = flat.normalized()
	vel = flat * float(_def["speed"])
	if _def.has("lob_y"):
		vel.y = float(_def["lob_y"])

	_visual = Node3D.new()
	_visual.rotation.y = atan2(flat.x, flat.z)
	add_child(_visual)

	_build_visual(size)

func _build_visual(size: float) -> void:
	match kind:
		"virote":
			# Sleek mercenary crossbow bolt + spinning white wind-collar spiral
			_add_box(_visual, Vector3(0, 0, 0.0), Vector3(0.055, 0.055, 0.72), Color(0.46, 0.34, 0.22), 0.1)
			_add_box(_visual, Vector3(0, 0, 0.40), Vector3(0.11, 0.08, 0.20), Color(0.98, 0.94, 0.80), 1.0)
			_add_box(_visual, Vector3(0, 0.04, -0.34), Vector3(0.02, 0.15, 0.20), Color(0.88, 0.80, 0.64), 0.25)
			_outer = Node3D.new()
			_visual.add_child(_outer)
			var ring := _add_torus(_outer, Vector3(0, 0, -0.10), 0.14, 0.19, Color(0.96, 0.96, 1.0, 0.65), 0.8, true)
			ring.rotation.x = PI * 0.5
		"wisp_bruxa":
			# Witch's Homing Lantern Spirit-Flame: bright lavender heart, magenta flame tail & orbiting rune ring
			_add_sphere(_visual, Vector3.ZERO, size * 0.44, Color(1.0, 0.94, 1.0), 2.1)
			_add_box(_visual, Vector3(0, 0, -size * 0.85), Vector3(size * 0.44, size * 0.44, size * 1.15), _edge, 1.4, true)
			_outer = Node3D.new()
			_visual.add_child(_outer)
			var halo := _add_torus(_outer, Vector3.ZERO, size * 0.56, size * 0.74, _col, 1.6, true)
			halo.rotation.x = 0.65
			var halo2 := _add_torus(_outer, Vector3.ZERO, size * 0.48, size * 0.62, Color(0.95, 0.22, 0.48), 1.4, true)
			halo2.rotation = Vector3(-0.6, 0.8, 0.4)
			_add_glow(_col, 2.0, 4.0)
		"peconha_serpente":
			# Serpent's Parabolic Venom Spit: elongated glistening emerald acid globule with trailing droplets
			var glob := _add_sphere(_visual, Vector3.ZERO, size * 0.58, _col, 1.3)
			glob.scale = Vector3(0.88, 0.88, 1.42)
			_outer = Node3D.new()
			_visual.add_child(_outer)
			for off: Vector3 in [Vector3(0.14, 0.12, -0.22), Vector3(-0.14, -0.08, -0.28), Vector3(0.02, 0.14, -0.40)]:
				_add_sphere(_outer, off, size * 0.22, _edge.lerp(_col, 0.5), 1.0)
			_add_glow(_col, 1.7, 3.6)
		"bile_conde":
			# Count's Splitting Parasitic Bile Sac: grotesque sickly olive-acid sac with dark crimson organic veins!
			_add_sphere(_visual, Vector3.ZERO, size * 0.58, Color(0.44, 0.68, 0.12), 0.42)
			_outer = Node3D.new()
			_visual.add_child(_outer)
			for ang: float in [0.0, 1.05, 2.1]:
				var vein := _add_torus(_outer, Vector3.ZERO, size * 0.52, size * 0.62, Color(0.42, 0.06, 0.10), 0.25, false)
				vein.rotation = Vector3(ang, ang * 0.8, ang * 0.5)
			for bump: Vector3 in [Vector3(0.20, 0.14, 0.08), Vector3(-0.18, -0.10, 0.14), Vector3(0.06, -0.18, -0.16)]:
				_add_sphere(_outer, bump, size * 0.22, Color(0.62, 0.84, 0.18), 0.55)
			_add_glow(Color(0.58, 0.84, 0.16), 1.4, 3.4)
		"bile_gota":
			_add_sphere(_visual, Vector3.ZERO, size * 0.56, _col, 1.2)
			_add_glow(_col, 1.0, 2.2)
		"onda_cranio":
			# Skull Knight's Tall Vertical Beherit Dimensional Sword Wave (1.85m slicing crescent!)
			var qm := QuadMesh.new()
			qm.size = Vector2(1.45, 2.15)
			var mi := MeshInstance3D.new()
			mi.mesh = qm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if vfx != null and vfx._slash_shader != null:
				var sm := ShaderMaterial.new()
				sm.shader = vfx._slash_shader
				sm.render_priority = 4
				sm.set_shader_parameter("core_color", _col)
				sm.set_shader_parameter("edge_color", _edge)
				sm.set_shader_parameter("progress", 0.18)
				sm.set_shader_parameter("flip_dir", 1.0)
				mi.material_override = sm
			else:
				mi.material_override = _make_mat(_col, 1.8, true)
			# Align vertical crescent edge facing forward along local +Z (quad's +X -> local +Z!)
			mi.rotation.y = -PI * 0.5
			_visual.add_child(mi)
			# Crisp inner bright energy spine
			_add_box(_visual, Vector3(0.0, 0.0, 0.18), Vector3(0.09, 1.55, 0.24), Color(1.0, 0.96, 1.0, 0.85), 2.0, true)
			_add_glow(_edge.lerp(_col, 0.4), 2.6, 5.2)
		"chama_inquisidor":
			# Grand Inquisitor's Spinning Razor-Crisp Holy Fire Cross!
			_outer = Node3D.new()
			_visual.add_child(_outer)
			_add_box(_outer, Vector3.ZERO, Vector3(size * 0.22, size * 1.65, size * 0.22), Color(1.0, 0.84, 0.34), 1.15)
			_add_box(_outer, Vector3(0.0, size * 0.26, 0.0), Vector3(size * 1.20, size * 0.22, size * 0.22), Color(1.0, 0.84, 0.34), 1.15)
			_add_box(_outer, Vector3.ZERO, Vector3(size * 0.40, size * 1.82, size * 0.40), Color(0.92, 0.22, 0.06), 0.95, true)
			_add_box(_outer, Vector3(0.0, size * 0.26, 0.0), Vector3(size * 1.36, size * 0.40, size * 0.40), Color(0.92, 0.22, 0.06), 0.95, true)
			_add_glow(Color(1.0, 0.56, 0.16), 2.0, 4.4)
		"magma_tita":
			# Titan's Heavy Bouncing Volcanic Magma Boulder (dark jagged basalt crust + glowing molten veins!)
			_outer = Node3D.new()
			_visual.add_child(_outer)
			var core := _add_sphere(_outer, Vector3.ZERO, size * 0.56, _col, 1.9)
			core.scale = Vector3(1.0, 0.92, 1.08)
			for rot: Vector3 in [Vector3(0.4, 0.8, 0.2), Vector3(-0.6, 0.3, 0.9), Vector3(0.9, -0.5, 0.4)]:
				var rock := _add_box(_outer, Vector3.ZERO, Vector3(size * 0.86, size * 0.72, size * 0.82), _edge, 0.15)
				rock.rotation = rot
			_add_glow(_col, 2.4, 4.8)
		"abismo_noite":
			# Apostle of the Night's Accelerating Obsidian & Blood-Crimson 3-Claw Eclipse Wave!
			_add_sphere(_visual, Vector3.ZERO, size * 0.42, Color(0.03, 0.005, 0.02), 0.0)
			var corona := _add_torus(_visual, Vector3.ZERO, size * 0.44, size * 0.58, Color(0.90, 0.08, 0.16), 1.15, false)
			corona.rotation.x = 0.45
			# Razor-sharp obsidian-crimson crescent slash wave + 3 tapered fang claws!
			if vfx != null and vfx._slash_shader != null:
				var qm := QuadMesh.new()
				qm.size = Vector2(1.4, 1.3)
				var qmi := MeshInstance3D.new()
				qmi.mesh = qm
				qmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var sm := ShaderMaterial.new()
				sm.shader = vfx._slash_shader
				sm.render_priority = 4
				sm.set_shader_parameter("core_color", Color(0.95, 0.14, 0.22, 1.0))
				sm.set_shader_parameter("edge_color", Color(0.08, 0.01, 0.05, 0.95))
				sm.set_shader_parameter("progress", 0.22)
				sm.set_shader_parameter("flip_dir", 1.0)
				qmi.material_override = sm
				qmi.rotation = Vector3(PI * 0.5, -PI * 0.5, 0.0)
				_visual.add_child(qmi)
			_outer = Node3D.new()
			_visual.add_child(_outer)
			for side_x: float in [-0.30, 0.0, 0.30]:
				var cmi := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.01
				cm.bottom_radius = 0.085
				cm.height = size * 1.45
				cm.radial_segments = 5
				cmi.mesh = cm
				cmi.material_override = _make_mat(Color(0.12, 0.01, 0.05) if side_x != 0.0 else Color(0.88, 0.08, 0.16), 0.35 if side_x != 0.0 else 1.05)
				cmi.position = Vector3(side_x, 0.0, size * 0.45)
				cmi.rotation = Vector3(PI * 0.5, -side_x * 0.55, 0.0)
				cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_outer.add_child(cmi)
			_add_glow(Color(0.95, 0.10, 0.18), 2.1, 4.8)
		_:
			_add_box(_visual, Vector3.ZERO, Vector3.ONE * size, _col, 1.6)
			_add_glow(_col, 1.5, 3.2)

func _make_mat(col: Color, emit_energy: float, translucent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.58 if translucent else col.a)
	if translucent or col.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = Color(col.r, col.g, col.b)
		m.emission_energy_multiplier = emit_energy
	return m

func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, emit_energy: float, translucent: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = _make_mat(col, emit_energy, translucent)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, pos: Vector3, r: float, col: Color, emit_energy: float, translucent: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = _make_mat(col, emit_energy, translucent)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_torus(parent: Node3D, pos: Vector3, r_in: float, r_out: float, col: Color, emit_energy: float, translucent: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = 10
	tm.ring_segments = 6
	mi.mesh = tm
	mi.material_override = _make_mat(col, emit_energy, translucent)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_glow(col: Color, energy: float, rng: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = rng
	add_child(light)

func _physics_process(delta: float) -> void:
	if state.ui_open:
		return
	_age += delta
	life -= delta

	# --- Per-spell unique flight physics! ---
	if _def.has("homing") and _age < 1.55 and player != null and player.is_alive():
		# Witch's spirit wisp gently curves toward Guts!
		var flat_v := Vector3(vel.x, 0.0, vel.z)
		var spd := flat_v.length()
		var to_p := player.global_position - global_position
		to_p.y = 0.0
		if to_p.length() > 0.25 and spd > 0.1:
			var cur_a := atan2(flat_v.x, flat_v.z)
			var dst_a := atan2(to_p.x, to_p.z)
			var diff := wrapf(dst_a - cur_a, -PI, PI)
			var max_turn := float(_def["homing"]) * delta
			var new_a := cur_a + clampf(diff, -max_turn, max_turn)
			vel.x = sin(new_a) * spd
			vel.z = cos(new_a) * spd
			_visual.rotation.y = new_a
		_visual.position.y = sin(_age * 9.0) * 0.14

	if _def.has("accel"):
		# Apostle of the Night's Eclipse Claw Wave hovers menacingly then ACCELERATES brutally!
		if _age >= 0.30:
			var flat_v := Vector3(vel.x, 0.0, vel.z)
			var cur_spd := flat_v.length()
			var max_spd := float(_def.get("max_speed", 16.0))
			var new_spd := minf(max_spd, cur_spd + float(_def["accel"]) * delta)
			if cur_spd > 0.01:
				vel.x = flat_v.x / cur_spd * new_spd
				vel.z = flat_v.z / cur_spd * new_spd
		else:
			var pulse := 1.0 + 0.18 * sin(_age * 32.0)
			_visual.scale = Vector3.ONE * pulse

	if _def.has("gravity"):
		vel.y -= float(_def["gravity"]) * delta

	position += vel * delta

	# Dynamic visual animations per spell
	if _outer != null:
		match kind:
			"virote":
				_outer.rotation.z += delta * 18.0
			"chama_inquisidor":
				_outer.rotation.y += delta * 9.5
				_outer.rotation.z += delta * 4.0
			"magma_tita":
				_outer.rotation += Vector3(6.5, 4.0, 5.2) * delta
			_:
				_outer.rotation += Vector3(4.5, 6.0, 3.2) * delta

	if kind == "bile_conde" and _visual != null:
		var pulse := 1.0 + 0.22 * sin(_age * 18.0)
		_visual.scale = Vector3(pulse, 1.0 / pulse, pulse)

	# --- Per-spell unique trails! ---
	_trail_acc += delta
	var interval := 0.055 if kind in ["onda_cranio", "chama_inquisidor", "abismo_noite", "magma_tita"] else 0.075
	if vfx != null and _trail_acc >= interval:
		_trail_acc = 0.0
		match kind:
			"onda_cranio":
				# Carves glowing silver-violet spatial rift sparks along the floor!
				vfx.spawn_burst_particles(Vector3(global_position.x, 0.14, global_position.z), 2, _edge.lerp(_col, 0.45), 0.085, 1.6, 2.2, 0.34, 2.0)
			"chama_inquisidor":
				# Drops burning golden-orange ember sparks along the ground!
				vfx.spawn_burst_particles(Vector3(global_position.x, 0.16, global_position.z), 2, _col, 0.085, 1.4, 2.6, 0.38, 1.5)
			"magma_tita":
				# Dark volcanic smoke & molten orange sparks!
				vfx.spawn_burst_particles(global_position, 1, Color(0.16, 0.14, 0.15), 0.14, 1.2, 1.8, 0.42, 0.5)
				vfx.spawn_burst_particles(global_position, 1, _col, 0.08, 2.0, 1.5, 0.28, 7.0)
			"abismo_noite":
				vfx.spawn_burst_particles(global_position, 2, Color(0.08, 0.01, 0.06), 0.11, 1.6, 1.4, 0.32, 1.0)
				vfx.spawn_burst_particles(global_position, 1, _col, 0.08, 2.2, 1.2, 0.26, 2.0)
			"peconha_serpente":
				vfx.spawn_burst_particles(global_position, 1, _col, 0.075, 1.0, 0.4, 0.30, 9.0)
			_:
				vfx.spawn_burst_particles(global_position, 1, _col.lerp(_edge, 0.4), 0.065 if kind != "virote" else 0.045, 0.9, 0.5, 0.22, 2.0)

	# --- Ground bounce / floor splatter handling for parabolic spells ---
	if _def.has("gravity") and position.y <= 0.24:
		if _bounces_left > 0:
			_bounces_left -= 1
			position.y = 0.26
			vel.y = absf(vel.y) * 0.62
			if vfx != null:
				vfx.spawn_shockwave_ring(global_position, 1.35, _col, _edge, 0.32, 8)
		else:
			_on_impact(false)
			queue_free()
			return

	# --- Player hit check ---
	var to := player.global_position - global_position
	var vertical_ok := absf(global_position.y - (player.global_position.y + 0.9)) < (1.6 if kind == "onda_cranio" else 1.2)
	if vertical_ok and Vector2(to.x, to.z).length() < hit_radius and player.receive_hit(damage, global_position - vel):
		_on_impact(true)
		queue_free()
		return

	if life <= 0.0:
		_on_impact(false)
		queue_free()

func _on_impact(hit_player: bool) -> void:
	if vfx == null:
		return
	match kind:
		"wisp_bruxa":
			vfx.spawn_shockwave_ring(global_position, 1.25, _col, _edge, 0.32, 8)
		"peconha_serpente":
			# Splatters into a bubbling temporary toxic acid pool on the floor!
			vfx.spawn_acid_puddle(Vector3(global_position.x, 0.055, global_position.z), 1.55, 3.8, player, maxf(6.0, float(damage) * 0.55))
			vfx.spawn_burst_particles(Vector3(global_position.x, 0.25, global_position.z), 10, _col, 0.10, 4.2, 3.6, 0.44)
		"bile_conde":
			# Splits into 3 smaller spraying bile droplets!
			vfx.spawn_burst_particles(global_position, 10, _col, 0.10, 4.5, 3.0, 0.40)
			vfx.spawn_muzzle_flash(global_position, _col, 3.0)
			if not _split_done and get_parent() != null:
				_split_done = true
				var flat := Vector3(vel.x, 0.0, vel.z)
				if flat.length() < 0.05:
					flat = Vector3.RIGHT
				flat = flat.normalized()
				for ang: float in [-0.46, 0.0, 0.46]:
					var sub := EnemyProjectile3D.new()
					sub.setup("bile_gota", flat.rotated(Vector3.UP, ang), maxi(3, int(damage * 0.55)), player, state, vfx)
					get_parent().add_child(sub)
					sub.global_position = Vector3(global_position.x, 0.75, global_position.z)
		"onda_cranio":
			vfx.spawn_shockwave_ring(global_position, 1.6, _col, _edge, 0.36, 10)
		"chama_inquisidor":
			# Erupts into a towering vertical pillar of Holy Fire!
			vfx.spawn_flame_pillar(Vector3(global_position.x, 0.0, global_position.z), 1.25, 3.4, _col, _edge, 0.65)
		"magma_tita":
			# Fiery volcanic magma boulder explosion!
			vfx.spawn_shockwave_ring(global_position, 2.0, _col, _edge, 0.44, 14)
		"abismo_noite":
			# Dark-crimson Eclipse rift detonation!
			vfx.spawn_shockwave_ring(global_position, 1.85, _col, _edge, 0.42, 12)
			vfx.spawn_flame_pillar(Vector3(global_position.x, 0.0, global_position.z), 0.95, 2.8, _col, Color(0.08, 0.01, 0.06), 0.50)
		_:
			if hit_player:
				vfx.spawn_burst_particles(global_position, 7, _col, 0.08, 4.0, 2.2, 0.30)
				vfx.spawn_muzzle_flash(global_position, _col, 2.8)
