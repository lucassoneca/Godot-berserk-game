class_name EnemyDb
extends RefCounted

## Base stats (tier 1), 8-frame sprite mappings (4 walk + 4 attack), and per-mob magic / attack choreography.
## Enemy3D scales stats by stage tier and elite/boss rank.

const ENEMIES: Dictionary = {
	"zumbi": {
		"name": "Zumbi de Guerra", "sheet": "zumbi", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "recover_frame": 7,
		"height": 1.72, "radius": 0.38, "hp": 120, "dmg": 11, "speed": 1.9, "gold": 7,
		"moves": ["golpe"],
		"style": "zombie_cleave", "slash": "cleave",
		"vfx_core": Color(0.88, 0.72, 0.62), "vfx_edge": Color(0.55, 0.14, 0.12), "telegraph": Color(0.86, 0.22, 0.16),
	},
	"cao": {
		"name": "Cão Demônio", "sheet": "cao", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 1.08, "radius": 0.45, "hp": 85, "dmg": 9, "speed": 4.3, "gold": 6,
		"moves": ["bote", "golpe"],
		"style": "hound_pounce", "slash": "bite",
		"vfx_core": Color(1.0, 0.86, 0.72), "vfx_edge": Color(0.88, 0.14, 0.14), "telegraph": Color(0.95, 0.18, 0.14),
	},
	"cao_osso": {
		"name": "Cão Esquelético", "sheet": "cao_osso", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 1.15, "radius": 0.45, "hp": 75, "dmg": 10, "speed": 4.6, "gold": 6,
		"moves": ["bote", "golpe"],
		"style": "bone_pounce", "slash": "bite",
		"vfx_core": Color(0.92, 0.96, 1.0), "vfx_edge": Color(0.46, 0.68, 0.86), "telegraph": Color(0.62, 0.82, 0.98),
	},
	"gargula": {
		"name": "Gárgula", "sheet": "gargula", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 1.75, "radius": 0.5, "hover": 0.55, "hp": 130, "dmg": 13, "speed": 3.1, "gold": 10,
		"moves": ["bote", "golpe"],
		"style": "gargoyle_dive", "slash": "double_claw",
		"vfx_core": Color(0.98, 0.56, 0.48), "vfx_edge": Color(0.54, 0.12, 0.22), "telegraph": Color(0.88, 0.20, 0.28),
	},
	"cavaleiro": {
		"name": "Cavaleiro de Ferro", "sheet": "cavaleiro", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "recover_frame": 7,
		"height": 1.98, "radius": 0.45, "heavy": true, "hp": 210, "dmg": 16, "speed": 2.1, "gold": 13,
		"moves": ["golpe"],
		"style": "knight_heavy", "slash": "heavy",
		"vfx_core": Color(0.96, 0.98, 1.0), "vfx_edge": Color(0.46, 0.62, 0.84), "telegraph": Color(0.84, 0.58, 0.30),
	},
	"cacador": {
		"name": "Caçador Mercenário", "sheet": "cacador", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "recover_frame": 7,
		"height": 1.82, "radius": 0.38, "keep_away": 6.0, "hp": 110, "dmg": 12, "speed": 2.6, "gold": 12,
		"projectile": "virote", "cast_vfx": "sniper", "moves": ["tiro"],
		"style": "hunter_snipe", "slash": "thrust",
		"vfx_core": Color(1.0, 0.92, 0.68), "vfx_edge": Color(0.82, 0.58, 0.26), "telegraph": Color(0.96, 0.72, 0.32),
	},
	"bruxa": {
		"name": "Bruxa das Trevas", "sheet": "bruxa", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4, 5], "act_frames": [6, 7], "recover_frame": 7,
		"height": 1.55, "radius": 0.36, "keep_away": 6.5, "hp": 100, "dmg": 13, "speed": 2.4, "gold": 13,
		"projectile": "wisp_bruxa", "cast_vfx": "wisps", "moves": ["tiro", "leque"],
		"style": "witch_cast", "slash": "rift",
		"vfx_core": Color(0.94, 0.68, 1.0), "vfx_edge": Color(0.56, 0.16, 0.92), "telegraph": Color(0.76, 0.34, 1.0),
	},
	"inquisidor": {
		"name": "Inquisidor Fanático", "sheet": "inquisidor", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "recover_frame": 7,
		"height": 1.98, "radius": 0.42, "hp": 180, "dmg": 17, "speed": 2.3, "gold": 14,
		"cast_vfx": "holy_cross", "moves": ["golpe", "impacto"],
		"style": "flail_zealot", "slash": "flail",
		"vfx_core": Color(1.0, 0.78, 0.44), "vfx_edge": Color(0.84, 0.22, 0.14), "telegraph": Color(0.96, 0.38, 0.16),
	},
	"esgrimista": {
		"name": "Esgrimista do Vento", "sheet": "esgrimista", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 1.92, "radius": 0.4, "heavy": true, "hp": 260, "dmg": 17, "speed": 3.6, "gold": 30,
		"moves": ["investida", "golpe"],
		"style": "wind_fencer", "slash": "thrust",
		"vfx_core": Color(0.90, 0.99, 1.0), "vfx_edge": Color(0.36, 0.80, 0.92), "telegraph": Color(0.46, 0.88, 0.98),
	},
	"executor": {
		"name": "Apóstolo Executor", "sheet": "executor", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 2.9, "radius": 0.75, "heavy": true, "hp": 420, "dmg": 22, "speed": 2.0, "gold": 40,
		"moves": ["golpe", "impacto"], "boss_moves": ["golpe", "impacto", "investida", "invocar"], "minion": "zumbi",
		"style": "butcher_cleave", "slash": "heavy",
		"vfx_core": Color(1.0, 0.56, 0.44), "vfx_edge": Color(0.76, 0.08, 0.10), "telegraph": Color(0.96, 0.16, 0.12),
	},
	"serpente": {
		"name": "Apóstolo Serpente", "sheet": "serpente", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "cast_frame": 6, "charge_frame": 7, "recover_frame": 0,
		"height": 2.7, "radius": 0.7, "heavy": true, "hp": 380, "dmg": 19, "speed": 2.6, "gold": 38,
		"projectile": "peconha_serpente", "cast_vfx": "venom_fumes",
		"moves": ["golpe", "investida", "tiro"], "boss_moves": ["golpe", "investida", "leque", "impacto"],
		"style": "serpent_strike", "slash": "cleave",
		"vfx_core": Color(0.84, 1.0, 0.48), "vfx_edge": Color(0.28, 0.68, 0.18), "telegraph": Color(0.56, 0.86, 0.20),
	},
	"centauro": {
		"name": "Apóstolo Centauro", "sheet": "centauro", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 2.85, "radius": 0.8, "heavy": true, "hp": 400, "dmg": 21, "speed": 3.2, "gold": 42,
		"moves": ["investida", "golpe"],
		"style": "centaur_lance", "slash": "thrust",
		"vfx_core": Color(1.0, 0.72, 0.54), "vfx_edge": Color(0.82, 0.14, 0.14), "telegraph": Color(0.96, 0.24, 0.16),
	},
	"conde": {
		"name": "O Conde", "sheet": "conde", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "recover_frame": 7,
		"height": 3.1, "radius": 0.95, "heavy": true, "hp": 460, "dmg": 21, "speed": 1.6, "gold": 50,
		"projectile": "bile_conde", "cast_vfx": "bile_swell",
		"moves": ["leque", "golpe"], "boss_moves": ["leque", "golpe", "impacto", "anel", "invocar"], "minion": "zumbi",
		"style": "slug_bile", "slash": "double_claw",
		"vfx_core": Color(0.84, 0.96, 0.36), "vfx_edge": Color(0.42, 0.64, 0.14), "telegraph": Color(0.68, 0.84, 0.18),
	},
	"cranio": {
		"name": "Cavaleiro do Crânio", "sheet": "cranio", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 2.35, "radius": 0.55, "heavy": true, "hp": 400, "dmg": 20, "speed": 3.0, "gold": 50,
		"projectile": "onda_cranio", "cast_vfx": "beherit",
		"moves": ["golpe", "investida", "tiro"], "boss_moves": ["golpe", "investida", "leque"],
		"style": "skull_rift", "slash": "rift",
		"vfx_core": Color(0.96, 0.92, 1.0), "vfx_edge": Color(0.54, 0.32, 0.96), "telegraph": Color(0.68, 0.48, 1.0),
	},
	"grao_inquisidor": {
		"name": "Grão-Inquisidor", "sheet": "inquisidor", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "recover_frame": 7,
		"height": 3.0, "radius": 0.7, "heavy": true, "hp": 440, "dmg": 22, "speed": 2.2, "gold": 60,
		"projectile": "chama_inquisidor", "cast_vfx": "holy_cross", "tint": Color(1.0, 0.80, 0.72),
		"moves": ["golpe", "impacto"], "boss_moves": ["impacto", "golpe", "anel", "invocar"], "minion": "inquisidor",
		"style": "grand_inquisitor", "slash": "flail",
		"vfx_core": Color(1.0, 0.82, 0.36), "vfx_edge": Color(0.94, 0.24, 0.08), "telegraph": Color(1.0, 0.42, 0.12),
	},
	"tita": {
		"name": "Apóstolo Titã", "sheet": "tita", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 3.9, "radius": 1.05, "heavy": true, "hp": 520, "dmg": 25, "speed": 2.0, "gold": 70,
		"projectile": "magma_tita", "cast_vfx": "chest_maw",
		"moves": ["golpe", "impacto", "leque"], "boss_moves": ["impacto", "golpe", "investida", "anel", "leque"],
		"style": "titan_quake", "slash": "heavy",
		"vfx_core": Color(1.0, 0.68, 0.30), "vfx_edge": Color(0.86, 0.14, 0.08), "telegraph": Color(1.0, 0.28, 0.10),
	},
	"noite": {
		"name": "Apóstolo da Noite", "sheet": "noite", "frames": 8,
		"walk": [0, 1, 2, 3], "windup_frames": [4], "act_frames": [5, 6], "charge_frame": 5, "recover_frame": 7,
		"height": 3.8, "radius": 0.95, "heavy": true, "hover": 0.25, "hp": 600, "dmg": 26, "speed": 3.0, "gold": 120,
		"projectile": "abismo_noite", "cast_vfx": "eclipse",
		"moves": ["golpe", "leque"], "boss_moves": ["golpe", "leque", "investida", "anel", "impacto", "invocar"], "minion": "gargula",
		"style": "eclipse_lord", "slash": "eclipse",
		"vfx_core": Color(1.0, 0.34, 0.38), "vfx_edge": Color(0.32, 0.02, 0.12), "telegraph": Color(0.96, 0.10, 0.22),
	},
}

