extends Control
class_name WorldMapPanel

## Full-screen Midland cartographic map: curved parchment trails, forged-iron emblems,
## selection reticles, Eclipse seal progress, and interactive route planning.

signal travel_requested(id: String)
signal closed

const MAP_SIZE := 600.0
const C_HERE := Color(1.0, 0.80, 0.30)
const C_CLEARED := Color(0.38, 0.82, 0.48)
const C_OPEN := Color(0.95, 0.90, 0.78)
const C_LOCKED := Color(0.34, 0.31, 0.33)
const C_SEALED := Color(0.56, 0.14, 0.18)
const C_GOLD := Color(0.95, 0.84, 0.56)
const C_CRIMSON := Color(0.84, 0.22, 0.22)
const C_TEXT := Color(0.84, 0.80, 0.72)
const C_MUTED := Color(0.62, 0.58, 0.54)

var state: GameStateData
var current_id: String = StageDb.HOME
var can_travel: bool = true
var _selected: String = ""
var _hovered: String = ""
var _pulse: float = 0.0

var _map: TextureRect
var _roads: Control
var _markers: Control
var _pins: Dictionary = {}
var _progress_lbl: Label
var _seals_draw: Control
var _info: VBoxContainer
var _travel_btn: Button
var _close_btn: Button
var _legend: Control

