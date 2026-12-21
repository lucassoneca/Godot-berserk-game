extends CanvasLayer
class_name BerserkHud

signal map_requested
signal journal_requested

var state: GameStateData

var hp_bar: ProgressBar
var stam_bar: ProgressBar
var sanity_bar: ProgressBar
var fury_bar: ProgressBar
var stats_label: Label
var ammo_label: Label
var zone_label: Label
var fps_label: Label
var prompt_panel: PanelContainer
var prompt_label: Label
var toast_box: VBoxContainer

var modal_backdrop: ColorRect
var modal_panel: PanelContainer
var modal_title: Label
var modal_subtitle: Label
var modal_body: VBoxContainer

var _active_modal: String = "" # "", "inventory", "npc"
var _active_npc: Npc3D = null
var _ui_root: Control
var _world_labels_layer: Control
var _world_label_entries: Array[Dictionary] = []
var objective_label: Label
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_label: Label
var _banner_title: Label
var _banner_sub: Label
var _fade: ColorRect
var _enemy_bars: Control
var _enemy_bar_rects: Array[Array] = [] # [Rect2, ratio, elite]
var _banner_tween: Tween
var _journal_btn: Button
var _tracker_box: VBoxContainer
var _tracker_rule: ColorRect
var _tracker_title: Label
var _tracker_body: Label
var _whisper_panel: PanelContainer
var _whisper_speaker: Label
var _whisper_text: Label
var _whisper_tween: Tween

func setup(game_state: GameStateData) -> void:
	state = game_state
	state.stats_changed.connect(_refresh_bars)
	state.inventory_changed.connect(_refresh_open_modal)
	state.quests_changed.connect(_on_quests_changed)
	state.toast_requested.connect(show_toast)
	_build_ui()
	_refresh_bars()
	_refresh_quest_tracker()

