extends CharacterBody3D
class_name Player3D

signal attack_hit_check(origin: Vector3, dir: Vector3, reach: float, damage: int, is_crit: bool, combo_step: int)
signal cannon_fired(origin: Vector3, dir: Vector3, damage: int, is_crit: bool)
signal crossbow_fired(origin: Vector3, dir: Vector3, damage: int, is_crit: bool)
signal camera_shake_requested(amount: float)
signal died

const WALK_SPEED: float = 4.6
const RUN_SPEED: float = 6.9
const ROLL_SPEED: float = 10.2
const GRAVITY: float = 24.0
const SPRITE_PIXEL_SIZE: float = 0.0112

var state: GameStateData
var sprite: Sprite3D
var rage_light: OmniLight3D

var facing_right: bool = true
var action_state: String = "idle" # idle, walk, run, roll, attack, cannon, crossbow
var action_timer: float = 0.0
var action_duration: float = 0.0
var combo_step: int = 0
var _active_combo_step: int = 0
var combo_reset_timer: float = 0.0
var roll_dir: Vector3 = Vector3.RIGHT
var _anim_time: float = 0.0
var _attack_hit_applied: bool = false
var _cannon_shot_fired: bool = false
var _crossbow_shot_fired: bool = false

# Set every frame by Main according to the stage terrain (swamp, wind...)
var speed_mult: float = 1.0
var external_push: Vector3 = Vector3.ZERO
var _invuln: float = 0.0
var _hurt_flash: float = 0.0
var _knock: Vector3 = Vector3.ZERO

var _textures: Dictionary = {}
var _frame_counts: Dictionary = {
	"hero_idle": 4,
	"hero_walk": 6,
	"hero_run": 6,
	"hero_roll": 4,
	"hero_attack": 5,
	"hero_attack_combo": 6,
	"hero_cannon": 3,
	"hero_crossbow": 3,
	"hero_rage": 4,
	"hero_rage_run": 6,
	"hero_rage_roll": 4,
	"hero_rage_attack": 5,
	"hero_rage_attack_combo": 6,
	"hero_rage_cannon": 3,
	"hero_rage_crossbow": 3,
}
var _current_tex_key: String = ""
# Transparent rows under the feet of each sheet, so every animation stands exactly on the ground
var _foot_pad: Dictionary = {}

func setup(game_state: GameStateData) -> void:
	state = game_state
	floor_snap_length = 0.55
	floor_max_angle = deg_to_rad(46.0)
	floor_stop_on_slope = true
	# Own layer: enemies (mask 1) never body-block Guts, only the world does
	collision_layer = 4
	collision_mask = 1

	# Capsule collider for smooth stepping over the 3D stone bridge arch
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.825, 0.0)
	add_child(col)

	# Preload Guts sprite sheets
	for key in _frame_counts.keys():
		var t: Texture2D = load("res://assets/hero/%s.png" % key)
		_textures[key] = t
		_foot_pad[key] = _measure_bottom_pad(t)

	# Main HD-2D Sprite3D receiving dynamic lights & casting real 3D shadows!
	sprite = Sprite3D.new()
	sprite.pixel_size = SPRITE_PIXEL_SIZE
	sprite.centered = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(sprite)

	# Berserker Rage crimson point light (off by default)
	rage_light = OmniLight3D.new()
	rage_light.position = Vector3(0.0, 1.15, 0.3)
	rage_light.light_color = Color(0.95, 0.16, 0.20)
	rage_light.light_energy = 0.0
	rage_light.omni_range = 6.5
	add_child(rage_light)

	_apply_texture("hero_idle")

func _measure_bottom_pad(tex: Texture2D) -> int:
	if tex == null:
		return 0
	var img := tex.get_image()
	if img == null:
		return 0
	if img.is_compressed():
		img.decompress()
	var used := img.get_used_rect()
	if used.size.y <= 0:
		return 0
	return img.get_height() - used.end.y

func _apply_texture(key: String) -> void:
	if _current_tex_key == key:
		return
	_current_tex_key = key
	var tex: Texture2D = _textures.get(key)
	if tex != null:
		sprite.texture = tex
		sprite.hframes = int(_frame_counts.get(key, 1))
		sprite.frame = 0
		# Sheets have different heights/bottom padding: anchor the feet (lowest opaque row) at y = 0
		var h := float(tex.get_height())
		var pad := float(_foot_pad.get(key, 0))
		sprite.position = Vector3(0.0, (h * 0.5 - pad) * SPRITE_PIXEL_SIZE, 0.0)

