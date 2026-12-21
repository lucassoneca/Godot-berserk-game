extends Node
class_name GameStateData

signal stats_changed
signal inventory_changed
signal quests_changed
signal lore_unlocked(entry_id: String)
signal epilogue_requested
signal toast_requested(message: String, color: Color)

const SELL_RATE: float = 0.60
const SAVE_PATH: String = "user://save_berserk.json"
const SAVE_VERSION: int = 1

const APOSTLE_IDS: Array[String] = ["executor", "serpente", "centauro", "conde", "tita", "noite"]
const STARTING_LORE: Array[String] = [
	"cronica_prologo",
	"cronica_marca",
	"cronica_matadora",
	"char_guts",
	"char_puck",
	"char_casca",
	"reg_casa_ferreiro",
]

# Core combat stats (no XP / Level system)
var hp: float = 120.0
var max_hp: float = 120.0
var stamina: float = 100.0
var max_stamina: float = 100.0
var sanity: float = 100.0
var max_sanity: float = 100.0
var fury: float = 35.0
var max_fury: float = 100.0

var rage_timer: float = 0.0
var gold: int = 180
var cannon_ammo: int = 6
var crossbow_ammo: int = 24
var ui_open: bool = false

# Midland progress (see StageDb)
var discovered: Dictionary = {StageDb.HOME: true}
var visited: Dictionary = {StageDb.HOME: true}
var cleared: Dictionary = {}
# Temporary bonus from the profane sanctuaries, lost when leaving the dungeon
var dungeon_atk_bonus: int = 0

# Equipment & Inventory with randomized stats
var equipped: Dictionary = {
	"weapon": null,
	"armor": null,
	"ranged": null,
}
var inventory: Array[Dictionary] = []
var shops: Dictionary = {}
var _next_item_uid: int = 1

# Quests, Codex & Narrative progress
var active_quests: Array[String] = []
var completed_quests: Dictionary = {}
var tracked_quest_id: String = ""
var quest_progress: Dictionary = {}
var unlocked_lore: Dictionary = {}
var unread_lore: Dictionary = {}
var kill_counts: Dictionary = {}
var seen_whispers: Dictionary = {}
var seen_boss_intros: Dictionary = {}
var prologue_seen: bool = false
var epilogue_seen: bool = false
var save_disabled: bool = false
var loaded_from_save: bool = false

func _ready() -> void:
	_init_fresh_defaults()
	loaded_from_save = load_game()

func _init_fresh_defaults() -> void:
	hp = 120.0
	max_hp = 120.0
	stamina = 100.0
	max_stamina = 100.0
	sanity = 100.0
	max_sanity = 100.0
	fury = 35.0
	max_fury = 100.0
	rage_timer = 0.0
	gold = 180
	cannon_ammo = 6
	crossbow_ammo = 24
	dungeon_atk_bonus = 0

	discovered = {StageDb.HOME: true}
	for id in StageDb.neighbours(StageDb.HOME):
		discovered[id] = true
	visited = {StageDb.HOME: true}
	cleared = {}

	equipped = {"weapon": null, "armor": null, "ranged": null}
	inventory = []
	shops = {}
	_next_item_uid = 1

	active_quests = []
	completed_quests = {}
	tracked_quest_id = ""
	quest_progress = {}
	unlocked_lore = {}
	unread_lore = {}
	kill_counts = {}
	seen_whispers = {}
	seen_boss_intros = {}
	prologue_seen = false
	epilogue_seen = false

	_init_starting_gear()
	_init_shops()
	for lid in STARTING_LORE:
		unlock_lore(lid, true)

