extends CharacterBody3D
class_name Enemy3D

## Generic HD-2D enemy: chase -> readable windup -> attack -> recover. Moves come from EnemyDb.

signal died(enemy: Enemy3D)
signal damaged(enemy: Enemy3D, amount: int, is_crit: bool, hit_pos: Vector3)
signal summon_requested(enemy: Enemy3D, minion: String, amount: int)
signal shake_requested(amount: float)

enum St { IDLE, CHASE, WINDUP, ACT, RECOVER, STAGGER, DEAD }

const GRAVITY := 24.0
const AGGRO_RANGE := 9.5

static var _sheet_cache: Dictionary = {}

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
var st: St = St.IDLE
var sprite: Sprite3D

var _moves: Array = []
var _move: Dictionary = {}
var _move_id: String = ""
var _t: float = 0.0
var _cooldown: float = 0.0
var _anim: float = 0.0
var _flash: float = 0.0
var _act_dir: Vector3 = Vector3.RIGHT
var _hit_done: bool = false
var _knock: Vector3 = Vector3.ZERO
var _base_y: float = 0.0
var _top_y: float = 2.0
var _tint: Color = Color.WHITE
var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D
var _strafe: float = 1.0
var _stuck: float = 0.0
var _detour: float = 0.0
var _summons: int = 0

func setup(id: String, tier: int, rank: String, p_player: Player3D, p_state: GameStateData) -> void:
	enemy_id = id
	data = EnemyDb.ENEMIES[id]
	player = p_player
	state = p_state
	is_elite = rank == "elite"
	is_boss = rank == "boss"
	display_name = String(data["name"])
	add_to_group("enemy")
	var t := float(maxi(tier, 1) - 1)
	var hp_mult := (1.0 + 0.34 * t) * (4.6 if is_boss else (2.2 if is_elite else 1.0))
	var dmg_mult := (1.0 + 0.20 * t) * (1.15 if is_boss or is_elite else 1.0)
	# Apostles are already heavy stat-blocks: as elites they only need a small bump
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
	sprite = Sprite3D.new()
	sprite.texture = sheet["tex"]
	sprite.hframes = int(data["frames"])
	sprite.pixel_size = px
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.modulate = _tint
	_base_y = (float(sheet["cell_h"]) * 0.5 - 2.0) * px + float(data.get("hover", 0.0))
	_top_y = float(data["height"]) * size + float(data.get("hover", 0.0))
	sprite.position.y = _base_y
	add_child(sprite)

	if is_elite or is_boss:
		var aura := OmniLight3D.new()
		aura.light_color = Color(1.0, 0.22, 0.20)
		aura.light_energy = 1.3
		aura.omni_range = 4.2
		aura.position = Vector3(0.0, 1.2, 0.6)
		add_child(aura)

	_marker_mat = StandardMaterial3D.new()
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker_mat.albedo_color = Color(0.95, 0.12, 0.10, 0.34)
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
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(0.5, 0.05, 0.06, 0.0), 0.55)
	tw.parallel().tween_property(sprite, "position:y", _base_y - 0.35, 0.55)
	tw.tween_callback(queue_free)
	died.emit(self)

func _enter(next: St) -> void:
	st = next
	_t = 0.0
	if next != St.WINDUP:
		_marker.visible = false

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
		_update_marker(clampf(_t / wind, 0.0, 1.0))
		# Keep tracking only in the first half, so a late dodge always works
		if _t < wind * 0.5:
			_act_dir = dir
		if _t >= wind:
			_hit_done = false
			_start_act()
			_enter(St.ACT)
	elif st == St.ACT:
		if _move.has("speed"):
			move = _act_dir * float(_move["speed"])
			if not _hit_done and dist < radius + 0.75:
				_hit_done = player.receive_hit(_move_damage(), global_position)
		elif _move_id == "golpe":
			move = _act_dir * 2.2
		if _t >= float(_move["act"]):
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
	# Slide around obstacles: when barely moving, sidestep for a moment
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

