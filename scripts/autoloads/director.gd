extends Node
## Autoload Director v1 (P2-11): misst die Spannung (0-100) und gibt dem Alien Hinweise,
## nie die genaue Spielerposition.
## - Spannung steigt bei Jagd, Nähe und Sichtkontakt, sinkt mit Zeit ohne Begegnung.
## - Hohe Spannung länger als high_hold -> Atempause: Das Alien bekommt ein Ziel weit weg.
## - Niedrige Spannung länger als low_hold -> Besuch: Zielgebiet in der Nähe des Spielers.
## Läuft nur auf dem Host (Net.is_authority()).

signal phase_changed(phase: Phase)
signal hint_sent(kind: StringName, target: Vector3)

enum Phase { CALM, BUILDUP, PEAK, RELIEF }

const TENSION_MAX: float = 100.0
const HINT_NEAR: StringName = &"near"
const HINT_FAR: StringName = &"far"
const NEAR_PICK_ATTEMPTS: int = 8

@export_group("Tension")
@export var hunt_rate: float = 10.0
@export var proximity_rate: float = 12.0
@export var proximity_distance: float = 9.0
@export var sight_rate: float = 8.0
@export var sight_distance: float = 12.0
@export var decay_rate: float = 2.5
## So lange nach der letzten Begegnung sinkt die Spannung noch nicht.
@export var decay_delay: float = 4.0
@export_group("Phases")
@export var high_threshold: float = 70.0
@export var low_threshold: float = 15.0
@export var high_hold: float = 60.0
@export var low_hold: float = 90.0
@export var relief_duration: float = 45.0
## Zielgebiet beim Besuch: zufälliger Punkt in diesem Abstandsring um den Spieler.
@export var near_radius_min: float = 5.0
@export var near_radius_max: float = 9.0
## Wie weit (m) ein Deck Abstand zählt (P3-02): Ein Alien direkt unter dem Spieler ist nicht nah.
@export var deck_distance_penalty: float = 10.0
## Wie oft (s) der Director auswertet.
@export var tick_interval: float = 0.25

var tension: float = 0.0
var phase: Phase = Phase.CALM
var high_time: float = 0.0
var low_time: float = 0.0
var relief_left: float = 0.0
var last_hint: StringName = &""

var _player: Player = null
var _alien: Alien = null
var _level: GrayboxLevel = null
var _tick: float = 0.0
var _since_contact: float = 0.0
var _rng: RandomNumberGenerator = null


## Wird von Main bei jedem Run gerufen.
func setup(player: Player, alien: Alien, level: GrayboxLevel) -> void:
	_player = player
	_alien = alien
	_level = level
	tension = 0.0
	high_time = 0.0
	low_time = 0.0
	relief_left = 0.0
	last_hint = &""
	_since_contact = 0.0
	_rng = RunState.make_rng(hash("director"))
	_set_phase(Phase.CALM)


func _physics_process(delta: float) -> void:
	if not Net.is_authority() or not _is_active():
		return
	_tick -= delta
	if _tick > 0.0:
		return
	var dt: float = tick_interval - _tick
	_tick = tick_interval
	_update_tension(dt)
	_update_phase(dt)


func phase_name() -> String:
	return Phase.keys()[phase]


func _is_active() -> bool:
	# Beim Szenenwechsel (z. B. Pause -> Hauptmenü) hängen Spieler/Alien noch kurz außerhalb des
	# Baums; dann gibt es keine Welt mehr. Im Release-Build führte der Zugriff zum Absturz.
	return is_instance_valid(_player) and is_instance_valid(_alien) and is_instance_valid(_level) \
		and _player.is_inside_tree() and _alien.is_inside_tree() \
		and not _player.is_dead and _alien.ai_enabled


func _update_tension(dt: float) -> void:
	var gain: float = 0.0
	var d: float = _alien.flat_distance_to(_player.global_position) \
		+ Decks.deck_distance(_alien.global_position, _player.global_position) * deck_distance_penalty
	if _alien.current_state_name() == &"hunt":
		gain += hunt_rate
	if d < proximity_distance and not _player.is_hidden():
		gain += proximity_rate * (1.0 - d / proximity_distance)
	if d < sight_distance and _has_line_of_sight():
		gain += sight_rate
	if gain > 0.0:
		_since_contact = 0.0
		tension = minf(TENSION_MAX, tension + gain * dt)
	else:
		_since_contact += dt
		if _since_contact > decay_delay:
			tension = maxf(0.0, tension - decay_rate * dt)


func _update_phase(dt: float) -> void:
	if phase == Phase.RELIEF:
		relief_left -= dt
		if relief_left <= 0.0:
			_set_phase(Phase.BUILDUP)
		return
	high_time = high_time + dt if tension >= high_threshold else 0.0
	low_time = low_time + dt if tension <= low_threshold else 0.0
	if high_time >= high_hold:
		_send_far()
		return
	if low_time >= low_hold:
		_send_near()
		low_time = 0.0
	if tension >= high_threshold:
		_set_phase(Phase.PEAK)
	elif tension <= low_threshold:
		_set_phase(Phase.CALM)
	else:
		_set_phase(Phase.BUILDUP)


## Atempause: Ziel ist der Patrouillenpunkt, der am weitesten vom Spieler weg ist.
func _send_far() -> void:
	var best: Vector3 = _alien.global_position
	var best_d: float = -1.0
	for p: Vector3 in _level.get_patrol_points():
		var d: float = p.distance_to(_player.global_position)
		if d > best_d:
			best_d = d
			best = p
	high_time = 0.0
	relief_left = relief_duration
	tension = high_threshold * 0.5
	_set_phase(Phase.RELIEF)
	_alien.state_machine.transition_to(&"patrol", {"destination": best})
	_hint(HINT_FAR, best)


## Besuch: ein Punkt im Ring um den Spieler (nie die genaue Position), auf dem Navmesh.
func _send_near() -> void:
	var map: RID = _alien.get_world_3d().navigation_map
	var target: Vector3 = _player.global_position
	for i: int in NEAR_PICK_ATTEMPTS:
		var angle: float = _rng.randf_range(0.0, TAU)
		var r: float = _rng.randf_range(near_radius_min, near_radius_max)
		var p: Vector3 = _player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * r
		var snapped: Vector3 = NavigationServer3D.map_get_closest_point(map, p)
		if snapped.distance_to(_player.global_position) < near_radius_min * 0.5:
			continue
		# Nur Punkte, die das Alien auch erreicht (keine Navmesh-Inseln auf Maschinen).
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, _alien.global_position, snapped, true)
		if not path.is_empty() and path[path.size() - 1].distance_to(snapped) < 0.5:
			target = snapped
			break
	if _alien.current_state_name() != &"hunt":
		_alien.state_machine.transition_to(&"investigate", {"position": target, "perceived": 0.0})
	_hint(HINT_NEAR, target)


func _hint(kind: StringName, target: Vector3) -> void:
	last_hint = kind
	hint_sent.emit(kind, target)


func _has_line_of_sight() -> bool:
	var query := PhysicsRayQueryParameters3D.create(_alien.global_position + Vector3.UP, _player.global_position + Vector3.UP,
		StimulusBus.OCCLUSION_MASK)
	return _alien.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _set_phase(p: Phase) -> void:
	if p == phase:
		return
	phase = p
	phase_changed.emit(p)
