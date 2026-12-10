class_name StimulusDebugDrawer
extends Node3D
## Zeichnet bei aktiver Debug-Ansicht für jeden Reiz einen verblassenden Ring
## (Radius = Distanz, bis zu der das Alien ihn ohne Wände noch hören würde).
## Ringe kommen aus einem Objektpool und werden wiederverwendet statt neu erzeugt.

const PLAYER_COLOR: Color = Color(1.0, 0.25, 0.2)
const OTHER_COLOR: Color = Color(0.3, 0.9, 1.0)
const MIN_RADIUS: float = 0.3
const RING_WIDTH: float = 0.06
const RING_SEGMENTS: int = 48
const RING_HEIGHT: float = 0.08
const LABEL_HEIGHT: float = 0.6
const LABEL_FONT_SIZE: int = 48

@export var lifetime: float = 1.2
@export var reference_threshold: float = 0.021
## Maximale Anzahl gleichzeitig sichtbarer Ringe (Poolgröße).
@export var pool_size: int = 24

var _pool: Array[Dictionary] = []
var _next_index: int = 0


func _ready() -> void:
	for i: int in pool_size:
		_pool.append(_create_ring())
	StimulusBus.stimulus_emitted.connect(_on_stimulus)


func _process(delta: float) -> void:
	for r: Dictionary in _pool:
		var ring: MeshInstance3D = r["node"] as MeshInstance3D
		if not ring.visible:
			continue
		var age: float = float(r["age"]) + delta
		r["age"] = age
		var alpha: float = clampf(1.0 - age / lifetime, 0.0, 1.0)
		(r["mat"] as StandardMaterial3D).albedo_color.a = alpha
		(r["label"] as Label3D).modulate.a = alpha
		if age >= lifetime or not RunState.debug_view:
			ring.visible = false


func _create_ring() -> Dictionary:
	var mesh := TorusMesh.new()
	mesh.rings = RING_SEGMENTS
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = LABEL_FONT_SIZE
	ring.add_child(label)
	label.position = Vector3(0.0, LABEL_HEIGHT, 0.0)
	return {"node": ring, "mesh": mesh, "mat": mat, "label": label, "age": 0.0}


func _on_stimulus(stimulus: Stimulus) -> void:
	if not RunState.debug_view or _pool.is_empty():
		return
	# Ältester Ring wird überschrieben, wenn alle belegt sind.
	var r: Dictionary = _pool[_next_index]
	_next_index = (_next_index + 1) % _pool.size()
	var radius: float = maxf(MIN_RADIUS, StimulusBus.audible_radius(stimulus.strength, reference_threshold))
	var mesh: TorusMesh = r["mesh"] as TorusMesh
	mesh.inner_radius = radius - RING_WIDTH
	mesh.outer_radius = radius
	var color: Color = PLAYER_COLOR if stimulus.from_player else OTHER_COLOR
	(r["mat"] as StandardMaterial3D).albedo_color = color
	var label: Label3D = r["label"] as Label3D
	label.text = "%s %.2f" % [stimulus.label, stimulus.strength]
	label.modulate = color
	var ring: MeshInstance3D = r["node"] as MeshInstance3D
	ring.global_position = Vector3(stimulus.position.x, RING_HEIGHT, stimulus.position.z)
	ring.visible = true
	r["age"] = 0.0