func setup(p_state: GameStateData, plate: StyleBoxFlat) -> void:
	state = p_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.015, 0.014, 0.022, 0.86)
	add_child(back)

	var panel := PanelContainer.new()
	var outer := plate.duplicate() as StyleBoxFlat
	outer.content_margin_left = 14
	outer.content_margin_right = 14
	outer.content_margin_top = 14
	outer.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", outer)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -520
	panel.offset_right = 520
	panel.offset_top = -326
	panel.offset_bottom = 326
	add_child(panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	panel.add_child(hb)

	# 1) Ornate Beveled Map Frame
	var map_frame := PanelContainer.new()
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.04, 0.035, 0.045, 1.0)
	frame_sb.border_color = Color(0.62, 0.50, 0.35, 0.95)
	frame_sb.set_border_width_all(2)
	frame_sb.set_corner_radius_all(3)
	frame_sb.set_content_margin_all(4)
	frame_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	frame_sb.shadow_size = 6
	map_frame.add_theme_stylebox_override("panel", frame_sb)
	map_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(map_frame)

	_map = TextureRect.new()
	_map.texture = load("res://assets/map/midland_world_map.jpg")
	_map.custom_minimum_size = Vector2(MAP_SIZE, MAP_SIZE)
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	map_frame.add_child(_map)

	_roads = Control.new()
	_roads.set_anchors_preset(Control.PRESET_FULL_RECT)
	_roads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roads.draw.connect(_draw_roads)
	_map.add_child(_roads)

	_markers = Control.new()
	_markers.set_anchors_preset(Control.PRESET_FULL_RECT)
	_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_markers.draw.connect(_draw_markers)
	_map.add_child(_markers)

	# Transparent interactive hit targets centered precisely on each pin
	var empty_sb := StyleBoxEmpty.new()
	for id: String in StageDb.STAGES:
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(28, 28)
		b.size = Vector2(28, 28)
		b.position = Vector2(StageDb.get_stage(id)["pin"]) * MAP_SIZE - Vector2(14, 14)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, empty_sb)
		b.pressed.connect(_select.bind(id))
		b.mouse_entered.connect(_on_pin_hover.bind(id, true))
		b.mouse_exited.connect(_on_pin_hover.bind(id, false))
		_map.add_child(b)
		_pins[id] = b

	# 2) Forged-Iron Sidebar
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	hb.add_child(side)

	# Header + Eclipse Seal Counter
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	side.add_child(head_row)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	head_row.add_child(title_vb)

	var h_title := Label.new()
	h_title.text = "MAPA DE MIDLAND"
	h_title.add_theme_font_size_override("font_size", 16)
	h_title.add_theme_color_override("font_color", C_GOLD)
	title_vb.add_child(h_title)

	_progress_lbl = Label.new()
	_progress_lbl.add_theme_font_size_override("font_size", 11)
	_progress_lbl.add_theme_color_override("font_color", C_MUTED)
	title_vb.add_child(_progress_lbl)

	var seal_vb := VBoxContainer.new()
	seal_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	seal_vb.add_theme_constant_override("separation", 2)
	head_row.add_child(seal_vb)

	var seal_lbl := Label.new()
	seal_lbl.text = "SELOS DO ECLIPSE"
	seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seal_lbl.add_theme_font_size_override("font_size", 9)
	seal_lbl.add_theme_color_override("font_color", Color(0.82, 0.44, 0.42))
	seal_vb.add_child(seal_lbl)

	_seals_draw = Control.new()
	_seals_draw.custom_minimum_size = Vector2(96, 18)
	_seals_draw.draw.connect(_draw_seals)
	seal_vb.add_child(_seals_draw)

	side.add_child(_make_rule())

	# Selected Location Card
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.055, 0.052, 0.068, 0.94)
	card_sb.border_color = Color(0.38, 0.31, 0.24, 0.85)
	card_sb.border_width_left = 3
	card_sb.border_width_top = 1
	card_sb.border_width_right = 1
	card_sb.border_width_bottom = 1
	card_sb.set_corner_radius_all(3)
	card_sb.content_margin_left = 14
	card_sb.content_margin_right = 14
	card_sb.content_margin_top = 12
	card_sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", card_sb)
	side.add_child(card)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(scroll)

	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 9)
	scroll.add_child(_info)

	# Compact Cartographic Legend
	var leg_panel := PanelContainer.new()
	var leg_sb := StyleBoxFlat.new()
	leg_sb.bg_color = Color(0.05, 0.048, 0.062, 0.90)
	leg_sb.border_color = Color(0.32, 0.27, 0.22, 0.78)
	leg_sb.set_border_width_all(1)
	leg_sb.set_corner_radius_all(3)
	leg_sb.content_margin_left = 10
	leg_sb.content_margin_right = 10
	leg_sb.content_margin_top = 6
	leg_sb.content_margin_bottom = 6
	leg_panel.add_theme_stylebox_override("panel", leg_sb)
	side.add_child(leg_panel)

	_legend = Control.new()
	_legend.custom_minimum_size = Vector2(0, 60)
	_legend.draw.connect(_draw_legend)
	leg_panel.add_child(_legend)

	# Primary & Secondary Action Buttons
	_travel_btn = Button.new()
	_travel_btn.custom_minimum_size = Vector2(0, 42)
	_travel_btn.focus_mode = Control.FOCUS_NONE
	_travel_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_travel_btn.add_theme_font_size_override("font_size", 14)
	_travel_btn.pressed.connect(func(): travel_requested.emit(_selected))
	side.add_child(_travel_btn)

	_close_btn = Button.new()
	_close_btn.text = "Fechar Mapa  [M / ESC]"
	_close_btn.custom_minimum_size = Vector2(0, 32)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_btn.add_theme_font_size_override("font_size", 12)
	_style_iron_button(_close_btn, false)
	_close_btn.pressed.connect(close)
	side.add_child(_close_btn)

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta
	_markers.queue_redraw()

func open(p_current: String, p_can_travel: bool) -> void:
	current_id = p_current
	can_travel = p_can_travel
	_hovered = ""
	state.ui_open = true
	visible = true
	_update_header()
	_select(current_id)
	_roads.queue_redraw()
	_markers.queue_redraw()
	_seals_draw.queue_redraw()
	_legend.queue_redraw()

func close() -> void:
	if visible:
		visible = false
		state.ui_open = false
		closed.emit()

func _on_pin_hover(id: String, entered: bool) -> void:
	_hovered = id if entered else ("" if _hovered == id else _hovered)
	_markers.queue_redraw()

func _update_header() -> void:
	var total_combat := StageDb.STAGES.size() - 1
	var cleared_count := state.cleared.size()
	var discovered_count := maxi(0, state.discovered.size() - 1)
	_progress_lbl.text = "Conquistadas: %d/%d   •   Descobertas: %d/%d" % [cleared_count, total_combat, discovered_count, total_combat]

