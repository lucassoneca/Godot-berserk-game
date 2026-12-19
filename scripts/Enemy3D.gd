extends CharacterBody3D
class_name Enemy3D

## Generic HD-2D enemy with bespoke per-mob 3-phase attack choreography (anticipation -> strike -> follow-through),
## foot-anchored squash/stretch/tilt rig, animated telegraph shaders, weapon glints, afterimages, and signature VFX.

signal died(enemy: Enemy3D)
signal damaged(enemy: Enemy3D, amount: int, is_crit: bool, hit_pos: Vector3)
signal summon_requested(enemy: Enemy3D, minion: String, amount: int)
signal shake_requested(amount: float)

enum St { IDLE, CHASE, WINDUP, ACT, RECOVER, STAGGER, DEAD }

const GRAVITY := 24.0
const AGGRO_RANGE := 9.5

static var _sheet_cache: Dictionary = {}
static var _telegraph_shader: Shader = null

var enemy_id: String
var display_name: String
var data: Dictionary
var is_elite: bool = false
var is_boss: bool = false
var max_hp: int = 1
var hp: int = 1
var damage: int = 1
var radius: float = 0.4
var gold: int = 0

var player: Player3D
var state: GameStateData
var vfx: VfxManager3D
var st: St = St.IDLE
var sprite: Sprite3D
var _rig: Node3D

var _moves: Array = []
var _move: Dictionary = {}
var _move_id: String = ""
var _style: String = "zombie_cleave"
var _vfx_core: Color = Color(0.95, 0.85, 0.72)
var _vfx_edge: Color = Color(0.80, 0.16, 0.14)
var _tele_col: Color = Color(0.95, 0.18, 0.14)

var _t: float = 0.0
var _cooldown: float = 0.0
var _anim: float = 0.0
var _flash: float = 0.0
var _act_dir: Vector3 = Vector3.RIGHT
var _hit_done: bool = false
var _knock: Vector3 = Vector3.ZERO
var _hover: float = 0.0
var _sprite_y: float = 0.0
var _top_y: float = 2.0
var _tint: Color = Color.WHITE
var _marker: MeshInstance3D
var _marker_mat: ShaderMaterial
var _strafe: float = 1.0
var _stuck: float = 0.0
var _detour: float = 0.0
var _summons: int = 0

# Per-attack animation cue timers
var _glint_done: bool = false
var _mid_vfx_done: bool = false
var _flurry_step: int = 0
var _afterimage_acc: float = 0.0
var _dust_acc: float = 0.0
var _end_rot_z: float = 0.0
var _end_scale: Vector3 = Vector3.ONE
var _end_offset: Vector3 = Vector3.ZERO
var _stagger_sign: float = 1.0

func setup(id: String, tier: int, rank: String, p_player: Player3D, p_state: GameStateData, p_vfx: VfxManager3D = null) -> void:
	enemy_id = id
	data = EnemyDb.ENEMIES[id]
	player = p_player
	state = p_state
	vfx = p_vfx
	is_elite = rank == "elite"
	is_boss = rank == "boss"
	display_name = String(data["name"])
	_style = String(data.get("style", "zombie_cleave"))
	_vfx_core = data.get("vfx_core", Color(0.95, 0.85, 0.72))
	_vfx_edge = data.get("vfx_edge", Color(0.80, 0.16, 0.14))
	_tele_col = data.get("telegraph", Color(0.95, 0.18, 0.14))
	add_to_group("enemy")

	var t := float(maxi(tier, 1) - 1)
	var hp_mult := (1.0 + 0.34 * t) * (4.6 if is_boss else (2.2 if is_elite else 1.0))
	var dmg_mult := (1.0 + 0.20 * t) * (1.15 if is_boss or is_elite else 1.0)
	if is_elite and int(data["hp"]) >= 350:
		hp_mult *= 0.75
	max_hp = int(round(float(data["hp"]) * hp_mult))
	hp = max_hp
	damage = int(round(float(data["dmg"]) * dmg_mult))
	gold = int(round(float(data["gold"]) * (1.0 + 0.30 * t) * (3.0 if is_elite or is_boss else 1.0)))
	_moves = data.get("boss_moves", data["moves"]) if is_boss else data["moves"]
	_tint = data.get("tint", Color.WHITE)
	_strafe = 1.0 if randf() < 0.5 else -1.0
	_anim = randf() * 4.0

	var size := 1.0
	if is_elite and float(data["height"]) < 2.2:
		size = 1.28
	elif is_boss:
		size = 1.12
	radius = float(data["radius"]) * size

	# Enemies collide with the world only; crowd spacing is handled in _separation()
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = minf(radius, 0.8)
	cap.height = maxf(1.5, cap.radius * 2.0 + 0.1)
	col.shape = cap
	col.position.y = cap.height * 0.5
	add_child(col)

	var sheet := _get_sheet(String(data["sheet"]), int(data["frames"]))
	var px := float(data["height"]) * size / float(sheet["visible_h"])
	_hover = float(data.get("hover", 0.0))
	_sprite_y = (float(sheet["cell_h"]) * 0.5 - 2.0) * px
	_top_y = float(data["height"]) * size + _hover

	# Foot-anchored rig pivot: squash/stretch and tilt always pivot cleanly around the mob's feet!
	_rig = Node3D.new()
	_rig.position.y = _hover
	add_child(_rig)

	sprite = Sprite3D.new()
	sprite.texture = sheet["tex"]
	sprite.hframes = int(data["frames"])
	sprite.pixel_size = px
	# CameraRig has fixed yaw = 0, so BILLBOARD_DISABLED faces camera identically while allowing true 3D tilt & squash!
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.double_sided = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.modulate = _tint
	sprite.position.y = _sprite_y
	_rig.add_child(sprite)

	if is_elite or is_boss:
		var aura := OmniLight3D.new()
		aura.light_color = _tele_col.lerp(Color(1.0, 0.22, 0.20), 0.45)
		aura.light_energy = 1.4
		aura.omni_range = 4.4
		aura.position = Vector3(0.0, 1.2, 0.6)
		add_child(aura)

	if _telegraph_shader == null:
		_telegraph_shader = load("res://shaders/attack_telegraph.gdshader")
	_marker_mat = ShaderMaterial.new()
	_marker_mat.shader = _telegraph_shader
	_marker_mat.render_priority = 2
	_marker_mat.set_shader_parameter("base_color", _tele_col)
	_marker_mat.set_shader_parameter("rim_color", _vfx_core)
	_marker_mat.set_shader_parameter("progress", 0.0)
	_marker_mat.set_shader_parameter("shape_mode", 0.0)
	_marker = MeshInstance3D.new()
	_marker.material_override = _marker_mat
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.top_level = true
	_marker.visible = false
	add_child(_marker)

