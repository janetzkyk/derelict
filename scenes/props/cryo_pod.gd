class_name CryoPod
extends Node3D
## Kryokammer der Medbay (eigenes Modell, tools/model_build.gd). Niedrig gebaut: Kollision
## endet unter der Sichtstrahl-Höhe (VisionCone.ray_height, Lauscher-Augen höher), man schaut
## also über die Kammer hinweg, läuft aber nicht hindurch. Varianten: Deckel offen (die
## Kammer des Spielers) und Insasse unter dem Glas.

## Deckel aufgeklappt (dreht um das Scharnier an +X).
@export var lid_open: bool = false
## Liegende Gestalt unter dem Glas.
@export var occupied: bool = true
## Öffnungswinkel des Deckels in Grad.
@export var lid_open_angle: float = 70.0
## Frostglas statt klarem Glas (bei besetzten Kammern).
@export var frost_material: Material

@onready var _lid_hinge: Node3D = $LidHinge
@onready var _lid: MeshInstance3D = $LidHinge/Lid
@onready var _occupant: MeshInstance3D = $Occupant


func _ready() -> void:
	_occupant.visible = occupied
	if lid_open:
		_lid_hinge.rotation_degrees.z = -lid_open_angle
	elif occupied and frost_material != null:
		_lid.set_surface_override_material(0, frost_material)
