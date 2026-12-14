class_name ShipMapPanel
extends CanvasLayer
## Schiffsplan (P3-12), geöffnet am ShipMapTerminal: zeigt ein Deck des aktuellen Schiffs.
## Besuchte Räume hell, unbekannte nur als Umriss, Sektionsnamen, Spielerposition und
## Statusmeldungen des Schiffs (Strom, Sperren, Gefahren). Keine Fluchtweg-Schritte (F5).
## Pausiert das Spiel nicht. Decks wechseln mit ui_left/ui_right (Pad: Steuerkreuz),
## schließen mit ui_cancel, erneutem Benutzen oder Weggehen.

const GROUP: StringName = &"ship_map_panel"
const LAYER: int = 40
const CORRIDOR_PREFIX: String = "ROOM_CORRIDOR"
const SECTION_PREFIX: String = "SECTION_"

@export var panel_color: Color = Color(0.02, 0.03, 0.03, 0.88)
@export var visited_color: Color = Color(1.0, 0.69, 0.0, 0.55)
@export var corridor_color: Color = Color(1.0, 0.69, 0.0, 0.3)
@export var outline_color: Color = Color(1.0, 0.69, 0.0, 0.8)
@export var unknown_outline_color: Color = Color(1.0, 0.69, 0.0, 0.3)
@export var player_color: Color = Color(1.0, 0.95, 0.85)
@export var warning_color: Color = Color(1.0, 0.25, 0.15)
@export var text_color: Color = Color(1.0, 0.75, 0.3)
@export var margin: float = 48.0
@export var status_width: float = 340.0
@export var font_size: int = 18
@export var label_font_size: int = 14
@export var player_dot_radius: float = 6.0
## Entfernung vom Terminal (m), ab der sich der Plan schließt.
@export var close_distance: float = 2.6

var terminal: ShipMapTerminal = null
var player: Player = null
var level: ShipLevel = null
var shown_deck: int = 0

var _root: Control = null
var _map: Control = null
var _title: Label = null
var _status: Label = null
var _bounds := Rect2()


static func find(tree: SceneTree) -> ShipMapPanel:
	return tree.get_first_node_in_group(GROUP) as ShipMapPanel


func _ready() -> void:
	add_to_group(GROUP)
	layer = LAYER
	_build()
	visible = false
	set_process(false)


func open(p_terminal: ShipMapTerminal, p_player: Player, p_level: ShipLevel) -> void:
	terminal = p_terminal
	player = p_player
	level = p_level
	shown_deck = Decks.index_at(terminal.global_position)
	_bounds = _ship_bounds()
	visible = true
	set_process(true)
	refresh()


func close() -> void:
	visible = false
	set_process(false)
	terminal = null


func is_open() -> bool:
	return visible


func show_deck(index: int) -> void:
	if level == null:
		return
	shown_deck = clampi(index, 0, level.decks.size() - 1)
	refresh()


func refresh() -> void:
	if level == null:
		return
	_title.text = tr(&"SHIP_MAP_TITLE") % [shown_deck + 1, level.decks.size()]
	_status.text = "\n".join(get_status_lines())
	_map.queue_redraw()


## Statusmeldungen des Schiffs (übersetzt), z. B. „KAPSELDECK: KEIN STROM“.
func get_status_lines() -> PackedStringArray:
	var out := PackedStringArray()
	if level == null:
		return out
	var hazards: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(HazardZone.GROUP):
		var zone: HazardZone = node as HazardZone
		if zone.data != null and level.is_ancestor_of(zone):
			hazards[level.section_of(level.room_at(zone.global_position))] = zone.data.kind
	for section: StringName in _sections():
		var section_name: String = tr(StringName(SECTION_PREFIX + String(section).to_upper())).to_upper()
		if not PowerGrid.is_powered(section):
			out.append("%s: %s" % [section_name, tr(&"STATUS_NO_POWER")])
		var lock: StringName = _lock_status(section)
		if lock != &"":
			out.append("%s: %s" % [section_name, tr(lock)])
		if hazards.has(section):
			out.append("%s: %s" % [section_name, tr(StringName("STATUS_HAZARD_" + String(hazards[section]).to_upper()))])
	if out.is_empty():
		out.append(tr(&"STATUS_ALL_NOMINAL"))
	return out