static func _get_sheet(id: String, frames: int) -> Dictionary:
	if _sheet_cache.has(id):
		return _sheet_cache[id]
	var tex: Texture2D = load("res://assets/enemies/%s.png" % id)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var first := img.get_region(Rect2i(0, 0, img.get_width() / frames, img.get_height()))
	var out := {"tex": tex, "cell_h": img.get_height(), "visible_h": maxi(1, first.get_used_rect().size.y)}
	_sheet_cache[id] = out
	return out

func get_label_world_pos() -> Vector3:
	return global_position + Vector3(0.0, _top_y + 0.22, 0.0)

func is_alive() -> bool:
	return st != St.DEAD

func is_fighting() -> bool:
	return st != St.DEAD and st != St.IDLE

func alert() -> void:
	if st == St.IDLE:
		st = St.CHASE
		_cooldown = randf_range(0.2, 0.8)

func take_hit(amount: int, is_crit: bool, from_pos: Vector3) -> bool:
	if st == St.DEAD:
		return false
	alert()
	hp = maxi(0, hp - amount)
	_flash = 0.12
	var away := global_position - from_pos
	away.y = 0.0
	_stagger_sign = 1.0 if away.x >= 0.0 else -1.0
	var tough := is_boss or is_elite or data.has("heavy")
	_knock = away.normalized() * (1.2 if tough else 4.6)
	damaged.emit(self, amount, is_crit, global_position + Vector3(0.0, minf(_top_y * 0.6, 1.7), 0.25))
	if hp <= 0:
		_die()
	elif not tough or (is_crit and not is_boss and st == St.WINDUP):
		_enter(St.STAGGER)
	return true

func _die() -> void:
	_enter(St.DEAD)
	collision_layer = 0
	remove_from_group("enemy")
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	if vfx != null:
		vfx.spawn_burst_particles(global_position + Vector3(0.0, _top_y * 0.45, 0.0), 10, _vfx_edge, 0.09, 3.8, 2.8, 0.50)
	var fall_dir := _stagger_sign if absf(_stagger_sign) > 0.1 else (1.0 if sprite.flip_h else -1.0)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(0.5, 0.05, 0.06, 0.0), 0.58)
	tw.parallel().tween_property(_rig, "rotation:z", -fall_dir * deg_to_rad(72.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_rig, "position:y", -0.15, 0.55)
	tw.tween_callback(queue_free)
	died.emit(self)

func _enter(next: St) -> void:
	if st == St.ACT and next == St.RECOVER:
		_end_rot_z = _rig.rotation.z
		_end_scale = _rig.scale
		_end_offset = _rig.position - Vector3(0.0, _hover, 0.0)
	st = next
	_t = 0.0
	if next != St.WINDUP:
		_marker.visible = false
	if next == St.WINDUP:
		_glint_done = false
		_mid_vfx_done = false
		_flurry_step = 0
		_afterimage_acc = 0.0
		_dust_acc = 0.0
		_on_windup_begin()
	elif next == St.ACT:
		_mid_vfx_done = false
		_flurry_step = 0
		_afterimage_acc = 0.0
		_dust_acc = 0.0

func _enraged() -> bool:
	return is_boss and hp * 2 < max_hp

func _physics_process(delta: float) -> void:
	if st == St.DEAD or state == null or state.ui_open:
		return
	_t += delta
	_anim += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)

	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / dist if dist > 0.01 else Vector3.RIGHT
	var move := Vector3.ZERO

	if not player.is_alive():
		if st != St.IDLE:
			_enter(St.IDLE)
	elif st == St.IDLE:
		if dist < AGGRO_RANGE or is_boss:
			for node in get_tree().get_nodes_in_group("enemy"):
				var e := node as Enemy3D
				if e.global_position.distance_to(global_position) < 5.5:
					e.alert()
			alert()
	elif st == St.CHASE:
		move = _chase(dir, dist, delta)
	elif st == St.WINDUP:
		var wind := float(_move["windup"]) * (0.78 if _enraged() else 1.0)
		var wp := clampf(_t / maxf(0.05, wind), 0.0, 1.0)
		_update_marker(wp)
		_process_windup_vfx(wp, delta)
		if _t < wind * 0.5:
			_act_dir = dir
		if _t >= wind:
			_hit_done = false
			_enter(St.ACT)
			_start_act()
	elif st == St.ACT:
		var act_dur := float(_move["act"])
		var ap := clampf(_t / maxf(0.05, act_dur), 0.0, 1.0)
		_process_act_vfx(ap, delta)
		if _move.has("speed"):
			move = _act_dir * float(_move["speed"])
			if not _hit_done and dist < radius + 0.75:
				_hit_done = player.receive_hit(_move_damage(), global_position)
		elif _move_id == "golpe":
			move = _act_dir * (3.6 if _style == "wind_fencer" else 2.2) * (1.0 - ap * 0.65)
		if _t >= act_dur:
			_on_act_finish()
			_enter(St.RECOVER)
	elif st == St.RECOVER:
		if _t >= float(_move["recover"]) * (0.6 if _enraged() else 1.0):
			_cooldown = randf_range(0.15, 0.55) if is_boss else randf_range(0.35, 1.1)
			_enter(St.CHASE)
	elif st == St.STAGGER:
		if _t >= 0.26:
			_enter(St.CHASE)

	_knock = _knock.move_toward(Vector3.ZERO, 16.0 * delta)
	velocity.x = move.x + _knock.x
	velocity.z = move.z + _knock.z
	velocity.y = velocity.y - GRAVITY * delta if not is_on_floor() else 0.0
	move_and_slide()
	_animate(move, dir)

