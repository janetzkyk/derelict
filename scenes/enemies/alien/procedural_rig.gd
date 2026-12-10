class_name ProceduralRig
extends Node3D
## Prozedurale Animation des Lauschers (P2-17), ohne Hand-Keyframes:
## - Skeleton3D mit Rumpf, Hals, Kopf und `leg_count` Beinen (Hüfte -> Knie -> Fuß).
## - Je Bein ein TwoBoneIK3D-Eintrag; das Ziel ist ein Fußpunkt in Weltkoordinaten, den ein
##   Raycast auf den Boden setzt. Füße bleiben stehen, bis der Rumpf zu weit weg ist, dann
##   macht das Bein einen Bogen-Schritt (Dreifuß-Gang: zwei Gruppen wechseln sich ab).
## - LookAtModifier3D dreht den Kopf zur Geräuschquelle (Alien.get_look_point()).
## - Leichtes Wippen des Rumpfes abhängig von der Geschwindigkeit.
## Zwei Betriebsarten:
## - `model_scene` gesetzt (Lauscher = Spinne von Quaternius, CC0): das Modell bringt sein
##   Skelett mit; je Bein löst SpiderLegIK (analytisch, Knie oben) die Kette von
##   `leg_root_bones[i]` bis `leg_end_bones[i]`, Kopf und Rumpf über `head_bone_name` / `body_bone_name`.
##   Schrittregeln halten jeden Fuß in Reichweite und im Schwenkbereich seiner Hüfte.
## - ohne Modell: Platzhalter aus Kapseln mit eigenem Skelett und TwoBoneIK3D. # ASSET:

const WORLD_MASK: int = 1
const ROOT_BONE: String = "body"
const NECK_BONE: String = "neck"
const HEAD_BONE: String = "head"
## Kopf-Achse nach vorn (-Z) im LookAtModifier3D-Enum (+X,-X,+Y,-Y,+Z,-Z).
const FORWARD_NEG_Z: int = 5
## Wie weit (m) ein Knie unter der Linie Hüfte -> Fuß liegen darf, bevor es als verdreht gilt.
const KNEE_TOLERANCE: float = 0.03
## Die Fußspitze darf so weit (m) im Boden stecken (Spitze des Modells ist dünn).
const TIP_TOLERANCE: float = 0.02
const PRIMARY_AXIS_Y: int = 1
const RAY_UP: float = 1.2
const RAY_DOWN: float = 3.0
## Mindestgeschwindigkeit, ab der vorausgegriffen wird.
const MOVING_SPEED: float = 0.2
const TWITCH_SALT: int = 613

