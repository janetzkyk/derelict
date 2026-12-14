class_name TestShipLevel
extends ShipLevel
## Test-Schiff für P3-02 (--map=ship_test): drei Decks mit festem Grundriss. Jedes Deck hat
## einen Nord-Süd-Mittelgang (ModuleFactory); östlich davon liegen übereinander Treppenhaus A
## (Deck 1–2), Treppenhaus B (Deck 2–3), der Aufzug (alle Decks) und eine Leiter (Deck 1–2),
## westlich je ein Raum-Modul aus der Slice-Karte. Alle Lagen sind absolut in Zellen
## (gleiche x/z auf allen Decks), die Türen werden über closures geprüft.

const SPINE_SIZE := Vector2i(5, 45)
## Lichter im Mittelgang (Zeile), Spalte 1.
const SPINE_LIGHT_ROWS: Array[int] = [2, 10, 18, 26, 34, 42]
const SPINE_ALIEN_CELL := Vector2i(2, 31)

@export var stairs_lower_scene: PackedScene
@export var stairs_upper_scene: PackedScene
@export var elevator_scene: PackedScene
@export var ladder_lower_scene: PackedScene
@export var ladder_upper_scene: PackedScene
@export var medbay_scene: PackedScene
@export var engineering_scene: PackedScene
@export var pod_deck_scene: PackedScene


func _make_plans() -> Array[ShipDeckPlan]:
	var top := _plan(0)
	_add(top, "stairs_a", stairs_upper_scene, 4, 2, 13)
	_add(top, "lift", elevator_scene, 4, 34, 35)
	_add(top, "ladder_a", ladder_upper_scene, 4, 38, 39)
	_add_west(top, "pod_deck", pod_deck_scene, 0, -12, 20, "door_east", 24)
	top.built_modules.append(_spine(0, [13, 35, 39], [24], {}))

	var mid := _plan(1)
	_add(mid, "stairs_a", stairs_lower_scene, 4, 2, 3)
	_add(mid, "stairs_b", stairs_upper_scene, 4, 18, 29)
	_add(mid, "lift", elevator_scene, 4, 34, 35)
	_add(mid, "ladder_a", ladder_lower_scene, 4, 38, 39)
	_add_west(mid, "medbay", medbay_scene, 0, -22, 2, "door_east", 6)
	mid.built_modules.append(_spine(1, [3, 29, 35, 39], [6], {}))

	var low := _plan(2)
	_add(low, "stairs_b", stairs_lower_scene, 4, 18, 19)
	_add(low, "lift", elevator_scene, 4, 34, 35)
	_add_west(low, "engineering", engineering_scene, 2, -20, 10, "door_west", 23)
	low.built_modules.append(_spine(2, [19, 35], [23], {SPINE_ALIEN_CELL: SPAWN_ALIEN}))
	return [top, mid, low]


func _plan(index: int) -> ShipDeckPlan:
	var plan := ShipDeckPlan.new()
	plan.index = index
	plan.places.append("spine:0:0:0")
	return plan


## Verbinder-Modul östlich des Mittelgangs (Tür west), Tür auf Gangzeile `door_row`.
func _add(plan: ShipDeckPlan, id: String, scene: PackedScene, x: int, z: int, door_row: int) -> void:
	plan.modules[id] = scene
	plan.places.append("%s:0:%d:%d" % [id, x, z])
	plan.closures.append("%s:door_west = spine:door_east_r%d" % [id, door_row])
	var renames: Dictionary = {}
	for key: String in ["ROOM_CORRIDOR_STAIRS", "ROOM_LIFT", "ROOM_LADDER"]:
		renames[key] = "%s_%s_D%d" % [key, id.to_upper(), plan.index + 1]
	plan.room_renames[id] = renames


## Raum-Modul westlich des Mittelgangs.
func _add_west(plan: ShipDeckPlan, id: String, scene: PackedScene, turns: int, x: int, z: int,
		anchor: String, door_row: int) -> void:
	plan.modules[id] = scene
	plan.places.append("%s:%d:%d:%d" % [id, turns, x, z])
	plan.closures.append("%s:%s = spine:door_west_r%d" % [id, anchor, door_row])


## Mittelgang eines Decks mit Türen nach Osten/Westen (je erste Türzeile).
func _spine(index: int, east_rows: Array, west_rows: Array, extra: Dictionary) -> RoomModule:
	var doors: Array[Dictionary] = []
	for r: Variant in east_rows:
		doors.append({"side": &"east", "at": int(r), "name": "door_east_r%d" % int(r)})
	for r: Variant in west_rows:
		doors.append({"side": &"west", "at": int(r), "name": "door_west_r%d" % int(r)})
	var cells: Dictionary = extra.duplicate()
	for r: int in SPINE_LIGHT_ROWS:
		cells[Vector2i(1, r)] = "E"
	return ModuleFactory.rect_module(&"spine", SPINE_SIZE, "ROOM_CORRIDOR_D%d" % (index + 1),
		StringName("deck%d" % (index + 1)), doors, cells)