func _init_starting_gear() -> void:
	var dragonslayer := _create_gear_item(
		"Matadora de Dragões (Gasta)",
		"weapon",
		"raro",
		28, 0, 8, 220,
		"res://assets/icons/matadora_dragoes.png",
		"Grande demais para ser chamada de espada. Forjada por Godo."
	)
	var cloak := _create_gear_item(
		"Armadura do Espadachim Negro",
		"armor",
		"incomum",
		2, 12, 0, 140,
		"res://assets/icons/icon_capa_rasgada.png",
		"Couro negro e placas de ferro marcadas por incontáveis batalhas."
	)
	var repeater := _create_gear_item(
		"Besta de Repetição de Rickert",
		"ranged",
		"incomum",
		11, 0, 6, 130,
		"res://assets/icons/besta_repeticao.png",
		"Mecanismo acoplado ao braço de ferro, dispara virotes em rajada."
	)
	equipped["weapon"] = dragonslayer
	equipped["armor"] = cloak
	equipped["ranged"] = repeater

	# Spare item in bag so player can test equip/sell immediately
	inventory.append(roll_gear("Espada de Ferro", "weapon", 16, 0, 75, "res://assets/icons/espada_ferro.png", "Lâmina pesada de mercenário."))
	inventory.append(roll_gear("Cota de Malha da Mina", "armor", 0, 9, 85, "res://assets/icons/icon_capa_rasgada.png", "Placas rebitadas contra garras de apóstolos."))

func _init_shops() -> void:
	shops["godo"] = [
		roll_gear("Matadora de Dragões (Afiada)", "weapon", 36, 2, 260, "res://assets/icons/matadora_dragoes.png", "Fio renovado na forja ardente de Godo."),
		roll_gear("Lâmina do Eclipse", "weapon", 44, 0, 380, "res://assets/icons/lamina_eclipse.png", "Aço negro temperado para cortar carne astral."),
		roll_gear("Couraça de Ferro Forjado", "armor", 2, 20, 220, "res://assets/icons/icon_capa_rasgada.png", "Armadura pesada moldada à bigorna de Godo."),
		roll_gear("Braço de Ferro Reforçado", "armor", 6, 14, 190, "res://assets/icons/braco_ferro.png", "Prótese magnética forjada com aço da mina."),
	]
	shops["rickert"] = [
		roll_gear("Canhão de Braço Aprimorado", "ranged", 24, 0, 210, "res://assets/icons/braco_canhao.png", "Cano curto de pólvora negra calibrado por Rickert."),
		roll_gear("Besta de Mão Leve", "ranged", 14, 0, 115, "res://assets/icons/besta_mao.png", "Precisa e rápida contra bandidos e goblins."),
		{"kind": "ammo", "ammo_type": "cannon", "amount": 5, "name": "Bolsa de Pólvora e Balas (x5)", "price": 45, "icon": "res://assets/icons/canhao_duplo.png", "desc": "+5 munições para o Canhão de Braço [C]."},
		{"kind": "ammo", "ammo_type": "crossbow", "amount": 18, "name": "Aljava de Virotes de Aço (x18)", "price": 30, "icon": "res://assets/icons/balista_estilhas.png", "desc": "+18 virotes para a Besta [K]."},
	]
	shops["erica"] = [
		{"kind": "consumable", "effect": "heal", "name": "Elixir de Ervas da Montanha", "price": 35, "icon": "res://assets/icons/elixir_vida.png", "desc": "Restaura +55 de Vida e +20 de Sanidade."},
		{"kind": "consumable", "effect": "elf_dust", "name": "Pó de Elfo (Frasco)", "price": 50, "icon": "res://assets/icons/icon_po_de_elfo.png", "desc": "Cura completa de Vida e acalma a Marca (+35 Sanidade)."},
	]

func _create_gear_item(
	item_name: String, slot: String, rarity: String,
	atk: int, def_val: int, crit: int, price: int,
	icon_path: String, desc: String
) -> Dictionary:
	var uid := _next_item_uid
	_next_item_uid += 1
	return {
		"uid": uid,
		"kind": "gear",
		"name": item_name,
		"slot": slot,
		"rarity": rarity,
		"atk": atk,
		"def": def_val,
		"crit": crit,
		"price": price,
		"icon": icon_path,
		"desc": desc,
	}