func _process(_delta: float) -> void:
	if terminal == null or not is_instance_valid(terminal) or player == null or player.is_dead \
			or player.global_position.distance_to(terminal.global_position) > close_distance:
		close()
		return
	_map.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_left"):
		show_deck(shown_deck - 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_right"):
		show_deck(shown_deck + 1)
		get_viewport().set_input_as_handled()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = panel_color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	_title = _label(font_size)
	_title.position = Vector2(margin, margin * 0.5)
	_root.add_child(_title)
	_status = _label(font_size)
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.position = Vector2(-status_width - margin, margin * 1.5)
	_status.size = Vector2(status_width, 0.0)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_root.add_child(_status)
	var hint: Label = _label(label_font_size)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(margin, -margin)
	hint.text = tr(&"SHIP_MAP_HINT")
	_root.add_child(hint)
	_map = Control.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.offset_left = margin
	_map.offset_top = margin * 1.5
	_map.offset_right = -status_width - margin * 2.0
	_map.offset_bottom = -margin * 1.5
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	_root.add_child(_map)


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", text_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Gemeinsamer Ausschnitt aller Decks (x/z in Metern), damit die Decks gleich groß erscheinen.
func _ship_bounds() -> Rect2:
	var out := Rect2()
	var first: bool = true
	for d: DeckLevel in level.decks:
		for key: String in d.layout.rooms:
			var r: Rect2 = _room_rect(d, key)
			out = r if first else out.merge(r)
			first = false
	return out


## Raum in Welt-x/z (Meter).
func _room_rect(d: DeckLevel, key: String) -> Rect2:
	var r: Rect2i = d.layout.rooms[key] as Rect2i
	var cs: float = d.layout.cell_size
	return Rect2(d.position.x + r.position.x * cs, d.position.z + r.position.y * cs, r.size.x * cs, r.size.y * cs)


func _draw_map() -> void:
	if level == null or _bounds.size.x <= 0.0:
		return
	var d: DeckLevel = level.get_deck(shown_deck)
	if d == null:
		return
	var map_scale: float = minf(_map.size.x / _bounds.size.x, _map.size.y / _bounds.size.y)
	var map_offset: Vector2 = (_map.size - _bounds.size * map_scale) * 0.5 - _bounds.position * map_scale
	var label_pos: Dictionary = {}
	var label_area: Dictionary = {}
	var font: Font = ThemeDB.fallback_font
	for key: String in d.layout.rooms:
		var r: Rect2 = _room_rect(d, key)
		var screen := Rect2(r.position * map_scale + map_offset, r.size * map_scale)
		var visited: bool = RunState.has_visited_room(key)
		if visited:
			_map.draw_rect(screen, corridor_color if key.begins_with(CORRIDOR_PREFIX) else visited_color, true)
		_map.draw_rect(screen, outline_color if visited else unknown_outline_color, false, 1.5)
		var section: StringName = level.section_of(key)
		if section == &"" or key.begins_with(CORRIDOR_PREFIX):
			continue
		var area: float = r.get_area()
		label_pos[section] = Vector2(label_pos.get(section, Vector2.ZERO)) + screen.get_center() * area
		label_area[section] = float(label_area.get(section, 0.0)) + area
	for section: StringName in label_pos:
		var text: String = tr(StringName(SECTION_PREFIX + String(section).to_upper())).to_upper()
		var color: Color = text_color if PowerGrid.is_powered(section) else warning_color
		var center: Vector2 = Vector2(label_pos[section]) / float(label_area[section])
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size).x
		_map.draw_string(font, center - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, color)
	if player != null and Decks.index_at(player.global_position) == shown_deck:
		var p := Vector2(player.global_position.x, player.global_position.z) * map_scale + map_offset
		_map.draw_circle(p, player_dot_radius, player_color)


func _sections() -> Array[StringName]:
	var out: Array[StringName] = []
	for d: DeckLevel in level.decks:
		for s: StringName in d.get_sections():
			if not out.has(s) and not String(s).begins_with("corridors"):
				out.append(s)
	return out


## Sperre der Sektion, solange eine ihrer Türen noch gesperrt ist (Übersetzungsschlüssel).
func _lock_status(section: StringName) -> StringName:
	for door: Door in level.get_section_doors(section):
		if door.sealed:
			return &"STATUS_SEALED"
		if door.welded:
			return &"STATUS_WELDED"
		if door.wedged:
			return &"STATUS_WEDGED"
		if door.required_item != &"" and door.is_locked():
			return &"STATUS_KEYCARD"
	return &""