func _make_plate_style(
	bg_col: Color = Color(0.08, 0.075, 0.095, 0.90),
	border_col: Color = Color(0.48, 0.40, 0.31, 0.95),
	highlight: bool = false
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_width_top = 3 if highlight else 2
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _make_crimson_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.68, 0.16, 0.19, 0.90)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func _make_bar(fill_col: Color, height: int = 12) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(210, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.06, 0.95)
	bg.border_color = Color(0.32, 0.27, 0.22, 0.85)
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func _build_ui() -> void:
	# Shared root so every widget (buttons, scroll bars, plain labels) uses the same forged-iron theme
	_ui_root = Control.new()
	_ui_root.name = "UiRoot"
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.theme = _build_theme()
	add_child(_ui_root)

	# 0) Native-resolution projected world nameplates (sits behind HUD plates & modals — never mangled by 2x pixelation!)
	_world_labels_layer = Control.new()
	_world_labels_layer.name = "WorldNameplates"
	_world_labels_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_labels_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_world_labels_layer)

	# 1) Top-Left Forged-Iron Player Status Plate
	var top_left := PanelContainer.new()
	top_left.position = Vector2(18, 18)
	top_left.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.075, 0.095, 0.92), Color(0.50, 0.41, 0.31, 0.95), true))
	_ui_root.add_child(top_left)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 5)
	top_left.add_child(tl_vb)

	var title := Label.new()
	title.text = "GUTS  —  O ESPADACHIM NEGRO"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.94, 0.86, 0.68))
	tl_vb.add_child(title)
	tl_vb.add_child(_make_crimson_rule())

	hp_bar = _make_bar(Color(0.76, 0.14, 0.17), 13)
	stam_bar = _make_bar(Color(0.78, 0.64, 0.26), 9)
	sanity_bar = _make_bar(Color(0.36, 0.68, 0.80), 9)
	fury_bar = _make_bar(Color(0.88, 0.28, 0.14), 8)
	tl_vb.add_child(_labeled_bar("VIDA", hp_bar))
	tl_vb.add_child(_labeled_bar("VIGOR", stam_bar))
	tl_vb.add_child(_labeled_bar("SANID.", sanity_bar))
	tl_vb.add_child(_labeled_bar("FÚRIA", fury_bar))

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 12)
	stats_label.add_theme_color_override("font_color", Color(0.92, 0.78, 0.44))
	tl_vb.add_child(stats_label)

	ammo_label = Label.new()
	ammo_label.add_theme_font_size_override("font_size", 12)
	ammo_label.add_theme_color_override("font_color", Color(0.78, 0.80, 0.84))
	tl_vb.add_child(ammo_label)

	# 2) Top-Right Zone, Performance & Active Quest Tracker Plate
	var top_right := PanelContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN # long stage names widen to the left
	top_right.offset_left = -336
	top_right.offset_right = -18
	top_right.offset_top = 18
	top_right.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.075, 0.095, 0.90), Color(0.50, 0.41, 0.31, 0.95), true))
	_ui_root.add_child(top_right)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 4)
	top_right.add_child(tr_vb)

	zone_label = Label.new()
	zone_label.text = "VALE DA MINA DE GODO"
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zone_label.add_theme_font_size_override("font_size", 13)
	zone_label.add_theme_color_override("font_color", Color(0.94, 0.86, 0.70))
	tr_vb.add_child(zone_label)

	fps_label = Label.new()
	fps_label.text = "60 FPS  |  F2: HD-2D 2x"
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 11)
	fps_label.add_theme_color_override("font_color", Color(0.66, 0.76, 0.84))
	tr_vb.add_child(fps_label)

	objective_label = Label.new()
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	objective_label.add_theme_font_size_override("font_size", 12)
	objective_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.48))
	objective_label.visible = false
	tr_vb.add_child(objective_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 5)
	tr_vb.add_child(btn_row)

	var map_btn := Button.new()
	map_btn.text = "Mapa [M]"
	map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.pressed.connect(func(): map_requested.emit())
	btn_row.add_child(map_btn)

	_journal_btn = Button.new()
	_journal_btn.text = "Diário [L]"
	_journal_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_btn.focus_mode = Control.FOCUS_NONE
	_journal_btn.pressed.connect(func(): journal_requested.emit())
	btn_row.add_child(_journal_btn)

	var inv_btn := Button.new()
	inv_btn.text = "Mochila [I]"
	inv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_btn.focus_mode = Control.FOCUS_NONE
	inv_btn.pressed.connect(toggle_inventory)
	btn_row.add_child(inv_btn)

	_tracker_rule = _make_crimson_rule()
	tr_vb.add_child(_tracker_rule)

	_tracker_box = VBoxContainer.new()
	_tracker_box.add_theme_constant_override("separation", 2)
	tr_vb.add_child(_tracker_box)

	_tracker_title = Label.new()
	_tracker_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tracker_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker_title.add_theme_font_size_override("font_size", 12)
	_tracker_title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
	_tracker_box.add_child(_tracker_title)

	_tracker_body = Label.new()
	_tracker_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tracker_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker_body.add_theme_font_size_override("font_size", 11)
	_tracker_body.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	_tracker_box.add_child(_tracker_body)

	# 3) Bottom-Center Contextual Interaction Prompt
	prompt_panel = PanelContainer.new()
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_left = -175
	prompt_panel.offset_right = 175
	prompt_panel.offset_top = -96
	prompt_panel.offset_bottom = -58
	prompt_panel.visible = false
	prompt_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.075, 0.095, 0.94), Color(0.76, 0.58, 0.34, 0.95), true))
	_ui_root.add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 14)
	prompt_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.58))
	prompt_panel.add_child(prompt_label)

	# 4) Bottom Controls Strip
	var controls_panel := PanelContainer.new()
	controls_panel.anchor_left = 0.5
	controls_panel.anchor_right = 0.5
	controls_panel.anchor_top = 1.0
	controls_panel.anchor_bottom = 1.0
	controls_panel.offset_left = -530
	controls_panel.offset_right = 530
	controls_panel.offset_top = -46
	controls_panel.offset_bottom = -12
	controls_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.06, 0.06, 0.08, 0.84), Color(0.42, 0.35, 0.27, 0.90), false))
	_ui_root.add_child(controls_panel)

	var ctrl_lbl := Label.new()
	ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_lbl.add_theme_font_size_override("font_size", 11)
	ctrl_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	ctrl_lbl.text = "[WASD] Mover  |  [Shift] Correr  |  [Espaço] Rolar  |  [Click/J] Combo  |  [C] Canhão  |  [K] Besta  |  [Q] Fúria  |  [E] Interagir  |  [I] Mochila  |  [L] Diário  |  [M] Mapa  |  [F2] Pixel"
	controls_panel.add_child(ctrl_lbl)

	# 5) Toast Notification Stack
	toast_box = VBoxContainer.new()
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -240
	toast_box.offset_right = 240
	toast_box.offset_top = 24
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(toast_box)

	_build_stage_widgets()

	# 6) Reusable Forged-Iron Modal (Inventory / NPC Shop & Dialogue)
	modal_backdrop = ColorRect.new()
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.02, 0.02, 0.03, 0.68)
	modal_backdrop.visible = false
	_ui_root.add_child(modal_backdrop)

	modal_panel = PanelContainer.new()
	modal_panel.anchor_left = 0.5
	modal_panel.anchor_right = 0.5
	modal_panel.anchor_top = 0.5
	modal_panel.anchor_bottom = 0.5
	modal_panel.offset_left = -390
	modal_panel.offset_right = 390
	modal_panel.offset_top = -275
	modal_panel.offset_bottom = 275
	modal_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.075, 0.095, 0.97), Color(0.54, 0.44, 0.33, 0.98), true))
	modal_backdrop.add_child(modal_panel)

	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override("separation", 8)
	modal_panel.add_child(m_vb)

	var header := HBoxContainer.new()
	m_vb.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)

	modal_title = Label.new()
	modal_title.add_theme_font_size_override("font_size", 18)
	modal_title.add_theme_color_override("font_color", Color(0.95, 0.85, 0.62))
	title_box.add_child(modal_title)

	modal_subtitle = Label.new()
	modal_subtitle.add_theme_font_size_override("font_size", 12)
	modal_subtitle.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68))
	title_box.add_child(modal_subtitle)

	var close_btn := Button.new()
	close_btn.text = "Fechar [ESC]"
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_modal)
	header.add_child(close_btn)

	m_vb.add_child(_make_crimson_rule())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_vb.add_child(scroll)

	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 7)
	scroll.add_child(modal_body)

