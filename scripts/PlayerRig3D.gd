extends CharacterBody3D
class_name PlayerRig3D

## Full-3D Rigged Character Controller for Berserk 3D Migration.
## - Automatically loads res://assets/characters/guts.glb (plus optional separate clips in assets/characters/anims/)
##   with non-destructive ModelPivot scaling/facing, Mixamo bone detection, In-Place sanitization, and BoneAttachment3D sword.
## - Falls back to a real Skeleton3D humanoid test rig using the EXACT same AnimationTree (BlendSpace1D + Roll/Action OneShot)
##   so the full 3D locomotion & combat pipeline can be verified before/during GLB export.

signal attack_hit_check(origin: Vector3, dir: Vector3, reach: float, damage: int, is_crit: bool, combo_step: int)
signal cannon_fired(origin: Vector3, dir: Vector3, damage: int, is_crit: bool)
signal crossbow_fired(origin: Vector3, dir: Vector3, damage: int, is_crit: bool)
signal camera_shake_requested(amount: float)

const WALK_SPEED: float = 4.6
const RUN_SPEED: float = 7.0
const ROLL_SPEED: float = 10.0
const TURN_SPEED: float = 13.0
const GRAVITY: float = 24.0

@export var glb_path: String = "res://assets/characters/guts.glb"
@export var extra_anims_dir: String = "res://assets/characters/anims"
@export var target_height: float = 1.88
@export var model_yaw_offset_deg: float = 0.0
@export var sword_offset: Vector3 = Vector3(0.0, 0.04, 0.0)
@export var sword_rot_deg: Vector3 = Vector3(82.0, 0.0, -12.0)

var state: GameStateData
var facing_pivot: Node3D
var model_pivot: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var sword_attachment: BoneAttachment3D
var dragonslayer: Dragonslayer3D
var rage_light: OmniLight3D

var using_glb: bool = false
var loaded_model_label: String = "Rig 3D de Teste (Mixamo)"
var clip_map: Dictionary = {} # "idle", "walk", "run", "roll", "attack" -> StringName

var facing_dir: Vector3 = Vector3(0.0, 0.0, 1.0)
var action_state: String = "idle" # idle, walk, run, roll, attack, cannon, crossbow
var action_timer: float = 0.0
var action_duration: float = 0.0
var combo_step: int = 0
var _active_combo_step: int = 0
var combo_reset_timer: float = 0.0
var roll_dir: Vector3 = Vector3(0.0, 0.0, 1.0)
var _anim_time: float = 0.0
var _blend_speed: float = 0.0
var _attack_hit_applied: bool = false
var _cannon_shot_fired: bool = false
var _crossbow_shot_fired: bool = false
var _has_custom_attack_clip: bool = false

func setup(game_state: GameStateData) -> void:
	state = game_state
	floor_snap_length = 0.55
	floor_max_angle = deg_to_rad(46.0)
	floor_stop_on_slope = true

	# Simple capsule collider for smooth movement across terrain & stone bridge arches
	if get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.76
		col.shape = cap
		col.position = Vector3(0.0, 0.88, 0.0)
		add_child(col)

	# Non-destructive pivots: FacingPivot turns with player input; ModelPivot normalizes GLB scale/orientation
	facing_pivot = Node3D.new()
	facing_pivot.name = "FacingPivot"
	add_child(facing_pivot)

	model_pivot = Node3D.new()
	model_pivot.name = "ModelPivot"
	facing_pivot.add_child(model_pivot)

	# Berserker Rage crimson point light
	rage_light = OmniLight3D.new()
	rage_light.name = "RageLight"
	rage_light.position = Vector3(0.0, 1.2, 0.35)
	rage_light.light_color = Color(0.95, 0.16, 0.20)
	rage_light.light_energy = 0.0
	rage_light.omni_range = 6.5
	add_child(rage_light)

	# Load real GLB if present, otherwise build articulated Mixamo-compatible 3D test rig
	var resolved_glb := _find_character_glb()
	if resolved_glb != "":
		_load_glb_character(resolved_glb)
	else:
		_build_procedural_test_rig()

	_attach_dragonslayer()
	_setup_animation_tree()

func _find_character_glb() -> String:
	if ResourceLoader.exists(glb_path):
		return glb_path
	var dir := DirAccess.open("res://assets/characters")
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				var low := fname.to_lower()
				if low.ends_with(".glb") or low.ends_with(".gltf") or low.ends_with(".fbx"):
					dir.list_dir_end()
					return "res://assets/characters/" + fname
			fname = dir.get_next()
		dir.list_dir_end()
	return ""

