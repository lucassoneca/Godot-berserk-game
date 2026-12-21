extends Control

const PIXEL_SCALES: Array[int] = [2, 3, 1]
const PIXEL_LABELS: Array[String] = ["HD-2D 2x", "Retro 3x", "Nativo 1x"]

var state: GameStateData
var viewport_container: SubViewportContainer
var sub_viewport: SubViewport
var world_root: Node3D
var valley: ValleyBuilder
var player: Player3D
var camera_rig: CameraRig
var vfx: VfxManager3D
var hud: BerserkHud
var vignette_rect: ColorRect
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var map_panel: WorldMapPanel
var journal_panel: JournalPanel
var narrative_overlay: NarrativeOverlay
var lantern: OmniLight3D # Guts carries a light inside dungeons

# Midland stages
var stage_id: String = StageDb.HOME
var run: DungeonRun = null
var enemies: Array[Enemy3D] = []
var _came_from: String = StageDb.HOME
var _enemy_root: Node3D
var _npc_root: Node3D
var _waves: Array[Array] = [] # each wave: [[enemy id, rank], ...]
var _stage_done: bool = true
var _total_foes: int = 0
var _respawn_timer: float = -1.0
var _rng := RandomNumberGenerator.new()

var npcs: Array[Npc3D] = []
var _pixel_idx: int = 0
var _focus_npc: Npc3D = null
var _focus_prop: HittableProp3D = null
var _focus_item: StageInteractable = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	randomize()
	_rng.randomize()
	if not InputMap.has_action("world_map"):
		InputMap.add_action("world_map")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_M
		InputMap.action_add_event("world_map", key)
	if not InputMap.has_action("journal"):
		InputMap.add_action("journal")
		var jkey := InputEventKey.new()
		jkey.physical_keycode = KEY_L
		InputMap.action_add_event("journal", jkey)

	# 1) Core GameState
	state = GameStateData.new()
	state.name = "GameState"
	add_child(state)

	# 2) Pixelated HD-2D SubViewportContainer (GPU-accelerated 3D rendered crisp & nearest-neighbor!)
	viewport_container = SubViewportContainer.new()
	viewport_container.name = "PixelViewportContainer"
	viewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.stretch_shrink = PIXEL_SCALES[_pixel_idx]
	viewport_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(viewport_container)

	sub_viewport = SubViewport.new()
	sub_viewport.name = "HD2DViewport"
	sub_viewport.handle_input_locally = false
	sub_viewport.msaa_3d = Viewport.MSAA_DISABLED
	sub_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sub_viewport.positional_shadow_atlas_size = 4096
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(sub_viewport)

	world_root = Node3D.new()
	world_root.name = "WorldRoot"
	sub_viewport.add_child(world_root)

	# 3) Moody Dark-Fantasy Environment (Cold dusk sky, mountain fog, ACES tonemap, warm forge bloom)
	_setup_environment_and_sun()

	# 5) VFX Manager (steel slashes, blood ONLY on hit, cannonballs, bolts, floating 3D damage numbers)
	vfx = VfxManager3D.new()
	vfx.name = "VfxManager3D"
	world_root.add_child(vfx)
	vfx.setup(_on_projectile_hit_check)

	# 6) Guts Player3D (spawns on the dirt road between Godo's Forge and the Stone Bridge — iconic opening shot!)
	player = Player3D.new()
	player.name = "GutsPlayer"
	player.position = Vector3(-0.9, 0.2, 1.8)
	world_root.add_child(player)
	player.setup(state)
	player.attack_hit_check.connect(_on_player_sword_strike)
	player.cannon_fired.connect(_on_player_cannon_fired)
	player.crossbow_fired.connect(_on_player_crossbow_fired)
	player.camera_shake_requested.connect(_on_camera_shake)
	player.died.connect(_on_player_died)

	lantern = OmniLight3D.new()
	lantern.name = "Lantern"
	lantern.light_color = Color(1.0, 0.80, 0.58)
	lantern.light_energy = 1.7
	lantern.omni_range = 8.5
	lantern.omni_attenuation = 0.9
	lantern.position = Vector3(0.0, 2.6, 2.2)
	lantern.visible = false
	player.add_child(lantern)

	# 8) Elevated HD-2D 3/4 Camera
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	world_root.add_child(camera_rig)
	camera_rig.set_target(player)

	# 9) GPU Vignette & Rage/Sanity Screen Atmosphere
	vignette_rect = ColorRect.new()
	vignette_rect.name = "VignetteOverlay"
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/hd2d_vignette.gdshader")
	vignette_rect.material = vmat
	add_child(vignette_rect)

	# 10) Forged-Iron Crisp UI HUD Layer
	hud = BerserkHud.new()
	hud.name = "BerserkHud"
	add_child(hud)
	hud.setup(state)

	map_panel = WorldMapPanel.new()
	map_panel.name = "WorldMapPanel"
	hud._ui_root.add_child(map_panel)
	var modal_plate := hud._make_plate_style(Color(0.08, 0.075, 0.095, 0.98), Color(0.54, 0.44, 0.33, 0.98), true)
	map_panel.setup(state, modal_plate)
	map_panel.travel_requested.connect(func(id: String):
		map_panel.close()
		travel_to(id)
	)
	hud.map_requested.connect(func():
		if not state.ui_open and player.is_alive():
			map_panel.open(stage_id, not _in_combat())
	)

	journal_panel = JournalPanel.new()
	journal_panel.name = "JournalPanel"
	hud._ui_root.add_child(journal_panel)
	journal_panel.setup(state, modal_plate)
	journal_panel.open_map_requested.connect(func():
		if not state.ui_open and player.is_alive():
			map_panel.open(stage_id, not _in_combat())
	)
	journal_panel.replay_prologue_requested.connect(func(): _play_prologue(true))
	journal_panel.new_game_requested.connect(_start_new_game)
	hud.journal_requested.connect(func():
		if not state.ui_open and player.is_alive():
			journal_panel.open()
	)

	narrative_overlay = NarrativeOverlay.new()
	narrative_overlay.name = "NarrativeOverlay"
	hud._ui_root.add_child(narrative_overlay)
	narrative_overlay.setup(state, modal_plate)
	narrative_overlay.finished.connect(_on_narrative_finished)
	state.epilogue_requested.connect(_play_epilogue)

	# 11) Vale de Godo is the first stage; every other one is built on arrival
	_load_stage(StageDb.HOME, "")
	if not state.prologue_seen:
		_play_prologue(false)
	elif state.loaded_from_save:
		state.toast_requested.emit("Progresso carregado — bem-vindo de volta ao Vale de Godo.", Color(0.68, 0.88, 0.98))

