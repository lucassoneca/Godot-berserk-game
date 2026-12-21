extends Control
class_name JournalPanel

## Unified Forged-Iron Journal & Codex of Midland ([L]).
## Left/right split layout matching WorldMapPanel, with Quests tab (Active, Available, Completed)
## and Codex tab (Chronicles, Characters, Regions, Bestiary with kill counts & cropped portraits).

signal closed
signal replay_prologue_requested
signal new_game_requested
signal open_map_requested

const C_GOLD := Color(0.95, 0.84, 0.56)
const C_CRIMSON := Color(0.88, 0.26, 0.24)
const C_GREEN := Color(0.46, 0.88, 0.56)
const C_BLUE := Color(0.56, 0.82, 0.98)
const C_TEXT := Color(0.86, 0.82, 0.74)
const C_MUTED := Color(0.58, 0.55, 0.52)

var state: GameStateData
var _tab: String = "quests" # "quests" or "codex"
var _codex_cat: String = "cronicas"
var _selected_quest: String = ""
var _selected_codex: String = ""
var _confirm_reset: bool = false

var _subtitle_lbl: Label
var _tab_quests_btn: Button
var _tab_codex_btn: Button
var _reset_btn: Button
var _cat_bar: HBoxContainer
var _list_box: VBoxContainer
var _detail_box: VBoxContainer
var _cat_buttons: Dictionary = {}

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
	outer.content_margin_left = 16
	outer.content_margin_right = 16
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

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	# 1) Header bar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vb.add_child(header)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	header.add_child(title_vb)

	var title := Label.new()
	title.text = "DIÁRIO E CÓDICE DE MIDLAND"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", C_GOLD)
	title_vb.add_child(title)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 11)
	_subtitle_lbl.add_theme_color_override("font_color", C_MUTED)
	title_vb.add_child(_subtitle_lbl)

	_tab_quests_btn = Button.new()
	_tab_quests_btn.text = "Missões"
	_tab_quests_btn.custom_minimum_size = Vector2(118, 34)
	_tab_quests_btn.focus_mode = Control.FOCUS_NONE
	_tab_quests_btn.pressed.connect(func(): _switch_tab("quests"))
	header.add_child(_tab_quests_btn)

	_tab_codex_btn = Button.new()
	_tab_codex_btn.text = "Códice"
	_tab_codex_btn.custom_minimum_size = Vector2(118, 34)
	_tab_codex_btn.focus_mode = Control.FOCUS_NONE
	_tab_codex_btn.pressed.connect(func(): _switch_tab("codex"))
	header.add_child(_tab_codex_btn)

	var prologue_btn := Button.new()
	prologue_btn.text = "Rever Prólogo"
	prologue_btn.custom_minimum_size = Vector2(112, 34)
	prologue_btn.focus_mode = Control.FOCUS_NONE
	prologue_btn.pressed.connect(func():
		close()
		replay_prologue_requested.emit()
	)
	header.add_child(prologue_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "Novo Jogo"
	_reset_btn.custom_minimum_size = Vector2(102, 34)
	_reset_btn.focus_mode = Control.FOCUS_NONE
	_reset_btn.pressed.connect(_on_reset_pressed)
	header.add_child(_reset_btn)

	var close_btn := Button.new()
	close_btn.text = "Fechar [L]"
	close_btn.custom_minimum_size = Vector2(96, 34)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	root_vb.add_child(_make_rule())

	# 2) Optional Codex category filter strip
	_cat_bar = HBoxContainer.new()
	_cat_bar.add_theme_constant_override("separation", 8)
	_cat_bar.visible = false
	root_vb.add_child(_cat_bar)

	for cat_def: Dictionary in LoreDb.CODEX_CATEGORIES:
		var cid := String(cat_def["id"])
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			_codex_cat = cid
			_selected_codex = ""
			_rebuild()
		)
		_cat_bar.add_child(b)
		_cat_buttons[cid] = b

	# 3) Main Split Content (Left list + Right reader/detail card)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_vb.add_child(split)

	var left_card := _make_subcard()
	left_card.custom_minimum_size = Vector2(360, 0)
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(left_card)

	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_card.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_list_box)

	var right_card := _make_subcard(true)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right_card)

	var right_scroll := ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_card.add_child(right_scroll)

	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 10)
	right_scroll.add_child(_detail_box)

func open(initial_tab: String = "") -> void:
	if initial_tab != "":
		_tab = initial_tab
	_confirm_reset = false
	_reset_btn.text = "Novo Jogo"
	state.ui_open = true
	visible = true
	_rebuild()

