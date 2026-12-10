class_name FlickerLight
extends OmniLight3D
## Licht, das unregelmäßig flackert (Notlicht oder defekte Neonröhre). Nutzt eine RNG, die
## aus dem Run-Seed abgeleitet ist; gleicher seed_offset = gleiches Flackern (z. B. Raumlicht
## und das Streulicht unter seiner Tür). Ein optionales Leuchtmaterial flackert mit.

## Primzahl, damit jede Lampe eine eigene Zufallsfolge bekommt.
const SEED_STRIDE: int = 7919
## Raumlichter nutzen eigene Zufallsfolgen (Abstand zu den Notlicht-Indizes).
const ROOM_SEED_BASE: int = 100

@export var off_chance: float = 0.08
@export var off_time_min: float = 0.05
@export var off_time_max: float = 0.4
@export var on_time_min: float = 0.04
@export var on_time_max: float = 0.25
@export var energy_min_factor: float = 0.6
@export var energy_max_factor: float = 1.1

var seed_offset: int = 0
## Leuchtmaterial der Lampe (Röhre, Türspalt); folgt der Lichtstärke.
var glow_material: StandardMaterial3D = null:
	set(value):
		glow_material = value
		_glow_base = value.emission_energy_multiplier if value != null else 0.0

var _glow_base: float = 0.0

var _rng := RandomNumberGenerator.new()
var _base_energy: float = 1.0
var _timer: float = 0.0


func _ready() -> void:
	_rng.seed = RunState.run_seed + SEED_STRIDE * (seed_offset + 1)
	_base_energy = light_energy


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	if _rng.randf() < off_chance:
		light_energy = 0.0
		_timer = _rng.randf_range(off_time_min, off_time_max)
	else:
		light_energy = _base_energy * _rng.randf_range(energy_min_factor, energy_max_factor)
		_timer = _rng.randf_range(on_time_min, on_time_max)
	if glow_material != null:
		glow_material.emission_energy_multiplier = _glow_base * light_energy / maxf(_base_energy, 0.001)


## Defekte Neonröhre: meist an, dann kurze Aussetzer-Serien.
func configure_fluorescent() -> void:
	off_chance = 0.12
	off_time_min = 0.03
	off_time_max = 0.18
	on_time_min = 0.06
	on_time_max = 1.6
	energy_min_factor = 0.85
	energy_max_factor = 1.05