func _chase(dir: Vector3, dist: float, delta: float) -> Vector3:
	if _cooldown <= 0.0:
		var options: Array[String] = []
		for m: String in _moves:
			var def: Dictionary = EnemyDb.MOVES[m]
			if m == "invocar" and _summons >= 2:
				continue
			var reach := float(def["max"]) + (radius + 0.35 if m == "golpe" else 0.0)
			if dist >= float(def["min"]) and dist <= reach:
				options.append(m)
		if not options.is_empty():
			_move_id = options[randi() % options.size()]
			_move = EnemyDb.MOVES[_move_id]
			_act_dir = dir
			_enter(St.WINDUP)
			_place_marker()
			return Vector3.ZERO

	var speed := float(data["speed"]) * (1.25 if _enraged() else 1.0)
	var want := dir
	if data.has("keep_away"):
		var keep := float(data["keep_away"])
		if dist < keep - 1.5:
			want = -dir
		elif dist < keep + 1.0:
			want = Vector3(-dir.z, 0.0, dir.x) * _strafe * 0.6
	elif dist < radius + 0.75:
		want = Vector3.ZERO
	if want != Vector3.ZERO:
		if get_real_velocity().length() < speed * 0.25:
			_stuck += delta
			if _stuck > 0.35:
				_stuck = 0.0
				_detour = 0.7
				_strafe = -_strafe
		else:
			_stuck = 0.0
	if _detour > 0.0:
		_detour -= delta
		want = (Vector3(-dir.z, 0.0, dir.x) * _strafe + dir * 0.25).normalized()
	return want * speed + _separation()

func _separation() -> Vector3:
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemy"):
		var e := node as Enemy3D
		if e == self:
			continue
		var d := global_position - e.global_position
		d.y = 0.0
		var need := radius + e.radius + 0.25
		var l := d.length()
		if l < need and l > 0.001:
			push += d / l * (need - l) * 3.5
	return push.limit_length(3.0)

func _move_damage() -> int:
	return maxi(1, int(round(float(damage) * float(_move["mult"]) * randf_range(0.9, 1.1))))

# ------------------------------------------------------------------ Signature per-mob VFX cues

func _on_windup_begin() -> void:
	if vfx == null:
		return
	var wind := float(_move["windup"]) * (0.78 if _enraged() else 1.0)
	# Arcane / ritual casting circles appear right at the start of magical & summoning windups
	if _move_id in ["invocar", "anel"] or (_move_id in ["tiro", "leque"] and _style in ["witch_cast", "skull_rift", "eclipse_lord", "titan_quake"]):
		var r := maxf(1.25, radius * 2.1)
		vfx.spawn_cast_circle(global_position, r, _vfx_core, _vfx_edge, wind + 0.22)
	elif _style in ["grand_inquisitor", "flail_zealot"] and _move_id == "impacto":
		vfx.spawn_cast_circle(global_position, 1.85 if _style == "grand_inquisitor" else 1.35, _vfx_core, _vfx_edge, wind)
	elif _style == "centaur_lance" and _move_id == "investida":
		vfx.spawn_burst_particles(global_position + Vector3(0.0, 0.15, 0.0), 6, Color(0.68, 0.60, 0.50), 0.11, 2.8, 1.6, 0.38)

	# Unique live casting animation attached to every spellcaster mob!
	var cast_vfx := String(data.get("cast_vfx", ""))
	if cast_vfx != "" and _move_id in ["tiro", "leque", "anel", "invocar", "impacto"]:
		var orb_r := maxf(0.95, radius * 1.45)
		var orb_h := _top_y * 0.54
		vfx.spawn_casting_orbit(self, cast_vfx, _vfx_core, _vfx_edge, wind, _act_dir, orb_r, orb_h)

func _process_windup_vfx(wp: float, delta: float) -> void:
	if vfx == null:
		return
	# Crisp 4-point HD-2D glint star right before strike lands
	if not _glint_done and wp >= 0.56:
		_glint_done = true
		var f_sign := 1.0 if _act_dir.x >= 0.0 else -1.0
		var glint_pos := global_position + Vector3(f_sign * radius * 0.65, _top_y * 0.64, 0.26)
		var glint_sz := 0.72 if (is_boss or data.has("heavy")) else 0.52
		vfx.spawn_glint_star(glint_pos, _vfx_core, glint_sz, 0.20)

	# Whirling flail sparks, hoof stamps, bone rattle dust, witch channeling embers
	_dust_acc += delta
	if _dust_acc >= 0.14:
		_dust_acc = 0.0
		if _style in ["flail_zealot", "grand_inquisitor"]:
			var ang := _t * 14.0
			var sp := global_position + Vector3(cos(ang) * 0.75, _top_y * 0.82, sin(ang) * 0.35)
			vfx.spawn_burst_particles(sp, 2, _vfx_core, 0.075, 2.2, 1.8, 0.24, 5.0)
		elif _style in ["witch_cast", "eclipse_lord", "skull_rift"] and _move_id in ["tiro", "leque", "anel", "invocar"]:
			var ang := randf() * TAU
			var sp := global_position + Vector3(cos(ang) * (radius + 0.5), _top_y * 0.55, sin(ang) * 0.4)
			vfx.spawn_burst_particles(sp, 2, _vfx_core, 0.07, 1.2, 2.0, 0.32, 1.5)
		elif _style == "centaur_lance" and _move_id == "investida":
			vfx.spawn_burst_particles(global_position + Vector3(0.0, 0.12, 0.0), 3, Color(0.66, 0.58, 0.48), 0.10, 2.4, 1.2, 0.32)
		elif _style == "slug_bile" and _move_id in ["leque", "anel"]:
			vfx.spawn_burst_particles(global_position + Vector3(0.0, _top_y * 0.55, 0.25), 2, _vfx_core, 0.085, 1.8, 1.4, 0.28, 7.0)