func roll_gear(
	base_name: String, slot: String, base_atk: int, base_def: int,
	base_price: int, icon_path: String, desc: String
) -> Dictionary:
	var r := randf()
	var rarity := "comum"
	var mult := 1.0
	if r > 0.90:
		rarity = "lendario"
		mult = 1.38
	elif r > 0.68:
		rarity = "raro"
		mult = 1.20
	elif r > 0.35:
		rarity = "incomum"
		mult = 1.10

	var atk: int = 0
	if base_atk > 0:
		atk = maxi(1, int(round(float(base_atk) * mult * randf_range(0.88, 1.16))))
	var def_val: int = 0
	if base_def > 0:
		def_val = maxi(1, int(round(float(base_def) * mult * randf_range(0.88, 1.16))))
	var crit: int = int(round(randf_range(2.0, 9.0) * mult))
	var price: int = maxi(15, int(round(float(base_price) * mult)))
	return _create_gear_item(base_name, slot, rarity, atk, def_val, crit, price, icon_path, desc)

func get_total_attack() -> int:
	var total := 10
	for slot in ["weapon", "armor", "ranged"]:
		var it = equipped.get(slot)
		if it != null:
			total += int(it.get("atk", 0))
	total += dungeon_atk_bonus
	if rage_timer > 0.0:
		total = int(round(float(total) * 1.45))
	return total

func get_total_defense() -> int:
	var total := 4
	for slot in ["weapon", "armor", "ranged"]:
		var it = equipped.get(slot)
		if it != null:
			total += int(it.get("def", 0))
	return total

func get_total_crit() -> int:
	var total := 8
	for slot in ["weapon", "armor", "ranged"]:
		var it = equipped.get(slot)
		if it != null:
			total += int(it.get("crit", 0))
	return clampi(total, 5, 75)

func get_sell_price(item: Dictionary) -> int:
	return maxi(5, int(floor(float(item.get("price", 20)) * SELL_RATE)))

func buy_shop_item(merchant_id: String, index: int) -> bool:
	var list: Array = shops.get(merchant_id, [])
	if index < 0 or index >= list.size():
		return false
	var item: Dictionary = list[index]
	var price := int(item.get("price", 0))
	if gold < price:
		toast_requested.emit("Ouro insuficiente (%d necessários)." % price, Color(0.95, 0.38, 0.38))
		return false

	gold -= price
	var kind := String(item.get("kind", "gear"))
	if kind == "ammo":
		if String(item.get("ammo_type")) == "cannon":
			cannon_ammo += int(item.get("amount", 5))
		else:
			crossbow_ammo += int(item.get("amount", 15))
		toast_requested.emit("Comprou: %s" % String(item.get("name")), Color(0.95, 0.78, 0.42))
	elif kind == "consumable":
		if String(item.get("effect")) == "elf_dust":
			hp = max_hp
			sanity = min(max_sanity, sanity + 35.0)
			toast_requested.emit("Pó de Elfo aplicado! Vida restaurada.", Color(0.55, 0.90, 0.96))
		else:
			hp = min(max_hp, hp + 55.0)
			sanity = min(max_sanity, sanity + 20.0)
			toast_requested.emit("Elixir bebido (+55 HP, +20 Sanidade).", Color(0.55, 0.92, 0.62))
	else:
		# Re-roll randomized attributes on purchase so every piece is unique!
		var bought: Dictionary = item.duplicate(true)
		bought["uid"] = _next_item_uid
		_next_item_uid += 1
		inventory.append(bought)
		# Restock merchant with a fresh randomized roll
		list[index] = roll_gear(
			String(item.get("name")),
			String(item.get("slot")),
			maxi(0, int(item.get("atk", 0))),
			maxi(0, int(item.get("def", 0))),
			price,
			String(item.get("icon")),
			String(item.get("desc"))
		)
		toast_requested.emit("Comprou %s (%s)!" % [String(bought["name"]), String(bought["rarity"]).to_upper()], Color(0.95, 0.80, 0.45))

	stats_changed.emit()
	inventory_changed.emit()
	save_game()
	return true

