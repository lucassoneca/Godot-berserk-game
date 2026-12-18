extends StaticBody3D
class_name HittableProp3D

signal prop_damaged(prop: HittableProp3D, amount: int, is_crit: bool, hit_pos: Vector3)
signal prop_interacted(prop: HittableProp3D)

@export var prop_kind: String = "dummy" # "dummy", "cart", "chest", "shrine"
@export var display_name: String = "Boneco de Treino"
@export var max_hp: int = 9999
@export var gold_reward: int = 25

var hp: int = 9999
var broken: bool = false
var opened: bool = false
var sprite: Sprite3D
var _sprite_top_y: float = 1.8
var _wobble_time: float = 0.0
var _wobble_dir: float = 1.0
var _flash_timer: float = 0.0

static var _cleaned_cart_tex: Texture2D = null

func setup(
	kind: String,
	p_name: String,
	tex_path: String,
	hframes: int,
	pixel_size: float,
	col_radius: float,
	p_max_hp: int = 100,
	p_gold: int = 25
) -> void:
	prop_kind = kind
	display_name = p_name
	max_hp = p_max_hp
	hp = p_max_hp
	gold_reward = p_gold

	add_to_group("hittable")
	if kind == "chest" or kind == "shrine":
		add_to_group("interactable")

	# Collision cylinder
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = col_radius
	cyl.height = 1.8
	col.shape = cyl
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)

	# 3D Sprite with real shading and cast shadow
	sprite = Sprite3D.new()
	var tex: Texture2D = load(tex_path)
	if kind == "cart" and tex != null:
		tex = _get_cleaned_cart_texture(tex)
	sprite.texture = tex
	sprite.hframes = hframes
	sprite.frame = 0
	sprite.pixel_size = pixel_size
	sprite.centered = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if sprite.texture != null:
		var img := sprite.texture.get_image()
		var bottom_pad := 0.0
		var top_pad := 0.0
		var fh := float(sprite.texture.get_height())
		if img != null:
			if img.is_compressed():
				img.decompress()
			var used := img.get_used_rect()
			if used.size.y > 0:
				bottom_pad = fh - float(used.end.y)
				top_pad = float(used.position.y)
		sprite.position = Vector3(0.0, (fh * 0.5 - bottom_pad) * pixel_size, 0.0)
		_sprite_top_y = (fh - bottom_pad - top_pad) * pixel_size
	add_child(sprite)

static func _get_cleaned_cart_texture(src_tex: Texture2D) -> Texture2D:
	if _cleaned_cart_tex != null:
		return _cleaned_cart_tex
	var img := src_tex.get_image()
	if img == null:
		return src_tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	# Strip the stray floating grey rectangle artifact between frame 1 and frame 2 (x=236..255, y=42..53)
	for y in range(42, mini(54, img.get_height())):
		for x in range(236, mini(256, img.get_width())):
			img.set_pixel(x, y, Color(0, 0, 0, 0))
	_cleaned_cart_tex = ImageTexture.create_from_image(img)
	return _cleaned_cart_tex

func should_show_label() -> bool:
	return prop_kind == "dummy" or prop_kind == "shrine"

func get_label_world_pos() -> Vector3:
	return global_position + Vector3(0.0, _sprite_top_y + 0.24, 0.0)

func get_label_color() -> Color:
	return Color(0.94, 0.87, 0.74) if prop_kind == "dummy" else Color(0.98, 0.48, 0.48)

func take_hit(damage: int, is_crit: bool, from_pos: Vector3) -> bool:
	if prop_kind == "chest" or prop_kind == "shrine":
		return false
	if broken:
		return false

	_flash_timer = 0.14
	_wobble_time = 0.42
	_wobble_dir = 1.0 if global_position.x >= from_pos.x else -1.0

	if prop_kind == "dummy":
		prop_damaged.emit(self, damage, is_crit, global_position + Vector3(0.0, 1.35, 0.0))
		return true

	if prop_kind == "cart":
		hp -= damage
		if hp <= 0:
			hp = 0
			broken = true
			if sprite.hframes >= 3:
				sprite.frame = 2
		elif hp < int(float(max_hp) * 0.6) and sprite.hframes >= 2:
			sprite.frame = 1
		prop_damaged.emit(self, damage, is_crit, global_position + Vector3(0.0, 1.05, 0.0))
		return true

	return false

func interact() -> void:
	if prop_kind == "chest" and not opened:
		opened = true
		# Frame 1 is the clean open-empty chest (frame 2 still shows loot inside + corner artifact)
		if sprite.hframes >= 2:
			sprite.frame = 1
	prop_interacted.emit(self)

func get_prompt() -> String:
	if prop_kind == "chest":
		return "" if opened else "[E] Abrir %s" % display_name
	if prop_kind == "shrine":
		return "[E] Examinar %s" % display_name
	return ""

func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if sprite != null:
			sprite.modulate = Color(2.2, 2.2, 2.2) if _flash_timer > 0.0 else Color(1, 1, 1)

	if _wobble_time > 0.0:
		_wobble_time = maxf(0.0, _wobble_time - delta)
		if sprite != null:
			var decay := _wobble_time / 0.42
			sprite.rotation.z = sin(_wobble_time * 38.0) * 0.16 * decay * _wobble_dir
	elif sprite != null and absf(sprite.rotation.z) > 0.001:
		sprite.rotation.z = 0.0