func _build_stage_widgets() -> void:
	# Thin health bars over wounded enemies, drawn at native resolution
	_enemy_bars = Control.new()
	_enemy_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_enemy_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_bars.draw.connect(func():
		for b in _enemy_bar_rects:
			var r: Rect2 = b[0]
			_enemy_bars.draw_rect(r.grow(1.0), Color(0.02, 0.02, 0.03, 0.9))
			_enemy_bars.draw_rect(Rect2(r.position, Vector2(r.size.x * float(b[1]), r.size.y)), Color(0.95, 0.42, 0.16) if b[2] else Color(0.78, 0.14, 0.17))
	)
	_ui_root.add_child(_enemy_bars)
	_ui_root.move_child(_enemy_bars, 1)

	boss_panel = PanelContainer.new()
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.anchor_top = 1.0
	boss_panel.anchor_bottom = 1.0
	boss_panel.offset_left = -300
	boss_panel.offset_right = 300
	boss_panel.offset_top = -156
	boss_panel.offset_bottom = -104
	boss_panel.visible = false
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.08, 0.04, 0.05, 0.92), Color(0.68, 0.16, 0.19, 0.95), true))
	_ui_root.add_child(boss_panel)
	var vb := VBoxContainer.new()
	boss_panel.add_child(vb)
	boss_label = Label.new()
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 14)
	boss_label.add_theme_color_override("font_color", Color(0.98, 0.78, 0.66))
	vb.add_child(boss_label)
	boss_bar = _make_bar(Color(0.80, 0.10, 0.14), 12)
	vb.add_child(boss_bar)

	# Atmospheric non-blocking whisper / boss-intro subtitle strip
	_whisper_panel = PanelContainer.new()
	_whisper_panel.anchor_left = 0.5
	_whisper_panel.anchor_right = 0.5
	_whisper_panel.anchor_top = 1.0
	_whisper_panel.anchor_bottom = 1.0
	_whisper_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_whisper_panel.offset_left = -350
	_whisper_panel.offset_right = 350
	_whisper_panel.offset_top = -232
	_whisper_panel.offset_bottom = -168
	_whisper_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_panel.modulate.a = 0.0
	_whisper_panel.visible = false
	_whisper_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.06, 0.05, 0.08, 0.90), Color(0.64, 0.48, 0.32, 0.92), true))
	_ui_root.add_child(_whisper_panel)
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 2)
	wvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_panel.add_child(wvb)
	_whisper_speaker = Label.new()
	_whisper_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_speaker.add_theme_font_size_override("font_size", 11)
	_whisper_speaker.add_theme_color_override("font_color", Color(0.96, 0.80, 0.48))
	wvb.add_child(_whisper_speaker)
	_whisper_text = Label.new()
	_whisper_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_whisper_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_text.add_theme_font_size_override("font_size", 13)
	_whisper_text.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	wvb.add_child(_whisper_text)

	_banner_title = Label.new()
	_banner_sub = Label.new()
	for spec: Array in [[_banner_title, 40, -150, -96, Color(0.96, 0.88, 0.70)], [_banner_sub, 16, -92, -64, Color(0.82, 0.76, 0.68)]]:
		var l: Label = spec[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.anchor_left = 0.0
		l.anchor_right = 1.0
		l.anchor_top = 0.5
		l.anchor_bottom = 0.5
		l.offset_top = spec[2]
		l.offset_bottom = spec[3]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", spec[1])
		l.add_theme_color_override("font_color", spec[4])
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.95))
		l.add_theme_constant_override("outline_size", 8)
		l.modulate.a = 0.0
		_ui_root.add_child(l)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0.01, 0.01, 0.02, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_fade)

func show_banner(title: String, subtitle: String, color: Color = Color(0.96, 0.88, 0.70), hold: float = 2.2) -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_title.add_theme_color_override("font_color", color)
	_banner_tween = create_tween()
	for l: Label in [_banner_title, _banner_sub]:
		l.modulate.a = 0.0
		_banner_tween.parallel().tween_property(l, "modulate:a", 1.0, 0.35)
	_banner_tween.tween_interval(hold)
	_banner_tween.tween_property(_banner_title, "modulate:a", 0.0, 0.6)
	_banner_tween.parallel().tween_property(_banner_sub, "modulate:a", 0.0, 0.6)

