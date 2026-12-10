class_name AlienStateMachine
extends Node
## Node-basierter Zustandsautomat: Jedes Kind-AlienState ist ein Zustand, benannt nach seinem Node.
## Call down: Alien ruft physics_update/on_stimulus_heard/on_player_seen auf.

signal state_changed(old_state: StringName, new_state: StringName)

const MAX_HISTORY: int = 20

var alien: Alien
var current: AlienState = null
var current_name: StringName = &""
var started: bool = false
var states: Dictionary = {}
var history: Array[String] = []


func setup(owner_alien: Alien) -> void:
	alien = owner_alien
	for child: Node in get_children():
		var state: AlienState = child as AlienState
		if state == null:
			continue
		state.alien = owner_alien
		state.machine = self
		states[StringName(String(child.name).to_lower())] = state


func start(initial: StringName) -> void:
	started = true
	transition_to(initial)


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	var next: AlienState = states.get(state_name) as AlienState
	if next == null:
		push_error("Unknown alien state: %s" % state_name)
		return
	var old: StringName = current_name
	if current != null:
		current.exit()
	current = next
	current_name = state_name
	current.time_in_state = 0.0
	history.append(String(state_name))
	if history.size() > MAX_HISTORY:
		history.remove_at(0)
	current.enter(msg)
	state_changed.emit(old, state_name)


func physics_update(delta: float) -> void:
	if current != null:
		current.time_in_state += delta
		current.physics_update(delta)


func on_stimulus_heard(stimulus: Stimulus, perceived: float) -> void:
	if current != null:
		current.on_stimulus_heard(stimulus, perceived)


func on_player_seen(position: Vector3) -> void:
	if current != null:
		current.on_player_seen(position)
