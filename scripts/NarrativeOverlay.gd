extends Control
class_name NarrativeOverlay

## Cinematic dark-fantasy slideshow modal for the Pre-Eclipse / Eclipse Prologue
## and the Campaign Epilogue, rendered with bespoke animated vector artwork,
## atmospheric particles, smooth transitions, and optional auto-play.

signal finished(kind: String)

const AUTO_SLIDE_DURATION := 9.5
const C_GOLD := Color(0.96, 0.85, 0.58)
const C_TEXT := Color(0.90, 0.86, 0.78)
const C_MUTED := Color(0.64, 0.60, 0.56)

var state: GameStateData
var _slides: Array[Dictionary] = []
var _kind: String = "prologue"
var _idx: int = 0
var _time: float = 0.0
var _slide_age: float = 0.0
var _auto_play: bool = true
var _particles: Array[Dictionary] = []

var _frame: PanelContainer
var _art: Control
var _era_lbl: Label
var _title_lbl: Label
var _body_lbl: Label
var _quote_lbl: Label
var _accent_rule: ColorRect
var _dots_ctrl: Control
var _auto_bar: ProgressBar
var _prev_btn: Button
var _auto_btn: Button
var _next_btn: Button
var _skip_btn: Button
var _content_box: VBoxContainer
var _fade_tween: Tween

var _tex_behelit: Texture2D
var _tex_brand: Texture2D
var _tex_sword: Texture2D

func setup(p_state: GameStateData, plate: StyleBoxFlat) -> void:
	state = p_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	_tex_behelit = load("res://assets/icons/behelit_desperto.png") as Texture2D
	_tex_brand = load("res://assets/icons/marca_sacrificio.png") as Texture2D
	_tex_sword = load("res://assets/icons/matadora_dragoes.png") as Texture2D

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.012, 0.010, 0.018, 0.96)
	add_child(backdrop)

	_frame = PanelContainer.new()
	var outer := plate.duplicate() as StyleBoxFlat
	outer.bg_color = Color(0.055, 0.048, 0.068, 0.99)
	outer.border_color = Color(0.62, 0.48, 0.34, 0.96)
	outer.set_border_width_all(2)
	outer.border_width_top = 3
	outer.content_margin_left = 18
	outer.content_margin_right = 18
	outer.content_margin_top = 16
	outer.content_margin_bottom = 14
	_frame.add_theme_stylebox_override("panel", outer)
	_frame.anchor_left = 0.5
	_frame.anchor_right = 0.5
	_frame.anchor_top = 0.5
	_frame.anchor_bottom = 0.5
	_frame.offset_left = -490
	_frame.offset_right = 490
	_frame.offset_top = -326
	_frame.offset_bottom = 326
	add_child(_frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_frame.add_child(vb)

	# 1) Top Cinematic Illustrated Canvas
	var art_frame := PanelContainer.new()
	var af_sb := StyleBoxFlat.new()
	af_sb.bg_color = Color(0.02, 0.018, 0.028, 1.0)
	af_sb.border_color = Color(0.46, 0.36, 0.27, 0.92)
	af_sb.set_border_width_all(2)
	af_sb.set_corner_radius_all(3)
	af_sb.set_content_margin_all(2)
	art_frame.add_theme_stylebox_override("panel", af_sb)
	vb.add_child(art_frame)

	_art = Control.new()
	_art.custom_minimum_size = Vector2(0, 316)
	_art.clip_contents = true
	_art.mouse_filter = Control.MOUSE_FILTER_PASS
	_art.draw.connect(_draw_slide_art)
	_art.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_go_next()
	)
	art_frame.add_child(_art)

	# Thin auto-advance progress bar right below the illustration
	_auto_bar = ProgressBar.new()
	_auto_bar.show_percentage = false
	_auto_bar.custom_minimum_size = Vector2(0, 4)
	_auto_bar.max_value = AUTO_SLIDE_DURATION
	var ab_bg := StyleBoxFlat.new()
	ab_bg.bg_color = Color(0.08, 0.07, 0.10, 0.95)
	var ab_fill := StyleBoxFlat.new()
	ab_fill.bg_color = Color(0.76, 0.20, 0.22, 0.95)
	_auto_bar.add_theme_stylebox_override("background", ab_bg)
	_auto_bar.add_theme_stylebox_override("fill", ab_fill)
	vb.add_child(_auto_bar)

	# 2) Story Text Block
	_content_box = VBoxContainer.new()
	_content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 6)
	vb.add_child(_content_box)

	var hdr_row := HBoxContainer.new()
	_content_box.add_child(hdr_row)

	var titles_vb := VBoxContainer.new()
	titles_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles_vb.add_theme_constant_override("separation", 2)
	hdr_row.add_child(titles_vb)

	_era_lbl = Label.new()
	_era_lbl.add_theme_font_size_override("font_size", 11)
	_era_lbl.add_theme_color_override("font_color", Color(0.84, 0.50, 0.42))
	titles_vb.add_child(_era_lbl)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", C_GOLD)
	titles_vb.add_child(_title_lbl)

	_dots_ctrl = Control.new()
	_dots_ctrl.custom_minimum_size = Vector2(150, 26)
	_dots_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dots_ctrl.draw.connect(_draw_dots)
	hdr_row.add_child(_dots_ctrl)

	_accent_rule = ColorRect.new()
	_accent_rule.custom_minimum_size = Vector2(0, 2)
	_accent_rule.color = Color(0.70, 0.18, 0.20, 0.90)
	_content_box.add_child(_accent_rule)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", 14)
	_body_lbl.add_theme_color_override("font_color", C_TEXT)
	_content_box.add_child(_body_lbl)

	_quote_lbl = Label.new()
	_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote_lbl.add_theme_font_size_override("font_size", 13)
	_quote_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.56))
	_content_box.add_child(_quote_lbl)

	# 3) Bottom Controls Bar
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	vb.add_child(footer)

	_prev_btn = Button.new()
	_prev_btn.text = "◀ Anterior"
	_prev_btn.custom_minimum_size = Vector2(118, 36)
	_prev_btn.focus_mode = Control.FOCUS_NONE
	_prev_btn.pressed.connect(_go_prev)
	footer.add_child(_prev_btn)

	_auto_btn = Button.new()
	_auto_btn.custom_minimum_size = Vector2(162, 36)
	_auto_btn.focus_mode = Control.FOCUS_NONE
	_auto_btn.pressed.connect(_toggle_auto)
	footer.add_child(_auto_btn)

	var hint := Label.new()
	hint.text = "[Espaço / Enter / Clique] Avançar   •   [← / →] Navegar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", C_MUTED)
	footer.add_child(hint)

	_skip_btn = Button.new()
	_skip_btn.text = "Pular [ESC]"
	_skip_btn.custom_minimum_size = Vector2(110, 36)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(_finish)
	footer.add_child(_skip_btn)

	_next_btn = Button.new()
	_next_btn.custom_minimum_size = Vector2(175, 36)
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.pressed.connect(_go_next)
	footer.add_child(_next_btn)