func close() -> void:
	if visible:
		visible = false
		_confirm_reset = false
		state.ui_open = false
		closed.emit()

func _switch_tab(t: String) -> void:
	_tab = t
	_confirm_reset = false
	_reset_btn.text = "Novo Jogo"
	_rebuild()

func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "Confirmar?"
		state.toast_requested.emit("Clique novamente em 'Confirmar?' para apagar o save e iniciar Novo Jogo.", Color(0.96, 0.56, 0.36))
		return
	close()
	new_game_requested.emit()

func _rebuild() -> void:
	var act := state.get_current_act()
	var act_txt := "Campanha Concluída" if act > 6 else "Ato %d de 6" % act
	var done_q := state.completed_quests.size()
	var total_q := QuestDb.QUESTS.size()
	var lore_n := state.total_lore_unlocked()
	var lore_t := LoreDb.CODEX_ORDER.size()
	_subtitle_lbl.text = "%s   •   Missões concluídas: %d/%d   •   Códice: %d/%d" % [act_txt, done_q, total_q, lore_n, lore_t]

	var ready_cnt := 0
	for qid in state.active_quests:
		if state.is_quest_ready(qid):
			ready_cnt += 1
	_tab_quests_btn.text = "Missões (%d!)" % ready_cnt if ready_cnt > 0 else "Missões"
	var unread_cnt := state.unread_lore.size()
	_tab_codex_btn.text = "Códice (%d)" % unread_cnt if unread_cnt > 0 else "Códice"

	_style_tab(_tab_quests_btn, _tab == "quests")
	_style_tab(_tab_codex_btn, _tab == "codex")
	_cat_bar.visible = _tab == "codex"

	if _tab == "quests":
		_build_quests_view()
	else:
		_build_codex_view()

# ------------------------------------------------------------------ QUESTS TAB

func _build_quests_view() -> void:
	_clear(_list_box)
	_clear(_detail_box)

	var active_ids: Array[String] = []
	for qid in QuestDb.all_ids():
		if state.active_quests.has(qid):
			active_ids.append(qid)
	var avail_ids: Array[String] = []
	for qid in QuestDb.all_ids():
		if state.is_quest_available(qid):
			avail_ids.append(qid)
	var done_ids: Array[String] = []
	for qid in QuestDb.all_ids():
		if state.completed_quests.has(qid):
			done_ids.append(qid)

	if _selected_quest == "" or (not active_ids.has(_selected_quest) and not avail_ids.has(_selected_quest) and not done_ids.has(_selected_quest)):
		if state.tracked_quest_id != "" and active_ids.has(state.tracked_quest_id):
			_selected_quest = state.tracked_quest_id
		elif not active_ids.is_empty():
			_selected_quest = active_ids[0]
		elif not avail_ids.is_empty():
			_selected_quest = avail_ids[0]
		elif not done_ids.is_empty():
			_selected_quest = done_ids[0]

	if not active_ids.is_empty():
		_add_section_header(_list_box, "MISSÕES ATIVAS (%d)" % active_ids.size(), C_GOLD)
		for qid in active_ids:
			_add_quest_row(qid, "active")

	if not avail_ids.is_empty():
		_add_section_header(_list_box, "DISPONÍVEIS NO VALE (%d)" % avail_ids.size(), C_BLUE)
		for qid in avail_ids:
			_add_quest_row(qid, "available")

	if not done_ids.is_empty():
		_add_section_header(_list_box, "CONCLUÍDAS (%d)" % done_ids.size(), C_GREEN)
		for qid in done_ids:
			_add_quest_row(qid, "completed")

	if _selected_quest != "":
		_build_quest_detail(_selected_quest)
	else:
		_add_para(_detail_box, "Nenhuma missão selecionada.", 13, C_MUTED)

func _add_quest_row(qid: String, status: String) -> void:
	var q := QuestDb.get_quest(qid)
	var is_main := String(q["kind"]) == "main"
	var is_sel := qid == _selected_quest
	var ready := status == "active" and state.is_quest_ready(qid)
	var tracked := status == "active" and state.tracked_quest_id == qid

	var prefix := ""
	if tracked:
		prefix += "★ "
	if ready:
		prefix += "[PRONTA] "
	elif status == "available":
		prefix += "[!] "
	elif status == "completed":
		prefix += "✓ "

	var tag := "PRINCIPAL" if is_main else "CONTRATO"
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "%s%s\n%s  •  %s" % [prefix, String(q["title"]), tag, QuestDb.npc_display_name(String(q["giver"]))]
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func():
		_selected_quest = qid
		_rebuild()
	)
	var col := C_GREEN if (ready or status == "completed") else (C_GOLD if is_main else C_TEXT)
	if status == "completed":
		col = col.darkened(0.15)
	_style_list_row(b, is_sel, col, is_main and status != "completed")
	_list_box.add_child(b)