func _load_glb_character(path: String) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("PlayerRig3D: Could not load GLB at %s, falling back to test rig." % path)
		_build_procedural_test_rig()
		return

	var inst := packed.instantiate()
	inst.name = "ImportedCharacter"
	model_pivot.add_child(inst)

	# Auto-normalize scale to target_height & align feet exactly to y = 0.0
	var aabb := _compute_hierarchy_aabb(inst, Transform3D.IDENTITY)
	if aabb.size.y > 0.001:
		var scale_factor := target_height / aabb.size.y
		model_pivot.scale = Vector3.ONE * scale_factor
		model_pivot.position.y = -aabb.position.y * scale_factor
	model_pivot.rotation_degrees.y = model_yaw_offset_deg

	# Ensure all meshes cast crisp 3D shadows
	_enable_shadows_recursive(inst)

	skeleton = _find_node_of_type(inst, "Skeleton3D") as Skeleton3D
	anim_player = _find_node_of_type(inst, "AnimationPlayer") as AnimationPlayer
	if anim_player == null:
		anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		inst.add_child(anim_player)

	# Merge any separate animation GLBs placed in res://assets/characters/anims/
	_merge_external_animations(anim_player)

	# Identify clips (idle, walk, run, roll, attack) and sanitize root motion (In-Place + floor clamp)
	_map_and_sanitize_clips(anim_player)

	using_glb = true
	loaded_model_label = "GLB 3D (%s)" % path.get_file()
	print("PlayerRig3D: Loaded %s | Skeleton=%s | Clips=%s" % [
		path,
		skeleton.name if skeleton != null else "none",
		str(clip_map)
	])

func _merge_external_animations(target_ap: AnimationPlayer) -> void:
	var dir := DirAccess.open(extra_anims_dir)
	if dir == null:
		return
	var lib: AnimationLibrary
	if target_ap.has_animation_library("extra"):
		lib = target_ap.get_animation_library("extra")
	else:
		lib = AnimationLibrary.new()
		target_ap.add_animation_library("extra", lib)

	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var low := fname.to_lower()
			if low.ends_with(".glb") or low.ends_with(".gltf") or low.ends_with(".fbx"):
				var ps := load(extra_anims_dir + "/" + fname) as PackedScene
				if ps != null:
					var tmp := ps.instantiate()
					var src_ap := _find_node_of_type(tmp, "AnimationPlayer") as AnimationPlayer
					if src_ap != null:
						var base_name := fname.get_basename().to_lower()
						var src_list := src_ap.get_animation_list()
						for i in range(src_list.size()):
							var aname := src_list[i]
							if aname == "RESET":
								continue
							var anim := src_ap.get_animation(aname).duplicate(true) as Animation
							var key_name := base_name if src_list.size() == 1 else "%s_%s" % [base_name, aname.to_lower()]
							if not lib.has_animation(key_name):
								lib.add_animation(key_name, anim)
					tmp.queue_free()
		fname = dir.get_next()
	dir.list_dir_end()

func _map_and_sanitize_clips(ap: AnimationPlayer) -> void:
	var all_names := ap.get_animation_list()
	var usable: Array[StringName] = []
	for n in all_names:
		if String(n) != "RESET":
			usable.append(n)

	clip_map["idle"] = _pick_clip(usable, ["idle", "stand", "breath", "wait"])
	clip_map["walk"] = _pick_clip(usable, ["walk", "strut", "jog"])
	clip_map["run"] = _pick_clip(usable, ["run", "sprint", "dash", "fast"])
	clip_map["roll"] = _pick_clip(usable, ["roll", "dodge", "dive", "evade", "tumble"])
	clip_map["attack"] = _pick_clip(usable, ["attack", "slash", "swing", "combo", "strike", "sword"])

	# Graceful fallbacks when only a subset of clips exists in the first test export
	if clip_map["idle"] == StringName() and not usable.is_empty():
		clip_map["idle"] = usable[0]
	if clip_map["walk"] == StringName():
		clip_map["walk"] = clip_map["run"] if clip_map["run"] != StringName() else clip_map["idle"]
	if clip_map["run"] == StringName():
		clip_map["run"] = clip_map["walk"]
	_has_custom_attack_clip = clip_map["attack"] != StringName()

	# Set loop modes and sanitize horizontal root motion so locomotion stays cleanly In-Place
	for role in ["idle", "walk", "run"]:
		var cname: StringName = clip_map.get(role, StringName())
		if cname != StringName() and ap.has_animation(cname):
			var anim := ap.get_animation(cname)
			anim.loop_mode = Animation.LOOP_LINEAR
			_strip_root_xz_motion(anim, false)

	for role in ["roll", "attack"]:
		var cname: StringName = clip_map.get(role, StringName())
		if cname != StringName() and ap.has_animation(cname):
			var anim := ap.get_animation(cname)
			anim.loop_mode = Animation.LOOP_NONE
			_strip_root_xz_motion(anim, role == "roll")

func _pick_clip(names: Array[StringName], keywords: Array[String]) -> StringName:
	for kw in keywords:
		for n in names:
			if String(n).to_lower().find(kw) != -1:
				return n
	return StringName()