func show_whisper(speaker: String, text: String, accent: Color = Color(0.96, 0.82, 0.50), hold: float = 4.6) -> void:
	if _whisper_panel == null or text == "":
		return
	if _whisper_tween != null:
		_whisper_tween.kill()
	_whisper_speaker.text = speaker.to_upper()
	_whisper_speaker.add_theme_color_override("font_color", accent)
	_whisper_text.text = text
	_whisper_panel.add_theme_stylebox_override("panel", _make_plate_style(Color(0.06, 0.05, 0.08, 0.92), accent.darkened(0.22), true))
	_whisper_panel.visible = true
	_whisper_panel.modulate.a = 0.0
	_whisper_tween = create_tween()
	_whisper_tween.tween_property(_whisper_panel, "modulate:a", 1.0, 0.30)
	_whisper_tween.tween_interval(hold)
	_whisper_tween.tween_property(_whisper_panel, "modulate:a", 0.0, 0.55)
	_whisper_tween.tween_callback(func(): _whisper_panel.visible = false)

func _on_quests_changed() -> void:
	_refresh_quest_tracker()
	_refresh_open_modal()

func _refresh_quest_tracker() -> void:
	if _tracker_box == null or state == null:
		return
	var has_notif := state.has_journal_notification()
	if _journal_btn != null:
		_journal_btn.text = "Diário [L] •" if has_notif else "Diário [L]"
		_journal_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42) if has_notif else Color(0.92, 0.85, 0.70))

	var qid := state.tracked_quest_id
	if qid == "" and not state.active_quests.is_empty():
		qid = state.active_quests[0]

	if qid != "" and state.active_quests.has(qid):
		var q := QuestDb.get_quest(qid)
		_tracker_rule.visible = true
		_tracker_box.visible = true
		_tracker_title.text = "★ " + String(q["title"])
		if state.is_quest_ready(qid):
			var who := QuestDb.npc_display_name(String(q["turn_in"]))
			_tracker_body.text = "✓ Pronta! Volte a %s no Vale [?]" % who
			_tracker_body.add_theme_color_override("font_color", Color(0.54, 0.94, 0.62))
		else:
			var lines: Array[String] = []
			for obj: Dictionary in q.get("objectives", []):
				var need := int(obj.get("count", 1))
				var cur := state.get_objective_progress(qid, obj)
				var done := cur >= need
				var s := ("✓ " if done else "• ") + String(obj["label"])
				if need > 1:
					s += " (%d/%d)" % [cur, need]
				lines.append(s)
			_tracker_body.text = "\n".join(lines)
			_tracker_body.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
		return

	var next_main := state.get_next_available_main_quest()
	if not next_main.is_empty():
		_tracker_rule.visible = true
		_tracker_box.visible = true
		_tracker_title.text = String(next_main["title"])
		_tracker_body.text = "• Fale com %s no Vale de Godo [!]" % QuestDb.npc_display_name(String(next_main["giver"]))
		_tracker_body.add_theme_color_override("font_color", Color(0.68, 0.86, 0.98))
	else:
		_tracker_rule.visible = false
		_tracker_box.visible = false

## The new stage is revealed from black.
func fade_in(duration: float = 0.55) -> void:
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, duration)

func set_objective(text: String) -> void:
	objective_label.visible = text != ""
	objective_label.text = text

func clear_world_labels() -> void:
	for entry in _world_label_entries:
		(entry["label"] as Label).queue_free()
	_world_label_entries.clear()

func update_enemies(enemies: Array[Enemy3D], cam: Camera3D, sub_vp: SubViewport, vp_container: SubViewportContainer) -> void:
	_enemy_bar_rects.clear()
	var boss: Enemy3D = null
	var ratio := vp_container.size / Vector2(sub_vp.size).max(Vector2.ONE)
	for e in enemies:
		if not e.is_alive():
			continue
		if e.is_boss:
			boss = e
		elif e.hp < e.max_hp and not state.ui_open:
			var wp := e.get_label_world_pos()
			if not cam.is_position_behind(wp):
				var p := cam.unproject_position(wp) * ratio
				var w := 64.0 if e.is_elite else 40.0
				_enemy_bar_rects.append([Rect2(p - Vector2(w * 0.5, 0.0), Vector2(w, 5.0)), float(e.hp) / float(e.max_hp), e.is_elite])
	_enemy_bars.queue_redraw()
	boss_panel.visible = boss != null and not state.ui_open
	if boss != null:
		boss_label.text = boss.display_name.to_upper()
		boss_bar.max_value = boss.max_hp
		boss_bar.value = boss.hp

func register_world_label(node: Node3D, text: String, color: Color) -> void:
	if _world_labels_layer == null:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 0.96))
	lbl.add_theme_constant_override("outline_size", 4)
	_world_labels_layer.add_child(lbl)
	_world_label_entries.append({
		"node": node,
		"label": lbl,
	})