func _build_quest_detail(qid: String) -> void:
	var q := QuestDb.get_quest(qid)
	var is_main := String(q["kind"]) == "main"
	var is_active := state.active_quests.has(qid)
	var is_done := state.completed_quests.has(qid)
	var is_ready := is_active and state.is_quest_ready(qid)

	var title := Label.new()
	title.text = String(q["title"]).to_upper()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", C_GOLD if is_main else Color(0.94, 0.88, 0.78))
	_detail_box.add_child(title)

	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 6)
	_detail_box.add_child(pills)
	pills.add_child(_make_pill("CAMPANHA PRINCIPAL" if is_main else "CONTRATO SECUNDÁRIO", C_CRIMSON if is_main else C_GOLD, Color(0.24, 0.07, 0.09) if is_main else Color(0.18, 0.14, 0.08)))
	if is_done:
		pills.add_child(_make_pill("CONCLUÍDA", C_GREEN, Color(0.08, 0.22, 0.12)))
	elif is_ready:
		pills.add_child(_make_pill("PRONTA PARA ENTREGAR", C_GREEN, Color(0.08, 0.24, 0.12)))
	elif is_active:
		pills.add_child(_make_pill("EM ANDAMENTO", C_GOLD, Color(0.22, 0.16, 0.07)))
	else:
		pills.add_child(_make_pill("FALE COM %s NO VALE" % QuestDb.npc_display_name(String(q["giver"])).to_upper(), C_BLUE, Color(0.09, 0.16, 0.24)))

	_detail_box.add_child(_make_rule())
	_add_para(_detail_box, String(q["summary"]), 14, C_TEXT)

	# NPC Quote card
	var quote_text := String(q["complete_dialogue"]) if is_done else (String(q["progress_dialogue"]) if is_active else String(q["offer_dialogue"]))
	var speaker := QuestDb.npc_display_name(String(q["turn_in"] if is_done else q["giver"]))
	var qcard := _make_subcard(false)
	_detail_box.add_child(qcard)
	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override("separation", 4)
	qcard.add_child(qvb)
	var sp_lbl := Label.new()
	sp_lbl.text = speaker.to_upper()
	sp_lbl.add_theme_font_size_override("font_size", 11)
	sp_lbl.add_theme_color_override("font_color", C_GOLD)
	qvb.add_child(sp_lbl)
	_add_para(qvb, "\"%s\"" % quote_text, 13, Color(0.92, 0.88, 0.80))

	# Objectives
	_add_section_header(_detail_box, "OBJETIVOS", C_GOLD)
	for obj: Dictionary in q.get("objectives", []):
		var need := int(obj.get("count", 1))
		var cur := need if is_done else state.get_objective_progress(qid, obj)
		var ok := is_done or cur >= need
		var mark := "✓" if ok else "•"
		var suffix := " (%d/%d)" % [cur, need] if need > 1 else (" [Concluído]" if ok else "")
		_add_para(_detail_box, "%s  %s%s" % [mark, String(obj["label"]), suffix], 13, C_GREEN if ok else C_TEXT)

	if is_ready:
		var turn_name := QuestDb.npc_display_name(String(q["turn_in"]))
		_add_para(_detail_box, "→ Retorne à Casa do Ferreiro e fale com %s para receber sua recompensa." % turn_name, 13, C_GREEN)
	elif not is_active and not is_done:
		var giver_name := QuestDb.npc_display_name(String(q["giver"]))
		_add_para(_detail_box, "→ Procure %s no Vale de Godo (marcado com [!]) para aceitar esta missão." % giver_name, 13, C_BLUE)

	# Rewards
	var rew: Dictionary = q.get("rewards", {})
	_add_section_header(_detail_box, "RECOMPENSAS", C_GOLD)
	var r_parts: Array[String] = []
	if int(rew.get("gold", 0)) > 0:
		r_parts.append("+%d Ouro" % int(rew["gold"]))
	if int(rew.get("cannon_ammo", 0)) > 0:
		r_parts.append("+%d Balas de Canhão" % int(rew["cannon_ammo"]))
	if int(rew.get("crossbow_ammo", 0)) > 0:
		r_parts.append("+%d Virotes" % int(rew["crossbow_ammo"]))
	if bool(rew.get("full_restore", false)):
		r_parts.append("Restauração completa de Vida e Sanidade")
	for lid: String in rew.get("lore", []):
		var ent := LoreDb.get_entry(lid)
		if not ent.is_empty():
			r_parts.append("Códice: %s" % String(ent["title"]))
	if not r_parts.is_empty():
		_add_para(_detail_box, "  •  ".join(r_parts), 13, Color(0.95, 0.82, 0.48))

	var gear = rew.get("gear", null)
	if gear is Dictionary and not gear.is_empty():
		var g_hb := HBoxContainer.new()
		g_hb.add_theme_constant_override("separation", 10)
		_detail_box.add_child(g_hb)
		g_hb.add_child(_make_icon_box(String(gear.get("icon", "")), 42, false))
		var g_lbl := Label.new()
		g_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		g_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_lbl.text = "%s (%s) — ATK +%d | DEF +%d | CRIT +%d%%\n%s" % [
			String(gear["name"]), String(gear["rarity"]).to_upper(),
			int(gear.get("atk", 0)), int(gear.get("def", 0)), int(gear.get("crit", 0)),
			String(gear.get("desc", "")),
		]
		g_lbl.add_theme_font_size_override("font_size", 12)
		g_lbl.add_theme_color_override("font_color", _rarity_col(String(gear["rarity"])))
		g_hb.add_child(g_lbl)

	# Bottom action buttons for active quests
	if is_active:
		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 10)
		_detail_box.add_child(act_row)

		var track_btn := Button.new()
		var is_tracked := state.tracked_quest_id == qid
		track_btn.text = "★ Rastreando no HUD" if is_tracked else "Rastrear no HUD"
		track_btn.disabled = is_tracked
		track_btn.custom_minimum_size = Vector2(180, 34)
		track_btn.focus_mode = Control.FOCUS_NONE
		track_btn.pressed.connect(func():
			state.set_tracked_quest(qid)
			_rebuild()
		)
		act_row.add_child(track_btn)

		var map_btn := Button.new()
		map_btn.text = "Abrir Mapa de Midland [M]"
		map_btn.custom_minimum_size = Vector2(200, 34)
		map_btn.focus_mode = Control.FOCUS_NONE
		map_btn.pressed.connect(func():
			close()
			open_map_requested.emit()
		)
		act_row.add_child(map_btn)