func open_slideshow(kind: String, slides: Array[Dictionary], auto_play: bool = true) -> void:
	if slides.is_empty():
		return
	_kind = kind
	_slides = slides
	_idx = 0
	_time = 0.0
	_slide_age = 0.0
	_auto_play = auto_play
	state.ui_open = true
	visible = true
	_seed_particles()
	_refresh_auto_button()
	_apply_slide(false)

func _seed_particles() -> void:
	_particles.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4219
	for i in range(48):
		_particles.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(1.4, 3.8),
			"vx": rng.randf_range(-0.025, 0.025),
			"vy": rng.randf_range(-0.075, -0.022),
			"phase": rng.randf() * TAU,
		})

func _refresh_auto_button() -> void:
	_auto_btn.text = "Auto-Avanço: LIGADO" if _auto_play else "Auto-Avanço: PAUSADO"
	_auto_bar.visible = _auto_play

func _toggle_auto() -> void:
	_auto_play = not _auto_play
	_slide_age = 0.0
	_refresh_auto_button()

func _apply_slide(animate: bool = true) -> void:
	var sl: Dictionary = _slides[_idx]
	_slide_age = 0.0
	_era_lbl.text = "%s   (%d / %d)" % [String(sl.get("era", "")), _idx + 1, _slides.size()]
	_title_lbl.text = String(sl.get("title", ""))
	_body_lbl.text = String(sl.get("body", ""))
	_quote_lbl.text = String(sl.get("quote", ""))
	var accent: Color = sl.get("accent", C_GOLD)
	_accent_rule.color = accent
	_title_lbl.add_theme_color_override("font_color", accent.lerp(C_GOLD, 0.35))
	_quote_lbl.add_theme_color_override("font_color", accent.lerp(Color(0.96, 0.90, 0.80), 0.45))

	_prev_btn.disabled = _idx <= 0
	var is_last := _idx >= _slides.size() - 1
	if is_last:
		_next_btn.text = "Começar Jornada ▶" if _kind == "prologue" else "Voltar a Midland ▶"
	else:
		_next_btn.text = "Próximo Slide ▶"

	_dots_ctrl.queue_redraw()
	_art.queue_redraw()

	if animate:
		if _fade_tween != null:
			_fade_tween.kill()
		_content_box.modulate.a = 0.15
		_art.modulate.a = 0.25
		_fade_tween = create_tween()
		_fade_tween.parallel().tween_property(_content_box, "modulate:a", 1.0, 0.32)
		_fade_tween.parallel().tween_property(_art, "modulate:a", 1.0, 0.38)