func _status_color(id: String) -> Color:
	if id == current_id:
		return C_HERE
	if state.cleared.has(id) or id == StageDb.HOME:
		return C_CLEARED
	if id == StageDb.FINAL and state.discovered.has(id) and not state.can_enter(id):
		return C_SEALED
	return C_OPEN if state.can_enter(id) else C_LOCKED

func _road_curve_points(id_a: String, id_b: String, steps: int = 16) -> PackedVector2Array:
	var a := Vector2(StageDb.get_stage(id_a)["pin"]) * MAP_SIZE
	var b := Vector2(StageDb.get_stage(id_b)["pin"]) * MAP_SIZE
	var d := b - a
	var mid := (a + b) * 0.5
	var perp := Vector2(-d.y, d.x).normalized()
	var h := float(((id_a + "_" + id_b).hash() & 0xFF) - 128) / 128.0
	var bend := perp * (d.length() * 0.10 * signf(h if absf(h) > 0.1 else 1.0))
	var ctrl := mid + bend
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		pts.append(omt * omt * a + 2.0 * omt * t * ctrl + t * t * b)
	return pts

func _draw_dashed_curve(ctrl: Control, pts: PackedVector2Array, col: Color, width: float, dash_len: float, gap_len: float) -> void:
	var cycle := dash_len + gap_len
	var acc := 0.0
	for i in range(pts.size() - 1):
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var seg_len := p0.distance_to(p1)
		if seg_len < 0.01:
			continue
		var dir := (p1 - p0) / seg_len
		var pos := 0.0
		while pos < seg_len:
			var phase := fmod(acc, cycle)
			var step_end := seg_len
			if phase < dash_len:
				var remain := dash_len - phase
				step_end = minf(seg_len, pos + remain)
				ctrl.draw_line(p0 + dir * pos, p0 + dir * step_end, col, width, true)
			else:
				var remain := cycle - phase
				step_end = minf(seg_len, pos + remain)
			acc += step_end - pos
			pos = step_end

func _draw_roads() -> void:
	# Soft inner border vignette around map edges so illustration integrates with forged-iron frame
	var v_col := Color(0.02, 0.018, 0.025, 0.42)
	_roads.draw_rect(Rect2(0, 0, MAP_SIZE, 10), v_col)
	_roads.draw_rect(Rect2(0, MAP_SIZE - 10, MAP_SIZE, 10), v_col)
	_roads.draw_rect(Rect2(0, 10, 10, MAP_SIZE - 20), v_col)
	_roads.draw_rect(Rect2(MAP_SIZE - 10, 10, 10, MAP_SIZE - 20), v_col)

	for road: Array in StageDb.ROADS:
		var a_id: String = road[0]
		var b_id: String = road[1]
		var a_known := state.discovered.has(a_id)
		var b_known := state.discovered.has(b_id)
		if not a_known and not b_known:
			continue
		var pts := _road_curve_points(a_id, b_id, 14)
		if a_known and b_known:
			var is_current := current_id in road
			var is_sel := _selected in road
			var stroke := Color(0.95, 0.34, 0.24, 0.96) if is_current else (Color(1.0, 0.84, 0.44, 0.95) if is_sel else Color(0.92, 0.82, 0.58, 0.82))
			var w := 2.8 if (is_current or is_sel) else 2.0
			_draw_dashed_curve(_roads, pts, Color(0.04, 0.02, 0.02, 0.78), w + 2.4, 7.5, 5.5)
			_draw_dashed_curve(_roads, pts, stroke, w, 7.5, 5.5)
		else:
			# Frontier road leading into an undiscovered territory
			_draw_dashed_curve(_roads, pts, Color(0.06, 0.05, 0.05, 0.55), 2.8, 3.0, 7.0)
			_draw_dashed_curve(_roads, pts, Color(0.56, 0.50, 0.44, 0.42), 1.4, 3.0, 7.0)

func _diamond_poly(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(0.0, -r),
		c + Vector2(r, 0.0),
		c + Vector2(0.0, r),
		c + Vector2(-r, 0.0),
	])

