class_name StageDb
extends RefCounted

## Every location of assets/map/midland_world_map.jpg: place on the map, roads, biome, mobs and boss.

const HOME := "casa_ferreiro"
const FINAL := "vale_apostolos"
## Dungeons that must be conquered before the Valley of the Apostles opens.
const FINAL_DUNGEONS_REQUIRED := 3

## Roads drawn on the map.
const ROADS: Array = [
	["casa_ferreiro", "vale_cavernas"], ["casa_ferreiro", "cemiterio_espadas"], ["casa_ferreiro", "ruinas_templo"],
	["cemiterio_espadas", "campos_batalha"], ["cemiterio_espadas", "arvore_espiral"], ["cemiterio_espadas", "bosque_bruxas"],
	["campos_batalha", "arvore_espiral"], ["campos_batalha", "mina_ferro"],
	["mina_ferro", "lago_sangue"], ["arvore_espiral", "lago_sangue"], ["arvore_espiral", "forte_mercenarios"],
	["lago_sangue", "montanhas_vento"], ["lago_sangue", "torre_condenacao"], ["torre_condenacao", "castelo_windham"],
	["forte_mercenarios", "castelo_windham"], ["forte_mercenarios", "aldeia_destruida"],
	["aldeia_destruida", "bosque_bruxas"], ["aldeia_destruida", "porto_vritanis"],
	["bosque_bruxas", "pantano_sombras"], ["ruinas_templo", "pantano_sombras"],
	["pantano_sombras", "praia_eclipse"], ["porto_vritanis", "praia_eclipse"],
	["pantano_sombras", "vale_apostolos"], ["praia_eclipse", "vale_apostolos"],
]

