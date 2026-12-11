class_name InteractionHighlight
extends Node
## Option „Interaktions-Hervorhebung" (Art Direction 5.5, AP-06): legt um das benutzbare
## Objekt in Reichweite (Player.current_interactable) eine dezente bernsteinfarbene Kontur.
## Die Kontur sind Kopien der Meshes mit Hüllen-Material; das Objekt selbst bleibt unverändert.

const HULL_NAME: String = "InteractionHull"

## Hüllen-Material (interaction_outline.gdshader).
@export var outline_material: Material
## Höchstzahl Meshes pro Objekt (große Props nicht komplett duplizieren).
@export var max_meshes: int = 16

## Von Main gesetzt.
var player: Player = null

var _target: Node = null
var _hulls: Array[MeshInstance3D] = []


func _process(_delta: float) -> void:
	var wanted: Node = null
	if GameSettings.interaction_highlight and player != null and is_instance_valid(player) \
			and not player.is_dead and not player.is_hidden():
		wanted = player.current_interactable
	if wanted != _target:
		_clear()
		_target = wanted
		if _target != null:
			_build(_target)


## Anzahl der aktuell hervorgehobenen Meshes (für Tests).
func get_highlighted_count() -> int:
	return _hulls.size()


func _build(target: Node) -> void:
	for node: Node in target.find_children("*", "MeshInstance3D", true, false):
		if _hulls.size() >= max_meshes:
			break
		var source: MeshInstance3D = node as MeshInstance3D
		if source.mesh == null or source.name == HULL_NAME or source.skin != null \
				or source.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY \
				or not source.is_visible_in_tree():
			continue
		var hull := MeshInstance3D.new()
		hull.name = HULL_NAME
		hull.mesh = source.mesh
		hull.material_override = outline_material
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.add_child(hull)
		_hulls.append(hull)


func _clear() -> void:
	for hull: MeshInstance3D in _hulls:
		if is_instance_valid(hull):
			hull.queue_free()
	_hulls.clear()
