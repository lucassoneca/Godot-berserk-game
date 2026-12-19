class_name EnemyDb
extends RefCounted

## Base stats (tier 1). Enemy3D scales them by stage tier and elite/boss rank.
## walk / attack = frame indexes inside assets/enemies/<sheet>.png ; height = metres.

const ENEMIES: Dictionary = {
	"zumbi": {"name": "Zumbi de Guerra", "sheet": "zumbi", "frames": 3, "walk": [0, 1, 2, 1], "attack": 2, "height": 1.72, "radius": 0.38,
		"hp": 120, "dmg": 11, "speed": 1.9, "gold": 7, "moves": ["golpe"]},
	"cao": {"name": "Cão Demônio", "sheet": "cao", "frames": 3, "walk": [0, 1], "attack": 2, "height": 1.08, "radius": 0.45,
		"hp": 85, "dmg": 9, "speed": 4.3, "gold": 6, "moves": ["bote", "golpe"]},
	"cao_osso": {"name": "Cão Esquelético", "sheet": "cao_osso", "frames": 1, "walk": [0], "attack": 0, "height": 1.15, "radius": 0.45,
		"hp": 75, "dmg": 10, "speed": 4.6, "gold": 6, "moves": ["bote", "golpe"]},
	"gargula": {"name": "Gárgula", "sheet": "gargula", "frames": 2, "walk": [0, 1], "attack": 1, "height": 1.75, "radius": 0.5, "hover": 0.55,
		"hp": 130, "dmg": 13, "speed": 3.1, "gold": 10, "moves": ["bote", "golpe"]},
	"cavaleiro": {"name": "Cavaleiro de Ferro", "sheet": "cavaleiro", "frames": 3, "walk": [0, 1], "attack": 2, "height": 1.98, "radius": 0.45, "heavy": true,
		"hp": 210, "dmg": 16, "speed": 2.1, "gold": 13, "moves": ["golpe"]},
	"cacador": {"name": "Caçador Mercenário", "sheet": "cacador", "frames": 3, "walk": [0, 1], "attack": 2, "height": 1.82, "radius": 0.38, "keep_away": 6.0,
		"hp": 110, "dmg": 12, "speed": 2.6, "gold": 12, "projectile": "virote", "moves": ["tiro"]},
	"bruxa": {"name": "Bruxa das Trevas", "sheet": "bruxa", "frames": 3, "walk": [0], "attack": 2, "height": 1.55, "radius": 0.36, "keep_away": 6.5,
		"hp": 100, "dmg": 13, "speed": 2.4, "gold": 13, "projectile": "astral", "moves": ["tiro", "leque"]},
	"inquisidor": {"name": "Inquisidor Fanático", "sheet": "inquisidor", "frames": 2, "walk": [0], "attack": 1, "height": 1.98, "radius": 0.42,
		"hp": 180, "dmg": 17, "speed": 2.3, "gold": 14, "moves": ["golpe", "impacto"]},
	"esgrimista": {"name": "Esgrimista do Vento", "sheet": "esgrimista", "frames": 2, "walk": [0], "attack": 1, "height": 1.92, "radius": 0.4, "heavy": true,
		"hp": 260, "dmg": 17, "speed": 3.6, "gold": 30, "moves": ["investida", "golpe"]},
	"executor": {"name": "Apóstolo Executor", "sheet": "executor", "frames": 2, "walk": [0], "attack": 1, "height": 2.9, "radius": 0.75, "heavy": true,
		"hp": 420, "dmg": 22, "speed": 2.0, "gold": 40, "moves": ["golpe", "impacto"], "boss_moves": ["golpe", "impacto", "investida", "invocar"], "minion": "zumbi"},
	"serpente": {"name": "Apóstolo Serpente", "sheet": "serpente", "frames": 3, "walk": [0], "attack": 1, "height": 2.7, "radius": 0.7, "heavy": true,
		"hp": 380, "dmg": 19, "speed": 2.6, "gold": 38, "projectile": "veneno", "moves": ["golpe", "investida"], "boss_moves": ["golpe", "investida", "leque", "impacto"]},
	"centauro": {"name": "Apóstolo Centauro", "sheet": "centauro", "frames": 2, "walk": [0, 1], "attack": 1, "height": 2.85, "radius": 0.8, "heavy": true,
		"hp": 400, "dmg": 21, "speed": 3.2, "gold": 42, "moves": ["investida", "golpe"]},
	"conde": {"name": "O Conde", "sheet": "conde", "frames": 2, "walk": [0], "attack": 1, "height": 3.1, "radius": 0.95, "heavy": true,
		"hp": 460, "dmg": 21, "speed": 1.6, "gold": 50, "projectile": "veneno", "moves": ["leque", "golpe"], "boss_moves": ["leque", "golpe", "impacto", "anel", "invocar"], "minion": "zumbi"},
	"cranio": {"name": "Cavaleiro do Crânio", "sheet": "cranio", "frames": 3, "walk": [0, 1], "attack": 2, "height": 2.35, "radius": 0.55, "heavy": true,
		"hp": 400, "dmg": 20, "speed": 3.0, "gold": 50, "projectile": "astral", "moves": ["golpe", "investida"], "boss_moves": ["golpe", "investida", "leque"]},
	"grao_inquisidor": {"name": "Grão-Inquisidor", "sheet": "inquisidor", "frames": 2, "walk": [0], "attack": 1, "height": 3.0, "radius": 0.7, "heavy": true,
		"hp": 440, "dmg": 22, "speed": 2.2, "gold": 60, "projectile": "fogo", "tint": Color(1.0, 0.80, 0.72), "moves": ["golpe", "impacto"], "boss_moves": ["impacto", "golpe", "anel", "invocar"], "minion": "inquisidor"},
	"tita": {"name": "Apóstolo Titã", "sheet": "tita", "frames": 2, "walk": [0], "attack": 1, "height": 3.9, "radius": 1.05, "heavy": true,
		"hp": 520, "dmg": 25, "speed": 2.0, "gold": 70, "projectile": "fogo", "moves": ["golpe", "impacto"], "boss_moves": ["impacto", "golpe", "investida", "anel"]},
	"noite": {"name": "Apóstolo da Noite", "sheet": "noite", "frames": 2, "walk": [0], "attack": 1, "height": 3.8, "radius": 0.95, "heavy": true, "hover": 0.25,
		"hp": 600, "dmg": 26, "speed": 3.0, "gold": 120, "projectile": "sombra", "moves": ["golpe", "leque"], "boss_moves": ["golpe", "leque", "investida", "anel", "impacto", "invocar"], "minion": "gargula"},
}

