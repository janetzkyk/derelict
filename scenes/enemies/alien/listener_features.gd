class_name ListenerFeatures
extends Node3D
## Erkennungsmerkmale des Lauschers nach Art Direction 4.1 (AP-09):
## - nasses, fast schwarzes Chitin auf dem Modell (Glanzlinien im Lampenstrahl),
## - zwei dünne, durchscheinende Hörmembranen seitlich am Kopf, die sich beim Lauschen
##   (Investigate/Search) aufstellen,
## - vier Mandibeln vorn am Kopf, die im Jumpscare radial aufklappen; die Membranen spreizen
##   sich dann wie ein Kragen.
## Die Teile folgen jedes Bild der Kopfpose des ProceduralRig (top_level), unabhängig von
## Knochenachsen und Modell-Skalierung. # ASSET: entfällt, wenn ein Modell mit eigenen
## Membranen und Mandibeln kommt (dann nur noch das Material).

const LISTEN_STATES: Array[StringName] = [&"investigate", &"search"]
const MANDIBLE_COUNT: int = 4
const FAN_RIBS: int = 6

## Rig des Aliens (Kopfpose) und Alien (Zustand).
@export var rig: ProceduralRig
@export var alien: Alien
@export_group("Materialien")
@export var chitin_material: Material
@export var membrane_material: Material
@export_group("Kopf")
## Abstand des Merkmal-Ursprungs vor dem Kopfknochen (Meter).
@export var head_forward_offset: float = 0.12
@export var head_up_offset: float = 0.02
@export_group("Membranen")
@export var membrane_radius: float = 0.45
@export var membrane_side_offset: float = 0.11
## Winkel gegen den Kopf: angelegt, lauschend, Jumpscare-Kragen (Grad).
@export var membrane_folded_deg: float = 12.0
@export var membrane_listen_deg: float = 70.0
@export var membrane_collar_deg: float = 100.0
@export var membrane_speed: float = 5.0
@export_group("Mandibeln")
@export var mandible_length: float = 0.42
@export var mandible_width: float = 0.1
@export var mandible_ring_radius: float = 0.08
@export var mandible_closed_deg: float = 8.0
@export var mandible_open_deg: float = 72.0
@export var mandible_speed: float = 14.0

var _membranes: Array[Node3D] = []
var _mandibles: Array[Node3D] = []
var _membrane_angle: float = 0.0
var _mandible_angle: float = 0.0
var _jumpscare: bool = false


func _ready() -> void:
	top_level = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_membrane_angle = membrane_folded_deg
	_mandible_angle = mandible_closed_deg
	_build_membranes()
	_build_mandibles()
	_apply_chitin.call_deferred()


func _process(delta: float) -> void:
	if rig == null or not rig.uses_model():
		visible = false
		return
	var target_membrane: float = membrane_folded_deg
	if _jumpscare:
		target_membrane = membrane_collar_deg
	elif is_listening():
		target_membrane = membrane_listen_deg
	_membrane_angle = move_toward(_membrane_angle, target_membrane, membrane_speed * rad_to_deg(1.0) * delta)
	var target_mandible: float = mandible_open_deg if _jumpscare else mandible_closed_deg
	_mandible_angle = move_toward(_mandible_angle, target_mandible, mandible_speed * rad_to_deg(1.0) * delta)
	_follow_head()
	_pose_parts()


## Lauscht der Lauscher gerade (Membranen aufgestellt)?
func is_listening() -> bool:
	return alien != null and LISTEN_STATES.has(alien.current_state_name())


## Jumpscare-Merkmal: Mandibeln auf, Membranen als Kragen (Main/Jumpscare über Alien).
func set_jumpscare_pose(on: bool) -> void:
	_jumpscare = on


## Öffnung 0..1 der Mandibeln und Membranen (für Tests).
func get_mandible_opening() -> float:
	return inverse_lerp(mandible_closed_deg, mandible_open_deg, _mandible_angle)


