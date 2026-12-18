extends Node3D
class_name ValleyBuilder

const RIVER_X: float = 6.0
const RIVER_HALF_W: float = 3.1
const BRIDGE_Z: float = 1.5
const BRIDGE_HALF_LEN: float = 4.6
const BRIDGE_HALF_W: float = 1.45

var hittable_props: Array[HittableProp3D] = []

var _mat_grass: StandardMaterial3D
var _mat_meadow: StandardMaterial3D
var _mat_dirt: StandardMaterial3D
var _mat_cobble: StandardMaterial3D
var _mat_eclipse: StandardMaterial3D
var _mat_stone_wall: StandardMaterial3D
var _mat_stone_dark: StandardMaterial3D
var _mat_roof_slate: StandardMaterial3D
var _mat_wood_dark: StandardMaterial3D
var _mat_wood_warm: StandardMaterial3D
var _mat_plaster: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_cliff: StandardMaterial3D
var _mat_pine_dark: StandardMaterial3D
var _mat_pine_mid: StandardMaterial3D
var _mat_glow_fire: StandardMaterial3D
var _mat_glow_window: StandardMaterial3D
var _mat_glow_lantern: StandardMaterial3D
var _mat_water: ShaderMaterial
var _mat_waterfall: ShaderMaterial

# Cache of tile textures prepared for 3D triplanar use (keyed by resource path)
var _tile_tex_cache: Dictionary = {}

func build_valley() -> void:
	_init_materials()
	_build_ground_and_paths()
	_build_river_and_banks()
	_build_double_arch_stone_bridge()
	_build_godo_forge_house(Vector3(-5.8, 0.0, -2.2))
	_build_rickert_workshop(Vector3(-0.2, 0.0, -10.8))
	_build_erica_cottage(Vector3(-10.5, 0.0, 8.2))
	_build_elf_cave(Vector3(-7.0, 0.0, -15.6))
	_build_cliffs_and_forest()
	_build_fences_and_details()
	_build_interactive_props()
	_build_world_boundaries()

func _make_pixel_mat(
	albedo: Color,
	tex_path: String = "",
	uv_scale: Vector3 = Vector3(0.45, 0.45, 0.45),
	roughness: float = 0.92,
	metallic: float = 0.0,
	triplanar: bool = true
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if tex_path != "":
		var tex := _get_tile_texture(tex_path)
		if tex != null:
			# Crisp texels up close, without shimmering/noise on distant or grazing surfaces
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
			m.albedo_texture = tex
			m.uv1_triplanar = triplanar
			m.uv1_world_triplanar = triplanar
			m.uv1_scale = uv_scale
	return m

# Isometric 2:1 diamond tiles (tile_pedras_castelo / tile_chao_eclipse) have transparent corners.
# Un-projecting them into a seamless square texture prevents dark diamond checkerboards on 3D boxes.
func _get_tile_texture(path: String) -> Texture2D:
	if _tile_tex_cache.has(path):
		return _tile_tex_cache[path]
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		_tile_tex_cache[path] = tex
		return tex
	if img.is_compressed():
		img.decompress()
	var result: Texture2D = tex
	if img.get_width() == img.get_height() * 2:
		result = ImageTexture.create_from_image(_iso_diamond_to_square(img))
	elif not img.has_mipmaps():
		img.generate_mipmaps()
		result = ImageTexture.create_from_image(img)
	_tile_tex_cache[path] = result
	return result

func _iso_diamond_to_square(src: Image, out_size: int = 128) -> Image:
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()

	var acc := Color(0, 0, 0, 0)
	var count := 0
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var c := src.get_pixel(x, y)
			if c.a > 0.95:
				acc += c
				count += 1
	var avg := acc / float(maxi(count, 1))
	avg.a = 1.0

	var dst := Image.create(out_size, out_size, false, Image.FORMAT_RGBA8)
	var margin := 0.025
	var span := 1.0 - margin * 2.0
	for j in range(out_size):
		var v := margin + (float(j) + 0.5) / float(out_size) * span
		for i in range(out_size):
			var u := margin + (float(i) + 0.5) / float(out_size) * span
			var sx := clampi(int(float(w) * 0.5 * (1.0 + u - v)), 0, w - 1)
			var sy := clampi(int(float(h) * 0.5 * (u + v)), 0, h - 1)
			var c := src.get_pixel(sx, sy)
			var o := Color(
				lerpf(avg.r, c.r, c.a),
				lerpf(avg.g, c.g, c.a),
				lerpf(avg.b, c.b, c.a),
				1.0
			)
			dst.set_pixel(i, j, o)
	dst.generate_mipmaps()
	return dst

func _init_materials() -> void:
	_mat_grass = _make_pixel_mat(Color(0.84, 0.88, 0.82), "res://assets/tiles/tile_grama_vale.png", Vector3(0.26, 0.26, 0.26), 0.96)
	_mat_meadow = _make_pixel_mat(Color(0.90, 0.94, 0.88), "res://assets/tiles/tile_prado_fadas.png", Vector3(0.28, 0.28, 0.28), 0.94)
	_mat_dirt = _make_pixel_mat(Color(0.88, 0.84, 0.78), "res://assets/tiles/tile_terra_trilha.png", Vector3(0.32, 0.32, 0.32), 0.95)
	_mat_cobble = _make_pixel_mat(Color(0.90, 0.89, 0.86), "res://assets/tiles/tile_pedras_castelo.png", Vector3(0.48, 0.48, 0.48), 0.88)
	_mat_eclipse = _make_pixel_mat(Color(0.76, 0.74, 0.78), "res://assets/tiles/tile_chao_eclipse.png", Vector3(0.34, 0.34, 0.34), 0.94)

	_mat_stone_wall = _make_pixel_mat(Color(0.72, 0.71, 0.68), "res://assets/tiles/tile_pedras_castelo.png", Vector3(0.55, 0.55, 0.55), 0.90)
	_mat_stone_dark = _make_pixel_mat(Color(0.46, 0.48, 0.50), "res://assets/tiles/tile_pedras_castelo.png", Vector3(0.45, 0.45, 0.45), 0.92)
	_mat_roof_slate = _make_pixel_mat(Color(0.34, 0.39, 0.44), "res://assets/tiles/tile_pedras_castelo.png", Vector3(0.75, 0.75, 0.75), 0.84)
	_mat_wood_dark = _make_pixel_mat(Color(0.31, 0.22, 0.15), "res://assets/tiles/tile_terra_trilha.png", Vector3(0.8, 0.8, 0.8), 0.88)
	_mat_wood_warm = _make_pixel_mat(Color(0.47, 0.34, 0.22), "res://assets/tiles/tile_terra_trilha.png", Vector3(0.7, 0.7, 0.7), 0.85)
	_mat_plaster = _make_pixel_mat(Color(0.68, 0.63, 0.54), "res://assets/tiles/tile_terra_trilha.png", Vector3(0.4, 0.4, 0.4), 0.94)
	_mat_iron = _make_pixel_mat(Color(0.20, 0.22, 0.25), "", Vector3.ONE, 0.48, 0.65, false)
	_mat_cliff = _make_pixel_mat(Color(0.48, 0.49, 0.52), "res://assets/tiles/tile_pedras_castelo.png", Vector3(0.30, 0.30, 0.30), 0.95)
	_mat_pine_dark = _make_pixel_mat(Color(0.20, 0.33, 0.24), "res://assets/tiles/tile_grama_vale.png", Vector3(0.52, 0.52, 0.52), 0.93)
	_mat_pine_mid = _make_pixel_mat(Color(0.27, 0.42, 0.29), "res://assets/tiles/tile_grama_vale.png", Vector3(0.52, 0.52, 0.52), 0.93)

	_mat_glow_fire = StandardMaterial3D.new()
	_mat_glow_fire.albedo_color = Color(1.0, 0.72, 0.30)
	_mat_glow_fire.emission_enabled = true
	_mat_glow_fire.emission = Color(1.0, 0.45, 0.10)
	_mat_glow_fire.emission_energy_multiplier = 3.2

	# Balanced warm cottage window glass so wooden frames & mullions stay crisp under bloom
	_mat_glow_window = StandardMaterial3D.new()
	_mat_glow_window.albedo_color = Color(1.0, 0.78, 0.42)
	_mat_glow_window.emission_enabled = true
	_mat_glow_window.emission = Color(1.0, 0.62, 0.22)
	_mat_glow_window.emission_energy_multiplier = 1.75

	_mat_glow_lantern = StandardMaterial3D.new()
	_mat_glow_lantern.albedo_color = Color(1.0, 0.84, 0.48)
	_mat_glow_lantern.emission_enabled = true
	_mat_glow_lantern.emission = Color(1.0, 0.68, 0.26)
	_mat_glow_lantern.emission_energy_multiplier = 2.1

	var water_shader: Shader = load("res://shaders/river_water.gdshader")
	var base_water_tex: Texture2D = load("res://assets/tiles/tile_agua_rio.png")
	var flow_water_tex: Texture2D = load("res://assets/tiles/tile_agua_corrente.png")

	_mat_water = ShaderMaterial.new()
	_mat_water.shader = water_shader
	_mat_water.set_shader_parameter("water_base_tex", base_water_tex)
	_mat_water.set_shader_parameter("water_flow_tex", flow_water_tex)
	_mat_water.set_shader_parameter("uv_tiles", Vector2(1.6, 12.6))
	_mat_water.set_shader_parameter("texels_per_tile", 56.0)
	_mat_water.set_shader_parameter("flow_speed", 0.22)
	_mat_water.set_shader_parameter("is_waterfall", false)

	_mat_waterfall = ShaderMaterial.new()
	_mat_waterfall.shader = water_shader
	_mat_waterfall.set_shader_parameter("water_base_tex", base_water_tex)
	_mat_waterfall.set_shader_parameter("water_flow_tex", flow_water_tex)
	_mat_waterfall.set_shader_parameter("uv_tiles", Vector2(1.6, 1.4))
	_mat_waterfall.set_shader_parameter("texels_per_tile", 56.0)
	_mat_waterfall.set_shader_parameter("flow_speed", 0.75)
	_mat_waterfall.set_shader_parameter("is_waterfall", true)

func _add_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	solid: bool = false,
	rot_deg: Vector3 = Vector3.ZERO,
	cast_shadows: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot_deg
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)
	return mi

