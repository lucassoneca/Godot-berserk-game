extends ValleyBuilder
class_name StageBuilder

## Builds every Midland stage out of ValleyBuilder's pixel-material toolkit:
## - build_open():  explorable area, with one gate per road of the world map (placed by compass direction)
## - build_room():  a dungeon room, with one door per route choice

const OPEN_HALF := Vector2(21.0, 14.0)
const ROOM_HALF := Vector2(12.5, 8.0)
const PROPS := "res://assets/props/"
const POIS := "res://assets/pois/"

var stage_id: String = ""
var stage: Dictionary = {}
var half: Vector2 = OPEN_HALF
var rng := RandomNumberGenerator.new()
var gates: Array[StageInteractable] = []
var doors: Array[StageInteractable] = []
var gate_spawns: Dictionary = {} # neighbour id -> spawn position
var hazards: Array[Dictionary] = [] # {type, pos, rx, rz}
var center_spawn: Vector3 = Vector3.ZERO

var _reserved: Array[Vector3] = [] # x, z, radius
var _roads: Array[Vector3] = [] # x, z, radius: kept clear of decor, but enemies may stand here
var _mat_floor: StandardMaterial3D
var _mat_patch: StandardMaterial3D
var _mat_path: StandardMaterial3D
var _mat_wall: StandardMaterial3D
var _mat_snow: StandardMaterial3D
var _mat_snow_cap: StandardMaterial3D
var _mat_gold_trim: StandardMaterial3D
var _mat_bone: StandardMaterial3D
var _mat_steel: StandardMaterial3D
var _mat_red: StandardMaterial3D
var _mat_cloth: StandardMaterial3D
var _mat_bark: StandardMaterial3D
var _mat_black: StandardMaterial3D
var _torch_lights: int = 0

# ------------------------------------------------------------------ entry points

func build_open(id: String) -> void:
	_begin(id, OPEN_HALF, id.hash())
	_build_floor(1.0)
	center_spawn = {"lago_sangue": Vector3(0.0, 0.0, 4.5), "pantano_sombras": Vector3(0.0, 0.0, 3.0), "arvore_espiral": Vector3(0.0, 0.0, 3.4)}.get(stage_id, Vector3(0.0, 0.0, 2.5))
	_build_gates()
	_reserve_roads()
	_build_landmark()
	_build_paths()
	_build_open_border()
	_scatter_open_decor()
	_build_walls_collision()
	_build_weather()

func build_room(id: String, run: DungeonRun, gate_from: String) -> void:
	_begin(id, ROOM_HALF, run.room_seed())
	var is_boss := run.current == "chefe"
	if is_boss:
		half = Vector2(14.5, 9.5)
	center_spawn = Vector3(0.0, 0.2, half.y - 2.6)
	_reserve(center_spawn, 3.0)
	_build_floor(0.0)
	_build_room_shell()
	_build_doors(run, gate_from)
	_build_room_content(run.current)
	if run.current != "chefe":
		_build_room_obstacles()
	_build_room_details()
	_build_walls_collision()
	_build_weather()

func _begin(id: String, p_half: Vector2, p_seed: int) -> void:
	stage_id = id
	stage = StageDb.get_stage(id)
	half = p_half
	rng.seed = p_seed
	_init_materials()
	_mat_floor = _tile_mat("ground", 0.26)
	_mat_patch = _tile_mat("patch", 0.26)
	if stage.has("path"):
		_mat_path = _make_pixel_mat(Color(0.80, 0.77, 0.72), _tile_path(String(stage["path"])), Vector3.ONE * 0.32, 0.95)
	_mat_wall = _tile_mat("wall", 0.34) if stage.has("wall") else _mat_cliff
	_mat_snow = _make_pixel_mat(Color(0.86, 0.90, 0.96), _tile_path("neve"), Vector3.ONE * 0.24, 0.95)
	_mat_snow_cap = _make_pixel_mat(Color(0.86, 0.91, 0.97), "", Vector3.ONE, 0.92, 0.0, false)
	_mat_gold_trim = _make_pixel_mat(Color(0.62, 0.48, 0.22), "", Vector3.ONE, 0.55, 0.35, false)
	_mat_bone = _make_pixel_mat(Color(0.78, 0.72, 0.60), "", Vector3.ONE, 0.9, 0.0, false)
	_mat_steel = _make_pixel_mat(Color(0.52, 0.55, 0.60), "", Vector3.ONE, 0.42, 0.6, false)
	_mat_red = _make_pixel_mat(Color(0.46, 0.09, 0.11), "", Vector3.ONE, 0.95, 0.0, false)
	_mat_cloth = _make_pixel_mat(Color(0.70, 0.64, 0.52), _tile_path("areia_costa"), Vector3.ONE * 0.5, 0.97)
	_mat_bark = _make_pixel_mat(Color(0.52, 0.42, 0.36), _tile_path("tabuas_madeira"), Vector3(0.6, 0.16, 0.6), 0.95)
	_mat_black = _make_pixel_mat(Color(0.015, 0.015, 0.025), "", Vector3.ONE, 1.0, 0.0, false)

func _tile_path(tile: String) -> String:
	return "res://assets/tiles/tile_%s.png" % tile

func _tile_mat(key: String, uv: float) -> StandardMaterial3D:
	return _make_pixel_mat(stage[key + "_tint"], _tile_path(String(stage[key])), Vector3.ONE * uv, 0.95)

# ------------------------------------------------------------------ placement helpers

func _reserve(pos: Vector3, r: float) -> void:
	_reserved.append(Vector3(pos.x, pos.z, r))

func _is_free(pos: Vector3, r: float) -> bool:
	for c in _reserved:
		if Vector2(c.x - pos.x, c.y - pos.z).length() < c.z + r:
			return false
	return true

## Random free point inside the arena; returns Vector3.INF when the arena is full.
func _find_spot(r: float, margin: float = 1.4) -> Vector3:
	for i in 40:
		var p := Vector3(rng.randf_range(-half.x + margin, half.x - margin), 0.0, rng.randf_range(-half.y + margin, half.y - margin))
		if _is_free(p, r) and _off_road(p, r):
			return p
	return Vector3.INF

func _off_road(pos: Vector3, r: float) -> bool:
	for c in _roads:
		if Vector2(c.x - pos.x, c.y - pos.z).length() < c.z + r:
			return false
	return true

func _reserve_roads() -> void:
	# Keep camera sightline completely clear in front of spawn so trees never hide Guts
	_roads.append(Vector3(center_spawn.x, center_spawn.z, 2.4))
	_roads.append(Vector3(center_spawn.x, center_spawn.z + 2.8, 2.5))
	for g in gates:
		# Nothing tall between the camera and whoever just arrived
		var arrival: Vector3 = gate_spawns[g.payload["target"]]
		_roads.append(Vector3(arrival.x, arrival.z + 2.8, 2.2))
		var v := center_spawn - g.position
		var n := int(v.length())
		for i in n:
			var p := g.position + v * (float(i) / float(n))
			_roads.append(Vector3(p.x, p.z, 0.8))

## Closest place to "pos" where a big landmark blocks neither a gate, a road nor another landmark.
func _nudge(pos: Vector3, r: float) -> Vector3:
	for ring in 24:
		for k in (1 if ring == 0 else 16):
			var a := TAU * float(k) / 16.0
			var p := pos + Vector3(cos(a), 0.0, sin(a)) * 0.6 * float(ring)
			if absf(p.x) < half.x - r * 0.6 and absf(p.z) < half.y - r * 0.6 and _is_free(p, r) and _off_road(p, r):
				return p
	return pos

## Spawn point for an enemy: free of props and away from the player.
func find_enemy_spot(away_from: Vector3, min_dist: float) -> Vector3:
	for i in 80:
		var p := Vector3(rng.randf_range(-half.x + 2.0, half.x - 2.0), 0.25, rng.randf_range(-half.y + 2.0, half.y - 2.0))
		if Vector2(p.x - away_from.x, p.z - away_from.z).length() >= min_dist and _is_free(p, 0.9):
			return p
	return Vector3(0.0, 0.25, -half.y + 3.0)

