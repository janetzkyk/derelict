class_name ProximityAudio
extends Node
## Herzschlag und Atmung des Spielers steigen mit der Nähe des Aliens (P2-12).
## Entscheidung des Spieleautors (Phase 2): Herzschlag/Atmung NUR im Spind wie bisher.
## Darum ist `enabled` aus; der Spind spielt seine Loops selbst (Runde 5). Der Knoten bleibt
## für spätere Versuche erhalten und lässt sich im Inspektor einschalten.

## Alien, dessen Abstand zählt (von Main gesetzt).
var threat: Node3D = null
var player: Player = null

@export var enabled: bool = false
## Ab diesem Abstand beginnt es (leise), bei full_distance ist es am lautesten.
@export var start_distance: float = 8.0
@export var full_distance: float = 2.0
@export var heartbeat_min_db: float = -34.0
@export var heartbeat_max_db: float = -16.0
@export var breathing_min_db: float = -20.0
@export var breathing_max_db: float = 6.0
@export var silent_db: float = -60.0
## Wie schnell die Lautstärke folgt (dB pro Sekunde).
@export var fade_speed: float = 40.0
@export var heartbeat_pitch_max: float = 1.35
## Puls-Wert folgt der Nähe mit dieser Rate (pro Sekunde).
@export var pulse_rise: float = 1.5
@export var pulse_fall: float = 0.4
## Keuchen bei wenig Ausdauer (eigener Atem, unabhängig von `enabled`): ab diesem Ausdaueranteil
## hörbar, bei leerer Ausdauer am lautesten; schneller abgespielt als der ruhige Atem.
@export var pant_start_fraction: float = 0.4
@export var pant_min_db: float = -26.0
@export var pant_max_db: float = -6.0
@export var pant_pitch: float = 1.25

## Herzschlag-Wert 0..1 (Nähe des Aliens, auch im Spind). Läuft immer, auch wenn die
## Audio-Ausgabe (`enabled`) aus ist; PostFx koppelt die chromatische Aberration daran
## (Art Direction 5.4, AP-06).
var pulse: float = 0.0
## Keuchen 0..1 (für Tests).
var pant: float = 0.0
var _pant_audio: AudioStreamPlayer = null

@onready var _heartbeat: AudioStreamPlayer = $Heartbeat
@onready var _breathing: AudioStreamPlayer = $Breathing


func _ready() -> void:
	_heartbeat.volume_db = silent_db
	_breathing.volume_db = silent_db
	_pant_audio = AudioStreamPlayer.new()
	_pant_audio.name = "Panting"
	_pant_audio.stream = _breathing.stream
	_pant_audio.bus = _breathing.bus
	_pant_audio.pitch_scale = pant_pitch
	_pant_audio.volume_db = silent_db
	add_child(_pant_audio)


func _process(delta: float) -> void:
	var closeness: float = 0.0
	if enabled and is_instance_valid(threat) and is_instance_valid(player) and not player.is_dead and not player.is_hidden():
		var d: float = Vector2(threat.global_position.x - player.global_position.x, threat.global_position.z - player.global_position.z).length()
		closeness = clampf(inverse_lerp(start_distance, full_distance, d), 0.0, 1.0)
	_update_pulse(delta)
	_fade(_heartbeat, closeness, heartbeat_min_db, heartbeat_max_db, delta)
	_fade(_breathing, closeness, breathing_min_db, breathing_max_db, delta)
	_heartbeat.pitch_scale = lerpf(1.0, heartbeat_pitch_max, closeness)
	_update_pant(delta)


## Nähe 0..1 (für Tests und Debug).
func get_heartbeat_db() -> float:
	return _heartbeat.volume_db if _heartbeat.playing else silent_db


func _update_pulse(delta: float) -> void:
	var target: float = 0.0
	if is_instance_valid(threat) and is_instance_valid(player) and not player.is_dead:
		var d: float = Vector2(threat.global_position.x - player.global_position.x, threat.global_position.z - player.global_position.z).length()
		target = clampf(inverse_lerp(start_distance, full_distance, d), 0.0, 1.0)
	pulse = move_toward(pulse, target, (pulse_rise if target > pulse else pulse_fall) * delta)


func _fade(audio: AudioStreamPlayer, closeness: float, min_db: float, max_db: float, delta: float) -> void:
	var target: float = silent_db if closeness <= 0.0 else lerpf(min_db, max_db, closeness)
	audio.volume_db = move_toward(audio.volume_db, target, fade_speed * delta)
	var audible: bool = audio.volume_db > silent_db + 1.0
	if audible and not audio.playing:
		audio.play()
	elif not audible and audio.playing:
		audio.stop()


## Keuchen nach dem Sprinten: folgt der fehlenden Ausdauer, im Spind und nach dem Tod still.
func _update_pant(delta: float) -> void:
	var target: float = 0.0
	if is_instance_valid(player) and not player.is_dead and not player.is_hidden() and player.max_stamina > 0.0:
		var fraction: float = player.stamina / player.max_stamina
		target = clampf(inverse_lerp(pant_start_fraction, 0.0, fraction), 0.0, 1.0)
		if player.exhausted:
			target = 1.0
	pant = move_toward(pant, target, pulse_rise * delta)
	_fade(_pant_audio, pant, pant_min_db, pant_max_db, delta)