func _add_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	segments: int = 8,
	solid: bool = false,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segments
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot_deg
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bot_r)
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)
	return mi

func _add_gable_prism(
	parent: Node3D,
	pos: Vector3,
	depth_z: float,
	rise_y: float,
	width_x: float,
	mat: Material
) -> MeshInstance3D:
	# PrismMesh rotated 90 deg around Y fills the triangular gable attic cleanly under pitched roofs
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.left_to_right = 0.5
	pm.size = Vector3(depth_z, rise_y, width_x)
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _add_framed_window(
	parent: Node3D,
	pos: Vector3,
	w: float,
	h: float
) -> void:
	# Consistent dark-fantasy framed cottage window (recessed warm glass + dark wood frame, sill & mullions)
	_add_box(parent, pos, Vector3(w, h, 0.08), _mat_glow_window, false, Vector3.ZERO, false)
	var zf := pos.z + 0.055
	var ft := 0.08
	# Top lintel & projecting sill
	_add_box(parent, Vector3(pos.x, pos.y + h * 0.5 + ft * 0.4, zf), Vector3(w + ft * 2.4, ft * 1.1, 0.11), _mat_wood_dark, false)
	_add_box(parent, Vector3(pos.x, pos.y - h * 0.5 - ft * 0.45, zf + 0.03), Vector3(w + ft * 3.0, ft * 1.25, 0.16), _mat_wood_dark, false)
	# Side jambs
	_add_box(parent, Vector3(pos.x - w * 0.5 - ft * 0.4, pos.y, zf), Vector3(ft, h + ft * 0.8, 0.10), _mat_wood_dark, false)
	_add_box(parent, Vector3(pos.x + w * 0.5 + ft * 0.4, pos.y, zf), Vector3(ft, h + ft * 0.8, 0.10), _mat_wood_dark, false)
	# Cross mullions
	_add_box(parent, Vector3(pos.x, pos.y, zf), Vector3(w + 0.02, 0.075, 0.08), _mat_wood_dark, false)
	_add_box(parent, Vector3(pos.x, pos.y, zf), Vector3(0.075, h + 0.02, 0.08), _mat_wood_dark, false)

func _add_iron_lantern(
	parent: Node3D,
	pos: Vector3,
	light_col: Color,
	energy: float,
	light_range: float,
	phase: float,
	shadows: bool = false,
	light_offset: Vector3 = Vector3(0.0, -0.05, 0.12)
) -> void:
	# Forged-iron medieval lantern housing (cap, finial, base, cage posts & recessed warm glass)
	_add_box(parent, pos, Vector3(0.18, 0.24, 0.18), _mat_glow_lantern, false, Vector3.ZERO, false)
	_add_box(parent, pos + Vector3(0.0, 0.145, 0.0), Vector3(0.28, 0.06, 0.28), _mat_iron, false)
	_add_box(parent, pos + Vector3(0.0, 0.195, 0.0), Vector3(0.14, 0.06, 0.14), _mat_iron, false)
	_add_box(parent, pos + Vector3(0.0, -0.14, 0.0), Vector3(0.24, 0.05, 0.24), _mat_iron, false)
	for cx in [-0.095, 0.095]:
		for cz in [-0.095, 0.095]:
			_add_box(parent, pos + Vector3(cx, 0.0, cz), Vector3(0.03, 0.25, 0.03), _mat_iron, false, Vector3.ZERO, false)
	_add_flicker_light(parent, pos + light_offset, light_col, energy, light_range, shadows, phase)

func _add_flicker_light(
	parent: Node3D,
	pos: Vector3,
	color: Color,
	energy: float,
	light_range: float,
	shadows: bool = false,
	phase: float = 0.0
) -> FlickerLight:
	var light := FlickerLight.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.base_energy = energy
	light.flicker_amp = energy * 0.10
	light.flicker_speed = 4.8 + fmod(absf(phase) * 1.3, 2.2)
	light.phase = phase
	light.omni_range = light_range
	light.omni_attenuation = 1.35
	light.shadow_enabled = shadows
	light.shadow_bias = 0.06
	parent.add_child(light)
	return light