func _node(p_name: String, pos: Vector3 = Vector3.ZERO, rot_y: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = p_name
	n.position = pos
	n.rotation_degrees.y = rot_y
	add_child(n)
	return n

func _sprite_prop(tex_path: String, pos: Vector3, height: float, col_radius: float = 0.0) -> Sprite3D:
	var tex: Texture2D = load(tex_path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var used := img.get_used_rect()
	var px := height / float(maxi(1, used.size.y))
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = px
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.position = pos + Vector3(0.0, (float(tex.get_height()) * 0.5 - float(tex.get_height() - used.end.y)) * px - 0.03, 0.0)
	add_child(sp)
	if col_radius > 0.0:
		_solid_cyl(pos, col_radius)
		_reserve(pos, col_radius + 0.5)
	return sp

func _solid_cyl(pos: Vector3, r: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0.0, 1.0, 0.0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 3.0
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _add_chest(pos: Vector3, label: String, gold: int) -> void:
	var chest := HittableProp3D.new()
	chest.position = pos
	chest.setup("chest", label, PROPS + "bau_amaldicoado.png", 3, 0.011, 0.50, 999, gold)
	add_child(chest)
	hittable_props.append(chest)
	_reserve(pos, 1.3)

func _add_cart(pos: Vector3) -> void:
	var cart := HittableProp3D.new()
	cart.position = pos
	cart.setup("cart", "Carrinho de Guerra", PROPS + "carrinho_guerra.png", 3, 0.013, 0.62, 65, 25 + 10 * int(stage["tier"]))
	add_child(cart)
	hittable_props.append(cart)
	_reserve(pos, 1.1)

func _make_patch_mat(tex_path: String, tint: Color, uv_scale: float, shape_mode: float = 0.0, softness: float = 0.34) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/stage_patch.gdshader")
	sm.set_shader_parameter("albedo_tex", _get_tile_texture(tex_path))
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("uv_scale", uv_scale)
	sm.set_shader_parameter("seed", rng.randf() * 20.0)
	sm.set_shader_parameter("shape_mode", shape_mode)
	sm.set_shader_parameter("softness", softness)
	sm.set_shader_parameter("roughness_val", 0.95)
	return sm

func _blob_feathered(pos: Vector3, rx: float, rz: float, tex_path: String, tint: Color, uv_scale: float, y: float, rot_deg: float = 0.0, shape_mode: float = 0.0, softness: float = 0.36) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(rx * 2.0, rz * 2.0)
	mi.mesh = pm
	mi.material_override = _make_patch_mat(tex_path, tint, uv_scale, shape_mode, softness)
	mi.position = Vector3(pos.x, y, pos.z)
	mi.rotation_degrees.y = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _blob(pos: Vector3, r: float, mat: Material, y: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = rng.randi_range(9, 13)
	mi.mesh = cm
	mi.material_override = mat
	mi.position = Vector3(pos.x, y, pos.z)
	mi.rotation_degrees.y = rng.randf_range(0.0, 90.0)
	mi.scale = Vector3(1.0, 1.0, rng.randf_range(0.65, 1.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

func _particles(pos: Vector3, amount: int, box: Vector3, col: Color, size: float, vel: Vector3, life: float, energy: float = 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = vel.normalized()
	p.spread = 14.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = vel.length() * 0.7
	p.initial_velocity_max = vel.length() * 1.3
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = energy
	bm.material = m
	p.mesh = bm
	add_child(p)
	return p

func _fire(pos: Vector3, s: float, col: Color = Color(1.0, 0.45, 0.12), light: bool = true) -> void:
	_particles(pos + Vector3(0.0, 0.15 * s, 0.0), int(16.0 * s) + 6, Vector3(0.28, 0.08, 0.22) * s, col, 0.13 * s, Vector3(0.0, 1.5 * s, 0.0), 0.75, 3.0)
	_particles(pos + Vector3(0.0, 0.10 * s, 0.0), int(8.0 * s) + 4, Vector3(0.18, 0.05, 0.14) * s, Color(1.0, 0.82, 0.36), 0.10 * s, Vector3(0.0, 1.0 * s, 0.0), 0.5, 3.2)
	if light:
		_torch_lights += 1
		_add_flicker_light(self, pos + Vector3(0.0, 0.9, 0.35), col.lerp(Color(1.0, 0.7, 0.4), 0.35), 2.6 * s, 6.0 + 2.0 * s, false, rng.randf() * 6.0)

## Liquid pool. type: "" blocks the way, "lento" slows down, "queima" burns.
func _pool(pos: Vector3, rx: float, rz: float, style: String, type: String, organic: bool = true, y: float = 0.045) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/stage_liquid.gdshader")
	sm.set_shader_parameter("noise_tex", load("res://assets/tiles/tile_agua_rio.png"))
	sm.set_shader_parameter("size", Vector2(rx, rz) * 2.0)
	sm.set_shader_parameter("organic", organic)
	sm.set_shader_parameter("seed", rng.randf() * 6.0)
	sm.set_shader_parameter("mode_lava", 1.0 if style == "lava" else 0.0)
	match style:
		"sangue":
			sm.set_shader_parameter("deep_color", Color(0.16, 0.015, 0.025))
			sm.set_shader_parameter("shallow_color", Color(0.42, 0.055, 0.065))
			sm.set_shader_parameter("foam_color", Color(0.60, 0.17, 0.16))
			sm.set_shader_parameter("glow", 0.06)
			sm.set_shader_parameter("speed", 0.022)
		"pantano":
			sm.set_shader_parameter("deep_color", Color(0.06, 0.10, 0.08))
			sm.set_shader_parameter("shallow_color", Color(0.16, 0.25, 0.16))
			sm.set_shader_parameter("foam_color", Color(0.32, 0.42, 0.24))
			sm.set_shader_parameter("speed", 0.015)
		"lava":
			sm.set_shader_parameter("deep_color", Color(0.18, 0.06, 0.05))
			sm.set_shader_parameter("shallow_color", Color(0.82, 0.20, 0.03))
			sm.set_shader_parameter("foam_color", Color(1.0, 0.56, 0.14))
			sm.set_shader_parameter("glow", 0.62)
			sm.set_shader_parameter("speed", 0.018)
		_:
			sm.set_shader_parameter("deep_color", Color(0.06, 0.15, 0.22))
			sm.set_shader_parameter("shallow_color", Color(0.16, 0.33, 0.42))
			sm.set_shader_parameter("foam_color", Color(0.62, 0.74, 0.80))
			sm.set_shader_parameter("speed", 0.038)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(rx, rz) * 2.0
	mi.mesh = pm
	mi.material_override = sm
	mi.position = Vector3(pos.x, y, pos.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	if type != "":
		hazards.append({"type": type, "pos": pos, "rx": rx * 0.90, "rz": rz * 0.90})
	elif organic:
		var pts := PackedVector3Array()
		for i in 18:
			var a := TAU * float(i) / 18.0
			for py: float in [-0.5, 2.5]:
				pts.append(Vector3(cos(a) * rx * 0.90, py, sin(a) * rz * 0.90))
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
	if organic:
		# Shore pebbles soften the waterline
		var n := int((rx + rz) * 1.4)
		for i in n:
			var a := TAU * float(i) / float(n) + rng.randf_range(-0.14, 0.14)
			var p := pos + Vector3(cos(a) * rx * 0.90, 0.0, sin(a) * rz * 0.90)
			if rng.randf() < 0.55 and _is_free(p, -0.6):
				_rock(p, rng.randf_range(0.14, 0.32), false)

func hazard_at(pos: Vector3) -> String:
	for h in hazards:
		var c: Vector3 = h["pos"]
		var dx := (pos.x - c.x) / float(h["rx"])
		var dz := (pos.z - c.z) / float(h["rz"])
		if dx * dx + dz * dz < 1.0:
			return String(h["type"])
	return ""

func _rock(pos: Vector3, s: float, solid: bool, mat: Material = null) -> void:
	# Faceted natural boulder cluster instead of plain dark cubes
	var m := mat if mat != null else (_mat_stone_dark if rng.randf() < 0.45 else _mat_cliff)
	var yaw := rng.randf_range(0.0, 360.0)
	_add_cyl(self, pos + Vector3(0.0, s * 0.28, 0.0), s * 0.52, s * 0.88, s * 0.78, m, 6, solid, Vector3(rng.randf_range(-10, 10), yaw, rng.randf_range(-10, 10)))
	if s >= 0.26:
		var ang := deg_to_rad(yaw + rng.randf_range(35.0, 140.0))
		var sub_off := Vector3(cos(ang) * s * 0.55, s * 0.18, sin(ang) * s * 0.55)
		_add_cyl(self, pos + sub_off, s * 0.28, s * 0.55, s * 0.48, m, 5, false, Vector3(rng.randf_range(-12, 12), yaw + 40.0, rng.randf_range(-12, 12)))
	if solid:
		_reserve(pos, s + 0.3)

func _bones(pos: Vector3) -> void:
	for i in rng.randi_range(3, 6):
		var o := Vector3(rng.randf_range(-0.5, 0.5), 0.05, rng.randf_range(-0.4, 0.4))
		_add_box(self, pos + o, Vector3(rng.randf_range(0.28, 0.55), 0.06, 0.07), _mat_bone, false, Vector3(0.0, rng.randf_range(0, 180), rng.randf_range(-8, 8)), false)
	_add_box(self, pos + Vector3(0.1, 0.12, 0.1), Vector3(0.20, 0.20, 0.22), _mat_bone, false, Vector3(0.0, rng.randf_range(0, 90), 0.0))
	_add_box(self, pos + Vector3(0.1, 0.12, 0.215), Vector3(0.12, 0.05, 0.02), _mat_black, false, Vector3.ZERO, false)

func _sword(pos: Vector3, s: float) -> void:
	var n := _node("Espada", pos, rng.randf_range(0.0, 180.0))
	n.rotation_degrees.x = rng.randf_range(-13.0, 13.0)
	n.rotation_degrees.z = rng.randf_range(-13.0, 13.0)
	_add_box(n, Vector3(0.0, 0.48 * s, 0.0), Vector3(0.11, 1.0, 0.035) * s, _mat_steel, false)
	_add_box(n, Vector3(0.0, 1.0 * s, 0.0), Vector3(0.42, 0.07, 0.08) * s, _mat_iron, false)
	_add_box(n, Vector3(0.0, 1.18 * s, 0.0), Vector3(0.06, 0.30, 0.06) * s, _mat_wood_dark, false)
	_add_box(n, Vector3(0.0, 1.35 * s, 0.0), Vector3(0.11, 0.09, 0.09) * s, _mat_iron, false)

func _banner(pos: Vector3, h: float, mat: Material) -> void:
	_add_cyl(self, pos + Vector3(0.0, h * 0.5, 0.0), 0.05, 0.07, h, _mat_wood_dark, 6, false, Vector3(rng.randf_range(-5, 5), 0.0, rng.randf_range(-8, 8)))
	_add_box(self, pos + Vector3(0.40, h - 0.65, 0.0), Vector3(0.78, 1.15, 0.04), mat, false, Vector3(0.0, rng.randf_range(-14, 14), rng.randf_range(-6, 6)))

func _torch_post(pos: Vector3, col: Color) -> void:
	_add_cyl(self, pos + Vector3(0.0, 0.75, 0.0), 0.06, 0.09, 1.5, _mat_iron, 6, true)
	_add_cyl(self, pos + Vector3(0.0, 1.55, 0.0), 0.22, 0.12, 0.22, _mat_iron, 8)
	_fire(pos + Vector3(0.0, 1.62, 0.0), 0.8, col)
	_reserve(pos, 0.7)

func _tree(pos: Vector3, s: float, style: String, solid: bool = true) -> void:
	if style == "pinheiro":
		_build_pine_tree(self, pos, s)
	elif style == "pinheiro_neve":
		_build_pine_tree(self, pos, s)
		# Crisp snow blankets hugging each pine foliage tier (zero black cone striping)
		_add_cyl(self, pos + Vector3(0.0, 4.10 * s, 0.0), 0.02, 0.34 * s, 0.58 * s, _mat_snow_cap, 8, false, Vector3(0.0, 22.5, 0.0))
		_add_cyl(self, pos + Vector3(0.0, 3.42 * s, 0.0), 0.12 * s, 0.62 * s, 0.52 * s, _mat_snow_cap, 8, false)
		_add_cyl(self, pos + Vector3(0.0, 2.62 * s, 0.0), 0.22 * s, 0.84 * s, 0.48 * s, _mat_snow_cap, 8, false, Vector3(0.0, 22.5, 0.0))
	elif style == "morta":
		_dead_tree(pos, s)
		if solid:
			_solid_cyl(pos, 0.3 * s)
	else:
		# Broad old-growth tree
		_add_cyl(self, pos + Vector3(0.0, 1.1 * s, 0.0), 0.22 * s, 0.42 * s, 2.2 * s, _mat_bark, 8, solid, Vector3(0.0, 0.0, rng.randf_range(-5, 5)))
		for i in 5:
			var a := TAU * float(i) / 5.0 + rng.randf() * 0.5
			var r := 0.0 if i == 0 else 0.85 * s
			var mat := _mat_pine_dark if i % 2 == 0 else _mat_pine_mid
			_add_cyl(self, pos + Vector3(cos(a) * r, (2.5 + (0.75 if i == 0 else rng.randf_range(-0.2, 0.35))) * s, sin(a) * r), 0.55 * s, 1.0 * s, 1.05 * s, mat, 7)
	if solid:
		_reserve(pos, 0.9 * s)

func _dead_tree(pos: Vector3, s: float) -> void:
	var lean := rng.randf_range(-9.0, 9.0)
	_add_cyl(self, pos + Vector3(0.0, 1.0 * s, 0.0), 0.15 * s, 0.30 * s, 2.0 * s, _mat_bark, 7, false, Vector3(0.0, 0.0, lean))
	for i in 5:
		var a := TAU * float(i) / 5.0 + rng.randf_range(-0.4, 0.4)
		var n := _node("Galho", pos + Vector3(0.0, rng.randf_range(1.3, 1.95) * s, 0.0), rad_to_deg(a))
		var up := rng.randf_range(38.0, 62.0)
		_add_cyl(n, Vector3(0.48, 0.42, 0.0) * s, 0.04 * s, 0.10 * s, 1.25 * s, _mat_bark, 5, false, Vector3(0.0, 0.0, -up))
		_add_cyl(n, Vector3(1.10, 0.95, 0.12) * s, 0.02 * s, 0.05 * s, 0.75 * s, _mat_bark, 5, false, Vector3(18.0, 0.0, -20.0))

func _ruin_column(pos: Vector3, h: float, mat: Material, solid: bool = true) -> void:
	_add_box(self, pos + Vector3(0.0, 0.14, 0.0), Vector3(1.05, 0.28, 1.05), _mat_stone_dark, false)
	_add_cyl(self, pos + Vector3(0.0, 0.28 + h * 0.5, 0.0), 0.34, 0.38, h, mat, 10, solid)
	if h > 2.4:
		_add_box(self, pos + Vector3(0.0, 0.36 + h, 0.0), Vector3(0.95, 0.20, 0.95), _mat_stone_dark, false)
	else:
		_add_cyl(self, pos + Vector3(0.0, 0.30 + h, 0.0), 0.10, 0.33, 0.18, mat, 7)
	if solid:
		_reserve(pos, 0.9)

func _tent(at: Vector3, rot: float, mat: Material) -> void:
	var pos := _nudge(at, 1.8)
	var n := _node("Tenda", pos, rot)
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(2.7, 1.9, 3.0)
	mi.mesh = pm
	mi.material_override = mat
	mi.position.y = 0.95
	n.add_child(mi)
	_add_box(n, Vector3(0.0, 0.62, 1.50), Vector3(0.75, 1.24, 0.05), _mat_black, false, Vector3.ZERO, false)
	_add_cyl(n, Vector3(0.0, 1.0, 1.58), 0.05, 0.05, 2.1, _mat_wood_dark, 6)
	_solid_cyl(pos, 1.35)
	_reserve(pos, 2.0)

## Returns where the tower really stands.
func _watch_tower(at: Vector3, h: float, broken: bool) -> Vector3:
	var pos := _nudge(at, 1.7)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			var ph := h * (rng.randf_range(0.45, 1.0) if broken else 1.0)
			_add_box(self, pos + Vector3(x, ph * 0.5, z), Vector3(0.2, ph, 0.2), _mat_wood_dark, false)
	_add_box(self, pos + Vector3(0.0, h * 0.35, 0.92), Vector3(2.2, 0.12, 0.10), _mat_wood_warm, false, Vector3(0, 0, 32))
	_add_box(self, pos + Vector3(0.0, h * 0.35, 0.92), Vector3(2.2, 0.12, 0.10), _mat_wood_warm, false, Vector3(0, 0, -32))
	_add_box(self, pos + Vector3(0.0, h * 0.68, 0.0), Vector3(2.3, 0.16, 2.3), _mat_wood_warm, false, Vector3(0, 0, 7.0 if broken else 0.0))
	if not broken:
		_add_cyl(self, pos + Vector3(0.0, h + 0.55, 0.0), 0.05, 1.9, 1.1, _mat_roof_slate, 4, false, Vector3(0, 45, 0))
	_solid_cyl(pos, 1.35)
	_reserve(pos, 2.0)
	return pos

func _burnt_house(at: Vector3, rot: float, burning: bool) -> void:
	var pos := _nudge(at, 2.7)
	var n := _node("CasaQueimada", pos, rot)
	_add_box(n, Vector3(0.0, 0.10, 0.0), Vector3(4.4, 0.20, 3.6), _mat_stone_dark, false)
	_add_box(n, Vector3(0.0, 0.85, -1.5), Vector3(4.0, 1.5, 0.28), _mat_stone_wall, false)
	_add_box(n, Vector3(-1.95, 1.05, 0.0), Vector3(0.28, 1.9, 3.2), _mat_plaster, false)
	_add_box(n, Vector3(1.95, 0.65, -0.4), Vector3(0.28, 1.1, 2.3), _mat_stone_wall, false)
	_add_box(n, Vector3(-1.1, 0.75, 1.5), Vector3(1.6, 1.3, 0.26), _mat_plaster, false)
	for bx: float in [-1.95, 1.95]:
		for bz: float in [-1.5, 1.5]:
			var bh := rng.randf_range(1.5, 2.7)
			_add_box(n, Vector3(bx, bh * 0.5, bz), Vector3(0.22, bh, 0.22), _mat_wood_dark, false, Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5)))
	for i in 4:
		_add_box(n, Vector3(-1.5 + float(i) * 0.95, 2.1 + rng.randf_range(-0.3, 0.3), -0.2), Vector3(0.16, 0.16, 3.4), _mat_wood_dark, false, Vector3(rng.randf_range(-26, 26), rng.randf_range(-10, 10), 0))
	_add_box(n, Vector3(-1.0, 2.35, -0.95), Vector3(2.2, 0.16, 1.7), _mat_roof_slate, false, Vector3(-30, 0, 5))
	if burning:
		_fire(pos + Vector3(-0.7, 1.8, -0.4), 1.7)
		_fire(pos + Vector3(1.1, 0.5, 0.4), 1.1, Color(1.0, 0.45, 0.12), false)
		_particles(pos + Vector3(0.0, 3.2, -0.5), 12, Vector3(0.9, 0.2, 0.6), Color(0.16, 0.14, 0.14, 0.45), 0.45, Vector3(0.4, 1.2, 0.0), 3.2)
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0.0, 1.0, 0.0)
	body.rotation_degrees.y = rot
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.4, 3.0, 3.6)
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	_reserve(pos, 3.3)

func _bonfire(pos: Vector3) -> StageInteractable:
	for i in 5:
		_add_box(self, pos + Vector3(0.0, 0.14, 0.0), Vector3(1.1, 0.15, 0.17), _mat_wood_dark, false, Vector3(0, 36.0 * float(i), 8))
	for i in 9:
		var a := TAU * float(i) / 9.0
		_add_box(self, pos + Vector3(cos(a) * 0.78, 0.10, sin(a) * 0.78), Vector3(0.26, 0.22, 0.24), _mat_stone_dark, false, Vector3(0, rad_to_deg(a), 0))
	_fire(pos + Vector3(0.0, 0.2, 0.0), 1.3)
	_solid_cyl(pos, 0.6)
	_reserve(pos, 2.0)
	var it := StageInteractable.new()
	it.setup("fogueira", "Fogueira", "Descansar junto ao fogo")
	it.label_height = 2.0
	it.position = pos
	add_child(it)
	return it

# ------------------------------------------------------------------ floor, gates and roads

func _build_floor(extra_fade: float) -> void:
	var pad := 12.0 + extra_fade * 4.0
	_add_box(self, Vector3(0.0, -0.5, 0.0), Vector3((half.x + pad) * 2.0, 1.0, (half.y + pad) * 2.0), _mat_floor, true)
	var is_open := half == OPEN_HALF
	var n := 14 if is_open else 4
	if String(stage.get("theme", "")) in ["castelo", "mina"]:
		return
	var patch_tex := _tile_path(String(stage["patch"]))
	var patch_tint: Color = stage["patch_tint"]
	var margin := Vector2(1.2, 1.2) if is_open else Vector2(3.0, 2.8)
	for i in n:
		var p := Vector3(rng.randf_range(-half.x + margin.x, half.x - margin.x), 0.0, rng.randf_range(-half.y + margin.y, half.y - margin.y))
		var rx := rng.randf_range(1.8, 3.8) if is_open else rng.randf_range(1.4, 2.6)
		var rz := rx * rng.randf_range(0.68, 1.0)
		_blob_feathered(p, rx, rz, patch_tex, patch_tint, 0.26, 0.008 + 0.0014 * float(i), rng.randf_range(0.0, 180.0), 0.0, 0.38)

func _build_gates() -> void:
	var here: Vector2 = stage["pin"]
	var hx := half.x - 1.5
	var hz := half.y - 1.5
	for id in StageDb.neighbours(stage_id):
		var there: Vector2 = StageDb.get_stage(id)["pin"]
		var dir := (there - here).normalized()
		var pos := Vector3.ZERO
		# Same compass direction as on the map; nudged along the edge when two roads would overlap
		for attempt in 24:
			var off := float((attempt + 1) / 2) * 0.16 * (1.0 if attempt % 2 == 0 else -1.0)
			var d := dir.rotated(off)
			var t := minf(hx / maxf(absf(d.x), 0.001), hz / maxf(absf(d.y), 0.001))
			pos = Vector3(d.x * t, 0.0, d.y * t)
			# Keep clear of the corners, where the arch would sink into the border
			if absf(pos.x) > hx - 0.05:
				pos.z = clampf(pos.z, -hz + 2.5, hz - 2.5)
			else:
				pos.x = clampf(pos.x, -hx + 2.5, hx - 2.5)
			if _is_free(pos, 3.4):
				break
		var gate := _make_gate(id, pos, absf(pos.x) > hx - 0.05)
		gates.append(gate)
		var inward := Vector3(-signf(pos.x), 0.0, 0.0) if absf(pos.x) > hx - 0.05 else Vector3(0.0, 0.0, -signf(pos.z))
		gate_spawns[id] = pos + inward * 2.4 + Vector3(0.0, 0.2, 0.0)
		_reserve(pos, 2.6)
		_reserve(pos + inward * 2.4, 1.8)

func _make_gate(target: String, pos: Vector3, side: bool) -> StageInteractable:
	var it := StageInteractable.new()
	it.setup("portao", StageDb.stage_name(target), "Seguir para %s" % StageDb.stage_name(target), {"target": target})
	it.position = pos
	if side:
		it.rotation_degrees.y = 90.0
	add_child(it)
	var front := pos.z > 1.0 and not side # south gates stay low so they never cover the player
	var h := 1.0 if front else 2.5
	for gx: float in [-1.45, 1.45]:
		_add_box(it, Vector3(gx, 0.18, 0.0), Vector3(0.95, 0.36, 0.95), _mat_stone_dark, true)
		_add_box(it, Vector3(gx, h * 0.5, 0.0), Vector3(0.66, h, 0.66), _mat_stone_wall, true)
		_add_box(it, Vector3(gx, h + 0.08, 0.0), Vector3(0.84, 0.18, 0.84), _mat_stone_dark, false)
	if not front:
		_add_box(it, Vector3(0.0, h + 0.36, 0.0), Vector3(3.9, 0.42, 0.72), _mat_stone_dark, false)
	it.label_height = h + 0.9
	_gate_glow(it, h, Color(1.0, 0.76, 0.42))
	return it

## Warm light = open road; bleeding Brand = sealed.
func _gate_glow(it: StageInteractable, h: float, col: Color) -> void:
	var open := Node3D.new()
	it.add_child(open)
	for gx: float in [-1.45, 1.45]:
		_add_iron_lantern(open, Vector3(gx, h + 0.36, 0.0), col, 1.5, 5.0, gx, false, Vector3(0.0, 0.1, 0.3))
	it.open_visuals.append(open)
	var closed := Node3D.new()
	it.add_child(closed)
	var brand := Sprite3D.new()
	brand.texture = load("res://assets/icons/marca_sacrificio.png")
	brand.pixel_size = 0.014
	brand.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	brand.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	brand.shaded = false
	brand.modulate = Color(1.5, 0.34, 0.34, 0.95)
	brand.position.y = 1.25
	closed.add_child(brand)
	var light := OmniLight3D.new()
	light.light_color = Color(0.95, 0.16, 0.18)
	light.light_energy = 1.6
	light.omni_range = 4.5
	light.position = Vector3(0.0, 1.3, 0.4)
	closed.add_child(light)
	it.closed_visuals.append(closed)

func _build_paths() -> void:
	if not stage.has("path"):
		return
	var path_tex := _tile_path(String(stage["path"]))
	var path_tint := Color(0.78, 0.75, 0.70)
	if stage_id == "montanhas_vento":
		path_tint = Color(0.94, 1.00, 1.08)
	elif stage_id == "bosque_bruxas":
		path_tint = Color(0.62, 0.60, 0.62)
	elif stage_id == "lago_sangue":
		path_tint = Color(0.70, 0.62, 0.58)
	# Feathered central crossroads clearing so trails meet organically
	_blob_feathered(center_spawn, 2.8, 2.5, path_tex, path_tint, 0.32, 0.020, rng.randf_range(0.0, 90.0), 0.0, 0.42)
	var i := 0
	for g in gates:
		var a := Vector3(g.position.x, 0.0, g.position.z) * 1.04
		var b := center_spawn
		var mid := (a + b) * 0.5
		var d := b - a
		# Gentle curved worn trail with feathered capsule segments (no sharp square elbows)
		var bend := mid + Vector3(-d.z, 0.0, d.x).normalized() * rng.randf_range(-1.6, 1.6)
		_blob_feathered(bend, 1.85, 1.75, path_tex, path_tint, 0.32, 0.022 + 0.0012 * float(i), rng.randf_range(0.0, 90.0), 0.0, 0.42)
		for seg: Array in [[a, bend], [bend, b]]:
			var s: Vector3 = seg[0]
			var e: Vector3 = seg[1]
			var v := e - s
			var yaw := rad_to_deg(atan2(v.x, v.z))
			_blob_feathered((s + e) * 0.5, 1.55, v.length() * 0.5 + 0.9, path_tex, path_tint, 0.32, 0.024 + 0.0014 * float(i), yaw, 1.0, 0.40)
			i += 1
			var steps := int(v.length() / 1.8)
			for k in steps:
				if rng.randf() < 0.38:
					var side := Vector3(-v.z, 0.0, v.x).normalized() * (1.35 if rng.randf() < 0.5 else -1.35)
					_rock(s + v * (float(k) / float(maxi(1, steps))) + side, rng.randf_range(0.10, 0.20), false)

# ------------------------------------------------------------------ open stages: borders and decor

func _near_gate(pos: Vector3, r: float) -> bool:
	for g in gates:
		if Vector2(g.position.x - pos.x, g.position.z - pos.z).length() < r:
			return true
	return false

func _build_open_border() -> void:
	var kind := String(stage["border"])
	if kind == "mar":
		_border_sea()
		return
	var step := 2.3
	# north (tall), west/east (medium), south (low, never between camera and player)
	var x := -half.x - 2.0
	while x <= half.x + 2.0:
		var p := Vector3(x, 0.0, -half.y - 1.1 + rng.randf_range(-0.3, 0.3))
		if not _near_gate(p, 3.3):
			_border_piece(kind, p, 1.0, false)
		_border_backdrop(kind, Vector3(x, 0.0, -half.y - 6.2))
		var s := Vector3(x + 0.8, 0.0, half.y + 0.9)
		if not _near_gate(s, 3.3):
			_rock(s, rng.randf_range(0.35, 0.65), false, _border_mat(kind))
		x += step
	var z := -half.y
	while z <= half.y - 0.5:
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * (half.x + 1.1 + rng.randf_range(0.0, 0.4)), 0.0, z)
			if not _near_gate(p, 3.3):
				_border_piece(kind, p, 0.75, true)
		z += step

func _border_mat(kind: String) -> Material:
	return _mat_snow if kind == "nevado" else _mat_cliff

func _border_piece(kind: String, p: Vector3, k: float, side: bool) -> void:
	match kind:
		"penhasco", "nevado":
			var h := rng.randf_range(2.6, 4.2) * k
			_add_box(self, p + Vector3(0.0, h * 0.5 - 0.1, 0.0), Vector3(2.7, h, 2.6), _mat_cliff, false, Vector3(0.0, rng.randf_range(-7, 7), 0.0))
			_add_box(self, p + Vector3(0.0, h - 0.02, 0.0), Vector3(2.76, 0.26, 2.66), _mat_snow if kind == "nevado" else _mat_patch, false, Vector3(0.0, rng.randf_range(-7, 7), 0.0))
		"floresta":
			var dead := stage_id in ["pantano_sombras", "arvore_espiral", "aldeia_destruida"]
			_tree(p + Vector3(rng.randf_range(-0.4, 0.4), 0.0, 0.0), rng.randf_range(1.0, 1.35) * (0.9 if side else 1.0), "morta" if dead and rng.randf() < 0.7 else "copa", false)
			if rng.randf() < 0.6:
				_rock(p + Vector3(1.0, 0.0, 0.6), rng.randf_range(0.3, 0.6), false)
		"palicada":
			for i in 5:
				var o := (float(i) - 2.0) * 0.46
				var lp := p + (Vector3(0.0, 0.0, o) if side else Vector3(o, 0.0, 0.0))
				var h := rng.randf_range(2.1, 2.5) * k
				_add_cyl(self, lp + Vector3(0.0, h * 0.5, 0.0), 0.20, 0.22, h, _mat_bark, 7)
				_add_cyl(self, lp + Vector3(0.0, h + 0.2, 0.0), 0.01, 0.20, 0.42, _mat_wood_warm, 7)
		"ruina":
			if rng.randf() < 0.45:
				var h := rng.randf_range(0.9, 2.4) * k
				_add_box(self, p + Vector3(0.0, h * 0.5, 0.0), Vector3(0.6, h, 2.2) if side else Vector3(2.2, h, 0.6), _mat_stone_wall, false)
			else:
				_rock(p, rng.randf_range(0.6, 1.2), false)
				if rng.randf() < 0.4:
					_dead_tree(p + Vector3(0.5, 0.0, -0.6), rng.randf_range(0.9, 1.2))

func _border_backdrop(kind: String, p: Vector3) -> void:
	var h := rng.randf_range(4.6, 8.5)
	if kind == "floresta":
		if rng.randf() < 0.8:
			_tree(p, rng.randf_range(1.5, 2.1), "morta" if stage_id == "aldeia_destruida" else "copa", false)
		return
	_add_box(self, p + Vector3(0.0, h * 0.5 - 0.2, 0.0), Vector3(3.4, h, 4.0), _mat_stone_dark, false, Vector3(0.0, rng.randf_range(-10, 10), 0.0))
	if kind == "nevado":
		_add_box(self, p + Vector3(0.0, h - 0.2, 0.0), Vector3(3.5, 0.7, 4.1), _mat_snow, false)

func _border_sea() -> void:
	# Harbour: sea to the east and behind the quay; broken masonry everywhere else
	_pool(Vector3(half.x + 9.0, 0.0, 0.0), 8.6, half.y + 12.0, "mar", "", false, 0.03)
	_pool(Vector3(-3.0, 0.0, -half.y - 7.4), half.x + 16.0, 6.6, "mar", "", false, 0.035)
	var x := -half.x - 1.5
	while x <= half.x + 1.0:
		var p := Vector3(x, 0.0, -half.y - 0.6)
		if not _near_gate(p, 3.0):
			_add_box(self, p + Vector3(0.0, 0.18, 0.0), Vector3(2.4, 0.5, 1.2), _mat_stone_wall, false)
			if rng.randf() < 0.35:
				_ruin_column(p, rng.randf_range(0.9, 2.7), _mat_stone_wall, false)
		var s := Vector3(x + 0.7, 0.0, half.y + 0.9)
		if not _near_gate(s, 3.0):
			_rock(s, rng.randf_range(0.35, 0.6), false)
		x += 2.35
	var z := -half.y
	while z <= half.y:
		var e := Vector3(half.x + 0.5, 0.0, z)
		if not _near_gate(e, 3.0):
			_add_box(self, e + Vector3(0.0, 0.18, 0.0), Vector3(1.1, 0.5, 2.3), _mat_stone_wall, false)
		var w := Vector3(-half.x - 1.0, 0.0, z)
		if not _near_gate(w, 3.0):
			_border_piece("ruina", w, 1.0, true)
		z += 2.3
	for spec: Array in [[Vector3(-9.0, 0.0, -half.y - 4.6), 24.0], [Vector3(6.5, 0.0, -half.y - 5.4), -12.0]]:
		_shipwreck(spec[0], spec[1])

func _shipwreck(pos: Vector3, rot: float) -> void:
	var n := _node("Naufragio", pos, rot)
	n.rotation_degrees.z = 9.0
	_add_box(n, Vector3(0.0, 0.35, 0.0), Vector3(5.2, 0.9, 1.9), _mat_bark, false)
	_add_box(n, Vector3(0.0, 0.86, 0.92), Vector3(5.6, 0.35, 0.14), _mat_wood_dark, false)
	_add_box(n, Vector3(0.0, 0.86, -0.92), Vector3(5.6, 0.35, 0.14), _mat_wood_dark, false)
	_add_box(n, Vector3(2.9, 0.75, 0.0), Vector3(1.4, 0.8, 1.0), _mat_bark, false, Vector3(0, 0, 24))
	_add_cyl(n, Vector3(-0.4, 2.6, 0.0), 0.08, 0.14, 4.0, _mat_wood_dark, 6, false, Vector3(0, 0, -7))
	_add_box(n, Vector3(-0.2, 3.1, 0.0), Vector3(0.10, 0.10, 2.8), _mat_wood_dark, false)
	_add_box(n, Vector3(-0.1, 2.35, 0.2), Vector3(0.05, 1.4, 1.9), _mat_cloth, false, Vector3(6, 0, 0))

func _scatter_open_decor() -> void:
	var tier := int(stage["tier"])
	var chest := _find_spot(1.4, 2.5)
	if chest != Vector3.INF:
		_add_chest(chest, "Baú Esquecido", 30 + 20 * tier)
	var styles: Dictionary = {
		"cemiterio_espadas": "morta", "campos_batalha": "morta", "arvore_espiral": "morta", "lago_sangue": "morta",
		"bosque_bruxas": "copa", "pantano_sombras": "morta", "forte_mercenarios": "pinheiro", "aldeia_destruida": "morta",
		"montanhas_vento": "pinheiro_neve", "porto_vritanis": "",
	}
	var counts: Dictionary = {"bosque_bruxas": 15, "pantano_sombras": 9, "montanhas_vento": 9, "porto_vritanis": 0, "forte_mercenarios": 3, "aldeia_destruida": 4}
	for i in int(counts.get(stage_id, 5)):
		var p := _find_spot(1.7)
		if p != Vector3.INF:
			_tree(p, rng.randf_range(0.8, 1.15), String(styles[stage_id]))
	for i in 9:
		var p := _find_spot(0.8)
		if p != Vector3.INF:
			_rock(p, rng.randf_range(0.28, 0.6), true)
	match stage_id:
		"cemiterio_espadas":
			for i in 46:
				var p := _find_spot(0.15, 0.6)
				if p != Vector3.INF:
					_sword(p, rng.randf_range(0.75, 1.25))
			for i in 3:
				_place_sprite(PROPS + "prop_lapides_goticas.png", 1.25, 0.75)
		"campos_batalha":
			for i in 5:
				_place_sprite(PROPS + "prop_barricada.png", 1.15, 0.65)
			for i in 3:
				var p := _find_spot(1.3)
				if p != Vector3.INF:
					_add_cart(p)
			for i in 5:
				var p := _find_spot(0.4)
				if p != Vector3.INF:
					_banner(p, rng.randf_range(2.0, 2.8), _mat_red)
			_scatter_small(14)
		"aldeia_destruida", "forte_mercenarios", "porto_vritanis":
			for i in 2:
				var p := _find_spot(1.3)
				if p != Vector3.INF:
					_add_cart(p)
			for i in 6:
				var p := _find_spot(0.8)
				if p != Vector3.INF:
					if rng.randf() < 0.5:
						_add_cyl(self, p + Vector3(0.0, 0.42, 0.0), 0.32, 0.32, 0.84, _mat_wood_warm, 8, true)
					else:
						_add_box(self, p + Vector3(0.0, 0.38, 0.0), Vector3.ONE * 0.76, _mat_wood_warm, true, Vector3(0, rng.randf_range(0, 60), 0))
					_reserve(p, 0.7)
			_scatter_small(5)
		"bosque_bruxas":
			for i in 7:
				var p := _find_spot(0.7)
				if p != Vector3.INF:
					_witch_lantern(p)
			for i in 16:
				var p := _find_spot(0.2)
				if p != Vector3.INF:
					_mushroom(p)
		_:
			_scatter_small(9)

func _scatter_small(n: int) -> void:
	for i in n:
		var p := _find_spot(0.4)
		if p == Vector3.INF:
			continue
		if rng.randf() < 0.55:
			_bones(p)
		else:
			_sword(p, rng.randf_range(0.7, 1.0))

func _place_sprite(tex: String, height: float, r: float) -> void:
	var p := _find_spot(r + 0.6)
	if p != Vector3.INF:
		_sprite_prop(tex, p, height, r)

func _witch_lantern(p: Vector3) -> void:
	# Rustic crooked wooden post + forged-iron hanging lantern matching Godo's Valley style
	var yaw := rng.randf_range(0.0, 360.0)
	var n := _node("LanternaBruxa", p, yaw)
	_add_cyl(n, Vector3(0.0, 1.15, 0.0), 0.055, 0.095, 2.3, _mat_bark, 6, false, Vector3(0.0, 0.0, 5.0))
	_add_box(n, Vector3(0.24, 2.18, 0.0), Vector3(0.56, 0.08, 0.08), _mat_bark, false, Vector3(0.0, 0.0, 10.0))
	var col := Color(0.66, 0.38, 0.96) if rng.randf() < 0.65 else Color(0.98, 0.68, 0.34)
	var lp := Vector3(0.45, 1.94, 0.0)
	_add_box(n, lp + Vector3(0.0, 0.16, 0.0), Vector3(0.26, 0.05, 0.26), _mat_iron, false)
	_add_box(n, lp + Vector3(0.0, -0.14, 0.0), Vector3(0.22, 0.05, 0.22), _mat_iron, false)
	_add_box(n, lp, Vector3(0.17, 0.24, 0.17), _emissive(col, 1.45), false, Vector3.ZERO, false)
	for cx: float in [-0.09, 0.09]:
		for cz: float in [-0.09, 0.09]:
			_add_box(n, lp + Vector3(cx, 0.0, cz), Vector3(0.025, 0.26, 0.025), _mat_iron, false, Vector3.ZERO, false)
	_add_flicker_light(n, lp + Vector3(0.0, -0.05, 0.2), col, 2.2, 6.2, false, rng.randf() * 5.0)
	_reserve(p, 0.45)

func _mushroom(p: Vector3) -> void:
	var s := rng.randf_range(0.45, 0.85)
	_add_cyl(self, p + Vector3(0.0, 0.12 * s, 0.0), 0.04 * s, 0.06 * s, 0.24 * s, _mat_bone, 6)
	_add_cyl(self, p + Vector3(0.0, 0.26 * s, 0.0), 0.06 * s, 0.18 * s, 0.11 * s, _emissive(Color(0.36, 0.22, 0.58), 0.48), 7)

# ------------------------------------------------------------------ open stages: landmarks

func _build_landmark() -> void:
	match stage_id:
		"cemiterio_espadas":
			_blob_feathered(Vector3(0.0, 0.0, -3.4), 5.2, 4.4, _tile_path("terra_trilha"), Color(0.54, 0.48, 0.42), 0.30, 0.018, 12.0, 0.0, 0.42)
			_add_cyl(self, Vector3(0.0, 0.18, -3.6), 2.1, 3.1, 0.42, _mat_dirt, 11, true)
			_sprite_prop(POIS + "poi_cemiterio_espadas.png", Vector3(0.0, 0.38, -3.6), 4.0, 1.6)
			_reserve(Vector3(0.0, 0.0, -3.6), 3.2)
		"campos_batalha":
			var tower := _watch_tower(Vector3(-9.0, 0.0, -6.5), 4.6, true)
			_watch_tower(Vector3(8.5, 0.0, 5.0), 4.0, true)
			_fire(tower + Vector3(0.0, 2.6, 0.0), 1.3)
			_pool(Vector3(4.5, 0.0, -5.8), 2.9, 1.9, "sangue", "lento")
			_reserve(Vector3(4.5, 0.0, -5.8), 2.9)
		"arvore_espiral":
			_world_tree(Vector3(0.0, 0.0, -2.6))
		"lago_sangue":
			_pool(Vector3(1.0, 0.0, -5.2), 9.0, 4.8, "sangue", "")
			for dx in range(-7, 10, 2):
				_reserve(Vector3(float(dx), 0.0, -5.2), 4.4 if absi(dx - 1) < 5 else 2.6)
			# Half-sunk pier
			for i in 6:
				_add_box(self, Vector3(-1.6, 0.30 - 0.03 * float(i), -0.5 - 0.62 * float(i)), Vector3(1.7, 0.10, 0.55), _mat_wood_warm, false, Vector3(0, rng.randf_range(-4, 4), rng.randf_range(-3, 3)))
				if i % 2 == 0:
					for px: float in [-0.8, 0.8]:
						_add_cyl(self, Vector3(-1.6 + px, 0.35, -0.5 - 0.62 * float(i)), 0.08, 0.10, 0.95, _mat_wood_dark, 6)
			for i in 9:
				_sword(Vector3(rng.randf_range(-5.5, 7.5), -0.1, rng.randf_range(-8.0, -3.6)), rng.randf_range(0.8, 1.2))
			_burnt_house(Vector3(-13.5, 0.0, 6.0), 18.0, false)
		"montanhas_vento":
			_pool(Vector3(7.0, 0.0, -3.0), 4.2, 2.6, "mar", "")
			_reserve(Vector3(7.0, 0.0, -3.0), 4.2)
			for spec: Array in [[Vector3(-8.0, 0.0, -5.0), 2.4], [Vector3(-12.5, 0.0, 4.5), 1.8], [Vector3(12.5, 0.0, 6.5), 1.6]]:
				var s: float = spec[1]
				var p := _nudge(spec[0], s * 1.2)
				_add_box(self, p + Vector3(0.0, s * 0.8, 0.0), Vector3(s * 1.5, s * 1.8, s * 1.3), _mat_cliff, true, Vector3(0, 24, 5))
				_add_box(self, p + Vector3(0.05, s * 1.72, 0.0), Vector3(s * 1.5, 0.35, s * 1.3), _mat_snow, false, Vector3(0, 24, 5))
				_add_box(self, p + Vector3(s * 0.8, s * 0.35, s * 0.5), Vector3(s, s * 0.8, s * 0.9), _mat_cliff, false, Vector3(8, 50, -6))
				_reserve(p, s * 1.3)
			_banner(Vector3(-3.0, 0.0, -6.0), 2.8, _mat_cloth)
		"bosque_bruxas":
			_blob_feathered(Vector3(0.0, 0.0, -6.2), 4.2, 3.2, _tile_path("musgo_bosque"), Color(0.75, 0.85, 0.76), 0.28, 0.020, 0.0, 0.0, 0.45)
			_sprite_prop(POIS + "poi_casa_fadas_puck.png", Vector3(0.0, 0.0, -6.4), 5.6, 2.3)
			# Mossy stones ring the base so the isometric diorama blends seamlessly with the forest floor
			for a_i in 7:
				var aa := PI * 0.15 + PI * 0.70 * float(a_i) / 6.0
				_rock(Vector3(cos(aa) * 2.5, 0.0, -6.2 + sin(aa) * 1.45), rng.randf_range(0.28, 0.46), false)
			_reserve(Vector3(0.0, 0.0, -6.0), 3.4)
			_add_flicker_light(self, Vector3(0.0, 1.8, -4.2), Color(0.66, 0.42, 1.0), 3.2, 8.0, false, 2.0)
			# Ritual circle
			for i in 9:
				var a := TAU * float(i) / 9.0
				var p := Vector3(9.5 + cos(a) * 2.2, 0.0, 4.0 + sin(a) * 2.2)
				_add_box(self, p + Vector3(0.0, 0.45, 0.0), Vector3(0.35, 0.95, 0.28), _mat_stone_dark, false, Vector3(rng.randf_range(-8, 8), rad_to_deg(-a), rng.randf_range(-8, 8)))
			_blob(Vector3(9.5, 0.0, 4.0), 1.7, _emissive(Color(0.34, 0.12, 0.52), 0.6), 0.030)
			_reserve(Vector3(9.5, 0.0, 4.0), 2.6)
		"pantano_sombras":
			for spec: Array in [[Vector3(-8.5, 0.0, -5.5), 5.2, 3.2], [Vector3(7.5, 0.0, -4.5), 5.8, 3.6], [Vector3(-6.5, 0.0, 6.8), 4.6, 2.8], [Vector3(9.0, 0.0, 6.5), 4.4, 2.8], [Vector3(0.0, 0.0, -0.8), 3.0, 2.0]]:
				_pool(spec[0], spec[1], spec[2], "pantano", "lento")
			for p: Vector3 in [Vector3(-8.5, 0.0, -5.5), Vector3(7.5, 0.0, -4.5)]:
				_plank_bridge(p, 11.0 if p.x < 0.0 else 12.0)
			_giant_ribs(Vector3(0.6, 0.0, -8.0))
		"forte_mercenarios":
			_tent(Vector3(-8.5, 0.0, -5.5), 12.0, _mat_cloth)
			_tent(Vector3(-3.6, 0.0, -7.6), -6.0, _mat_cloth)
			_tent(Vector3(8.8, 0.0, -5.0), -22.0, _mat_red)
			_tent(Vector3(-11.5, 0.0, 4.6), 40.0, _mat_cloth)
			_watch_tower(Vector3(13.5, 0.0, 3.8), 5.0, false)
			for p: Vector3 in [Vector3(-5.8, 0.0, 6.6), Vector3(5.5, 0.0, 6.8)]:
				_sprite_prop(PROPS + "prop_barricada.png", p, 1.15, 0.65)
			_bonfire(Vector3(2.6, 0.0, -3.2))
			for p: Vector3 in [Vector3(0.4, 0.0, -5.6), Vector3(6.0, 0.0, 1.6)]:
				_banner(p, 3.0, _mat_red)
		"aldeia_destruida":
			_burnt_house(Vector3(-9.0, 0.0, -5.6), 8.0, true)
			_burnt_house(Vector3(-1.6, 0.0, -7.6), -6.0, false)
			_burnt_house(Vector3(8.0, 0.0, -5.4), -14.0, true)
			_burnt_house(Vector3(-11.5, 0.0, 5.2), 32.0, true)
			_burnt_house(Vector3(11.5, 0.0, 6.0), -28.0, false)
			# Dry well in the square
			_add_cyl(self, Vector3(3.2, 0.42, -0.6), 0.85, 0.92, 0.84, _mat_stone_wall, 10, true)
			_add_cyl(self, Vector3(3.2, 0.86, -0.6), 0.62, 0.62, 0.02, _mat_black, 10)
			_reserve(Vector3(3.2, 0.0, -0.6), 1.4)
			# Stakes left by the Holy See
			for p: Vector3 in [Vector3(-4.6, 0.0, 0.4), Vector3(-3.0, 0.0, -1.2)]:
				_add_cyl(self, p + Vector3(0.0, 1.3, 0.0), 0.09, 0.12, 2.6, _mat_bark, 6, true)
				_add_box(self, p + Vector3(0.0, 2.0, 0.0), Vector3(1.0, 0.12, 0.12), _mat_bark, false)
				_fire(p, 0.7)
				_reserve(p, 0.8)
		"porto_vritanis":
			# Broken quays reaching the sea, columns and a fallen arch
			for spec: Array in [[Vector3(-6.0, 0.0, -9.0), 1.0], [Vector3(10.0, 0.0, -8.0), 1.0]]:
				var p: Vector3 = spec[0]
				_add_box(self, p + Vector3(0.0, 0.02, 0.0), Vector3(6.0, 0.06, 6.0), _mat_cobble, false, Vector3.ZERO, false)
				for c: Vector3 in [Vector3(-2.6, 0, -2.0), Vector3(2.6, 0, -2.0), Vector3(-2.6, 0, 2.0), Vector3(2.6, 0, 2.0)]:
					_ruin_column(p + c, rng.randf_range(0.8, 3.0), _mat_stone_wall)
			_sprite_prop(PROPS + "prop_coluna_ruinas.png", Vector3(-13.0, 0.0, 3.5), 2.5, 1.2)
			_sprite_prop(PROPS + "prop_coluna_ruinas.png", Vector3(12.8, 0.0, 5.5), 2.2, 1.1)
			_pool(Vector3(4.5, 0.0, 7.4), 3.4, 1.9, "mar", "lento")
			_reserve(Vector3(4.5, 0.0, 7.4), 3.0)

func _world_tree(pos: Vector3) -> void:
	# Trunk: stacked, twisted and tapering segments
	var y := 0.0
	var r := 1.75
	for i in 12:
		var h := 0.72
		var a := float(i) * 0.62
		var off := Vector3(cos(a), 0.0, sin(a)) * 0.30
		_add_cyl(self, pos + off + Vector3(0.0, y + h * 0.5, 0.0), r * 0.90, r, h + 0.10, _mat_bark, 9, false, Vector3(sin(a) * 6.0, float(i) * 24.0, -cos(a) * 6.0))
		for k in 2:
			var b := a + PI * float(k)
			_add_box(self, pos + Vector3(cos(b) * r * 0.95, y + h * 0.5, sin(b) * r * 0.95), Vector3(0.34, h * 1.35, 0.34), _mat_wood_dark, false, Vector3(22.0 * sin(b), rad_to_deg(-b), 22.0 * cos(b)))
		y += h
		r *= 0.91
	# Spiralling branches
	for i in 17:
		var a := float(i) * 2.39996
		var n := _node("GalhoEspiral", pos + Vector3(0.0, 4.2 + float(i) * 0.28, 0.0), rad_to_deg(a))
		var l := 3.9 - float(i) * 0.10
		_add_cyl(n, Vector3(l * 0.42, 0.55, 0.0), 0.14, 0.34, l, _mat_bark, 6, false, Vector3(0.0, 0.0, -62.0))
		_add_cyl(n, Vector3(l * 0.98, 1.45, 0.25), 0.06, 0.14, l * 0.55, _mat_bark, 5, false, Vector3(20.0, 0.0, -34.0))
		_add_cyl(n, Vector3(l * 0.92, 1.05, -0.45), 0.04, 0.11, l * 0.45, _mat_bark, 5, false, Vector3(-40.0, 0.0, -58.0))
	# Roots with subtle astral ember glow underneath (organic fissures, not neon light tubes)
	var ember := _emissive(Color(0.76, 0.16, 0.10), 1.15)
	_blob_feathered(pos, 4.4, 3.8, _tile_path("cinzas_batalha"), Color(0.48, 0.34, 0.32), 0.26, 0.022, 18.0, 0.0, 0.46)
	for i in 9:
		var a := TAU * float(i) / 9.0 + 0.2
		var n := _node("Raiz", pos, rad_to_deg(a))
		_add_cyl(n, Vector3(2.4, 0.22, 0.0), 0.09, 0.46, 3.2, _mat_bark, 6, false, Vector3(0.0, 0.0, -81.0))
		if i % 2 == 0:
			_add_box(n, Vector3(1.85, 0.024, 0.28), Vector3(1.3, 0.015, 0.08), ember, false, Vector3(0, 14, 0), false)
	_particles(pos + Vector3(0.0, 0.4, 0.0), 28, Vector3(2.6, 0.2, 2.2), Color(0.95, 0.30, 0.14), 0.06, Vector3(0.0, 0.9, 0.0), 2.4, 2.0)
	_add_flicker_light(self, pos + Vector3(0.0, 1.0, 2.6), Color(0.98, 0.26, 0.14), 2.8, 8.5, false, 1.0)
	_add_flicker_light(self, pos + Vector3(-2.6, 0.9, 1.0), Color(0.98, 0.26, 0.14), 1.8, 6.0, false, 3.0)
	_solid_cyl(pos, 1.95)
	_reserve(pos, 4.2)

func _plank_bridge(pos: Vector3, length: float) -> void:
	var n := int(length / 0.42)
	for i in n:
		_add_box(self, pos + Vector3(-length * 0.5 + (float(i) + 0.5) * 0.42, 0.075, 0.0), Vector3(0.36, 0.06, 1.7), _mat_wood_warm, false, Vector3(0, rng.randf_range(-4, 4), 0), false)
	for side: float in [-0.9, 0.9]:
		for i in 5:
			_add_cyl(self, pos + Vector3(-length * 0.5 + float(i) * length / 4.0, 0.35, side), 0.06, 0.08, 0.8, _mat_wood_dark, 6)

func _giant_ribs(at: Vector3) -> void:
	var pos := _nudge(at, 2.4)
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var s := 1.0 - absf(float(i) - 2.0) * 0.13
			_add_cyl(self, pos + Vector3(float(i) * 0.75 - 1.5, 0.75 * s, side * 0.75), 0.04, 0.10, 1.7 * s, _mat_bone, 6, false, Vector3(side * -24.0, 0, 0))
	_add_box(self, pos + Vector3(2.6, 0.4, 0.0), Vector3(1.0, 0.7, 0.85), _mat_bone, false, Vector3(0, 12, -8))
	for side: float in [-0.5, 0.5]:
		_add_cyl(self, pos + Vector3(2.5, 0.95, side), 0.02, 0.10, 0.9, _mat_bone, 6, false, Vector3(side * 50.0, 0, 25))
	_solid_cyl(pos, 1.5)
	_reserve(pos, 2.6)

# ------------------------------------------------------------------ dungeon rooms

func _theme() -> String:
	return String(stage["theme"])

func _build_room_shell() -> void:
	var th := _theme()
	if th == "eclipse":
		_shell_eclipse()
		return
	var wall_h := 3.6
	var seg := 2.1
	var rough := th in ["caverna", "mina", "apostolos"]
	var x := -half.x - 1.0
	while x <= half.x + 1.0:
		var h := wall_h + (rng.randf_range(-0.6, 1.1) if rough else 0.0)
		var rot := Vector3(0, rng.randf_range(-8, 8), 0) if rough else Vector3.ZERO
		_add_box(self, Vector3(x, h * 0.5, -half.y - 1.0 + (rng.randf_range(-0.2, 0.25) if rough else 0.0)), Vector3(seg + (0.5 if rough else 0.02), h, 1.6), _mat_wall, false, rot)
		if not rough:
			_add_box(self, Vector3(x, 0.22, -half.y - 0.16), Vector3(seg + 0.02, 0.44, 0.22), _mat_stone_dark, false)
			_add_box(self, Vector3(x, wall_h + 0.1, -half.y - 0.95), Vector3(seg + 0.02, 0.22, 1.8), _mat_stone_dark, false)
		# Low south lip keeps the camera unobstructed
		if absf(x) > 2.2:
			if rough:
				_rock(Vector3(x, 0.0, half.y + 0.7), rng.randf_range(0.35, 0.6), false, _mat_wall)
			else:
				_add_box(self, Vector3(x, 0.25, half.y + 0.5), Vector3(seg + 0.02, 0.5, 0.6), _mat_wall, false)
		x += seg
	var z := -half.y
	while z <= half.y + 0.5:
		for side: float in [-1.0, 1.0]:
			var h := (wall_h if z < half.y * 0.35 else wall_h * 0.5) + (rng.randf_range(-0.5, 0.6) if rough else 0.0)
			_add_box(self, Vector3(side * (half.x + 1.0), h * 0.5, z), Vector3(1.6, h, seg + (0.5 if rough else 0.02)), _mat_wall, false, Vector3(0, rng.randf_range(-8, 8), 0) if rough else Vector3.ZERO)
			if not rough:
				_add_box(self, Vector3(side * (half.x + 0.95), h + 0.1, z), Vector3(1.8, 0.22, seg + 0.02), _mat_stone_dark, false)
		z += seg
	# Darkness beyond the walls
	_add_box(self, Vector3(0.0, 2.0, -half.y - 4.0), Vector3(half.x * 2.0 + 20.0, 8.0, 4.4), _mat_black, false, Vector3.ZERO, false)
	for side: float in [-1.0, 1.0]:
		_add_box(self, Vector3(side * (half.x + 8.0), 0.9, 0.0), Vector3(12.4, 2.0, half.y * 2.0 + 24.0), _mat_black, false, Vector3.ZERO, false)
	_add_box(self, Vector3(0.0, -0.1, half.y + 7.0), Vector3(half.x * 2.0 + 6.0, 0.5, 12.2), _mat_black, false, Vector3.ZERO, false)

func _shell_eclipse() -> void:
	_pool(Vector3(0.0, 0.0, -half.y - 8.6), half.x + 16.0, 8.4, "sangue", "", false, 0.03)
	for side: float in [-1.0, 1.0]:
		var z := -half.y
		while z <= half.y + 1.0:
			_rock(Vector3(side * (half.x + 1.2), 0.0, z), rng.randf_range(0.7, 1.5), false)
			z += 1.8
	var x := -half.x
	while x <= half.x:
		if absf(x) > 2.2:
			_rock(Vector3(x, 0.0, half.y + 0.8), rng.randf_range(0.3, 0.55), false)
		x += 1.9
	# The Eclipse itself framed low over the red sea horizon
	var sun := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.15
	sm.height = 4.3
	sun.mesh = sm
	sun.material_override = _mat_black
	sun.position = Vector3(4.2, 2.7, -half.y - 8.8)
	sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sun)
	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.12
	tm.outer_radius = 2.48
	halo.mesh = tm
	halo.material_override = _emissive(Color(1.0, 0.24, 0.14), 2.6)
	halo.position = sun.position
	halo.rotation_degrees.x = 54.0
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

func _build_doors(run: DungeonRun, gate_from: String) -> void:
	# Way out (south): sculpted low exit threshold back to where the player came from
	var exit := StageInteractable.new()
	exit.setup("portao", "Saída: %s" % StageDb.stage_name(gate_from), "Abandonar a dungeon (%s)" % StageDb.stage_name(gate_from), {"target": gate_from})
	exit.position = Vector3(0.0, 0.0, half.y + 0.55)
	exit.label_height = 0.85
	add_child(exit)
	gates.append(exit)
	_add_box(exit, Vector3(0.0, 0.04, -0.05), Vector3(3.1, 0.08, 0.95), _mat_stone_dark, false, Vector3.ZERO, false)
	for gx: float in [-1.55, 1.55]:
		_add_box(exit, Vector3(gx, 0.12, 0.0), Vector3(0.92, 0.24, 0.92), _mat_stone_dark, true)
		_add_box(exit, Vector3(gx, 0.48, 0.0), Vector3(0.62, 0.56, 0.62), _mat_stone_wall, true)
		_add_box(exit, Vector3(gx, 0.80, 0.0), Vector3(0.76, 0.10, 0.76), _mat_stone_dark, false)
		_add_box(exit, Vector3(gx, 0.90, 0.0), Vector3(0.18, 0.13, 0.18), _emissive(Color(0.92, 0.56, 0.18), 0.82), false, Vector3.ZERO, false)

	if run.current == "chefe":
		# After the boss every road of the map opens from here
		var targets := StageDb.neighbours(stage_id)
		for i in targets.size():
			var p := Vector3((float(i) - float(targets.size() - 1) * 0.5) * 6.4, 0.0, -half.y + 0.35)
			var g := _door_arch(p, Color(1.0, 0.78, 0.44))
			g.setup("portao", StageDb.stage_name(targets[i]), "Seguir para %s" % StageDb.stage_name(targets[i]), {"target": targets[i]})
			gates.append(g)
		return

	var choices := run.next_choices()
	for i in choices.size():
		var room: String = choices[i]
		var info: Dictionary = DungeonRun.ROOMS[room]
		var p := Vector3((float(i) - float(choices.size() - 1) * 0.5) * 4.4, 0.0, -half.y + 0.35)
		var d := _door_arch(p, info["color"])
		d.setup("porta", String(info["name"]), "%s — %s" % [info["name"], info["desc"]], {"room": room})
		d.label_color = (info["color"] as Color).lerp(Color.WHITE, 0.75)
		d.locked_text = "Porta selada: %s" % info["name"]
		doors.append(d)

func _door_arch(pos: Vector3, col: Color) -> StageInteractable:
	var it := StageInteractable.new()
	it.position = pos
	it.label_height = 1.5 # inside the arch: above it the HUD would hide the name
	add_child(it)
	_add_box(it, Vector3(0.0, 1.25, -0.12), Vector3(1.9, 2.5, 0.24), _mat_black, false, Vector3.ZERO, false)
	for gx: float in [-1.15, 1.15]:
		_add_box(it, Vector3(gx, 1.3, 0.0), Vector3(0.5, 2.6, 0.62), _mat_stone_dark, true)
	_add_box(it, Vector3(0.0, 2.78, 0.0), Vector3(3.1, 0.42, 0.72), _mat_stone_dark, false)
	_add_box(it, Vector3(0.0, 2.80, 0.32), Vector3(0.42, 0.50, 0.16), _emissive(col, 0.92), false, Vector3.ZERO, false)
	# Sealed: iron bars. Open: recessed dark archway with colored rune threshold, braziers & subtle mist
	var bars := Node3D.new()
	it.add_child(bars)
	for i in 5:
		_add_box(bars, Vector3(-0.72 + 0.36 * float(i), 1.25, 0.08), Vector3(0.09, 2.5, 0.09), _mat_iron, false)
	for y: float in [0.7, 1.8]:
		_add_box(bars, Vector3(0.0, y, 0.08), Vector3(1.8, 0.09, 0.11), _mat_iron, false)
	it.closed_visuals.append(bars)
	var glow := Node3D.new()
	it.add_child(glow)
	# Deep shadowy portal interior with delicate colored aura (never a flat bright slab)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.32)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.14
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_box(glow, Vector3(0.0, 1.25, 0.02), Vector3(1.76, 2.40, 0.02), m, false, Vector3.ZERO, false)
	# Glowing floor threshold rune bar & flanking colored arch gems
	_add_box(glow, Vector3(0.0, 0.03, 0.42), Vector3(1.86, 0.04, 0.18), _emissive(col, 0.90), false, Vector3.ZERO, false)
	for gx: float in [-1.15, 1.15]:
		_add_box(glow, Vector3(gx, 2.15, 0.35), Vector3(0.18, 0.24, 0.16), _emissive(col, 0.95), false, Vector3.ZERO, false)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 2.0
	light.omni_range = 5.0
	light.position = Vector3(0.0, 1.4, 1.3)
	glow.add_child(light)
	it.open_visuals.append(glow)
	_reserve(pos + Vector3(0.0, 0.0, 1.0), 2.0)
	return it

func _build_room_content(room: String) -> void:
	var tier := int(stage["tier"])
	match room:
		"tesouro":
			_add_chest(Vector3(-2.2, 0.0, -1.5), "Baú Amaldiçoado", 50 + 25 * tier)
			_add_chest(Vector3(2.2, 0.0, -1.5), "Baú do Saqueador", 40 + 20 * tier)
		"descanso":
			_bonfire(Vector3(0.0, 0.0, -0.8))
		"santuario":
			_add_box(self, Vector3(0.0, 0.08, -1.2), Vector3(3.6, 0.16, 2.8), _mat_stone_dark, false)
			_sprite_prop(PROPS + "prop_altar.png", Vector3(0.0, 0.14, -1.2), 2.1, 1.0)
			_add_flicker_light(self, Vector3(0.0, 1.8, 0.2), Color(0.90, 0.16, 0.22), 3.0, 7.5, false, 2.0)
			var it := StageInteractable.new()
			it.setup("altar", "Santuário Profano", "Ofertar 25%% da Vida e 20 de Sanidade (+%d ATK nesta dungeon)" % (6 + 2 * tier))
			it.position = Vector3(0.0, 0.0, -0.9)
			it.label_height = 2.7
			it.label_color = Color(0.86, 0.56, 1.0)
			add_child(it)
		"chefe":
			if _theme() != "apostolos":
				for p: Vector3 in [Vector3(-half.x + 1.8, 0, half.y - 2.2), Vector3(half.x - 1.8, 0, half.y - 2.2), Vector3(-half.x + 1.8, 0, -half.y + 3.4), Vector3(half.x - 1.8, 0, -half.y + 3.4)]:
					_theme_pillar(p)

func _build_room_obstacles() -> void:
	# Four mirrored layouts keep rooms readable while still feeling different
	var spots: Array[Vector3] = []
	match rng.randi_range(0, 3):
		0:
			spots = [Vector3(5.6, 0, -2.6), Vector3(5.6, 0, 2.6)]
		1:
			spots = [Vector3(4.2, 0, 0.0), Vector3(8.6, 0, 3.4)]
		2:
			spots = [Vector3(7.4, 0, -0.4), Vector3(3.8, 0, 3.6)]
		3:
			spots = [Vector3(8.6, 0, -2.8), Vector3(5.4, 0, 1.0), Vector3(8.8, 0, 4.2)]
	for s in spots:
		for side: float in [-1.0, 1.0]:
			var p := Vector3(s.x * side, 0.0, s.z)
			if _is_free(p, 0.8):
				_theme_pillar(p)

func _theme_pillar(p: Vector3) -> void:
	match _theme():
		"caverna":
			var h := rng.randf_range(1.6, 3.0)
			_add_cyl(self, p + Vector3(0.0, h * 0.5, 0.0), 0.08, 0.72, h, _mat_wall, 7, true)
			_add_cyl(self, p + Vector3(0.75, h * 0.22, 0.35), 0.04, 0.34, h * 0.5, _mat_wall, 6)
		"templo":
			_ruin_column(p, rng.randf_range(1.0, 3.2), _mat_wall)
		"mina":
			for sx: float in [-0.75, 0.75]:
				_add_box(self, p + Vector3(sx, 1.3, 0.0), Vector3(0.26, 2.6, 0.26), _mat_bark, true)
			_add_box(self, p + Vector3(0.0, 2.68, 0.0), Vector3(2.1, 0.26, 0.30), _mat_bark, false)
			_add_iron_lantern(self, p + Vector3(0.0, 2.30, 0.10), stage["torch"], 2.2, 6.5, p.x)
		"torre":
			_add_box(self, p + Vector3(0.0, 1.5, 0.0), Vector3(0.95, 3.0, 0.95), _mat_wall, true)
			_add_box(self, p + Vector3(0.0, 0.15, 0.0), Vector3(1.25, 0.30, 1.25), _mat_stone_dark, false)
			for y: float in [1.0, 1.35, 1.7]:
				_add_box(self, p + Vector3(0.0, y, 0.50), Vector3(0.10, 0.22, 0.06), _mat_iron, false)
		"castelo":
			_add_cyl(self, p + Vector3(0.0, 1.6, 0.0), 0.42, 0.46, 3.2, _mat_wall, 12, true)
			_add_box(self, p + Vector3(0.0, 0.14, 0.0), Vector3(1.2, 0.28, 1.2), _mat_stone_dark, false)
			_add_box(self, p + Vector3(0.0, 3.25, 0.0), Vector3(1.15, 0.24, 1.15), _mat_stone_dark, false)
			_add_box(self, p + Vector3(0.0, 1.9, 0.48), Vector3(0.62, 1.7, 0.04), _mat_red, false)
		"eclipse":
			_add_box(self, p + Vector3(0.0, 1.35, 0.0), Vector3(0.72, 2.7, 0.52), _mat_stone_dark, true, Vector3(0, rng.randf_range(-16, 16), rng.randf_range(-6, 6)))
			for y: float in [0.8, 1.25, 1.75]:
				_add_box(self, p + Vector3(rng.randf_range(-0.08, 0.08), y, 0.30), Vector3(0.26, 0.10, 0.05), _emissive(Color(1.0, 0.12, 0.14), 2.2), false, Vector3(0, 0, rng.randf_range(-40, 40)), false)
		"apostolos":
			for i in 4:
				var a := TAU * float(i) / 4.0 + rng.randf()
				var h := rng.randf_range(1.4, 2.8)
				_add_cyl(self, p + Vector3(cos(a) * 0.35, h * 0.45, sin(a) * 0.35), 0.02, 0.28, h, _mat_bone if i == 0 else _mat_wall, 6, i == 0, Vector3(sin(a) * 20.0, 0.0, -cos(a) * 20.0))
	_reserve(p, 1.2)

func _build_room_details() -> void:
	var torch: Color = stage["torch"]
	var boss := half.x > ROOM_HALF.x
	# Corner braziers light every room
	for p: Vector3 in [Vector3(-half.x + 1.0, 0, -half.y + 1.1), Vector3(half.x - 1.0, 0, -half.y + 1.1), Vector3(-half.x + 1.0, 0, half.y - 1.3), Vector3(half.x - 1.0, 0, half.y - 1.3)]:
		_torch_post(p, torch)
	match _theme():
		"caverna":
			for i in 5:
				var p := _find_spot(0.6, 1.0)
				if p != Vector3.INF:
					var col := Color(0.24, 0.52, 0.86) if rng.randf() < 0.7 else Color(0.58, 0.34, 0.86)
					_rock(p, 0.24, false, _mat_wall)
					for k in 3:
						_add_cyl(self, p + Vector3(rng.randf_range(-0.18, 0.18), 0.30, rng.randf_range(-0.18, 0.18)), 0.01, 0.09, rng.randf_range(0.35, 0.68), _emissive(col, 0.80), 5, false, Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)))
					if i < 2:
						_add_flicker_light(self, p + Vector3(0.0, 0.65, 0.2), col, 1.1, 4.2, false, float(i) * 2.0)
			_scatter_small(4)
		"templo":
			if boss or rng.randf() < 0.5:
				_place_sprite(PROPS + "prop_estatua_demoniaca.png", 2.5, 0.9)
			_place_sprite(PROPS + "prop_coluna_ruinas.png", 1.9, 0.9)
			for i in 4:
				var p := _find_spot(0.5)
				if p != Vector3.INF:
					_rock(p, rng.randf_range(0.2, 0.4), false, _mat_wall)
		"mina":
			var rz := rng.randf_range(-1.6, 1.6)
			for i in int(half.x * 2.0 / 0.8):
				_add_box(self, Vector3(-half.x + 0.4 + float(i) * 0.8, 0.02, rz), Vector3(0.24, 0.05, 1.5), _mat_wood_dark, false, Vector3.ZERO, false)
			for s: float in [-0.5, 0.5]:
				_add_box(self, Vector3(0.0, 0.08, rz + s), Vector3(half.x * 2.0, 0.07, 0.08), _mat_iron, false, Vector3.ZERO, false)
			var cp := _find_spot(1.2)
			if cp != Vector3.INF:
				_add_cart(cp)
			for i in 5:
				var p := _find_spot(0.6)
				if p != Vector3.INF:
					_rock(p, rng.randf_range(0.25, 0.5), false, _mat_iron if rng.randf() < 0.5 else _mat_wall)
			_scatter_small(2)
		"torre":
			# Extra north wall violet sconces so gothic architecture and doors stay readable
			for sx: float in [-half.x * 0.52, half.x * 0.52]:
				_add_iron_lantern(self, Vector3(sx, 2.2, -half.y + 0.12), torch, 2.0, 7.5, sx)
			for i in 3:
				var p := _find_spot(0.9)
				if p != Vector3.INF:
					_cage(p)
			_scatter_small(5)
		"castelo":
			var carpet_len := (half.y - 0.55) * 2.0
			_add_box(self, Vector3(0.0, 0.012, 0.0), Vector3(2.9, 0.016, carpet_len), _mat_patch, false, Vector3.ZERO, false)
			for gx: float in [-1.48, 1.48]:
				_add_box(self, Vector3(gx, 0.015, 0.0), Vector3(0.10, 0.018, carpet_len), _mat_gold_trim, false, Vector3.ZERO, false)
			for gz: float in [-carpet_len * 0.5, carpet_len * 0.5]:
				_add_box(self, Vector3(0.0, 0.015, gz), Vector3(3.06, 0.018, 0.12), _mat_gold_trim, false, Vector3.ZERO, false)
			for side: float in [-1.0, 1.0]:
				_banner(Vector3(side * (half.x - 2.6), 0.0, -half.y + 0.5), 3.1, _mat_red)
			for i in 4:
				var p := _find_spot(0.6)
				if p != Vector3.INF:
					_rock(p, rng.randf_range(0.2, 0.45), false, _mat_wall)
			_scatter_small(2)
		"eclipse":
			_scatter_small(7)
			_pool(Vector3(-half.x + 3.2, 0.0, 0.2), 1.7, 1.2, "sangue", "lento")
		"apostolos":
			for spec: Array in [[Vector3(-half.x + 3.6, 0, 0.8), 2.2, 1.5], [Vector3(half.x - 3.6, 0, 0.8), 2.2, 1.5]]:
				_pool(spec[0], spec[1], spec[2], "lava", "queima")
				_reserve(spec[0], float(spec[1]))
				_add_flicker_light(self, spec[0] + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.36, 0.08), 2.6, 6.5, false, rng.randf() * 4.0)
			_scatter_small(5)

