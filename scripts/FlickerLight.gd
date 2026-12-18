extends OmniLight3D
class_name FlickerLight

@export var base_energy: float = 3.2
@export var flicker_amp: float = 0.32
@export var flicker_speed: float = 5.4
@export var phase: float = 0.0

var _t: float = 0.0

func _ready() -> void:
	if base_energy <= 0.0:
		base_energy = light_energy

func _process(delta: float) -> void:
	_t += delta * flicker_speed
	var wave := (
		sin(_t + phase) * 0.55
		+ sin(_t * 1.73 + phase * 1.9 + 1.1) * 0.30
		+ sin(_t * 2.91 + phase * 0.7 + 2.4) * 0.15
	)
	light_energy = maxf(0.2, base_energy + wave * flicker_amp)