func _build_ground_and_paths() -> void:
	var ground := Node3D.new()
	ground.name = "Ground"
	add_child(ground)

	# West Valley Ground (Safe Zone — left of river X = -28 .. +2.9)
	_add_box(ground, Vector3(-12.55, -0.5, 0.0), Vector3(30.9, 1.0, 52.0), _mat_grass, true)
	# East Midland Ground (Hostile Road — right of river X = +9.1 .. +30)
	_add_box(ground, Vector3(19.55, -0.5, 0.0), Vector3(20.9, 1.0, 52.0), _mat_eclipse, true)

	# Flat ground overlay patches NEVER cast shadows (prevents sharp rectangular slab shadows!)
	_add_box(ground, Vector3(-10.5, 0.008, 8.6), Vector3(11.4, 0.016, 9.4), _mat_meadow, false, Vector3.ZERO, false)
	_add_box(ground, Vector3(-7.0, 0.008, -12.6), Vector3(9.8, 0.016, 7.8), _mat_meadow, false, Vector3.ZERO, false)

	# Main dirt roads (West Valley -> Forge Courtyard -> Bridge -> East Midland Exit)
	_add_box(ground, Vector3(-3.0, 0.014, 1.5), Vector3(12.2, 0.016, 3.1), _mat_dirt, false, Vector3.ZERO, false)
	_add_box(ground, Vector3(15.2, 0.014, 1.5), Vector3(12.2, 0.016, 2.9), _mat_dirt, false, Vector3.ZERO, false)
	# North-South branches to Rickert, Elf Cave, Erica, and Sacrifice Altar
	_add_box(ground, Vector3(-0.2, 0.013, -4.4), Vector3(2.4, 0.016, 10.6), _mat_dirt, false, Vector3.ZERO, false)
	_add_box(ground, Vector3(-7.0, 0.013, -6.8), Vector3(2.4, 0.016, 12.2), _mat_dirt, false, Vector3.ZERO, false)
	_add_box(ground, Vector3(-8.2, 0.013, 5.2), Vector3(2.4, 0.016, 8.2), _mat_dirt, false, Vector3.ZERO, false)
	_add_box(ground, Vector3(16.2, 0.013, -1.6), Vector3(2.2, 0.016, 6.2), _mat_dirt, false, Vector3.ZERO, false)

	# Continuous Cobblestone Forge Courtyard connecting cleanly to the west bridge approach!
	_add_box(ground, Vector3(-2.7, 0.020, 1.15), Vector3(9.6, 0.016, 4.1), _mat_cobble, false, Vector3.ZERO, false)
	# East bridge cobblestone apron
	_add_box(ground, Vector3(10.8, 0.020, 1.5), Vector3(2.4, 0.016, 3.3), _mat_cobble, false, Vector3.ZERO, false)

	# Carved stone dais beneath the Altar of Sacrifice (east side)
	_add_box(ground, Vector3(16.6, 0.06, -4.6), Vector3(2.6, 0.12, 2.4), _mat_stone_dark, false)
	_add_box(ground, Vector3(16.6, 0.14, -4.6), Vector3(2.0, 0.08, 1.8), _mat_stone_wall, false)

	# Subtle curb stones breaking up hard rectangular edges along main dirt roads
	var rng := RandomNumberGenerator.new()
	rng.seed = 771122
	var road_stones: Array[Vector3] = [
		Vector3(-7.7, 0.04, 3.15), Vector3(-5.1, 0.04, 3.25), Vector3(-2.3, 0.04, 3.2),
		Vector3(0.2, 0.04, 3.2), Vector3(12.4, 0.04, 0.0), Vector3(14.5, 0.04, 0.02),
		Vector3(17.9, 0.04, 0.04), Vector3(12.8, 0.04, 2.98), Vector3(17.6, 0.04, 2.95),
		Vector3(15.0, 0.04, -2.5), Vector3(17.35, 0.04, -2.1), Vector3(-1.45, 0.04, -3.5),
		Vector3(1.05, 0.04, -5.2), Vector3(-5.75, 0.04, -8.5), Vector3(-8.25, 0.04, -6.2),
	]
	for p in road_stones:
		var sx := rng.randf_range(0.22, 0.42)
		var sz := rng.randf_range(0.18, 0.34)
		_add_box(
			ground,
			p,
			Vector3(sx, 0.08, sz),
			_mat_stone_dark if rng.randf() < 0.5 else _mat_stone_wall,
			false,
			Vector3(0.0, rng.randf_range(0.0, 85.0), 0.0),
			false
		)

func _build_river_and_banks() -> void:
	var river := Node3D.new()
	river.name = "MountainRiver"
	add_child(river)

	# Sunken stone riverbed beneath the water
	var bed_mat := _make_pixel_mat(Color(0.45, 0.52, 0.56), "res://assets/tiles/tile_agua_rio.png", Vector3(0.42, 0.42, 0.42), 0.92)
	_add_box(river, Vector3(RIVER_X, -1.55, 0.0), Vector3(RIVER_HALF_W * 2.0 + 1.4, 0.5, 52.0), bed_mat, true)

	# Sloped rocky riverbanks framing both sides cleanly flush with the ground edges
	_add_box(river, Vector3(RIVER_X - RIVER_HALF_W - 0.12, -0.58, 0.0), Vector3(0.95, 1.32, 52.0), _mat_cliff, false, Vector3(0.0, 0.0, -14.0))
	_add_box(river, Vector3(RIVER_X + RIVER_HALF_W + 0.12, -0.58, 0.0), Vector3(0.95, 1.32, 52.0), _mat_cliff, false, Vector3(0.0, 0.0, 14.0))

	# Invisible river edge water barriers north & south of the bridge so Guts can only cross on the bridge
	var north_len := 26.0 + (BRIDGE_Z - BRIDGE_HALF_W - 0.15)
	var north_center_z := -26.0 + north_len * 0.5
	var south_start_z := BRIDGE_Z + BRIDGE_HALF_W + 0.15
	var south_len := 26.0 - south_start_z
	var south_center_z := south_start_z + south_len * 0.5

	for bank_x in [RIVER_X - RIVER_HALF_W, RIVER_X + RIVER_HALF_W]:
		_add_invisible_wall(river, Vector3(bank_x, 1.0, north_center_z), Vector3(0.5, 3.0, north_len))
		_add_invisible_wall(river, Vector3(bank_x, 1.0, south_center_z), Vector3(0.5, 3.0, south_len))

	# Animated square-pixel shader water plane
	var water_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(RIVER_HALF_W * 2.0 + 0.4, 52.0)
	pm.subdivide_width = 10
	pm.subdivide_depth = 52
	water_mi.mesh = pm
	water_mi.material_override = _mat_water
	water_mi.position = Vector3(RIVER_X, -0.36, 0.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	river.add_child(water_mi)

	# Rocky cliff backing & flanking boulders behind the northern waterfall (zero empty void!)
	_add_box(river, Vector3(RIVER_X, 1.65, -19.2), Vector3(7.4, 4.4, 2.8), _mat_stone_dark, true)
	_add_box(river, Vector3(RIVER_X, 3.85, -19.4), Vector3(7.6, 0.3, 3.0), _mat_cliff, false)
	_add_box(river, Vector3(RIVER_X - 3.3, 1.9, -17.8), Vector3(1.8, 4.2, 2.2), _mat_cliff, false)
	_add_box(river, Vector3(RIVER_X + 3.3, 1.9, -17.8), Vector3(1.8, 4.2, 2.2), _mat_cliff, false)

	# Northern foaming waterfall cascade with dedicated waterfall shader & splash mist
	var fall_mi := MeshInstance3D.new()
	var fall_quad := PlaneMesh.new()
	fall_quad.orientation = PlaneMesh.FACE_Z
	fall_quad.size = Vector2(5.4, 4.3)
	fall_quad.subdivide_width = 8
	fall_quad.subdivide_depth = 6
	fall_mi.mesh = fall_quad
	fall_mi.material_override = _mat_waterfall
	fall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall_mi.position = Vector3(RIVER_X, 1.48, -17.45)
	fall_mi.rotation_degrees = Vector3(-13.0, 0.0, 0.0)
	river.add_child(fall_mi)

	# Soft rising spray mist at the base of the waterfall
	var mist := CPUParticles3D.new()
	mist.position = Vector3(RIVER_X, -0.22, -16.85)
	mist.amount = 18
	mist.lifetime = 1.4
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(2.4, 0.15, 0.35)
	mist.direction = Vector3(0.0, 1.0, 0.35)
	mist.spread = 32.0
	mist.gravity = Vector3(0.0, -0.35, 0.0)
	mist.initial_velocity_min = 0.55
	mist.initial_velocity_max = 1.05
	var mist_mesh := SphereMesh.new()
	mist_mesh.radius = 0.22
	mist_mesh.height = 0.44
	mist_mesh.radial_segments = 6
	mist_mesh.rings = 4
	var mist_mat := StandardMaterial3D.new()
	mist_mat.vertex_color_use_as_albedo = true
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mesh.material = mist_mat
	mist.mesh = mist_mesh
	var mist_grad := Gradient.new()
	mist_grad.colors = PackedColorArray([Color(0.82, 0.90, 0.94, 0.0), Color(0.84, 0.92, 0.95, 0.38), Color(0.84, 0.92, 0.95, 0.0)])
	mist_grad.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	mist.color_ramp = mist_grad
	river.add_child(mist)

	# Shoreline boulders and mossy stepping rocks along both banks (keeping bridge deck clear!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19890825
	for z_step in range(-14, 16):
		var z := float(z_step) * 1.15 + rng.randf_range(-0.3, 0.3)
		if absf(z - BRIDGE_Z) < 2.7:
			continue
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.72:
				var rx: float = RIVER_X + side * (RIVER_HALF_W - 0.15 + rng.randf_range(-0.35, 0.55))
				var s := rng.randf_range(0.32, 0.78)
				var rock_mat := _mat_stone_dark if rng.randf() < 0.55 else _mat_cliff
				_add_box(
					river,
					Vector3(rx, -0.18 + s * 0.25, z),
					Vector3(s * 1.25, s * 0.68, s * 1.05),
					rock_mat,
					false,
					Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 90), rng.randf_range(-10, 10))
				)

	# Partially submerged river stones for rich depth
	for i in range(14):
		var rz := rng.randf_range(-15.0, 15.0)
		if absf(rz - BRIDGE_Z) < 1.8:
			continue
		var rx := RIVER_X + rng.randf_range(-2.1, 2.1)
		var rs := rng.randf_range(0.35, 0.72)
		_add_box(river, Vector3(rx, -0.52, rz), Vector3(rs * 1.3, rs * 0.55, rs), _mat_stone_dark, false, Vector3(0, rng.randf_range(0, 80), 0))

