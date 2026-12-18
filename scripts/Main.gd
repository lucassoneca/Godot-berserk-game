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

var npcs: Array[Npc3D] = []
var _pixel_idx: int = 0
var _focus_npc: Npc3D = null
var _focus_prop: HittableProp3D = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	randomize()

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

	# 4) Build 3D Vale de Godo (terrain, shader river, double-arch stone bridge, 3D forge & houses, cliffs, pines)
	valley = ValleyBuilder.new()
	valley.name = "ValleyBuilder"
	world_root.add_child(valley)
	valley.build_valley()

	for prop in valley.hittable_props:
		prop.prop_damaged.connect(_on_prop_damaged)
		prop.prop_interacted.connect(_on_prop_interacted)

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

	# 7) Spawn Manga-Accurate NPCs (Godo, Rickert, Erica, Casca, Puck)
	_spawn_npcs()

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

	# Register crisp native-resolution world nameplates for NPCs & key landmarks
	for npc in npcs:
		hud.register_world_label(npc, npc.display_name, npc.get_label_color())
	for prop in valley.hittable_props:
		if prop.should_show_label():
			hud.register_world_label(prop, prop.display_name, prop.get_label_color())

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
	var sun := DirectionalLight3D.new()
	sun.name = "DuskSunLight"
	sun.rotation_degrees = Vector3(-44.0, -34.0, 0.0)
	sun.light_color = Color(0.76, 0.85, 0.96)
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	world_root.add_child(sun)

func _spawn_npcs() -> void:
	var root := Node3D.new()
	root.name = "NPCs"
	world_root.add_child(root)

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
		var npc := Npc3D.new()
		npc.position = sp[6]
		npc.setup(sp[0], sp[1], sp[2], sp[3], sp[4], sp[5], sp[7], sp[8])
		if sp[8]:
			npc.follow_target = player
		root.add_child(npc)
		npcs.append(npc)

func _process(_delta: float) -> void:
	# Update Zone name & FPS indicator
	var zone := "VALE DA MINA DE GODO"
	if player.global_position.x > 10.5:
		zone = "ESTRADA AMALDIÇOADA — MIDLAND"
	elif player.global_position.z < -9.2 and player.global_position.x < -3.0:
		zone = "CAVERNA DOS ELFOS — TERRA DAS FADAS"
	elif player.global_position.x > 1.3 and player.global_position.x <= 10.5 and absf(player.global_position.z - ValleyBuilder.BRIDGE_Z) < 3.2:
		zone = "PONTE DE PEDRA DO VALE"
	hud.update_status(zone, PIXEL_LABELS[_pixel_idx])
	hud.update_world_labels(camera_rig.camera, sub_viewport, viewport_container, player.global_position)

	# Update Vignette shader parameters (Rage & Low Sanity feedback)
	var vmat := vignette_rect.material as ShaderMaterial
	if vmat != null:
		vmat.set_shader_parameter("rage_amount", clampf(state.rage_timer / 2.0, 0.0, 1.0))
		var dread := clampf((45.0 - state.sanity) / 45.0, 0.0, 1.0)
		vmat.set_shader_parameter("sanity_dread", dread)

	# Detect closest interactable NPC or Chest/Shrine
	_update_interaction_focus()

func _update_interaction_focus() -> void:
	_focus_npc = null
	_focus_prop = null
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

	hud.set_prompt("" if state.ui_open else prompt)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pixel"):
		_pixel_idx = (_pixel_idx + 1) % PIXEL_SCALES.size()
		viewport_container.stretch_shrink = PIXEL_SCALES[_pixel_idx]
		state.toast_requested.emit("Modo Pixel: %s" % PIXEL_LABELS[_pixel_idx], Color(0.68, 0.86, 0.98))
		return

	if event.is_action_pressed("interact") and not state.ui_open:
		if _focus_npc != null:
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
		var loot := state.roll_gear(
			"Lâmina de Mercenário", "weapon", 22, 0, 120,
			"res://assets/icons/espada_ferro.png", "Encontrada em um baú antigo do Vale de Godo."
		)
		state.inventory.append(loot)
		state.inventory_changed.emit()
		state.toast_requested.emit("Baú aberto! +%d ouro e %s (%s)!" % [prop.gold_reward, loot["name"], String(loot["rarity"]).to_upper()], Color(0.96, 0.82, 0.42))
	elif prop.prop_kind == "shrine":
		state.toast_requested.emit("A Marca do Sacrifício sangra diante do Altar...", Color(0.92, 0.32, 0.36))

func _on_camera_shake(amount: float) -> void:
	camera_rig.add_shake(amount)