# ------------------------------------------------------------------ CODEX TAB

func _build_codex_view() -> void:
	_clear(_list_box)
	_clear(_detail_box)

	# Refresh category buttons with discovery counts & unread badges
	for cat_def: Dictionary in LoreDb.CODEX_CATEGORIES:
		var cid := String(cat_def["id"])
		var ids := LoreDb.entries_in_category(cid)
		var found := 0
		var unread := 0
		for eid in ids:
			if state.unlocked_lore.has(eid):
				found += 1
			if state.unread_lore.has(eid):
				unread += 1
		var btn: Button = _cat_buttons[cid]
		var badge := "  • NOVO" if unread > 0 else ""
		btn.text = "%s (%d/%d)%s" % [String(cat_def["label"]), found, ids.size(), badge]
		_style_tab(btn, _codex_cat == cid)

	var raw_entries := LoreDb.entries_in_category(_codex_cat)
	# Sort: unread [NOVO] first, then unlocked, then locked ??? at bottom
	var entries: Array[String] = []
	for eid in raw_entries:
		if state.unread_lore.has(eid):
			entries.append(eid)
	for eid in raw_entries:
		if state.unlocked_lore.has(eid) and not state.unread_lore.has(eid):
			entries.append(eid)
	for eid in raw_entries:
		if not state.unlocked_lore.has(eid):
			entries.append(eid)
	if _selected_codex == "" or not entries.has(_selected_codex):
		if not entries.is_empty():
			_selected_codex = entries[0]

	for eid in entries:
		var unlocked := state.unlocked_lore.has(eid)
		var entry := LoreDb.get_entry(eid)
		var is_sel := eid == _selected_codex
		var is_new := state.unread_lore.has(eid)
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 38)
		if unlocked:
			b.text = ("★ [NOVO] " if is_new else "") + String(entry["title"])
		else:
			b.text = "???  (Não descoberto)"
		b.pressed.connect(func():
			_selected_codex = eid
			if state.unlocked_lore.has(eid):
				state.mark_lore_read(eid)
			_rebuild()
		)
		var col := C_BLUE if is_new else (C_GOLD if unlocked else C_MUTED)
		_style_list_row(b, is_sel, col, false)
		_list_box.add_child(b)

	if _selected_codex != "":
		if state.unlocked_lore.has(_selected_codex):
			state.mark_lore_read(_selected_codex)
			_build_codex_detail(_selected_codex)
		else:
			_add_section_header(_detail_box, "ENTRADA BLOQUEADA", C_MUTED)
			var hint := "Explore novas regiões, conclua missões ou derrote inimigos em Midland para registrar esta entrada no Códice."
			match _codex_cat:
				"regioes":
					hint = "Visite esta região no mapa de Midland para registrar sua história no Códice."
				"bestiario":
					hint = "Enfrente e derrote esta criatura em combate para catalogá-la no Bestiário."
				"personagens":
					hint = "Converse com os habitantes do Vale de Godo ou avance na campanha para revelar este personagem."
			_add_para(_detail_box, hint, 14, C_MUTED)