func _start_act() -> void:
	match _move_id:
		"golpe":
			var to := player.global_position - global_position
			to.y = 0.0
			if to.length() < radius + 1.85 and to.normalized().dot(_act_dir) > 0.1:
				player.receive_hit(_move_damage(), global_position)
		"impacto":
			shake_requested.emit(0.45)
			var d := player.global_position - _marker.global_position
			if Vector2(d.x, d.z).length() < float(_move["aoe"]):
				player.receive_hit(_move_damage(), _marker.global_position)
		"tiro":
			_shoot(_act_dir)
		"leque":
			for i in range(-2, 3):
				_shoot(_act_dir.rotated(Vector3.UP, float(i) * 0.24))
		"anel":
			shake_requested.emit(0.35)
			for i in 12:
				_shoot(Vector3.RIGHT.rotated(Vector3.UP, TAU * float(i) / 12.0))
		"invocar":
			_summons += 1
			summon_requested.emit(self, String(data.get("minion", "zumbi")), 3)

func _shoot(dir: Vector3) -> void:
	var p := EnemyProjectile3D.new()
	p.setup(String(data.get("projectile", "fogo")), dir, _move_damage(), player, state)
	get_parent().add_child(p)
	p.global_position = global_position + dir * (radius + 0.3) + Vector3(0.0, 1.0, 0.0)

func _place_marker() -> void:
	_marker.visible = false
	if _move_id == "impacto":
		var r := float(_move["aoe"])
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = 0.02
		cm.radial_segments = 28
		_marker.mesh = cm
		_marker.rotation = Vector3.ZERO
		_marker.global_position = player.global_position * Vector3(1, 0, 1) + Vector3(0.0, 0.09, 0.0)
		_marker.visible = true
	elif _move.has("speed"):
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 1.8, 0.02, float(_move["speed"]) * float(_move["act"]))
		_marker.mesh = bm
		_marker.visible = true

func _update_marker(p: float) -> void:
	_marker_mat.albedo_color.a = 0.16 + 0.34 * p
	if _move.has("speed"):
		var length := float(_move["speed"]) * float(_move["act"])
		_marker.rotation = Vector3(0.0, atan2(_act_dir.x, _act_dir.z), 0.0)
		_marker.global_position = global_position * Vector3(1, 0, 1) + _act_dir * length * 0.5 + Vector3(0.0, 0.09, 0.0)

func _animate(move: Vector3, dir: Vector3) -> void:
	var look := _act_dir if st == St.WINDUP or st == St.ACT else dir
	if absf(look.x) > 0.08 and st != St.IDLE:
		sprite.flip_h = look.x < 0.0
	var walk: Array = data["walk"]
	var bob := 0.0
	if st == St.ACT or (st == St.WINDUP and _t > 0.12) or (st == St.RECOVER and _t < 0.2):
		sprite.frame = int(data["attack"])
	elif move.length() > 0.3:
		sprite.frame = int(walk[int(_anim * (3.0 + float(data["speed"]) * 1.3)) % walk.size()])
		bob = absf(sin(_anim * (4.0 + float(data["speed"])))) * 0.07
	else:
		sprite.frame = int(walk[0])
		bob = sin(_anim * 2.2) * 0.015
	if data.has("hover"):
		bob = sin(_anim * 3.4) * 0.12
	var lean := 0.0
	if st == St.WINDUP:
		lean = -0.16
	elif st == St.ACT:
		lean = 0.26
	sprite.position = Vector3(lean * signf(_act_dir.x), _base_y + bob, 0.0)

	var col := _tint
	if _enraged():
		col = col * Color(1.25, 0.72, 0.72)
	if st == St.WINDUP:
		col = col.lerp(Color(1.9, 0.75, 0.60), 0.35 + 0.35 * sin(_t * 26.0))
	if _flash > 0.0:
		col = Color(2.4, 2.4, 2.4)
	sprite.modulate = Color(col.r, col.g, col.b, 1.0)