func _cage(p: Vector3) -> void:
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			_add_box(self, p + Vector3(x, 0.85, z), Vector3(0.06, 1.7, 0.06), _mat_iron, false)
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.5, 0.5]:
			_add_box(self, p + Vector3(x, 0.85, z), Vector3(0.06, 1.7, 0.06), _mat_iron, false)
	for y: float in [0.05, 1.7]:
		_add_box(self, p + Vector3(0.0, y, 0.0), Vector3(1.12, 0.09, 1.12), _mat_iron, false)
	_bones(p)
	_solid_cyl(p, 0.65)
	_reserve(p, 1.1)

# ------------------------------------------------------------------ limits and weather

func _build_walls_collision() -> void:
	_add_invisible_wall(self, Vector3(-half.x - 0.5, 2.0, 0.0), Vector3(1.0, 6.0, half.y * 2.0 + 4.0))
	_add_invisible_wall(self, Vector3(half.x + 0.5, 2.0, 0.0), Vector3(1.0, 6.0, half.y * 2.0 + 4.0))
	_add_invisible_wall(self, Vector3(0.0, 2.0, -half.y - 0.5), Vector3(half.x * 2.0 + 4.0, 6.0, 1.0))
	_add_invisible_wall(self, Vector3(0.0, 2.0, half.y + 0.5), Vector3(half.x * 2.0 + 4.0, 6.0, 1.0))