func equip_item(uid: int) -> void:
	for i in range(inventory.size()):
		if int(inventory[i].get("uid", -1)) == uid:
			var item := inventory[i]
			var slot := String(item.get("slot", "weapon"))
			var prev = equipped.get(slot)
			inventory.remove_at(i)
			if prev != null:
				inventory.append(prev)
			equipped[slot] = item
			toast_requested.emit("Equipado: %s" % String(item.get("name")), Color(0.95, 0.82, 0.48))
			stats_changed.emit()
			inventory_changed.emit()
			save_game()
			return

func sell_item(uid: int) -> void:
	for i in range(inventory.size()):
		if int(inventory[i].get("uid", -1)) == uid:
			var item := inventory[i]
			var payout := get_sell_price(item)
			inventory.remove_at(i)
			gold += payout
			toast_requested.emit("Vendeu %s por +%d ouro (60%%)." % [String(item.get("name")), payout], Color(0.96, 0.80, 0.35))
			stats_changed.emit()
			inventory_changed.emit()
			save_game()
			return

func restore_sanity_at_casca() -> void:
	sanity = max_sanity
	hp = min(max_hp, hp + 30.0)
	toast_requested.emit("Presença de Casca acalmou a Fera Interior (Sanidade 100%).", Color(0.62, 0.86, 0.96))
	stats_changed.emit()
	save_game()

## Damage left after armour: 16 DEF blocks ~32%, 40 DEF ~55%.
func mitigate(amount: int) -> float:
	return maxf(1.0, float(amount) * 100.0 / (100.0 + 3.0 * float(get_total_defense())))

func dungeons_cleared() -> int:
	var n := 0
	for id: String in cleared:
		if StageDb.is_dungeon(id):
			n += 1
	return n

func can_enter(id: String) -> bool:
	if not discovered.has(id):
		return false
	return id != StageDb.FINAL or dungeons_cleared() >= StageDb.FINAL_DUNGEONS_REQUIRED

func mark_cleared(id: String) -> void:
	cleared[id] = true
	for n in StageDb.neighbours(id):
		discovered[n] = true

## Gear dropped in Midland, scaled by stage tier. guaranteed = never "comum".
func roll_stage_loot(tier: int, guaranteed: bool) -> Dictionary:
	var t := float(maxi(1, tier))
	var table: Array[Array] = [
		["Lâmina de Mercenário", "weapon", 18.0 + 5.5 * t, 0.0, 70.0 + 45.0 * t, "espada_ferro", "Arrancada das mãos de quem não precisava mais dela."],
		["Matadora Temperada em Sangue", "weapon", 22.0 + 5.5 * t, 1.0, 90.0 + 50.0 * t, "matadora_dragoes", "O aço aprendeu a cortar o que não é deste mundo."],
		["Couraça de Midland", "armor", 1.0, 8.0 + 3.2 * t, 70.0 + 40.0 * t, "icon_capa_rasgada", "Ainda traz o brasão raspado do antigo dono."],
		["Braço de Ferro Rúnico", "armor", 2.0 + t, 6.0 + 2.6 * t, 70.0 + 40.0 * t, "braco_ferro", "Runas élficas gravadas sob a ferrugem."],
		["Balista de Estilhas", "ranged", 9.0 + 3.2 * t, 0.0, 60.0 + 38.0 * t, "balista_estilhas", "Rickert vai querer ver isto."],
		["Canhão de Fogo Negro", "ranged", 11.0 + 3.4 * t, 0.0, 70.0 + 42.0 * t, "canhao_fogo_negro", "A pólvora queima sem fazer luz."],
	]
	var pick: Array = table[randi() % table.size()]
	var item := {}
	for attempt in 12:
		item = roll_gear(String(pick[0]), String(pick[1]), int(pick[2]), int(pick[3]), int(pick[4]), "res://assets/icons/%s.png" % pick[5], String(pick[6]))
		if not guaranteed or String(item["rarity"]) != "comum":
			break
	inventory.append(item)
	inventory_changed.emit()
	save_game()
	return item