const STAGES: Dictionary = {
	"casa_ferreiro": {
		"name": "Casa do Ferreiro", "kind": "seguro", "tier": 0, "pin": Vector2(0.135, 0.810),
		"lore": "O vale de Godo, antiga terra das fadas. Nenhum apóstolo cruza estas águas.",
	},
	"cemiterio_espadas": {
		"name": "Cemitério de Espadas", "kind": "aberta", "tier": 1, "pin": Vector2(0.380, 0.615),
		"lore": "A colina onde as lâminas do Bando do Falcão marcam túmulos sem corpo.",
		"ground": "grama_vale", "ground_tint": Color(0.58, 0.56, 0.46), "patch": "terra_trilha", "patch_tint": Color(0.62, 0.55, 0.48),
		"path": "terra_trilha", "border": "penhasco",
		"ambient": Color(0.34, 0.35, 0.40), "fog": Color(0.24, 0.25, 0.28), "fog_density": 0.011, "sun": Color(0.94, 0.82, 0.68), "sun_energy": 0.92,
		"weather": "cinzas",
		"mobs": {"zumbi": 6, "cao": 3}, "count": 9, "elite": "cavaleiro",
	},
	"vale_cavernas": {
		"name": "Vale das Cavernas", "kind": "dungeon", "tier": 2, "pin": Vector2(0.185, 0.695),
		"lore": "Galerias naturais sob as montanhas. Algo com escamas fez ninho no fundo.",
		"ground": "rocha_caverna", "ground_tint": Color(1.02, 0.98, 0.96), "patch": "terra_trilha", "patch_tint": Color(0.56, 0.52, 0.48),
		"wall": "rocha_caverna", "wall_tint": Color(0.94, 0.92, 0.94), "theme": "caverna",
		"ambient": Color(0.38, 0.43, 0.56), "fog": Color(0.09, 0.11, 0.17), "fog_density": 0.013, "sun": Color(0.62, 0.72, 0.96), "sun_energy": 0.78,
		"torch": Color(1.0, 0.64, 0.30), "weather": "poeira",
		"mobs": {"cao": 4, "gargula": 3, "zumbi": 2}, "elite": "gargula", "boss": "serpente",
	},
	"ruinas_templo": {
		"name": "Ruínas do Templo Antigo", "kind": "dungeon", "tier": 2, "pin": Vector2(0.395, 0.865),
		"lore": "Mármore tomado pelo musgo. Um cavaleiro de ossos testa quem carrega a Marca.",
		"ground": "marmore_templo", "ground_tint": Color(0.78, 0.78, 0.74), "patch": "musgo_bosque", "patch_tint": Color(0.84, 0.88, 0.74),
		"wall": "marmore_templo", "wall_tint": Color(0.66, 0.68, 0.65), "theme": "templo",
		"ambient": Color(0.34, 0.40, 0.43), "fog": Color(0.16, 0.21, 0.22), "fog_density": 0.013, "sun": Color(0.80, 0.90, 0.84), "sun_energy": 0.80,
		"torch": Color(0.52, 0.92, 0.74), "weather": "vagalumes",
		"mobs": {"zumbi": 4, "gargula": 4}, "elite": "gargula", "boss": "cranio",
	},
	"campos_batalha": {
		"name": "Campos de Batalha", "kind": "aberta", "tier": 2, "pin": Vector2(0.285, 0.515),
		"lore": "Cem anos de guerra entre Midland e Chuder. Os mortos ainda cumprem ordens.",
		"ground": "cinzas_batalha", "ground_tint": Color(1.02, 0.96, 0.88), "patch": "sangue_seco", "patch_tint": Color(0.84, 0.76, 0.70),
		"path": "terra_trilha", "border": "ruina",
		"ambient": Color(0.38, 0.34, 0.32), "fog": Color(0.30, 0.24, 0.19), "fog_density": 0.012, "sun": Color(0.98, 0.74, 0.50), "sun_energy": 0.95,
		"weather": "brasas",
		"mobs": {"zumbi": 6, "cavaleiro": 2, "cao": 2}, "count": 12, "elite": "centauro",
	},
	"arvore_espiral": {
		"name": "Árvore Espiral do Mundo", "kind": "aberta", "tier": 3, "pin": Vector2(0.425, 0.435),
		"lore": "Encruzilhada de Midland: suas raízes tocam o plano astral e todas as estradas.",
		"ground": "grama_vale", "ground_tint": Color(0.62, 0.58, 0.50), "patch": "cinzas_batalha", "patch_tint": Color(0.76, 0.64, 0.62),
		"path": "terra_trilha", "border": "floresta",
		"ambient": Color(0.36, 0.33, 0.42), "fog": Color(0.24, 0.18, 0.24), "fog_density": 0.012, "sun": Color(0.92, 0.72, 0.66), "sun_energy": 0.86,
		"weather": "brasas",
		"mobs": {"gargula": 4, "bruxa": 2, "zumbi": 4}, "count": 12, "elite": "serpente",
	},
	"mina_ferro": {
		"name": "Mina de Ferro Abandonada", "kind": "dungeon", "tier": 3, "pin": Vector2(0.125, 0.365),
		"lore": "Os trilhos ainda rangem à noite. Os mineiros nunca saíram.",
		"ground": "rocha_caverna", "ground_tint": Color(0.95, 0.88, 0.80), "patch": "tabuas_madeira", "patch_tint": Color(0.84, 0.78, 0.72),
		"wall": "rocha_caverna", "wall_tint": Color(0.86, 0.78, 0.72), "theme": "mina",
		"ambient": Color(0.36, 0.32, 0.30), "fog": Color(0.11, 0.09, 0.08), "fog_density": 0.013, "sun": Color(0.90, 0.74, 0.58), "sun_energy": 0.72,
		"torch": Color(1.0, 0.68, 0.34), "weather": "poeira",
		"mobs": {"zumbi": 6, "cao_osso": 3, "gargula": 1}, "elite": "executor", "boss": "executor",
	},
	"lago_sangue": {
		"name": "Lago de Sangue", "kind": "aberta", "tier": 3, "pin": Vector2(0.365, 0.295),
		"lore": "O que restou de um exército inteiro, represado entre as montanhas.",
		"ground": "sangue_seco", "ground_tint": Color(0.94, 0.88, 0.86), "patch": "cinzas_batalha", "patch_tint": Color(0.76, 0.68, 0.66),
		"path": "terra_trilha", "border": "penhasco",
		"ambient": Color(0.38, 0.29, 0.32), "fog": Color(0.28, 0.13, 0.14), "fog_density": 0.014, "sun": Color(0.94, 0.64, 0.58), "sun_energy": 0.86,
		"weather": "nevoa",
		"mobs": {"cao": 5, "zumbi": 4, "gargula": 2}, "count": 12, "elite": "conde",
	},
	"bosque_bruxas": {
		"name": "Bosque das Bruxas", "kind": "aberta", "tier": 3, "pin": Vector2(0.565, 0.505),
		"lore": "Lanternas violetas flutuam entre as copas. Quem as segue não volta igual.",
		"ground": "musgo_bosque", "ground_tint": Color(1.02, 1.05, 1.00), "patch": "prado_fadas", "patch_tint": Color(0.50, 0.60, 0.52),
		"path": "terra_trilha", "border": "floresta",
		"ambient": Color(0.30, 0.34, 0.44), "fog": Color(0.14, 0.15, 0.25), "fog_density": 0.015, "sun": Color(0.66, 0.74, 0.96), "sun_energy": 0.74,
		"weather": "vagalumes",
		"mobs": {"bruxa": 4, "cao": 4, "cao_osso": 2}, "count": 11, "elite": "bruxa",
	},
	"pantano_sombras": {
		"name": "Pântano das Sombras", "kind": "aberta", "tier": 3, "pin": Vector2(0.555, 0.765),
		"lore": "A água prende as pernas. As sombras esperam que você pare.",
		"ground": "lodo_pantano", "ground_tint": Color(1.08, 1.10, 1.00), "patch": "musgo_bosque", "patch_tint": Color(0.76, 0.82, 0.68),
		"path": "terra_trilha", "border": "floresta",
		"ambient": Color(0.30, 0.36, 0.33), "fog": Color(0.15, 0.21, 0.17), "fog_density": 0.018, "sun": Color(0.72, 0.84, 0.72), "sun_energy": 0.68,
		"weather": "nevoa",
		"mobs": {"zumbi": 5, "cao_osso": 3, "bruxa": 1}, "count": 11, "elite": "serpente",
	},
	"forte_mercenarios": {
		"name": "Forte dos Mercenários", "kind": "aberta", "tier": 4, "pin": Vector2(0.570, 0.355),
		"lore": "Paliçada de desertores. Eles cobram pedágio em ouro ou em cabeças.",
		"ground": "terra_trilha", "ground_tint": Color(0.80, 0.74, 0.66), "patch": "grama_vale", "patch_tint": Color(0.74, 0.76, 0.60),
		"path": "pedras_castelo", "border": "palicada",
		"ambient": Color(0.36, 0.37, 0.42), "fog": Color(0.26, 0.26, 0.28), "fog_density": 0.010, "sun": Color(0.98, 0.86, 0.70), "sun_energy": 0.96,
		"weather": "poeira",
		"mobs": {"cacador": 4, "cavaleiro": 4, "cao": 2}, "count": 12, "elite": "esgrimista",
	},
	"aldeia_destruida": {
		"name": "Aldeia Destruída", "kind": "aberta", "tier": 4, "pin": Vector2(0.680, 0.505),
		"lore": "A Santa Sé passou por aqui ao amanhecer. O fogo ainda não percebeu que acabou.",
		"ground": "cinzas_batalha", "ground_tint": Color(0.96, 0.88, 0.80), "patch": "terra_trilha", "patch_tint": Color(0.68, 0.58, 0.50),
		"path": "pedras_castelo", "border": "floresta",
		"ambient": Color(0.36, 0.29, 0.28), "fog": Color(0.30, 0.18, 0.12), "fog_density": 0.014, "sun": Color(1.0, 0.66, 0.44), "sun_energy": 0.80,
		"weather": "brasas",
		"mobs": {"inquisidor": 3, "zumbi": 5, "cao": 3}, "count": 13, "elite": "inquisidor",
	},
	"montanhas_vento": {
		"name": "Montanhas do Vento", "kind": "aberta", "tier": 4, "pin": Vector2(0.195, 0.215),
		"lore": "O vento empurra os vivos para o abismo e conserva os mortos no gelo.",
		"ground": "neve", "ground_tint": Color(0.84, 0.88, 0.94), "patch": "gelo", "patch_tint": Color(0.86, 0.91, 0.96),
		"path": "pedras_castelo", "border": "nevado",
		"ambient": Color(0.42, 0.50, 0.62), "fog": Color(0.40, 0.48, 0.58), "fog_density": 0.015, "sun": Color(0.82, 0.90, 1.0), "sun_energy": 0.82,
		"weather": "neve", "wind": Vector3(-1.5, 0.0, 0.35),
		"mobs": {"cao_osso": 6, "gargula": 4, "zumbi": 2}, "count": 12, "elite": "centauro",
	},
	"torre_condenacao": {
		"name": "Torre da Condenação", "kind": "dungeon", "tier": 5, "pin": Vector2(0.497, 0.185),
		"lore": "Cada andar guarda uma confissão arrancada. O Grão-Inquisidor espera no topo.",
		"ground": "piso_masmorra", "ground_tint": Color(1.08, 1.02, 1.12), "patch": "sangue_seco", "patch_tint": Color(0.82, 0.72, 0.74),
		"wall": "tijolo_torre", "wall_tint": Color(1.18, 1.12, 1.24), "theme": "torre",
		"ambient": Color(0.40, 0.36, 0.48), "fog": Color(0.11, 0.09, 0.16), "fog_density": 0.013, "sun": Color(0.76, 0.68, 0.92), "sun_energy": 0.62,
		"torch": Color(0.74, 0.46, 1.0), "weather": "cinzas",
		"mobs": {"inquisidor": 4, "bruxa": 2, "gargula": 3}, "elite": "inquisidor", "boss": "grao_inquisidor",
	},
	"castelo_windham": {
		"name": "Castelo de Windham", "kind": "dungeon", "tier": 5, "pin": Vector2(0.710, 0.265),
		"lore": "A capital caiu em uma noite. O Conde fez do salão real o seu estômago.",
		"ground": "pedras_castelo", "ground_tint": Color(0.82, 0.82, 0.88), "patch": "tapete_real", "patch_tint": Color(0.98, 0.92, 0.92),
		"wall": "pedras_castelo", "wall_tint": Color(0.62, 0.64, 0.72), "theme": "castelo",
		"ambient": Color(0.34, 0.36, 0.46), "fog": Color(0.12, 0.14, 0.21), "fog_density": 0.013, "sun": Color(0.70, 0.78, 0.98), "sun_energy": 0.66,
		"torch": Color(1.0, 0.66, 0.32), "weather": "poeira",
		"mobs": {"cavaleiro": 5, "cacador": 2, "gargula": 2}, "elite": "executor", "boss": "conde",
	},
	"porto_vritanis": {
		"name": "Porto de Vritanis", "kind": "aberta", "tier": 5, "pin": Vector2(0.830, 0.520),
		"lore": "Cais partidos e navios que não zarpam. Algo rasteja sob a linha da maré.",
		"ground": "areia_costa", "ground_tint": Color(0.76, 0.76, 0.75), "patch": "pedras_castelo", "patch_tint": Color(0.72, 0.75, 0.78),
		"path": "pedras_castelo", "border": "mar",
		"ambient": Color(0.35, 0.43, 0.50), "fog": Color(0.24, 0.32, 0.38), "fog_density": 0.014, "sun": Color(0.82, 0.90, 0.96), "sun_energy": 0.86,
		"weather": "chuva",
		"mobs": {"cacador": 3, "cavaleiro": 3, "serpente": 1, "zumbi": 4}, "count": 13, "elite": "serpente",
	},
	"praia_eclipse": {
		"name": "Praia do Eclipse", "kind": "dungeon", "tier": 6, "pin": Vector2(0.805, 0.690),
		"lore": "Areia negra, maré vermelha. A Marca nunca para de sangrar aqui.",
		"ground": "areia_negra", "ground_tint": Color(0.82, 0.74, 0.78), "patch": "chao_eclipse", "patch_tint": Color(0.78, 0.58, 0.62),
		"wall": "areia_negra", "wall_tint": Color(0.76, 0.68, 0.72), "theme": "eclipse",
		"ambient": Color(0.36, 0.22, 0.26), "fog": Color(0.24, 0.06, 0.08), "fog_density": 0.014, "sun": Color(0.95, 0.48, 0.42), "sun_energy": 0.76,
		"torch": Color(1.0, 0.22, 0.20), "weather": "brasas",
		"mobs": {"gargula": 4, "serpente": 1, "zumbi": 3, "cao": 3}, "elite": "centauro", "boss": "tita",
	},
	"vale_apostolos": {
		"name": "Vale dos Apóstolos", "kind": "dungeon", "tier": 7, "pin": Vector2(0.750, 0.875),
		"lore": "Onde a terra sangra lava. O Apóstolo da Noite ergue aqui o próximo Eclipse.",
		"ground": "carne_apostolo", "ground_tint": Color(0.96, 0.88, 0.88), "patch": "cinzas_batalha", "patch_tint": Color(0.66, 0.52, 0.50),
		"wall": "carne_apostolo", "wall_tint": Color(0.88, 0.76, 0.76), "theme": "apostolos",
		"ambient": Color(0.38, 0.23, 0.24), "fog": Color(0.22, 0.07, 0.06), "fog_density": 0.014, "sun": Color(0.98, 0.54, 0.38), "sun_energy": 0.72,
		"torch": Color(1.0, 0.38, 0.14), "weather": "brasas",
		"mobs": {"gargula": 3, "executor": 1, "serpente": 1, "cao": 3, "bruxa": 1}, "elite": "centauro", "boss": "noite",
	},
}

static func get_stage(id: String) -> Dictionary:
	return STAGES.get(id, {})

static func stage_name(id: String) -> String:
	return String(get_stage(id).get("name", id))

static func is_dungeon(id: String) -> bool:
	return String(get_stage(id).get("kind", "")) == "dungeon"

static func neighbours(id: String) -> Array[String]:
	var out: Array[String] = []
	for road: Array in ROADS:
		if road[0] == id:
			out.append(road[1])
		elif road[1] == id:
			out.append(road[0])
	return out

static func kind_label(id: String) -> String:
	match String(get_stage(id).get("kind", "")):
		"dungeon":
			return "DUNGEON"
		"seguro":
			return "ZONA SEGURA"
	return "ÁREA ABERTA"

static func pick_mob(id: String, rng: RandomNumberGenerator) -> String:
	var mobs: Dictionary = get_stage(id)["mobs"]
	var total := 0
	for k: String in mobs:
		total += int(mobs[k])
	var r := rng.randi_range(1, total)
	for k: String in mobs:
		r -= int(mobs[k])
		if r <= 0:
			return k
	return String(mobs.keys()[0])