@export_group("Modell")
## Modell mit Skelett (FBX/glTF). Leer = Kapsel-Platzhalter.
@export var model_scene: PackedScene
@export var model_scale: float = 0.45
## Drehung um Y, damit die Vorderseite des Modells nach -Z zeigt.
@export var model_yaw_deg: float = 180.0
## Je Bein: erster Knochen der Kette und Fußspitze. Reihenfolge: links/rechts je Reihe,
## von vorn nach hinten (für den Wechselgang).
@export var leg_root_bones: PackedStringArray = []
@export var leg_end_bones: PackedStringArray = []
@export var body_bone_name: String = "Body"
@export var head_bone_name: String = "Head"
@export var head_end_bone_name: String = "Head_end"
## Füße etwas weiter nach außen setzen als in der Ruhepose (Faktor auf den Abstand zur Mitte).
@export var model_foot_spread: float = 0.9
## Winkel des letzten Beinglieds gegen den Boden (Grad), siehe SpiderLegIK.
@export var tarsus_angle_deg: float = 55.0
## Kürzeste erlaubte Reichweite eines Fußes, relativ zur Modell-Haltung.
@export var min_reach_factor: float = 0.8
## Wie weit (Grad) ein Fuß um die Hüfte aus seiner Ruherichtung schwenken darf.
@export var max_swing_deg: float = 40.0
## Wie weit die Beinkette höchstens gestreckt wird (1 = ganz gerade).
@export var max_stretch: float = 0.95
@export_group("Platzhalter")
@export var leg_count: int = 6
@export var body_height: float = 1.0
@export var hip_spread: float = 0.32
## Abstand der Hüften entlang der Körperachse.
@export var hip_spacing: float = 0.42
## Wie weit die Füße seitlich und längs vom Körper stehen.
@export var foot_spread: float = 1.0
@export var foot_length_factor: float = 1.35
@export var knee_lift: float = 0.45
@export_group("Schritte")
## Abstand Fuß -> Wunschpunkt, ab dem ein Schritt beginnt.
@export var step_threshold: float = 0.45
@export var step_time: float = 0.18
@export var step_height: float = 0.25
## Vorausgriff in Laufrichtung (Sekunden x Geschwindigkeit).
@export var step_lead: float = 0.12
@export_group("Wippen und Kopf")
@export var bob_amplitude: float = 0.05
@export var bob_frequency: float = 9.0
@export var head_turn_duration: float = 0.2
@export var head_limit_deg: float = 80.0
## Zucken im Stand: alle paar Sekunden ruckt der Kopf kurz zur Seite.
@export var twitch_interval_min: float = 2.0
@export var twitch_interval_max: float = 5.0
@export var twitch_time: float = 0.35
@export var twitch_offset: float = 1.6
@export_group("Zustände")
## Hunt: schnelle, hektische Schritte (Faktor auf Schrittzeit) und weiter ausgreifend.
@export var hunt_step_time_factor: float = 0.6
@export var hunt_step_threshold_factor: float = 1.3
@export var hunt_bob_factor: float = 1.8
## Patrol: langsam und tastend (kurze Schritte, höher angehoben).
@export var patrol_step_threshold_factor: float = 0.8
@export var patrol_step_height_factor: float = 1.3
@export var build_placeholder_meshes: bool = true
@export var limb_radius: float = 0.06

var skeleton: Skeleton3D = null
## Je Bein: Weltposition des Fußes (geplant oder im Schritt).
var feet: Array[Vector3] = []

var _alien: Alien = null
var _ik: TwoBoneIK3D = null
var _look: LookAtModifier3D = null
var _look_target: Marker3D = null
var _targets: Array[Marker3D] = []
var _home: Array[Vector3] = []
var _step_from: Array[Vector3] = []
var _step_to: Array[Vector3] = []
var _step_t: Array[float] = []
var _root_bone: int = -1
## Kopfknochen und Wipp-Richtung im Skelettraum (Modell: Blender-Achsen).
var _head_bone_name: String = HEAD_BONE
var _bob_axis: Vector3 = Vector3.UP
## Das instanziierte Modell (null = Platzhalter).
var model_instance: Node3D = null
var _root_rest: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
## Eigene Zufallsquelle (rein kosmetisch, verändert die KI-Zufallsfolge nicht).
var _rng: RandomNumberGenerator = null
var _twitch_timer: float = 3.0
var _twitch_left: float = 0.0
var _twitch_point: Vector3 = Vector3.ZERO
var _step_time_now: float = 0.18
var _step_threshold_now: float = 0.45
var _step_height_now: float = 0.25
var _bob_factor_now: float = 1.0
var _ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
## Je Bein waagrechter Abstand Hüfte -> Fußspitze in der Modell-Haltung (nur Modell).
var _rest_reach: PackedFloat32Array = []
## Je Bein größte waagrechte Reichweite (nur Modell).
var _max_reach: PackedFloat32Array = []
## Je Bein die Knochen der Kette von der Hüfte bis zur Spitze (nur Modell).
var _leg_joint_names: Array[PackedStringArray] = []
## Knochenname -> BoneAttachment3D (eine Anbindung pro Knochen).
var _attachments: Dictionary = {}


func _ready() -> void:
	_alien = owner as Alien
	_rng = RunState.make_rng(TWITCH_SALT)
	if model_scene != null and not leg_end_bones.is_empty():
		_setup_model()
	else:
		_build_skeleton()
		_build_ik()
		_build_look()
		if build_placeholder_meshes:
			_build_meshes()
	_ray.collision_mask = WORLD_MASK
	if _alien != null:
		_ray.exclude = [_alien.get_rid()]
	_last_pos = global_position
	_plant_all.call_deferred()