func _process_act_vfx(ap: float, delta: float) -> void:
	if vfx == null:
		return
	# Rapid afterimages during leaps, dives, lunges, phantom dashes & charges
	var leaves_ghost := _move.has("speed") or _style in ["wind_fencer", "skull_rift", "eclipse_lord"]
	if leaves_ghost:
		_afterimage_acc += delta
		var step := 0.055 if _style in ["wind_fencer", "skull_rift", "eclipse_lord"] else 0.085
		if _afterimage_acc >= step:
			_afterimage_acc = 0.0
			vfx.spawn_afterimage(sprite, _vfx_core.lerp(_vfx_edge, 0.45), 0.24)

	# Charge hoof/serpent/juggernaut wake trail particles
	if _move.has("speed"):
		_dust_acc += delta
		if _dust_acc >= 0.085:
			_dust_acc = 0.0
			var wake_col := _vfx_core if _style in ["serpent_strike", "wind_fencer", "eclipse_lord", "skull_rift"] else Color(0.68, 0.60, 0.50)
			vfx.spawn_burst_particles(global_position + Vector3(0.0, 0.18, 0.0), 3, wake_col, 0.095, 2.6, 1.6, 0.34, 6.0)

	# Mid-pounce bite/claw burst on leaps & aerial swoops
	if _move_id == "bote" and not _mid_vfx_done and ap >= 0.36:
		_mid_vfx_done = true
		var sz := maxf(1.35, float(data["height"]) * 0.95)
		vfx.spawn_enemy_slash(global_position + Vector3(0.0, _top_y * 0.45, 0.0), _act_dir, sz, _vfx_core, _vfx_edge, String(data.get("slash", "bite")), 0.22)

	# Esgrimista do Vento signature triple-pierce rapid rapier flurry during melee!
	if _style == "wind_fencer" and _move_id == "golpe":
		var target_step := int(floor(ap * 3.0))
		if target_step > _flurry_step and target_step <= 2:
			_flurry_step = target_step
			var off_y := _top_y * (0.48 + (0.14 if target_step == 1 else -0.10))
			vfx.spawn_enemy_slash(global_position + Vector3(0.0, off_y, 0.0), _act_dir, 1.9, _vfx_core, _vfx_edge, "thrust", 0.16)

func _on_act_finish() -> void:
	if vfx == null:
		return
	# Crisp landing dust puff after parabolic pounce / dive
	if _move_id == "bote":
		var dust_col := Color(0.84, 0.88, 0.94) if _style == "bone_pounce" else Color(0.64, 0.56, 0.48)
		vfx.spawn_burst_particles(global_position + Vector3(0.0, 0.12, 0.0), 6, dust_col, 0.09, 3.0, 1.5, 0.34)

func _start_act() -> void:
	var strike_origin := global_position + Vector3(0.0, _top_y * 0.50, 0.0)
	var slash_pat := String(data.get("slash", "cleave"))
	var slash_sz := maxf(1.55, float(data["height"]) * 0.95 + radius * 0.45)

	match _move_id:
		"golpe":
			if vfx != null:
				vfx.spawn_enemy_slash(strike_origin, _act_dir, slash_sz, _vfx_core, _vfx_edge, slash_pat, 0.24)
				if _style in ["knight_heavy", "butcher_cleave", "titan_quake", "skull_rift", "eclipse_lord"]:
					shake_requested.emit(0.18 if is_boss else 0.10)
			var to := player.global_position - global_position
			to.y = 0.0
			if to.length() < radius + 1.85 and to.normalized().dot(_act_dir) > 0.1:
				player.receive_hit(_move_damage(), global_position)
		"investida":
			if vfx != null:
				vfx.spawn_afterimage(sprite, _vfx_core, 0.26)
				if _style in ["wind_fencer", "centaur_lance", "skull_rift", "eclipse_lord"]:
					vfx.spawn_enemy_slash(strike_origin, _act_dir, slash_sz * 1.15, _vfx_core, _vfx_edge, slash_pat, 0.28)
				else:
					vfx.spawn_burst_particles(global_position + Vector3(0.0, 0.2, 0.0), 10, _vfx_core, 0.11, 4.5, 2.4, 0.40)
				shake_requested.emit(0.16 if is_boss else 0.09)
		"bote":
			if vfx != null:
				vfx.spawn_afterimage(sprite, _vfx_core, 0.24)
				vfx.spawn_burst_particles(global_position + Vector3(0.0, 0.14, 0.0), 6, _vfx_edge.lerp(Color(0.7, 0.65, 0.58), 0.5), 0.09, 3.2, 1.8, 0.32)
		"impacto":
			shake_requested.emit(0.50 if is_boss else 0.34)
			var impact_pos := _marker.global_position
			var aoe_r := float(_move["aoe"])
			if vfx != null:
				vfx.spawn_shockwave_ring(impact_pos, aoe_r, _vfx_core, _vfx_edge, 0.46, 16 if is_boss else 10)
				# Extra layered shockwave / Holy Fire Pillar / Eclipse Pillar per boss & zealot!
				if _style in ["grand_inquisitor", "flail_zealot"]:
					var p_h := 3.6 if _style == "grand_inquisitor" else 2.2
					vfx.spawn_flame_pillar(impact_pos, aoe_r * 0.48, p_h, _vfx_core, _vfx_edge, 0.58)
				elif _style == "eclipse_lord":
					vfx.spawn_flame_pillar(impact_pos, aoe_r * 0.52, 3.8, _vfx_core, Color(0.08, 0.01, 0.06), 0.60)
				elif _style in ["titan_quake", "butcher_cleave"]:
					vfx.spawn_shockwave_ring(impact_pos, aoe_r * 0.62, Color(1.0, 0.95, 0.80), _vfx_core, 0.30, 8)
				if _style == "slug_bile":
					vfx.spawn_burst_particles(impact_pos + Vector3(0.0, 0.3, 0.0), 14, _vfx_core, 0.14, 5.2, 4.8, 0.55)
			var d := player.global_position - impact_pos
			if Vector2(d.x, d.z).length() < aoe_r:
				player.receive_hit(_move_damage(), impact_pos)
		"tiro":
			_shoot(_act_dir)
			if vfx != null:
				var muzzle := global_position + _act_dir * (radius + 0.4) + Vector3(0.0, _top_y * 0.55, 0.0)
				vfx.spawn_muzzle_flash(muzzle, _vfx_core, 3.8 if _style == "witch_cast" else 2.8)
				vfx.spawn_burst_particles(muzzle, 7, _vfx_core, 0.075, 4.2, 1.8, 0.28, 3.5)
				if _style == "witch_cast":
					vfx.spawn_shockwave_ring(global_position, 1.4, _vfx_core, _vfx_edge, 0.30, 0)
		"leque":
			for i in range(-2, 3):
				_shoot(_act_dir.rotated(Vector3.UP, float(i) * 0.24))
			if vfx != null:
				var muzzle := global_position + _act_dir * (radius + 0.45) + Vector3(0.0, _top_y * 0.52, 0.0)
				vfx.spawn_muzzle_flash(muzzle, _vfx_core, 4.4)
				vfx.spawn_burst_particles(muzzle, 12, _vfx_core, 0.095, 5.0, 2.4, 0.40)
				vfx.spawn_shockwave_ring(global_position, radius * 2.0 + 0.8, _vfx_core, _vfx_edge, 0.36, 0)
				if _style in ["skull_rift", "eclipse_lord"]:
					vfx.spawn_enemy_slash(strike_origin, _act_dir, slash_sz * 1.1, _vfx_core, _vfx_edge, slash_pat, 0.26)
		"anel":
			shake_requested.emit(0.38)
			for i in 12:
				_shoot(Vector3.RIGHT.rotated(Vector3.UP, TAU * float(i) / 12.0))
			if vfx != null:
				vfx.spawn_shockwave_ring(global_position, radius * 2.5 + 1.8, _vfx_core, _vfx_edge, 0.52, 16)
		"invocar":
			_summons += 1
			if vfx != null:
				vfx.spawn_shockwave_ring(global_position, radius * 2.4 + 1.4, _vfx_core, _vfx_edge, 0.55, 14)
				vfx.spawn_cast_circle(global_position, radius * 2.2 + 1.0, _vfx_core, _vfx_edge, 0.90)
			summon_requested.emit(self, String(data.get("minion", "zumbi")), 3)