## min/max = distance window; windup = readable telegraph; mult = damage multiplier.
const MOVES: Dictionary = {
	"golpe": {"min": 0.0, "max": 1.35, "windup": 0.46, "act": 0.24, "recover": 0.56, "mult": 1.0},
	"bote": {"min": 1.6, "max": 5.0, "windup": 0.48, "act": 0.36, "recover": 0.78, "mult": 1.1, "speed": 10.0},
	"investida": {"min": 2.5, "max": 9.0, "windup": 0.78, "act": 0.60, "recover": 0.92, "mult": 1.35, "speed": 12.5},
	"impacto": {"min": 0.0, "max": 4.8, "windup": 0.92, "act": 0.28, "recover": 0.92, "mult": 1.5, "aoe": 2.5},
	"tiro": {"min": 2.0, "max": 11.0, "windup": 0.64, "act": 0.24, "recover": 1.10, "mult": 0.9},
	"leque": {"min": 2.0, "max": 11.0, "windup": 0.80, "act": 0.28, "recover": 1.20, "mult": 0.8},
	"anel": {"min": 0.0, "max": 8.0, "windup": 1.0, "act": 0.30, "recover": 1.25, "mult": 0.85},
	"invocar": {"min": 0.0, "max": 14.0, "windup": 1.0, "act": 0.30, "recover": 1.0, "mult": 0.0},
}

