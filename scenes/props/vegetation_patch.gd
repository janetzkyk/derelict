class_name VegetationPatch
extends Node3D
## Pflanzbeet der Hydroponik (P3-11): dichte Blattkarten über einem Trog. Blockiert die Sicht
## (Ebene SightBlocker, vom Alien-Sichtstrahl geprüft), aber weder Gehör noch Bewegung: Spieler
## und Alien gehen hindurch, das Navmesh bleibt frei. Ein Mesh pro Beet (ein Draw Call).
## Modell ist ein Platzhalter für das Mid-Poly-Pflanzen-Asset. # ASSET

## Physik-Ebene 7 "SightBlocker".
const SIGHT_BLOCKER_LAYER: int = 1 << 6
const SHADER: Shader = preload("res://assets/shaders/vegetation.gdshader")
const TROUGH_HEIGHT: float = 0.35
const TROUGH_INSET: float = 0.1

## Grundfläche (x, z) und Höhe (y) des Beets in Metern.
@export var size: Vector3 = Vector3(2.0, 2.0, 1.0)
## Blattkarten pro Quadratmeter.
@export var density: float = 14.0
@export var card_width: float = 0.6
@export var pattern_seed: int = 1
@export var trough_color: Color = Color(0.2, 0.22, 0.24)


func _ready() -> void:
	_build_trough()
	_build_leaves()
	var body := StaticBody3D.new()
	body.name = "SightBlocker"
	body.collision_layer = SIGHT_BLOCKER_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, size.y * 0.5, 0.0)
	body.add_child(shape)
	add_child(body)


func get_world_aabb() -> AABB:
	return global_transform * AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)


func _build_trough() -> void:
	var trough := MeshInstance3D.new()
	trough.name = "Trough"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, TROUGH_HEIGHT, size.z)
	trough.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = trough_color
	mat.roughness = 0.8
	mat.metallic = 0.3
	trough.material_override = mat
	trough.position.y = TROUGH_HEIGHT * 0.5
	add_child(trough)


func _build_leaves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = pattern_seed
	var count: int = maxi(4, roundi(size.x * size.z * density))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector2(size.x * 0.5 - TROUGH_INSET, size.z * 0.5 - TROUGH_INSET)
	for i: int in count:
		var base := Vector3(rng.randf_range(-half.x, half.x), TROUGH_HEIGHT * 0.8, rng.randf_range(-half.y, half.y))
		var height: float = rng.randf_range(size.y * 0.6, size.y) - TROUGH_HEIGHT * 0.5
		var angle: float = rng.randf() * TAU
		var lean := Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
		var w: float = card_width * rng.randf_range(0.7, 1.2)
		var side := Vector3(cos(angle), 0.0, sin(angle)) * w * 0.5
		var top: Vector3 = base + Vector3(0.0, height, 0.0) + lean * height
		_quad(st, base - side, base + side, top + side, top - side)
	st.generate_normals()
	var leaves := MeshInstance3D.new()
	leaves.name = "Leaves"
	leaves.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	leaves.material_override = mat
	add_child(leaves)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# UV.y = 1 unten, 0 oben (Wiegen im Shader oben stärker).
	for v: Array in [[a, Vector2(0, 1)], [b, Vector2(1, 1)], [c, Vector2(1, 0)], [a, Vector2(0, 1)], [c, Vector2(1, 0)], [d, Vector2(0, 0)]]:
		st.set_uv(v[1] as Vector2)
		st.add_vertex(v[0] as Vector3)
