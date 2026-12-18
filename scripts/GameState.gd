extends Node
class_name GameStateData

signal stats_changed
signal inventory_changed
signal toast_requested(message: String, color: Color)

const SELL_RATE: float = 0.60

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

# Equipment & Inventory with randomized stats
var equipped: Dictionary = {
	"weapon": null,
	"armor": null,
	"ranged": null,
}
var inventory: Array[Dictionary] = []
var shops: Dictionary = {}
var _next_item_uid: int = 1

func _ready() -> void:
	_init_starting_gear()
	_init_shops()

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
			return

func restore_sanity_at_casca() -> void:
	sanity = max_sanity
	hp = min(max_hp, hp + 30.0)
	toast_requested.emit("Presença de Casca acalmou a Fera Interior (Sanidade 100%).", Color(0.62, 0.86, 0.96))
	stats_changed.emit()

func add_gold(amount: int) -> void:
	gold += amount
	stats_changed.emit()

func add_fury(amount: float) -> void:
	fury = clampf(fury + amount, 0.0, max_fury)
	stats_changed.emit()