func _build_weather() -> void:
	var box := Vector3(half.x + 3.0, 3.0, half.y + 3.0)
	var c := Vector3(0.0, 3.5, 0.0)
	var k := 1.0 if half == OPEN_HALF else 0.45
	match String(stage.get("weather", "")):
		"neve":
			_particles(c + Vector3(6.0, 2.0, 0.0), 320, box, Color(0.94, 0.97, 1.0), 0.07, Vector3(-3.4, -1.9, 0.8), 3.0)
		"cinzas":
			_particles(c, int(90.0 * k), box, Color(0.56, 0.53, 0.52), 0.05, Vector3(0.4, -0.5, 0.1), 6.0)
		"brasas":
			_particles(Vector3(0.0, 1.8, 0.0), int(90.0 * k), box * Vector3(1.0, 0.6, 1.0), Color(1.0, 0.42, 0.12), 0.05, Vector3(0.5, 0.8, 0.0), 4.0, 2.6)
		"vagalumes":
			_particles(Vector3(0.0, 1.3, 0.0), int(70.0 * k), box * Vector3(1.0, 0.35, 1.0), Color(0.70, 0.95, 0.62), 0.05, Vector3(0.15, 0.22, 0.1), 5.0, 2.4)
		"chuva":
			var p := _particles(c + Vector3(0.0, 3.0, 0.0), 420, box, Color(0.66, 0.76, 0.84, 0.5), 0.03, Vector3(-1.2, -15.0, 0.0), 0.75)
			(p.mesh as BoxMesh).size = Vector3(0.025, 0.55, 0.025)
			p.spread = 2.0
		"poeira":
			_particles(Vector3(0.0, 1.8, 0.0), int(70.0 * k), box * Vector3(1.0, 0.6, 1.0), Color(0.80, 0.72, 0.58, 0.4), 0.045, Vector3(0.25, 0.06, 0.05), 6.0)
		"nevoa":
			_particles(Vector3(0.0, 0.5, 0.0), int(46.0 * k), box * Vector3(1.0, 0.1, 1.0), Color(stage["fog"].r * 1.7, stage["fog"].g * 1.7, stage["fog"].b * 1.7, 0.10), 1.5, Vector3(0.35, 0.02, 0.05), 8.0)
