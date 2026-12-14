class_name LifeSupportConsole
extends Interactable
## Lüftungssteuerung im Life Support (P3-05, F6): schottet eine Sektion für `seal_seconds` ab.
## Alle Türen der Sektion schließen sich laut und sind gesperrt (auch für das Alien, das Navmesh
## wird neu gebacken: es muss einen Umweg nehmen bzw. kommt nicht hinaus). Danach Abklingzeit.
## Braucht Strom im Life Support. Das Ziel wählt der Spieler am Wahlschalter daneben
## (SealSelector), damit alles mit einer Taste und mit dem Controller geht.

signal seal_started(section: StringName)
signal seal_ended(section: StringName)

const GROUP: StringName = &"life_support_console"
const BODY_SIZE: Vector3 = Vector3(1.2, 1.1, 0.55)
const SCREEN_SIZE: Vector3 = Vector3(0.5, 0.3, 0.02)
const SCREEN_OFFSET: Vector3 = Vector3(0.0, 1.3, 0.1)
const SELECTOR_OFFSET: Vector3 = Vector3(0.9, 0.0, 0.0)
const MACHINE_MATERIAL: String = "res://resources/art/materials/machine_panels.tres"

## Sektion, in der das Pult steht (ohne Strom aus).
@export var own_section: StringName = &"life_support"
## Wählbare Ziel-Sektionen (setzt die Schiffskarte).
@export var targets: Array[StringName] = []
## Dauer der Abschottung (F6: 60 s) und Abklingzeit danach (Vorschlag 120 s).
@export var seal_seconds: float = 60.0
@export var cooldown_seconds: float = 120.0
## Lärm jeder schließenden Tür (Vorschlag 0,7).
@export var seal_noise: float = 0.7
@export var hold_seconds: float = 1.5
@export var screen_glow: float = 1.6

var selected: int = 0
var sealed_section: StringName = &""
var seal_left: float = 0.0
var cooldown_left: float = 0.0

var _screen_material: StandardMaterial3D
var _audio: AudioStreamPlayer3D


func _enter_tree() -> void:
	super._enter_tree()
	add_to_group(GROUP)


func _ready() -> void:
	var body := MeshInstance3D.new()
	body.name = "Body"
	var box := BoxMesh.new()
	box.size = BODY_SIZE
	body.mesh = box
	body.position = Vector3(0.0, BODY_SIZE.y * 0.5, 0.0)
	if ResourceLoader.exists(MACHINE_MATERIAL):
		body.material_override = load(MACHINE_MATERIAL) as Material
	add_child(body)
	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	var sbox := BoxMesh.new()
	sbox.size = SCREEN_SIZE
	screen.mesh = sbox
	screen.position = SCREEN_OFFSET + Vector3(0.0, 0.0, BODY_SIZE.z * 0.5 - 0.1)
	_screen_material = StandardMaterial3D.new()
	_screen_material.emission_enabled = true
	screen.material_override = _screen_material
	add_child(screen)
	_audio = AudioStreamPlayer3D.new()
	_audio.bus = &"SFX"
	_audio.stream = Sfx.power_up()
	_audio.position = body.position
	add_child(_audio)
	var selector := SealSelector.new()
	selector.name = "Selector"
	selector.console = self
	selector.interactable_id = StringName(String(interactable_id) + "_selector")
	selector.position = SELECTOR_OFFSET
	add_child(selector)
	PowerGrid.power_changed.connect(_on_power_changed)
	_refresh_screen()


func _exit_tree() -> void:
	if PowerGrid.power_changed.is_connected(_on_power_changed):
		PowerGrid.power_changed.disconnect(_on_power_changed)


func _process(delta: float) -> void:
	if seal_left > 0.0:
		seal_left -= delta
		if seal_left <= 0.0:
			end_seal()
	elif cooldown_left > 0.0:
		cooldown_left = maxf(0.0, cooldown_left - delta)
		if cooldown_left == 0.0:
			_refresh_screen()


func get_interaction_position() -> Vector3:
	return global_position + Vector3.UP * BODY_SIZE.y


func get_prompt(_player: Player) -> String:
	if not is_powered():
		return tr(&"ESCAPE_NO_POWER")
	if seal_left > 0.0:
		return tr(&"PROMPT_SEAL_ACTIVE") % [section_name(sealed_section), ceili(seal_left)]
	if cooldown_left > 0.0:
		return tr(&"PROMPT_SEAL_COOLDOWN") % ceili(cooldown_left)
	return tr(&"PROMPT_SEAL_START") % section_name(selected_target())


func is_usable(_player: Player) -> bool:
	return can_seal()


func get_hold_time(_player: Player) -> float:
	return hold_seconds


func get_hold_label(_player: Player) -> StringName:
	return &"ACTION_SEAL"


func needs_confirmation(_player: Player) -> bool:
	return can_seal()


func interact(player: Player) -> void:
	if not Net.is_authority() or not can_seal():
		return
	super.interact(player)
	seal(selected_target())


func is_powered() -> bool:
	return PowerGrid.is_powered(own_section)


func can_seal() -> bool:
	return is_powered() and seal_left <= 0.0 and cooldown_left <= 0.0 and selected_target() != &""


func selected_target() -> StringName:
	return targets[selected % targets.size()] if not targets.is_empty() else &""


## Nächstes Ziel (Wahlschalter).
func cycle_target() -> void:
	if targets.is_empty() or seal_left > 0.0:
		return
	selected = (selected + 1) % targets.size()
	_refresh_screen()


## Schottet `section` ab: alle Türen der Sektion schließen sich laut und bleiben gesperrt.
func seal(section: StringName) -> bool:
	if section == &"" or seal_left > 0.0 or cooldown_left > 0.0:
		return false
	sealed_section = section
	seal_left = seal_seconds
	for door: Door in section_doors(section):
		door.set_sealed(true, seal_noise)
	_audio.play()
	_refresh_screen()
	seal_started.emit(section)
	return true


## Hebt die Abschottung auf; die Abklingzeit beginnt.
func end_seal() -> void:
	if sealed_section == &"":
		return
	var section: StringName = sealed_section
	for door: Door in section_doors(section):
		door.set_sealed(false)
	sealed_section = &""
	seal_left = 0.0
	cooldown_left = cooldown_seconds
	_refresh_screen()
	seal_ended.emit(section)


func section_doors(section: StringName) -> Array[Door]:
	var out: Array[Door] = []
	for node: Node in get_tree().get_nodes_in_group(&"doors"):
		var door: Door = node as Door
		if door != null and door.power_section == section:
			out.append(door)
	return out


static func section_name(section: StringName) -> String:
	return TranslationServer.translate(StringName("SECTION_" + String(section).to_upper()))


func _on_power_changed(_section: StringName, _powered: bool) -> void:
	_refresh_screen()


func _refresh_screen() -> void:
	if _screen_material == null:
		return
	var p: ArtPalette = ArtPalette.current()
	var c: Color = p.signal_color(&"emergency" if seal_left > 0.0 or cooldown_left > 0.0 else &"amber")
	_screen_material.albedo_color = c.darkened(0.7)
	_screen_material.emission = c
	_screen_material.emission_energy_multiplier = screen_glow if is_powered() else 0.0