func _shoot(dir: Vector3) -> void:
	var p := EnemyProjectile3D.new()
	var p_kind := String(data.get("projectile", "chama_inquisidor"))
	p.setup(p_kind, dir, _move_damage(), player, state, vfx)
	get_parent().add_child(p)
	p.global_position = global_position + dir * (radius + 0.35) + Vector3(0.0, minf(_top_y * 0.54, 1.35), 0.0)

func _place_marker() -> void:
	_marker.visible = false
	_marker_mat.set_shader_parameter("base_color", _tele_col)
	_marker_mat.set_shader_parameter("rim_color", _vfx_core)
	_marker_mat.set_shader_parameter("progress", 0.0)
	if _move_id == "impacto":
		var r := float(_move["aoe"])
		var pm := PlaneMesh.new()
		pm.size = Vector2(r * 2.0, r * 2.0)
		_marker.mesh = pm
		_marker.rotation = Vector3.ZERO
		_marker.global_position = player.global_position * Vector3(1, 0, 1) + Vector3(0.0, 0.09, 0.0)
		_marker_mat.set_shader_parameter("shape_mode", 0.0)
		_marker.visible = true
	elif _move.has("speed"):
		var length := float(_move["speed"]) * float(_move["act"])
		var pm := PlaneMesh.new()
		pm.size = Vector2(radius * 2.0, length)
		_marker.mesh = pm
		_marker_mat.set_shader_parameter("shape_mode", 1.0)
		_marker.visible = true

func _update_marker(p: float) -> void:
	_marker_mat.set_shader_parameter("progress", p)
	if _move.has("speed"):
		var length := float(_move["speed"]) * float(_move["act"])
		_marker.rotation = Vector3(0.0, atan2(_act_dir.x, _act_dir.z), 0.0)
		_marker.global_position = global_position * Vector3(1, 0, 1) + _act_dir * length * 0.5 + Vector3(0.0, 0.09, 0.0)

# ------------------------------------------------------------------ 3-Phase Bespoke Mob Choreography

