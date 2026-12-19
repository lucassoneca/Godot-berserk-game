extends Control
class_name WorldMapPanel

## Full-screen Midland map: roads, stage status and route selection.

signal travel_requested(id: String)
signal closed

const MAP_SIZE := 620.0
const C_HERE := Color(1.0, 0.82, 0.36)
const C_CLEARED := Color(0.46, 0.86, 0.52)
const C_OPEN := Color(0.96, 0.92, 0.84)
const C_LOCKED := Color(0.42, 0.38, 0.38)

var state: GameStateData
var current_id: String = StageDb.HOME
var can_travel: bool = true
var _selected: String = ""
var _map: TextureRect
var _roads: Control
var _pins: Dictionary = {}
var _info: VBoxContainer
var _travel_btn: Button

func setup(p_state: GameStateData, plate: StyleBoxFlat) -> void:
	state = p_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.02, 0.02, 0.03, 0.82)
	add_child(back)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", plate)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -490
	panel.offset_right = 490
	panel.offset_top = -325
	panel.offset_bottom = 325
	add_child(panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	panel.add_child(hb)

	_map = TextureRect.new()
	_map.texture = load("res://assets/map/midland_world_map.jpg")
	_map.custom_minimum_size = Vector2(MAP_SIZE, MAP_SIZE)
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_map.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(_map)

	_roads = Control.new()
	_roads.set_anchors_preset(Control.PRESET_FULL_RECT)
	_roads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roads.draw.connect(_draw_roads)
	_map.add_child(_roads)

	for id: String in StageDb.STAGES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(22, 22)
		b.size = Vector2(22, 22)
		b.position = Vector2(StageDb.get_stage(id)["pin"]) * MAP_SIZE - Vector2(11, 11)
		b.tooltip_text = StageDb.stage_name(id)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_select.bind(id))
		_map.add_child(b)
		_pins[id] = b

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	hb.add_child(side)

	_info = VBoxContainer.new()
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	side.add_child(_info)

	_travel_btn = Button.new()
	_travel_btn.custom_minimum_size = Vector2(0, 40)
	_travel_btn.pressed.connect(func(): travel_requested.emit(_selected))
	side.add_child(_travel_btn)
	var close_btn := Button.new()
	close_btn.text = "Fechar [M / ESC]"
	close_btn.pressed.connect(close)
	side.add_child(close_btn)

func open(p_current: String, p_can_travel: bool) -> void:
	current_id = p_current
	can_travel = p_can_travel
	state.ui_open = true
	visible = true
	for id: String in _pins:
		_style_pin(_pins[id], id)
	_roads.queue_redraw()
	_select(current_id)

func close() -> void:
	if visible:
		visible = false
		state.ui_open = false
		closed.emit()

func _status_color(id: String) -> Color:
	if id == current_id:
		return C_HERE
	if state.cleared.has(id) or id == StageDb.HOME:
		return C_CLEARED
	return C_OPEN if state.can_enter(id) else C_LOCKED

func _style_pin(b: Button, id: String) -> void:
	var col := _status_color(id)
	for st: String in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.darkened(0.15 if st == "normal" else 0.0)
		sb.border_color = Color(0.45, 0.05, 0.07) if StageDb.is_dungeon(id) else Color(0.08, 0.06, 0.05)
		sb.set_border_width_all(4 if StageDb.is_dungeon(id) else 3)
		sb.set_corner_radius_all(3 if StageDb.is_dungeon(id) else 11)
		b.add_theme_stylebox_override(st, sb)

func _draw_roads() -> void:
	for road: Array in StageDb.ROADS:
		var known := state.discovered.has(road[0]) and state.discovered.has(road[1])
		if not known:
			continue
		var a := Vector2(StageDb.get_stage(road[0])["pin"]) * MAP_SIZE
		var b := Vector2(StageDb.get_stage(road[1])["pin"]) * MAP_SIZE
		_roads.draw_dashed_line(a, b, Color(0.05, 0.02, 0.02, 0.75), 5.0, 9.0)
		_roads.draw_dashed_line(a, b, Color(0.92, 0.28, 0.22, 0.95) if current_id in road else Color(0.95, 0.84, 0.60, 0.85), 2.5, 9.0)

## Roads lead to neighbours; places already visited can be reached from anywhere.
func _block_reason(id: String) -> String:
	if id == current_id:
		return "Você está aqui"
	if id == StageDb.FINAL and state.dungeons_cleared() < StageDb.FINAL_DUNGEONS_REQUIRED:
		return "Selado: vença %d dungeons (%d/%d)" % [StageDb.FINAL_DUNGEONS_REQUIRED, state.dungeons_cleared(), StageDb.FINAL_DUNGEONS_REQUIRED]
	if not state.discovered.has(id):
		return "Caminho desconhecido"
	if not state.visited.has(id) and not StageDb.neighbours(current_id).has(id):
		return "Chegue a pé por uma estrada"
	if not can_travel:
		return "Impossível viajar agora"
	return ""

func _select(id: String) -> void:
	_selected = id
	for c in _info.get_children():
		c.queue_free()
	var st := StageDb.get_stage(id)
	var known := state.discovered.has(id)
	_line(StageDb.stage_name(id).to_upper(), 19, Color(0.95, 0.85, 0.62))
	var tier := int(st["tier"])
	_line(StageDb.kind_label(id) + ("" if tier == 0 else "   •   Perigo %d/7" % tier), 12, Color(0.94, 0.46, 0.40) if StageDb.is_dungeon(id) else Color(0.70, 0.78, 0.84))
	_line(String(st["lore"]), 13, Color(0.82, 0.78, 0.70))
	if tier > 0:
		if known:
			var names: Array[String] = []
			for m: String in st["mobs"]:
				names.append(String(EnemyDb.ENEMIES[m]["name"]))
			_line("Inimigos: " + ", ".join(names), 12, Color(0.86, 0.80, 0.72))
			if StageDb.is_dungeon(id):
				_line("Senhor da dungeon: %s" % EnemyDb.ENEMIES[st["boss"]]["name"], 12, Color(0.98, 0.50, 0.44))
			else:
				_line("Campeão: %s" % EnemyDb.ENEMIES[st["elite"]]["name"], 12, Color(0.98, 0.66, 0.42))
		else:
			_line("Conquiste uma região vizinha para revelar este lugar.", 12, C_LOCKED.lightened(0.3))
	var roads: Array[String] = []
	for n in StageDb.neighbours(id):
		roads.append(StageDb.stage_name(n))
	_line("Estradas: " + ", ".join(roads), 12, Color(0.72, 0.70, 0.66))
	if state.cleared.has(id):
		_line("CONQUISTADA", 13, C_CLEARED)
	var why := _block_reason(id)
	_travel_btn.disabled = why != ""
	_travel_btn.text = why if why != "" else "Viajar para %s" % StageDb.stage_name(id)

func _line(text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_info.add_child(l)

func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("world_map") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE)):
		close()
		get_viewport().set_input_as_handled()