func _physics_process(delta: float) -> void:
	var velocity: Vector3 = (global_position - _last_pos) / maxf(delta, 0.0001)
	velocity.y = 0.0
	_last_pos = global_position
	_apply_state_style()
	_update_bob(velocity, delta)
	_update_steps(velocity, delta)
	_update_look(velocity, delta)


## Weltpose des Kopfes nach IK/LookAt (über die Knochen-Anbindung, die die
## modifizierte Pose übernimmt).
func get_head_transform() -> Transform3D:
	return _attachment(_head_bone_name).global_transform


## Blickrichtung des Kopfes in Weltkoordinaten (Vorwärtsachse des Kopfknochens).
func get_head_forward() -> Vector3:
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var basis: Basis = get_head_transform().basis
	return (basis * axes[_look.forward_axis if _look != null else FORWARD_NEG_Z]).normalized()


## Prüfwerte für die Beinhaltung (Tests): kleinster Abstand eines Gelenks über dem Boden
## unter ihm und Zahl der Knie, die unter der Linie Hüfte -> Fuß liegen (falsch herum geknickt).
func leg_pose_report() -> Dictionary:
	var min_clearance: float = INF
	var bad_knees: int = 0
	for names: PackedStringArray in _leg_joint_names:
		var hip: Vector3 = _attachment(names[0]).global_position
		var tip: Vector3 = _attachment(names[names.size() - 1]).global_position
		for j: int in range(1, names.size() - 1):
			var p: Vector3 = _attachment(names[j]).global_position
			min_clearance = minf(min_clearance, p.y - _ground_point(p).y)
			if j != 1:
				continue   # nur das Knie (erstes Gelenk nach der Hüfte) muss oben liegen
			var t: float = clampf(Vector2(p.x - hip.x, p.z - hip.z).length() / maxf(Vector2(tip.x - hip.x, tip.z - hip.z).length(), 0.001), 0.0, 1.0)
			if p.y < lerpf(hip.y, tip.y, t) - KNEE_TOLERANCE:
				bad_knees += 1
	var tip_error: float = 0.0
	for i: int in _leg_joint_names.size():
		var names: PackedStringArray = _leg_joint_names[i]
		var tip_p: Vector3 = _attachment(names[names.size() - 1]).global_position
		min_clearance = minf(min_clearance, tip_p.y - _ground_point(tip_p).y + TIP_TOLERANCE)
		tip_error = maxf(tip_error, tip_p.distance_to(_targets[i].global_position))
	return {"min_clearance": min_clearance, "bad_knees": bad_knees, "tip_error": tip_error}


## Modell so anheben, dass die Fußspitzen der Ruhepose genau auf dem Boden (y = 0) stehen.
func _lift_model_to_feet() -> void:
	var sum_y: float = 0.0
	for end_name: String in leg_end_bones:
		sum_y += to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(end_name)).origin).y
	model_instance.position.y -= sum_y / maxf(leg_end_bones.size(), 1)


## Reichweiten von Bein `i` (waagrecht, Welt-Meter): Ruhe-Abstand und größte Reichweite, bei der
## das Fußgelenk mit schrägem Tarsus noch erreichbar ist.
func _add_reach_limits(i: int) -> void:
	var names: PackedStringArray = _leg_joint_names[i]
	var hip: Vector3 = _bone_world(names[0])
	var tip: Vector3 = _bone_world(names[names.size() - 1])
	_rest_reach.append(Vector2(tip.x - hip.x, tip.z - hip.z).length() * model_foot_spread)
	var upper: float = _bone_world(names[1]).distance_to(hip) + _bone_world(names[2]).distance_to(_bone_world(names[1]))
	var tarsus: float = tip.distance_to(_bone_world(names[2]))
	var a: float = deg_to_rad(tarsus_angle_deg)
	var ankle_h: float = to_local(hip).y - tarsus * sin(a)
	_max_reach.append(sqrt(maxf(pow(upper * max_stretch, 2.0) - ankle_h * ankle_h, 0.01)) + tarsus * cos(a))


## Weltposition eines Knochens in der Ausgangspose (vor IK).
func _bone_world(bone_name: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).origin


