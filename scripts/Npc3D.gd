extends Node3D
class_name Npc3D

@export var npc_id: String = ""
@export var display_name: String = ""
@export var role_title: String = ""
@export var greeting: String = ""
@export var has_shop: bool = false
@export var is_follower: bool = false

var sprite: Sprite3D
var follow_target: Node3D
var _base_y: float = 0.0
var _half_h: float = 0.0
var _t: float = 0.0

func setup(
	id: String,
	p_name: String,
	p_role: String,
	p_greeting: String,
	tex_path: String,
	pixel_size: float,
	p_shop: bool = false,
	p_follower: bool = false
) -> void:
	npc_id = id
	display_name = p_name
	role_title = p_role
	greeting = p_greeting
	has_shop = p_shop
	is_follower = p_follower

	add_to_group("npc")

	sprite = Sprite3D.new()
	sprite.texture = load(tex_path)
	sprite.pixel_size = pixel_size
	sprite.centered = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if sprite.texture != null:
		_half_h = float(sprite.texture.get_height()) * pixel_size * 0.5
		_base_y = _half_h
		if is_follower:
			_base_y += 0.62
		sprite.position = Vector3(0.0, _base_y, 0.0)
	add_child(sprite)

func get_label_world_pos() -> Vector3:
	var cur_y := sprite.position.y if sprite != null else _base_y
	return global_position + Vector3(0.0, cur_y + _half_h + 0.18, 0.0)

func get_label_color() -> Color:
	return Color(0.76, 0.92, 0.98) if npc_id == "puck" else Color(0.96, 0.88, 0.72)

func _process(delta: float) -> void:
	_t += delta
	if is_follower and follow_target != null:
		# Puck hovers peacefully beside Guts with zero harsh glow
		var desired := follow_target.global_position + Vector3(-1.05, 0.0, -0.45)
		global_position = global_position.lerp(desired, 1.0 - exp(-4.2 * delta))
		sprite.position.y = _base_y + sin(_t * 3.8) * 0.12
		sprite.flip_h = follow_target.global_position.x < global_position.x
	elif sprite != null:
		# Subtle alive breathing bob
		sprite.position.y = _base_y + sin(_t * 2.1 + global_position.x) * 0.016