func _add_invisible_wall(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)

func _build_double_arch_stone_bridge() -> void:
	var bridge := Node3D.new()
	bridge.name = "DoubleArchStoneBridge"
	bridge.position = Vector3(RIVER_X, 0.0, BRIDGE_Z)
	add_child(bridge)

	# 1) Walkable arched cobblestone roadway (5 smooth connected ramp/deck slabs)
	var pts: Array[Vector2] = [
		Vector2(-4.7, 0.00),
		Vector2(-3.0, 0.34),
		Vector2(-1.2, 0.58),
		Vector2(1.2, 0.58),
		Vector2(3.0, 0.34),
		Vector2(4.7, 0.00),
	]
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg_len := a.distance_to(b) + 0.08
		var mid := (a + b) * 0.5
		var angle_rad := atan2(b.y - a.y, b.x - a.x)
		var angle_deg := rad_to_deg(angle_rad)

		# Walkable cobblestone deck slab (solid!)
		_add_box(
			bridge,
			Vector3(mid.x, mid.y - 0.14, 0.0),
			Vector3(seg_len, 0.28, BRIDGE_HALF_W * 2.0),
			_mat_cobble,
			true,
			Vector3(0.0, 0.0, angle_deg)
		)

		# Solid North & South stone parapet walls following the exact arch slope
		for side_z in [-BRIDGE_HALF_W - 0.18, BRIDGE_HALF_W + 0.18]:
			_add_box(
				bridge,
				Vector3(mid.x, mid.y + 0.38, side_z),
				Vector3(seg_len + 0.06, 0.86, 0.38),
				_mat_stone_wall,
				true,
				Vector3(0.0, 0.0, angle_deg)
			)
			# Coping stones along top of parapet
			_add_box(
				bridge,
				Vector3(mid.x, mid.y + 0.83, side_z),
				Vector3(seg_len + 0.08, 0.12, 0.48),
				_mat_stone_dark,
				false,
				Vector3(0.0, 0.0, angle_deg)
			)

	# 2) Carved stone parapet pillars (west end, center crest, east end)
	var pillar_specs: Array[Array] = [
		[-4.45, 0.08],
		[-2.45, 0.42],
		[0.0, 0.58],
		[2.45, 0.42],
		[4.45, 0.08],
	]
	for spec in pillar_specs:
		var px: float = spec[0]
		var py: float = spec[1]
		for side_z in [-BRIDGE_HALF_W - 0.20, BRIDGE_HALF_W + 0.20]:
			_add_box(bridge, Vector3(px, py + 0.48, side_z), Vector3(0.56, 1.08, 0.56), _mat_stone_wall, true)
			_add_box(bridge, Vector3(px, py + 1.06, side_z), Vector3(0.66, 0.14, 0.66), _mat_stone_dark, false)

	# 3) Central cutwater stone pier planted deep in the mountain river + end abutments
	_add_box(bridge, Vector3(0.0, -0.58, 0.0), Vector3(0.95, 1.95, BRIDGE_HALF_W * 2.0 + 0.85), _mat_stone_wall, false)
	_add_box(bridge, Vector3(0.0, -0.62, -BRIDGE_HALF_W - 0.52), Vector3(0.68, 1.85, 0.68), _mat_stone_dark, false, Vector3(0.0, 45.0, 0.0))
	_add_box(bridge, Vector3(0.0, -0.62, BRIDGE_HALF_W + 0.52), Vector3(0.68, 1.85, 0.68), _mat_stone_dark, false, Vector3(0.0, 45.0, 0.0))

	_add_box(bridge, Vector3(-3.65, -0.70, 0.0), Vector3(1.5, 1.55, BRIDGE_HALF_W * 2.0 + 0.72), _mat_stone_dark, false)
	_add_box(bridge, Vector3(3.65, -0.70, 0.0), Vector3(1.5, 1.55, BRIDGE_HALF_W * 2.0 + 0.72), _mat_stone_dark, false)

	# Twin masonry arch spandrel sides under the bridge
	for arch_x in [-1.85, 1.85]:
		for side_z in [-BRIDGE_HALF_W - 0.14, BRIDGE_HALF_W + 0.14]:
			_add_box(bridge, Vector3(arch_x - 1.05, -0.16, side_z), Vector3(0.55, 0.88, 0.34), _mat_stone_dark, false, Vector3(0, 0, -24))
			_add_box(bridge, Vector3(arch_x + 1.05, -0.16, side_z), Vector3(0.55, 0.88, 0.34), _mat_stone_dark, false, Vector3(0, 0, 24))
			_add_box(bridge, Vector3(arch_x, 0.24, side_z), Vector3(1.55, 0.28, 0.34), _mat_stone_dark, false)

	# 4) Forged-iron lanterns mounted on west & east north bridge pillars (hung outward over the river)
	for lx in [-4.45, 4.45]:
		var lz := -BRIDGE_HALF_W - 0.20
		_add_box(bridge, Vector3(lx, 1.72, lz), Vector3(0.11, 1.24, 0.11), _mat_iron, false)
		_add_box(bridge, Vector3(lx, 2.30, lz - 0.22), Vector3(0.10, 0.10, 0.50), _mat_iron, false)
		_add_iron_lantern(bridge, Vector3(lx, 2.02, lz - 0.40), Color(1.0, 0.72, 0.35), 2.5, 8.0, lx, false, Vector3(0.0, -0.05, 0.25))