## Knochennamen von `root` bis `end` (einschließlich), über die Elternkette gesucht.
func _chain_bone_names(root: String, end: String) -> PackedStringArray:
	var names: PackedStringArray = []
	var idx: int = skeleton.find_bone(end)
	var root_idx: int = skeleton.find_bone(root)
	while idx >= 0:
		names.insert(0, skeleton.get_bone_name(idx))
		if idx == root_idx:
			break
		idx = skeleton.get_bone_parent(idx)
	return names


## true, wenn ein echtes Modell statt des Kapsel-Platzhalters benutzt wird.
func uses_model() -> bool:
	return model_instance != null


## true, solange Bein `i` in der Luft ist.
func is_stepping(i: int) -> bool:
	return _step_t[i] >= 0.0


## Setzt alle Füße sofort auf den Boden unter ihren Ruhepunkten (Spawn, Teleport).
func _plant_all() -> void:
	for i: int in leg_count:
		feet[i] = _ground_point(global_transform * _home[i])
		_step_t[i] = -1.0
		_targets[i].global_position = feet[i]


func _update_steps(velocity: Vector3, delta: float) -> void:
	var lead: Vector3 = velocity * step_lead if velocity.length() > MOVING_SPEED else Vector3.ZERO
	for i: int in leg_count:
		if is_stepping(i):
			_step_t[i] = minf(1.0, _step_t[i] + delta / _step_time_now)
			var t: float = _step_t[i]
			# Bogen über Kanten: mindestens so hoch wie der Höhenunterschied plus Schritthöhe.
			var arc: float = maxf(_step_height_now, _step_to[i].y - _step_from[i].y + _step_height_now)
			feet[i] = _step_from[i].lerp(_step_to[i], t) + Vector3.UP * sin(t * PI) * arc
			if t >= 1.0:
				feet[i] = _step_to[i]
				_step_t[i] = -1.0
		else:
			var wish: Vector3 = _ground_point(global_transform * _home[i] + lead)
			# Zu nah an der Hüfte -> Bein müsste unnatürlich einknicken: sofort umsetzen.
			var cramped: bool = false
			if not _rest_reach.is_empty():
				var reach: float = _reach_of(i, feet[i])
				cramped = reach < _rest_reach[i] * min_reach_factor or reach > _max_reach[i] \
					or absf(_swing_of(i, feet[i])) > deg_to_rad(max_swing_deg)
			if (feet[i].distance_to(wish) > _step_threshold_now or cramped) and (cramped or not _other_group_stepping(i)):
				_step_from[i] = feet[i]
				_step_to[i] = wish
				_step_t[i] = 0.0
		_targets[i].global_position = _clamp_reach(i, feet[i])


## Waagrechter Abstand Hüfte -> Punkt für Bein `i` (nur Modell).
func _reach_of(i: int, p: Vector3) -> float:
	var hip: Vector3 = _attachment(_leg_joint_names[i][0]).global_position
	return Vector2(p.x - hip.x, p.z - hip.z).length()


## IK-Ziel nie näher als die Mindestreichweite an die Hüfte lassen (sonst Fußgelenk im Boden).
func _clamp_reach(i: int, p: Vector3) -> Vector3:
	if _rest_reach.is_empty():
		return p
	var hip: Vector3 = _attachment(_leg_joint_names[i][0]).global_position
	var flat: Vector2 = Vector2(p.x - hip.x, p.z - hip.z)
	var min_reach: float = _rest_reach[i] * min_reach_factor
	var max_reach: float = _max_reach[i]
	var swing: float = _swing_of(i, p)
	var limit: float = deg_to_rad(max_swing_deg)
	if flat.length() >= min_reach and flat.length() <= max_reach and absf(swing) <= limit:
		return p
	# Richtung auf den erlaubten Schwenkbereich um die Ruherichtung begrenzen, Länge auf die Reichweite.
	var home_dir: Vector2 = _home_dir(i)
	var dir: Vector2 = home_dir.rotated(clampf(swing, -limit, limit))
	flat = dir * clampf(flat.length(), min_reach, max_reach)
	return Vector3(hip.x + flat.x, p.y, hip.z + flat.y)


## Waagrechte Ruherichtung Hüfte -> Fuß von Bein `i` in Weltkoordinaten (x, z).
func _home_dir(i: int) -> Vector2:
	var hip: Vector3 = _attachment(_leg_joint_names[i][0]).global_position
	var home: Vector3 = global_transform * _home[i]
	return Vector2(home.x - hip.x, home.z - hip.z).normalized()