func _setup_environment_and_sun() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()

	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.14, 0.21)
	sky_mat.sky_horizon_color = Color(0.22, 0.28, 0.36)
	sky_mat.ground_bottom_color = Color(0.08, 0.10, 0.14)
	sky_mat.ground_horizon_color = Color(0.18, 0.23, 0.30)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.26, 0.34, 0.45)
	env.ambient_light_energy = 0.72

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04

	# Restrained warm glow so forge furnace, embers, lanterns & Brand gleam cleanly!
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.85
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 1.15

	# Atmospheric mountain dusk mist
	env.fog_enabled = true
	env.fog_light_color = Color(0.20, 0.26, 0.34)
	env.fog_light_energy = 0.82
	env.fog_density = 0.012
	env.fog_sky_affect = 0.50

	world_env.environment = env
	world_root.add_child(world_env)

	# Dominant overcast NW moonlight/dusk directional light casting crisp SE shadows
	sun = DirectionalLight3D.new()
	sun.name = "DuskSunLight"
	sun.rotation_degrees = Vector3(-44.0, -34.0, 0.0)
	sun.light_color = Color(0.76, 0.85, 0.96)
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	world_root.add_child(sun)

func _spawn_npcs() -> void:
	_npc_root = Node3D.new()
	_npc_root.name = "NPCs"
	world_root.add_child(_npc_root)

	var specs: Array[Array] = [
		# pixel_size tuned so on-screen heights match Guts (~1.85 m): Godo ~1.68, Casca ~1.64,
		# Rickert ~1.60, Erica ~1.33, Puck tiny
		[
			"godo", "Godo", "Ferreiro da Mina",
			"A Matadora de Dragões precisa de fogo e martelo, Guts — nunca deixe o ódio enferrujar o aço. Veja o que forjei hoje.",
			"res://assets/npcs/npc_godo.png", 0.0104, Vector3(-3.0, 0.0, 0.95), true, false
		],
		[
			"rickert", "Rickert", "Engenheiro de Armas",
			"Preparei munição nova pro seu canhão de braço e virotes de aço pra besta! Precisando repor, é só falar.",
			"res://assets/npcs/npc_rickert.png", 0.0094, Vector3(-0.2, 0.0, -7.8), true, false
		],
		[
			"erica", "Erica", "Guardiã do Chalé",
			"Colhi ervas da montanha e guardei frascos de Pó de Elfo! A Casca está descansando segura perto da caverna.",
			"res://assets/npcs/npc_erica.png", 0.0090, Vector3(-8.4, 0.0, 10.6), true, false
		],
		[
			"casca", "Casca", "Refúgio da Caverna dos Elfos",
			"O ar antigo da Terra das Fadas afasta os espíritos maus... Ficar aqui por um instante acalma a tempestade dentro de você.",
			"res://assets/npcs/npc_casca.png", 0.0094, Vector3(-7.0, 0.0, -12.6), false, false
		],
		[
			"puck", "Puck", "Elfo Companheiro",
			"Ei, Guts! Este vale inteiro já foi uma terra das fadas! Se a ponte de pedra der arrepios, eu vou junto!",
			"res://assets/npcs/npc_puck.png", 0.0068, Vector3(-2.1, 0.0, 1.5), false, true
		],
	]

	for sp in specs:
		# Only Puck leaves the valley with Guts
		if stage_id != StageDb.HOME and not sp[8]:
			continue
		var npc := Npc3D.new()
		npc.position = sp[6] if stage_id == StageDb.HOME else player.position + Vector3(-1.0, 0.0, -0.4)
		npc.setup(sp[0], sp[1], sp[2], sp[3], sp[4], sp[5], sp[7], sp[8])
		if sp[8]:
			npc.follow_target = player
		_npc_root.add_child(npc)
		npcs.append(npc)