func _animate(move: Vector3, dir: Vector3) -> void:
	var look := _act_dir if st in [St.WINDUP, St.ACT, St.RECOVER] else dir
	if absf(look.x) > 0.08 and st != St.IDLE:
		sprite.flip_h = look.x < 0.0
	var f_sign := -1.0 if sprite.flip_h else 1.0
	var walk: Array = data["walk"]

	var pos_off := Vector3.ZERO
	var rot_z := 0.0
	var sc := Vector3.ONE

	if st == St.WINDUP:
		var wind := float(_move["windup"]) * (0.78 if _enraged() else 1.0)
		var wp := clampf(_t / maxf(0.05, wind), 0.0, 1.0)
		var res := _pose_windup(wp, f_sign)
		pos_off = res[0]
		rot_z = res[1]
		sc = res[2]
		sprite.frame = res[3]
	elif st == St.ACT:
		var act_dur := float(_move["act"])
		var ap := clampf(_t / maxf(0.05, act_dur), 0.0, 1.0)
		var res := _pose_act(ap, f_sign)
		pos_off = res[0]
		rot_z = res[1]
		sc = res[2]
		sprite.frame = res[3]
	elif st == St.RECOVER:
		var rec_dur := float(_move["recover"]) * (0.6 if _enraged() else 1.0)
		var rp := clampf(_t / maxf(0.05, rec_dur), 0.0, 1.0)
		var ease_back := 1.0 - pow(1.0 - rp, 2.0)
		pos_off = _end_offset.lerp(Vector3.ZERO, ease_back)
		rot_z = lerpf(_end_rot_z, 0.0, ease_back)
		sc = _end_scale.lerp(Vector3.ONE, ease_back)
		var rec_f := int(data.get("recover_frame", walk[0]))
		sprite.frame = rec_f if rp < 0.52 else int(walk[0])
	elif st == St.STAGGER:
		var sp := clampf(_t / 0.26, 0.0, 1.0)
		var kick := sin(sp * PI)
		pos_off = Vector3(_stagger_sign * kick * 0.16, 0.0, 0.0)
		rot_z = -_stagger_sign * deg_to_rad(18.0) * kick
		sc = Vector3(1.0 - 0.10 * kick, 1.0 + 0.10 * kick, 1.0)
		sprite.frame = int(walk[0])
	else:
		# Lively idle / chase walk cycle with subtle squash-bob & lean into motion
		if move.length() > 0.3:
			var spd := float(data["speed"])
			sprite.frame = int(walk[int(_anim * (3.0 + spd * 1.3)) % walk.size()])
			var step_wave := absf(sin(_anim * (4.2 + spd * 1.1)))
			pos_off.y = step_wave * (0.12 if _hover > 0.0 else 0.08)
			rot_z = -f_sign * deg_to_rad(4.5 if spd > 3.2 else 2.5) + sin(_anim * (4.2 + spd)) * deg_to_rad(2.5)
			sc = Vector3(1.0 + 0.03 * (1.0 - step_wave), 1.0 + 0.04 * step_wave, 1.0)
		else:
			sprite.frame = int(walk[0])
			var breath := sin(_anim * (3.4 if _hover > 0.0 else 2.4))
			pos_off.y = breath * (0.13 if _hover > 0.0 else 0.015)
			sc = Vector3(1.0 - 0.015 * breath, 1.0 + 0.02 * breath, 1.0)

	_rig.position = Vector3(pos_off.x, _hover + pos_off.y, pos_off.z)
	_rig.rotation.z = rot_z
	_rig.scale = sc

	var col := _tint
	if _enraged():
		col = col * Color(1.25, 0.72, 0.72)
	if st == St.WINDUP:
		var wind := float(_move["windup"]) * (0.78 if _enraged() else 1.0)
		var wp := clampf(_t / maxf(0.05, wind), 0.0, 1.0)
		var flash_col := _vfx_core * 1.45
		col = col.lerp(flash_col, (0.16 + 0.34 * wp) * (0.65 + 0.35 * sin(_t * 26.0)))
	elif st == St.ACT and _t < 0.09:
		col = col.lerp(_vfx_core * 1.5, 0.35)
	if _flash > 0.0:
		col = Color(2.4, 2.4, 2.4)
	sprite.modulate = Color(col.r, col.g, col.b, 1.0)

