class_name CreditsScreen
extends VBoxContainer
## Reiter „Lizenzen & Credits" (Hauptmenü und Pausenmenü): listet alle genutzten Assets
## mit Urheber, Quelle, Lizenz und Link. Datengetrieben aus `CREDITS_PATH`; jede neue Zeile
## in assets/LICENSES.md gehört auch dorthin. UI-Texte über tr(), die Asset-Daten bleiben
## im Original. Zurück-Knopf oder ui_cancel meldet `back_requested` (Elternmenü schaltet um).

signal back_requested

const CREDITS_PATH: String = "res://resources/credits/asset_credits.json"
## Pflichtfelder jedes Eintrags (vom Test geprüft).
const REQUIRED_FIELDS: PackedStringArray = ["name", "license", "source"]
const NAME_FONT_SIZE: int = 18
const DETAIL_FONT_SIZE: int = 14
const ENTRY_SEPARATION: int = 2
## Bernstein = Information (Palette), gedämpftes Grau für Details.
const NAME_COLOR: Color = Color(1.0, 0.69, 0.0)
const DETAIL_COLOR: Color = Color(0.78, 0.77, 0.74)
const NOTE_COLOR: Color = Color(0.55, 0.55, 0.52)

@onready var _list: VBoxContainer = %CreditsList
@onready var _scroll: ScrollContainer = %CreditsScroll
@onready var _back: Button = %CreditsBack


func _ready() -> void:
	_back.pressed.connect(back_requested.emit)
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()


## Fokus auf den Zurück-Knopf (Controller-Bedienung), Liste nach oben.
func focus_first() -> void:
	_scroll.scroll_vertical = 0
	_back.grab_focus()


## Liest die Credits-Datei. Leeres Array, wenn sie fehlt oder kaputt ist.
static func load_entries(path: String = CREDITS_PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Credits-Datei fehlt: " + path)
		return result
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Array:
		push_error("Credits-Datei ist keine JSON-Liste: " + path)
		return result
	for entry: Variant in data as Array:
		if entry is Dictionary:
			result.append(entry as Dictionary)
	return result


func _build() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	var entries: Array[Dictionary] = load_entries()
	# Pflicht-Namensnennungen zuerst, sonst Reihenfolge der Datei.
	var ordered: Array[Dictionary] = entries.filter(func(e: Dictionary) -> bool: return bool(e.get("attribution_required", false)))
	ordered.append_array(entries.filter(func(e: Dictionary) -> bool: return not bool(e.get("attribution_required", false))))
	for entry: Dictionary in ordered:
		_list.add_child(_make_entry(entry))
	if entries.is_empty():
		_list.add_child(_make_label(tr(&"CREDITS_EMPTY"), DETAIL_FONT_SIZE, NOTE_COLOR))


func _make_entry(entry: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", ENTRY_SEPARATION)
	box.add_child(_make_label(String(entry.get("name", "?")), NAME_FONT_SIZE, NAME_COLOR))
	var author: String = String(entry.get("author", ""))
	if author != "":
		box.add_child(_make_label("%s: %s" % [tr(&"CREDITS_AUTHOR"), author], DETAIL_FONT_SIZE, DETAIL_COLOR))
	box.add_child(_make_label("%s: %s" % [tr(&"CREDITS_SOURCE"), String(entry.get("source", ""))], DETAIL_FONT_SIZE, DETAIL_COLOR))
	box.add_child(_make_label("%s: %s" % [tr(&"CREDITS_LICENSE"), String(entry.get("license", ""))], DETAIL_FONT_SIZE, DETAIL_COLOR))
	var url: String = String(entry.get("url", ""))
	if url != "":
		box.add_child(_make_label(url, DETAIL_FONT_SIZE, NOTE_COLOR))
	if bool(entry.get("attribution_required", false)):
		box.add_child(_make_label(tr(&"CREDITS_ATTRIBUTION"), DETAIL_FONT_SIZE, NAME_COLOR))
	var note: String = String(entry.get("note", ""))
	if note != "":
		box.add_child(_make_label(note, DETAIL_FONT_SIZE, NOTE_COLOR))
	box.add_child(HSeparator.new())
	return box


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	# Asset-Daten nicht übersetzen (bleiben im Original).
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	return label