func _go_prev() -> void:
	if _idx > 0:
		_idx -= 1
		_apply_slide(true)

func _go_next() -> void:
	if _idx < _slides.size() - 1:
		_idx += 1
		_apply_slide(true)
	else:
		_finish()

func _finish() -> void:
	if not visible:
		return
	visible = false
	state.ui_open = false
	finished.emit(_kind)

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_slide_age += delta
	if _auto_play:
		_auto_bar.value = minf(_slide_age, AUTO_SLIDE_DURATION)
		if _slide_age >= AUTO_SLIDE_DURATION:
			_go_next()
			return
	_art.queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_finish()
				get_viewport().set_input_as_handled()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT, KEY_D, KEY_E:
				_go_next()
				get_viewport().set_input_as_handled()
			KEY_LEFT, KEY_A:
				_go_prev()
				get_viewport().set_input_as_handled()

func _draw_dots() -> void:
	var n := _slides.size()
	if n <= 0:
		return
	var spacing := 22.0
	var start_x := _dots_ctrl.size.x - float(n) * spacing + 10.0
	var cy := _dots_ctrl.size.y * 0.5
	for i in range(n):
		var c := Vector2(start_x + float(i) * spacing, cy)
		if i == _idx:
			var acc: Color = _slides[_idx].get("accent", C_GOLD)
			_dots_ctrl.draw_circle(c, 6.2, acc)
			_dots_ctrl.draw_circle(c, 3.0, Color(0.99, 0.96, 0.88))
		elif i < _idx:
			_dots_ctrl.draw_circle(c, 4.4, Color(0.68, 0.56, 0.38, 0.9))
		else:
			_dots_ctrl.draw_circle(c, 4.2, Color(0.24, 0.22, 0.26, 0.9))
			_dots_ctrl.draw_arc(c, 4.2, 0.0, TAU, 16, Color(0.46, 0.40, 0.34, 0.8), 1.0, true)

# ------------------------------------------------------------------ PROCEDURAL BERSERK SLIDESHOW ART

func _draw_gradient_sky(sz: Vector2, top: Color, mid: Color, bot: Color) -> void:
	var bands := 20
	for i in range(bands):
		var t0 := float(i) / float(bands)
		var t1 := float(i + 1) / float(bands)
		var c := top.lerp(mid, t0 * 2.0) if t0 < 0.5 else mid.lerp(bot, (t0 - 0.5) * 2.0)
		_art.draw_rect(Rect2(0.0, t0 * sz.y, sz.x, (t1 - t0) * sz.y + 1.0), c, true)

func _draw_particles(sz: Vector2, col: Color, downward: bool = false, glow: bool = true) -> void:
	for p in _particles:
		var vy := absf(float(p["vy"])) if downward else float(p["vy"])
		var px := fposmod(float(p["x"]) + _time * float(p["vx"]) + sin(_time * 1.4 + float(p["phase"])) * 0.012, 1.0) * sz.x
		var py := fposmod(float(p["y"]) + _time * vy, 1.0) * sz.y
		var a := 0.35 + 0.55 * (0.5 + 0.5 * sin(_time * 3.0 + float(p["phase"])))
		var r := float(p["r"])
		if glow:
			_art.draw_circle(Vector2(px, py), r * 2.1, Color(col.r, col.g, col.b, a * 0.22))
		_art.draw_circle(Vector2(px, py), r, Color(col.r, col.g, col.b, a))