func _strip_root_xz_motion(anim: Animation, clamp_floor_y: bool) -> void:
	# Strips X/Z displacement from Hips/Root tracks so CharacterBody3D code owns movement (In-Place)
	for t in range(anim.get_track_count()):
		if anim.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var pstr := String(anim.track_get_path(t)).to_lower()
		if pstr.find("hips") == -1 and pstr.find("pelvis") == -1 and pstr.find("root") == -1:
			continue
		var kcount := anim.track_get_key_count(t)
		if kcount <= 0:
			continue
		var first_pos: Vector3 = anim.track_get_key_value(t, 0)
		var min_y := first_pos.y * 0.42 # Prevents roll animations from clipping torso/hips below floor
		for k in range(kcount):
			var v: Vector3 = anim.track_get_key_value(t, k)
			v.x = first_pos.x
			v.z = first_pos.z
			if clamp_floor_y and v.y < min_y:
				v.y = min_y
			anim.track_set_key_value(t, k, v)

func _build_procedural_test_rig() -> void:
	# Articulated Skeleton3D humanoid using Mixamo bone naming + stylized dark-fantasy armor blocks.
	# Proves BlendSpace1D (idle -> walk -> run), Roll OneShot (no floor clipping), and BoneAttachment3D sword!
	var rig_root := Node3D.new()
	rig_root.name = "TestRig"
	model_pivot.add_child(rig_root)

	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	rig_root.add_child(skeleton)

	# Build Mixamo-named bone hierarchy (Godot uses mixamorig_ since ':' is reserved in NodePaths)
	var b_hips := _add_bone("mixamorig_Hips", -1, Vector3(0.0, 0.96, 0.0))
	var b_spine := _add_bone("mixamorig_Spine", b_hips, Vector3(0.0, 0.16, 0.0))
	var b_chest := _add_bone("mixamorig_Spine2", b_spine, Vector3(0.0, 0.28, 0.0))
	var b_neck := _add_bone("mixamorig_Neck", b_chest, Vector3(0.0, 0.19, 0.0))
	var b_head := _add_bone("mixamorig_Head", b_neck, Vector3(0.0, 0.13, 0.0))

	var b_l_uarm := _add_bone("mixamorig_LeftArm", b_chest, Vector3(-0.27, 0.12, 0.0))
	var b_l_farm := _add_bone("mixamorig_LeftForeArm", b_l_uarm, Vector3(0.0, -0.30, 0.0))
	var b_l_hand := _add_bone("mixamorig_LeftHand", b_l_farm, Vector3(0.0, -0.27, 0.0))

	var b_r_uarm := _add_bone("mixamorig_RightArm", b_chest, Vector3(0.27, 0.12, 0.0))
	var b_r_farm := _add_bone("mixamorig_RightForeArm", b_r_uarm, Vector3(0.0, -0.30, 0.0))
	var b_r_hand := _add_bone("mixamorig_RightHand", b_r_farm, Vector3(0.0, -0.27, 0.0))

	var b_l_uleg := _add_bone("mixamorig_LeftUpLeg", b_hips, Vector3(-0.14, -0.05, 0.0))
	var b_l_lleg := _add_bone("mixamorig_LeftLeg", b_l_uleg, Vector3(0.0, -0.45, 0.0))

	var b_r_uleg := _add_bone("mixamorig_RightUpLeg", b_hips, Vector3(0.14, -0.05, 0.0))
	var b_r_lleg := _add_bone("mixamorig_RightLeg", b_r_uleg, Vector3(0.0, -0.45, 0.0))

	# Dark-fantasy stylized PBR materials (Black Swordsman palette)
	var m_armor := _make_mat(Color(0.15, 0.16, 0.19), 0.58, 0.45)
	var m_steel := _make_mat(Color(0.36, 0.39, 0.44), 0.72, 0.36)
	var m_iron_arm := _make_mat(Color(0.26, 0.28, 0.33), 0.82, 0.32)
	var m_leather := _make_mat(Color(0.30, 0.19, 0.12), 0.08, 0.85)
	var m_cloth := _make_mat(Color(0.10, 0.11, 0.14), 0.0, 0.92)
	var m_skin := _make_mat(Color(0.84, 0.67, 0.54), 0.0, 0.86)
	var m_hair := _make_mat(Color(0.07, 0.07, 0.09), 0.0, 0.90)

	# Attach stylized armor parts to each bone so the skeleton visibly articulates!
	_attach_box(b_hips, Vector3(0.0, 0.0, 0.0), Vector3(0.38, 0.18, 0.25), m_leather)
	_attach_box(b_spine, Vector3(0.0, 0.08, 0.0), Vector3(0.40, 0.28, 0.26), m_armor)
	_attach_box(b_chest, Vector3(0.0, 0.06, 0.0), Vector3(0.48, 0.32, 0.29), m_armor)
	# Diagonal leather bandolier + steel buckle + dark neck wrap
	_attach_box(b_chest, Vector3(0.0, 0.06, 0.15), Vector3(0.10, 0.34, 0.03), m_leather, Vector3(0.0, 0.0, 32.0))
	_attach_box(b_chest, Vector3(0.0, 0.08, 0.17), Vector3(0.09, 0.09, 0.03), m_steel)
	_attach_box(b_neck, Vector3(0.0, 0.02, 0.0), Vector3(0.36, 0.14, 0.30), m_cloth)
	# Short dark mantle/shoulders (short cape as recommended by Step 1 so it never clips legs!)
	_attach_box(b_chest, Vector3(0.0, -0.04, -0.18), Vector3(0.50, 0.42, 0.06), m_cloth, Vector3(8.0, 0.0, 0.0))

	# Head + spiky short black hair + stoic brow
	_attach_box(b_head, Vector3(0.0, 0.08, 0.0), Vector3(0.24, 0.26, 0.24), m_skin)
	_attach_box(b_head, Vector3(0.0, 0.19, -0.02), Vector3(0.27, 0.12, 0.27), m_hair)
	_attach_box(b_head, Vector3(0.0, 0.12, -0.11), Vector3(0.25, 0.18, 0.08), m_hair)

	# Left arm (Guts' articulated steel shoulder & iron prosthetic forearm!)
	_attach_box(b_l_uarm, Vector3(-0.02, -0.02, 0.0), Vector3(0.19, 0.18, 0.21), m_steel)
	_attach_box(b_l_uarm, Vector3(0.0, -0.16, 0.0), Vector3(0.13, 0.24, 0.13), m_armor)
	_attach_box(b_l_farm, Vector3(0.0, -0.14, 0.0), Vector3(0.13, 0.26, 0.13), m_iron_arm)
	_attach_box(b_l_hand, Vector3(0.0, -0.05, 0.0), Vector3(0.11, 0.12, 0.11), m_iron_arm)

	# Right arm (sword arm)
	_attach_box(b_r_uarm, Vector3(0.02, -0.02, 0.0), Vector3(0.19, 0.18, 0.21), m_steel)
	_attach_box(b_r_uarm, Vector3(0.0, -0.16, 0.0), Vector3(0.13, 0.24, 0.13), m_skin)
	_attach_box(b_r_farm, Vector3(0.0, -0.14, 0.0), Vector3(0.12, 0.26, 0.12), m_armor)
	_attach_box(b_r_hand, Vector3(0.0, -0.05, 0.0), Vector3(0.11, 0.12, 0.11), m_armor)

	# Legs, silver knee guards & chunky brown leather boots
	for leg_pair in [[b_l_uleg, b_l_lleg], [b_r_uleg, b_r_lleg]]:
		_attach_box(leg_pair[0], Vector3(0.0, -0.22, 0.0), Vector3(0.17, 0.42, 0.18), m_armor)
		_attach_box(leg_pair[1], Vector3(0.0, -0.02, 0.09), Vector3(0.15, 0.15, 0.08), m_steel)
		_attach_box(leg_pair[1], Vector3(0.0, -0.24, 0.01), Vector3(0.16, 0.42, 0.20), m_leather)
		_attach_box(leg_pair[1], Vector3(0.0, -0.42, 0.06), Vector3(0.16, 0.10, 0.28), m_leather)

	# Build AnimationPlayer with crisp Mixamo-bone tracks for idle, walk, run, roll, and attack!
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	rig_root.add_child(anim_player)

	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _make_test_idle_anim())
	lib.add_animation("walk", _make_test_locomotion_anim(0.72, 0.55, 6.0, 0.03))
	lib.add_animation("run", _make_test_locomotion_anim(0.48, 1.05, 18.0, 0.06))
	lib.add_animation("roll", _make_test_roll_anim())
	lib.add_animation("attack", _make_test_attack_anim())
	anim_player.add_animation_library("", lib)

	clip_map = {
		"idle": &"idle",
		"walk": &"walk",
		"run": &"run",
		"roll": &"roll",
		"attack": &"attack",
	}
	_has_custom_attack_clip = true
	using_glb = false
	loaded_model_label = "Rig 3D Teste (aguardando guts.glb)"

