class_name ShipMapTerminal
extends Interactable
## Schiffsplan-Terminal (P3-12): öffnet den Plan des aktuellen Schiffs (ShipMapPanel) nach
## Decks, mit besuchten Räumen, Sektionsnamen und Statusmeldungen. Keine Fluchtweg-
## Schrittliste (F5). Pausiert das Spiel nicht; erneutes Benutzen oder Weggehen schließt.

const PANEL_SCRIPT: Script = preload("res://scenes/ui/ship_map/ship_map_panel.gd")

@export var prompt_key: StringName = &"PROMPT_SHIP_MAP"
## Sektion, deren Strom das Terminal braucht (leer = immer an, z. B. im Gang).
@export var own_section: StringName = &""

@onready var _lamp: StatusLamp = get_node_or_null(^"StatusLamp") as StatusLamp


func _ready() -> void:
	if _lamp != null:
		_lamp.power_section = own_section
		_lamp.refresh()


func is_powered() -> bool:
	return own_section == &"" or PowerGrid.is_powered(own_section)


func get_prompt(_player: Player) -> String:
	return tr(prompt_key) if is_powered() else "%s: %s" % [tr(prompt_key), tr(&"ESCAPE_NO_POWER")]


func is_usable(_player: Player) -> bool:
	return is_powered()


func interact(player: Player) -> void:
	super.interact(player)
	var panel: ShipMapPanel = ShipMapPanel.find(get_tree())
	if panel != null and panel.is_open() and panel.terminal == self:
		panel.close()
		return
	if panel == null:
		panel = PANEL_SCRIPT.new() as ShipMapPanel
		get_tree().current_scene.add_child(panel)
	var level: ShipLevel = _find_level()
	if level != null:
		panel.open(self, player, level)


func _find_level() -> ShipLevel:
	var node: Node = get_parent()
	while node != null:
		if node is ShipLevel:
			return node as ShipLevel
		node = node.get_parent()
	return null