func _draw_brand_glyph(center: Vector2, scale_px: float, col: Color) -> void:
	# Authentic angular Brand of Sacrifice silhouette (layered glow + crisp crimson core)
	var pts := func(a: Vector2, b: Vector2, w: float, c: Color):
		_art.draw_line(center + a * scale_px, center + b * scale_px, c, w, true)
	for pass_idx in range(2):
		var c := Color(col.r, col.g, col.b, 0.32) if pass_idx == 0 else col
		var w := 9.0 if pass_idx == 0 else 3.2
		# Central vertical spine
		pts.call(Vector2(0.0, -1.05), Vector2(0.0, 1.05), w, c)
		# Upper open V crown
		pts.call(Vector2(-0.52, -0.92), Vector2(0.0, -0.45), w, c)
		pts.call(Vector2(0.52, -0.92), Vector2(0.0, -0.45), w, c)
		# Upper diamond
		pts.call(Vector2(0.0, -0.58), Vector2(-0.48, -0.10), w, c)
		pts.call(Vector2(0.0, -0.58), Vector2(0.48, -0.10), w, c)
		pts.call(Vector2(-0.48, -0.10), Vector2(0.0, 0.32), w, c)
		pts.call(Vector2(0.48, -0.10), Vector2(0.0, 0.32), w, c)
		# Lower diamond + flaring spurs
		pts.call(Vector2(0.0, 0.20), Vector2(-0.56, 0.62), w, c)
		pts.call(Vector2(0.0, 0.20), Vector2(0.56, 0.62), w, c)
		pts.call(Vector2(-0.56, 0.62), Vector2(0.0, 1.02), w, c)
		pts.call(Vector2(0.56, 0.62), Vector2(0.0, 1.02), w, c)

func _draw_dragonslayer(base: Vector2, h: float, tilt: float = 0.0, steel: Color = Color(0.10, 0.10, 0.13)) -> void:
	var dir := Vector2(sin(tilt), -cos(tilt))
	var perp := Vector2(cos(tilt), sin(tilt))
	var tip := base + dir * h
	var guard := base + dir * (h * 0.80)
	var pommel := base + dir * (h * 1.02)
	var bw := h * 0.095
	# Heavy iron slab blade
	var blade := PackedVector2Array([
		base - perp * (bw * 0.45),
		base + perp * (bw * 0.45),
		guard + perp * (bw * 0.92),
		guard - perp * (bw * 0.92),
	])
	_art.draw_colored_polygon(blade, steel)
	# Metallic edge highlight on one side
	var edge := PackedVector2Array([
		base + perp * (bw * 0.15),
		base + perp * (bw * 0.45),
		guard + perp * (bw * 0.92),
		guard + perp * (bw * 0.42),
	])
	_art.draw_colored_polygon(edge, steel.lightened(0.32))
	# Crossguard + wrapped grip + chain link
	_art.draw_line(guard - perp * (bw * 1.5), guard + perp * (bw * 1.5), Color(0.24, 0.21, 0.22), 5.5, true)
	_art.draw_line(guard, pommel, Color(0.18, 0.14, 0.12), 6.0, true)
	_art.draw_circle(pommel, 4.5, Color(0.32, 0.28, 0.26))
	_art.draw_line(base, tip * 0.0 + base, Color.TRANSPARENT) # keeps tip ref clean