func _add_bone(bname: String, parent_idx: int, rest_pos: Vector3) -> int:
	var idx := skeleton.add_bone(bname)
	if parent_idx >= 0:
		skeleton.set_bone_parent(idx, parent_idx)
	skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, rest_pos))
	skeleton.set_bone_pose_position(idx, rest_pos)
	skeleton.set_bone_pose_rotation(idx, Quaternion.IDENTITY)
	return idx

func _attach_box(bone_idx: int, local_pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var bname := skeleton.get_bone_name(bone_idx)
	var ba := skeleton.get_node_or_null("Attach_" + bname.replace(":", "_")) as BoneAttachment3D
	if ba == null:
		ba = BoneAttachment3D.new()
		ba.name = "Attach_" + bname.replace(":", "_")
		ba.bone_name = bname
		skeleton.add_child(ba)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = local_pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ba.add_child(mi)

func _make_mat(col: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	return m

func _add_rot_track(anim: Animation, bone: String, keys: Array) -> void:
	var t := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(t, NodePath("Skeleton3D:" + bone))
	for pair in keys:
		var q := Quaternion.from_euler(Vector3(deg_to_rad(pair[1].x), deg_to_rad(pair[1].y), deg_to_rad(pair[1].z)))
		anim.rotation_track_insert_key(t, float(pair[0]), q)

func _add_pos_track(anim: Animation, bone: String, keys: Array) -> void:
	var t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(t, NodePath("Skeleton3D:" + bone))
	for pair in keys:
		anim.position_track_insert_key(t, float(pair[0]), pair[1])

func _make_test_idle_anim() -> Animation:
	var a := Animation.new()
	a.length = 1.6
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "mixamorig_Hips", [[0.0, Vector3(0, 0.95, 0)], [0.8, Vector3(0, 0.92, 0)], [1.6, Vector3(0, 0.95, 0)]])
	_add_rot_track(a, "mixamorig_Spine2", [[0.0, Vector3(3, -6, 0)], [0.8, Vector3(6, -6, 0)], [1.6, Vector3(3, -6, 0)]])
	# Right arm poised holding Dragonslayer angled back across shoulder/side
	_add_rot_track(a, "mixamorig_RightArm", [[0.0, Vector3(-24, 0, 14)], [0.8, Vector3(-20, 0, 16)], [1.6, Vector3(-24, 0, 14)]])
	_add_rot_track(a, "mixamorig_RightForeArm", [[0.0, Vector3(-35, 0, 0)], [0.8, Vector3(-38, 0, 0)], [1.6, Vector3(-35, 0, 0)]])
	_add_rot_track(a, "mixamorig_LeftArm", [[0.0, Vector3(8, 0, -10)], [0.8, Vector3(12, 0, -12)], [1.6, Vector3(8, 0, -10)]])
	_add_rot_track(a, "mixamorig_LeftUpLeg", [[0.0, Vector3(-6, 0, -4)], [1.6, Vector3(-6, 0, -4)]])
	_add_rot_track(a, "mixamorig_RightUpLeg", [[0.0, Vector3(4, 0, 4)], [1.6, Vector3(4, 0, 4)]])
	return a

func _make_test_locomotion_anim(period: float, stride: float, lean_deg: float, bob: float) -> Animation:
	var a := Animation.new()
	a.length = period
	a.loop_mode = Animation.LOOP_LINEAR
	var q1 := period * 0.25
	var h := period * 0.50
	var q3 := period * 0.75
	var leg_deg := 36.0 * stride
	var knee_deg := 44.0 * stride
	_add_pos_track(a, "mixamorig_Hips", [
		[0.0, Vector3(0, 0.94, 0)], [q1, Vector3(0, 0.94 + bob, 0)],
		[h, Vector3(0, 0.94, 0)], [q3, Vector3(0, 0.94 + bob, 0)], [period, Vector3(0, 0.94, 0)]
	])
	_add_rot_track(a, "mixamorig_Spine2", [
		[0.0, Vector3(lean_deg, -8.0 * stride, 0)],
		[h, Vector3(lean_deg, 8.0 * stride, 0)],
		[period, Vector3(lean_deg, -8.0 * stride, 0)]
	])
	_add_rot_track(a, "mixamorig_LeftUpLeg", [[0.0, Vector3(-leg_deg, 0, 0)], [h, Vector3(leg_deg, 0, 0)], [period, Vector3(-leg_deg, 0, 0)]])
	_add_rot_track(a, "mixamorig_LeftLeg", [[0.0, Vector3(12, 0, 0)], [q1, Vector3(knee_deg, 0, 0)], [h, Vector3(16, 0, 0)], [q3, Vector3(4, 0, 0)], [period, Vector3(12, 0, 0)]])
	_add_rot_track(a, "mixamorig_RightUpLeg", [[0.0, Vector3(leg_deg, 0, 0)], [h, Vector3(-leg_deg, 0, 0)], [period, Vector3(leg_deg, 0, 0)]])
	_add_rot_track(a, "mixamorig_RightLeg", [[0.0, Vector3(16, 0, 0)], [q1, Vector3(4, 0, 0)], [h, Vector3(12, 0, 0)], [q3, Vector3(knee_deg, 0, 0)], [period, Vector3(16, 0, 0)]])
	_add_rot_track(a, "mixamorig_LeftArm", [[0.0, Vector3(leg_deg * 0.85, 0, -10)], [h, Vector3(-leg_deg * 0.85, 0, -10)], [period, Vector3(leg_deg * 0.85, 0, -10)]])
	_add_rot_track(a, "mixamorig_LeftForeArm", [[0.0, Vector3(-28, 0, 0)], [period, Vector3(-28, 0, 0)]])
	# Right arm trails the colossal Dragonslayer low & heavy while running!
	_add_rot_track(a, "mixamorig_RightArm", [[0.0, Vector3(22, 0, 18)], [h, Vector3(32, 0, 18)], [period, Vector3(22, 0, 18)]])
	_add_rot_track(a, "mixamorig_RightForeArm", [[0.0, Vector3(-18, 0, 0)], [period, Vector3(-18, 0, 0)]])
	return a

func _make_test_roll_anim() -> Animation:
	# Tucked forward dodge roll — Hips stays >= 0.56m so the rig NEVER clips through the floor!
	var a := Animation.new()
	a.length = 0.42
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "mixamorig_Hips", [
		[0.0, Vector3(0, 0.88, 0)], [0.10, Vector3(0, 0.58, 0)],
		[0.24, Vector3(0, 0.58, 0)], [0.42, Vector3(0, 0.94, 0)]
	])
	_add_rot_track(a, "mixamorig_Hips", [
		[0.0, Vector3(15, 0, 0)], [0.12, Vector3(115, 0, 0)],
		[0.24, Vector3(235, 0, 0)], [0.35, Vector3(345, 0, 0)], [0.42, Vector3(360, 0, 0)]
	])
	_add_rot_track(a, "mixamorig_Spine2", [[0.0, Vector3(25, 0, 0)], [0.21, Vector3(42, 0, 0)], [0.42, Vector3(4, 0, 0)]])
	_add_rot_track(a, "mixamorig_LeftUpLeg", [[0.0, Vector3(-30, 0, 0)], [0.21, Vector3(-85, 0, 0)], [0.42, Vector3(-5, 0, 0)]])
	_add_rot_track(a, "mixamorig_LeftLeg", [[0.0, Vector3(45, 0, 0)], [0.21, Vector3(105, 0, 0)], [0.42, Vector3(8, 0, 0)]])
	_add_rot_track(a, "mixamorig_RightUpLeg", [[0.0, Vector3(-30, 0, 0)], [0.21, Vector3(-85, 0, 0)], [0.42, Vector3(4, 0, 0)]])
	_add_rot_track(a, "mixamorig_RightLeg", [[0.0, Vector3(45, 0, 0)], [0.21, Vector3(105, 0, 0)], [0.42, Vector3(8, 0, 0)]])
	_add_rot_track(a, "mixamorig_RightArm", [[0.0, Vector3(-20, 0, 22)], [0.21, Vector3(-55, 0, 25)], [0.42, Vector3(-24, 0, 14)]])
	return a

