class_name PatrolState
extends AlienState
## Patrol: wandert zwischen Räumen, bevorzugt Orte mit kürzlichen (leisen) Geräuschen.

@export var linger_min: float = 1.0
@export var linger_max: float = 3.0
@export var prefer_noise_chance: float = 0.6
@export var noise_memory_seconds: float = 45.0
## Ohne Patrouillenpunkte: Zufallspunkt in diesem Radius.
@export var fallback_wander_radius: float = 6.0
## Neues Ziel soll mindestens so weit entfernt sein.
@export var min_target_distance: float = 5.0
@export var target_pick_attempts: int = 6

var _wait: float = 0.0
var _moving: bool = false


func enter(msg: Dictionary) -> void:
	# Der Director kann ein Ziel vorgeben (Atempause: weit weg vom Spieler).
	if msg.has("destination"):
		alien.move_to(msg["destination"] as Vector3, alien.data.patrol_speed)
		_moving = true
		return
	_pick_next()


func physics_update(delta: float) -> void:
	if _moving:
		if alien.is_at_target():
			alien.stop_moving()
			_moving = false
			_wait = rng().randf_range(linger_min, linger_max)
	else:
		_wait -= delta
		if _wait <= 0.0:
			_pick_next()


func _pick_next() -> void:
	var target: Vector3
	var noise: Variant = alien.take_recent_noise(noise_memory_seconds)
	if noise != null and rng().randf() < prefer_noise_chance:
		target = noise as Vector3
	else:
		var points: Array[Vector3] = alien.get_patrol_points()
		if points.is_empty():
			target = alien.random_point_near(alien.global_position, fallback_wander_radius)
		else:
			# Nicht den Punkt wählen, an dem das Alien gerade steht.
			for _i: int in target_pick_attempts:
				target = points[rng().randi_range(0, points.size() - 1)]
				if alien.flat_distance_to(target) > min_target_distance:
					break
	alien.move_to(target, alien.data.patrol_speed)
	_moving = true