## Every spellcaster mob has its own unique signature magic projectile & flight behavior!
const PROJECTILES: Dictionary = {
	# Cacador: blistering steel crossbow bolt with spinning wind-spiral
	"virote": {"color": Color(0.95, 0.90, 0.74), "edge": Color(0.54, 0.42, 0.26), "size": 0.14, "speed": 14.5, "life": 1.8},
	# Bruxa: gently homing violet-crimson spirit-lantern wisp orbs
	"wisp_bruxa": {"color": Color(0.96, 0.66, 1.0), "edge": Color(0.56, 0.14, 0.94), "size": 0.34, "speed": 6.6, "life": 2.8, "homing": 1.55},
	# Serpente: parabolic lobbed venom spit -> splatters into bubbling floor acid puddle!
	"peconha_serpente": {"color": Color(0.76, 1.0, 0.26), "edge": Color(0.20, 0.56, 0.12), "size": 0.36, "speed": 7.4, "life": 2.2, "lob_y": 5.4, "gravity": 13.0},
	# O Conde: pulsing parasitic bile sacs -> split into 3 spraying bile droplets!
	"bile_conde": {"color": Color(0.84, 0.96, 0.28), "edge": Color(0.68, 0.14, 0.18), "size": 0.44, "speed": 6.4, "life": 1.05, "splits": 3},
	"bile_gota": {"color": Color(0.78, 0.94, 0.26), "edge": Color(0.32, 0.54, 0.12), "size": 0.22, "speed": 8.4, "life": 1.15},
	# Cavaleiro do Cranio: tall vertical Beherit spatial-rift sword wave tearing floor sparks!
	"onda_cranio": {"color": Color(0.98, 0.94, 1.0), "edge": Color(0.52, 0.26, 0.98), "size": 0.85, "speed": 10.2, "life": 2.1},
	# Grao-Inquisidor: spinning Holy Fire crosses leaving ember trails -> erupt into vertical fire pillars!
	"chama_inquisidor": {"color": Color(1.0, 0.80, 0.28), "edge": Color(0.92, 0.20, 0.06), "size": 0.44, "speed": 7.6, "life": 2.0},
	# Apostolo Tita: heavy tumbling volcanic magma boulders hurled from chest-maw -> bounce once with shockwave!
	"magma_tita": {"color": Color(1.0, 0.56, 0.14), "edge": Color(0.24, 0.08, 0.06), "size": 0.52, "speed": 7.2, "life": 2.6, "lob_y": 4.8, "gravity": 15.0, "bounces": 1},
	# Apostolo da Noite: menacing 3-claw shadow-eclipse wave -> hovers briefly then ACCELERATES violently!
	"abismo_noite": {"color": Color(1.0, 0.18, 0.30), "edge": Color(0.08, 0.01, 0.06), "size": 0.62, "speed": 3.4, "max_speed": 16.5, "accel": 22.0, "life": 2.3},
}