## Returns [pos_offset: Vector3, rot_z: float, scale: Vector3, frame: int]
func _pose_windup(w: float, f_sign: float) -> Array:
	var e := 1.0 - pow(1.0 - w, 2.0) # smooth ease-out pull-back
	var wframes: Array = data.get("windup_frames", [4])
	var wf := int(wframes[mini(wframes.size() - 1, int(floor(w * float(wframes.size()))))])
	var cf := int(data.get("charge_frame", 5))
	var pos := Vector3.ZERO
	var rot := 0.0
	var sc := Vector3.ONE
	var fr := wf

	match _style:
		"zombie_cleave":
			var jitter := sin(_t * 42.0) * 0.03 * e
			pos = Vector3(-f_sign * 0.18 * e + jitter, 0.0, 0.0)
			rot = f_sign * deg_to_rad(17.0 * e)
			sc = Vector3(1.0 - 0.06 * e, 1.0 + 0.08 * e, 1.0)
		"hound_pounce":
			pos = Vector3(-f_sign * 0.22 * e, -0.04 * e, 0.0)
			rot = f_sign * deg_to_rad(14.0 * e)
			sc = Vector3(1.0 + 0.22 * e, 1.0 - 0.26 * e, 1.0)
			fr = wf if w > 0.25 else int(data["walk"][0])
		"bone_pounce":
			var rattle := sin(_t * 58.0) * 0.055 * e
			pos = Vector3(-f_sign * 0.20 * e + rattle, -0.05 * e, 0.0)
			rot = f_sign * deg_to_rad(16.0 * e) + sin(_t * 50.0) * 0.06
			sc = Vector3(1.0 + 0.24 * e, 1.0 - 0.28 * e, 1.0)
		"gargoyle_dive":
			var flap := sin(_t * 22.0) * 0.07
			pos = Vector3(-f_sign * 0.22 * e, 0.62 * e + flap, 0.0)
			rot = f_sign * deg_to_rad(18.0 * e)
			sc = Vector3(1.0 + 0.18 * e, 1.0 + 0.10 * e, 1.0)
		"knight_heavy":
			pos = Vector3(-f_sign * 0.20 * e, 0.0, 0.0)
			rot = f_sign * deg_to_rad(20.0 * e)
			sc = Vector3(1.0 + 0.08 * e, 1.0 - 0.10 * e, 1.0)
		"hunter_snipe":
			pos = Vector3(-f_sign * 0.10 * e, -0.02 * e, 0.0)
			rot = f_sign * deg_to_rad(5.0 * e)
			sc = Vector3(1.0 + 0.05 * e, 1.0 - 0.07 * e, 1.0)
			fr = wf # frame 1: aiming crossbow!
		"witch_cast":
			var pulse := sin(_t * 20.0) * 0.04
			pos = Vector3(-f_sign * 0.08 * e, 0.34 * e + sin(_t * 9.0) * 0.04, 0.0)
			rot = f_sign * deg_to_rad(7.0 * e)
			sc = Vector3(1.0 - 0.05 * e + pulse, 1.0 + 0.09 * e - pulse, 1.0)
			fr = wf # frame 1: channeling twin purple/crimson magic!
		"flail_zealot":
			var whirl := sin(_t * 26.0) * deg_to_rad(14.0) * e
			pos = Vector3(-f_sign * 0.14 * e, absf(sin(_t * 13.0)) * 0.08 * e, 0.0)
			rot = f_sign * deg_to_rad(10.0 * e) + whirl
			sc = Vector3(1.0 + 0.07 * e, 1.0 + 0.06 * e, 1.0)
		"grand_inquisitor":
			var whirl := sin(_t * 24.0) * deg_to_rad(13.0) * e
			pos = Vector3(-f_sign * 0.16 * e, 0.18 * e, 0.0)
			rot = f_sign * deg_to_rad(12.0 * e) + whirl
			sc = Vector3(1.0 + 0.10 * e, 1.0 + 0.14 * e, 1.0)
		"wind_fencer":
			pos = Vector3(-f_sign * 0.28 * e, -0.04 * e, 0.0)
			rot = f_sign * deg_to_rad(16.0 * e)
			sc = Vector3(1.0 + 0.12 * e, 1.0 - 0.14 * e, 1.0)
		"butcher_cleave":
			var tremble := sin(_t * 36.0) * 0.03 * e
			pos = Vector3(-f_sign * 0.24 * e + tremble, 0.10 * e, 0.0)
			rot = f_sign * deg_to_rad(23.0 * e)
			sc = Vector3(1.0 + 0.14 * e, 1.0 + 0.14 * e, 1.0)
		"serpent_strike":
			if _move_id == "investida":
				# Drops into coiled pure-serpent slither form (frame 2)!
				pos = Vector3(-f_sign * 0.24 * e, -0.04 * e, 0.0)
				rot = f_sign * deg_to_rad(14.0 * e)
				sc = Vector3(1.0 + 0.22 * e, 1.0 - 0.24 * e, 1.0)
				fr = cf
			else:
				pos = Vector3(-f_sign * 0.20 * e, 0.08 * e, 0.0)
				rot = f_sign * deg_to_rad(19.0 * e)
				sc = Vector3(1.0 - 0.08 * e, 1.0 + 0.14 * e, 1.0)
		"centaur_lance":
			if _move_id == "investida":
				# Dramatic warhorse rear-up!
				pos = Vector3(-f_sign * 0.24 * e, 0.30 * e, 0.0)
				rot = f_sign * deg_to_rad(25.0 * e)
				sc = Vector3(1.0 - 0.06 * e, 1.0 + 0.12 * e, 1.0)
			else:
				pos = Vector3(-f_sign * 0.18 * e, 0.08 * e, 0.0)
				rot = f_sign * deg_to_rad(18.0 * e)
				sc = Vector3(1.0 + 0.06 * e, 1.0 - 0.06 * e, 1.0)
		"slug_bile":
			# Grotesque bloated heaving shudder before acid vomit
			var heave := sin(_t * 20.0) * e
			pos = Vector3(-f_sign * 0.14 * e, 0.0, 0.0)
			rot = f_sign * deg_to_rad(10.0 * e + 5.0 * heave)
			sc = Vector3(1.0 + 0.20 * e + 0.10 * heave, 1.0 - 0.14 * e - 0.08 * heave, 1.0)
		"skull_rift":
			# Calm, lethal, regal pull-back before spatial cleave
			pos = Vector3(-f_sign * 0.22 * e, 0.04 * e, 0.0)
			rot = f_sign * deg_to_rad(14.0 * e)
			sc = Vector3(1.0 - 0.05 * e, 1.0 + 0.07 * e, 1.0)
		"titan_quake":
			var tremor := sin(_t * 38.0) * 0.045 * e
			pos = Vector3(-f_sign * 0.22 * e + tremor, 0.14 * e, 0.0)
			rot = f_sign * deg_to_rad(21.0 * e)
			sc = Vector3(1.0 + 0.18 * e, 1.0 + 0.16 * e, 1.0)
		"eclipse_lord":
			pos = Vector3(-f_sign * 0.20 * e, 0.82 * e + sin(_t * 14.0) * 0.06, 0.0)
			rot = f_sign * deg_to_rad(16.0 * e)
			sc = Vector3(1.0 + 0.15 * e, 1.0 + 0.12 * e, 1.0)
	# For ground slams ("impacto"), leap UP during the final 30% of windup so touchdown hits EXACTLY at ACT t=0!
	if _move_id == "impacto" and w > 0.68:
		var jp := (w - 0.68) / 0.32
		var jump_h := 1.25 if _style == "titan_quake" else (0.85 if _style in ["butcher_cleave", "eclipse_lord", "grand_inquisitor"] else 0.58)
		pos.y += sin(jp * PI * 0.85) * jump_h
		sc = sc.lerp(Vector3(0.86, 1.22, 1.0), jp)
		rot = lerpf(rot, f_sign * deg_to_rad(24.0), jp)
	return [pos, rot, sc, fr]