# ------------------------------------------------------------------ stages

func travel_to(id: String) -> void:
	var from := stage_id
	state.dungeon_atk_bonus = 0
	run = DungeonRun.new(id, _rng.randi() % 1000000) if StageDb.is_dungeon(id) else null
	_came_from = from
	state.record_stage_visit(id)
	_load_stage(id, from)
	if id == StageDb.HOME:
		hud.show_banner("Casa do Ferreiro", "Zona segura")
	elif run != null:
		hud.show_banner(StageDb.stage_name(id), "Dungeon  •  %d salas até o chefe" % (run.room_count() - 1), Color(1.0, 0.50, 0.42))
	else:
		hud.show_banner(StageDb.stage_name(id), String(StageDb.get_stage(id)["lore"]))
	_try_stage_whisper(id)

func _play_prologue(is_replay: bool) -> void:
	narrative_overlay.open_slideshow("prologue_replay" if is_replay else "prologue", LoreDb.PROLOGUE_SLIDES, true)

func _play_epilogue() -> void:
	hud.close_modal()
	narrative_overlay.open_slideshow("epilogue", LoreDb.EPILOGUE_SLIDES, true)

func _on_narrative_finished(kind: String) -> void:
	if kind == "prologue":
		state.prologue_seen = true
		state.save_game()
		_try_stage_whisper(StageDb.HOME)
	elif kind == "epilogue":
		hud.show_banner("O Lutador Contra o Destino", "Você pode continuar explorando Midland e concluir os contratos restantes.", Color(0.96, 0.84, 0.50), 3.6)

func _start_new_game() -> void:
	hud.close_modal()
	map_panel.close()
	journal_panel.close()
	run = null
	state.reset_progress()
	player.revive()
	_load_stage(StageDb.HOME, "")
	_play_prologue(false)

func _try_stage_whisper(id: String) -> void:
	if state.seen_whispers.has(id) or not LoreDb.REGION_WHISPERS.has(id):
		return
	state.seen_whispers[id] = true
	state.save_game()
	var w: Array = LoreDb.REGION_WHISPERS[id]
	var accent := Color(0.62, 0.90, 0.98) if String(w[0]) == "Puck" else Color(0.96, 0.80, 0.48)
	hud.show_whisper(String(w[0]), String(w[1]), accent, 4.8)

func _enter_room(room: String) -> void:
	run.advance(room)
	_load_stage(stage_id, _came_from)
	var info: Dictionary = DungeonRun.ROOMS[room]
	var sub := "%s  •  sala %d de %d" % [StageDb.stage_name(stage_id), run.depth + 1, run.room_count()]
	if room == "chefe":
		sub = String(EnemyDb.ENEMIES[StageDb.get_stage(stage_id)["boss"]]["name"])
	hud.show_banner(String(info["name"]), sub, info["color"], 1.5)

func _clear_world() -> void:
	for n: Node in [valley, _enemy_root, _npc_root]:
		if n != null:
			world_root.remove_child(n)
			n.queue_free()
	enemies.clear()
	npcs.clear()
	_waves.clear()
	_focus_npc = null
	_focus_prop = null
	_focus_item = null
	vfx.clear_all()
	hud.clear_world_labels()