func _build_godo_forge_house(origin: Vector3) -> void:
	var h := Node3D.new()
	h.name = "CasaForjaGodo"
	h.position = origin
	add_child(h)

	# Raised stone & timber foundation platform
	_add_box(h, Vector3(0.0, 0.14, 0.0), Vector3(7.4, 0.28, 5.2), _mat_stone_wall, true)
	# Open timber forge porch deck on right/east half
	_add_box(h, Vector3(1.65, 0.30, 0.25), Vector3(3.6, 0.12, 4.4), _mat_wood_warm, false)
	# Front wooden steps centered under the porch (clear of Godo!)
	_add_box(h, Vector3(0.95, 0.12, 2.72), Vector3(1.65, 0.18, 0.55), _mat_wood_dark, false)

	# Closed left cottage wing (stone lower walls + timber/plaster upper walls)
	_add_box(h, Vector3(-1.85, 1.35, -0.15), Vector3(3.4, 2.2, 4.5), _mat_stone_wall, true)
	_add_box(h, Vector3(-1.85, 2.65, -0.15), Vector3(3.25, 0.95, 4.35), _mat_plaster, false)
	# Solid gable attic wall closing the cottage wing under the pitched roof!
	_add_gable_prism(h, Vector3(-1.85, 3.62, -0.15), 4.35, 1.18, 3.22, _mat_plaster)
	# Timber corner beams on cottage wing
	for bx in [-3.52, -0.20]:
		for bz in [-2.35, 2.05]:
			_add_box(h, Vector3(bx, 1.72, bz), Vector3(0.24, 3.0, 0.24), _mat_wood_dark, false)

	# Framed warm cottage window on front wall
	_add_framed_window(h, Vector3(-1.85, 1.55, 2.12), 0.96, 0.84)
	_add_flicker_light(h, Vector3(-1.85, 1.55, 2.60), Color(1.0, 0.72, 0.34), 1.6, 5.5, false, 1.1)

	# Open forge porch timber posts + top tie-beams tucked cleanly under roof eaves (zero poke-through!)
	for px in [0.1, 3.35]:
		for pz in [-2.05, 2.05]:
			_add_box(h, Vector3(px, 1.56, pz), Vector3(0.22, 2.64, 0.22), _mat_wood_dark, true)
	_add_box(h, Vector3(1.72, 2.86, 2.05), Vector3(3.45, 0.20, 0.22), _mat_wood_dark, false)
	_add_box(h, Vector3(3.35, 2.86, -0.05), Vector3(0.22, 0.20, 4.15), _mat_wood_dark, false)
	# Solid timber gable fascia closing the east porch triangle cleanly beneath the roof
	_add_gable_prism(h, Vector3(3.35, 3.48, -0.10), 4.05, 1.08, 0.18, _mat_wood_dark)

	# Heavy stone furnace hearth & tall chimney at back-east of the open forge
	_add_box(h, Vector3(2.15, 1.45, -1.45), Vector3(2.1, 2.4, 1.45), _mat_stone_wall, true)
	_add_box(h, Vector3(2.15, 3.85, -1.55), Vector3(1.15, 2.8, 1.15), _mat_stone_dark, false)
	_add_box(h, Vector3(2.15, 5.28, -1.55), Vector3(1.32, 0.18, 1.32), _mat_stone_wall, false)

	# Framed blazing furnace fire mouth (stone arch lintel + side cheeks + iron grate bars)
	_add_box(h, Vector3(2.15, 1.12, -0.70), Vector3(1.10, 0.86, 0.24), _mat_glow_fire, false, Vector3.ZERO, false)
	_add_box(h, Vector3(2.15, 1.62, -0.60), Vector3(1.42, 0.20, 0.36), _mat_stone_dark, false)
	_add_box(h, Vector3(1.52, 1.12, -0.60), Vector3(0.22, 0.92, 0.34), _mat_stone_dark, false)
	_add_box(h, Vector3(2.78, 1.12, -0.60), Vector3(0.22, 0.92, 0.34), _mat_stone_dark, false)
	_add_box(h, Vector3(2.15, 0.62, -0.58), Vector3(1.42, 0.18, 0.45), _mat_stone_dark, false)
	for gx in [1.85, 2.15, 2.45]:
		_add_box(h, Vector3(gx, 0.98, -0.56), Vector3(0.05, 0.56, 0.05), _mat_iron, false, Vector3.ZERO, false)

	# Primary dramatic Forge Hearth OmniLight (casts warm golden shadows across the yard & Guts)
	_add_flicker_light(h, Vector3(2.15, 1.45, 0.20), Color(1.0, 0.58, 0.20), 5.4, 13.5, true, 0.0)

	# Rising glowing forge embers
	var embers := CPUParticles3D.new()
	embers.position = Vector3(2.15, 1.15, -0.50)
	embers.amount = 18
	embers.lifetime = 1.5
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.42, 0.14, 0.14)
	embers.direction = Vector3(0.12, 1.0, 0.18)
	embers.spread = 26.0
	embers.gravity = Vector3(0.0, 0.42, 0.0)
	embers.initial_velocity_min = 0.55
	embers.initial_velocity_max = 1.25
	var em_mesh := BoxMesh.new()
	em_mesh.size = Vector3(0.06, 0.06, 0.06)
	em_mesh.material = _mat_glow_fire
	embers.mesh = em_mesh
	h.add_child(embers)

	# Soft translucent fading chimney smoke puffs (replaces giant blocky cubes!)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(2.15, 5.45, -1.55)
	smoke.amount = 14
	smoke.lifetime = 3.0
	smoke.direction = Vector3(0.22, 1.0, -0.12)
	smoke.spread = 16.0
	smoke.gravity = Vector3(0.10, 0.18, 0.0)
	smoke.initial_velocity_min = 0.40
	smoke.initial_velocity_max = 0.72
	smoke.scale_amount_min = 0.65
	smoke.scale_amount_max = 1.35
	var sm_mesh := SphereMesh.new()
	sm_mesh.radius = 0.16
	sm_mesh.height = 0.32
	sm_mesh.radial_segments = 6
	sm_mesh.rings = 4
	var sm_mat := StandardMaterial3D.new()
	sm_mat.vertex_color_use_as_albedo = true
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mat.roughness = 1.0
	sm_mesh.material = sm_mat
	smoke.mesh = sm_mesh
	var sm_grad := Gradient.new()
	sm_grad.colors = PackedColorArray([Color(0.56, 0.60, 0.65, 0.0), Color(0.52, 0.56, 0.62, 0.28), Color(0.46, 0.50, 0.56, 0.0)])
	sm_grad.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
	smoke.color_ramp = sm_grad
	h.add_child(smoke)

	# Pitched slate-shingle roof spanning the entire house + forge porch
	_add_box(h, Vector3(-0.05, 3.68, -1.28), Vector3(7.9, 0.22, 3.35), _mat_roof_slate, false, Vector3(-28.0, 0.0, 0.0))
	_add_box(h, Vector3(-0.05, 3.68, 1.08), Vector3(7.9, 0.22, 3.35), _mat_roof_slate, false, Vector3(28.0, 0.0, 0.0))
	# Ridge beam
	_add_box(h, Vector3(-0.05, 4.44, -0.10), Vector3(8.1, 0.26, 0.30), _mat_wood_dark, false)

	# 3D Forging Anvil on Tree Stump in the open forge
	_add_cyl(h, Vector3(1.55, 0.66, 0.72), 0.36, 0.42, 0.62, _mat_wood_dark, 8, true)
	_add_box(h, Vector3(1.55, 1.06, 0.72), Vector3(0.86, 0.26, 0.38), _mat_iron, false)
	_add_box(h, Vector3(1.55, 0.92, 0.72), Vector3(0.45, 0.18, 0.30), _mat_iron, false)

	# Weapon rack & wooden barrels/crates decorating the forge yard
	_add_box(h, Vector3(-0.65, 0.72, 2.35), Vector3(1.15, 0.92, 0.22), _mat_wood_warm, true)
	_add_box(h, Vector3(-0.92, 0.85, 2.35), Vector3(0.10, 1.15, 0.06), _mat_iron, false)
	_add_box(h, Vector3(-0.62, 0.88, 2.35), Vector3(0.12, 1.25, 0.06), _mat_iron, false)
	_add_box(h, Vector3(-0.34, 0.82, 2.35), Vector3(0.10, 1.08, 0.06), _mat_iron, false)

	_add_cyl(h, Vector3(3.15, 0.68, 0.35), 0.32, 0.32, 0.78, _mat_wood_warm, 8, true)
	_add_box(h, Vector3(3.25, 0.66, 1.25), Vector3(0.68, 0.68, 0.68), _mat_wood_warm, true)

	# Low stone courtyard knee wall flanking the forge
	_add_box(h, Vector3(4.25, 0.55, -0.55), Vector3(1.6, 1.1, 0.42), _mat_stone_wall, true)
	_add_box(h, Vector3(-3.95, 0.55, 2.45), Vector3(1.4, 1.1, 0.42), _mat_stone_wall, true)

	# Hanging forged-iron porch lantern on bracket mounted to front-east post
	_add_box(h, Vector3(3.52, 2.48, 2.05), Vector3(0.36, 0.08, 0.08), _mat_iron, false)
	_add_iron_lantern(h, Vector3(3.64, 2.24, 2.05), Color(1.0, 0.74, 0.36), 2.1, 7.5, 2.4, false, Vector3(0.12, -0.05, 0.12))

func _build_rickert_workshop(origin: Vector3) -> void:
	var w := Node3D.new()
	w.name = "OficinaRickert"
	w.position = origin
	add_child(w)

	_add_box(w, Vector3(0.0, 0.12, 0.0), Vector3(5.8, 0.24, 4.4), _mat_stone_wall, true)
	_add_box(w, Vector3(0.0, 1.45, -0.25), Vector3(5.2, 2.4, 3.6), _mat_stone_wall, true)
	_add_box(w, Vector3(0.0, 2.48, -0.25), Vector3(5.05, 0.85, 3.45), _mat_plaster, false)
	# Corner timber beams
	for bx in [-2.55, 2.55]:
		for bz in [-2.00, 1.50]:
			_add_box(w, Vector3(bx, 1.52, bz), Vector3(0.22, 2.75, 0.22), _mat_wood_dark, false)
	# Solid gable attic closing both sides under the pitched roof!
	_add_gable_prism(w, Vector3(0.0, 3.36, -0.25), 3.45, 0.94, 5.02, _mat_plaster)

	# Timber awning workbench out front
	_add_box(w, Vector3(-1.35, 0.62, 1.95), Vector3(2.1, 0.14, 0.95), _mat_wood_warm, true)
	_add_box(w, Vector3(-2.3, 1.45, 2.25), Vector3(0.2, 2.5, 0.2), _mat_wood_dark, true)
	_add_box(w, Vector3(-0.3, 1.45, 2.25), Vector3(0.2, 2.5, 0.2), _mat_wood_dark, true)
	_add_box(w, Vector3(-1.3, 2.65, 1.95), Vector3(2.6, 0.16, 1.65), _mat_wood_dark, false, Vector3(14.0, 0.0, 0.0))

	# Pitched slate roof + dark ridge beam
	_add_box(w, Vector3(0.0, 3.44, -1.25), Vector3(6.0, 0.22, 2.75), _mat_roof_slate, false, Vector3(-28.0, 0.0, 0.0))
	_add_box(w, Vector3(0.0, 3.44, 0.75), Vector3(6.0, 0.22, 2.75), _mat_roof_slate, false, Vector3(28.0, 0.0, 0.0))
	_add_box(w, Vector3(0.0, 4.08, -0.25), Vector3(6.15, 0.22, 0.26), _mat_wood_dark, false)

	# Framed cottage window + forged-iron hanging lantern under awning
	_add_framed_window(w, Vector3(1.25, 1.55, 1.58), 0.90, 0.80)
	_add_box(w, Vector3(-2.12, 2.38, 2.25), Vector3(0.32, 0.08, 0.08), _mat_iron, false)
	_add_iron_lantern(w, Vector3(-1.98, 2.14, 2.25), Color(1.0, 0.72, 0.36), 3.1, 9.5, 3.1, true, Vector3(0.2, -0.05, 0.35))

	# Supply crates
	_add_box(w, Vector3(2.95, 0.45, 1.15), Vector3(0.75, 0.75, 0.75), _mat_wood_warm, true)
	_add_cyl(w, Vector3(2.95, 0.55, 0.25), 0.32, 0.32, 0.85, _mat_wood_dark, 8, true)

func _build_erica_cottage(origin: Vector3) -> void:
	var c := Node3D.new()
	c.name = "ChaleErica"
	c.position = origin
	add_child(c)

	_add_box(c, Vector3(0.0, 0.12, 0.0), Vector3(5.2, 0.24, 4.2), _mat_stone_wall, true)
	_add_box(c, Vector3(0.0, 1.38, 0.0), Vector3(4.6, 2.25, 3.6), _mat_plaster, true)
	_add_box(c, Vector3(0.0, 0.65, 0.0), Vector3(4.72, 0.85, 3.72), _mat_stone_wall, false)
	# Corner timber posts
	for bx in [-2.32, 2.32]:
		for bz in [-1.82, 1.82]:
			_add_box(c, Vector3(bx, 1.38, bz), Vector3(0.20, 2.35, 0.20), _mat_wood_dark, false)
	# Solid gable attic closing both sides under the pitched roof!
	_add_gable_prism(c, Vector3(0.0, 3.02, 0.0), 3.60, 1.06, 4.58, _mat_plaster)

	# Chimney
	_add_box(c, Vector3(-1.75, 3.25, -0.9), Vector3(0.85, 3.0, 0.85), _mat_stone_dark, false)
	_add_box(c, Vector3(-1.75, 4.78, -0.9), Vector3(0.98, 0.14, 0.98), _mat_stone_wall, false)

	# Pitched slate roof + dark timber ridge beam
	_add_box(c, Vector3(0.0, 3.16, -1.0), Vector3(5.4, 0.22, 2.65), _mat_roof_slate, false, Vector3(-30.0, 0.0, 0.0))
	_add_box(c, Vector3(0.0, 3.16, 1.0), Vector3(5.4, 0.22, 2.65), _mat_roof_slate, false, Vector3(30.0, 0.0, 0.0))
	_add_box(c, Vector3(0.0, 3.84, 0.0), Vector3(5.55, 0.22, 0.26), _mat_wood_dark, false)

	# Framed warm cottage windows (matching Godo's & Rickert's architectural style!)
	_add_framed_window(c, Vector3(-1.28, 1.52, 1.82), 0.80, 0.74)
	_add_framed_window(c, Vector3(1.28, 1.52, 1.82), 0.80, 0.74)

	# Framed timber front door with stone threshold step & iron ring handle
	_add_box(c, Vector3(0.0, 1.02, 1.84), Vector3(0.84, 1.52, 0.12), _mat_wood_warm, false)
	_add_box(c, Vector3(0.0, 1.82, 1.88), Vector3(1.04, 0.12, 0.14), _mat_wood_dark, false)
	_add_box(c, Vector3(-0.46, 1.02, 1.88), Vector3(0.10, 1.54, 0.14), _mat_wood_dark, false)
	_add_box(c, Vector3(0.46, 1.02, 1.88), Vector3(0.10, 1.54, 0.14), _mat_wood_dark, false)
	_add_box(c, Vector3(0.0, 0.12, 2.18), Vector3(1.25, 0.20, 0.50), _mat_stone_dark, false)
	_add_box(c, Vector3(0.24, 0.96, 1.92), Vector3(0.08, 0.12, 0.06), _mat_iron, false)

	# Porch iron lantern mounted above doorway
	_add_box(c, Vector3(0.0, 2.26, 1.96), Vector3(0.08, 0.08, 0.34), _mat_iron, false)
	_add_iron_lantern(c, Vector3(0.0, 2.02, 2.08), Color(1.0, 0.76, 0.42), 2.8, 9.0, 4.5, false, Vector3(0.0, -0.05, 0.35))

