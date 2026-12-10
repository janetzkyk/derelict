class_name SpiderLegIK
extends SkeletonModifier3D
## Analytische IK für dreigliedrige Spinnenbeine (P2-17).
## Je Bein: Hüfte -> Knie -> Fußgelenk -> Spitze. Das Bein liegt immer in der senkrechten
## Ebene durch Hüfte und Fußziel, das Knie zeigt nach oben, das letzte Glied (Tarsus) steht
## schräg nach unten auf dem Boden. So kann kein Gelenk durch den Boden knicken.
## Allgemeine Löser (FABRIK/CCD) fanden bei diesem Modell oft verdrehte Lösungen.

## Winkel des letzten Glieds gegen die Waagrechte (Grad): steil = Spinne steht auf Zehenspitzen.
@export var tarsus_angle_deg: float = 55.0
## Anteil der Beinlänge, der höchstens gestreckt wird (verhindert Zittern bei voller Streckung).
@export var max_extension: float = 0.98

## Je Bein: Knochen-Indizes [Hüfte, Knie, Fußgelenk, Spitze].
var _bones: Array[PackedInt32Array] = []
## Je Bein: Ziel-Knoten (Weltposition der Fußspitze).
var _targets: Array[Node3D] = []
## Je Bein: Segmentlängen in Skelett-Koordinaten [Oberschenkel, Unterschenkel, Tarsus].
var _lengths: Array[PackedFloat32Array] = []


## Ein Bein anmelden. `chain` = vier Knochennamen von der Hüfte bis zur Spitze.
func add_leg(chain: PackedStringArray, target: Node3D) -> void:
	var skel: Skeleton3D = get_skeleton()
	var ids: PackedInt32Array = []
	for bone_name: String in chain:
		ids.append(skel.find_bone(bone_name))
	var lens: PackedFloat32Array = []
	for k: int in range(1, ids.size()):
		lens.append(skel.get_bone_global_pose(ids[k]).origin.distance_to(skel.get_bone_global_pose(ids[k - 1]).origin))
	_bones.append(ids)
	_targets.append(target)
	_lengths.append(lens)


func leg_count() -> int:
	return _bones.size()


func _process_modification_with_delta(_delta: float) -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel == null:
		return
	var to_skel: Transform3D = skel.global_transform.affine_inverse()
	# Welt-oben im Skelettraum (das Modell ist gedreht und skaliert importiert).
	var up: Vector3 = (to_skel.basis * Vector3.UP).normalized()
	for i: int in _bones.size():
		if not is_instance_valid(_targets[i]):
			continue
		_solve_leg(skel, i, to_skel * _targets[i].global_position, up)


func _solve_leg(skel: Skeleton3D, i: int, tip: Vector3, up: Vector3) -> void:
	var ids: PackedInt32Array = _bones[i]
	var l0: float = _lengths[i][0]
	var l1: float = _lengths[i][1]
	var l2: float = _lengths[i][2]
	var hip: Vector3 = skel.get_bone_global_pose(ids[0]).origin
	# Waagrechte Richtung Hüfte -> Ziel (in der Ebene senkrecht zu "oben").
	var flat: Vector3 = (tip - hip) - up * (tip - hip).dot(up)
	if flat.length() < 0.0001:
		flat = skel.get_bone_global_pose(ids[3]).origin - hip
		flat -= up * flat.dot(up)
	var out: Vector3 = flat.normalized()
	# Fußgelenk: vom Ziel aus schräg nach oben und zur Hüfte hin.
	var a: float = deg_to_rad(tarsus_angle_deg)
	var ankle: Vector3 = tip - out * l2 * cos(a) + up * l2 * sin(a)
	# Zwei-Glied-Lösung Hüfte -> Knie -> Fußgelenk, Knie nach oben.
	var to_ankle: Vector3 = ankle - hip
	var d: float = clampf(to_ankle.length(), absf(l0 - l1) + 0.0001, (l0 + l1) * max_extension)
	var e1: Vector3 = to_ankle.normalized()
	ankle = hip + e1 * d
	var bend: Vector3 = up - e1 * up.dot(e1)
	if bend.length() < 0.0001:
		bend = out
	bend = bend.normalized()
	var cos_hip: float = clampf((l0 * l0 + d * d - l1 * l1) / (2.0 * l0 * d), -1.0, 1.0)
	var knee: Vector3 = hip + e1 * l0 * cos_hip + bend * l0 * sqrt(1.0 - cos_hip * cos_hip)
	# Fußspitze aus dem gelösten Fußgelenk (bei Überstreckung landet sie etwas vor dem Ziel).
	var tip_reached: Vector3 = ankle + (tip - ankle).normalized() * l2
	_aim_bone(skel, ids[0], ids[1], knee)
	_aim_bone(skel, ids[1], ids[2], ankle)
	_aim_bone(skel, ids[2], ids[3], tip_reached)


## Dreht Knochen `bone` (kleinste Drehung), sodass sein Kind `child` auf `point` zeigt.
func _aim_bone(skel: Skeleton3D, bone: int, child: int, point: Vector3) -> void:
	var pose: Transform3D = skel.get_bone_global_pose(bone)
	var current: Vector3 = skel.get_bone_global_pose(child).origin - pose.origin
	var wanted: Vector3 = point - pose.origin
	if current.length() < 0.000001 or wanted.length() < 0.000001:
		return
	var rot: Quaternion = Quaternion(current.normalized(), wanted.normalized())
	pose.basis = Basis(rot) * pose.basis
	skel.set_bone_global_pose(bone, pose)