func _load_stage(id: String, from: String) -> void:
	_clear_world()
	stage_id = id
	_enemy_root = Node3D.new()
	_enemy_root.name = "Enemies"
	world_root.add_child(_enemy_root)
	var spawn := Vector3(-0.9, 0.2, 1.8)

	if id == StageDb.HOME:
		valley = ValleyBuilder.new()
		valley.name = "ValleyBuilder"
		world_root.add_child(valley)
		valley.build_valley()
		_add_valley_exit()
		if from != "" and from != StageDb.HOME:
			spawn = Vector3(16.4, 0.2, 1.5)
		camera_rig.limit_min = Vector2(-18.0, -8.0)
		camera_rig.limit_max = Vector2(21.0, 24.0)
	else:
		var b := StageBuilder.new()
		b.name = "StageBuilder"
		valley = b
		world_root.add_child(b)
		if run != null:
			b.build_room(id, run, _came_from)
			spawn = b.center_spawn
		else:
			b.build_open(id)
			spawn = b.gate_spawns.get(from, b.center_spawn + Vector3(0.0, 0.2, 0.0))
		camera_rig.limit_min = Vector2(-b.half.x + 7.0, -b.half.y + 14.0)
		camera_rig.limit_max = Vector2(b.half.x - 7.0, b.half.y + 9.0)

	_apply_atmosphere(id)
	for prop in valley.hittable_props:
		prop.prop_damaged.connect(_on_prop_damaged)
		prop.prop_interacted.connect(_on_prop_interacted)

	player.position = spawn
	player.velocity = Vector3.ZERO
	player.speed_mult = 1.0
	player.external_push = Vector3.ZERO
	_spawn_npcs()
	camera_rig.set_target(player)
	_plan_waves()
	_refresh_locks()

	for npc in npcs:
		hud.register_world_label(npc, npc.display_name, npc.get_label_color())
	for prop in valley.hittable_props:
		if prop.should_show_label():
			hud.register_world_label(prop, prop.display_name, prop.get_label_color())
	for it in _interactables():
		hud.register_world_label(it, it.display_name, it.label_color)
	hud.fade_in()

func _interactables() -> Array[StageInteractable]:
	var out: Array[StageInteractable] = []
	for n in get_tree().get_nodes_in_group("stage_interactable"):
		out.append(n as StageInteractable)
	return out

func _add_valley_exit() -> void:
	var it := StageInteractable.new()
	it.setup("mapa", "Estrada de Midland", "Escolher rota no Mapa de Midland")
	it.position = Vector3(18.6, 0.0, 1.5)
	it.label_height = 2.5
	valley.add_child(it)

func _apply_atmosphere(id: String) -> void:
	var st := StageDb.get_stage(id)
	var env := world_env.environment
	var fog: Color = st.get("fog", Color(0.20, 0.26, 0.34))
	env.ambient_light_color = st.get("ambient", Color(0.26, 0.34, 0.45))
	env.ambient_light_energy = 0.72 if id == StageDb.HOME else (1.45 if StageDb.is_dungeon(id) else 1.0)
	lantern.visible = StageDb.is_dungeon(id)
	env.fog_light_color = fog
	env.fog_density = st.get("fog_density", 0.012)
	sun.light_color = st.get("sun", Color(0.76, 0.85, 0.96))
	sun.light_energy = st.get("sun_energy", 0.92)
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = Color(0.10, 0.14, 0.21) if id == StageDb.HOME else fog.darkened(0.45)
	sky.sky_horizon_color = Color(0.22, 0.28, 0.36) if id == StageDb.HOME else fog

## Decides who lives here. Conquered open stages keep only a small patrol.
func _plan_waves() -> void:
	_waves.clear()
	_total_foes = 0
	_stage_done = false
	var st := StageDb.get_stage(stage_id)
	if stage_id == StageDb.HOME:
		_stage_done = true
		return
	var tier := int(st["tier"])
	if run == null:
		var again := state.cleared.has(stage_id)
		_waves.append(_mob_wave(int(st["count"]) / (3 if again else 1)))
		if again:
			_stage_done = true
		else:
			_waves.append([[String(st["elite"]), "elite"]])
	else:
		match run.current:
			"entrada":
				_waves.append(_mob_wave(3 + tier / 3))
			"combate":
				_waves.append(_mob_wave(4 + tier / 3))
				_waves.append(_mob_wave(4 + tier / 2))
			"elite":
				var w := _mob_wave(2 + tier / 3)
				w.append([String(st["elite"]), "elite"])
				_waves.append(w)
			"chefe":
				_waves.append([[String(st["boss"]), "boss"]])
	for w in _waves:
		_total_foes += w.size()
	if _waves.is_empty():
		_on_stage_cleared()
	else:
		_spawn_next_wave()