## Schwenkwinkel (rad) des Punkts `p` gegenüber der Ruherichtung von Bein `i`.
func _swing_of(i: int, p: Vector3) -> float:
	var hip: Vector3 = _attachment(_leg_joint_names[i][0]).global_position
	var flat: Vector2 = Vector2(p.x - hip.x, p.z - hip.z)
	if flat.length() < 0.001:
		return 0.0
	return _home_dir(i).angle_to(flat)


## Dreifuß-Gang: gerade und ungerade Gruppen wechseln sich ab (links/rechts versetzt).
func _other_group_stepping(i: int) -> bool:
	var group: int = _group(i)
	for j: int in leg_count:
		if j != i and _group(j) != group and is_stepping(j):
			return true
	return false


func _group(i: int) -> int:
	@warning_ignore("integer_division")
	var row: int = i / 2
	return (row + i) % 2


func _ground_point(p: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_ray.from = p + Vector3.UP * RAY_UP
	_ray.to = p + Vector3.DOWN * RAY_DOWN
	var hit: Dictionary = space.intersect_ray(_ray)
	if hit.is_empty():
		return Vector3(p.x, global_position.y, p.z)
	return hit["position"] as Vector3


func _update_bob(velocity: Vector3, delta: float) -> void:
	var speed: float = velocity.length()
	_bob_phase = fmod(_bob_phase + delta * bob_frequency * clampf(speed, 0.0, 3.0), TAU)
	var amount: float = clampf(speed / 3.0, 0.0, 1.0) * bob_amplitude * _bob_factor_now
	skeleton.set_bone_pose_position(_root_bone, _root_rest + _bob_axis * sin(_bob_phase) * amount)


## Gangart nach KI-Zustand: Patrol tastend, Hunt hektisch.
func _apply_state_style() -> void:
	var state: StringName = _alien.current_state_name() if _alien != null else &""
	_step_time_now = step_time
	_step_threshold_now = step_threshold
	_step_height_now = step_height
	_bob_factor_now = 1.0
	if state == &"hunt":
		_step_time_now = step_time * hunt_step_time_factor
		_step_threshold_now = step_threshold * hunt_step_threshold_factor
		_bob_factor_now = hunt_bob_factor
	elif state == &"patrol":
		_step_threshold_now = step_threshold * patrol_step_threshold_factor
		_step_height_now = step_height * patrol_step_height_factor


func _update_look(velocity: Vector3, delta: float) -> void:
	var point: Variant = _alien.get_look_point() if _alien != null else null
	if point != null:
		_look_target.global_position = point as Vector3
		return
	var ahead: Vector3 = global_transform * Vector3(0.0, body_height + 0.7, -3.0)
	# Zucken im Stand: Kopf ruckt kurz zu einem zufälligen Punkt.
	if velocity.length() < MOVING_SPEED:
		_twitch_timer -= delta
		if _twitch_timer <= 0.0:
			_twitch_timer = _rng.randf_range(twitch_interval_min, twitch_interval_max)
			_twitch_left = twitch_time
			_twitch_point = ahead + global_transform.basis * Vector3(_rng.randf_range(-1.0, 1.0) * twitch_offset, _rng.randf_range(-0.3, 0.5), 0.0)
	if _twitch_left > 0.0:
		_twitch_left -= delta
		_look_target.global_position = _twitch_point
	else:
		_look_target.global_position = ahead


# --- Aufbau --------------------------------------------------------------------

func _build_skeleton() -> void:
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	add_child(skeleton)
	_root_bone = _add_bone(ROOT_BONE, -1, Vector3(0.0, body_height, 0.0))
	_root_rest = Vector3(0.0, body_height, 0.0)
	var neck: int = _add_bone(NECK_BONE, _root_bone, Vector3(0.0, 0.5, -0.3))
	_add_bone(HEAD_BONE, neck, Vector3(0.0, 0.25, -0.2))
	@warning_ignore("integer_division")
	var rows: int = leg_count / 2
	for i: int in leg_count:
		@warning_ignore("integer_division")
		var row: int = i / 2
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = (row - (rows - 1) * 0.5) * hip_spacing
		var hip: int = _add_bone("hip_%d" % i, _root_bone, Vector3(side * hip_spread, -0.05, z))
		var knee: int = _add_bone("knee_%d" % i, hip, Vector3(side * knee_lift, knee_lift, 0.0))
		_add_bone("foot_%d" % i, knee, Vector3(side * (foot_spread - hip_spread - knee_lift), -(body_height + knee_lift - 0.05), z * (foot_length_factor - 1.0)))
		_home.append(Vector3(side * foot_spread, 0.0, z * foot_length_factor))
		feet.append(Vector3.ZERO)
		_step_from.append(Vector3.ZERO)
		_step_to.append(Vector3.ZERO)
		_step_t.append(-1.0)


func _add_bone(bone_name: String, parent: int, offset: Vector3) -> int:
	var idx: int = skeleton.add_bone(bone_name)
	if parent >= 0:
		skeleton.set_bone_parent(idx, parent)
	skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, offset))
	skeleton.set_bone_pose_position(idx, offset)
	return idx