func _make_test_attack_anim() -> Animation:
	# Heavy wide cleave driving the right-hand BoneAttachment3D Dragonslayer across the front arc
	var a := Animation.new()
	a.length = 0.36
	a.loop_mode = Animation.LOOP_NONE
	_add_rot_track(a, "mixamorig_Spine2", [
		[0.0, Vector3(6, -42, 0)], [0.12, Vector3(14, -18, 0)],
		[0.22, Vector3(12, 48, 0)], [0.36, Vector3(4, -6, 0)]
	])
	_add_rot_track(a, "mixamorig_RightArm", [
		[0.0, Vector3(-115, -20, 35)], [0.14, Vector3(-65, 10, 48)],
		[0.24, Vector3(-10, 55, 18)], [0.36, Vector3(-24, 0, 14)]
	])
	_add_rot_track(a, "mixamorig_RightForeArm", [
		[0.0, Vector3(-40, 0, 0)], [0.16, Vector3(-12, 0, 0)], [0.36, Vector3(-35, 0, 0)]
	])
	return a

func _attach_dragonslayer() -> void:
	dragonslayer = Dragonslayer3D.new()
	dragonslayer.name = "Dragonslayer3D"

	if skeleton != null:
		var hand_bone := _find_right_hand_bone(skeleton)
		if hand_bone != "":
			sword_attachment = BoneAttachment3D.new()
			sword_attachment.name = "RightHandSwordAttachment"
			sword_attachment.bone_name = hand_bone
			skeleton.add_child(sword_attachment)

			var mount := Node3D.new()
			mount.name = "SwordMount"
			mount.position = sword_offset
			mount.rotation_degrees = sword_rot_deg
			# Counteract ModelPivot uniform scale if GLB had extreme native units (e.g. cm -> m = 0.01)
			var inv_s := 1.0 / maxf(0.001, model_pivot.scale.y)
			mount.scale = Vector3.ONE * inv_s
			sword_attachment.add_child(mount)
			mount.add_child(dragonslayer)
			return

	# Fallback if an unrigged mesh is dropped in temporarily
	var fallback := Node3D.new()
	fallback.position = Vector3(0.42, 1.05, 0.12)
	fallback.rotation_degrees = Vector3(15.0, 0.0, -35.0)
	facing_pivot.add_child(fallback)
	fallback.add_child(dragonslayer)

