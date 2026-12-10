class_name InvestigateState
extends AlienState
## Investigate: geht zu einem Reiz und sucht eine Weile in dessen Umgebung.

@export var arrive_distance: float = 1.2
@export var wander_radius: float = 3.0
## Erste Pause nach Ankunft, bevor das Umherwandern beginnt.
@export var first_wander_delay: float = 0.8
@export var wander_interval_min: float = 1.5
@export var wander_interval_max: float = 3.0

var target: Vector3 = Vector3.ZERO
var _searching: bool = false
var _search_left: float = 0.0
var _wander_timer: float = 0.0


func enter(msg: Dictionary) -> void:
	_set_target(msg.get("position", alien.global_position) as Vector3)


func physics_update(delta: float) -> void:
	if not _searching:
		if alien.is_at_target() or alien.flat_distance_to(target) < arrive_distance:
			_searching = true
			_search_left = alien.data.investigate_duration
			_wander_timer = first_wander_delay
			alien.stop_moving()
		return
	_search_left -= delta
	_wander_timer -= delta
	if _search_left <= 0.0:
		machine.transition_to(&"patrol")
	elif _wander_timer <= 0.0 and alien.is_at_target():
		alien.move_to(alien.random_point_near(target, wander_radius), alien.data.patrol_speed)
		_wander_timer = rng().randf_range(wander_interval_min, wander_interval_max)


func on_stimulus_heard(stimulus: Stimulus, perceived: float) -> void:
	if stimulus.from_player or alien.data.repelled_by.has(stimulus.type):
		super.on_stimulus_heard(stimulus, perceived)
	else:
		_set_target(stimulus.position)


func _set_target(pos: Vector3) -> void:
	target = pos
	_searching = false
	alien.move_to(target, alien.data.investigate_speed)
