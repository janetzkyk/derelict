class_name Interactable
extends Node3D
## Basisklasse für Türen, Spinde, Terminals, Schalter und Gegenstände zum Aufheben.
## Jedes interaktive Objekt hat eine stabile `interactable_id` (P2-13): Spieleraktionen
## laufen über Player.request_interact(id) und lassen sich später als RPC verschicken.

signal interacted(by: Node)

@export var interactable_id: StringName = &""
@export var interaction_range: float = 1.8


func _enter_tree() -> void:
	add_to_group(&"interactables")


## Sucht ein Interactable über seine stabile ID (kein fester Knotenpfad).
static func find_by_id(tree: SceneTree, id: StringName) -> Interactable:
	if id == &"":
		return null
	for node: Node in tree.get_nodes_in_group(&"interactables"):
		var it: Interactable = node as Interactable
		if it != null and it.interactable_id == id:
			return it
	return null


## Text für das HUD (bereits übersetzt). Leer = kein Hinweis.
func get_prompt(_player: Player) -> String:
	return ""


func can_interact(_player: Player) -> bool:
	return true


## Sichtbar, aber gerade nicht benutzbar (z. B. Fluchtschritt noch nicht dran): Der Hinweis
## erscheint, die Aktion startet aber nicht.
func is_usable(_player: Player) -> bool:
	return true


func interact(player: Player) -> void:
	interacted.emit(player)


func get_interaction_position() -> Vector3:
	return global_position


## Sekunden, die `interact` gehalten werden muss (0 = sofort).
func get_hold_time(_player: Player) -> float:
	return 0.0


## Übersetzungsschlüssel für die Fortschrittsanzeige beim Halten.
func get_hold_label(_player: Player) -> StringName:
	return &"ACTION_WORKING"


## true, wenn die Aktion laut ist und vorher nachgefragt werden soll.
func needs_confirmation(_player: Player) -> bool:
	return false