func _find_right_hand_bone(skel: Skeleton3D) -> String:
	var preferred: Array[String] = [
		"mixamorig:RightHand", "mixamorig_RightHand", "RightHand",
		"Hand_R", "hand_r", "hand.r", "R_Hand", "Bip01 R Hand", "DEF-hand.R"
	]
	for p in preferred:
		if skel.find_bone(p) != -1:
			return p
	for i in range(skel.get_bone_count()):
		var b := skel.get_bone_name(i)
		var low := b.to_lower()
		if low.find("hand") != -1 and (low.find("right") != -1 or low.ends_with("_r") or low.ends_with(".r")):
			return b
	return ""

func _setup_animation_tree() -> void:
	if anim_player == null or clip_map.get("idle", StringName()) == StringName():
		return

	anim_tree = AnimationTree.new()
	anim_tree.name = "AnimationTree"

	var bt := AnimationNodeBlendTree.new()

	# 1) BlendSpace1D: idle (0.0) -> walk (0.5) -> run (1.0) driven by horizontal speed
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0
	bs.max_space = 1.0
	bs.blend_mode = AnimationNodeBlendSpace1D.BLEND_MODE_INTERPOLATED

	var n_idle := AnimationNodeAnimation.new()
	n_idle.animation = clip_map["idle"]
	var n_walk := AnimationNodeAnimation.new()
	n_walk.animation = clip_map["walk"]
	var n_run := AnimationNodeAnimation.new()
	n_run.animation = clip_map["run"]

	bs.add_blend_point(n_idle, 0.0, -1, &"idle")
	bs.add_blend_point(n_walk, 0.5, -1, &"walk")
	bs.add_blend_point(n_run, 1.0, -1, &"run")
	bt.add_node(&"Locomotion", bs, Vector2(-380, 0))

	var cur_out: StringName = &"Locomotion"

	# 2) Roll OneShot (blends smoothly from Locomotion into Roll and back!)
	if clip_map.get("roll", StringName()) != StringName():
		var n_roll := AnimationNodeAnimation.new()
		n_roll.animation = clip_map["roll"]
		var oneshot_roll := AnimationNodeOneShot.new()
		oneshot_roll.fadein_time = 0.06
		oneshot_roll.fadeout_time = 0.12
		bt.add_node(&"RollAnim", n_roll, Vector2(-180, 180))
		bt.add_node(&"RollShot", oneshot_roll, Vector2(-60, 0))
		bt.connect_node(&"RollShot", 0, cur_out)
		bt.connect_node(&"RollShot", 1, &"RollAnim")
		cur_out = &"RollShot"

	# 3) Attack OneShot
	if clip_map.get("attack", StringName()) != StringName():
		var n_atk := AnimationNodeAnimation.new()
		n_atk.animation = clip_map["attack"]
		var oneshot_atk := AnimationNodeOneShot.new()
		oneshot_atk.fadein_time = 0.05
		oneshot_atk.fadeout_time = 0.12
		bt.add_node(&"AttackAnim", n_atk, Vector2(60, 180))
		bt.add_node(&"AttackShot", oneshot_atk, Vector2(180, 0))
		bt.connect_node(&"AttackShot", 0, cur_out)
		bt.connect_node(&"AttackShot", 1, &"AttackAnim")
		cur_out = &"AttackShot"

	bt.connect_node(&"output", 0, cur_out)

	anim_tree.tree_root = bt
	add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.root_node = anim_tree.get_path_to(anim_player.get_node(anim_player.root_node))
	anim_tree.active = true