func _draw_markers() -> void:
	var font := ThemeDB.fallback_font
	var pulse_t := 0.5 + 0.5 * sin(_pulse * 3.8)

	# Draw undiscovered/normal first, then cleared, then selected, then current/hovered on top
	var order: Array[String] = []
	for id: String in StageDb.STAGES:
		if id != _selected and id != current_id and id != _hovered:
			order.append(id)
	if _selected != "" and not order.has(_selected):
		order.append(_selected)
	if current_id != "" and not order.has(current_id):
		order.append(current_id)
	if _hovered != "" and not order.has(_hovered):
		order.append(_hovered)

	for id: String in order:
		var pos := Vector2(StageDb.get_stage(id)["pin"]) * MAP_SIZE
		var known := state.discovered.has(id)
		var is_dun := StageDb.is_dungeon(id)
		var is_home := id == StageDb.HOME
		var is_here := id == current_id
		var is_sel := id == _selected
		var is_hov := id == _hovered
		var col := _status_color(id)
		var scale_f := 1.16 if is_hov else (1.08 if (is_sel or is_here) else 1.0)
		var alpha := 1.0 if known else 0.76

		# Pulsing amber beacon ring for player's current location
		if is_here:
			var rr := 13.5 + pulse_t * 6.0
			_markers.draw_arc(pos, rr, 0.0, TAU, 28, Color(1.0, 0.80, 0.30, 0.55 * (1.0 - pulse_t * 0.55)), 2.2, true)
			_markers.draw_arc(pos, 13.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.48, 0.85), 1.6, true)

		# Crisp selection reticle around selected marker
		if is_sel:
			var sr := (16.5 if is_dun else 15.0) * scale_f
			_markers.draw_arc(pos, sr, 0.0, TAU, 28, Color(0.04, 0.03, 0.03, 0.85), 3.6, true)
			_markers.draw_arc(pos, sr, 0.0, TAU, 28, C_GOLD, 1.8, true)

		# Marker emblem body
		if is_dun:
			var r := 11.5 * scale_f
			_markers.draw_colored_polygon(_diamond_poly(pos + Vector2(0, 2.0), r + 1.4), Color(0.02, 0.01, 0.02, 0.65 * alpha))
			_markers.draw_colored_polygon(_diamond_poly(pos, r + 1.2), Color(0.08, 0.04, 0.05, alpha))
			_markers.draw_colored_polygon(_diamond_poly(pos, r - 0.8), Color(0.62, 0.11, 0.14, alpha))
			_markers.draw_colored_polygon(_diamond_poly(pos, r - 3.6), Color(col.r, col.g, col.b, alpha))
			# Inner highlight facet
			_markers.draw_colored_polygon(_diamond_poly(pos + Vector2(0, -1.6), (r - 6.8) * 0.85), Color(1.0, 0.96, 0.88, 0.35 * alpha))
			# Sealed Final Dungeon X-mark until 3 dungeons are conquered
			if id == StageDb.FINAL and not state.can_enter(id):
				var k := 3.5 * scale_f
				_markers.draw_line(pos + Vector2(-k, -k), pos + Vector2(k, k), Color(0.10, 0.02, 0.03, 0.95), 2.0, true)
				_markers.draw_line(pos + Vector2(k, -k), pos + Vector2(-k, k), Color(0.10, 0.02, 0.03, 0.95), 2.0, true)
		elif is_home:
			var r := 10.5 * scale_f
			_markers.draw_circle(pos + Vector2(0, 2.0), r + 1.6, Color(0.02, 0.01, 0.02, 0.68))
			_markers.draw_circle(pos, r + 1.4, Color(0.10, 0.07, 0.04, 1.0))
			_markers.draw_circle(pos, r - 0.5, Color(0.86, 0.68, 0.32, 1.0))
			_markers.draw_circle(pos, r - 3.2, col)
			_markers.draw_circle(pos + Vector2(-1.8, -2.0), 2.3, Color(1.0, 0.98, 0.86, 0.65))
		else:
			var r := 9.2 * scale_f
			_markers.draw_circle(pos + Vector2(0, 2.0), r + 1.2, Color(0.02, 0.01, 0.02, 0.62 * alpha))
			_markers.draw_circle(pos, r + 1.0, Color(0.08, 0.06, 0.05, alpha))
			_markers.draw_circle(pos, r - 1.2, Color(0.42, 0.35, 0.27, alpha) if known else Color(0.24, 0.22, 0.23, alpha))
			_markers.draw_circle(pos, r - 2.6, Color(col.r, col.g, col.b, alpha))
			_markers.draw_circle(pos + Vector2(-1.6, -1.8), 2.0, Color(1.0, 0.98, 0.90, 0.42 * alpha))

		# Small cleared check/pip on conquered combat stages
		if state.cleared.has(id) and not is_here:
			var cp := pos + Vector2(7.5 * scale_f, -7.5 * scale_f)
			_markers.draw_circle(cp, 4.4, Color(0.04, 0.08, 0.05, 0.95))
			_markers.draw_circle(cp, 3.0, C_CLEARED)

		# Small golden crown chevron above current location
		if is_here:
			var top := pos + Vector2(0.0, -16.5)
			var tri := PackedVector2Array([top + Vector2(-5.0, -6.0), top + Vector2(5.0, -6.0), top])
			_markers.draw_colored_polygon(tri, Color(0.05, 0.03, 0.02, 0.95))
			var tri2 := PackedVector2Array([top + Vector2(-3.5, -5.0), top + Vector2(3.5, -5.0), top + Vector2(0.0, -1.2)])
			_markers.draw_colored_polygon(tri2, C_HERE)

		# Pulsing golden quest beacon on pins targeted by active quests
		var stage_quests := state.get_stage_quest_titles(id)
		if not stage_quests.is_empty():
			var qr := 15.5 + pulse_t * 4.2
			_markers.draw_arc(pos, qr, 0.0, TAU, 24, Color(1.0, 0.84, 0.28, 0.72 * (1.0 - pulse_t * 0.45)), 2.2, true)
			var qp := pos + Vector2(-10.5 * scale_f, -10.5 * scale_f)
			_markers.draw_circle(qp, 6.2, Color(0.06, 0.04, 0.02, 0.96))
			_markers.draw_circle(qp, 4.9, Color(0.98, 0.78, 0.22, 1.0))
			_markers.draw_string(font, qp + Vector2(-2.2, 3.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.08, 0.04, 0.02))

	# Floating crisp hover pill so user always knows which pin they are pointing at
	if _hovered != "":
		var pos := Vector2(StageDb.get_stage(_hovered)["pin"]) * MAP_SIZE
		var title := StageDb.stage_name(_hovered)
		if not state.discovered.has(_hovered):
			title += "  (Inexplorada)"
		elif StageDb.is_dungeon(_hovered):
			title += "  [Dungeon]"
		var tsize := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var pad := Vector2(10, 5)
		var box_sz := tsize + pad * 2.0
		var bx := clampf(pos.x - box_sz.x * 0.5, 10.0, MAP_SIZE - box_sz.x - 10.0)
		var by := pos.y - box_sz.y - 18.0
		if by < 10.0:
			by = pos.y + 18.0
		var rect := Rect2(Vector2(bx, by), box_sz)
		_markers.draw_rect(rect.grow(1.5), Color(0.68, 0.54, 0.36, 0.96), true)
		_markers.draw_rect(rect, Color(0.06, 0.055, 0.075, 0.95), true)
		_markers.draw_string(font, Vector2(bx + pad.x, by + box_sz.y - pad.y - 2.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_GOLD)

func _draw_seals() -> void:
	var cleared := state.dungeons_cleared()
	var req := StageDb.FINAL_DUNGEONS_REQUIRED
	var start_x := _seals_draw.size.x - float(req) * 24.0 + 10.0
	for i in range(req):
		var c := Vector2(start_x + float(i) * 24.0, 9.0)
		var lit := i < cleared
		_seals_draw.draw_colored_polygon(_diamond_poly(c, 7.5), Color(0.04, 0.03, 0.04, 1.0))
		_seals_draw.draw_colored_polygon(_diamond_poly(c, 6.2), C_GOLD if lit else Color(0.32, 0.24, 0.25, 0.9))
		_seals_draw.draw_colored_polygon(_diamond_poly(c, 4.2), C_CRIMSON if lit else Color(0.11, 0.09, 0.12, 1.0))

func _draw_legend() -> void:
	var font := ThemeDB.fallback_font
	var items := [
		["circle", C_HERE, "Você está aqui", Vector2(8, 10)],
		["circle", C_CLEARED, "Conquistada", Vector2(126, 10)],
		["circle", C_OPEN, "Aberta", Vector2(236, 10)],
		["diamond", C_CRIMSON, "Dungeon", Vector2(8, 30)],
		["circle", C_LOCKED, "Inexplorada", Vector2(126, 30)],
		["diamond", C_SEALED, "Selada", Vector2(236, 30)],
		["quest", Color(0.98, 0.78, 0.22), "Objetivo de missão ativa", Vector2(8, 50)],
	]
	for item in items:
		var shape: String = item[0]
		var col: Color = item[1]
		var label: String = item[2]
		var p: Vector2 = item[3]
		if shape == "diamond":
			_legend.draw_colored_polygon(_diamond_poly(p, 6.0), Color(0.06, 0.03, 0.04, 1.0))
			_legend.draw_colored_polygon(_diamond_poly(p, 4.4), col)
		elif shape == "quest":
			_legend.draw_circle(p, 6.0, Color(0.06, 0.04, 0.02, 1.0))
			_legend.draw_circle(p, 4.8, col)
			_legend.draw_string(font, p + Vector2(-2.2, 3.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.08, 0.04, 0.02))
		else:
			_legend.draw_circle(p, 5.5, Color(0.06, 0.05, 0.05, 1.0))
			_legend.draw_circle(p, 4.0, col)
		_legend.draw_string(font, p + Vector2(11.0, 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEXT)

## Roads lead to neighbours; places already visited can be reached from anywhere.
func _block_reason(id: String) -> String:
	if id == current_id:
		return "Você já está nesta região"
	if id == StageDb.FINAL and state.dungeons_cleared() < StageDb.FINAL_DUNGEONS_REQUIRED:
		return "Selado: vença %d dungeons (%d/%d)" % [StageDb.FINAL_DUNGEONS_REQUIRED, state.dungeons_cleared(), StageDb.FINAL_DUNGEONS_REQUIRED]
	if not state.discovered.has(id):
		return "Caminho desconhecido"
	if not state.visited.has(id) and not StageDb.neighbours(current_id).has(id):
		return "Chegue a pé por uma estrada conectada"
	if not can_travel:
		return "Impossível viajar durante combate"
	return ""

func _select(id: String) -> void:
	_selected = id
	_roads.queue_redraw()
	_markers.queue_redraw()

	for c in _info.get_children():
		c.queue_free()

	var st := StageDb.get_stage(id)
	var known := state.discovered.has(id)
	var is_dun := StageDb.is_dungeon(id)
	var tier := int(st["tier"])

	# Title
	_line(StageDb.stage_name(id).to_upper(), 19, C_GOLD)

	# Badge strip (kind + status)
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	_info.add_child(badges)

	var kind_col := Color(0.96, 0.44, 0.38) if is_dun else (C_GOLD if tier == 0 else Color(0.68, 0.80, 0.90))
	var kind_bg := Color(0.28, 0.08, 0.10, 0.95) if is_dun else (Color(0.24, 0.18, 0.08, 0.95) if tier == 0 else Color(0.11, 0.16, 0.22, 0.95))
	badges.add_child(_make_pill(StageDb.kind_label(id), kind_col, kind_bg))

	if id == current_id:
		badges.add_child(_make_pill("ATUAL", C_HERE, Color(0.24, 0.18, 0.07, 0.95)))
	elif state.cleared.has(id):
		badges.add_child(_make_pill("CONQUISTADA", C_CLEARED, Color(0.08, 0.22, 0.12, 0.95)))
	elif id == StageDb.FINAL and not state.can_enter(id):
		badges.add_child(_make_pill("SELADA", Color(0.96, 0.40, 0.40), Color(0.26, 0.06, 0.08, 0.95)))
	elif known:
		badges.add_child(_make_pill("DISPONÍVEL", C_OPEN, Color(0.18, 0.16, 0.14, 0.95)))
	else:
		badges.add_child(_make_pill("INEXPLORADA", C_MUTED, Color(0.12, 0.11, 0.13, 0.95)))

	# Danger Meter (visual 7-pip bar)
	if tier > 0:
		var danger_row := HBoxContainer.new()
		danger_row.add_theme_constant_override("separation", 8)
		_info.add_child(danger_row)

		var d_lbl := Label.new()
		d_lbl.text = "PERIGO"
		d_lbl.add_theme_font_size_override("font_size", 10)
		d_lbl.add_theme_color_override("font_color", C_MUTED)
		danger_row.add_child(d_lbl)

		var pips := Control.new()
		pips.custom_minimum_size = Vector2(118, 14)
		pips.draw.connect(func():
			for i in range(7):
				var r := Rect2(float(i) * 16.0, 3.0, 12.0, 8.0)
				if i < tier:
					var c := Color(0.86, 0.62, 0.26).lerp(Color(0.92, 0.18, 0.18), float(i) / 6.0)
					pips.draw_rect(r, c, true)
				else:
					pips.draw_rect(r, Color(0.16, 0.15, 0.18, 1.0), true)
					pips.draw_rect(r, Color(0.32, 0.28, 0.26, 0.8), false, 1.0)
		)
		danger_row.add_child(pips)

		var d_num := Label.new()
		d_num.text = "%d / 7" % tier
		d_num.add_theme_font_size_override("font_size", 11)
		d_num.add_theme_color_override("font_color", Color(0.95, 0.56, 0.42) if tier >= 5 else C_GOLD)
		danger_row.add_child(d_num)

	# Lore
	_line(String(st["lore"]), 13, C_TEXT)

	# Active Quest Objective Callout for this stage
	var stage_quests := state.get_stage_quest_titles(id)
	if not stage_quests.is_empty():
		var qbox := PanelContainer.new()
		var qsb := StyleBoxFlat.new()
		qsb.bg_color = Color(0.16, 0.12, 0.06, 0.94)
		qsb.border_color = Color(0.94, 0.76, 0.34, 0.95)
		qsb.set_border_width_all(1)
		qsb.border_width_left = 3
		qsb.set_corner_radius_all(3)
		qsb.set_content_margin_all(8)
		qbox.add_theme_stylebox_override("panel", qsb)
		_info.add_child(qbox)

		var qvb := VBoxContainer.new()
		qvb.add_theme_constant_override("separation", 2)
		qbox.add_child(qvb)

		var qhdr := Label.new()
		qhdr.text = "★ OBJETIVO DE MISSÃO ATIVA"
		qhdr.add_theme_font_size_override("font_size", 10)
		qhdr.add_theme_color_override("font_color", C_GOLD)
		qvb.add_child(qhdr)

		for qt in stage_quests:
			var ql := Label.new()
			ql.text = "• " + qt
			ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ql.add_theme_font_size_override("font_size", 12)
			ql.add_theme_color_override("font_color", Color(0.99, 0.92, 0.74))
			qvb.add_child(ql)

	# Threats & Boss / Champion card
	if tier > 0:
		var box := PanelContainer.new()
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.08, 0.065, 0.085, 0.88)
		bsb.border_color = Color(0.42, 0.22, 0.22, 0.72) if is_dun else Color(0.34, 0.29, 0.23, 0.72)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(3)
		bsb.set_content_margin_all(9)
		box.add_theme_stylebox_override("panel", bsb)
		_info.add_child(box)

		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override("separation", 5)
		box.add_child(bvb)

		if known:
			var sec_t := Label.new()
			sec_t.text = "AMEAÇAS DA REGIÃO"
			sec_t.add_theme_font_size_override("font_size", 10)
			sec_t.add_theme_color_override("font_color", C_MUTED)
			bvb.add_child(sec_t)

			var names: Array[String] = []
			for m: String in st["mobs"]:
				names.append(String(EnemyDb.ENEMIES[m]["name"]))
			var mobs_l := Label.new()
			mobs_l.text = ", ".join(names)
			mobs_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			mobs_l.add_theme_font_size_override("font_size", 12)
			mobs_l.add_theme_color_override("font_color", Color(0.90, 0.85, 0.78))
			bvb.add_child(mobs_l)

			var lead := Label.new()
			if is_dun:
				lead.text = "Senhor da Dungeon: %s" % EnemyDb.ENEMIES[st["boss"]]["name"]
				lead.add_theme_color_override("font_color", Color(0.98, 0.48, 0.44))
			else:
				lead.text = "Campeão: %s" % EnemyDb.ENEMIES[st["elite"]]["name"]
				lead.add_theme_color_override("font_color", Color(0.98, 0.68, 0.40))
			lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lead.add_theme_font_size_override("font_size", 12)
			bvb.add_child(lead)
		else:
			var unk := Label.new()
			unk.text = "Conquiste uma região vizinha para revelar os inimigos e abrir esta rota."
			unk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			unk.add_theme_font_size_override("font_size", 12)
			unk.add_theme_color_override("font_color", C_MUTED)
			bvb.add_child(unk)

	# Connected Roads as clickable navigation chips
	var r_title := Label.new()
	r_title.text = "ESTRADAS CONECTADAS"
	r_title.add_theme_font_size_override("font_size", 10)
	r_title.add_theme_color_override("font_color", C_MUTED)
	_info.add_child(r_title)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	_info.add_child(flow)

	for n_id in StageDb.neighbours(id):
		var chip := Button.new()
		var n_known := state.discovered.has(n_id)
		var prefix := "◆ " if StageDb.is_dungeon(n_id) else "• "
		chip.text = prefix + StageDb.stage_name(n_id)
		chip.focus_mode = Control.FOCUS_NONE
		chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		chip.add_theme_font_size_override("font_size", 11)
		chip.add_theme_color_override("font_color", C_CLEARED if state.cleared.has(n_id) else (C_OPEN if n_known else C_MUTED))
		chip.add_theme_color_override("font_hover_color", C_GOLD)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.11, 0.10, 0.13, 0.95)
		csb.border_color = Color(0.42, 0.35, 0.27, 0.85) if n_known else Color(0.24, 0.22, 0.24, 0.75)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(3)
		csb.content_margin_left = 8
		csb.content_margin_right = 8
		csb.content_margin_top = 4
		csb.content_margin_bottom = 4
		var csb_h := csb.duplicate() as StyleBoxFlat
		csb_h.bg_color = Color(0.19, 0.15, 0.14, 0.98)
		csb_h.border_color = C_GOLD
		chip.add_theme_stylebox_override("normal", csb)
		chip.add_theme_stylebox_override("hover", csb_h)
		chip.add_theme_stylebox_override("pressed", csb_h)
		chip.pressed.connect(_select.bind(n_id))
		flow.add_child(chip)

	# Action Button state & forged styling
	var why := _block_reason(id)
	_travel_btn.disabled = why != ""
	_travel_btn.text = why if why != "" else "Viajar para %s" % StageDb.stage_name(id)
	_style_iron_button(_travel_btn, why == "")

