class_name SetPiece
extends Node3D
## Feste Einrichtung eines Raum-Moduls (P3-10): Modell aus einer PropDefinition (CC0-Kit),
## Kollision auf der Welt-Ebene (wird ins Navmesh gebacken) und optional ein leuchtender
## Bildschirm. Platzhalter für spätere Spezial-Objekte (Selbstzerstörungs-Pult, Notsignal,
## Schiffsplan): der Knotenname bleibt, das Modell wird später getauscht. # ASSET

const SCREEN_GAP: float = 0.01

@export var prop: PropDefinition
## Farbe des Bildschirms (Alpha 0 = kein Bildschirm).
@export var screen_color: Color = Color(0, 0, 0, 0)
@export var screen_size: Vector2 = Vector2(0.5, 0.3)
@export var screen_height: float = 1.1
@export var screen_energy: float = 1.5


func _ready() -> void:
	if prop == null or prop.scene == null:
		return
	var model: Node3D = PropFitter.build(prop)
	add_child(model)
	model.position.y = prop.height
	if prop.collision_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.name = "Body"
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = prop.collision_size
		shape.shape = box
		shape.position = Vector3(0.0, prop.height + prop.collision_size.y * 0.5, 0.0)
		body.add_child(shape)
		add_child(body)
	if screen_color.a > 0.0:
		var screen := MeshInstance3D.new()
		screen.name = "Screen"
		var quad := QuadMesh.new()
		quad.size = screen_size
		screen.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.albedo_color = screen_color.darkened(0.6)
		mat.emission_enabled = true
		mat.emission = screen_color
		mat.emission_energy_multiplier = screen_energy
		screen.material_override = mat
		screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		screen.position = Vector3(0.0, screen_height, prop.size.z * 0.5 + SCREEN_GAP)
		add_child(screen)
