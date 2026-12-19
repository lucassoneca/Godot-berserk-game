extends Node3D
class_name Dragonslayer3D

## Separate 3D Dragonslayer greatsword mesh intended to mount onto a BoneAttachment3D
## on the character's right hand (or back holster). Combat hitbox stays in code, never on the mesh.

var _blade_mat: StandardMaterial3D
var _edge_mat: StandardMaterial3D
var _rage_active: bool = false

func _ready() -> void:
	_build_mesh()

func _build_mesh() -> void:
	# Forged dark gunmetal core slab
	_blade_mat = StandardMaterial3D.new()
	_blade_mat.albedo_color = Color(0.18, 0.19, 0.22)
	_blade_mat.metallic = 0.72
	_blade_mat.roughness = 0.48

	# Bright honed steel bevel edges
	_edge_mat = StandardMaterial3D.new()
	_edge_mat.albedo_color = Color(0.68, 0.71, 0.76)
	_edge_mat.metallic = 0.85
	_edge_mat.roughness = 0.28

	# Dark wrought iron guard & pommel
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.14, 0.15, 0.17)
	iron_mat.metallic = 0.78
	iron_mat.roughness = 0.52

	# Cloth-wrapped dirty-ivory hilt
	var wrap_mat := StandardMaterial3D.new()
	wrap_mat.albedo_color = Color(0.76, 0.72, 0.64)
	wrap_mat.roughness = 0.92

	# Dried dark-crimson blood patina patches along the wide flat
	var blood_mat := StandardMaterial3D.new()
	blood_mat.albedo_color = Color(0.32, 0.08, 0.07)
	blood_mat.metallic = 0.35
	blood_mat.roughness = 0.58

	# Origin (0,0,0) = center of grip held inside the right hand; blade extends along +Y
	# 1) Wrapped grip + heavy pommel + chain link
	_part(Vector3(0.0, 0.0, 0.0), Vector3(0.055, 0.34, 0.055), wrap_mat)
	_part(Vector3(0.0, -0.20, 0.0), Vector3(0.085, 0.085, 0.085), iron_mat)

	# 2) Chunky iron collar / crossguard
	_part(Vector3(0.0, 0.20, 0.0), Vector3(0.24, 0.09, 0.095), iron_mat)
	_part(Vector3(0.0, 0.27, 0.0), Vector3(0.17, 0.09, 0.085), iron_mat)

	# 3) Colossal rectangular slab blade (~1.42m blade, ~0.23m wide, thick chamfered cross-section)
	_part(Vector3(0.0, 0.92, 0.0), Vector3(0.175, 1.24, 0.055), _blade_mat)
	# Honed sharp steel side bevels
	_part(Vector3(-0.105, 0.92, 0.0), Vector3(0.045, 1.22, 0.022), _edge_mat)
	_part(Vector3(0.105, 0.92, 0.0), Vector3(0.045, 1.22, 0.022), _edge_mat)
	# Center fuller ridge
	_part(Vector3(0.0, 0.92, 0.0), Vector3(0.045, 1.18, 0.068), _edge_mat)

	# Subtle weathered dried-blood stains on blade faces
	_part(Vector3(0.02, 1.06, 0.0), Vector3(0.12, 0.34, 0.059), blood_mat)
	_part(Vector3(-0.03, 1.32, 0.0), Vector3(0.10, 0.22, 0.059), blood_mat)

	# 4) Chisel-pointed tip (PrismMesh)
	var tip := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.left_to_right = 0.5
	pm.size = Vector3(0.24, 0.28, 0.042)
	tip.mesh = pm
	tip.material_override = _edge_mat
	tip.position = Vector3(0.0, 1.66, 0.0)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(tip)

	var tip_core := MeshInstance3D.new()
	var pm2 := PrismMesh.new()
	pm2.left_to_right = 0.5
	pm2.size = Vector3(0.16, 0.20, 0.054)
	tip_core.mesh = pm2
	tip_core.material_override = _blade_mat
	tip_core.position = Vector3(0.0, 1.61, 0.0)
	add_child(tip_core)

func set_rage_glow(active: bool) -> void:
	if _rage_active == active or _edge_mat == null:
		return
	_rage_active = active
	_edge_mat.emission_enabled = active
	if active:
		_edge_mat.emission = Color(0.95, 0.16, 0.18)
		_edge_mat.emission_energy_multiplier = 2.2

func _part(pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi

