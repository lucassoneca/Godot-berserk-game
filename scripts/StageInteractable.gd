extends Node3D
class_name StageInteractable

## Anything used with [E] that is not an NPC or a HittableProp3D: gates, dungeon doors, bonfires, altars.

var kind: String = "portao" # portao, porta, fogueira, altar
var display_name: String = ""
var prompt_text: String = ""
var locked_text: String = ""
var payload: Dictionary = {}
var enabled: bool = true
var label_color: Color = Color(0.95, 0.86, 0.62)
var label_height: float = 2.7
var open_visuals: Array[Node3D] = []
var closed_visuals: Array[Node3D] = []

func _enter_tree() -> void:
	add_to_group("stage_interactable")

func setup(p_kind: String, p_name: String, p_prompt: String, p_payload: Dictionary = {}) -> void:
	kind = p_kind
	display_name = p_name
	prompt_text = p_prompt
	payload = p_payload

func set_enabled(value: bool) -> void:
	enabled = value
	for n in open_visuals:
		n.visible = value
	for n in closed_visuals:
		n.visible = not value

func get_prompt() -> String:
	return "[E] " + prompt_text if enabled else locked_text

func get_label_world_pos() -> Vector3:
	return global_position + Vector3(0.0, label_height, 0.0)