func _build_elf_cave(origin: Vector3) -> void:
	var cave := Node3D.new()
	cave.name = "CavernaDosElfos"
	cave.position = origin
	add_child(cave)

	# Natural layered rocky mountain cavern entrance (Casca's sanctuary)
	_add_box(cave, Vector3(-2.35, 1.75, -0.7), Vector3(2.9, 3.5, 3.4), _mat_cliff, true, Vector3(0.0, 6.0, -4.0))
	_add_box(cave, Vector3(2.35, 1.75, -0.7), Vector3(2.9, 3.5, 3.4), _mat_cliff, true, Vector3(0.0, -6.0, 4.0))
	_add_box(cave, Vector3(0.0, 3.20, -0.8), Vector3(6.0, 1.95, 3.6), _mat_cliff, true, Vector3(-4.0, 0.0, 0.0))
	# Angled arch boulders softening the cavern mouth silhouette
	_add_box(cave, Vector3(-1.15, 2.25, 0.72), Vector3(0.95, 1.05, 1.1), _mat_stone_dark, false, Vector3(0.0, 0.0, -28.0))
	_add_box(cave, Vector3(1.15, 2.25, 0.72), Vector3(0.95, 1.05, 1.1), _mat_stone_dark, false, Vector3(0.0, 0.0, 28.0))
	_add_box(cave, Vector3(-3.3, 0.95, 0.65), Vector3(1.7, 1.9, 1.6), _mat_stone_dark, false, Vector3(6.0, 18.0, -8.0))
	_add_box(cave, Vector3(3.2, 0.85, 0.75), Vector3(1.6, 1.7, 1.5), _mat_stone_dark, false, Vector3(-5.0, -14.0, 7.0))
	# Mossy grass & rock cap crowning the cave cliff
	_add_box(cave, Vector3(0.0, 4.18, -0.85), Vector3(5.8, 0.34, 3.5), _mat_meadow, false)

	# Dark cave interior depth
	var dark_mat := _make_pixel_mat(Color(0.04, 0.05, 0.08), "", Vector3.ONE, 1.0, 0.0, false)
	_add_box(cave, Vector3(0.0, 1.25, -1.65), Vector3(2.4, 2.6, 0.9), dark_mat, true)

	# Grounded rustic timber lantern post & forged-iron sanctuary lantern beside cave mouth
	_add_box(cave, Vector3(1.65, 1.05, 1.22), Vector3(0.16, 2.1, 0.16), _mat_wood_dark, true)
	_add_box(cave, Vector3(1.42, 2.02, 1.22), Vector3(0.56, 0.10, 0.10), _mat_wood_dark, false)
	_add_iron_lantern(cave, Vector3(1.22, 1.74, 1.22), Color(0.96, 0.82, 0.56), 2.5, 8.8, 5.2, false, Vector3(-0.35, -0.05, 0.30))

func _build_cliffs_and_forest() -> void:
	var env := Node3D.new()
	env.name = "CliffsAndForest"
	add_child(env)

	var rng := RandomNumberGenerator.new()
	rng.seed = 424242

	# Multi-tier 3D mountain cliff walls framing the North horizon
	for i in range(-10, 12):
		var cx := float(i) * 2.5
		if absf(cx - RIVER_X) < 3.4:
			continue # River waterfall canyon has its own sculpted cliff ledge!
		if absf(cx - (-7.0)) < 3.2:
			continue # Leave Elf Cave mouth open!
		var cz := -18.5 + rng.randf_range(-0.5, 0.5)
		var h1 := rng.randf_range(2.9, 4.6)
		_add_box(env, Vector3(cx, h1 * 0.5 - 0.1, cz), Vector3(2.8, h1, 3.6), _mat_cliff, true)
		_add_box(env, Vector3(cx, h1 - 0.04, cz), Vector3(2.86, 0.24, 3.66), _mat_grass, false)

		# Plant cliff-top pines directly on top of the mossy cap (never floating or buried!)
		if i in [-5, -1, 1, 5, 7]:
			_build_pine_tree(env, Vector3(cx + rng.randf_range(-0.3, 0.3), h1 + 0.06, cz + 0.2), rng.randf_range(0.82, 1.05))

		# Higher distant mountain tier behind for foggy parallax
		var h2 := rng.randf_range(6.4, 10.4)
		_add_box(env, Vector3(cx + rng.randf_range(-0.8, 0.8), h2 * 0.5 - 0.2, -24.5), Vector3(4.2, h2, 5.4), _mat_stone_dark, false)

	# West ridge cliffs
	for j in range(-7, 7):
		var cz := float(j) * 2.7
		var cx := -20.5 + rng.randf_range(-0.4, 0.4)
		var hw := rng.randf_range(2.5, 4.1)
		_add_box(env, Vector3(cx, hw * 0.5 - 0.1, cz), Vector3(3.2, hw, 3.0), _mat_cliff, true)
		_add_box(env, Vector3(cx, hw - 0.04, cz), Vector3(3.26, 0.24, 3.06), _mat_grass, false)

	# Carefully verified 3D Pixel Pine Trees (zero clipping with buildings, roads, or camera!)
	var pine_spots: Array[Vector3] = [
		Vector3(-13.2, 0.0, -4.8),
		Vector3(-14.8, 0.0, -0.8),
		Vector3(-15.4, 0.0, 4.0),
		Vector3(-15.8, 0.0, 9.6),
		Vector3(-5.6, 0.0, 11.4),
		Vector3(-1.8, 0.0, 10.6),
		Vector3(1.2, 0.0, 8.8),
		Vector3(-11.8, 0.0, -10.2),
		Vector3(-14.8, 0.0, -14.0),
		Vector3(11.4, 0.0, -6.4),
		Vector3(13.2, 0.0, -11.0),
		Vector3(18.6, 0.0, -9.2),
		Vector3(12.6, 0.0, 9.6),
		Vector3(16.6, 0.0, 9.4),
	]
	for p in pine_spots:
		_build_pine_tree(env, p, rng.randf_range(0.86, 1.18))