func get_membrane_opening() -> float:
	return inverse_lerp(membrane_folded_deg, membrane_listen_deg, _membrane_angle)


func get_part_count() -> int:
	return _membranes.size() + _mandibles.size()


func _follow_head() -> void:
	var head: Transform3D = rig.get_head_transform()
	var forward: Vector3 = rig.get_head_forward()
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length_squared() < 0.0001:
		flat = -rig.global_transform.basis.z
	var basis := Basis.looking_at(forward if absf(forward.dot(Vector3.UP)) < 0.98 else flat, Vector3.UP)
	global_transform = Transform3D(basis, head.origin + forward * head_forward_offset + Vector3.UP * head_up_offset)


func _pose_parts() -> void:
	for i: int in _membranes.size():
		var side: float = -1.0 if i == 0 else 1.0
		# Fächer liegt in der Kopfebene nach hinten; Aufstellen dreht um die Längsachse.
		_membranes[i].basis = Basis(Vector3.BACK, side * deg_to_rad(90.0 - _membrane_angle))
	for i: int in _mandibles.size():
		var around: float = TAU * (float(i) + 0.5) / float(MANDIBLE_COUNT)
		var radial := Vector3(cos(around), sin(around), 0.0)
		var hinge: Vector3 = radial.cross(Vector3.FORWARD).normalized()
		# Grundhaltung: nach vorn (-Z), um die Scharnierachse nach außen geklappt.
		_mandibles[i].basis = Basis(hinge, -deg_to_rad(_mandible_angle))
		_mandibles[i].position = radial * mandible_ring_radius


func _build_membranes() -> void:
	var fan: ArrayMesh = _make_fan_mesh()
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "MembranePivot%s" % ("L" if side < 0.0 else "R")
		pivot.position = Vector3(side * membrane_side_offset, 0.0, 0.05)
		add_child(pivot)
		var mesh := MeshInstance3D.new()
		mesh.name = "Membrane"
		mesh.mesh = fan
		mesh.material_override = membrane_material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.scale = Vector3(side, 1.0, 1.0)
		pivot.add_child(mesh)
		_membranes.append(pivot)


## Fächer in der XZ-Ebene: Spitze im Ursprung, Bogen nach hinten (+Z) und außen (+X),
## gezackter Rand zwischen den Rippen.
func _make_fan_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = FAN_RIBS * 2
	var prev := Vector3.ZERO
	for i: int in steps + 1:
		var a: float = lerpf(deg_to_rad(10.0), deg_to_rad(80.0), float(i) / float(steps))
		var r: float = membrane_radius * (1.0 if i % 2 == 0 else 0.82)
		var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
		if i > 0:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, 0.0))
			st.add_vertex(Vector3.ZERO)
			st.set_uv(Vector2(0.0, 1.0))
			st.add_vertex(prev)
			st.set_uv(Vector2(1.0, 1.0))
			st.add_vertex(p)
		prev = p
	return st.commit()


func _build_mandibles() -> void:
	var wedge := PrismMesh.new()
	wedge.size = Vector3(mandible_width, mandible_length, mandible_width * 0.6)
	for i: int in MANDIBLE_COUNT:
		var hinge := Node3D.new()
		hinge.name = "Mandible%d" % i
		add_child(hinge)
		var mesh := MeshInstance3D.new()
		mesh.mesh = wedge
		mesh.material_override = chitin_material
		# Prisma-Spitze (+Y) nach vorn (-Z) legen, Basis am Scharnier.
		mesh.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.0, -mandible_length * 0.5))
		hinge.add_child(mesh)
		_mandibles.append(hinge)


## Chitin-Material auf alle Meshes des echten Modells.
func _apply_chitin() -> void:
	if rig == null or rig.model_instance == null or chitin_material == null:
		return
	for node: Node in rig.model_instance.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = chitin_material
