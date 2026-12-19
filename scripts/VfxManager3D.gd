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

class FlashLightData:
	var light: OmniLight3D
	var age: float
	var duration: float
	var peak: float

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
var _lights: Array[FlashLightData] = []
var _hit_callback: Callable
var _slash_shader: Shader
var _cannon_tex: Texture2D
var _bolt_tex: Texture2D
var _blood_tex: Texture2D

func setup(hit_callback: Callable) -> void:
	_hit_callback = hit_callback
	_slash_shader = Shader.new()
	_slash_shader.code = SLASH_SHADER_CODE
	_cannon_tex = load("res://assets/vfx/bala_canhao.png")
	_bolt_tex = load("res://assets/vfx/vfx_virote_besta.png")
	_blood_tex = load("res://assets/vfx/corte_sangue.png")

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
	# Procedural crisp crescent steel/rage slash (replaces the broken opaque UI-card vfx_onda_espada.png!)
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var sz := 2.45 if combo_step == 3 else 1.85
	qm.size = Vector2(sz, sz)
	mi.mesh = qm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sm := ShaderMaterial.new()
	sm.shader = _slash_shader
	sm.render_priority = 3
	sm.set_shader_parameter("flip_dir", 1.0 if facing_right else -1.0)
	sm.set_shader_parameter("progress", 0.0)
	if is_rage:
		sm.set_shader_parameter("core_color", Color(1.0, 0.42, 0.32, 1.0))
		sm.set_shader_parameter("edge_color", Color(0.68, 0.06, 0.10, 0.9))
	else:
		sm.set_shader_parameter("core_color", Color(0.96, 0.98, 1.0, 1.0))
		sm.set_shader_parameter("edge_color", Color(0.54, 0.66, 0.80, 0.85))
	mi.material_override = sm

	var dir_sign := 1.0 if facing_right else -1.0
	mi.position = world_pos + Vector3(dir_sign * (0.95 if combo_step == 3 else 0.78), 1.02, 0.18)
	if combo_step == 1:
		# Rising slash angle
		mi.rotation.z = 0.35 * dir_sign
		mi.scale.y = -1.0
	elif combo_step == 2:
		mi.rotation.z = -0.25 * dir_sign
	elif combo_step == 3:
		mi.rotation.z = -0.10 * dir_sign
	add_child(mi)

	var sl := TimedSlashData.new()
	sl.mesh = mi
	sl.mat = sm
	sl.age = 0.0
	sl.duration = 0.18 if combo_step == 3 else 0.14
	_slashes.append(sl)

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
	_lights.clear()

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

	# Update procedural steel/rage slash arcs
	for i in range(_slashes.size() - 1, -1, -1):
		var sl := _slashes[i]
		sl.age += delta
		var t := clampf(sl.age / sl.duration, 0.0, 1.0)
		sl.mat.set_shader_parameter("progress", t)
		if sl.age >= sl.duration:
			sl.mesh.queue_free()
			_slashes.remove_at(i)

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