func _build_codex_detail(eid: String) -> void:
	var entry := LoreDb.get_entry(eid)
	var is_mob := String(entry.get("category", "")) == "bestiario"

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_detail_box.add_child(head)

	head.add_child(_make_icon_box(String(entry.get("icon", "")), 68, is_mob))

	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tvb.add_theme_constant_override("separation", 3)
	head.add_child(tvb)

	var title := Label.new()
	title.text = String(entry["title"]).to_upper()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", C_GOLD)
	tvb.add_child(title)

	var sub := Label.new()
	sub.text = String(entry.get("subtitle", ""))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.84, 0.56, 0.46) if is_mob else C_MUTED)
	tvb.add_child(sub)

	if is_mob:
		var mob_id := String(entry.get("enemy_id", ""))
		var kills := int(state.kill_counts.get(mob_id, 0))
		var pill_row := HBoxContainer.new()
		tvb.add_child(pill_row)
		pill_row.add_child(_make_pill("ABATES REGISTRADOS: %d" % kills, C_GOLD, Color(0.22, 0.14, 0.08)))

	_detail_box.add_child(_make_rule())
	_add_para(_detail_box, String(entry["body"]), 14, C_TEXT)

# ------------------------------------------------------------------ HELPERS

func _clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()

func _make_rule() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 2)
	r.color = Color(0.62, 0.16, 0.18, 0.88)
	return r

func _make_subcard(accent_left: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.052, 0.068, 0.94)
	sb.border_color = Color(0.42, 0.34, 0.26, 0.86)
	sb.set_border_width_all(1)
	if accent_left:
		sb.border_width_left = 3
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	return p

func _make_icon_box(path: String, px: int, crop_8_frame: bool) -> PanelContainer:
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.038, 0.055, 0.96)
	sb.border_color = Color(0.54, 0.43, 0.32, 0.92)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if crop_8_frame else CanvasItem.TEXTURE_FILTER_LINEAR
	if path != "":
		var raw := load(path) as Texture2D
		if raw != null:
			if crop_8_frame and raw.get_width() >= raw.get_height() * 4:
				var atlas := AtlasTexture.new()
				atlas.atlas = raw
				atlas.region = Rect2(0.0, 0.0, float(raw.get_width()) / 8.0, float(raw.get_height()))
				tr.texture = atlas
			else:
				tr.texture = raw
	frame.add_child(tr)
	return frame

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

func _add_section_header(parent: Node, text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)

func _add_para(parent: Node, text: String, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)

func _rarity_col(r: String) -> Color:
	match r.to_lower():
		"lendario":
			return Color(0.98, 0.80, 0.34)
		"raro":
			return Color(0.52, 0.78, 0.98)
		"incomum":
			return Color(0.54, 0.88, 0.58)
		_:
			return C_TEXT

func _style_tab(btn: Button, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	sb.set_border_width_all(2 if active else 1)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	if active:
		sb.bg_color = Color(0.34, 0.09, 0.11, 0.98)
		sb.border_color = C_GOLD
		btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
	else:
		sb.bg_color = Color(0.11, 0.10, 0.13, 0.95)
		sb.border_color = Color(0.38, 0.32, 0.26, 0.86)
		btn.add_theme_color_override("font_color", C_TEXT)
	var h := sb.duplicate() as StyleBoxFlat
	h.border_color = C_GOLD
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)

func _style_list_row(btn: Button, selected: bool, text_col: Color, crimson_edge: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	sb.set_border_width_all(1)
	sb.border_width_left = 3 if (selected or crimson_edge) else 1
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.bg_color = Color(0.20, 0.13, 0.14, 0.98) if selected else Color(0.09, 0.085, 0.11, 0.92)
	sb.border_color = C_GOLD if selected else (Color(0.68, 0.20, 0.22, 0.88) if crimson_edge else Color(0.30, 0.26, 0.24, 0.78))
	var h := sb.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.18, 0.13, 0.15, 0.98)
	h.border_color = C_GOLD
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.84))

func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("journal") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE)):
		close()
		get_viewport().set_input_as_handled()
