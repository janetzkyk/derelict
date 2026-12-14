class_name Elevator
extends Node3D
## Aufzug zwischen Decks (P3-02): ein Halt pro Deck. Nur der Spieler fährt (F2), Aliens
## nehmen die Treppen. Die Fahrt braucht Strom in der Sektion des Halts, dauert `ride_time`
## Sekunden, ist laut (an Abfahrt und Ankunft) und schließt vorher die Kabinentür.
## Die Schiffskarte legt den Aufzug an und ruft `add_stop()` je Deck (call down);
## die Knöpfe (ElevatorButton) rufen `ride()`.

signal ride_started(from_deck: int, to_deck: int)
signal ride_finished(to_deck: int)

const BUTTON_SCRIPT: Script = preload("res://scenes/levels/ship/elevator_button.gd")
## Abstand der beiden Knöpfe (hoch/runter) von der Kabinenmitte zur Seite.
const BUTTON_SIDE_OFFSET: float = 0.55
const STIMULUS_LABEL: String = "elevator"

## Fahrtdauer in Sekunden (Spezifikation P3-02).
@export var ride_time: float = 4.0
## Lärm an Abfahrt und Ankunft (Vorschlag).
@export var ride_noise: float = 0.6
## Türen in diesem Umkreis um einen Halt gehören zur Kabine.
@export var door_radius: float = 3.0

## Halte, sortiert von oben (Deck-Index klein) nach unten: [{position, deck, section}].
var stops: Array[Dictionary] = []
var is_riding: bool = false

var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	_audio = AudioStreamPlayer3D.new()
	_audio.bus = &"SFX"
	_audio.unit_size = 8.0
	_audio.max_distance = 45.0
	# ASSET: eigener Aufzugsklang (Motor, Seil); vorerst das Hochfahren der Konsolen.
	_audio.stream = Sfx.power_up()
	add_child(_audio)


## Halt auf einem Deck: `position` ist die Kabinenmitte auf Bodenhöhe (Welt), `facing` die
## Richtung zur Kabinentür (für die Lage der Knöpfe).
func add_stop(position_world: Vector3, deck: int, section: StringName, facing: Vector3) -> void:
	stops.append({"position": position_world, "deck": deck, "section": section})
	stops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["deck"]) < int(b["deck"]))
	var side: Vector3 = facing.cross(Vector3.UP).normalized()
	for direction: int in [-1, 1]:
		var button: Interactable = BUTTON_SCRIPT.new() as Interactable
		button.set(&"elevator", self)
		button.set(&"deck", deck)
		button.set(&"direction", direction)
		button.interactable_id = StringName("elevator_%s_%d_%s" % [name, deck, "up" if direction < 0 else "down"])
		add_child(button)
		button.global_position = position_world + side * BUTTON_SIDE_OFFSET * float(direction)


func stop_index(deck: int) -> int:
	for i: int in stops.size():
		if int(stops[i]["deck"]) == deck:
			return i
	return -1


## Ziel-Halt für eine Fahrt vom Deck `deck` in Richtung `direction` (-1 hoch, +1 runter), oder -1.
func target_index(deck: int, direction: int) -> int:
	var i: int = stop_index(deck)
	if i < 0:
		return -1
	var j: int = i + direction
	return j if j >= 0 and j < stops.size() else -1


func is_powered(index: int) -> bool:
	return PowerGrid.is_powered(stops[index]["section"] as StringName)


func can_ride(deck: int, direction: int) -> bool:
	var to: int = target_index(deck, direction)
	return not is_riding and to >= 0 and is_powered(stop_index(deck)) and is_powered(to)


## Fährt den Spieler vom Halt auf `deck` einen Halt nach oben (-1) oder unten (+1).
func ride(player: Player, deck: int, direction: int) -> void:
	if not can_ride(deck, direction) or not Net.is_authority():
		return
	var from: int = stop_index(deck)
	var to: int = target_index(deck, direction)
	is_riding = true
	var from_pos: Vector3 = stops[from]["position"] as Vector3
	var to_pos: Vector3 = stops[to]["position"] as Vector3
	ride_started.emit(deck, int(stops[to]["deck"]))
	player.begin_traversal(false)
	_set_doors(from_pos, false, player)
	StimulusBus.emit_sound(from_pos, ride_noise, self, false, STIMULUS_LABEL)
	_audio.global_position = from_pos + Vector3.UP
	_audio.play()
	await get_tree().create_timer(ride_time, false).timeout
	if not is_instance_valid(player) or player.is_dead:
		is_riding = false
		return
	# Der Spieler steht nach der Fahrt an derselben Stelle der Kabine, nur auf dem Zieldeck.
	player.global_position += to_pos - from_pos
	player.end_traversal()
	StimulusBus.emit_sound(to_pos, ride_noise, self, false, STIMULUS_LABEL)
	_audio.global_position = to_pos + Vector3.UP
	_audio.play()
	_set_doors(to_pos, true, player)
	is_riding = false
	ride_finished.emit(int(stops[to]["deck"]))


func _set_doors(at: Vector3, open: bool, by: Node) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"doors"):
		var door: Door = node as Door
		if door == null or door.global_position.distance_to(at) > door_radius:
			continue
		if open:
			door.open_door(by)
		else:
			door.close_door(by)
