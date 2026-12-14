class_name Door
extends Interactable
## Graubox-Schiebetür. Lokale X-Achse = Türbreite. Macht beim Bewegen ein Geräusch.

signal door_opened(by: Node)
signal door_closed(by: Node)
signal unlocked
## Sperre geändert (verkeilt, verschweißt, abgeschottet, Keycard): das Level backt das Navmesh neu.
signal lock_changed

## Solange eine Tür verschlossen ist, liegt ihre Platte zusätzlich auf der Ebene World,
## damit das Navmesh sie als Hindernis backt.
const COLLISION_LAYER_LOCKED: int = 1 | (1 << 3) | (1 << 4)

## Ebenen Interactable (4) + SoundOcclusion (5), solange die Tür zu ist.
const COLLISION_LAYER_CLOSED: int = (1 << 3) | (1 << 4)
const COLLISION_LAYER_OPEN: int = 0
## Werkzeuge für Türen (P3-05).
const CROWBAR_ITEM: StringName = &"crowbar"
const WELDER_ITEM: StringName = &"welder"

@export var width: float = 2.0
@export var height: float = 2.5
@export var thickness: float = 0.22
@export var noise: float = 0.3
@export var slide_time: float = 0.45
## Anteil der Breite, um den das Türblatt in die Wand fährt.
@export var slide_fraction: float = 0.92
@export var start_open: bool = false
## Material der Türplatte (vom Level gesetzt). Leer = Graubox-Platzhalter.
@export var panel_material: Material
## Schiffssektion (PowerGrid). Ohne Strom nur per Hand: langsamer und lauter (P2-07).
@export var power_section: StringName = &""
@export var manual_slide_factor: float = 2.5
@export var manual_noise: float = 0.4
## Item, das die Tür entriegelt (z. B. &"keycard"). Leer = nicht verschlossen.
@export var required_item: StringName = &""
@export_group("Sperren (P3-05)")
## Verkeilt: nur mit Brecheisen zu öffnen (gehalten, laut). Blockiert auch das Alien.
@export var wedged: bool = false
@export var crowbar_seconds: float = 2.0
@export var wedged_noise: float = 0.6
## Zugeschweißt: der Spieler schweißt mit dem Schweißbrenner zu und schneidet wieder auf.
@export var welded: bool = false
@export var weld_seconds: float = 4.0
@export var weld_noise: float = 0.5
## Abgeschottet (Life Support, vom Pult gesteuert): niemand kommt durch.
var sealed: bool = false

var is_open: bool = false

var _tween: Tween

@onready var _panel: StaticBody3D = $Panel
@onready var _shape: CollisionShape3D = $Panel/CollisionShape3D
@onready var _mesh: MeshInstance3D = $Panel/MeshInstance3D
@onready var _audio: AudioStreamPlayer3D = $Audio


func _ready() -> void:
	add_to_group(&"doors")
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, thickness)
	_shape.shape = box
	_shape.position = Vector3(0.0, height * 0.5, 0.0)
	var mesh := BoxMesh.new()
	mesh.size = box.size
	_mesh.mesh = mesh
	_mesh.position = _shape.position
	_mesh.material_override = panel_material if panel_material != null else GrayboxMaterials.door()
	_panel.collision_layer = COLLISION_LAYER_LOCKED if is_locked() else COLLISION_LAYER_CLOSED
	_panel.collision_mask = 0
	_audio.stream = Sfx.door()
	if start_open:
		_set_open(true, null, true)


func get_prompt(player: Player) -> String:
	var action: StringName = _tool_action(player)
	if sealed:
		return tr(&"PROMPT_DOOR_SEALED")
	if welded:
		return tr(&"PROMPT_DOOR_CUT") if action == &"cut" else tr(&"PROMPT_DOOR_WELDED")
	if wedged:
		return tr(&"PROMPT_DOOR_PRY") if action == &"pry" else tr(&"PROMPT_DOOR_WEDGED")
	if action == &"weld":
		return tr(&"PROMPT_DOOR_WELD")
	if is_locked():
		if player.inventory.has_item(required_item):
			return tr(&"PROMPT_DOOR_UNLOCK")
		if required_item != &"keycard":
			return tr(&"PROMPT_DOOR_KEYCARD") % tr(StringName("ITEM_" + String(required_item).to_upper()))
		return tr(&"PROMPT_DOOR_LOCKED")
	if not is_powered():
		return tr(&"PROMPT_DOOR_MANUAL")
	return tr(&"PROMPT_DOOR_CLOSE") if is_open else tr(&"PROMPT_DOOR_OPEN")


func interact(player: Player) -> void:
	match _tool_action(player):
		&"pry":
			set_wedged(false)
			_tool_sound(wedged_noise, player, "door_pry")
			super.interact(player)
			_set_open(true, player, false)
			return
		&"cut":
			set_welded(false)
			_tool_sound(weld_noise, player, "door_cut")
			super.interact(player)
			return
		&"weld":
			set_welded(true)
			_tool_sound(weld_noise, player, "door_weld")
			super.interact(player)
			return
	if sealed or wedged or welded:
		return
	if is_locked():
		if not player.inventory.has_item(required_item):
			return
		unlock()
	super.interact(player)
	_set_open(not is_open, player, false)


