class_name Ladder
extends Node3D
## Leiter zwischen zwei Decks (P3-02): nur Spieler und kletternde Aliens. Unten steht die
## Leiter an der Wand, oben liegt eine Luke im Boden. Klettern ist eine Interaktion an einem
## der beiden Enden; der Spieler fährt in `climb_time` Sekunden hinauf bzw. hinunter.

signal climbed(to_upper: bool)

const END_SCRIPT: Script = preload("res://scenes/levels/ship/ladder_end.gd")
const STIMULUS_LABEL: String = "ladder"
const RUNG_SPACING: float = 0.3
const RAIL_SIZE: Vector3 = Vector3(0.05, 1.0, 0.05)
const RUNG_SIZE: Vector3 = Vector3(0.5, 0.04, 0.04)
const HATCH_SIZE: Vector3 = Vector3(0.9, 0.03, 0.9)

## Dauer des Kletterns (Vorschlag).
@export var climb_time: float = 1.5
## Lärm beim Klettern an beiden Enden (Vorschlag).
@export var climb_noise: float = 0.3

## Welt-Positionen der Enden auf Bodenhöhe.
var lower_position: Vector3 = Vector3.ZERO
var upper_position: Vector3 = Vector3.ZERO
var lower_deck: int = 0
var upper_deck: int = 0
var is_busy: bool = false


## Legt die Enden fest und baut Leiter, Luke und die beiden Interaktionspunkte.
func setup(lower: Vector3, upper: Vector3, p_lower_deck: int, p_upper_deck: int, wall_dir: Vector3) -> void:
	lower_position = lower
	upper_position = upper
	lower_deck = p_lower_deck
	upper_deck = p_upper_deck
	_build_visual(wall_dir)
	for to_upper: bool in [true, false]:
		var end: Interactable = END_SCRIPT.new() as Interactable
		end.set(&"ladder", self)
		end.set(&"goes_up", to_upper)
		end.interactable_id = StringName("ladder_%s_%s" % [name, "up" if to_upper else "down"])
		add_child(end)
		end.global_position = lower if to_upper else upper


func climb(player: Player, to_upper: bool) -> void:
	if is_busy or not Net.is_authority():
		return
	is_busy = true
	var from: Vector3 = lower_position if to_upper else upper_position
	var to: Vector3 = upper_position if to_upper else lower_position
	player.begin_traversal(true)
	StimulusBus.emit_sound(from, climb_noise, player, true, STIMULUS_LABEL)
	var tween: Tween = create_tween()
	tween.tween_property(player, ^"global_position", from, climb_time * 0.15)
	tween.tween_property(player, ^"global_position", Vector3(from.x, to.y, from.z), climb_time * 0.7)
	tween.tween_property(player, ^"global_position", to, climb_time * 0.15)
	await tween.finished
	if is_instance_valid(player):
		player.end_traversal()
		StimulusBus.emit_sound(to, climb_noise, player, true, STIMULUS_LABEL)
	is_busy = false
	climbed.emit(to_upper)


## Einfache Platzhalter-Leiter (zwei Holme, Sprossen) und Luke. # ASSET: Kit-Teil Leiter/Luke (P3-01).
func _build_visual(wall_dir: Vector3) -> void:
	var height: float = upper_position.y - lower_position.y
	var material: Material = GrayboxMaterials.wall()
	var side: Vector3 = wall_dir.cross(Vector3.UP).normalized()
	var base: Vector3 = lower_position + wall_dir.normalized() * 0.35
	for s: float in [-0.25, 0.25]:
		_add_box(base + side * s + Vector3.UP * height * 0.5, Vector3(RAIL_SIZE.x, height, RAIL_SIZE.z), material)
	var rungs: int = int(height / RUNG_SPACING)
	for i: int in range(1, rungs):
		var size: Vector3 = Vector3(RUNG_SIZE.x, RUNG_SIZE.y, RUNG_SIZE.z) if absf(side.x) > 0.5 else Vector3(RUNG_SIZE.z, RUNG_SIZE.y, RUNG_SIZE.x)
		_add_box(base + Vector3.UP * (i * RUNG_SPACING), size, material)
	_add_box(upper_position + Vector3.UP * HATCH_SIZE.y, HATCH_SIZE, GrayboxMaterials.shaft_floor())


func _add_box(world_center: Vector3, size: Vector3, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	add_child(mi)
	mi.global_position = world_center