func update_world_labels(cam: Camera3D, sub_vp: SubViewport, vp_container: SubViewportContainer, player_pos: Vector3) -> void:
	if _world_labels_layer == null or cam == null or sub_vp == null or vp_container == null:
		return
	var hide_all := state != null and state.ui_open
	var sv_size := Vector2(sub_vp.size)
	var dst_size := vp_container.size
	if sv_size.x <= 0.0 or sv_size.y <= 0.0 or dst_size.x <= 0.0 or dst_size.y <= 0.0:
		return
	var scale_ratio := dst_size / sv_size

	for entry in _world_label_entries:
		var lbl: Label = entry["label"]
		if hide_all or not is_instance_valid(entry["node"]) or not (entry["node"] as Node3D).is_inside_tree():
			lbl.visible = false
			continue
		var node: Node3D = entry["node"]

		var world_pos: Vector3 = node.call("get_label_world_pos")
		var dist := player_pos.distance_to(node.global_position)
		if dist > 16.5 or cam.is_position_behind(world_pos):
			lbl.visible = false
			continue

		var screen_pos := cam.unproject_position(world_pos) * scale_ratio
		# Keep inside playable screen area & never collide with top HUD corner plates or bottom bar
		if screen_pos.x < 36.0 or screen_pos.x > dst_size.x - 36.0 or screen_pos.y < 24.0 or screen_pos.y > dst_size.y - 60.0:
			lbl.visible = false
			continue
		if (screen_pos.x < 335.0 and screen_pos.y < 185.0) or (screen_pos.x > dst_size.x - 355.0 and screen_pos.y < 215.0):
			lbl.visible = false
			continue

		if node is Npc3D and state != null:
			var npc := node as Npc3D
			var marker := state.get_npc_marker(npc.npc_id)
			if marker == "[?]":
				lbl.text = "[?] " + npc.display_name
				lbl.add_theme_color_override("font_color", Color(0.52, 0.96, 0.62))
			elif marker == "[!]":
				lbl.text = "[!] " + npc.display_name
				lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
			else:
				lbl.text = npc.display_name
				lbl.add_theme_color_override("font_color", npc.get_label_color())

		var alpha := clampf(1.0 - maxf(0.0, dist - 12.5) / 4.0, 0.0, 1.0)
		var sz := lbl.get_minimum_size()
		lbl.position = Vector2(roundf(screen_pos.x - sz.x * 0.5), roundf(screen_pos.y - sz.y))
		lbl.modulate.a = alpha
		lbl.visible = alpha > 0.04

func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 13

	t.set_stylebox("normal", "Button", _make_button_style(Color(0.13, 0.11, 0.12, 0.96), Color(0.46, 0.38, 0.30, 0.95)))
	t.set_stylebox("hover", "Button", _make_button_style(Color(0.20, 0.15, 0.14, 0.98), Color(0.78, 0.62, 0.38, 1.0)))
	t.set_stylebox("pressed", "Button", _make_button_style(Color(0.30, 0.08, 0.10, 0.98), Color(0.68, 0.16, 0.19, 1.0)))
	t.set_stylebox("disabled", "Button", _make_button_style(Color(0.08, 0.08, 0.09, 0.85), Color(0.25, 0.22, 0.20, 0.8)))
	var focus := _make_button_style(Color(0, 0, 0, 0), Color(0.78, 0.62, 0.38, 0.8))
	focus.draw_center = false
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", Color(0.92, 0.85, 0.70))
	t.set_color("font_hover_color", "Button", Color(0.98, 0.90, 0.68))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.86, 0.80))
	t.set_color("font_focus_color", "Button", Color(0.95, 0.87, 0.70))
	t.set_color("font_disabled_color", "Button", Color(0.48, 0.45, 0.42))
	t.set_font_size("font_size", "Button", 12)

	t.set_color("font_color", "Label", Color(0.86, 0.82, 0.74))
	t.set_color("font_outline_color", "Label", Color(0.02, 0.02, 0.03))
	t.set_font_size("font_size", "Label", 13)

	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(0.46, 0.38, 0.30, 0.9)
	grabber.set_corner_radius_all(2)
	var grabber_hl := grabber.duplicate() as StyleBoxFlat
	grabber_hl.bg_color = Color(0.68, 0.16, 0.19, 0.95)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.04, 0.04, 0.06, 0.8)
	track.set_corner_radius_all(2)
	track.content_margin_left = 4
	track.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber_hl)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber_hl)
	return t

func _get_rarity_color(rarity: String) -> Color:
	match rarity.to_lower():
		"lendario":
			return Color(0.98, 0.80, 0.34)
		"raro":
			return Color(0.52, 0.78, 0.98)
		"incomum":
			return Color(0.54, 0.88, 0.58)
		_:
			return Color(0.84, 0.80, 0.74)

func _rarity_label_pt(rarity: String) -> String:
	match rarity.to_lower():
		"lendario":
			return "LENDÁRIO"
		"raro":
			return "RARO"
		"incomum":
			return "INCOMUM"
		_:
			return "COMUM"

func _slot_label_pt(slot: String) -> String:
	match slot:
		"weapon":
			return "ARMA"
		"armor":
			return "ARMADURA"
		"ranged":
			return "DISTÂNCIA"
		_:
			return slot.to_upper()