func _mob_wave(count: int) -> Array:
	var out: Array = []
	for i in count:
		out.append([StageDb.pick_mob(stage_id, _rng), ""])
	return out

func _spawn_next_wave() -> void:
	var b := valley as StageBuilder
	for entry: Array in _waves.pop_front():
		var pos := b.find_enemy_spot(player.position, 9.5 if run == null else 6.0)
		if entry[1] == "boss":
			pos = Vector3(0.0, 0.25, -3.0)
			var bid := String(entry[0])
			if LoreDb.BOSS_INTROS.has(bid):
				var intro: Array = LoreDb.BOSS_INTROS[bid]
				hud.show_whisper(String(intro[0]), String(intro[1]), Color(0.98, 0.42, 0.36), 5.2)
		_spawn_enemy(entry[0], entry[1], pos)

func _spawn_enemy(id: String, rank: String, pos: Vector3) -> Enemy3D:
	var e := Enemy3D.new()
	e.setup(id, int(StageDb.get_stage(stage_id)["tier"]), rank, player, state, vfx)
	e.position = pos
	e.died.connect(_on_enemy_died)
	e.damaged.connect(_on_enemy_damaged)
	e.summon_requested.connect(_on_enemy_summon)
	e.shake_requested.connect(_on_camera_shake)
	_enemy_root.add_child(e)
	enemies.append(e)
	if rank == "elite":
		hud.register_world_label(e, e.display_name, Color(1.0, 0.56, 0.36))
	return e

func _on_enemy_damaged(_e: Enemy3D, amount: int, is_crit: bool, hit_pos: Vector3) -> void:
	vfx.spawn_blood_hit(hit_pos)
	vfx.spawn_floating_text("%d!" % amount if is_crit else str(amount), hit_pos + Vector3(0.0, 0.35, 0.0), Color(1.0, 0.82, 0.30) if is_crit else Color(0.95, 0.90, 0.84), is_crit)
	camera_rig.add_shake(0.22 if is_crit else 0.10)

func _on_enemy_summon(boss: Enemy3D, minion: String, amount: int) -> void:
	state.toast_requested.emit("%s invoca reforços!" % boss.display_name, Color(0.95, 0.40, 0.36))
	for i in amount:
		_total_foes += 1
		var spot := (valley as StageBuilder).find_enemy_spot(player.position, 5.0)
		var spawned := _spawn_enemy(minion, "", spot)
		vfx.spawn_cast_circle(spot, 1.15, boss._vfx_core, boss._vfx_edge, 0.70)
		vfx.spawn_burst_particles(spot + Vector3(0.0, 0.5, 0.0), 8, boss._vfx_core, 0.09, 3.2, 3.5, 0.45)
		spawned.alert()

func _on_enemy_died(e: Enemy3D) -> void:
	enemies.erase(e)
	state.add_gold(e.gold)
	state.record_kill(e.enemy_id)
	vfx.spawn_floating_text("+%d ouro" % e.gold, e.global_position + Vector3(0.0, 1.9, 0.0), Color(0.96, 0.80, 0.36))
	if randf() < 0.14:
		state.hp = minf(state.max_hp, state.hp + 18.0)
		state.stats_changed.emit()
		vfx.spawn_floating_text("+18 vida", player.global_position + Vector3(0.0, 2.1, 0.0), Color(0.50, 0.92, 0.56))
	if randf() < 0.22:
		if randf() < 0.35:
			state.cannon_ammo += 1
		else:
			state.crossbow_ammo += 4
		state.stats_changed.emit()
	# The horde dies with its lord
	if e.is_boss:
		for other in enemies.duplicate():
			other.take_hit(other.hp, false, e.global_position)

func _update_waves() -> void:
	if stage_id == StageDb.HOME:
		hud.set_objective("")
		return
	if enemies.is_empty() and not _stage_done:
		if _waves.is_empty():
			_on_stage_cleared()
		else:
			_spawn_next_wave()
			if run == null:
				state.toast_requested.emit("%s surge para defender a região!" % enemies[0].display_name, Color(1.0, 0.52, 0.36))
			else:
				state.toast_requested.emit("Mais inimigos se aproximam!", Color(1.0, 0.62, 0.42))
	var left := enemies.size()
	for w in _waves:
		left += w.size()
	if left > 0:
		hud.set_objective("Inimigos restantes: %d" % left)
	elif run != null and run.current != "chefe":
		hud.set_objective("Escolha a próxima porta")
	else:
		hud.set_objective("Região conquistada")