func _pose_act(a: float, f_sign: float) -> Array:
	var snap := 1.0 - pow(1.0 - a, 3.0) # explosive fast snap-out
	var settle := sin(a * PI)
	var aframes: Array = data.get("act_frames", [5, 6])
	var af := int(aframes[mini(aframes.size() - 1, int(floor(a * float(aframes.size()))))])
	var cf := int(data.get("charge_frame", af))
	var pos := Vector3.ZERO
	var rot := 0.0
	var sc := Vector3.ONE
	var fr := cf if _move.has("speed") else af
	if _move_id in ["tiro", "leque", "anel"] and data.has("cast_frame"):
		fr = int(data["cast_frame"])

	# Move-specific signature motion arcs layered with mob personality
	if _move_id == "bote":
		if _style == "gargoyle_dive":
			# Steep hawk swoop-dive from high windup down low then pull back up
			var dive_y := lerpf(0.62, -0.26, sin(a * PI))
			pos = Vector3(f_sign * 0.34 * settle, dive_y, 0.0)
			rot = -f_sign * deg_to_rad(28.0 * sin(a * PI))
			sc = Vector3(1.0 + 0.18 * settle, 1.0 - 0.14 * settle, 1.0)
		else:
			# Parabolic hound / skeleton-dog mid-air pounce arc
			var jump_h := 0.96 if _style == "bone_pounce" else 0.84
			var pitch := lerpf(16.0, -26.0, a)
			pos = Vector3(f_sign * 0.28 * settle, sin(a * PI) * jump_h, 0.0)
			rot = f_sign * deg_to_rad(pitch)
			sc = Vector3(1.0 + 0.24 * settle, 1.0 - 0.16 * settle, 1.0)
	elif _move_id == "investida":
		if _style == "centaur_lance":
			var gallop := absf(sin(a * PI * 4.0))
			pos = Vector3(f_sign * 0.30, gallop * 0.22, 0.0)
			rot = -f_sign * deg_to_rad(14.0 + gallop * 6.0)
			sc = Vector3(1.0 + 0.16, 1.0 - 0.10 + gallop * 0.06, 1.0)
		elif _style == "serpent_strike":
			var slither := sin(a * PI * 5.0) * 0.10
			pos = Vector3(f_sign * 0.36, 0.04, slither)
			rot = -f_sign * deg_to_rad(16.0)
			sc = Vector3(1.26, 0.78, 1.0)
		elif _style == "wind_fencer":
			pos = Vector3(f_sign * 0.44, 0.06, 0.0)
			rot = -f_sign * deg_to_rad(12.0)
			sc = Vector3(1.28, 0.84, 1.0)
		elif _style == "skull_rift":
			pos = Vector3(f_sign * 0.40, 0.12 * settle, 0.0)
			rot = -f_sign * deg_to_rad(20.0)
			sc = Vector3(1.22, 0.88, 1.0)
		elif _style == "eclipse_lord":
			pos = Vector3(f_sign * 0.42, 0.40 * (1.0 - a * 0.5), 0.0)
			rot = -f_sign * deg_to_rad(22.0)
			sc = Vector3(1.24, 0.88, 1.0)
		else:
			var stomp := absf(sin(a * PI * 3.0))
			pos = Vector3(f_sign * 0.32, stomp * 0.20, 0.0)
			rot = -f_sign * deg_to_rad(16.0)
			sc = Vector3(1.18, 0.88, 1.0)
	elif _move_id == "impacto":
		# Crushing touchdown impact right at a=0 synced with shockwave & camera shake!
		var squash := pow(1.0 - a, 1.5)
		pos = Vector3(f_sign * (0.38 * (1.0 - a * 0.25)), 0.0, 0.0)
		rot = -f_sign * deg_to_rad(28.0 * (1.0 - a * 0.30))
		sc = Vector3(1.0 + 0.34 * squash, 1.0 - 0.30 * squash, 1.0)
	elif _move_id in ["tiro", "leque", "anel", "invocar"]:
		if _style == "hunter_snipe":
			# Sharp backward crossbow kick recoil
			var kick := sin(minf(1.0, a * 1.6) * PI)
			pos = Vector3(-f_sign * 0.26 * kick, 0.0, 0.0)
			rot = f_sign * deg_to_rad(13.0 * kick)
			sc = Vector3(1.0 + 0.12 * kick, 1.0 - 0.10 * kick, 1.0)
		elif _style == "slug_bile":
			# Convulsive forward acid spew
			pos = Vector3(f_sign * 0.34 * snap, 0.0, 0.0)
			rot = -f_sign * deg_to_rad(16.0 * snap)
			sc = Vector3(1.0 + 0.24 * settle, 1.0 - 0.20 * settle, 1.0)
		elif _move_id in ["anel", "invocar"]:
			# Boss nova / summoning roar
			pos = Vector3(0.0, 0.28 * settle, 0.0)
			rot = f_sign * deg_to_rad(10.0 * settle)
			sc = Vector3(1.0 + 0.24 * settle, 1.0 + 0.18 * settle, 1.0)
		else:
			# Witch / Skull Knight / Serpent / Eclipse cast thrust forward
			pos = Vector3(f_sign * 0.30 * snap, (0.28 if _style == "witch_cast" else 0.12) * (1.0 - a * 0.4), 0.0)
			rot = -f_sign * deg_to_rad(12.0 * snap)
			sc = Vector3(1.0 + 0.14 * settle, 1.0 - 0.10 * settle, 1.0)
	else:
		# Melee "golpe" — tailored per mob archetype!
		match _style:
			"wind_fencer":
				# Rapid triple-jab thrust vibration
				var jab := absf(sin(a * PI * 3.0))
				pos = Vector3(f_sign * (0.26 + 0.28 * jab), 0.02, 0.0)
				rot = -f_sign * deg_to_rad(14.0 + 6.0 * jab)
				sc = Vector3(1.0 + 0.22 * jab, 1.0 - 0.12 * jab, 1.0)
			"butcher_cleave", "titan_quake":
				# Brutal overhead guillotine chop
				pos = Vector3(f_sign * 0.48 * snap, 0.0, 0.0)
				rot = -f_sign * deg_to_rad(28.0 * snap)
				sc = Vector3(1.0 + 0.24 * settle, 1.0 - 0.22 * settle, 1.0)
			"skull_rift", "eclipse_lord":
				# Sweeping horizontal dimensional / shadow cleave
				pos = Vector3(f_sign * 0.54 * snap, 0.16 * settle, 0.0)
				rot = -f_sign * deg_to_rad(24.0 * snap)
				sc = Vector3(1.0 + 0.22 * settle, 1.0 - 0.12 * settle, 1.0)
			"flail_zealot", "grand_inquisitor":
				# Wide flail follow-through arc
				pos = Vector3(f_sign * 0.42 * snap, 0.06 * settle, 0.0)
				rot = -f_sign * deg_to_rad(26.0 * snap)
				sc = Vector3(1.0 + 0.18 * settle, 1.0 - 0.14 * settle, 1.0)
			"hound_pounce", "bone_pounce":
				# Snappy lunging jaw bite
				pos = Vector3(f_sign * 0.46 * snap, 0.26 * settle, 0.0)
				rot = -f_sign * deg_to_rad(22.0 * snap)
				sc = Vector3(1.0 + 0.24 * settle, 1.0 - 0.16 * settle, 1.0)
			_:
				# Zombie / Knight / Gargoyle / Serpent / Centaur / Conde crisp forward cleave
				pos = Vector3(f_sign * 0.44 * snap, 0.04 * settle, 0.0)
				rot = -f_sign * deg_to_rad(22.0 * snap)
				sc = Vector3(1.0 + 0.16 * settle, 1.0 - 0.14 * settle, 1.0)

	return [pos, rot, sc, fr]
