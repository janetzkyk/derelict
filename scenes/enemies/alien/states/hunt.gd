class_name HuntState
extends AlienState
## Hunt: folgt der letzten bekannten Spielerposition (beim Lauscher: dem letzten lauten
## Spielergeräusch). Spur verloren -> Search.

@export var arrive_distance: float = 0.9
@export var linger_time: float = 0.8
@export var give_up_time: float = 12.0

var last_known: Vector3 = Vector3.ZERO
var _since_update: float = 0.0
var _linger: float = 0.0
var _sense_timer: float = 0.0


func enter(msg: Dictionary) -> void:
	_update(msg.get("position", alien.global_position) as Vector3)


func physics_update(delta: float) -> void:
	_since_update += delta
	_sense_timer -= delta
	if _sense_timer <= 0.0 and _senses_player_nearby():
		_sense_timer = alien.data.close_sense_interval
		_update(alien.player.global_position)
	if alien.is_at_target() or alien.flat_distance_to(last_known) < arrive_distance:
		alien.stop_moving()
		_linger += delta
		if _linger >= linger_time:
			machine.transition_to(&"search", {"center": last_known})
			return
	if _since_update > give_up_time:
		machine.transition_to(&"search", {"center": last_known})


func on_stimulus_heard(stimulus: Stimulus, perceived: float) -> void:
	if alien.data.repelled_by.has(stimulus.type):
		super.on_stimulus_heard(stimulus, perceived)
	elif stimulus.from_player or (stimulus.source == alien.player and alien.player != null):
		# Auch eine Tür, die der Spieler öffnet, verrät seine Spur (kein Ablenken).
		_update(stimulus.position)
	elif perceived >= alien.data.distraction_threshold:
		# ANNAHME: Ein lautes fremdes Geräusch (Funkgerät, Flasche) lenkt das Alien von der Jagd ab.
		machine.transition_to(&"investigate", {"position": stimulus.position, "perceived": perceived})


func on_player_seen(position: Vector3) -> void:
	_update(position)


func _update(pos: Vector3) -> void:
	last_known = pos
	_since_update = 0.0
	_linger = 0.0
	alien.move_to(last_known, alien.data.hunt_speed)


## Spieler nah, sichtbar für den Nahsinn (nicht versteckt) und am Leben.
func _senses_player_nearby() -> bool:
	var player: Player = alien.player
	if player == null or player.is_dead or player.is_hidden():
		return false
	return alien.flat_distance_to(player.global_position) <= alien.data.close_sense_distance
