class_name DungeonRun
extends RefCounted

## One dungeon expedition: after each room the player picks the next one among 2-3 doors; the boss is last.

const ROOMS: Dictionary = {
	"entrada": {"name": "Entrada", "desc": "", "color": Color(0.86, 0.80, 0.68)},
	"combate": {"name": "Sala de Combate", "desc": "duas ondas de inimigos, paga em ouro", "color": Color(0.92, 0.84, 0.72)},
	"elite": {"name": "Sala de Elite", "desc": "guardião perigoso, equipamento garantido", "color": Color(1.0, 0.42, 0.34)},
	"tesouro": {"name": "Câmara do Tesouro", "desc": "baús... talvez uma emboscada", "color": Color(1.0, 0.82, 0.34)},
	"descanso": {"name": "Acampamento", "desc": "fogueira recupera Vida e Vigor", "color": Color(0.52, 0.90, 0.60)},
	"santuario": {"name": "Santuário Profano", "desc": "oferte sangue em troca de força", "color": Color(0.78, 0.48, 1.0)},
	"chefe": {"name": "Covil do Apóstolo", "desc": "o senhor desta dungeon", "color": Color(1.0, 0.20, 0.22)},
}

var stage_id: String
var depth: int = 0
var plan: Array[Array] = []
var current: String = "entrada"
var history: Array[String] = []
var layout_seed: int = 0
var rng := RandomNumberGenerator.new()

func _init(id: String, p_seed: int) -> void:
	stage_id = id
	rng.seed = p_seed
	layout_seed = p_seed
	var length := 5 if int(StageDb.get_stage(id)["tier"]) < 5 else 6
	plan.append(["entrada"])
	for d in range(1, length - 1):
		var pool: Array[String] = ["combate", "combate", "elite", "tesouro", "santuario", "descanso"]
		var picks: Array[String] = []
		if d == length - 2:
			picks.append("descanso") # always a chance to recover before the boss
		var amount := 3 if rng.randf() < 0.5 else 2
		while picks.size() < amount:
			var c := pool[rng.randi_range(0, pool.size() - 1)]
			if not picks.has(c):
				picks.append(c)
		# At least one route must fight, so a run is never only treasure and rest
		if not picks.has("combate") and not picks.has("elite"):
			picks[picks.size() - 1] = "combate"
		plan.append(picks)
	plan.append(["chefe"])

func room_count() -> int:
	return plan.size()

func next_choices() -> Array:
	return plan[depth + 1] if depth + 1 < plan.size() else []

func advance(room: String) -> void:
	history.append(current)
	depth += 1
	current = room

func room_seed() -> int:
	return layout_seed + depth * 7919 + current.hash() % 1000