func add_gold(amount: int) -> void:
	gold += amount
	stats_changed.emit()
	save_game()

func add_fury(amount: float) -> void:
	fury = clampf(fury + amount, 0.0, max_fury)
	stats_changed.emit()

# ------------------------------------------------------------------ QUESTS & LORE

func get_current_act() -> int:
	for idx in range(QuestDb.MAIN_ORDER.size()):
		if not completed_quests.has(QuestDb.MAIN_ORDER[idx]):
			return idx + 1
	return 7

func is_quest_available(quest_id: String) -> bool:
	var q := QuestDb.get_quest(quest_id)
	if q.is_empty():
		return false
	if completed_quests.has(quest_id) or active_quests.has(quest_id):
		return false
	for req: String in q.get("prereq", []):
		if not completed_quests.has(req):
			return false
	return true

func get_objective_progress(quest_id: String, obj: Dictionary) -> int:
	var typ := String(obj.get("type", ""))
	var target := String(obj.get("target", ""))
	var need := int(obj.get("count", 1))
	match typ:
		"clear_stage":
			return 1 if cleared.has(target) else 0
		"clear_dungeons":
			return mini(dungeons_cleared(), need)
		"kill_any", "kill_enemy", "talk_npc":
			var prog: Dictionary = quest_progress.get(quest_id, {})
			return mini(int(prog.get(String(obj.get("id", "")), 0)), need)
	return 0

func is_objective_done(quest_id: String, obj: Dictionary) -> bool:
	return get_objective_progress(quest_id, obj) >= int(obj.get("count", 1))

func is_quest_ready(quest_id: String) -> bool:
	if not active_quests.has(quest_id):
		return false
	var q := QuestDb.get_quest(quest_id)
	if q.is_empty():
		return false
	for obj: Dictionary in q.get("objectives", []):
		if not is_objective_done(quest_id, obj):
			return false
	return true

func accept_quest(quest_id: String) -> bool:
	if not is_quest_available(quest_id):
		return false
	var q := QuestDb.get_quest(quest_id)
	active_quests.append(quest_id)
	if not quest_progress.has(quest_id):
		quest_progress[quest_id] = {}
	if tracked_quest_id == "" or String(q.get("kind", "")) == "main":
		tracked_quest_id = quest_id
	if is_quest_ready(quest_id):
		toast_requested.emit("Missão aceita e pronta para entregar: %s!" % String(q["title"]), Color(0.56, 0.92, 0.64))
	else:
		toast_requested.emit("Nova Missão: %s" % String(q["title"]), Color(0.96, 0.84, 0.48))
	quests_changed.emit()
	save_game()
	return true

func set_tracked_quest(quest_id: String) -> void:
	if quest_id == "" or active_quests.has(quest_id):
		tracked_quest_id = quest_id
		quests_changed.emit()
		save_game()