func _make_icon_slot(icon_path: String, border_col: Color = Color(0.46, 0.38, 0.30, 0.9)) -> PanelContainer:
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.07, 0.95)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	frame.add_theme_stylebox_override("panel", sb)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(36, 36)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if icon_path != "":
		var tex := load(icon_path) as Texture2D
		if tex != null:
			tr.texture = tex
	frame.add_child(tr)
	return frame

func _labeled_bar(lbl_text: String, bar: ProgressBar) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = lbl_text
	l.custom_minimum_size = Vector2(52, 0)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
	hb.add_child(l)
	hb.add_child(bar)
	return hb

func _refresh_bars() -> void:
	if state == null:
		return
	hp_bar.max_value = state.max_hp
	hp_bar.value = state.hp
	stam_bar.max_value = state.max_stamina
	stam_bar.value = state.stamina
	sanity_bar.max_value = state.max_sanity
	sanity_bar.value = state.sanity
	fury_bar.max_value = state.max_fury
	fury_bar.value = state.fury

	stats_label.text = "Ouro: %d   |   ATK: %d   |   DEF: %d   |   CRIT: %d%%" % [
		state.gold, state.get_total_attack(), state.get_total_defense(), state.get_total_crit()
	]
	ammo_label.text = "Canhão [C]: %d   |   Virotes [K]: %d" % [state.cannon_ammo, state.crossbow_ammo]

func update_status(zone_name: String, pixel_mode_label: String) -> void:
	zone_label.text = zone_name
	fps_label.text = "%d FPS  |  F2: %s" % [Engine.get_frames_per_second(), pixel_mode_label]

func set_prompt(text: String) -> void:
	prompt_panel.visible = text != ""
	prompt_label.text = text

func show_toast(message: String, color: Color = Color(0.95, 0.85, 0.62)) -> void:
	while toast_box.get_child_count() >= 3:
		var oldest := toast_box.get_child(0)
		toast_box.remove_child(oldest)
		oldest.queue_free()
	var p := PanelContainer.new()
	var sb := _make_plate_style(Color(0.08, 0.07, 0.09, 0.92), color, false)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = message
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	p.add_child(lbl)
	toast_box.add_child(p)

	var tween := p.create_tween()
	tween.tween_interval(2.6)
	tween.tween_property(p, "modulate:a", 0.0, 0.45)
	tween.tween_callback(p.queue_free)

func toggle_inventory() -> void:
	if _active_modal == "inventory":
		close_modal()
	else:
		open_inventory()

func open_inventory() -> void:
	_active_modal = "inventory"
	_active_npc = null
	state.ui_open = true
	modal_backdrop.visible = true
	modal_title.text = "INVENTÁRIO DO ESPADACHIM"
	modal_subtitle.text = "Ouro: %d  |  Venda itens por 60%% do valor" % state.gold
	_rebuild_inventory_body()

func open_npc(npc: Npc3D) -> void:
	_active_modal = "npc"
	_active_npc = npc
	state.ui_open = true
	state.record_npc_talk(npc.npc_id)
	modal_backdrop.visible = true
	modal_title.text = "%s — %s" % [npc.display_name.to_upper(), npc.role_title]
	modal_subtitle.text = "Ouro disponível: %d  •  Ato %d de 6" % [state.gold, mini(6, state.get_current_act())]
	_rebuild_npc_body(npc)

func close_modal() -> void:
	_active_modal = ""
	_active_npc = null
	state.ui_open = false
	modal_backdrop.visible = false

func _refresh_open_modal() -> void:
	if _active_modal == "inventory":
		open_inventory()
	elif _active_modal == "npc" and _active_npc != null:
		open_npc(_active_npc)

func _clear_modal_body() -> void:
	for c in modal_body.get_children():
		c.queue_free()

