class_name SearchState
extends AlienState
## Search: Spieler verloren. Wandert um die letzte bekannte Position und prüft
## gelegentlich Verstecke in der Nähe.
## P3-08: Verstecke, die gegen die Sinne des Aliens nicht wirken, prüft es bevorzugt.
## Ein Spind wird nur dann gezielt geöffnet, wenn das Alien kurz vorher gehört hat,
## wie sich eine Spindtür geschlossen hat (Hinweis). Ohne Hinweis wählt es zufällig
## unter den Verstecken im Umkreis und prüft nur wenige davon.

const MIN_DURATION: float = 0.1

@export var spot_radius: float = 10.0
@export var wander_radius: float = 5.0
@export var check_time: float = 1.0
## Wahrscheinlichkeit, als Nächstes ein Versteck zu prüfen: steigt über die Suchdauer
## von base_check_chance auf max_check_chance.
@export var base_check_chance: float = 0.15
@export var max_check_chance: float = 0.5
## Höchstens so viele Verstecke werden pro Suche ohne Hinweis geöffnet.
@export var max_spot_checks: int = 2
## Wahrscheinlichkeit, den gehörten Spind gezielt zu öffnen.
@export var suspect_check_chance: float = 0.75
## So lange (s) bleibt ein gehörtes Spindgeräusch als Hinweis gültig.
@export var suspect_memory: float = 20.0
## Ein gehörtes Spindgeräusch zählt nur für Spinde in diesem Abstand (m).
@export var suspect_match_distance: float = 1.5
## Ab dieser Distanz zur Spindfront gilt das Alien als angekommen.
@export var spot_arrive_distance: float = 0.6
## Zu Verstecken geht das Alien etwas schneller als auf Patrouille.
@export var spot_speed_factor: float = 1.2
@export var wait_min: float = 0.5
@export var wait_max: float = 1.5
## P3-08: Ein besetztes Versteck, das gegen die Sinne des Aliens nicht wirkt (z. B. Bett gegen
## den Lauscher), wird mit diesem Gewicht gewählt (sonst 1) und erhöht die Prüf-Chance.
@export var sensed_spot_weight: float = 4.0
@export var sensed_check_bonus: float = 0.3
var center: Vector3 = Vector3.ZERO
var checked: Array[HidingSpot] = []
var current_spot: HidingSpot = null
var spot_checks: int = 0
var _elapsed: float = 0.0
var _check_timer: float = 0.0
var _wait: float = 0.0


func enter(msg: Dictionary) -> void:
	center = msg.get("center", alien.global_position) as Vector3
	_elapsed = 0.0
	spot_checks = 0
	checked.clear()
	current_spot = null
	var suspect: HidingSpot = _take_suspect_spot()
	if suspect != null and rng().randf() < suspect_check_chance:
		_go_check(suspect)
	else:
		_next_action()


func exit() -> void:
	current_spot = null


func physics_update(delta: float) -> void:
	_elapsed += delta
	if current_spot != null:
		if alien.is_at_target() or alien.flat_distance_to(current_spot.get_front_position()) < spot_arrive_distance:
			alien.stop_moving()
			alien.face_towards(current_spot.global_position)
			_check_timer -= delta
			if _check_timer <= 0.0:
				var spot: HidingSpot = current_spot
				checked.append(spot)
				current_spot = null
				if spot.check_by(alien):
					alien.catch_player()
					return
				_next_action()
		return
	if _elapsed >= alien.data.search_duration:
		machine.transition_to(&"patrol")
		return
	if alien.is_at_target():
		_wait -= delta
		if _wait <= 0.0:
			_next_action()


## Wahrscheinlichkeit, als Nächstes ein Versteck zu prüfen.
func check_chance() -> float:
	var t: float = clampf(_elapsed / maxf(alien.data.search_duration, MIN_DURATION), 0.0, 1.0)
	var chance: float = lerpf(base_check_chance, max_check_chance, t)
	if _sensed_spot_near():
		chance += sensed_check_bonus
	return minf(chance, 1.0)


## Zufälliges ungeprüftes Versteck im Umkreis der Suchmitte (nicht das nächstgelegene,
## sonst wäre der Spind, zu dem der Spieler gelaufen ist, fast immer die erste Wahl).
func pick_random_spot() -> HidingSpot:
	var candidates: Array[HidingSpot] = []
	for node: Node in alien.get_tree().get_nodes_in_group(&"hiding_spots"):
		var spot: HidingSpot = node as HidingSpot
		# Nur Verstecke auf dem Deck der Suchmitte (P3-02): Ein Spind genau darüber zählt nicht.
		if spot != null and not checked.has(spot) and spot.global_position.distance_to(center) <= spot_radius \
				and Decks.same_deck(spot.global_position, center):
			candidates.append(spot)
	if candidates.is_empty():
		return null
	# Gewichtete Wahl: Verstecke, deren Insassen das Alien wahrnimmt, kommen öfter dran.
	var total: float = 0.0
	var weights: Array[float] = []
	for spot: HidingSpot in candidates:
		var w: float = sensed_spot_weight if is_sensed(spot) else 1.0
		weights.append(w)
		total += w
	var roll: float = rng().randf() * total
	for i: int in candidates.size():
		roll -= weights[i]
		if roll <= 0.0:
			return candidates[i]
	return candidates[candidates.size() - 1]


## Nimmt das Alien den Insassen dieses Verstecks wahr (Versteck unwirksam gegen seine Sinne)?
func is_sensed(spot: HidingSpot) -> bool:
	return spot.occupant != null and not spot.is_effective_against(alien.data)


func _sensed_spot_near() -> bool:
	for node: Node in alien.get_tree().get_nodes_in_group(&"hiding_spots"):
		var spot: HidingSpot = node as HidingSpot
		if spot != null and not checked.has(spot) and is_sensed(spot) and spot.global_position.distance_to(center) <= spot_radius \
				and Decks.same_deck(spot.global_position, center):
			return true
	return false


func _next_action() -> void:
	if spot_checks < max_spot_checks and rng().randf() < check_chance():
		var spot: HidingSpot = pick_random_spot()
		if spot != null:
			_go_check(spot)
			return
	alien.move_to(alien.random_point_near(center, wander_radius), alien.data.patrol_speed)
	_wait = rng().randf_range(wait_min, wait_max)


func _go_check(spot: HidingSpot) -> void:
	current_spot = spot
	spot_checks += 1
	_check_timer = check_time
	alien.move_to(spot.get_front_position(), alien.data.patrol_speed * spot_speed_factor)


## Spind, dessen Tür das Alien kürzlich gehört hat (oder null). Der Hinweis wird verbraucht.
func _take_suspect_spot() -> HidingSpot:
	var heard: Variant = alien.take_heard_locker(suspect_memory)
	if heard == null:
		return null
	var pos: Vector3 = heard as Vector3
	for node: Node in alien.get_tree().get_nodes_in_group(&"hiding_spots"):
		var spot: HidingSpot = node as HidingSpot
		if spot != null and spot.global_position.distance_to(pos) <= suspect_match_distance:
			return spot
	return null
