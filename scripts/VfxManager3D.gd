extends Node3D
class_name VfxManager3D

class ProjectileData:
	var node: Node3D
	var anim_sprite: Sprite3D
	var vel: Vector3
	var damage: int
	var is_crit: bool
	var kind: String
	var life: float
	var age: float
	var aoe: float
	var hit_ids: Dictionary = {}

class FloatingLabelData:
	var label: Label3D
	var vel_y: float
	var age: float
	var duration: float

class TimedSpriteData:
	var sprite: Sprite3D
	var age: float
	var duration: float
	var total_frames: int

class TimedSlashData:
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var age: float
	var duration: float
	var vel: Vector3 = Vector3.ZERO
	var grow_rate: float = 0.0

class TimedRingData:
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var age: float
	var duration: float

class GlintData:
	var node: Node3D
	var age: float
	var duration: float
	var peak_scale: float

class AfterimageData:
	var sprite: Sprite3D
	var age: float
	var duration: float
	var start_alpha: float

class BurstParticleData:
	var mesh: MeshInstance3D
	var vel: Vector3
	var gravity: float
	var age: float
	var duration: float
	var base_scale: float

class FlashLightData:
	var light: OmniLight3D
	var age: float
	var duration: float
	var peak: float

class FlamePillarData:
	var root: Node3D
	var inner_mat: StandardMaterial3D
	var outer_mat: StandardMaterial3D
	var age: float
	var duration: float
	var max_h: float
	var spark_acc: float = 0.0
	var core_col: Color

class AcidPuddleData:
	var mesh: MeshInstance3D
	var radius: float
	var age: float
	var duration: float
	var bubble_acc: float = 0.0
	var player_ref: Player3D
	var dps: float

class CastOrbitData:
	var root: Node3D
	var follow: Node3D
	var style: String
	var radius: float
	var height_y: float
	var age: float
	var duration: float
	var parts: Array[Node3D] = []
	var core_col: Color
	var spark_acc: float = 0.0

const SLASH_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.56, 0.68, 0.84, 0.85);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float flip_dir = 1.0;