func claim_quest(quest_id: String) -> bool:
	if not is_quest_ready(quest_id):
		return false
	var q := QuestDb.get_quest(quest_id)
	active_quests.erase(quest_id)
	completed_quests[quest_id] = true
	quest_progress.erase(quest_id)

	var rew: Dictionary = q.get("rewards", {})
	var g_pay := int(rew.get("gold", 0))
	if g_pay > 0:
		gold += g_pay
	var c_ammo := int(rew.get("cannon_ammo", 0))
	if c_ammo > 0:
		cannon_ammo += c_ammo
	var x_ammo := int(rew.get("crossbow_ammo", 0))
	if x_ammo > 0:
		crossbow_ammo += x_ammo
	if bool(rew.get("full_restore", false)):
		hp = max_hp
		stamina = max_stamina
		sanity = max_sanity

	var gear_spec = rew.get("gear", null)
	var gear_name := ""
	if gear_spec is Dictionary and not gear_spec.is_empty():
		var item := _create_gear_item(
			String(gear_spec["name"]),
			String(gear_spec["slot"]),
			String(gear_spec["rarity"]),
			int(gear_spec.get("atk", 0)),
			int(gear_spec.get("def", 0)),
			int(gear_spec.get("crit", 0)),
			int(gear_spec.get("price", 150)),
			String(gear_spec.get("icon", "")),
			String(gear_spec.get("desc", ""))
		)
		inventory.append(item)
		gear_name = String(item["name"])

	for lid: String in rew.get("lore", []):
		unlock_lore(lid, false)

	if tracked_quest_id == quest_id:
		tracked_quest_id = _pick_default_tracked_quest()

	var msg := "Missão concluída: %s!" % String(q["title"])
	if g_pay > 0:
		msg += " (+%dg" % g_pay
		if gear_name != "":
			msg += ", %s" % gear_name
		msg += ")"
	toast_requested.emit(msg, Color(0.62, 0.94, 0.64))

	stats_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()

	var trigger_epilogue := bool(rew.get("unlocks_epilogue", false)) and not epilogue_seen
	if trigger_epilogue:
		epilogue_seen = true
	save_game()
	if trigger_epilogue:
		epilogue_requested.emit()
	return true

func _pick_default_tracked_quest() -> String:
	for qid in active_quests:
		if String(QuestDb.get_quest(qid).get("kind", "")) == "main":
			return qid
	return active_quests[0] if not active_quests.is_empty() else ""

func get_npc_quests(npc_id: String) -> Dictionary:
	var ready_list: Array[String] = []
	var avail_list: Array[String] = []
	var prog_list: Array[String] = []
	for qid in QuestDb.all_ids():
		var q := QuestDb.get_quest(qid)
		if active_quests.has(qid):
			if is_quest_ready(qid) and String(q.get("turn_in", "")) == npc_id:
				ready_list.append(qid)
			elif String(q.get("giver", "")) == npc_id or String(q.get("turn_in", "")) == npc_id:
				prog_list.append(qid)
		elif is_quest_available(qid) and String(q.get("giver", "")) == npc_id:
			avail_list.append(qid)
	return {"ready": ready_list, "available": avail_list, "in_progress": prog_list}

func get_npc_marker(npc_id: String) -> String:
	var q := get_npc_quests(npc_id)
	if not (q["ready"] as Array).is_empty():
		return "[?]"
	if not (q["available"] as Array).is_empty():
		return "[!]"
	return ""

func get_next_available_main_quest() -> Dictionary:
	for qid in QuestDb.MAIN_ORDER:
		if is_quest_available(qid):
			return QuestDb.get_quest(qid)
	return {}

func get_stage_quest_titles(stage_id: String) -> Array[String]:
	var out: Array[String] = []
	for qid in active_quests:
		var q := QuestDb.get_quest(qid)
		var matched := false
		for obj: Dictionary in q.get("objectives", []):
			if is_objective_done(qid, obj):
				continue
			var typ := String(obj.get("type", ""))
			if typ == "clear_stage" and String(obj.get("target", "")) == stage_id:
				matched = true
			elif typ == "clear_dungeons" and StageDb.is_dungeon(stage_id) and stage_id != StageDb.FINAL and not cleared.has(stage_id) and discovered.has(stage_id):
				matched = true
			elif String(obj.get("stage_hint", "")) == stage_id:
				matched = true
		if matched and not out.has(String(q["title"])):
			out.append(String(q["title"]))
	return out

func has_journal_notification() -> bool:
	if not unread_lore.is_empty():
		return true
	for qid in active_quests:
		if is_quest_ready(qid):
			return true
	return false