func _build_ik() -> void:
	_ik = TwoBoneIK3D.new()
	_ik.name = "LegIK"
	skeleton.add_child(_ik)
	_ik.set_setting_count(leg_count)
	for i: int in leg_count:
		var target := Marker3D.new()
		target.name = "FootTarget%d" % i
		target.top_level = true
		add_child(target)
		_targets.append(target)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var pole := Marker3D.new()
		pole.name = "Pole%d" % i
		var hip_pos: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("hip_%d" % i)).origin
		add_child(pole)
		pole.position = hip_pos + Vector3(side * 0.8, 1.2, 0.0)
		_ik.set_root_bone_name(i, "hip_%d" % i)
		_ik.set_middle_bone_name(i, "knee_%d" % i)
		_ik.set_end_bone_name(i, "foot_%d" % i)
		_ik.set_target_node(i, _ik.get_path_to(target))
		_ik.set_pole_node(i, _ik.get_path_to(pole))


func _build_look() -> void:
	_look_target = Marker3D.new()
	_look_target.name = "LookTarget"
	_look_target.top_level = true
	add_child(_look_target)
	_look = LookAtModifier3D.new()
	_look.name = "HeadLook"
	skeleton.add_child(_look)
	_look.bone_name = _head_bone_name
	_look.forward_axis = _head_forward_axis()
	_look.primary_rotation_axis = _head_up_axis()
	_look.use_secondary_rotation = true
	_look.duration = head_turn_duration
	_look.use_angle_limitation = true
	_look.symmetry_limitation = true
	_look.primary_limit_angle = deg_to_rad(head_limit_deg) * 2.0
	_look.secondary_limit_angle = deg_to_rad(head_limit_deg)
	_look.target_node = _look.get_path_to(_look_target)
	# Kopf-Anbindung gleich anlegen, damit sie ab dem ersten Skelett-Update die Pose mitführt.
	_attachment(_head_bone_name)


## Platzhalter-Körper: Kapseln an den Knochen (BoneAttachment3D). # ASSET:
func _build_meshes() -> void:
	for i: int in leg_count:
		_segment("hip_%d" % i, "knee_%d" % i)
		_segment("knee_%d" % i, "foot_%d" % i)


## Kapsel von Knochen `from` bis zu dessen Kind `to`, hängt an `from`.
func _segment(from: String, to: String) -> void:
	var attach := BoneAttachment3D.new()
	attach.bone_name = from
	skeleton.add_child(attach)
	var child_offset: Vector3 = skeleton.get_bone_rest(skeleton.find_bone(to)).origin
	var mesh := CapsuleMesh.new()
	mesh.radius = limb_radius
	mesh.height = child_offset.length() + limb_radius * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	attach.add_child(mi)
	# Kapsel (Y-Achse) entlang des Knochens ausrichten.
	var dir: Vector3 = child_offset.normalized()
	var axis: Vector3 = Vector3.UP.cross(dir)
	var basis: Basis = Basis.IDENTITY if axis.length() < 0.001 else Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	mi.transform = Transform3D(basis, child_offset * 0.5)


