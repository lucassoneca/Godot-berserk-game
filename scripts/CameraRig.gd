extends Node3D
class_name CameraRig

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 9.2, 11.4)
@export var pitch_degrees: float = -35.5
@export var smooth_speed: float = 6.5
@export var fov: float = 34.0

var target: Node3D
var camera: Camera3D
var shake_trauma: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.fov = fov
	camera.near = 0.2
	camera.far = 140.0
	camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	camera.current = true

	if target_path != NodePath():
		target = get_node_or_null(target_path) as Node3D

func set_target(node: Node3D) -> void:
	target = node
	if target != null:
		global_position = target.global_position + follow_offset

func add_shake(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	if target == null:
		return

	var desired := target.global_position + follow_offset
	# Gentle world clamping so camera never floats into empty void
	desired.x = clampf(desired.x, -18.0, 21.0)
	desired.z = clampf(desired.z, -8.0, 24.0)

	var t := 1.0 - exp(-smooth_speed * delta)
	global_position = global_position.lerp(desired, t)

	if shake_trauma > 0.001:
		shake_trauma = maxf(0.0, shake_trauma - delta * 2.2)
		var mag := shake_trauma * shake_trauma * 0.36
		camera.h_offset = _rng.randf_range(-mag, mag)
		camera.v_offset = _rng.randf_range(-mag, mag)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