func _make_pill(text: String, fg: Color, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", fg)
	p.add_child(l)
	return p

func _make_rule() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 2)
	r.color = Color(0.58, 0.16, 0.17, 0.85)
	return r

func _style_iron_button(btn: Button, primary: bool) -> void:
	var n := StyleBoxFlat.new()
	n.set_corner_radius_all(3)
	n.set_border_width_all(2 if primary else 1)
	n.content_margin_left = 12
	n.content_margin_right = 12
	n.content_margin_top = 6
	n.content_margin_bottom = 6
	if primary:
		n.bg_color = Color(0.38, 0.09, 0.11, 0.98)
		n.border_color = Color(0.84, 0.66, 0.36, 0.98)
		btn.add_theme_color_override("font_color", Color(0.99, 0.93, 0.80))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))
	else:
		n.bg_color = Color(0.11, 0.105, 0.13, 0.95)
		n.border_color = Color(0.40, 0.34, 0.27, 0.85)
		btn.add_theme_color_override("font_color", C_TEXT)
		btn.add_theme_color_override("font_hover_color", C_GOLD)
	btn.add_theme_color_override("font_disabled_color", C_MUTED)

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.52, 0.13, 0.15, 1.0) if primary else Color(0.17, 0.15, 0.18, 0.98)
	h.border_color = C_GOLD

	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(0.08, 0.075, 0.09, 0.85)
	d.border_color = Color(0.24, 0.21, 0.22, 0.72)

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("disabled", d)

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