func _on_stage_cleared() -> void:
	_stage_done = true
	var tier := int(StageDb.get_stage(stage_id)["tier"])
	if run != null and run.current != "chefe":
		if run.current == "elite":
			_give_loot(tier + 1, true, "O guardião deixou cair")
		elif run.current == "combate":
			state.add_gold(20 + 12 * tier)
			state.toast_requested.emit("Sala limpa! +%d ouro" % (20 + 12 * tier), Color(0.96, 0.82, 0.42))
	else:
		var first := not state.cleared.has(stage_id)
		var pay := (60 if run != null else 30) * tier
		state.record_stage_clear(stage_id)
		state.add_gold(pay)
		_give_loot(tier + (1 if run != null else 0), run != null, "Espólio da conquista")
		if stage_id == StageDb.FINAL:
			hud.show_banner("O Eclipse foi adiado", "O Apóstolo da Noite caiu. A Marca, enfim, para de sangrar.", Color(1.0, 0.82, 0.42), 6.0)
		elif first:
			hud.show_banner("Região Conquistada", "%s  •  +%d ouro  •  novas estradas no mapa" % [StageDb.stage_name(stage_id), pay], Color(0.62, 0.92, 0.62), 2.6)
	_refresh_locks()

func _give_loot(tier: int, guaranteed: bool, why: String) -> void:
	var it := state.roll_stage_loot(tier, guaranteed)
	state.toast_requested.emit("%s: %s (%s)" % [why, it["name"], String(it["rarity"]).to_upper()], Color(0.96, 0.82, 0.42))

func _refresh_locks() -> void:
	for it in _interactables():
		if it.kind == "porta":
			it.set_enabled(_stage_done)
		elif it.kind == "portao":
			var target := String(it.payload["target"])
			# Roads already walked are always open, so retreat is possible
			var known := state.visited.has(target)
			it.set_enabled((known or _stage_done) and state.can_enter(target))
			if target == StageDb.FINAL and not state.can_enter(target):
				it.locked_text = "Selado pela Marca: vença %d dungeons (%d/%d)" % [StageDb.FINAL_DUNGEONS_REQUIRED, state.dungeons_cleared(), StageDb.FINAL_DUNGEONS_REQUIRED]
			else:
				it.locked_text = "Derrote os inimigos para abrir: %s" % it.display_name

func _use_interactable(it: StageInteractable) -> void:
	if not it.enabled:
		state.toast_requested.emit(it.locked_text, Color(0.95, 0.42, 0.38))
		return
	match it.kind:
		"mapa":
			map_panel.open(stage_id, true)
		"portao":
			travel_to(String(it.payload["target"]))
		"porta":
			_enter_room(String(it.payload["room"]))
		"fogueira":
			if _in_combat():
				state.toast_requested.emit("Não há descanso com inimigos por perto.", Color(0.95, 0.42, 0.38))
				return
			it.enabled = false
			it.locked_text = "A fogueira virou brasa"
			state.hp = minf(state.max_hp, state.hp + state.max_hp * 0.55)
			state.stamina = state.max_stamina
			state.sanity = minf(state.max_sanity, state.sanity + 15.0)
			state.stats_changed.emit()
			state.toast_requested.emit("O calor fecha as feridas (+55% Vida, +15 Sanidade).", Color(0.55, 0.92, 0.62))
		"altar":
			var cost := state.max_hp * 0.25
			if state.hp <= cost + 1.0:
				state.toast_requested.emit("Vida insuficiente para a oferenda.", Color(0.95, 0.42, 0.38))
				return
			it.enabled = false
			it.locked_text = "O altar já bebeu o bastante"
			var bonus := 6 + 2 * int(StageDb.get_stage(stage_id)["tier"])
			state.hp -= cost
			state.sanity = maxf(0.0, state.sanity - 20.0)
			state.dungeon_atk_bonus += bonus
			state.stats_changed.emit()
			camera_rig.add_shake(0.4)
			state.toast_requested.emit("A Marca arde: +%d ATK até deixar a dungeon." % bonus, Color(0.86, 0.56, 1.0))

func _in_combat() -> bool:
	for e in enemies:
		if e.is_fighting():
			return true
	return false

func _on_player_died() -> void:
	_respawn_timer = 2.8
	hud.show_banner("VOCÊ CAIU", "Puck arrasta Guts de volta ao vale...", Color(0.90, 0.16, 0.18), 2.0)