func record_kill(enemy_id: String) -> void:
	kill_counts[enemy_id] = int(kill_counts.get(enemy_id, 0)) + 1
	unlock_lore(LoreDb.mob_entry_id(enemy_id), false)
	if APOSTLE_IDS.has(enemy_id):
		unlock_lore("cronica_apostolos", false)

	var changed := false
	for qid in active_quests:
		var was_ready := is_quest_ready(qid)
		var q := QuestDb.get_quest(qid)
		var prog: Dictionary = quest_progress.get(qid, {})
		var q_updated := false
		for obj: Dictionary in q.get("objectives", []):
			var typ := String(obj.get("type", ""))
			var oid := String(obj.get("id", ""))
			var need := int(obj.get("count", 1))
			if typ == "kill_any" or (typ == "kill_enemy" and String(obj.get("target", "")) == enemy_id):
				var cur := int(prog.get(oid, 0))
				if cur < need:
					prog[oid] = cur + 1
					q_updated = true
		if q_updated:
			quest_progress[qid] = prog
			changed = true
			if not was_ready and is_quest_ready(qid):
				_notify_quest_ready(q)
	if changed:
		quests_changed.emit()
	save_game()

func record_stage_visit(stage_id: String) -> void:
	visited[stage_id] = true
	unlock_lore(LoreDb.region_entry_id(stage_id), false)
	save_game()

func record_stage_clear(stage_id: String) -> void:
	var ready_before: Dictionary = {}
	for qid in active_quests:
		ready_before[qid] = is_quest_ready(qid)
	mark_cleared(stage_id)
	for qid in active_quests:
		if not bool(ready_before.get(qid, false)) and is_quest_ready(qid):
			_notify_quest_ready(QuestDb.get_quest(qid))
	quests_changed.emit()
	save_game()

func record_npc_talk(npc_id: String) -> void:
	var changed := unlock_lore(LoreDb.npc_entry_id(npc_id), false)
	if npc_id == "casca":
		changed = unlock_lore("cronica_caverna_elfos", false) or changed
	if changed:
		save_game()

func _notify_quest_ready(q: Dictionary) -> void:
	var turn_in_name := QuestDb.npc_display_name(String(q.get("turn_in", "")))
	toast_requested.emit("Missão pronta: %s — volte a %s!" % [String(q["title"]), turn_in_name], Color(0.58, 0.95, 0.66))

func unlock_lore(entry_id: String, silent: bool = false) -> bool:
	if not LoreDb.CODEX.has(entry_id) or unlocked_lore.has(entry_id):
		return false
	unlocked_lore[entry_id] = true
	if not silent:
		unread_lore[entry_id] = true
		var entry := LoreDb.get_entry(entry_id)
		toast_requested.emit("Novo Códice: %s  [L]" % String(entry.get("title", entry_id)), Color(0.76, 0.86, 0.98))
		lore_unlocked.emit(entry_id)
		quests_changed.emit()
	return true

func mark_lore_read(entry_id: String) -> void:
	if unread_lore.has(entry_id):
		unread_lore.erase(entry_id)
		quests_changed.emit()
		save_game()

func total_lore_unlocked() -> int:
	return unlocked_lore.size()

# ------------------------------------------------------------------ AUTO-SAVE (JSON)

func save_game() -> bool:
	if save_disabled:
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	var payload := {
		"version": SAVE_VERSION,
		"hp": hp,
		"max_hp": max_hp,
		"stamina": stamina,
		"sanity": sanity,
		"fury": fury,
		"gold": gold,
		"cannon_ammo": cannon_ammo,
		"crossbow_ammo": crossbow_ammo,
		"discovered": discovered,
		"visited": visited,
		"cleared": cleared,
		"equipped": equipped,
		"inventory": inventory,
		"next_item_uid": _next_item_uid,
		"active_quests": active_quests,
		"completed_quests": completed_quests,
		"tracked_quest_id": tracked_quest_id,
		"quest_progress": quest_progress,
		"unlocked_lore": unlocked_lore,
		"unread_lore": unread_lore,
		"kill_counts": kill_counts,
		"seen_whispers": seen_whispers,
		"seen_boss_intros": seen_boss_intros,
		"prologue_seen": prologue_seen,
		"epilogue_seen": epilogue_seen,
	}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true

