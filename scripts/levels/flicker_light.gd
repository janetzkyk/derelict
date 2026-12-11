class_name FlickerLight
extends OmniLight3D
## Licht, das unregelmäßig flackert (Notlicht oder defekte Neonröhre). Nutzt eine RNG, die
## aus dem Run-Seed abgeleitet ist; gleicher seed_offset = gleiches Flackern (z. B. Raumlicht
## und das Streulicht unter seiner Tür). Ein optionales Leuchtmaterial flackert mit.
## Barrierefreiheit (Art Direction 5.5): nie mehr als MAX_FLASHES_PER_SECOND Aussetzer pro
## Sekunde; mit „Lichtblitze aus" kein Aussetzer, nur sanftes Atmen langsamer als 1 Hz.

## Primzahl, damit jede Lampe eine eigene Zufallsfolge bekommt.
const SEED_STRIDE: int = 7919
## Raumlichter nutzen eigene Zufallsfolgen (Abstand zu den Notlicht-Indizes).
const ROOM_SEED_BASE: int = 100
## Obergrenze für Aussetzer pro Sekunde, auch ohne „Lichtblitze aus" (5.5).
const MAX_FLASHES_PER_SECOND: float = 3.0
## Frequenz des sanften Atmens mit „Lichtblitze aus" (unter 1 Hz).
const CALM_FREQUENCY_HZ: float = 0.35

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
## Anzahl der Aussetzer seit dem Start (für Tests der Blitz-Obergrenze).
var off_events: int = 0

var _glow_base: float = 0.0

var _rng := RandomNumberGenerator.new()
var _base_energy: float = 1.0
var _timer: float = 0.0
## Laufzeit und Zeitpunkt des letzten Aussetzers (Sekunden).
var _time: float = 0.0
var _last_off: float = -INF


func _ready() -> void:
	_rng.seed = RunState.run_seed + SEED_STRIDE * (seed_offset + 1)
	_base_energy = light_energy


func _process(delta: float) -> void:
	_time += delta
	if GameSettings.flashes_off:
		_calm_update()
		return
	_timer -= delta
	if _timer > 0.0:
		return
	var off_allowed: bool = _time - _last_off >= 1.0 / MAX_FLASHES_PER_SECOND
	if off_allowed and _rng.randf() < off_chance:
		light_energy = 0.0
		_last_off = _time
		off_events += 1
		_timer = _rng.randf_range(off_time_min, off_time_max)
	else:
		light_energy = _base_energy * _rng.randf_range(energy_min_factor, energy_max_factor)
		_timer = _rng.randf_range(on_time_min, on_time_max)
	_update_glow()


## Neue Grundhelligkeit (z. B. nach einer Paletten-Änderung).
func set_base_energy(energy: float) -> void:
	_base_energy = energy
	light_energy = energy


## Defekte Neonröhre: meist an, dann kurze Aussetzer-Serien.
func configure_fluorescent() -> void:
	off_chance = 0.12
	off_time_min = 0.03
	off_time_max = 0.18
	on_time_min = 0.06
	on_time_max = 1.6
	energy_min_factor = 0.85
	energy_max_factor = 1.05


## „Lichtblitze aus": kein Aussetzen, nur ein langsames Auf und Ab der Helligkeit.
func _calm_update() -> void:
	var phase: float = float(seed_offset) * 1.7
	var t: float = 0.5 + 0.5 * sin(_time * TAU * CALM_FREQUENCY_HZ + phase)
	light_energy = _base_energy * lerpf(energy_min_factor, minf(energy_max_factor, 1.0), t)
	_update_glow()


func _update_glow() -> void:
	if glow_material != null:
		glow_material.emission_energy_multiplier = _glow_base * light_energy / maxf(_base_energy, 0.001)
