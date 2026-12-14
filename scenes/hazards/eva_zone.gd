class_name EvaZone
extends HazardZone
## EVA-Außenbereich am Rumpf (P3-11): Vakuum (Schaden ohne Raumanzug, aus HazardData),
## Magnetstiefel-Tempo und kein Luftschall. Der Spieler hört draußen nur gedämpften
## Körperschall (Tiefpass auf SFX/Ambience), das Alien hört Geräusche von draußen nur als
## Körperschall durch den Rumpf (Lärmzone mit kleinem Faktor im StimulusBus).

const MUFFLE_BUSES: Array[StringName] = [&"SFX", &"Ambience"]

## Tempo-Faktor der Magnetstiefel (wirkt zusätzlich zum Anzug).
@export var magnet_boot_factor: float = 0.6
## Lautstärke-Faktor für Geräusche aus dem Außenbereich (Körperschall durch den Rumpf).
@export var hull_noise_factor: float = 0.25
@export var muffle_cutoff_hz: float = 500.0
@export var muffle_db: float = -6.0

var _noise_zone_id: int = -1
var _player_inside: Player = null
var _effects: Dictionary = {}
var _registered_transform := Transform3D()


func _ready() -> void:
	super._ready()
	_update_noise_zone()


func _exit_tree() -> void:
	super._exit_tree()
	if _noise_zone_id >= 0:
		StimulusBus.unregister_noise_zone(_noise_zone_id)
		_noise_zone_id = -1
	_set_player(null)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if global_transform != _registered_transform:
		_update_noise_zone()
	var p: Player = get_tree().get_first_node_in_group(&"player") as Player
	var inside: Player = p if p != null and not p.is_dead and contains(p.global_position) else null
	if inside != _player_inside:
		_set_player(inside)


## Ist der Luftschall für den Spieler gerade gedämpft?
static func is_muffled() -> bool:
	var bus: int = AudioServer.get_bus_index(MUFFLE_BUSES[0])
	for i: int in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectLowPassFilter:
			return true
	return false


## Lärmzone im StimulusBus an die aktuelle Lage anpassen (Modul wird nach _ready verschoben).
func _update_noise_zone() -> void:
	if _noise_zone_id >= 0:
		StimulusBus.unregister_noise_zone(_noise_zone_id)
	_registered_transform = global_transform
	var box: AABB = get_world_aabb()
	_noise_zone_id = StimulusBus.register_noise_zone(Rect2(box.position.x, box.position.z, box.size.x, box.size.z), hull_noise_factor)


func _set_player(p: Player) -> void:
	if _player_inside != null and is_instance_valid(_player_inside):
		_player_inside.environment_speed_factor = 1.0
		_unmuffle()
	_player_inside = p
	if p != null:
		p.environment_speed_factor = magnet_boot_factor
		_muffle()


func _muffle() -> void:
	for bus_name: StringName in MUFFLE_BUSES:
		var bus: int = AudioServer.get_bus_index(bus_name)
		if bus < 0 or _effects.has(bus_name):
			continue
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = muffle_cutoff_hz
		AudioServer.add_bus_effect(bus, lp)
		_effects[bus_name] = lp
		AudioServer.set_bus_volume_db(bus, AudioServer.get_bus_volume_db(bus) + muffle_db)


func _unmuffle() -> void:
	for bus_name: StringName in _effects:
		var bus: int = AudioServer.get_bus_index(bus_name)
		for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == _effects[bus_name]:
				AudioServer.remove_bus_effect(bus, i)
		AudioServer.set_bus_volume_db(bus, AudioServer.get_bus_volume_db(bus) - muffle_db)
	_effects.clear()
