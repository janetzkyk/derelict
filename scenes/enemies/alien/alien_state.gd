class_name AlienState
extends Node
## Basisklasse eines Alien-KI-Zustands. Ein Node pro Zustand unter AlienStateMachine.

var alien: Alien
var machine: AlienStateMachine
var time_in_state: float = 0.0


func enter(_msg: Dictionary) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## Standardreaktion auf einen Reiz über der Hörschwelle:
## Schwäche -> Retreat, Spielergeräusch -> Hunt, sonstiges Geräusch -> Investigate.
func on_stimulus_heard(stimulus: Stimulus, perceived: float) -> void:
	if alien.data.repelled_by.has(stimulus.type):
		machine.transition_to(&"retreat", {"from": stimulus.position})
	elif stimulus.from_player:
		machine.transition_to(&"hunt", {"position": stimulus.position})
	else:
		machine.transition_to(&"investigate", {"position": stimulus.position, "perceived": perceived})


func on_player_seen(position: Vector3) -> void:
	machine.transition_to(&"hunt", {"position": position})


func rng() -> RandomNumberGenerator:
	return RunState.rng