func _physics_process(delta: float) -> void:
	if state == null:
		return

	_anim_time += delta

	# Passive rage & stamina updates (unchanged game logic!)
	if state.rage_timer > 0.0:
		state.rage_timer = maxf(0.0, state.rage_timer - delta)
		rage_light.light_energy = 3.2 + sin(_anim_time * 10.0) * 0.65
		if dragonslayer != null:
			dragonslayer.set_rage_glow(true)
		state.stats_changed.emit()
	else:
		rage_light.light_energy = 0.0
		if dragonslayer != null:
			dragonslayer.set_rage_glow(false)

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
		_update_3d_animation(delta)
		return

	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	# Action state machine (full 3D movement & facing!)
	if action_state == "roll":
		action_timer += delta
		velocity.x = roll_dir.x * ROLL_SPEED
		velocity.z = roll_dir.z * ROLL_SPEED
		facing_dir = roll_dir
		if action_timer >= action_duration:
			action_state = "idle"
	elif action_state == "attack":
		action_timer += delta
		var lunge := (2.6 if _active_combo_step == 3 else 1.4) * maxf(0.0, 1.0 - (action_timer / action_duration) * 1.4)
		velocity.x = facing_dir.x * lunge
		velocity.z = facing_dir.z * lunge
		if not _attack_hit_applied and action_timer >= action_duration * 0.34:
			_attack_hit_applied = true
			_emit_sword_strike()
		if action_timer >= action_duration:
			action_state = "idle"
	elif action_state == "cannon":
		action_timer += delta
		var fire_t := action_duration * 0.34
		var recoil := -2.4 if (action_timer >= fire_t and action_timer < action_duration * 0.72) else 0.0
		velocity.x = facing_dir.x * recoil
		velocity.z = facing_dir.z * recoil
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
		if input_vec.length() > 0.08:
			var move_dir := Vector3(input_vec.x, 0.0, input_vec.y).normalized()
			facing_dir = move_dir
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

	move_and_slide()
	_update_3d_animation(delta)