func _build_pine_tree(parent: Node3D, pos: Vector3, s: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.rotation_degrees.y = fmod(absf(pos.x * 37.0 + pos.z * 53.0), 360.0)
	parent.add_child(tree)

	_add_cyl(tree, Vector3(0.0, 0.62 * s, 0.0), 0.17 * s, 0.25 * s, 1.25 * s, _mat_wood_dark, 7, pos.y < 0.5)
	_add_cyl(tree, Vector3(0.0, 1.50 * s, 0.0), 0.18 * s, 1.22 * s, 1.40 * s, _mat_pine_dark, 8, false)
	_add_cyl(tree, Vector3(0.0, 2.38 * s, 0.0), 0.14 * s, 1.00 * s, 1.32 * s, _mat_pine_mid, 8, false, Vector3(0.0, 22.5, 0.0))
	_add_cyl(tree, Vector3(0.0, 3.22 * s, 0.0), 0.08 * s, 0.74 * s, 1.18 * s, _mat_pine_dark, 8, false)
	_add_cyl(tree, Vector3(0.0, 3.92 * s, 0.0), 0.02 * s, 0.44 * s, 0.90 * s, _mat_pine_mid, 8, false, Vector3(0.0, 22.5, 0.0))

func _add_fence_run(parent: Node3D, x_start: float, spans: int, span_len: float, z: float) -> void:
	# Always caps BOTH ends with vertical posts (zero rails sticking into mid-air!)
	for i in range(spans + 1):
		var px := x_start + float(i) * span_len
		_add_box(parent, Vector3(px, 0.45, z), Vector3(0.15, 0.92, 0.15), _mat_wood_dark, true)
		if i < spans:
			var rx := px + span_len * 0.5
			_add_box(parent, Vector3(rx, 0.62, z), Vector3(span_len + 0.04, 0.10, 0.08), _mat_wood_warm, false)
			_add_box(parent, Vector3(rx, 0.30, z), Vector3(span_len + 0.04, 0.10, 0.08), _mat_wood_warm, false)

func _build_fences_and_details() -> void:
	var dec := Node3D.new()
	dec.name = "FencesAndDetails"
	add_child(dec)

	# Rustic wooden fence runs flanking the roads (keeping Erica's south path at x=-9.4..-7.0 wide open!)
	_add_fence_run(dec, -5.6, 3, 2.0, 5.2)
	_add_fence_run(dec, 12.2, 3, 2.0, 5.2)

	# Ominous Midland Exit Stone Archway & Cursed Brand of Sacrifice (East end of the valley road)
	var gate := Node3D.new()
	gate.position = Vector3(20.6, 0.0, 1.5)
	dec.add_child(gate)
	# Plinth bases, pillars, capitals & arch lintel
	for gz in [-2.05, 2.05]:
		_add_box(gate, Vector3(0.0, 0.22, gz), Vector3(1.0, 0.44, 1.0), _mat_stone_dark, true)
		_add_box(gate, Vector3(0.0, 1.55, gz), Vector3(0.76, 2.55, 0.76), _mat_stone_wall, true)
		_add_box(gate, Vector3(0.0, 2.86, gz), Vector3(0.96, 0.22, 0.96), _mat_stone_dark, false)
	_add_box(gate, Vector3(0.0, 3.16, 0.0), Vector3(0.84, 0.46, 5.15), _mat_stone_dark, false)
	_add_box(gate, Vector3(-0.08, 3.16, 0.0), Vector3(0.94, 0.62, 0.56), _mat_stone_wall, false)

	# Crisp glowing Berserk Brand of Sacrifice floating inside the archway!
	var brand_sp := Sprite3D.new()
	brand_sp.texture = load("res://assets/icons/marca_sacrificio.png")
	brand_sp.pixel_size = 0.0175
	brand_sp.centered = true
	brand_sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	brand_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	brand_sp.shaded = false
	brand_sp.modulate = Color(1.55, 0.36, 0.36, 0.96)
	brand_sp.position = Vector3(-0.12, 1.62, 0.0)
	gate.add_child(brand_sp)

	# Subtle rising crimson Brand embers
	var b_embers := CPUParticles3D.new()
	b_embers.position = Vector3(-0.12, 1.25, 0.0)
	b_embers.amount = 14
	b_embers.lifetime = 1.6
	b_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b_embers.emission_box_extents = Vector3(0.18, 0.45, 0.55)
	b_embers.direction = Vector3(-0.2, 1.0, 0.0)
	b_embers.spread = 22.0
	b_embers.gravity = Vector3(0.0, 0.35, 0.0)
	b_embers.initial_velocity_min = 0.35
	b_embers.initial_velocity_max = 0.80
	var be_mesh := BoxMesh.new()
	be_mesh.size = Vector3(0.055, 0.055, 0.055)
	var be_mat := StandardMaterial3D.new()
	be_mat.albedo_color = Color(0.95, 0.16, 0.20)
	be_mat.emission_enabled = true
	be_mat.emission = Color(0.98, 0.12, 0.16)
	be_mat.emission_energy_multiplier = 2.8
	be_mesh.material = be_mat
	b_embers.mesh = be_mesh
	gate.add_child(b_embers)

	_add_flicker_light(gate, Vector3(-0.85, 1.65, 0.0), Color(0.95, 0.18, 0.22), 3.6, 9.0, false, 6.1)

func _build_interactive_props() -> void:
	var props := Node3D.new()
	props.name = "InteractiveProps"
	add_child(props)

	# 1) Training Dummy right in the Forge Yard
	var dummy := HittableProp3D.new()
	dummy.position = Vector3(0.4, 0.0, -0.8)
	dummy.setup("dummy", "Boneco de Treino", "res://assets/npcs/prop_boneco_treino.png", 1, 0.0112, 0.42, 99999, 0)
	props.add_child(dummy)
	hittable_props.append(dummy)

	# 2) Destructible War/Mine Carts (drop Gold when smashed!)
	var cart_positions: Array[Vector3] = [
		Vector3(13.2, 0.0, -1.2),
		Vector3(15.6, 0.0, 3.8),
		Vector3(-2.6, 0.0, 6.2),
	]
	for idx in range(cart_positions.size()):
		var cart := HittableProp3D.new()
		cart.position = cart_positions[idx]
		cart.setup("cart", "Carrinho de Guerra", "res://assets/props/carrinho_guerra.png", 3, 0.013, 0.62, 65, 35)
		props.add_child(cart)
		hittable_props.append(cart)

	# 3) Lore & Treasure Chests (press [E] to open for Gold + randomized gear!)
	var chest_specs: Array[Array] = [
		[Vector3(-12.2, 0.0, 3.6), "Baú do Vale"],
		[Vector3(14.0, 0.0, -4.8), "Baú Amaldiçoado"],
	]
	for spec in chest_specs:
		var chest := HittableProp3D.new()
		chest.position = spec[0]
		chest.setup("chest", spec[1], "res://assets/props/bau_amaldicoado.png", 3, 0.011, 0.50, 999, 65)
		props.add_child(chest)
		hittable_props.append(chest)

	# 4) Altar of Sacrifice (elevated cleanly on its carved stone dais at y=0.18)
	var altar := HittableProp3D.new()
	altar.position = Vector3(16.6, 0.18, -4.6)
	altar.setup("shrine", "Altar do Sacrifício", "res://assets/props/prop_altar.png", 1, 0.0135, 0.72, 999, 0)
	props.add_child(altar)
	hittable_props.append(altar)
	_add_flicker_light(props, Vector3(16.6, 1.65, -4.2), Color(0.88, 0.16, 0.20), 2.3, 6.8, false, 7.3)

func _build_world_boundaries() -> void:
	var bounds := Node3D.new()
	bounds.name = "WorldBounds"
	add_child(bounds)
	_add_invisible_wall(bounds, Vector3(-19.0, 2.0, 0.0), Vector3(1.0, 6.0, 44.0))
	_add_invisible_wall(bounds, Vector3(20.0, 2.0, 0.0), Vector3(1.0, 6.0, 44.0))
	_add_invisible_wall(bounds, Vector3(0.0, 2.0, -17.2), Vector3(44.0, 6.0, 1.0))
	_add_invisible_wall(bounds, Vector3(0.0, 2.0, 13.5), Vector3(44.0, 6.0, 1.0))