func _respawn() -> void:
	var lost := int(float(state.gold) * 0.15)
	state.gold -= lost
	state.hp = state.max_hp
	state.stamina = state.max_stamina
	state.dungeon_atk_bonus = 0
	run = null
	player.revive()
	_load_stage(StageDb.HOME, "")
	state.stats_changed.emit()
	state.toast_requested.emit("Você despertou na forja de Godo. %d ouro ficou pelo caminho." % lost, Color(0.95, 0.62, 0.46))

func _physics_process(delta: float) -> void:
	if state.ui_open or not player.is_alive() or not valley is StageBuilder:
		return
	var b := valley as StageBuilder
	var ground := b.hazard_at(player.global_position)
	player.speed_mult = 0.55 if ground == "lento" else 1.0
	player.external_push = b.stage.get("wind", Vector3.ZERO)
	if ground == "queima" and player.action_state != "roll":
		player.receive_burn(16.0 * delta)

func _process(delta: float) -> void:
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
	# Update Zone name & FPS indicator
	var zone := StageDb.stage_name(stage_id).to_upper()
	if stage_id == StageDb.HOME:
		zone = "VALE DA MINA DE GODO"
		if player.global_position.x > 10.5:
			zone = "ESTRADA AMALDIÇOADA — MIDLAND"
		elif player.global_position.z < -9.2 and player.global_position.x < -3.0:
			zone = "CAVERNA DOS ELFOS — TERRA DAS FADAS"
		elif player.global_position.x > 1.3 and player.global_position.x <= 10.5 and absf(player.global_position.z - ValleyBuilder.BRIDGE_Z) < 3.2:
			zone = "PONTE DE PEDRA DO VALE"
	elif run != null:
		zone += " — SALA %d/%d" % [run.depth + 1, run.room_count()]
	if player.is_alive():
		_update_waves()
	hud.update_status(zone, PIXEL_LABELS[_pixel_idx])
	hud.update_world_labels(camera_rig.camera, sub_viewport, viewport_container, player.global_position)

	hud.update_enemies(enemies, camera_rig.camera, sub_viewport, viewport_container)

	# Update Vignette shader parameters (Rage & Low Sanity feedback)
	var vmat := vignette_rect.material as ShaderMaterial
	if vmat != null:
		vmat.set_shader_parameter("rage_amount", clampf(state.rage_timer / 2.0, 0.0, 1.0))
		var dread := clampf((45.0 - state.sanity) / 45.0, 0.0, 1.0)
		vmat.set_shader_parameter("sanity_dread", dread)
	if state.rage_timer > 0.0 and not state.unlocked_lore.has("cronica_fera_interior"):
		state.unlock_lore("cronica_fera_interior", false)
		state.save_game()

	# Detect closest interactable NPC or Chest/Shrine
	_update_interaction_focus()

func _update_interaction_focus() -> void:
	_focus_npc = null
	_focus_prop = null
	_focus_item = null
	var best_dist := 2.75
	var prompt := ""

	for npc in npcs:
		if npc.is_follower:
			continue
		var d := player.global_position.distance_to(npc.global_position)
		if d < best_dist:
			best_dist = d
			_focus_npc = npc
			prompt = "[E] Falar com %s" % npc.display_name

	for prop in valley.hittable_props:
		var p_text := prop.get_prompt()
		if p_text == "":
			continue
		var d := player.global_position.distance_to(prop.global_position)
		if d < best_dist:
			best_dist = d
			_focus_npc = null
			_focus_prop = prop
			prompt = p_text

	for it in _interactables():
		var text := it.get_prompt()
		var d := player.global_position.distance_to(it.global_position)
		if text != "" and d < best_dist:
			best_dist = d
			_focus_npc = null
			_focus_prop = null
			_focus_item = it
			prompt = text

	hud.set_prompt("" if state.ui_open or not player.is_alive() else prompt)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pixel"):
		_pixel_idx = (_pixel_idx + 1) % PIXEL_SCALES.size()
		viewport_container.stretch_shrink = PIXEL_SCALES[_pixel_idx]
		state.toast_requested.emit("Modo Pixel: %s" % PIXEL_LABELS[_pixel_idx], Color(0.68, 0.86, 0.98))
		return

	if event.is_action_pressed("world_map") and not state.ui_open and player.is_alive():
		map_panel.open(stage_id, not _in_combat())
		return

	if event.is_action_pressed("journal") and not state.ui_open and player.is_alive():
		journal_panel.open()
		return

	if event.is_action_pressed("interact") and not state.ui_open and player.is_alive():
		if _focus_item != null:
			_use_interactable(_focus_item)
		elif _focus_npc != null:
			hud.open_npc(_focus_npc)
		elif _focus_prop != null:
			_focus_prop.interact()