func load_game() -> bool:
	if save_disabled or not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return false

	hp = clampf(float(data.get("hp", 120.0)), 1.0, float(data.get("max_hp", 120.0)))
	max_hp = float(data.get("max_hp", 120.0))
	stamina = float(data.get("stamina", 100.0))
	sanity = clampf(float(data.get("sanity", 100.0)), 0.0, max_sanity)
	fury = clampf(float(data.get("fury", 35.0)), 0.0, max_fury)
	gold = int(data.get("gold", 180))
	cannon_ammo = int(data.get("cannon_ammo", 6))
	crossbow_ammo = int(data.get("crossbow_ammo", 24))
	_next_item_uid = maxi(1, int(data.get("next_item_uid", 20)))

	if data.get("discovered") is Dictionary:
		discovered = (data["discovered"] as Dictionary).duplicate(true)
	discovered[StageDb.HOME] = true
	for n in StageDb.neighbours(StageDb.HOME):
		discovered[n] = true
	if data.get("visited") is Dictionary:
		visited = (data["visited"] as Dictionary).duplicate(true)
	visited[StageDb.HOME] = true
	if data.get("cleared") is Dictionary:
		cleared = (data["cleared"] as Dictionary).duplicate(true)

	if data.get("equipped") is Dictionary:
		var eq_in: Dictionary = data["equipped"]
		for slot in ["weapon", "armor", "ranged"]:
			var piece = eq_in.get(slot, null)
			if piece is Dictionary and not piece.is_empty():
				equipped[slot] = _normalize_item(piece)
	if data.get("inventory") is Array:
		inventory.clear()
		for raw_it in data["inventory"]:
			if raw_it is Dictionary:
				inventory.append(_normalize_item(raw_it))

	active_quests.clear()
	if data.get("active_quests") is Array:
		for qid in data["active_quests"]:
			var s := String(qid)
			if QuestDb.QUESTS.has(s) and not active_quests.has(s):
				active_quests.append(s)
	if data.get("completed_quests") is Dictionary:
		completed_quests = (data["completed_quests"] as Dictionary).duplicate(true)
	tracked_quest_id = String(data.get("tracked_quest_id", ""))
	if tracked_quest_id != "" and not active_quests.has(tracked_quest_id):
		tracked_quest_id = _pick_default_tracked_quest()
	if data.get("quest_progress") is Dictionary:
		quest_progress = (data["quest_progress"] as Dictionary).duplicate(true)
	if data.get("unlocked_lore") is Dictionary:
		unlocked_lore = (data["unlocked_lore"] as Dictionary).duplicate(true)
	for lid in STARTING_LORE:
		unlocked_lore[lid] = true
	if data.get("unread_lore") is Dictionary:
		unread_lore = (data["unread_lore"] as Dictionary).duplicate(true)
	if data.get("kill_counts") is Dictionary:
		kill_counts = (data["kill_counts"] as Dictionary).duplicate(true)
	if data.get("seen_whispers") is Dictionary:
		seen_whispers = (data["seen_whispers"] as Dictionary).duplicate(true)
	if data.get("seen_boss_intros") is Dictionary:
		seen_boss_intros = (data["seen_boss_intros"] as Dictionary).duplicate(true)
	prologue_seen = bool(data.get("prologue_seen", false))
	epilogue_seen = bool(data.get("epilogue_seen", false))
	return true

func _normalize_item(raw: Dictionary) -> Dictionary:
	return {
		"uid": int(raw.get("uid", _next_item_uid)),
		"kind": String(raw.get("kind", "gear")),
		"name": String(raw.get("name", "Equipamento")),
		"slot": String(raw.get("slot", "weapon")),
		"rarity": String(raw.get("rarity", "comum")),
		"atk": int(raw.get("atk", 0)),
		"def": int(raw.get("def", 0)),
		"crit": int(raw.get("crit", 0)),
		"price": int(raw.get("price", 50)),
		"icon": String(raw.get("icon", "")),
		"desc": String(raw.get("desc", "")),
	}

func reset_progress() -> void:
	if not save_disabled and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_init_fresh_defaults()
	loaded_from_save = false
	stats_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()