func _update_3d_animation(delta: float) -> void:
	# Smooth 360-degree yaw rotation on FacingPivot (model forward = +Z)
	if facing_dir.length_squared() > 0.001:
		var target_yaw := atan2(facing_dir.x, facing_dir.z)
		facing_pivot.rotation.y = lerp_angle(facing_pivot.rotation.y, target_yaw, 1.0 - exp(-TURN_SPEED * delta))

	# Drive BlendSpace1D smoothly by actual horizontal movement speed (0.0 idle -> 0.5 walk -> 1.0 run)
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var target_blend := 0.0
	if action_state in ["walk", "run", "idle"]:
		if horiz_speed > 0.15:
			if horiz_speed <= WALK_SPEED:
				target_blend = 0.5 * (horiz_speed / WALK_SPEED)
			else:
				target_blend = 0.5 + 0.5 * clampf((horiz_speed - WALK_SPEED) / maxf(0.1, RUN_SPEED - WALK_SPEED), 0.0, 1.0)
	_blend_speed = move_toward(_blend_speed, target_blend, 5.5 * delta)

	if anim_tree != null and anim_tree.active:
		anim_tree.set("parameters/Locomotion/blend_position", _blend_speed)

	# If an imported GLB only has locomotion clips (no attack clip yet), provide subtle procedural torso twist on swing
	if not _has_custom_attack_clip and action_state == "attack":
		var p := clampf(action_timer / maxf(0.01, action_duration), 0.0, 1.0)
		model_pivot.rotation_degrees.y = model_yaw_offset_deg + sin(p * PI) * (55.0 if _active_combo_step % 2 == 0 else -55.0)
	elif absf(model_pivot.rotation_degrees.y - model_yaw_offset_deg) > 0.1:
		model_pivot.rotation_degrees.y = move_toward(model_pivot.rotation_degrees.y, model_yaw_offset_deg, 360.0 * delta)

func trigger_roll(input_vec: Vector2) -> void:
	if state.stamina < 18.0:
		return
	state.stamina -= 18.0
	state.stats_changed.emit()
	action_state = "roll"
	action_timer = 0.0
	var roll_clip: StringName = clip_map.get("roll", StringName())
	if roll_clip != StringName() and anim_player != null and anim_player.has_animation(roll_clip):
		action_duration = clampf(anim_player.get_animation(roll_clip).length, 0.34, 0.68)
	else:
		action_duration = 0.40
	if input_vec.length() > 0.1:
		roll_dir = Vector3(input_vec.x, 0.0, input_vec.y).normalized()
	else:
		roll_dir = facing_dir.normalized()
	facing_dir = roll_dir
	if anim_tree != null and anim_tree.active and roll_clip != StringName():
		anim_tree.set("parameters/RollShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func trigger_sword_combo() -> void:
	if action_state in ["roll", "cannon", "crossbow"]:
		return
	action_state = "attack"
	_active_combo_step = combo_step
	action_timer = 0.0
	var atk_clip: StringName = clip_map.get("attack", StringName())
	if atk_clip != StringName() and anim_player != null and anim_player.has_animation(atk_clip):
		var clip_len := anim_player.get_animation(atk_clip).length
		action_duration = clampf(clip_len, 0.28, 0.55)
		if anim_tree != null and anim_tree.active:
			anim_tree.set("parameters/AttackShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	else:
		action_duration = 0.42 if _active_combo_step == 3 else 0.30
	_attack_hit_applied = false
	combo_reset_timer = 1.15

func _emit_sword_strike() -> void:
	var base := float(state.get_total_attack())
	var mults := [1.0, 1.12, 1.24, 1.55]
	var step := clampi(_active_combo_step, 0, 3)
	var mult: float = mults[step]
	var is_crit := randi_range(1, 100) <= state.get_total_crit()
	var dmg := int(round(base * mult * (1.65 if is_crit else 1.0) * randf_range(0.92, 1.08)))
	var dir := facing_dir.normalized()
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
	var dir := facing_dir.normalized()
	var muzzle := global_position + dir * 0.9 + Vector3(0.0, 1.18, 0.0)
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
	var dir := facing_dir.normalized()
	var muzzle := global_position + dir * 0.85 + Vector3(0.0, 1.16, 0.0)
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

func _compute_hierarchy_aabb(node: Node, parent_xform: Transform3D) -> AABB:
	var xform := parent_xform
	if node is Node3D:
		xform = parent_xform * (node as Node3D).transform
	var merged := AABB()
	var has_any := false
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var local_box := mi.mesh.get_aabb()
			var world_box := xform * local_box
			merged = world_box
			has_any = true
	for c in node.get_children():
		var sub := _compute_hierarchy_aabb(c, xform)
		if sub.size != Vector3.ZERO:
			merged = sub if not has_any else merged.merge(sub)
			has_any = true
	return merged

func _enable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_enable_shadows_recursive(c)

func _find_node_of_type(node: Node, type_name: String) -> Node:
	if node.is_class(type_name):
		return node
	for c in node.get_children():
		var found := _find_node_of_type(c, type_name)
		if found != null:
			return found
	return null