func _physics_process(delta: float) -> void:
	if state == null:
		return

	_anim_time += delta
	_invuln = maxf(0.0, _invuln - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_knock = _knock.move_toward(Vector3.ZERO, 22.0 * delta)

	if action_state == "dead":
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = velocity.y - GRAVITY * delta if not is_on_floor() else 0.0
		move_and_slide()
		return

	# Passive stamina & rage decay
	if state.rage_timer > 0.0:
		state.rage_timer = maxf(0.0, state.rage_timer - delta)
		rage_light.light_energy = 3.2 + sin(_anim_time * 10.0) * 0.65
		state.stats_changed.emit()
	else:
		rage_light.light_energy = 0.0

	if action_state != "roll":
		var regen := 26.0 if action_state == "idle" else 16.0
		if state.stamina < state.max_stamina:
			state.stamina = minf(state.max_stamina, state.stamina + regen * delta)
			state.stats_changed.emit()

	if combo_reset_timer > 0.0:
		combo_reset_timer = maxf(0.0, combo_reset_timer - delta)
		if combo_reset_timer <= 0.0:
			combo_step = 0

	# Gravity
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if state.ui_open:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_update_animation(delta)
		return

	# Read movement input
	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	# Action state machine
	if action_state == "roll":
		action_timer += delta
		velocity.x = roll_dir.x * ROLL_SPEED
		velocity.z = roll_dir.z * ROLL_SPEED
		if action_timer >= action_duration:
			action_state = "idle"
	elif action_state == "attack":
		action_timer += delta
		var lunge := (2.6 if _active_combo_step == 3 else 1.4) * maxf(0.0, 1.0 - (action_timer / action_duration) * 1.4)
		velocity.x = (1.0 if facing_right else -1.0) * lunge
		velocity.z = input_vec.y * 1.2
		if not _attack_hit_applied and action_timer >= action_duration * 0.34:
			_attack_hit_applied = true
			_emit_sword_strike()
		if action_timer >= action_duration:
			action_state = "idle"
	elif action_state == "cannon":
		action_timer += delta
		# Fire & recoil synced to frame 1 (blast) -> frame 2 (smoking recoil)
		var fire_t := action_duration * 0.34
		var recoil := (-2.4 if facing_right else 2.4) if (action_timer >= fire_t and action_timer < action_duration * 0.72) else 0.0
		velocity.x = recoil
		velocity.z = 0.0
		if not _cannon_shot_fired and action_timer >= fire_t:
			_cannon_shot_fired = true
			_emit_cannon_shot()
		if action_timer >= action_duration:
			action_state = "idle"
	elif action_state == "crossbow":
		action_timer += delta
		velocity.x = input_vec.x * 1.6
		velocity.z = input_vec.y * 1.6
		if not _crossbow_shot_fired and action_timer >= action_duration * 0.30:
			_crossbow_shot_fired = true
			_emit_crossbow_shot()
		if action_timer >= action_duration:
			action_state = "idle"
	else:
		# Free movement
		if input_vec.length() > 0.08:
			if absf(input_vec.x) > 0.05:
				facing_right = input_vec.x > 0.0
			var sprinting := Input.is_action_pressed("sprint") and state.stamina > 6.0
			var spd := RUN_SPEED if sprinting else WALK_SPEED
			if sprinting:
				state.stamina = maxf(0.0, state.stamina - 14.0 * delta)
				state.stats_changed.emit()
			velocity.x = input_vec.x * spd
			velocity.z = input_vec.y * spd
			action_state = "run" if sprinting else "walk"
		else:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			action_state = "idle"

		# Combat triggers
		if Input.is_action_just_pressed("roll"):
			trigger_roll(input_vec)
		elif Input.is_action_just_pressed("attack"):
			trigger_sword_combo()
		elif Input.is_action_just_pressed("cannon"):
			trigger_cannon()
		elif Input.is_action_just_pressed("crossbow"):
			trigger_crossbow()
		elif Input.is_action_just_pressed("rage"):
			trigger_rage()

	if action_state != "roll":
		velocity.x *= speed_mult
		velocity.z *= speed_mult
	velocity.x += external_push.x + _knock.x
	velocity.z += external_push.z + _knock.z
	move_and_slide()
	velocity.x -= external_push.x + _knock.x
	velocity.z -= external_push.z + _knock.z
	_update_animation(delta)

func is_alive() -> bool:
	return action_state != "dead"

## Damage from enemies. Returns false when dodged (roll / post-hit invulnerability).
func receive_hit(amount: int, from_pos: Vector3) -> bool:
	if state == null or action_state in ["roll", "dead"] or _invuln > 0.0:
		return false
	_invuln = 0.55
	var away := global_position - from_pos
	away.y = 0.0
	_knock = away.normalized() * 5.0
	camera_shake_requested.emit(0.30)
	_lose_hp(state.mitigate(amount))
	state.add_fury(4.0)
	return true

## Terrain damage (lava): ignores armour, knockback and invulnerability frames.
func receive_burn(amount: float) -> void:
	if action_state != "dead":
		_lose_hp(amount)

func _lose_hp(amount: float) -> void:
	state.hp = maxf(0.0, state.hp - amount)
	_hurt_flash = 0.14
	state.stats_changed.emit()
	if state.hp <= 0.0:
		action_state = "dead"
		state.rage_timer = 0.0
		rage_light.light_energy = 0.0
		_apply_texture("hero_idle")
		sprite.frame = 3
		sprite.modulate = Color(0.55, 0.16, 0.18)
		died.emit()

func revive() -> void:
	action_state = "idle"
	velocity = Vector3.ZERO
	_knock = Vector3.ZERO
	_invuln = 1.0
	sprite.modulate = Color.WHITE

func trigger_roll(input_vec: Vector2) -> void:
	if state.stamina < 18.0:
		return
	state.stamina -= 18.0
	state.stats_changed.emit()
	action_state = "roll"
	action_timer = 0.0
	action_duration = 0.34
	if input_vec.length() > 0.1:
		roll_dir = Vector3(input_vec.x, 0.0, input_vec.y).normalized()
		if absf(input_vec.x) > 0.05:
			facing_right = input_vec.x > 0.0
	else:
		roll_dir = Vector3(1.0 if facing_right else -1.0, 0.0, 0.0)

func trigger_sword_combo() -> void:
	if action_state in ["roll", "cannon", "crossbow"]:
		return
	action_state = "attack"
	_active_combo_step = combo_step
	action_timer = 0.0
	action_duration = 0.42 if _active_combo_step == 3 else 0.28
	_attack_hit_applied = false
	combo_reset_timer = 1.15

func _emit_sword_strike() -> void:
	var base := float(state.get_total_attack())
	var mults := [1.0, 1.12, 1.24, 1.55]
	var step := clampi(_active_combo_step, 0, 3)
	var mult: float = mults[step]
	var is_crit := randi_range(1, 100) <= state.get_total_crit()
	var dmg := int(round(base * mult * (1.65 if is_crit else 1.0) * randf_range(0.92, 1.08)))
	var dir := Vector3(1.0 if facing_right else -1.0, 0.0, 0.0)
	attack_hit_check.emit(global_position, dir, 2.65 if step == 3 else 2.25, dmg, is_crit, step)
	camera_shake_requested.emit(0.32 if step == 3 else 0.14)
	combo_step = (step + 1) % 4

func trigger_cannon() -> void:
	if state.cannon_ammo <= 0:
		state.toast_requested.emit("Sem balas de canhão! Compre com Rickert.", Color(0.95, 0.42, 0.38))
		return
	state.cannon_ammo -= 1
	state.stats_changed.emit()
	action_state = "cannon"
	action_timer = 0.0
	action_duration = 0.42
	_cannon_shot_fired = false

func _emit_cannon_shot() -> void:
	var is_crit := randi_range(1, 100) <= (state.get_total_crit() + 12)
	var dmg := int(round(float(state.get_total_attack()) * 2.1 * (1.5 if is_crit else 1.0)))
	var dir := Vector3(1.0 if facing_right else -1.0, 0.0, 0.0)
	var muzzle := global_position + Vector3(dir.x * 0.9, 1.15, 0.0)
	cannon_fired.emit(muzzle, dir, dmg, is_crit)
	camera_shake_requested.emit(0.55)

func trigger_crossbow() -> void:
	if state.crossbow_ammo <= 0:
		state.toast_requested.emit("Sem virotes de besta! Compre com Rickert.", Color(0.95, 0.42, 0.38))
		return
	state.crossbow_ammo -= 1
	state.stats_changed.emit()
	action_state = "crossbow"
	action_timer = 0.0
	action_duration = 0.24
	_crossbow_shot_fired = false

func _emit_crossbow_shot() -> void:
	var is_crit := randi_range(1, 100) <= state.get_total_crit()
	var dmg := int(round(float(state.get_total_attack()) * 0.72 * (1.5 if is_crit else 1.0)))
	var dir := Vector3(1.0 if facing_right else -1.0, 0.0, 0.0)
	var muzzle := global_position + Vector3(dir.x * 0.85, 1.12, 0.0)
	crossbow_fired.emit(muzzle, dir, dmg, is_crit)
	camera_shake_requested.emit(0.10)

func trigger_rage() -> void:
	if state.fury < 30.0 and state.rage_timer <= 0.0:
		state.toast_requested.emit("Fúria insuficiente (acerte golpes para carregar).", Color(0.95, 0.48, 0.40))
		return
	state.fury = maxf(0.0, state.fury - 30.0)
	state.rage_timer = 8.0
	state.sanity = maxf(10.0, state.sanity - 12.0)
	state.toast_requested.emit("FÚRIA DO ESPADACHIM NEGRO ATIVADA!", Color(0.96, 0.25, 0.28))
	state.stats_changed.emit()
	camera_shake_requested.emit(0.50)

func _update_animation(_delta: float) -> void:
	var raging := state.rage_timer > 0.0
	sprite.flip_h = not facing_right
	if _hurt_flash > 0.0:
		sprite.modulate = Color(2.0, 0.55, 0.50)
	elif _invuln > 0.0 and int(_anim_time * 18.0) % 2 == 0:
		sprite.modulate = Color(1.0, 0.82, 0.82)
	else:
		sprite.modulate = Color.WHITE

	match action_state:
		"roll":
			_apply_texture("hero_rage_roll" if raging else "hero_roll")
			var p := clampf(action_timer / maxf(0.01, action_duration), 0.0, 0.999)
			sprite.frame = int(floor(p * float(sprite.hframes)))
		"attack":
			var p := clampf(action_timer / maxf(0.01, action_duration), 0.0, 0.999)
			if _active_combo_step == 3:
				_apply_texture("hero_rage_attack" if raging else "hero_attack")
				sprite.frame = int(floor(p * float(sprite.hframes)))
			elif _active_combo_step == 1:
				# Upward rising slash (frames 3..5 of combo sheet)
				_apply_texture("hero_rage_attack_combo" if raging else "hero_attack_combo")
				sprite.frame = 3 + clampi(int(floor(p * 3.0)), 0, 2)
			else:
				# Heavy downward cleave (frames 0..2 of combo sheet)
				_apply_texture("hero_rage_attack_combo" if raging else "hero_attack_combo")
				sprite.frame = clampi(int(floor(p * 3.0)), 0, 2)
		"cannon":
			# Forward firing order: frame 0 (aim/pull cord) -> frame 1 (blast) -> frame 2 (smoking recoil)
			_apply_texture("hero_rage_cannon" if raging else "hero_cannon")
			var p := clampf(action_timer / maxf(0.01, action_duration), 0.0, 0.999)
			sprite.frame = clampi(int(floor(p * 3.0)), 0, 2)
		"crossbow":
			_apply_texture("hero_rage_crossbow" if raging else "hero_crossbow")
			var p := clampf(action_timer / maxf(0.01, action_duration), 0.0, 0.999)
			sprite.frame = clampi(int(floor(p * 3.0)), 0, 2)
		"run":
			_apply_texture("hero_rage_run" if raging else "hero_run")
			sprite.frame = int(floor(_anim_time * 11.5)) % sprite.hframes
		"walk":
			# Use the clean 6-frame run cycle at walking cadence (hero_walk.png has mismatched/headless frames 3..5)
			_apply_texture("hero_rage_run" if raging else "hero_run")
			sprite.frame = int(floor(_anim_time * 7.4)) % sprite.hframes
		_:
			_apply_texture("hero_rage" if raging else "hero_idle")
			if raging:
				sprite.frame = int(floor(_anim_time * 4.8)) % sprite.hframes
			elif state.hp < state.max_hp * 0.35:
				# Frame 3 of hero_idle.png is the blood-spattered wounded idle pose
				sprite.frame = 3
			else:
				# Clean breathing loop across frames 0..2 (never randomly flashing the bloody frame 3!)
				var idle_seq: Array[int] = [0, 1, 2, 1]
				sprite.frame = idle_seq[int(floor(_anim_time * 3.4)) % idle_seq.size()]