func _rebuild_inventory_body() -> void:
	_clear_modal_body()

	var eq_hdr := Label.new()
	eq_hdr.text = "EQUIPADO"
	eq_hdr.add_theme_color_override("font_color", Color(0.90, 0.74, 0.44))
	modal_body.add_child(eq_hdr)

	for slot in ["weapon", "armor", "ranged"]:
		var it = state.equipped.get(slot)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		var rcol := _get_rarity_color(String(it.get("rarity", "comum"))) if it != null else Color(0.35, 0.32, 0.28)
		hb.add_child(_make_icon_slot(String(it.get("icon", "")) if it != null else "", rcol))
		var row := Label.new()
		row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if it != null:
			row.text = "[%s] %s (%s) — ATK +%d | DEF +%d | CRIT +%d%%" % [
				_slot_label_pt(slot), it["name"], _rarity_label_pt(String(it["rarity"])), it["atk"], it["def"], it["crit"]
			]
			row.add_theme_color_override("font_color", rcol)
		else:
			row.text = "[%s] Vazio" % _slot_label_pt(slot)
		row.add_theme_font_size_override("font_size", 12)
		hb.add_child(row)
		modal_body.add_child(hb)

	var bag_hdr := Label.new()
	bag_hdr.text = "\nMOCHILA (%d itens)" % state.inventory.size()
	bag_hdr.add_theme_color_override("font_color", Color(0.90, 0.74, 0.44))
	modal_body.add_child(bag_hdr)

	if state.inventory.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Nenhum equipamento guardado. Explore baús ou compre com Godo e Rickert."
		modal_body.add_child(empty_lbl)
		return

	for item in state.inventory:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var rcol := _get_rarity_color(String(item.get("rarity", "comum")))
		hb.add_child(_make_icon_slot(String(item.get("icon", "")), rcol))

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.text = "%s (%s) — ATK +%d | DEF +%d | CRIT +%d%%" % [
			item["name"], _rarity_label_pt(String(item["rarity"])), item["atk"], item["def"], item["crit"]
		]
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", rcol)
		hb.add_child(info)

		var uid := int(item["uid"])
		var eq_btn := Button.new()
		eq_btn.text = "Equipar"
		eq_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		eq_btn.pressed.connect(func(): state.equip_item(uid))
		hb.add_child(eq_btn)

		var sell_btn := Button.new()
		sell_btn.text = "Vender (+%dg)" % state.get_sell_price(item)
		sell_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell_btn.pressed.connect(func(): state.sell_item(uid))
		hb.add_child(sell_btn)
		modal_body.add_child(hb)