func _on_player_sword_strike(origin: Vector3, dir: Vector3, reach: float, damage: int, is_crit: bool, combo_step: int) -> void:
	# Always draw clean steel slash arc (NO blood in empty air!)
	vfx.spawn_steel_slash(origin, dir.x >= 0.0, combo_step, state.rage_timer > 0.0)

	var hit_center := origin + dir * (reach * 0.55)
	var hit_any := false
	for prop in valley.hittable_props:
		var flat_dist := Vector2(prop.global_position.x - hit_center.x, prop.global_position.z - hit_center.z).length()
		if flat_dist <= reach * 0.72:
			if prop.take_hit(damage, is_crit, origin):
				hit_any = true

	for e in enemies.duplicate():
		var d := Vector2(e.global_position.x - hit_center.x, e.global_position.z - hit_center.z).length()
		if d <= reach * 0.72 + e.radius and e.take_hit(damage, is_crit, origin):
			hit_any = true

	if hit_any:
		state.add_fury(10.0 if combo_step == 3 else 6.0)

func _on_player_cannon_fired(origin: Vector3, dir: Vector3, damage: int, is_crit: bool) -> void:
	vfx.spawn_cannonball(origin, dir, damage, is_crit)

func _on_player_crossbow_fired(origin: Vector3, dir: Vector3, damage: int, is_crit: bool) -> void:
	vfx.spawn_crossbow_bolt(origin, dir, damage, is_crit)

func _on_projectile_hit_check(pos: Vector3, aoe: float, damage: int, is_crit: bool, _kind: String) -> bool:
	var hit_any := false
	for prop in valley.hittable_props:
		if prop.prop_kind in ["chest", "shrine"] or prop.broken:
			continue
		var d := Vector2(prop.global_position.x - pos.x, prop.global_position.z - pos.z).length()
		if d <= aoe:
			if prop.take_hit(damage, is_crit, pos):
				hit_any = true
	for e in enemies.duplicate():
		if Vector2(e.global_position.x - pos.x, e.global_position.z - pos.z).length() <= aoe + e.radius * 0.6:
			if e.take_hit(damage, is_crit, pos):
				hit_any = true
	return hit_any

func _on_prop_damaged(prop: HittableProp3D, amount: int, is_crit: bool, hit_pos: Vector3) -> void:
	# Blood/impact splash ONLY on actual target hits!
	vfx.spawn_blood_hit(hit_pos)
	var txt := "%d!" % amount if is_crit else str(amount)
	var col := Color(1.0, 0.82, 0.30) if is_crit else Color(0.95, 0.90, 0.84)
	vfx.spawn_floating_text(txt, hit_pos + Vector3(0.0, 0.35, 0.0), col, is_crit)
	camera_rig.add_shake(0.28 if is_crit else 0.14)

	if prop.prop_kind == "cart" and prop.broken and prop.gold_reward > 0:
		state.add_gold(prop.gold_reward)
		state.toast_requested.emit("Carrinho destruído! +%d ouro coletado." % prop.gold_reward, Color(0.96, 0.82, 0.38))

func _on_prop_interacted(prop: HittableProp3D) -> void:
	if prop.prop_kind == "chest":
		state.add_gold(prop.gold_reward)
		if stage_id != StageDb.HOME:
			_give_loot(int(StageDb.get_stage(stage_id)["tier"]), false, "Baú aberto! +%d ouro e" % prop.gold_reward)
			# Greed has a price: treasure rooms may be trapped
			if run != null and run.current == "tesouro" and enemies.is_empty() and randf() < 0.45:
				state.toast_requested.emit("EMBOSCADA!", Color(0.98, 0.30, 0.28))
				_waves.append(_mob_wave(3 + int(StageDb.get_stage(stage_id)["tier"]) / 2))
				_spawn_next_wave()
			return
		var loot := state.roll_gear(
			"Lâmina de Mercenário", "weapon", 22, 0, 120,
			"res://assets/icons/espada_ferro.png", "Encontrada em um baú antigo do Vale de Godo."
		)
		state.inventory.append(loot)
		state.inventory_changed.emit()
		state.toast_requested.emit("Baú aberto! +%d ouro e %s (%s)!" % [prop.gold_reward, loot["name"], String(loot["rarity"]).to_upper()], Color(0.96, 0.82, 0.42))
	elif prop.prop_kind == "shrine":
		state.unlock_lore("cronica_marca", false)
		state.toast_requested.emit("A Marca do Sacrifício sangra diante do Altar...", Color(0.92, 0.32, 0.36))

func _on_camera_shake(amount: float) -> void:
	camera_rig.add_shake(amount)
