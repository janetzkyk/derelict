class_name FuseBox
extends Node3D
## Sicherungskasten in Engineering: zeigt pro Sektion, ob Strom anliegt (Anzeige, keine
## Interaktion). Strom umleiten geschieht am Verteilerpult daneben.

@export var on_color: Color = Color(1.0, 0.69, 0.0)
@export var off_color: Color = Color(0.95, 0.25, 0.15)

@onready var _label: Label3D = $Label3D


func _ready() -> void:
	PowerGrid.power_changed.connect(func(_s: StringName, _p: bool) -> void: _refresh())
	_refresh.call_deferred()


func _refresh() -> void:
	var lines: PackedStringArray = PackedStringArray([tr(&"FUSEBOX_TITLE")])
	for section: StringName in PowerGrid.get_sections():
		var on: bool = PowerGrid.is_powered(section)
		lines.append("%s  %s" % [tr(StringName("SECTION_" + String(section).to_upper())), tr(&"POWER_ON") if on else tr(&"POWER_OFF")])
	_label.text = "\n".join(lines)
	_label.modulate = on_color if PowerGrid.is_powered(&"pod_deck") else off_color