func is_locked() -> bool:
	return required_item != &"" or wedged or welded or sealed


func get_hold_time(player: Player) -> float:
	match _tool_action(player):
		&"pry":
			return crowbar_seconds
		&"cut", &"weld":
			return weld_seconds
	return 0.0


func get_hold_label(player: Player) -> StringName:
	match _tool_action(player):
		&"pry":
			return &"ACTION_PRY"
		&"cut":
			return &"ACTION_CUT"
		&"weld":
			return &"ACTION_WELD"
	return &"ACTION_WORKING"


## Werkzeug-Aktionen sind laut: vorher nachfragen.
func needs_confirmation(player: Player) -> bool:
	return _tool_action(player) != &""


func set_wedged(value: bool) -> void:
	if wedged != value:
		wedged = value
		_refresh_lock()


func set_welded(value: bool) -> void:
	if welded != value:
		welded = value
		if value and is_open:
			_set_open(false, null, true)
		_refresh_lock()


## Abschottung (Life Support): schließt die Tür laut und sperrt sie für alle.
func set_sealed(value: bool, noise_strength: float = 0.0) -> void:
	if sealed == value:
		return
	sealed = value
	if value and is_open:
		_set_open(false, null, false)
	if value and noise_strength > 0.0:
		StimulusBus.emit_sound(global_position, noise_strength, self, false, "door_seal")
	_refresh_lock()


## Keycard-Sperre setzen (Generator); leer = offen.
func set_required_item(item_id: StringName) -> void:
	if required_item != item_id:
		required_item = item_id
		_refresh_lock()


## Kann ein Alien mit reaks_doors die Sperre aufbrechen? (Verkeilt/verschweißt ja, Keycard/Abschottung nein.)
func can_break() -> bool:
	return (wedged or welded) and not sealed and required_item == &""


## Aufbrechen durch ein Alien (P3-05): Sperre weg, Tür auf, sehr laut.
func break_open(by: Node, strength: float) -> void:
	if not can_break():
		return
	wedged = false
	welded = false
	_refresh_lock()
	StimulusBus.emit_sound(global_position, strength, by, false, "door_break")
	_set_open(true, by, false)


## Art der Sperre für Debug-Anzeige und Tests.
func lock_name() -> String:
	if sealed:
		return "abgeschottet"
	if welded:
		return "verschweißt"
	if wedged:
		return "verkeilt"
	if required_item != &"":
		return String(required_item)
	return ""


## Welche Werkzeug-Aktion der Spieler gerade an dieser Tür hätte (leer = keine).
func _tool_action(player: Player) -> StringName:
	if player == null or sealed:
		return &""
	if welded:
		return &"cut" if player.inventory.has_item(WELDER_ITEM) else &""
	if wedged:
		return &"pry" if player.inventory.has_item(CROWBAR_ITEM) else &""
	if required_item != &"" or is_open:
		return &""
	var slot: InventorySlot = player.inventory.get_selected_slot()
	return &"weld" if slot != null and slot.item != null and slot.item.id == WELDER_ITEM else &""


func _tool_sound(strength: float, player: Player, label: String) -> void:
	_audio.play()
	StimulusBus.emit_sound(global_position, strength, player, true, label)


func _refresh_lock() -> void:
	if is_node_ready():
		_panel.collision_layer = COLLISION_LAYER_LOCKED if is_locked() else (COLLISION_LAYER_OPEN if is_open else COLLISION_LAYER_CLOSED)
	lock_changed.emit()


func is_powered() -> bool:
	return PowerGrid.is_powered(power_section)


func unlock() -> void:
	if not is_locked():
		return
	required_item = &""
	_panel.collision_layer = COLLISION_LAYER_OPEN if is_open else COLLISION_LAYER_CLOSED
	unlocked.emit()
	if not is_locked():
		lock_changed.emit()


func open_door(by: Node) -> void:
	if not is_open and not is_locked():
		_set_open(true, by, false)


func close_door(by: Node) -> void:
	if is_open:
		_set_open(false, by, false)


func _set_open(value: bool, by: Node, instant: bool) -> void:
	is_open = value
	var target: Vector3 = Vector3(width * slide_fraction if value else 0.0, 0.0, 0.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if instant:
		_panel.position = target
	else:
		var powered: bool = is_powered()
		_tween = create_tween()
		_tween.tween_property(_panel, "position", target, slide_time if powered else slide_time * manual_slide_factor).set_trans(Tween.TRANS_SINE)
		_audio.pitch_scale = 1.0 if powered else 1.0 / manual_slide_factor
		_audio.play()
		# Quelle ist, wer die Tür bewegt: Das Alien überhört so seine eigenen Türen, und ein
		# jagendes Alien erkennt die Tür des fliehenden Spielers als dessen Spur.
		var source: Node = by if by != null else self
		StimulusBus.emit_sound(global_position, noise if powered else manual_noise, source, false, "door")
	# Die Kollision folgt sofort dem logischen Zustand (Vereinfachung im Prototyp).
	_panel.collision_layer = COLLISION_LAYER_LOCKED if is_locked() and not value else (COLLISION_LAYER_OPEN if value else COLLISION_LAYER_CLOSED)
	if value:
		door_opened.emit(by)
	else:
		door_closed.emit(by)