## Hängt vorhandene Meshes (Kopf, Ohren, Rumpf) an einen Knochen, ohne dass sie springen.
func attach_to_bone(node: Node3D, bone_name: String) -> void:
	var attach: BoneAttachment3D = _attachment(bone_name)
	var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(bone_name))
	var local: Transform3D = rest.affine_inverse() * transform.affine_inverse() * node.transform
	node.get_parent().remove_child(node)
	attach.add_child(node)
	node.transform = local


func _attachment(bone_name: String) -> BoneAttachment3D:
	if _attachments.has(bone_name):
		return _attachments[bone_name] as BoneAttachment3D
	var attach := BoneAttachment3D.new()
	attach.name = "At_%s" % bone_name
	attach.bone_name = bone_name
	skeleton.add_child(attach)
	_attachments[bone_name] = attach
	return attach



# --- Modell (Spinne) -----------------------------------------------------------

func _setup_model() -> void:
	model_instance = model_scene.instantiate() as Node3D
	model_instance.name = "Model"
	add_child(model_instance)
	model_instance.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(model_yaw_deg)).scaled(Vector3.ONE * model_scale), Vector3.ZERO)
	skeleton = model_instance.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Eigene Animationen des Modells laufen nicht dauerhaft; der Jumpscare spielt den Angriff.
	var anim: AnimationPlayer = model_instance.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	if anim != null:
		anim.stop()
		anim.autoplay = ""
	_head_bone_name = head_bone_name
	_lift_model_to_feet()
	_root_bone = skeleton.find_bone(body_bone_name)
	# Ausgangspose ist die importierte Pose (weicht beim FBX von der Ruhepose ab), nicht die Rest-Pose.
	_root_rest = skeleton.get_bone_pose_position(_root_bone)
	# Wipp-Richtung: Welt-oben in den Elternraum des Rumpfknochens, 1 m -> Skeletteinheiten.
	var parent_global: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(_root_bone))
	_bob_axis = parent_global.basis.inverse() * Vector3.UP
	var body_world: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(_root_bone).origin
	body_height = to_local(body_world).y
	leg_count = leg_end_bones.size()
	var ik := SpiderLegIK.new()
	ik.name = "LegIK"
	ik.tarsus_angle_deg = tarsus_angle_deg
	skeleton.add_child(ik)
	for i: int in leg_count:
		var target := Marker3D.new()
		target.name = "FootTarget%d" % i
		target.top_level = true
		add_child(target)
		_targets.append(target)
		_leg_joint_names.append(_chain_bone_names(leg_root_bones[i], leg_end_bones[i]))
		ik.add_leg(_leg_joint_names[i], target)
		for bone: String in _leg_joint_names[i]:
			_attachment(bone)
		var tip: Vector3 = to_local(_bone_world(leg_end_bones[i]))
		_home.append(Vector3(tip.x * model_foot_spread, 0.0, tip.z * model_foot_spread))
		feet.append(Vector3.ZERO)
		_step_from.append(Vector3.ZERO)
		_step_to.append(Vector3.ZERO)
		_step_t.append(-1.0)
		_add_reach_limits(i)
	_build_look()


## Achse des Kopfknochens, die nach vorn zeigt (Richtung Head -> Head_end), als
## LookAtModifier3D-Enum (+X,-X,+Y,-Y,+Z,-Z).
func _head_forward_axis() -> int:
	var end_idx: int = skeleton.find_bone(head_end_bone_name) if model_instance != null else -1
	if end_idx < 0:
		return FORWARD_NEG_Z
	var local_dir: Vector3 = skeleton.get_bone_rest(end_idx).origin.normalized()
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var best: int = 0
	for i: int in axes.size():
		if local_dir.dot(axes[i]) > local_dir.dot(axes[best]):
			best = i
	return best


## Achse des Kopfknochens, die am ehesten nach Welt-oben zeigt (Drehachse links/rechts).
func _head_up_axis() -> int:
	if model_instance == null:
		return PRIMARY_AXIS_Y
	var head: Transform3D = skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(_head_bone_name))
	var up: Vector3 = (head.basis.inverse() * Vector3.UP).abs()
	if up.x >= up.y and up.x >= up.z:
		return 0
	return PRIMARY_AXIS_Y if up.y >= up.z else 2