void fragment() {
	// Crisp pixel-art crescent grid
	vec2 q = (floor(UV * 36.0) + 0.5) / 36.0;
	vec2 p = (q - vec2(0.5)) * 2.0;
	p.x *= flip_dir;

	float d_outer = length(p - vec2(-0.14, 0.0));
	float d_inner = length(p - vec2(-0.36, 0.0));

	float outer_mask = 1.0 - smoothstep(0.84, 0.92, d_outer);
	float inner_mask = smoothstep(0.70, 0.80, d_inner);
	float arc_clip = smoothstep(-0.28, 0.08, p.x);

	// Sweep wipe along arc from top to bottom as the blade cuts through
	float sweep = smoothstep(progress * 1.4 - 0.55, progress * 1.4 - 0.05, 0.65 - p.y * 0.5);
	float crescent = outer_mask * inner_mask * arc_clip * (1.0 - progress * 0.85) * mix(0.65, 1.0, sweep);

	if (crescent < 0.08) {
		discard;
	}

	float rim = smoothstep(0.76, 0.88, d_outer);
	vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(rim * 0.9 + (1.0 - progress) * 0.35, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(crescent * (1.0 - smoothstep(0.55, 1.0, progress)), 0.0, 0.92);
}
"""

var _projectiles: Array[ProjectileData] = []
var _labels: Array[FloatingLabelData] = []
var _sprites: Array[TimedSpriteData] = []
var _slashes: Array[TimedSlashData] = []
var _rings: Array[TimedRingData] = []
var _glints: Array[GlintData] = []
var _afterimages: Array[AfterimageData] = []
var _bursts: Array[BurstParticleData] = []
var _lights: Array[FlashLightData] = []
var _pillars: Array[FlamePillarData] = []
var _puddles: Array[AcidPuddleData] = []
var _cast_orbits: Array[CastOrbitData] = []
var _hit_callback: Callable
var _slash_shader: Shader
var _ring_shader: Shader
var _liquid_shader: Shader
var _noise_tex: Texture2D
var _cannon_tex: Texture2D
var _bolt_tex: Texture2D
var _blood_tex: Texture2D
var _cube_mesh: BoxMesh

func setup(hit_callback: Callable) -> void:
	_hit_callback = hit_callback
	_slash_shader = Shader.new()
	_slash_shader.code = SLASH_SHADER_CODE
	_ring_shader = load("res://shaders/shockwave_ring.gdshader")
	_liquid_shader = load("res://shaders/stage_liquid.gdshader")
	_noise_tex = load("res://assets/tiles/tile_agua_rio.png")
	_cannon_tex = load("res://assets/vfx/bala_canhao.png")
	_bolt_tex = load("res://assets/vfx/vfx_virote_besta.png")
	_blood_tex = load("res://assets/vfx/corte_sangue.png")
	_cube_mesh = BoxMesh.new()
	_cube_mesh.size = Vector3.ONE

func spawn_floating_text(text: String, world_pos: Vector3, color: Color = Color(0.96, 0.92, 0.84), is_crit: bool = false) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 38 if is_crit else 28
	lbl.pixel_size = 0.0088
	lbl.outline_size = 7
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 8
	lbl.position = world_pos + Vector3(randf_range(-0.22, 0.22), 0.12, randf_range(-0.12, 0.12))
	add_child(lbl)

	var fd := FloatingLabelData.new()
	fd.label = lbl
	fd.vel_y = 2.1 if is_crit else 1.45
	fd.age = 0.0
	fd.duration = 1.05 if is_crit else 0.85
	_labels.append(fd)

func spawn_steel_slash(world_pos: Vector3, facing_right: bool, combo_step: int, is_rage: bool) -> void:
	var sz := 2.45 if combo_step == 3 else 1.85
	var dir_sign := 1.0 if facing_right else -1.0
	var core := Color(1.0, 0.42, 0.32, 1.0) if is_rage else Color(0.96, 0.98, 1.0, 1.0)
	var edge := Color(0.68, 0.06, 0.10, 0.9) if is_rage else Color(0.54, 0.66, 0.80, 0.85)
	var rot_z := -0.10 * dir_sign
	var sy := 1.0
	if combo_step == 1:
		rot_z = 0.35 * dir_sign
		sy = -1.0
	elif combo_step == 2:
		rot_z = -0.25 * dir_sign
	var pos := world_pos + Vector3(dir_sign * (0.95 if combo_step == 3 else 0.78), 1.02, 0.18)
	_add_slash_quad(pos, Vector2(sz, sz), core, edge, dir_sign, Vector3(0.0, 0.0, rot_z), Vector3(1.0, sy, 1.0), 0.18 if combo_step == 3 else 0.14)

func _add_slash_quad(pos: Vector3, sz: Vector2, core_col: Color, edge_col: Color, flip_dir: float, rot: Vector3, sc: Vector3, duration: float, vel: Vector3 = Vector3.ZERO, grow: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = sz
	mi.mesh = qm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sm := ShaderMaterial.new()
	sm.shader = _slash_shader
	sm.render_priority = 4
	sm.set_shader_parameter("flip_dir", flip_dir)
	sm.set_shader_parameter("progress", 0.0)
	sm.set_shader_parameter("core_color", core_col)
	sm.set_shader_parameter("edge_color", edge_col)
	mi.material_override = sm

	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	add_child(mi)

	var sl := TimedSlashData.new()
	sl.mesh = mi
	sl.mat = sm
	sl.age = 0.0
	sl.duration = duration
	sl.vel = vel
	sl.grow_rate = grow
	_slashes.append(sl)

## Bespoke HD-2D melee / claw / thrust / flail / dimensional rift attack VFX for each mob archetype!
func spawn_enemy_slash(world_pos: Vector3, dir: Vector3, size: float, core_col: Color, edge_col: Color, pattern: String, duration: float = 0.22) -> void:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length() < 0.01:
		flat_dir = Vector3.RIGHT
	flat_dir = flat_dir.normalized()
	var flip := 1.0 if flat_dir.x >= 0.0 else -1.0
	var base_pos := world_pos + flat_dir * (size * 0.42) + Vector3(0.0, 0.0, 0.18)

	match pattern:
		"double_claw":
			# Twin parallel jagged demonic claw tears
			for idx in [-1.0, 1.0]:
				var off := Vector3(0.0, idx * size * 0.16, idx * 0.08)
				_add_slash_quad(base_pos + off, Vector2(size * 1.05, size * 0.85), core_col, edge_col, flip, Vector3(0.0, 0.0, (-0.34 + idx * 0.12) * flip), Vector3.ONE, duration, flat_dir * 1.4, 0.6)
			spawn_burst_particles(base_pos, 7, core_col, 0.08, 3.6, 2.0, 0.34)
		"bite":
			# Snapping upper + lower jaws crossing like an X-chomp
			_add_slash_quad(base_pos + Vector3(0.0, size * 0.14, 0.0), Vector2(size * 0.95, size * 0.72), core_col, edge_col, flip, Vector3(0.0, 0.0, -0.58 * flip), Vector3(1.0, 1.0, 1.0), duration * 0.9, flat_dir * 1.8)
			_add_slash_quad(base_pos - Vector3(0.0, size * 0.14, 0.0), Vector2(size * 0.95, size * 0.72), core_col, edge_col, flip, Vector3(0.0, 0.0, 0.58 * flip), Vector3(1.0, -1.0, 1.0), duration * 0.9, flat_dir * 1.8)
			spawn_burst_particles(base_pos, 6, edge_col, 0.075, 3.4, 2.2, 0.30)
		"heavy":
			# Colossal crushing cleaver / iron broadsword double-layer arc + sparks
			_add_slash_quad(base_pos, Vector2(size * 1.25, size * 1.18), core_col, edge_col, flip, Vector3(0.0, 0.0, -0.22 * flip), Vector3.ONE, duration * 1.15, flat_dir * 0.9, 0.5)
			_add_slash_quad(base_pos + Vector3(0.0, -0.06, 0.06), Vector2(size * 0.95, size * 0.90), Color(1.0, 0.95, 0.86), core_col, flip, Vector3(0.0, 0.0, -0.08 * flip), Vector3.ONE, duration * 0.85, flat_dir * 1.2, 0.35)
			spawn_burst_particles(base_pos + Vector3(0.0, -0.35, 0.0), 10, core_col, 0.09, 4.4, 2.8, 0.40)
			spawn_muzzle_flash(base_pos, edge_col.lerp(core_col, 0.5), 3.2)
		"flail":
			# Wide horizontal sweeping twin spiked-flail cyclone arc
			var yaw := atan2(flat_dir.x, flat_dir.z) - PI * 0.5
			_add_slash_quad(world_pos + Vector3(0.0, 0.0, 0.08), Vector2(size * 1.35, size * 1.35), core_col, edge_col, flip, Vector3(-1.25, yaw, 0.0), Vector3.ONE, duration * 1.1, Vector3.ZERO, 0.65)
			_add_slash_quad(base_pos, Vector2(size * 1.0, size * 0.78), core_col, edge_col, flip, Vector3(0.0, 0.0, 0.14 * flip), Vector3.ONE, duration * 0.9, flat_dir * 1.2)
			spawn_burst_particles(base_pos, 9, core_col, 0.085, 4.5, 2.6, 0.38)
		"thrust":
			# Razor-sharp piercing sonic lance / gale rapier needle + expanding air-ring shockwave!
			var yaw := atan2(flat_dir.x, flat_dir.z)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(core_col.r, core_col.g, core_col.b, 0.90)
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.015
			cm.bottom_radius = minf(0.16, size * 0.065)
			cm.height = minf(2.4, size * 0.95)
			cm.radial_segments = 6
			mi.mesh = cm
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = base_pos + flat_dir * (size * 0.22)
			mi.rotation = Vector3(PI * 0.5, yaw, 0.0)
			add_child(mi)
			var tw := create_tween()
			tw.tween_property(mi, "position", mi.position + flat_dir * (size * 0.65), duration)
			tw.parallel().tween_property(mi, "scale", Vector3(0.30, 1.35, 0.30), duration)
			tw.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
			tw.tween_callback(mi.queue_free)

			# Crisp sonic shock-collar ring expanding around the lance shaft
			var rmat := StandardMaterial3D.new()
			rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rmat.albedo_color = Color(edge_col.r, edge_col.g, edge_col.b, 0.78)
			var rmi := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.22
			tm.outer_radius = 0.34
			tm.rings = 10
			tm.ring_segments = 6
			rmi.mesh = tm
			rmi.material_override = rmat
			rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rmi.position = base_pos + flat_dir * 0.25
			rmi.rotation = Vector3(PI * 0.5, yaw, 0.0)
			rmi.scale = Vector3.ONE * 0.45
			add_child(rmi)
			var rtw := create_tween()
			rtw.tween_property(rmi, "scale", Vector3.ONE * minf(2.2, size * 0.85), duration)
			rtw.parallel().tween_property(rmi, "position", rmi.position + flat_dir * 0.45, duration)
			rtw.parallel().tween_property(rmat, "albedo_color:a", 0.0, duration)
			rtw.tween_callback(rmi.queue_free)

			_add_slash_quad(base_pos, Vector2(size * 0.90, size * 0.36), core_col, edge_col, flip, Vector3(0.0, 0.0, 0.0), Vector3(1.15, 0.65, 1.0), duration * 0.85, flat_dir * 4.2, 0.4)
			spawn_burst_particles(base_pos, 7, core_col, 0.065, 5.2, 1.4, 0.28)
		"rift":
			# Skull Knight's Sword of Actuation / Astral Dimensional Cleave!
			_add_slash_quad(base_pos, Vector2(size * 1.35, size * 1.25), core_col, edge_col, flip, Vector3(0.0, 0.0, -0.14 * flip), Vector3.ONE, duration * 1.3, flat_dir * 1.6, 0.8)
			_add_slash_quad(base_pos + Vector3(0.0, 0.05, 0.08), Vector2(size * 1.20, size * 0.55), Color(1.0, 0.98, 1.0), edge_col, flip, Vector3(0.0, 0.0, 0.42 * flip), Vector3(1.0, -1.0, 1.0), duration * 1.05, flat_dir * 2.2, 0.6)
			spawn_burst_particles(base_pos, 12, edge_col.lerp(core_col, 0.5), 0.09, 4.8, 2.5, 0.45, 3.0)
			spawn_muzzle_flash(base_pos, edge_col, 4.2)
		"eclipse":
			# Apostle of the Night's colossal crossed Blood-Eclipse scythe rifts!
			_add_slash_quad(base_pos, Vector2(size * 1.38, size * 1.22), core_col, edge_col, flip, Vector3(0.0, 0.0, -0.45 * flip), Vector3.ONE, duration * 1.25, flat_dir * 1.5, 0.75)
			_add_slash_quad(base_pos + Vector3(0.0, 0.04, 0.08), Vector2(size * 1.32, size * 1.15), core_col, edge_col, flip, Vector3(0.0, 0.0, 0.45 * flip), Vector3(1.0, -1.0, 1.0), duration * 1.25, flat_dir * 1.5, 0.75)
			spawn_burst_particles(base_pos, 14, core_col, 0.10, 5.0, 3.0, 0.50, 4.0)
			spawn_muzzle_flash(base_pos, Color(0.95, 0.10, 0.22), 5.0)
		_:
			# Classic ragged cleave (Zombie, Serpent halberd, etc.)
			_add_slash_quad(base_pos, Vector2(size * 1.05, size * 0.95), core_col, edge_col, flip, Vector3(0.0, 0.0, -0.26 * flip), Vector3.ONE, duration, flat_dir * 1.1, 0.35)
			spawn_burst_particles(base_pos, 6, edge_col.lerp(core_col, 0.4), 0.075, 3.4, 2.2, 0.34)

func spawn_shockwave_ring(world_pos: Vector3, radius: float, core_col: Color, edge_col: Color, duration: float = 0.44, debris_count: int = 12) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.2, radius * 2.2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = _ring_shader
	sm.render_priority = 3
	sm.set_shader_parameter("core_color", core_col)
	sm.set_shader_parameter("edge_color", edge_col)
	sm.set_shader_parameter("progress", 0.0)
	sm.set_shader_parameter("mode_rune", 0.0)
	mi.material_override = sm
	mi.position = Vector3(world_pos.x, 0.11, world_pos.z)
	add_child(mi)

	var rd := TimedRingData.new()
	rd.mesh = mi
	rd.mat = sm
	rd.age = 0.0
	rd.duration = duration
	_rings.append(rd)

	if debris_count > 0:
		spawn_burst_particles(Vector3(world_pos.x, 0.22, world_pos.z), debris_count, edge_col.lerp(core_col, 0.45), 0.12, 4.8 + radius * 0.5, 4.2, 0.52)
	spawn_muzzle_flash(Vector3(world_pos.x, 0.75, world_pos.z), core_col, 4.6)

func spawn_cast_circle(world_pos: Vector3, radius: float, core_col: Color, edge_col: Color, duration: float = 0.70) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = _ring_shader
	sm.render_priority = 2
	sm.set_shader_parameter("core_color", core_col)
	sm.set_shader_parameter("edge_color", edge_col)
	sm.set_shader_parameter("progress", 0.0)
	sm.set_shader_parameter("mode_rune", 1.0)
	mi.material_override = sm
	mi.position = Vector3(world_pos.x, 0.095, world_pos.z)
	add_child(mi)

	var rd := TimedRingData.new()
	rd.mesh = mi
	rd.mat = sm
	rd.age = 0.0
	rd.duration = duration
	_rings.append(rd)

func spawn_glint_star(world_pos: Vector3, col: Color, size: float = 0.62, duration: float = 0.22) -> void:
	# Razor-sharp 4-point HD-2D telegraph weapon/eye sparkle
	var root := Node3D.new()
	root.position = world_pos
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col * 1.25
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 6
	for dims: Vector2 in [Vector2(size, size * 0.07), Vector2(size * 0.07, size), Vector2(size * 0.20, size * 0.20)]:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = dims
		mi.mesh = qm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if dims.x == dims.y:
			mi.rotation.z = PI * 0.25
		root.add_child(mi)
	root.scale = Vector3.ONE * 0.15
	add_child(root)

	var gd := GlintData.new()
	gd.node = root
	gd.age = 0.0
	gd.duration = duration
	gd.peak_scale = 1.05
	_glints.append(gd)

## Rising vertical column of Holy Fire / Shadow Flame!
func spawn_flame_pillar(world_pos: Vector3, radius: float, height: float, core_col: Color, edge_col: Color, duration: float = 0.65) -> void:
	var root := Node3D.new()
	root.position = Vector3(world_pos.x, 0.05, world_pos.z)

	var inner_mat := StandardMaterial3D.new()
	inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inner_mat.albedo_color = Color(core_col.r, core_col.g, core_col.b, 0.90)
	var inner_mi := MeshInstance3D.new()
	var icm := CylinderMesh.new()
	icm.top_radius = radius * 0.28
	icm.bottom_radius = radius * 0.52
	icm.height = height
	icm.radial_segments = 8
	inner_mi.mesh = icm
	inner_mi.material_override = inner_mat
	inner_mi.position.y = height * 0.5
	inner_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner_mi)

	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_mat.albedo_color = Color(edge_col.r, edge_col.g, edge_col.b, 0.58)
	var outer_mi := MeshInstance3D.new()
	var ocm := CylinderMesh.new()
	ocm.top_radius = radius * 0.72
	ocm.bottom_radius = radius * 0.96
	ocm.height = height * 0.88
	ocm.radial_segments = 8
	outer_mi.mesh = ocm
	outer_mi.material_override = outer_mat
	outer_mi.position.y = height * 0.44
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer_mi)

	root.scale = Vector3(1.0, 0.05, 1.0)
	add_child(root)

	spawn_shockwave_ring(world_pos, radius * 1.45, core_col, edge_col, duration * 0.75, 10)
	spawn_muzzle_flash(world_pos + Vector3(0.0, 1.2, 0.0), core_col, 5.2)

	var fp := FlamePillarData.new()
	fp.root = root
	fp.inner_mat = inner_mat
	fp.outer_mat = outer_mat
	fp.age = 0.0
	fp.duration = duration
	fp.max_h = height
	fp.core_col = core_col
	_pillars.append(fp)

## Temporary bubbling toxic acid pool on the ground (Serpent Apostle's unique spell hazard!)
func spawn_acid_puddle(world_pos: Vector3, radius: float, duration: float, player_ref: Player3D, dps: float) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = _liquid_shader
	sm.set_shader_parameter("noise_tex", _noise_tex)
	sm.set_shader_parameter("size", Vector2(radius, radius) * 2.0)
	sm.set_shader_parameter("organic", true)
	sm.set_shader_parameter("seed", randf() * 12.0)
	sm.set_shader_parameter("mode_lava", 0.0)
	sm.set_shader_parameter("deep_color", Color(0.06, 0.22, 0.04))
	sm.set_shader_parameter("shallow_color", Color(0.28, 0.74, 0.14))
	sm.set_shader_parameter("foam_color", Color(0.80, 1.0, 0.34))
	sm.set_shader_parameter("glow", 0.42)
	sm.set_shader_parameter("speed", 0.045)

	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	mi.material_override = sm
	mi.position = Vector3(world_pos.x, 0.065, world_pos.z)
	mi.scale = Vector3.ONE * 0.2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	var ap := AcidPuddleData.new()
	ap.mesh = mi
	ap.radius = radius
	ap.age = 0.0
	ap.duration = duration
	ap.player_ref = player_ref
	ap.dps = dps
	_puddles.append(ap)

## Live bespoke spell-casting animation anchored to a caster mob during WINDUP!
func spawn_casting_orbit(follow_node: Node3D, style: String, core_col: Color, edge_col: Color, duration: float, aim_dir: Vector3, radius: float = 1.05, height_y: float = 1.15) -> void:
	if follow_node == null or not is_instance_valid(follow_node):
		return
	var root := Node3D.new()
	root.position = follow_node.global_position + Vector3(0.0, height_y, 0.0)
	add_child(root)

	var co := CastOrbitData.new()
	co.root = root
	co.follow = follow_node
	co.style = style
	co.radius = radius
	co.height_y = height_y
	co.age = 0.0
	co.duration = duration
	co.core_col = core_col

	var mat_c := StandardMaterial3D.new()
	mat_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_c.albedo_color = core_col * 1.35
	mat_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mat_e := StandardMaterial3D.new()
	mat_e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_e.albedo_color = edge_col * 1.2
	mat_e.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	match style:
		"sniper":
			# Delicate translucent amber-gold archer sightline pointing toward target!
			var flat := Vector3(aim_dir.x, 0.0, aim_dir.z).normalized()
			var beam := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.025, 0.015, 8.8)
			beam.mesh = bm
			var bmat := StandardMaterial3D.new()
			bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bmat.albedo_color = Color(0.95, 0.70, 0.26, 0.36)
			beam.material_override = bmat
			beam.position = flat * 4.6
			beam.rotation.y = atan2(flat.x, flat.z)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(beam)
			co.parts.append(beam)
		"wisps":
			# 3 glowing violet-crimson lantern spirit wisps orbiting & converging on Witch!
			for i in 3:
				var orb := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.14
				sm.height = 0.28
				sm.radial_segments = 6
				sm.rings = 4
				orb.mesh = sm
				orb.material_override = mat_c if i != 1 else mat_e
				orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(orb)
				co.parts.append(orb)
		"holy_cross":
			# Rotating blazing Holy See Cross levitating behind the Inquisitor!
			var cross := Node3D.new()
			cross.position = Vector3(0.0, 0.85, -0.15)
			for sz: Vector3 in [Vector3(0.18, 1.15, 0.12), Vector3(0.82, 0.18, 0.12)]:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = sz
				mi.mesh = bm
				mi.material_override = mat_c
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if sz.x > sz.y:
					mi.position.y = 0.16
				cross.add_child(mi)
			root.add_child(cross)
			co.parts.append(cross)
		"chest_maw":
			# Blazing incandescent magma core roaring inside Titan's open chest mouth!
			var maw := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.36
			sm.height = 0.72
			sm.radial_segments = 8
			sm.rings = 5
			maw.mesh = sm
			maw.material_override = mat_c
			maw.position = Vector3(0.0, 0.1, 0.35)
			maw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(maw)
			co.parts.append(maw)
		"beherit":
			# 4 converging silver-violet dimensional Beherit shards for Skull Knight!
			for i in 4:
				var sh := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.12, 0.42, 0.12)
				sh.mesh = bm
				sh.material_override = mat_c if i % 2 == 0 else mat_e
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(sh)
				co.parts.append(sh)
		"eclipse":
			# Tilted dark-black & blood-crimson Eclipse Halo + 4 orbiting shadow shards!
			var halo := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = radius * 0.88
			tm.outer_radius = radius * 1.04
			tm.rings = 16
			tm.ring_segments = 6
			halo.mesh = tm
			halo.material_override = mat_c
			halo.rotation = Vector3(0.55, 0.0, 0.25)
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(halo)
			co.parts.append(halo)
			for i in 4:
				var sh := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.18, 0.18, 0.48)
				sh.mesh = bm
				sh.material_override = mat_e
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(sh)
				co.parts.append(sh)
		"venom_fumes", "bile_swell":
			# Swirling noxious bubbling acid/bile orbs around throat!
			for i in 4:
				var bub := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.15
				sm.height = 0.30
				sm.radial_segments = 6
				sm.rings = 4
				bub.mesh = sm
				bub.material_override = mat_c if i % 2 == 0 else mat_e
				bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(bub)
				co.parts.append(bub)

	_cast_orbits.append(co)

func spawn_afterimage(src_sprite: Sprite3D, tint: Color, duration: float = 0.26) -> void:
	if src_sprite == null or not is_instance_valid(src_sprite):
		return
	var ghost := Sprite3D.new()
	ghost.texture = src_sprite.texture
	ghost.hframes = src_sprite.hframes
	ghost.frame = src_sprite.frame
	ghost.flip_h = src_sprite.flip_h
	ghost.pixel_size = src_sprite.pixel_size
	ghost.centered = src_sprite.centered
	ghost.offset = src_sprite.offset
	ghost.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = false
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.render_priority = 1
	ghost.modulate = Color(tint.r, tint.g, tint.b, 0.56)
	add_child(ghost)
	ghost.global_transform = src_sprite.global_transform
	ghost.global_position.z -= 0.04 # slightly behind the live sprite so it never occludes it

	var ad := AfterimageData.new()
	ad.sprite = ghost
	ad.age = 0.0
	ad.duration = duration
	ad.start_alpha = 0.56
	_afterimages.append(ad)

func spawn_burst_particles(world_pos: Vector3, count: int, col: Color, size: float = 0.10, speed: float = 4.2, upward: float = 2.8, life: float = 0.42, gravity: float = 11.5) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = _cube_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := size * randf_range(0.65, 1.35)
		mi.scale = Vector3.ONE * s
		mi.position = world_pos + Vector3(randf_range(-0.18, 0.18), randf_range(-0.08, 0.18), randf_range(-0.18, 0.18))
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		add_child(mi)

		var a := randf() * TAU
		var spd := speed * randf_range(0.45, 1.15)
		var bp := BurstParticleData.new()
		bp.mesh = mi
		bp.vel = Vector3(cos(a) * spd, upward * randf_range(0.55, 1.25), sin(a) * spd)
		bp.gravity = gravity
		bp.age = 0.0
		bp.duration = life * randf_range(0.75, 1.25)
		bp.base_scale = s
		_bursts.append(bp)

func spawn_blood_hit(world_pos: Vector3) -> void:
	# Only triggered when an attack actually strikes a target!
	var sp := Sprite3D.new()
	sp.texture = _blood_tex
	sp.hframes = 4
	sp.frame = 0
	sp.pixel_size = 0.0115
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.render_priority = 4
	sp.position = world_pos
	add_child(sp)

	var ts := TimedSpriteData.new()
	ts.sprite = sp
	ts.age = 0.0
	ts.duration = 0.28
	ts.total_frames = 4
	_sprites.append(ts)

func spawn_muzzle_flash(world_pos: Vector3, color: Color = Color(1.0, 0.68, 0.28), energy: float = 7.0) -> void:
	var light := OmniLight3D.new()
	light.position = world_pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 8.5
	add_child(light)

	var fl := FlashLightData.new()
	fl.light = light
	fl.age = 0.0
	fl.duration = 0.22
	fl.peak = energy
	_lights.append(fl)

func spawn_cannonball(origin: Vector3, dir: Vector3, damage: int, is_crit: bool) -> void:
	var root := Node3D.new()
	root.position = origin

	# Animated 3-frame pixel-art flaming cast-iron cannonball (bala_canhao.png)
	var sp := Sprite3D.new()
	sp.texture = _cannon_tex
	sp.hframes = 3
	sp.frame = 0
	sp.pixel_size = 0.0088
	sp.flip_h = dir.x < 0.0
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.render_priority = 3
	root.add_child(sp)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.56, 0.20)
	light.light_energy = 3.2
	light.omni_range = 5.0
	root.add_child(light)

	add_child(root)
	spawn_muzzle_flash(origin, Color(1.0, 0.66, 0.26), 7.5)

	var pd := ProjectileData.new()
	pd.node = root
	pd.anim_sprite = sp
	pd.vel = dir.normalized() * 14.5
	pd.damage = damage
	pd.is_crit = is_crit
	pd.kind = "cannon"
	pd.life = 1.4
	pd.age = 0.0
	pd.aoe = 2.2
	_projectiles.append(pd)

func spawn_crossbow_bolt(origin: Vector3, dir: Vector3, damage: int, is_crit: bool) -> void:
	# Crop y=0..88 so the baked "Virote de Besta" label at the bottom of the texture is never shown!
	var sp := Sprite3D.new()
	sp.texture = _bolt_tex
	sp.region_enabled = true
	sp.region_rect = Rect2(0, 0, 240, 88)
	sp.pixel_size = 0.0050
	sp.flip_h = dir.x < 0.0
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.render_priority = 3
	sp.position = origin
	add_child(sp)

	var pd := ProjectileData.new()
	pd.node = sp
	pd.anim_sprite = null
	pd.vel = dir.normalized() * 19.5
	pd.damage = damage
	pd.is_crit = is_crit
	pd.kind = "bolt"
	pd.life = 1.1
	pd.age = 0.0
	pd.aoe = 0.75
	_projectiles.append(pd)

## Drops everything still flying when the stage changes.
func clear_all() -> void:
	for c in get_children():
		c.queue_free()
	_projectiles.clear()
	_labels.clear()
	_sprites.clear()
	_slashes.clear()
	_rings.clear()
	_glints.clear()
	_afterimages.clear()
	_bursts.clear()
	_lights.clear()
	_pillars.clear()
	_puddles.clear()
	_cast_orbits.clear()

func _process(delta: float) -> void:
	# Update projectiles
	for i in range(_projectiles.size() - 1, -1, -1):
		var p := _projectiles[i]
		p.life -= delta
		p.age += delta
		p.node.position += p.vel * delta
		if p.anim_sprite != null and p.anim_sprite.hframes > 1:
			p.anim_sprite.frame = int(floor(p.age * 14.0)) % p.anim_sprite.hframes
		var hit := false
		if _hit_callback.is_valid():
			hit = bool(_hit_callback.call(p.node.position, p.aoe, p.damage, p.is_crit, p.kind))
		if hit or p.life <= 0.0:
			if p.kind == "cannon" and hit:
				spawn_muzzle_flash(p.node.position, Color(1.0, 0.45, 0.14), 8.5)
				spawn_blood_hit(p.node.position)
			p.node.queue_free()
			_projectiles.remove_at(i)

	# Update procedural slash arcs
	for i in range(_slashes.size() - 1, -1, -1):
		var sl := _slashes[i]
		sl.age += delta
		var t := clampf(sl.age / sl.duration, 0.0, 1.0)
		sl.mat.set_shader_parameter("progress", t)
		if sl.vel != Vector3.ZERO:
			sl.mesh.position += sl.vel * delta
		if sl.grow_rate != 0.0:
			sl.mesh.scale += Vector3.ONE * (sl.grow_rate * delta)
		if sl.age >= sl.duration:
			sl.mesh.queue_free()
			_slashes.remove_at(i)

	# Update shockwave & arcane rune rings
	for i in range(_rings.size() - 1, -1, -1):
		var rd := _rings[i]
		rd.age += delta
		var t := clampf(rd.age / rd.duration, 0.0, 1.0)
		rd.mat.set_shader_parameter("progress", t)
		if rd.age >= rd.duration:
			rd.mesh.queue_free()
			_rings.remove_at(i)

	# Update telegraph weapon/eye glint stars
	for i in range(_glints.size() - 1, -1, -1):
		var gd := _glints[i]
		gd.age += delta
		var t := clampf(gd.age / gd.duration, 0.0, 1.0)
		var s := sin(t * PI) * gd.peak_scale
		gd.node.scale = Vector3.ONE * maxf(0.01, s)
		gd.node.rotation.z += delta * 4.5
		if gd.age >= gd.duration:
			gd.node.queue_free()
			_glints.remove_at(i)

	# Update ghost afterimages
	for i in range(_afterimages.size() - 1, -1, -1):
		var ad := _afterimages[i]
		ad.age += delta
		var t := clampf(ad.age / ad.duration, 0.0, 1.0)
		var c := ad.sprite.modulate
		c.a = ad.start_alpha * (1.0 - t) * (1.0 - t)
		ad.sprite.modulate = c
		if ad.age >= ad.duration:
			ad.sprite.queue_free()
			_afterimages.remove_at(i)

	# Update burst pixel debris/sparks
	for i in range(_bursts.size() - 1, -1, -1):
		var bp := _bursts[i]
		bp.age += delta
		bp.vel.y -= bp.gravity * delta
		bp.mesh.position += bp.vel * delta
		if bp.mesh.position.y < 0.04:
			bp.mesh.position.y = 0.04
			bp.vel.y = absf(bp.vel.y) * 0.25
			bp.vel.x *= 0.72
			bp.vel.z *= 0.72
		bp.mesh.rotation += Vector3(6.0, 4.5, 5.0) * delta
		var t := clampf(bp.age / bp.duration, 0.0, 1.0)
		bp.mesh.scale = Vector3.ONE * maxf(0.005, bp.base_scale * (1.0 - t * t))
		if bp.age >= bp.duration:
			bp.mesh.queue_free()
			_bursts.remove_at(i)

	# Update timed sprites
	for i in range(_sprites.size() - 1, -1, -1):
		var ts := _sprites[i]
		ts.age += delta
		var t := clampf(ts.age / ts.duration, 0.0, 0.999)
		if ts.total_frames > 1:
			ts.sprite.frame = int(floor(t * float(ts.total_frames)))
		if t > 0.65:
			var col := ts.sprite.modulate
			col.a = (1.0 - t) / 0.35
			ts.sprite.modulate = col
		if ts.age >= ts.duration:
			ts.sprite.queue_free()
			_sprites.remove_at(i)

	# Update floating damage numbers
	for i in range(_labels.size() - 1, -1, -1):
		var fl := _labels[i]
		fl.age += delta
		fl.label.position.y += fl.vel_y * delta
		fl.vel_y *= pow(0.22, delta)
		var t := fl.age / fl.duration
		if t > 0.6:
			var c := fl.label.modulate
			c.a = maxf(0.0, 1.0 - (t - 0.6) / 0.4)
			fl.label.modulate = c
		if fl.age >= fl.duration:
			fl.label.queue_free()
			_labels.remove_at(i)

	# Update flash lights
	for i in range(_lights.size() - 1, -1, -1):
		var lt := _lights[i]
		lt.age += delta
		var t := clampf(lt.age / lt.duration, 0.0, 1.0)
		lt.light.light_energy = lt.peak * (1.0 - t) * (1.0 - t)
		if lt.age >= lt.duration:
			lt.light.queue_free()
			_lights.remove_at(i)

	# Update rising Flame / Eclipse Pillars
	for i in range(_pillars.size() - 1, -1, -1):
		var fp := _pillars[i]
		fp.age += delta
		var t := clampf(fp.age / fp.duration, 0.0, 1.0)
		var rise := clampf(t / 0.22, 0.0, 1.0)
		var fade := 1.0 - clampf((t - 0.55) / 0.45, 0.0, 1.0)
		var sx := (0.85 + 0.22 * sin(t * 28.0)) * (0.45 + 0.55 * fade)
		fp.root.scale = Vector3(sx, 0.08 + 0.96 * (1.0 - pow(1.0 - rise, 3.0)), sx)
		fp.root.rotation.y += delta * 6.5
		fp.inner_mat.albedo_color.a = 0.90 * fade
		fp.outer_mat.albedo_color.a = 0.58 * fade
		fp.spark_acc += delta
		if fp.spark_acc >= 0.08 and t < 0.7:
			fp.spark_acc = 0.0
			spawn_burst_particles(fp.root.position + Vector3(0.0, fp.max_h * 0.45, 0.0), 2, fp.core_col, 0.085, 2.2, 4.8, 0.35, 3.0)
		if fp.age >= fp.duration:
			fp.root.queue_free()
			_pillars.remove_at(i)

	# Update bubbling temporary Acid Puddles (Serpent Apostle spell!)
	for i in range(_puddles.size() - 1, -1, -1):
		var ap := _puddles[i]
		ap.age += delta
		var t := clampf(ap.age / ap.duration, 0.0, 1.0)
		var sc := clampf(t / 0.10, 0.2, 1.0) * (1.0 - clampf((t - 0.85) / 0.15, 0.0, 1.0))
		ap.mesh.scale = Vector3(sc, 1.0, sc)
		ap.bubble_acc += delta
		if ap.bubble_acc >= 0.22 and t < 0.85:
			ap.bubble_acc = 0.0
			var a := randf() * TAU
			var r := randf() * ap.radius * 0.72
			var bp := ap.mesh.position + Vector3(cos(a) * r, 0.08, sin(a) * r)
			spawn_burst_particles(bp, 1, Color(0.76, 1.0, 0.32), 0.075, 0.7, 2.4, 0.32, 6.0)
		if ap.player_ref != null and is_instance_valid(ap.player_ref) and ap.player_ref.is_alive() and ap.player_ref.action_state != "roll" and t < 0.9:
			var dp := ap.player_ref.global_position - ap.mesh.position
			if Vector2(dp.x, dp.z).length() < ap.radius * 0.88:
				ap.player_ref.receive_burn(ap.dps * delta)
		if ap.age >= ap.duration:
			ap.mesh.queue_free()
			_puddles.remove_at(i)

	# Update live spell-casting orbit VFX anchored to caster mobs
	for i in range(_cast_orbits.size() - 1, -1, -1):
		var co := _cast_orbits[i]
		co.age += delta
		var t := clampf(co.age / co.duration, 0.0, 1.0)
		var alive_follow := is_instance_valid(co.follow) and co.follow.is_inside_tree()
		if alive_follow and co.follow is Enemy3D:
			var e := co.follow as Enemy3D
			if e.st != Enemy3D.St.WINDUP:
				alive_follow = false
		if not alive_follow or co.age >= co.duration:
			co.root.queue_free()
			_cast_orbits.remove_at(i)
			continue
		co.root.position = co.follow.global_position + Vector3(0.0, co.height_y, 0.0)
		match co.style:
			"sniper":
				if not co.parts.is_empty():
					var pulse := 0.5 + 0.5 * sin(t * 28.0)
					co.parts[0].scale.x = lerpf(1.6, 0.45, t)
					co.parts[0].scale.y = 0.8 + 0.5 * pulse
			"wisps":
				var r := lerpf(co.radius, 0.28, t * t)
				for idx in co.parts.size():
					var a := t * TAU * 2.2 + TAU * float(idx) / float(co.parts.size())
					co.parts[idx].position = Vector3(cos(a) * r, sin(a * 1.5) * 0.25, sin(a) * r * 0.55)
					co.parts[idx].scale = Vector3.ONE * (0.75 + 0.45 * t)
			"holy_cross":
				if not co.parts.is_empty():
					co.parts[0].rotation.y += delta * 4.5
					co.parts[0].scale = Vector3.ONE * (0.65 + 0.55 * sin(t * PI * 0.75))
			"chest_maw":
				if not co.parts.is_empty():
					var s := 0.5 + 0.85 * t + 0.14 * sin(t * 36.0)
					co.parts[0].scale = Vector3.ONE * s
					co.spark_acc += delta
					if co.spark_acc >= 0.10:
						co.spark_acc = 0.0
						spawn_burst_particles(co.root.position + Vector3(0.0, 0.1, 0.35), 2, Color(0.18, 0.14, 0.15), 0.12, 1.8, 2.5, 0.40, 1.0)
			"beherit":
				var r := lerpf(co.radius * 1.35, 0.22, t)
				for idx in co.parts.size():
					var a := t * TAU * 1.6 + TAU * float(idx) / float(co.parts.size())
					co.parts[idx].position = Vector3(cos(a) * r, sin(a) * r * 0.7, 0.22)
					co.parts[idx].rotation.z = a + PI * 0.5
			"eclipse":
				if not co.parts.is_empty():
					co.parts[0].rotation.z += delta * 5.2
					co.parts[0].scale = Vector3.ONE * (0.7 + 0.45 * t)
					for idx in range(1, co.parts.size()):
						var a := -t * TAU * 2.0 + TAU * float(idx - 1) / float(maxi(1, co.parts.size() - 1))
						var r := lerpf(co.radius * 1.25, 0.45, t)
						co.parts[idx].position = Vector3(cos(a) * r, sin(a) * 0.45, sin(a) * r * 0.5)
						co.parts[idx].rotation.y = -a
			"venom_fumes", "bile_swell":
				for idx in co.parts.size():
					var a := t * TAU * 1.8 + TAU * float(idx) / float(co.parts.size())
					var lift := fmod(t * 2.2 + float(idx) * 0.25, 1.0)
					co.parts[idx].position = Vector3(cos(a) * (0.45 + 0.35 * lift), lift * 0.75 - 0.15, 0.28)
					co.parts[idx].scale = Vector3.ONE * (0.4 + 0.8 * sin(lift * PI))