func _draw_slide_art() -> void:
	if _slides.is_empty():
		return
	var sz := _art.size
	var art_id := String(_slides[_idx].get("art", "eclipse_crimson"))
	var sway := sin(_time * 1.1) * 4.0

	match art_id:
		"golden_age":
			_draw_gradient_sky(sz, Color(0.11, 0.08, 0.15), Color(0.46, 0.24, 0.16), Color(0.84, 0.56, 0.24))
			var sun_c := Vector2(sz.x * 0.62, sz.y * 0.46)
			for r in [125.0, 88.0, 56.0]:
				_art.draw_circle(sun_c, r, Color(1.0, 0.78, 0.36, 0.14))
			_art.draw_circle(sun_c, 42.0, Color(1.0, 0.88, 0.56, 0.94))
			# Distant Windham citadel spires
			var city := PackedVector2Array([
				Vector2(0, sz.y), Vector2(0, sz.y * 0.68), Vector2(sz.x * 0.46, sz.y * 0.66),
				Vector2(sz.x * 0.54, sz.y * 0.52), Vector2(sz.x * 0.57, sz.y * 0.42), Vector2(sz.x * 0.60, sz.y * 0.52),
				Vector2(sz.x * 0.64, sz.y * 0.38), Vector2(sz.x * 0.68, sz.y * 0.52), Vector2(sz.x * 0.72, sz.y * 0.45),
				Vector2(sz.x * 0.76, sz.y * 0.62), Vector2(sz.x, sz.y * 0.66), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(city, Color(0.16, 0.10, 0.12, 0.78))
			# Foreground Band of the Hawk hilltop + banners + spears
			var hill := PackedVector2Array([
				Vector2(0, sz.y), Vector2(0, sz.y * 0.74), Vector2(sz.x * 0.26, sz.y * 0.64),
				Vector2(sz.x * 0.55, sz.y * 0.76), Vector2(sz.x, sz.y * 0.70), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(hill, Color(0.06, 0.04, 0.06, 1.0))
			# Fluttering Band of the Hawk banners
			for bx_f in [0.16, 0.25, 0.35, 0.78]:
				var bx := sz.x * float(bx_f)
				var by := sz.y * 0.72
				_art.draw_line(Vector2(bx, by), Vector2(bx, by - 96.0), Color(0.08, 0.06, 0.07), 3.0, true)
				var flag := PackedVector2Array([
					Vector2(bx, by - 94.0),
					Vector2(bx + 54.0, by - 84.0 + sway),
					Vector2(bx + 42.0, by - 66.0 + sway * 1.2),
					Vector2(bx, by - 62.0),
				])
				_art.draw_colored_polygon(flag, Color(0.84, 0.80, 0.72, 0.85))
			# Soaring white hawk silhouette near the sun
			var hc := sun_c + Vector2(-46.0 + sin(_time * 0.7) * 14.0, -34.0 + cos(_time * 0.9) * 5.0)
			var wing := sin(_time * 3.2) * 8.0
			var hawk := PackedVector2Array([
				hc + Vector2(-38, -10 + wing), hc + Vector2(-10, -4), hc + Vector2(0, -14),
				hc + Vector2(12, -4), hc + Vector2(40, -12 - wing * 0.7), hc + Vector2(10, 8),
				hc + Vector2(0, 16), hc + Vector2(-10, 8),
			])
			_art.draw_colored_polygon(hawk, Color(0.98, 0.95, 0.88, 0.92))
			_draw_particles(sz, Color(1.0, 0.78, 0.36), false, true)

		"fall_of_hawk":
			_draw_gradient_sky(sz, Color(0.03, 0.05, 0.11), Color(0.08, 0.12, 0.22), Color(0.14, 0.17, 0.24))
			# Cold silver moon through prison cell window
			var moon := Vector2(sz.x * 0.50, sz.y * 0.34)
			_art.draw_circle(moon, 92.0, Color(0.54, 0.70, 0.96, 0.10))
			_art.draw_circle(moon, 54.0, Color(0.76, 0.86, 0.98, 0.86))
			# Dungeon arch + heavy iron prison bars
			_art.draw_rect(Rect2(0, 0, sz.x * 0.30, sz.y), Color(0.03, 0.03, 0.05, 0.92), true)
			_art.draw_rect(Rect2(sz.x * 0.70, 0, sz.x * 0.30, sz.y), Color(0.03, 0.03, 0.05, 0.92), true)
			for i in range(5):
				var bx := sz.x * (0.34 + float(i) * 0.08)
				_art.draw_line(Vector2(bx, 0), Vector2(bx, sz.y), Color(0.05, 0.05, 0.07, 0.95), 8.0)
			# Broken chains hanging down & swaying softly
			for cx_f in [0.22, 0.78]:
				var cx := sz.x * float(cx_f)
				for seg in range(7):
					var y0 := float(seg) * 26.0
					var dx := sin(_time * 1.4 + float(seg) * 0.3) * (float(seg) * 1.1)
					_art.draw_arc(Vector2(cx + dx, y0 + 14.0), 9.0, 0.0, TAU, 14, Color(0.32, 0.36, 0.44, 0.88), 2.4, true)
			# Fallen white feather drifting across the snow
			var fc := Vector2(sz.x * 0.52 + sin(_time * 0.9) * 22.0, sz.y * 0.68 + cos(_time * 1.2) * 6.0)
			var feather := PackedVector2Array([
				fc + Vector2(-24, 4), fc + Vector2(-6, -8), fc + Vector2(26, -4), fc + Vector2(6, 9),
			])
			_art.draw_colored_polygon(feather, Color(0.92, 0.95, 1.0, 0.82))
			_draw_particles(sz, Color(0.80, 0.88, 0.98), true, false)

		"eclipse_crimson":
			_draw_gradient_sky(sz, Color(0.06, 0.01, 0.02), Color(0.38, 0.05, 0.06), Color(0.68, 0.11, 0.08))
			var ec := Vector2(sz.x * 0.50, sz.y * 0.40)
			# Rotating fiery crimson corona rays
			for i in range(18):
				var ang := float(i) * TAU / 18.0 + _time * 0.14
				var len_r := 112.0 + 26.0 * sin(_time * 2.4 + float(i) * 1.7)
				var p1 := ec + Vector2(cos(ang), sin(ang)) * 56.0
				var p2 := ec + Vector2(cos(ang), sin(ang)) * len_r
				_art.draw_line(p1, p2, Color(1.0, 0.32, 0.14, 0.32), 6.0, true)
			# Blazing outer corona + pitch-black eclipsed sun
			var pulse := 1.0 + 0.04 * sin(_time * 3.5)
			_art.draw_circle(ec, 88.0 * pulse, Color(0.98, 0.18, 0.10, 0.20))
			_art.draw_circle(ec, 66.0 * pulse, Color(1.0, 0.42, 0.16, 0.82))
			_art.draw_circle(ec, 57.0, Color(1.0, 0.86, 0.58, 0.95))
			_art.draw_circle(ec, 53.0, Color(0.02, 0.005, 0.015, 1.0))
			# Blood lake reflection
			_art.draw_rect(Rect2(0, sz.y * 0.72, sz.x, sz.y * 0.28), Color(0.18, 0.02, 0.03, 0.94), true)
			for wy in range(4):
				var y := sz.y * (0.76 + float(wy) * 0.055)
				var rw := 160.0 - float(wy) * 28.0 + sin(_time * 2.2 + float(wy)) * 12.0
				_art.draw_line(Vector2(ec.x - rw, y), Vector2(ec.x + rw, y), Color(0.95, 0.28, 0.16, 0.42), 2.5)
			# Iconic Five-Fingered Colossal Hand rising from the blood lake
			var hc := Vector2(sz.x * 0.50, sz.y * 0.96)
			var hand_col := Color(0.05, 0.015, 0.025, 0.98)
			var palm := PackedVector2Array([
				hc + Vector2(-58, 20), hc + Vector2(-68, -62), hc + Vector2(68, -62), hc + Vector2(58, 20),
			])
			_art.draw_colored_polygon(palm, hand_col)
			var fingers := [
				[Vector2(-62, -52), Vector2(-104, -108), 18.0],
				[Vector2(-38, -62), Vector2(-56, -148), 18.0],
				[Vector2(-8, -64), Vector2(-6, -158), 19.0],
				[Vector2(24, -62), Vector2(44, -146), 18.0],
				[Vector2(52, -54), Vector2(96, -118), 17.0],
			]
			for f in fingers:
				_art.draw_line(hc + f[0], hc + f[1], hand_col, float(f[2]), true)
				_art.draw_circle(hc + f[1], float(f[2]) * 0.5, hand_col)
			# Glowing Crimson Behelit emblem floating at top-left accent
			if _tex_behelit != null:
				var bp := Vector2(sz.x * 0.16, sz.y * 0.44 + sin(_time * 2.0) * 6.0)
				_art.draw_circle(bp, 42.0, Color(0.95, 0.12, 0.14, 0.24))
				_art.draw_texture_rect(_tex_behelit, Rect2(bp - Vector2(30, 30), Vector2(60, 60)), false)
			_draw_particles(sz, Color(1.0, 0.24, 0.18), false, true)

		"brand_and_escape":
			_draw_gradient_sky(sz, Color(0.05, 0.01, 0.03), Color(0.24, 0.03, 0.06), Color(0.08, 0.01, 0.03))
			# Swirling crimson astral rings
			var vc := Vector2(sz.x * 0.50, sz.y * 0.50)
			for k in range(5):
				var rr := 55.0 + float(k) * 52.0 + fmod(_time * 18.0, 52.0)
				_art.draw_arc(vc, rr, 0.0, TAU, 40, Color(0.84, 0.12, 0.18, maxf(0.04, 0.26 - float(k) * 0.04)), 2.0, true)
			# Jagged Apostle silhouettes encroaching from left & right edges
			var left_maw := PackedVector2Array([
				Vector2(0, 0), Vector2(sz.x * 0.22, 0), Vector2(sz.x * 0.16, sz.y * 0.28),
				Vector2(sz.x * 0.26, sz.y * 0.52), Vector2(sz.x * 0.14, sz.y * 0.76), Vector2(sz.x * 0.24, sz.y), Vector2(0, sz.y),
			])
			var right_maw := PackedVector2Array([
				Vector2(sz.x, 0), Vector2(sz.x * 0.78, 0), Vector2(sz.x * 0.85, sz.y * 0.30),
				Vector2(sz.x * 0.74, sz.y * 0.56), Vector2(sz.x * 0.86, sz.y * 0.78), Vector2(sz.x * 0.76, sz.y), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(left_maw, Color(0.03, 0.01, 0.02, 0.94))
			_art.draw_colored_polygon(right_maw, Color(0.03, 0.01, 0.02, 0.94))
			# Glowing Brand of Sacrifice pulsing in the center
			var b_pulse := 0.82 + 0.18 * sin(_time * 4.2)
			_art.draw_circle(vc, 95.0, Color(0.95, 0.12, 0.18, 0.16 * b_pulse))
			_draw_brand_glyph(vc, 82.0, Color(1.0, 0.16, 0.22, 0.96))
			# Skull Knight's silver-violet crescent slash tearing diagonally through the Eclipse!
			var slash_a := Vector2(sz.x * 0.24, sz.y * 0.86)
			var slash_b := Vector2(sz.x * 0.78, sz.y * 0.14)
			_art.draw_line(slash_a, slash_b, Color(0.68, 0.50, 1.0, 0.38), 16.0, true)
			_art.draw_line(slash_a, slash_b, Color(0.96, 0.92, 1.0, 0.92), 4.0, true)
			_draw_particles(sz, Color(1.0, 0.26, 0.30), false, true)

		"godo_valley":
			_draw_gradient_sky(sz, Color(0.06, 0.09, 0.16), Color(0.14, 0.19, 0.28), Color(0.22, 0.25, 0.32))
			# Pale mountain moon
			_art.draw_circle(Vector2(sz.x * 0.76, sz.y * 0.24), 48.0, Color(0.76, 0.86, 0.98, 0.12))
			_art.draw_circle(Vector2(sz.x * 0.76, sz.y * 0.24), 26.0, Color(0.90, 0.94, 1.0, 0.86))
			# Mountain peaks framing Godo's valley
			var peaks := PackedVector2Array([
				Vector2(0, sz.y), Vector2(0, sz.y * 0.44), Vector2(sz.x * 0.18, sz.y * 0.24),
				Vector2(sz.x * 0.36, sz.y * 0.56), Vector2(sz.x * 0.52, sz.y * 0.40),
				Vector2(sz.x * 0.68, sz.y * 0.58), Vector2(sz.x * 0.86, sz.y * 0.26),
				Vector2(sz.x, sz.y * 0.46), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(peaks, Color(0.08, 0.10, 0.15, 0.92))
			# Warm amber glow of Godo's Forge on left; serene cyan Fairy Cave glow on right
			var fg := Vector2(sz.x * 0.20, sz.y * 0.76)
			_art.draw_circle(fg, 85.0 + sin(_time * 4.0) * 6.0, Color(1.0, 0.52, 0.18, 0.20))
			_art.draw_circle(fg, 32.0, Color(1.0, 0.70, 0.32, 0.35))
			var fc := Vector2(sz.x * 0.80, sz.y * 0.74)
			_art.draw_circle(fc, 90.0 + cos(_time * 2.6) * 5.0, Color(0.34, 0.82, 0.96, 0.20))
			_art.draw_circle(fc, 34.0, Color(0.62, 0.94, 1.0, 0.32))
			# Foreground hill + planted Dragonslayer silhouette at center
			var hill := PackedVector2Array([
				Vector2(0, sz.y), Vector2(0, sz.y * 0.78), Vector2(sz.x * 0.34, sz.y * 0.72),
				Vector2(sz.x * 0.50, sz.y * 0.66), Vector2(sz.x * 0.68, sz.y * 0.74),
				Vector2(sz.x, sz.y * 0.78), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(hill, Color(0.04, 0.04, 0.06, 1.0))
			_draw_dragonslayer(Vector2(sz.x * 0.50, sz.y * 0.76), 196.0, 0.06)
			# Small Puck fairy-dust sparkle hovering next to the hilt
			var puck_p := Vector2(sz.x * 0.58 + sin(_time * 2.3) * 10.0, sz.y * 0.36 + cos(_time * 3.1) * 7.0)
			_art.draw_circle(puck_p, 16.0, Color(0.56, 0.90, 1.0, 0.24))
			_art.draw_circle(puck_p, 5.0, Color(0.88, 0.98, 1.0, 0.95))
			_draw_particles(sz, Color(0.60, 0.90, 1.0), false, true)

		"dawn_midland":
			_draw_gradient_sky(sz, Color(0.09, 0.06, 0.14), Color(0.52, 0.24, 0.22), Color(0.96, 0.70, 0.38))
			var sun_p := Vector2(sz.x * 0.50, sz.y * 0.64)
			for r in [165.0, 112.0, 68.0]:
				_art.draw_circle(sun_p, r, Color(1.0, 0.82, 0.46, 0.16))
			_art.draw_circle(sun_p, 44.0, Color(1.0, 0.94, 0.76, 0.95))
			var ridge := PackedVector2Array([
				Vector2(0, sz.y), Vector2(0, sz.y * 0.68), Vector2(sz.x * 0.28, sz.y * 0.54),
				Vector2(sz.x * 0.50, sz.y * 0.70), Vector2(sz.x * 0.74, sz.y * 0.52),
				Vector2(sz.x, sz.y * 0.66), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(ridge, Color(0.06, 0.04, 0.06, 1.0))
			_draw_particles(sz, Color(1.0, 0.84, 0.48), false, true)

		"fairy_cave_peace":
			_draw_gradient_sky(sz, Color(0.02, 0.06, 0.10), Color(0.06, 0.18, 0.26), Color(0.10, 0.34, 0.42))
			var pool_c := Vector2(sz.x * 0.50, sz.y * 0.72)
			_art.draw_circle(pool_c, 160.0, Color(0.42, 0.88, 0.98, 0.14))
			_art.draw_rect(Rect2(0, sz.y * 0.70, sz.x, sz.y * 0.30), Color(0.08, 0.28, 0.36, 0.88), true)
			for wy in range(4):
				var y := sz.y * (0.76 + float(wy) * 0.055)
				var rw := 180.0 - float(wy) * 32.0 + sin(_time * 1.8 + float(wy)) * 10.0
				_art.draw_line(Vector2(sz.x * 0.5 - rw, y), Vector2(sz.x * 0.5 + rw, y), Color(0.70, 0.96, 1.0, 0.44), 2.0)
			# Cavern frame walls
			var left_c := PackedVector2Array([Vector2(0, 0), Vector2(sz.x * 0.26, 0), Vector2(sz.x * 0.14, sz.y * 0.50), Vector2(sz.x * 0.22, sz.y), Vector2(0, sz.y)])
			var right_c := PackedVector2Array([Vector2(sz.x, 0), Vector2(sz.x * 0.74, 0), Vector2(sz.x * 0.86, sz.y * 0.50), Vector2(sz.x * 0.78, sz.y), Vector2(sz.x, sz.y)])
			_art.draw_colored_polygon(left_c, Color(0.03, 0.04, 0.06, 0.96))
			_art.draw_colored_polygon(right_c, Color(0.03, 0.04, 0.06, 0.96))
			_draw_particles(sz, Color(0.66, 0.96, 1.0), false, true)

		_:
			# Struggler road / default
			_draw_gradient_sky(sz, Color(0.07, 0.05, 0.10), Color(0.26, 0.14, 0.16), Color(0.56, 0.34, 0.22))
			var hill := PackedVector2Array([
				Vector2(0, sz.y), Vector2(0, sz.y * 0.74), Vector2(sz.x * 0.45, sz.y * 0.64),
				Vector2(sz.x * 0.75, sz.y * 0.74), Vector2(sz.x, sz.y * 0.70), Vector2(sz.x, sz.y),
			])
			_art.draw_colored_polygon(hill, Color(0.05, 0.04, 0.05, 1.0))
			_draw_dragonslayer(Vector2(sz.x * 0.46, sz.y * 0.74), 205.0, -0.07)
			_draw_particles(sz, Color(0.98, 0.76, 0.42), false, true)

	# Cinematic letterbox vignette around illustration
	_art.draw_rect(Rect2(0, 0, sz.x, 14), Color(0.0, 0.0, 0.0, 0.55), true)
	_art.draw_rect(Rect2(0, sz.y - 18, sz.x, 18), Color(0.0, 0.0, 0.0, 0.65), true)