## min/max = distance window; windup = readable telegraph; mult = damage multiplier.
const MOVES: Dictionary = {
	"golpe": {"min": 0.0, "max": 1.35, "windup": 0.46, "act": 0.20, "recover": 0.60, "mult": 1.0},
	"bote": {"min": 1.6, "max": 5.0, "windup": 0.48, "act": 0.34, "recover": 0.80, "mult": 1.1, "speed": 10.0},
	"investida": {"min": 2.5, "max": 9.0, "windup": 0.78, "act": 0.60, "recover": 0.95, "mult": 1.35, "speed": 12.5},
	"impacto": {"min": 0.0, "max": 4.8, "windup": 0.92, "act": 0.24, "recover": 0.95, "mult": 1.5, "aoe": 2.5},
	"tiro": {"min": 2.0, "max": 11.0, "windup": 0.62, "act": 0.18, "recover": 1.15, "mult": 0.9},
	"leque": {"min": 2.0, "max": 11.0, "windup": 0.78, "act": 0.22, "recover": 1.25, "mult": 0.8},
	"anel": {"min": 0.0, "max": 8.0, "windup": 1.0, "act": 0.25, "recover": 1.3, "mult": 0.85},
	"invocar": {"min": 0.0, "max": 14.0, "windup": 1.0, "act": 0.25, "recover": 1.0, "mult": 0.0},
}

const PROJECTILES: Dictionary = {
	"virote": {"color": Color(0.80, 0.72, 0.58), "size": 0.10, "speed": 12.5, "bolt": true},
	"astral": {"color": Color(0.66, 0.34, 1.0), "size": 0.30, "speed": 7.5},
	"veneno": {"color": Color(0.66, 0.86, 0.22), "size": 0.34, "speed": 7.5},
	"fogo": {"color": Color(1.0, 0.46, 0.12), "size": 0.36, "speed": 8.0},
	"sombra": {"color": Color(0.86, 0.12, 0.30), "size": 0.36, "speed": 8.5},
}
