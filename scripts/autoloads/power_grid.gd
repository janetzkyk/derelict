extends Node
## Autoload PowerGrid (P2-07): welche Schiffssektion Strom hat.
## Ohne Strom: Raumlicht aus (nur Notlicht), Türen nur per Hand (langsamer, lauter),
## Terminals aus. Das Level und die Objekte reagieren selbst auf power_changed.
## Unbekannte Sektionen gelten als bestromt (die Graubox-Karte kennt keine Sektionen).

signal power_changed(section: StringName, powered: bool)

var _powered: Dictionary = {}


## Setzt den Startzustand eines Runs (Sektion -> bestromt). Wird vom Level beim Bauen gerufen.
func reset(start_state: Dictionary) -> void:
	_powered = start_state.duplicate()
	for section: Variant in _powered:
		power_changed.emit(section as StringName, bool(_powered[section]))


func is_powered(section: StringName) -> bool:
	return bool(_powered.get(section, true))


func set_powered(section: StringName, powered: bool) -> void:
	if not Net.is_authority():
		return
	if is_powered(section) == powered and _powered.has(section):
		return
	_powered[section] = powered
	power_changed.emit(section, powered)


func get_sections() -> Array[StringName]:
	var out: Array[StringName] = []
	for key: Variant in _powered:
		out.append(key as StringName)
	return out