func _make_quest_card(border_col: Color, bg_col: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_left = 4
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	return card

func _quest_reward_summary(q: Dictionary) -> String:
	var rew: Dictionary = q.get("rewards", {})
	var parts: Array[String] = []
	if int(rew.get("gold", 0)) > 0:
		parts.append("+%d ouro" % int(rew["gold"]))
	if int(rew.get("cannon_ammo", 0)) > 0:
		parts.append("+%d Canhão" % int(rew["cannon_ammo"]))
	if int(rew.get("crossbow_ammo", 0)) > 0:
		parts.append("+%d Virotes" % int(rew["crossbow_ammo"]))
	var gear = rew.get("gear", null)
	if gear is Dictionary and not gear.is_empty():
		parts.append("%s (%s)" % [String(gear["name"]), _rarity_label_pt(String(gear["rarity"]))])
	if bool(rew.get("full_restore", false)):
		parts.append("Cura + Sanidade 100%")
	return "Recompensa: " + ", ".join(parts) if not parts.is_empty() else ""

func _rebuild_npc_body(npc: Npc3D) -> void:
	_clear_modal_body()

	var dynamic_speech := LoreDb.get_npc_speech(npc.npc_id, state.get_current_act())
	var speech := Label.new()
	speech.text = "\"%s\"" % (dynamic_speech if dynamic_speech != "" else npc.greeting)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size", 14)
	speech.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	modal_body.add_child(speech)

	# Quests section: Ready to claim -> Available to accept -> In progress
	var npc_q := state.get_npc_quests(npc.npc_id)
	var ready_list: Array = npc_q["ready"]
	var avail_list: Array = npc_q["available"]
	var prog_list: Array = npc_q["in_progress"]

	for qid_v in ready_list:
		var qid := String(qid_v)
		var q := QuestDb.get_quest(qid)
		var card := _make_quest_card(Color(0.46, 0.88, 0.56, 0.95), Color(0.06, 0.12, 0.08, 0.94))
		modal_body.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)

		var hdr := Label.new()
		hdr.text = "[?] MISSÃO CONCLUÍDA — %s" % String(q["title"])
		hdr.add_theme_font_size_override("font_size", 13)
		hdr.add_theme_color_override("font_color", Color(0.56, 0.96, 0.64))
		vb.add_child(hdr)

		var dl := Label.new()
		dl.text = "\"%s\"" % String(q["complete_dialogue"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82))
		vb.add_child(dl)

		var rw_txt := _quest_reward_summary(q)
		if rw_txt != "":
			var rl := Label.new()
			rl.text = rw_txt
			rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.48))
			vb.add_child(rl)

		var claim_btn := Button.new()
		claim_btn.text = "Concluir Missão e Receber Recompensa"
		claim_btn.pressed.connect(func(): state.claim_quest(qid))
		vb.add_child(claim_btn)

	for qid_v in avail_list:
		var qid := String(qid_v)
		var q := QuestDb.get_quest(qid)
		var is_main := String(q["kind"]) == "main"
		var card := _make_quest_card(Color(0.88, 0.24, 0.24, 0.95) if is_main else Color(0.84, 0.66, 0.34, 0.95), Color(0.12, 0.07, 0.08, 0.94) if is_main else Color(0.10, 0.09, 0.08, 0.94))
		modal_body.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)

		var hdr := Label.new()
		hdr.text = "[!] %s — %s" % ["CAMPANHA PRINCIPAL" if is_main else "CONTRATO SECUNDÁRIO", String(q["title"])]
		hdr.add_theme_font_size_override("font_size", 13)
		hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		vb.add_child(hdr)

		var dl := Label.new()
		dl.text = "\"%s\"" % String(q["offer_dialogue"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color(0.90, 0.87, 0.80))
		vb.add_child(dl)

		var objs: Array[String] = []
		for obj: Dictionary in q.get("objectives", []):
			objs.append("• " + String(obj["label"]))
		var ol := Label.new()
		ol.text = "\n".join(objs)
		ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ol.add_theme_font_size_override("font_size", 11)
		ol.add_theme_color_override("font_color", Color(0.74, 0.84, 0.96))
		vb.add_child(ol)

		var rw_txt := _quest_reward_summary(q)
		if rw_txt != "":
			var rl := Label.new()
			rl.text = rw_txt
			rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", Color(0.95, 0.80, 0.44))
			vb.add_child(rl)

		var acc_btn := Button.new()
		acc_btn.text = "Aceitar Missão"
		acc_btn.pressed.connect(func(): state.accept_quest(qid))
		vb.add_child(acc_btn)

	for qid_v in prog_list:
		var qid := String(qid_v)
		var q := QuestDb.get_quest(qid)
		var card := _make_quest_card(Color(0.46, 0.40, 0.32, 0.85), Color(0.08, 0.08, 0.10, 0.90))
		modal_body.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		var hdr := Label.new()
		hdr.text = "EM ANDAMENTO — %s" % String(q["title"])
		hdr.add_theme_font_size_override("font_size", 12)
		hdr.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
		vb.add_child(hdr)

		var dl := Label.new()
		dl.text = "\"%s\"" % String(q["progress_dialogue"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68))
		vb.add_child(dl)

	if npc.npc_id == "casca":
		var rest_btn := Button.new()
		rest_btn.text = "Ficar ao lado de Casca (Restaurar Sanidade 100% + Cura)"
		rest_btn.pressed.connect(func():
			state.restore_sanity_at_casca()
			close_modal()
		)
		modal_body.add_child(rest_btn)
		return

	if npc.has_shop:
		var shop_hdr := Label.new()
		shop_hdr.text = "\nLOJA & FORJA (Atributos sorteados a cada peça)"
		shop_hdr.add_theme_color_override("font_color", Color(0.90, 0.74, 0.42))
		modal_body.add_child(shop_hdr)

		var stock: Array = state.shops.get(npc.npc_id, [])
		for idx in range(stock.size()):
			var it: Dictionary = stock[idx]
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			var is_gear := String(it.get("kind", "gear")) == "gear"
			var rcol := _get_rarity_color(String(it.get("rarity", "comum"))) if is_gear else Color(0.86, 0.82, 0.74)
			hb.add_child(_make_icon_slot(String(it.get("icon", "")), rcol))

			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if is_gear:
				lbl.text = "%s (%s) — ATK +%d | DEF +%d | CRIT +%d%%" % [
					it["name"], _rarity_label_pt(String(it["rarity"])), it["atk"], it["def"], it["crit"]
				]
			else:
				lbl.text = "%s — %s" % [it["name"], it["desc"]]
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", rcol)
			hb.add_child(lbl)

			var buy_btn := Button.new()
			buy_btn.text = "Comprar (%dg)" % int(it["price"])
			buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var capture_idx := idx
			buy_btn.pressed.connect(func(): state.buy_shop_item(npc.npc_id, capture_idx))
			hb.add_child(buy_btn)
			modal_body.add_child(hb)

		# Quick-sell section for player's bag items (60% value)
		if not state.inventory.is_empty():
			var sell_hdr := Label.new()
			sell_hdr.text = "\nVENDER DA MOCHILA (60% do valor)"
			sell_hdr.add_theme_color_override("font_color", Color(0.84, 0.62, 0.42))
			modal_body.add_child(sell_hdr)
			for item in state.inventory:
				var shb := HBoxContainer.new()
				shb.add_theme_constant_override("separation", 8)
				var scol := _get_rarity_color(String(item.get("rarity", "comum")))
				shb.add_child(_make_icon_slot(String(item.get("icon", "")), scol))
				var slbl := Label.new()
				slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				slbl.text = "%s (%s)" % [item["name"], _rarity_label_pt(String(item["rarity"]))]
				slbl.add_theme_font_size_override("font_size", 12)
				slbl.add_theme_color_override("font_color", scol)
				shb.add_child(slbl)
				var uid := int(item["uid"])
				var sbtn := Button.new()
				sbtn.text = "Vender (+%dg)" % state.get_sell_price(item)
				sbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				sbtn.pressed.connect(func(): state.sell_item(uid))
				shb.add_child(sbtn)
				modal_body.add_child(shb)

func _unhandled_input(event: InputEvent) -> void:
	if state.ui_open and _active_modal == "":
		return # another full-screen panel (world map) owns the input
	if event.is_action_pressed("inventory"):
		toggle_inventory()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _active_modal != "":
		close_modal()
		get_viewport().set_input_as_handled()
