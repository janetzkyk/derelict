extends Node
## Baut die Sektions-Varianten (P3-09) als RoomModule-Szenen aus kompakten Beschreibungen:
## Textkarte, Räume, Andockpunkte, Spawnpunkte (Items, Dokumente, Verstecke) und Requisiten.
## Aufruf: Godot --headless --path . res://tools/module_variants.tscn (als Szene, damit Autoloads laufen)
## Variante A jeder Sektion ist das handgebaute Modul aus Phase 2; hier entstehen B und C.
## Zusätzlich bekommt Variante A von Engineering und Kapseldeck Versteck-Punkte (mind. 4 je Sektion).

const MODULE_SCRIPT: String = "res://scenes/levels/modules/room_module.gd"
const SPAWN_SCRIPT: String = "res://scenes/levels/modules/spawn_point.gd"
const OUT_DIR: String = "res://scenes/levels/modules/"
const CRYO_POD: String = "res://scenes/props/cryo_pod.tscn"
const POWER_CONSOLE: String = "res://scenes/interactables/power_console.tscn"
const FUSE_BOX: String = "res://scenes/interactables/fuse_box.tscn"
const MACHINE_HUM: String = "res://scenes/props/machine_hum.tscn"
const ESCAPE_POD: String = "res://scenes/escape/escape_pod.tscn"
const POD_CONSOLE: String = "res://scenes/escape/pod_console.tscn"
const SET_PIECE: String = "res://scenes/props/set_piece.tscn"
const SHIP_MAP_TERMINAL: String = "res://scenes/interactables/ship_map_terminal.tscn"
const SET_PIECE_DIR: String = "res://resources/props/set_pieces/"
const HAZARD_ZONE_SCRIPT: String = "res://scenes/hazards/hazard_zone.gd"
const RADIATION: String = "res://resources/hazards/radiation.tres"
const VACUUM: String = "res://resources/hazards/vacuum.tres"
const EVA_ZONE_SCRIPT: String = "res://scenes/hazards/eva_zone.gd"
const VEGETATION_SCRIPT: String = "res://scenes/props/vegetation_patch.gd"
## Hydroponik-Nebel (FogVolume, nur sichtbar mit volumetrischem Nebel: Qualität Mittel/Hoch).
const FOG_DENSITY: float = 0.35
const FOG_ALBEDO := Color(0.75, 0.85, 0.72)
const FOG_HEIGHT: float = 2.4
## Richtungen (in den Raum): Yaw so, dass lokales +Z dorthin zeigt.
## Ausnahme Stromkonsole: wie im Original-Modul steht sie an der Ostwand mit Yaw EAST.
const SOUTH: float = 0.0
const NORTH: float = PI
const EAST: float = PI * 0.5
const WEST: float = -PI * 0.5
## Abstand der Versteck-Rückseite von der Wandfläche.
const HIDE_WALL_GAP: float = 0.1
const HIDE_DEPTH: Dictionary = {&"bed": 0.95, &"crate": 1.1, &"cryo": 0.95, &"locker": 0.8}


func _ready() -> void:
	for v: Dictionary in _variants():
		_save(v)
	_add_hides("engineering.tscn", [
		_hide(&"crate", Vector2(1.0, 12.5), EAST),
		_hide(&"crate", Vector2(20.0, 6.5), WEST),
	])
	_add_hides("pod_deck.tscn", [
		_hide(&"crate", Vector2(7.0, 12.0), NORTH),
		_hide(&"locker", Vector2(12.0, 2.5), WEST),
		_hide(&"crate", Vector2(12.0, 8.5), WEST),
		_item(9.5, 8.5), _item(2.5, 10.5),
	])
	get_tree().quit()


## Versteck an einer Wandfläche: `wall` ist der Punkt auf der Wandfläche (x/z in Zellen),
## `facing` die Richtung in den Raum.
func _hide(kind: StringName, wall: Vector2, facing: float) -> Dictionary:
	var dir := Vector3(sin(facing), 0.0, cos(facing))
	var depth: float = float(HIDE_DEPTH[kind])
	var pos: Vector3 = Vector3(wall.x, 0.0, wall.y) + dir * (HIDE_WALL_GAP + depth * 0.5)
	return {"kind": 2, "pos": pos, "yaw": facing, "tag": kind}


func _item(x: float, z: float, tag: StringName = &"") -> Dictionary:
	return {"kind": 0, "pos": Vector3(x, 0.0, z), "yaw": 0.0, "tag": tag}


func _doc(x: float, z: float, tag: StringName = &"") -> Dictionary:
	return {"kind": 1, "pos": Vector3(x, 0.0, z), "yaw": 0.0, "tag": tag}


func _prop(path: String, name: String, pos: Vector3, yaw: float = 0.0, props: Dictionary = {}) -> Dictionary:
	return {"path": path, "name": name, "pos": pos, "yaw": yaw, "props": props}


func _variants() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# --- Medbay B: Kryo-Bucht (Start) mit Behandlung, Lager und Isolierstation ---
	out.append({
		"file": "medbay_b.tscn", "node": "MedbayB", "id": &"medbay_b", "section": &"medbay",
		"rows": [
			"#####################",
			"#.E.........L#....E.#",
			"#............#......#",
			"#............#......#",
			"D............D......#",
			"D............D......#",
			"#....P.......#......#",
			"#............#.....L#",
			"#L...........#......#",
			"####DD#########DD####",
			"#........#..........#",
			"#.c.....L#....E.....#",
			"#........#..........#",
			"#L.E.....#.........L#",
			"##############DD#####",
		],
		"rooms": {"ROOM_CRYO": Rect2i(1, 1, 12, 8), "ROOM_TREATMENT": Rect2i(14, 1, 6, 8),
			"ROOM_MED_STORAGE": Rect2i(1, 10, 8, 4), "ROOM_ISOLATION": Rect2i(10, 10, 10, 4)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0), "door_south": Vector3(15.0, 0.0, 14.5)},
		"spawns": [
			_item(10.5, 7.5), _item(17.5, 3.5), _item(3.5, 12.5), _item(12.5, 12.5), _item(17.5, 11.5),
			_doc(9.5, 5.5), _doc(15.5, 6.5), _doc(6.5, 10.5), _doc(18.5, 10.5, &"startcode"),
			_hide(&"cryo", Vector2(10.0, 1.0), SOUTH), _hide(&"bed", Vector2(12.0, 10.0), SOUTH),
			_hide(&"bed", Vector2(20.0, 4.5), WEST),
		],
		"props": [
			_prop(CRYO_POD, "CryoPodStart", Vector3(5.5, 0.0, 3.4), 0.0, {"lid_open": true, "occupied": false}),
			_prop(CRYO_POD, "CryoPod2", Vector3(2.5, 0.0, 3.4)),
			_prop(CRYO_POD, "CryoPod3", Vector3(8.5, 0.0, 3.4)),
		],
	})
	# --- Medbay C: zentrale Kryo-Bucht, Labor-Station und Büro an der Seite ---
	out.append({
		"file": "medbay_c.tscn", "node": "MedbayC", "id": &"medbay_c", "section": &"medbay",
		"rows": [
			"###################",
			"#L......#.E.......#",
			"#.......#.........#",
			"#..E....D.........D",
			"#.......D.........D",
			"#.......#.........#",
			"#L......#..P......#",
			"####DD###.........#",
			"#.......#........L#",
			"#.......D.........#",
			"#.c.....D.........#",
			"#.......#.....E...#",
			"#L.....L#L........#",
			"###################",
		],
		"rooms": {"ROOM_TREATMENT": Rect2i(1, 1, 7, 6), "ROOM_CRYO": Rect2i(9, 1, 9, 12),
			"ROOM_MED_STORAGE": Rect2i(1, 8, 7, 5)},
		"anchors": {"door_east": Vector3(18.5, 0.0, 4.0)},
		"spawns": [
			_item(4.5, 2.5), _item(15.5, 9.5), _item(3.5, 10.5), _item(12.5, 11.5), _item(16.5, 6.5),
			_doc(6.5, 5.5), _doc(10.5, 8.5), _doc(5.5, 9.5), _doc(16.5, 2.5),
			_hide(&"bed", Vector2(1.0, 4.0), EAST), _hide(&"cryo", Vector2(18.0, 11.5), WEST),
		],
		"props": [
			_prop(CRYO_POD, "CryoPodStart", Vector3(12.5, 0.0, 3.4), 0.0, {"lid_open": true, "occupied": false}),
			_prop(CRYO_POD, "CryoPod2", Vector3(15.5, 0.0, 3.4)),
			_prop(CRYO_POD, "CryoPod3", Vector3(12.5, 0.0, 9.6)),
		],
	})
	# --- Engineering B: Generatorhalle und Werkstatt ---
	out.append({
		"file": "engineering_b.tscn", "node": "EngineeringB", "id": &"engineering_b", "section": &"engineering",
		"rows": [
			"###################",
			"#.E..............L#",
			"#.................#",
			"#...MMM.....MMM...#",
			"D...MMM.....MMM...#",
			"D...MMM.....MMM...#",
			"#.................#",
			"#........E........#",
			"#L................#",
			"#................L#",
			"########DD#########",
			"#.................#",
			"#.c...........c...#",
			"#......MM.........#",
			"#L.E.............L#",
			"#.................#",
			"#############DD####",
		],
		"rooms": {"ROOM_ENGINEERING": Rect2i(1, 1, 17, 9), "ROOM_ENG_WORKSHOP": Rect2i(1, 11, 17, 5)},
		"noise": {"ROOM_ENGINEERING": 0.5},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0), "door_south": Vector3(14.0, 0.0, 16.5)},
		"spawns": [
			_item(8.5, 2.5), _item(15.5, 7.5), _item(4.5, 12.5), _item(11.5, 14.5),
			_doc(2.5, 6.5), _doc(12.5, 11.5), _doc(9.5, 15.5),
			_hide(&"crate", Vector2(18.0, 12.5), WEST),
		],
		"props": [
			_prop(POWER_CONSOLE, "PowerConsole", Vector3(17.4, 0.0, 6.5), EAST),
			_prop(FUSE_BOX, "FuseBox", Vector3(4.5, 0.0, 1.15)),
			_prop(MACHINE_HUM, "MachineHum", Vector3(9.5, 1.5, 4.5)),
		],
	})
	# --- Engineering C: Maschinenhalle mit Leitstand und Lager ---
	out.append({
		"file": "engineering_c.tscn", "node": "EngineeringC", "id": &"engineering_c", "section": &"engineering",
		"rows": [
			"#####################",
			"#.E..........L#....L#",
			"#.............#.....#",
			"#...MMM..MMM..D.....#",
			"#...MMM..MMM..D.E...#",
			"D...MMM..MMM..#.....#",
			"D.............#L....#",
			"#.............#######",
			"#.............#.....#",
			"#......E......#....L#",
			"#.............D.....#",
			"#L............D.c...#",
			"#.............#.....#",
			"#L...........L#L....#",
			"######DD#############",
		],
		"rooms": {"ROOM_ENGINEERING": Rect2i(1, 1, 13, 13), "ROOM_ENG_CONTROL": Rect2i(15, 1, 5, 6),
			"ROOM_ENG_STORAGE": Rect2i(15, 8, 5, 6)},
		"noise": {"ROOM_ENGINEERING": 0.5},
		"anchors": {"door_west": Vector3(0.5, 0.0, 6.0), "door_south": Vector3(7.0, 0.0, 14.5)},
		"spawns": [
			_item(7.5, 2.5), _item(17.5, 4.5), _item(11.5, 9.5), _item(17.5, 12.5), _item(3.5, 8.5),
			_doc(12.5, 6.5), _doc(18.5, 2.5), _doc(4.5, 12.5),
		],
		"props": [
			_prop(POWER_CONSOLE, "PowerConsole", Vector3(19.4, 0.0, 3.5), EAST),
			_prop(FUSE_BOX, "FuseBox", Vector3(17.5, 0.0, 1.15)),
			_prop(MACHINE_HUM, "MachineHum", Vector3(7.5, 1.5, 4.5)),
		],
	})
	# --- Kapseldeck B: Kapselhalle mit Vorbereitungsraum ---
	out.append({
		"file": "pod_deck_b.tscn", "node": "PodDeckB", "id": &"pod_deck_b", "section": &"pod_deck",
		"rows": [
			"###############",
			"#..L#E.......f#",
			"#...#.........#",
			"#...D.........#",
			"#L..D.........D",
			"#...#.........D",
			"#...#.........#",
			"#.E.#.........#",
			"#...#........L#",
			"#L..#L........#",
			"###############",
		],
		"rooms": {"ROOM_POD_DECK": Rect2i(5, 1, 9, 9), "ROOM_POD_PREP": Rect2i(1, 1, 3, 9)},
		"anchors": {"door_east": Vector3(14.5, 0.0, 5.0)},
		"spawns": [_item(2.5, 6.5), _item(11.5, 8.5), _doc(6.5, 6.5), _doc(2.5, 2.5)],
		"props": [
			_prop(ESCAPE_POD, "EscapePod", Vector3(7.5, 0.0, 6.5)),
			_prop(POD_CONSOLE, "PodConsole", Vector3(8.5, 0.0, 1.35)),
		],
	})
	# --- Kapseldeck C: Kapselhalle oben, Spindgang unten ---
	out.append({
		"file": "pod_deck_c.tscn", "node": "PodDeckC", "id": &"pod_deck_c", "section": &"pod_deck",
		"rows": [
			"#############",
			"#E........f.#",
			"#...........#",
			"#...........#",
			"#...........#",
			"#...........#",
			"#...........#",
			"#..........L#",
			"#...........#",
			"#####DD######",
			"#L.........L#",
			"D...........#",
			"D....E......#",
			"#L.........L#",
			"#############",
		],
		"rooms": {"ROOM_POD_DECK": Rect2i(1, 1, 11, 8), "ROOM_POD_LOCKERS": Rect2i(1, 10, 11, 4)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 12.0)},
		"spawns": [_item(9.5, 6.5), _item(6.5, 11.5), _doc(10.5, 2.5), _doc(9.5, 12.5)],
		"props": [
			_prop(ESCAPE_POD, "EscapePod", Vector3(3.5, 0.0, 5.0)),
			_prop(POD_CONSOLE, "PodConsole", Vector3(8.5, 0.0, 1.35)),
		],
	})
	out.append_array(_variants_p310())
	out.append_array(_variants_p311())
	return out


## P3-10: Brücke, Reaktorkern, Forschungslabor, Crew-Quartiere (je 3 Varianten).
func _variants_p310() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var amber := Color(1.0, 0.72, 0.3)
	var red := Color(1.0, 0.2, 0.15)
	var cyan := Color(0.4, 0.85, 1.0)
	# --- Brücke A: Kommandoraum unten, Kapitän / Navigation / Funk oben ---
	out.append({
		"file": "bridge_a.tscn", "node": "BridgeA", "id": &"bridge_a", "section": &"bridge",
		"rows": [
			"##################",
			"#....#......#....#",
			"#....#......#....#",
			"#....#......#....#",
			"#L...#......#...L#",
			"###DD###DD####DD##",
			"#......E.........#",
			"D................#",
			"D................#",
			"#................#",
			"#L..............L#",
			"##################",
		],
		"rooms": {"ROOM_BRIDGE_CAPTAIN": Rect2i(1, 1, 4, 4), "ROOM_BRIDGE_NAV": Rect2i(6, 1, 6, 4),
			"ROOM_BRIDGE_COMMS": Rect2i(13, 1, 4, 4), "ROOM_BRIDGE": Rect2i(1, 6, 16, 5)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 8.0)},
		"spawns": [
			_item(12.5, 7.5), _item(3.5, 8.5), _item(8.5, 3.5), _item(14.5, 3.0),
			_doc(2.5, 3.5, &"startcode"), _doc(10.5, 2.5), _doc(5.5, 9.5),
			_hide(&"bed", Vector2(5.0, 2.5), WEST),
		],
		"props": [
			_piece("computer", "StartcodeTerminal", Vector3(1.3, 0.0, 2.0), EAST, amber),
			_piece("computer", "DistressConsole", Vector3(16.7, 0.0, 2.0), WEST, red),
			_piece("desk", "NavConsole", Vector3(9.0, 0.0, 1.5), SOUTH),
			_prop(SHIP_MAP_TERMINAL, "ShipMapTerminal", Vector3(12.5, 0.0, 10.75), NORTH, {"interactable_id": &"ship_map_bridge", "own_section": &"bridge"}),
			_piece("computer", "HelmConsole1", Vector3(6.5, 0.0, 10.7), NORTH, amber),
			_piece("computer", "HelmConsole2", Vector3(9.5, 0.0, 10.7), NORTH, amber),
		],
	})
	# --- Brücke B: quadratischer Kommandoraum, Kapitän und Funk im Süden ---
	out.append({
		"file": "bridge_b.tscn", "node": "BridgeB", "id": &"bridge_b", "section": &"bridge",
		"rows": [
			"##############",
			"#L....E.....L#",
			"#............#",
			"#............#",
			"#............#",
			"#............D",
			"#............D",
			"#............#",
			"#L..........L#",
			"##DD######DD##",
			"#....#.......#",
			"#....#.......#",
			"#L...#......L#",
			"##############",
		],
		"rooms": {"ROOM_BRIDGE": Rect2i(1, 1, 12, 8), "ROOM_BRIDGE_CAPTAIN": Rect2i(1, 10, 4, 3),
			"ROOM_BRIDGE_COMMS": Rect2i(6, 10, 7, 3)},
		"anchors": {"door_east": Vector3(13.5, 0.0, 6.0)},
		"spawns": [
			_item(3.5, 6.5), _item(10.5, 6.5), _item(9.5, 11.5),
			_doc(3.0, 11.5, &"startcode"), _doc(10.5, 2.5), _doc(7.0, 11.2),
		],
		"props": [
			_piece("desk", "CommandDesk", Vector3(7.0, 0.0, 2.2), SOUTH),
			_prop(SHIP_MAP_TERMINAL, "ShipMapTerminal", Vector3(12.7, 0.0, 3.0), WEST, {"interactable_id": &"ship_map_bridge", "own_section": &"bridge"}),
			_piece("computer", "StartcodeTerminal", Vector3(1.3, 0.0, 10.8), EAST, amber),
			_piece("computer", "DistressConsole", Vector3(8.5, 0.0, 12.7), NORTH, red),
		],
	})
	# --- Brücke C: lange Brücke, Kapitän und Funk im Osten ---
	out.append({
		"file": "bridge_c.tscn", "node": "BridgeC", "id": &"bridge_c", "section": &"bridge",
		"rows": [
			"##################",
			"#......E.....#..L#",
			"#............#...#",
			"#............D...#",
			"D............D...#",
			"D............#..L#",
			"#............#####",
			"#............#...#",
			"#............D...#",
			"#............D...#",
			"#L..........L#..L#",
			"##################",
		],
		"rooms": {"ROOM_BRIDGE": Rect2i(1, 1, 12, 10), "ROOM_BRIDGE_CAPTAIN": Rect2i(14, 1, 3, 5),
			"ROOM_BRIDGE_COMMS": Rect2i(14, 7, 3, 4)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0)},
		"spawns": [
			_item(6.5, 6.5), _item(10.5, 8.5), _item(15.0, 8.5), _item(3.5, 9.0),
			_doc(15.0, 2.5, &"startcode"), _doc(6.5, 3.5), _doc(9.5, 9.5),
		],
		"props": [
			_piece("desk", "HelmDesk1", Vector3(4.0, 0.0, 1.5), SOUTH),
			_piece("desk", "HelmDesk2", Vector3(10.0, 0.0, 1.5), SOUTH),
			_prop(SHIP_MAP_TERMINAL, "ShipMapTerminal", Vector3(1.3, 0.0, 8.0), EAST, {"interactable_id": &"ship_map_bridge", "own_section": &"bridge"}),
			_piece("computer", "StartcodeTerminal", Vector3(15.0, 0.0, 5.7), NORTH, amber),
			_piece("computer", "DistressConsole", Vector3(15.0, 0.0, 10.7), NORTH, red),
		],
	})
	# --- Reaktor A: Leitstand und Brennstab-Kammer links, Reaktorhalle rechts ---
	out.append({
		"file": "reactor_core_a.tscn", "node": "ReactorCoreA", "id": &"reactor_core_a", "section": &"reactor_core",
		"rows": [
			"################",
			"#L.....#.......#",
			"#......#.......#",
			"#......D..MMM..#",
			"#......D..MMM..#",
			"#L.....#..MMM..#",
			"###DD###.......#",
			"#......#.......#",
			"D......D.......#",
			"D......D.......#",
			"#......#.......#",
			"#......#.......#",
			"#L.....#L.....L#",
			"################",
		],
		"rooms": {"ROOM_REACTOR_CONTROL": Rect2i(1, 1, 6, 5), "ROOM_REACTOR_FUEL": Rect2i(1, 7, 6, 6),
			"ROOM_REACTOR_CORE": Rect2i(8, 1, 7, 12)},
		"noise": {"ROOM_REACTOR_CORE": 0.6},
		"anchors": {"door_west": Vector3(0.5, 0.0, 9.0)},
		"spawns": [
			_item(3.5, 3.5), _item(9.0, 10.5), _item(13.5, 10.5), _item(3.0, 9.5),
			_doc(2.5, 2.5), _doc(5.5, 8.5), _doc(9.0, 8.0),
		],
		"props": [
			_piece("computer", "SelfDestructPanel", Vector3(3.5, 0.0, 1.3), SOUTH, red),
			_piece("access_point", "ReactorConsole", Vector3(6.75, 0.0, 1.8), WEST, amber),
			_piece("fuel_rod", "FuelRodChamber", Vector3(5.5, 0.0, 12.4), NORTH),
			_piece("fuel_rod", "FuelRod2", Vector3(4.2, 0.0, 12.4), NORTH),
			_marker("ReactorPodSlot", Vector3(11.5, 0.0, 10.0)),
			_zone("RadiationCore", Vector3(11.5, 0.0, 4.0), Vector3(5.0, 2.6, 5.0)),
			_zone("RadiationFuel", Vector3(4.85, 0.0, 12.0), Vector3(2.4, 2.6, 1.6)),
		],
	})
	# --- Reaktor B: Halle links, Leitstand und Brennstäbe rechts ---
	out.append({
		"file": "reactor_core_b.tscn", "node": "ReactorCoreB", "id": &"reactor_core_b", "section": &"reactor_core",
		"rows": [
			"##################",
			"#L..........#....#",
			"#...........#....#",
			"#...MMM.....D....#",
			"#...MMM.....D...L#",
			"#...MMM.....#....#",
			"#...........##DD##",
			"D...........#....#",
			"D...........D....#",
			"#...........D....#",
			"#...........#....#",
			"#L.........L#...L#",
			"#...........#....#",
			"##################",
		],
		"rooms": {"ROOM_REACTOR_CORE": Rect2i(1, 1, 11, 12), "ROOM_REACTOR_CONTROL": Rect2i(13, 1, 4, 5),
			"ROOM_REACTOR_FUEL": Rect2i(13, 7, 4, 6)},
		"noise": {"ROOM_REACTOR_CORE": 0.6},
		"anchors": {"door_west": Vector3(0.5, 0.0, 8.0)},
		"spawns": [
			_item(9.5, 9.5), _item(2.5, 9.5), _item(14.5, 3.5), _item(14.0, 11.5),
			_doc(15.0, 2.5), _doc(4.0, 10.5), _doc(10.0, 2.0),
		],
		"props": [
			_piece("computer", "SelfDestructPanel", Vector3(14.5, 0.0, 1.3), SOUTH, red),
			_piece("fuel_rod", "FuelRodChamber", Vector3(16.3, 0.0, 8.5), WEST),
			_piece("fuel_rod", "FuelRod2", Vector3(16.3, 0.0, 10.0), WEST),
			_marker("ReactorPodSlot", Vector3(8.5, 0.0, 10.0)),
			_zone("RadiationCore", Vector3(5.5, 0.0, 4.0), Vector3(5.0, 2.6, 5.0)),
			_zone("RadiationFuel", Vector3(16.2, 0.0, 9.25), Vector3(1.5, 2.6, 2.5)),
		],
	})
	# --- Reaktor C: Halle oben, Brennstäbe und Leitstand unten ---
	out.append({
		"file": "reactor_core_c.tscn", "node": "ReactorCoreC", "id": &"reactor_core_c", "section": &"reactor_core",
		"rows": [
			"##############",
			"#L..........L#",
			"#............#",
			"#.MMM........#",
			"#.MMM........#",
			"#.MMM........#",
			"#............#",
			"#............#",
			"#L...........#",
			"###DD####DD###",
			"#.....#......#",
			"#.....#......D",
			"#.....D......D",
			"#.....D......#",
			"#L....#.....L#",
			"##############",
		],
		"rooms": {"ROOM_REACTOR_CORE": Rect2i(1, 1, 12, 8), "ROOM_REACTOR_FUEL": Rect2i(1, 10, 5, 5),
			"ROOM_REACTOR_CONTROL": Rect2i(7, 10, 6, 5)},
		"noise": {"ROOM_REACTOR_CORE": 0.6},
		"anchors": {"door_east": Vector3(13.5, 0.0, 12.0)},
		"spawns": [
			_item(10.5, 3.5), _item(9.5, 7.5), _item(3.0, 11.5), _item(9.0, 12.0),
			_doc(11.0, 11.0), _doc(2.5, 12.5), _doc(10.5, 2.0),
		],
		"props": [
			_piece("computer", "SelfDestructPanel", Vector3(10.0, 0.0, 14.7), NORTH, red),
			_piece("access_point", "ReactorConsole", Vector3(7.3, 0.0, 10.8), EAST, amber),
			_piece("fuel_rod", "FuelRodChamber", Vector3(4.0, 0.0, 14.4), NORTH),
			_piece("fuel_rod", "FuelRod2", Vector3(5.3, 0.0, 14.4), NORTH),
			_marker("ReactorPodSlot", Vector3(10.0, 0.0, 5.5)),
			_zone("RadiationCore", Vector3(3.5, 0.0, 4.5), Vector3(4.5, 2.6, 5.0)),
			_zone("RadiationFuel", Vector3(4.65, 0.0, 14.1), Vector3(2.4, 2.6, 1.6)),
		],
	})
	# --- Forschungslabor A: Büro und Probenraum oben, Labor unten ---
	out.append({
		"file": "research_lab_a.tscn", "node": "ResearchLabA", "id": &"research_lab_a", "section": &"research_lab",
		"rows": [
			"################",
			"#......#.......#",
			"#......#.......#",
			"#......D.......#",
			"#......D.......#",
			"#L.....#......L#",
			"###DD#####DD####",
			"#..............#",
			"D..............#",
			"D..............#",
			"#L.....E......L#",
			"################",
		],
		"rooms": {"ROOM_RESEARCH_OFFICE": Rect2i(1, 1, 6, 5), "ROOM_RESEARCH_SPECIMENS": Rect2i(8, 1, 7, 5),
			"ROOM_RESEARCH_LAB": Rect2i(1, 7, 14, 4)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 9.0)},
		"spawns": [
			_item(2.5, 3.0), _item(12.5, 4.0), _item(3.0, 8.5), _item(12.0, 8.0),
			_doc(5.0, 3.5), _doc(2.0, 2.2), _doc(9.0, 4.0), _doc(14.0, 2.5), _doc(9.5, 9.5), _doc(13.5, 9.0),
			_hide(&"cryo", Vector2(4.0, 11.0), NORTH), _hide(&"cryo", Vector2(11.0, 11.0), NORTH),
		],
		"props": [
			_piece("specimen", "SampleCage1", Vector3(10.0, 0.0, 2.0), SOUTH),
			_piece("cocoon", "SampleCage2", Vector3(12.5, 0.0, 2.0), SOUTH),
			_piece("desk", "LabDesk", Vector3(3.5, 0.0, 1.5), SOUTH),
			_piece("desk", "LabBench", Vector3(6.5, 0.0, 7.5), SOUTH),
			_piece("shelves", "SampleShelves", Vector3(14.75, 0.0, 8.5), WEST),
		],
	})
	# --- Forschungslabor B: großes Labor, Büro und Probenraum im Osten ---
	out.append({
		"file": "research_lab_b.tscn", "node": "ResearchLabB", "id": &"research_lab_b", "section": &"research_lab",
		"rows": [
			"##################",
			"#..........#.....#",
			"#..........#.....#",
			"#..........D.....#",
			"D..........D....L#",
			"D..........#######",
			"#..........#.....#",
			"#..........D.....#",
			"#..........D.....#",
			"#..........#.....#",
			"#L........L#L...L#",
			"##################",
		],
		"rooms": {"ROOM_RESEARCH_LAB": Rect2i(1, 1, 10, 10), "ROOM_RESEARCH_OFFICE": Rect2i(12, 1, 5, 4),
			"ROOM_RESEARCH_SPECIMENS": Rect2i(12, 6, 5, 5)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0)},
		"spawns": [
			_item(3.0, 3.0), _item(8.5, 8.5), _item(14.0, 3.0), _item(13.5, 8.5),
			_doc(2.5, 8.5), _doc(8.0, 2.0), _doc(13.0, 2.5), _doc(15.5, 2.8), _doc(13.5, 9.5), _doc(4.5, 5.5),
			_hide(&"cryo", Vector2(5.0, 1.0), SOUTH),
		],
		"props": [
			_piece("desk", "LabBench", Vector3(7.0, 0.0, 3.0), SOUTH),
			_piece("specimen", "SampleCage1", Vector3(15.0, 0.0, 7.0), SOUTH),
			_piece("cocoon", "SampleCage2", Vector3(15.5, 0.0, 9.0), WEST),
			_piece("desk", "LabDesk", Vector3(14.5, 0.0, 1.5), SOUTH),
		],
	})
	# --- Forschungslabor C: Büro und Probenraum oben, Labor unten ---
	out.append({
		"file": "research_lab_c.tscn", "node": "ResearchLabC", "id": &"research_lab_c", "section": &"research_lab",
		"rows": [
			"##############",
			"#L....#.....L#",
			"#.....#......#",
			"#.....D......#",
			"#.....D......#",
			"#L....#......#",
			"####DD###DD###",
			"#............#",
			"#............#",
			"#............D",
			"#............D",
			"#............#",
			"#L..........L#",
			"##############",
		],
		"rooms": {"ROOM_RESEARCH_OFFICE": Rect2i(1, 1, 5, 5), "ROOM_RESEARCH_SPECIMENS": Rect2i(7, 1, 6, 5),
			"ROOM_RESEARCH_LAB": Rect2i(1, 7, 12, 6)},
		"anchors": {"door_east": Vector3(13.5, 0.0, 10.0)},
		"spawns": [
			_item(3.0, 3.5), _item(8.5, 4.0), _item(9.5, 8.5), _item(3.5, 11.0),
			_doc(4.5, 4.0), _doc(12.0, 3.5), _doc(9.0, 11.5), _doc(5.5, 9.5), _doc(2.5, 2.5),
			_hide(&"cryo", Vector2(6.0, 13.0), NORTH),
		],
		"props": [
			_piece("specimen", "SampleCage1", Vector3(9.0, 0.0, 2.0), SOUTH),
			_piece("cocoon", "SampleCage2", Vector3(11.0, 0.0, 4.0), WEST),
			_piece("desk", "LabDesk", Vector3(3.5, 0.0, 1.5), SOUTH),
			_piece("desk", "LabBench", Vector3(4.0, 0.0, 8.0), SOUTH),
			_piece("shelves", "SampleShelves", Vector3(1.25, 0.0, 9.5), EAST),
		],
	})
	# --- Crew-Quartiere A: drei Kabinen oben, Messe unten ---
	out.append({
		"file": "crew_quarters_a.tscn", "node": "CrewQuartersA", "id": &"crew_quarters_a", "section": &"crew_quarters",
		"rows": [
			"##################",
			"#....#.....#.....#",
			"#....#.....#.....#",
			"#....#.....#.....#",
			"#L...#L....#L...L#",
			"##DD###DD####DD###",
			"#................#",
			"D................#",
			"D................#",
			"#................#",
			"#L......E.......L#",
			"##################",
		],
		"rooms": {"ROOM_CREW_CABIN_1": Rect2i(1, 1, 4, 4), "ROOM_CREW_CABIN_2": Rect2i(6, 1, 5, 4),
			"ROOM_CREW_CABIN_3": Rect2i(12, 1, 5, 4), "ROOM_CREW_QUARTERS": Rect2i(1, 6, 16, 5)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 8.0)},
		"spawns": [
			_item(3.0, 3.0), _item(9.0, 3.0), _item(14.0, 3.0), _item(3.5, 9.0), _item(14.0, 9.5),
			_doc(4.0, 3.5), _doc(10.0, 3.5), _doc(15.5, 3.0), _doc(8.5, 10.0), _doc(13.0, 7.0),
			_hide(&"bed", Vector2(3.0, 1.0), SOUTH), _hide(&"bed", Vector2(8.5, 1.0), SOUTH),
			_hide(&"bed", Vector2(14.5, 1.0), SOUTH),
		],
		"props": [
			_piece("desk", "MessTable1", Vector3(6.0, 0.0, 8.5), SOUTH),
			_piece("desk", "MessTable2", Vector3(12.0, 0.0, 8.5), SOUTH),
			_piece("shelves", "CrewShelves", Vector3(16.75, 0.0, 7.5), WEST),
		],
	})
	# --- Crew-Quartiere B: Messe links, zwei Kabinen rechts ---
	out.append({
		"file": "crew_quarters_b.tscn", "node": "CrewQuartersB", "id": &"crew_quarters_b", "section": &"crew_quarters",
		"rows": [
			"####################",
			"#L.......#.........#",
			"#........#.........#",
			"#........D.........#",
			"D........D........L#",
			"D........##DD#######",
			"#........#.........#",
			"#........#.........#",
			"#L......L#L.......L#",
			"####################",
		],
		"rooms": {"ROOM_CREW_QUARTERS": Rect2i(1, 1, 8, 8), "ROOM_CREW_CABIN_1": Rect2i(10, 1, 9, 4),
			"ROOM_CREW_CABIN_2": Rect2i(10, 6, 9, 3)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0)},
		"spawns": [
			_item(6.5, 7.0), _item(3.0, 2.5), _item(14.0, 3.0), _item(17.0, 7.5), _item(11.5, 3.0),
			_doc(5.5, 2.0), _doc(2.5, 4.0), _doc(16.0, 3.0), _doc(12.0, 7.0), _doc(7.5, 7.5),
			_hide(&"bed", Vector2(12.0, 1.0), SOUTH), _hide(&"bed", Vector2(16.0, 1.0), SOUTH),
			_hide(&"bed", Vector2(14.5, 9.0), NORTH),
		],
		"props": [
			_piece("desk", "MessTable1", Vector3(3.0, 0.0, 6.5), SOUTH),
			_piece("desk", "MessTable2", Vector3(7.0, 0.0, 2.5), SOUTH),
		],
	})
	# --- Crew-Quartiere C: zwei Kabinen links, Aufenthaltsraum rechts ---
	out.append({
		"file": "crew_quarters_c.tscn", "node": "CrewQuartersC", "id": &"crew_quarters_c", "section": &"crew_quarters",
		"rows": [
			"################",
			"#L....#L......L#",
			"#.....#........#",
			"#.....D........#",
			"#.....D........#",
			"#L....#........#",
			"###DD##........#",
			"#.....#........D",
			"#.....D........D",
			"#.....D........#",
			"#.....#........#",
			"#L....#L......L#",
			"#.....#........#",
			"################",
		],
		"rooms": {"ROOM_CREW_CABIN_1": Rect2i(1, 1, 5, 5), "ROOM_CREW_CABIN_2": Rect2i(1, 7, 5, 6),
			"ROOM_CREW_QUARTERS": Rect2i(7, 1, 8, 12)},
		"anchors": {"door_east": Vector3(15.5, 0.0, 8.0)},
		"spawns": [
			_item(3.5, 3.5), _item(3.5, 9.5), _item(9.0, 2.5), _item(13.0, 6.0), _item(10.0, 12.0),
			_doc(5.0, 2.5), _doc(2.5, 10.5), _doc(11.0, 2.5), _doc(9.0, 9.0), _doc(13.0, 12.0),
			_hide(&"bed", Vector2(3.5, 1.0), SOUTH), _hide(&"bed", Vector2(3.5, 13.0), NORTH),
		],
		"props": [
			_piece("desk", "MessTable1", Vector3(9.5, 0.0, 4.0), SOUTH),
			_piece("desk", "MessTable2", Vector3(12.5, 0.0, 10.0), SOUTH),
			_piece("shelves", "CrewShelves", Vector3(14.75, 0.0, 4.5), WEST),
		],
	})
	return out


func _eva(name: String, pos: Vector3, size: Vector3) -> Dictionary:
	return {"eva": true, "name": name, "pos": pos, "yaw": 0.0, "props": {"size": size}}


func _veg(name: String, pos: Vector3, size: Vector3, seed_value: int) -> Dictionary:
	return {"veg": true, "name": name, "pos": pos, "yaw": 0.0, "props": {"size": size, "pattern_seed": seed_value}}


## Nebel über dem Raum: pos = Bodenmitte, size = Grundfläche (x, z).
func _fog(pos: Vector3, size: Vector2) -> Dictionary:
	return {"fog": true, "name": "Fog", "pos": pos + Vector3(0.0, FOG_HEIGHT * 0.5, 0.0), "yaw": 0.0,
		"props": {"size": Vector3(size.x, FOG_HEIGHT, size.y)}}


## P3-11: Hangar, Hydroponik, Life Support, Luftschleuse mit EVA-Außenbereich (je 3 Varianten).
func _variants_p311() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var amber := Color(1.0, 0.72, 0.3)
	var red := Color(1.0, 0.2, 0.15)
	var veg_size := Vector3(5.0, 2.0, 1.4)
	# --- Hangar A: offene Halle, Lager und Leitstand im Süden ---
	out.append({
		"file": "hangar_a.tscn", "node": "HangarA", "id": &"hangar_a", "section": &"hangar",
		"rows": [
			"##########################",
			"#........E.......E.......#",
			"#........................#",
			"#........................#",
			"#........................#",
			"#........................#",
			"D........................#",
			"D........................#",
			"#........................#",
			"#........................#",
			"#........................#",
			"#c......................c#",
			"#........................#",
			"######DD##########DD######",
			"#............#...........#",
			"#............#...........#",
			"#............#...........#",
			"##########################",
		],
		"rooms": {"ROOM_HANGAR": Rect2i(1, 1, 24, 12), "ROOM_HANGAR_STORAGE": Rect2i(1, 14, 12, 3),
			"ROOM_HANGAR_CONTROL": Rect2i(14, 14, 11, 3)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 7.0)},
		"spawns": [
			_item(5.5, 3.5), _item(20.5, 9.5), _item(3.5, 15.5), _item(23.0, 15.5),
			_doc(12.5, 10.5), _doc(9.0, 15.5), _doc(20.5, 15.0),
			_hide(&"crate", Vector2(25.0, 4.5), WEST), _hide(&"crate", Vector2(1.0, 10.0), EAST),
			_hide(&"crate", Vector2(4.0, 17.0), NORTH), _hide(&"crate", Vector2(22.0, 17.0), NORTH),
		],
		"props": [
			_marker("ShuttleDock", Vector3(13.0, 0.0, 6.5)),
			_piece("barrel", "DockClamp1", Vector3(9.5, 0.0, 4.0), SOUTH),
			_piece("barrel", "DockClamp2", Vector3(16.5, 0.0, 4.0), SOUTH),
			_piece("computer", "HangarConsole", Vector3(15.5, 0.0, 14.3), SOUTH, amber),
			_piece("shelves", "HangarShelves", Vector3(10.0, 0.0, 14.25), SOUTH),
		],
	})
	# --- Hangar B: Halle, Lager und Leitstand im Osten ---
	out.append({
		"file": "hangar_b.tscn", "node": "HangarB", "id": &"hangar_b", "section": &"hangar",
		"rows": [
			"############################",
			"#E...................#.....#",
			"#....................#.....#",
			"#....................D.....#",
			"#....................D.....#",
			"#....................#.....#",
			"D....................#######",
			"D....................#.....#",
			"#....................D.....#",
			"#....................D.....#",
			"#....................#.....#",
			"#c..................c#.....#",
			"#....................#.....#",
			"#....................#.....#",
			"#.........E..........#.....#",
			"############################",
		],
		"rooms": {"ROOM_HANGAR": Rect2i(1, 1, 20, 14), "ROOM_HANGAR_STORAGE": Rect2i(22, 1, 5, 5),
			"ROOM_HANGAR_CONTROL": Rect2i(22, 7, 5, 8)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 7.0)},
		"spawns": [
			_item(4.5, 12.5), _item(17.5, 2.5), _item(24.0, 3.5), _item(24.0, 13.0),
			_doc(8.0, 13.0), _doc(24.5, 4.5), _doc(23.5, 11.0),
			_hide(&"crate", Vector2(21.0, 12.5), WEST), _hide(&"crate", Vector2(1.0, 3.0), EAST),
			_hide(&"crate", Vector2(27.0, 2.5), WEST), _hide(&"crate", Vector2(27.0, 12.0), WEST),
		],
		"props": [
			_marker("ShuttleDock", Vector3(11.0, 0.0, 7.5)),
			_piece("barrel", "DockClamp1", Vector3(7.0, 0.0, 3.0), SOUTH),
			_piece("barrel", "DockClamp2", Vector3(15.0, 0.0, 12.0), SOUTH),
			_piece("computer", "HangarConsole", Vector3(26.7, 0.0, 9.5), WEST, amber),
			_piece("shelves", "HangarShelves", Vector3(24.5, 0.0, 1.25), SOUTH),
		],
	})
	# --- Hangar C: Halle rechts, drei Nebenräume links ---
	out.append({
		"file": "hangar_c.tscn", "node": "HangarC", "id": &"hangar_c", "section": &"hangar",
		"rows": [
			"########################",
			"#L....#................#",
			"#.....#................#",
			"#.....D................#",
			"#.....D................#",
			"#.....#................#",
			"#######................#",
			"#.....#................D",
			"#.....#................D",
			"#.....D................#",
			"#.....D................#",
			"#.....#................#",
			"#######................#",
			"#.....#................#",
			"#.....D................#",
			"#.....D................#",
			"#.....#................#",
			"#.....#...........c....#",
			"#L....#................#",
			"########################",
		],
		"rooms": {"ROOM_HANGAR_STORAGE": Rect2i(1, 1, 5, 5), "ROOM_HANGAR_SPARES": Rect2i(1, 7, 5, 5),
			"ROOM_HANGAR_CONTROL": Rect2i(1, 13, 5, 6), "ROOM_HANGAR": Rect2i(7, 1, 16, 18)},
		"anchors": {"door_east": Vector3(23.5, 0.0, 8.0)},
		"spawns": [
			_item(9.0, 16.0), _item(20.0, 3.5), _item(3.5, 9.5), _item(3.0, 16.5),
			_doc(3.5, 3.5), _doc(4.5, 10.5), _doc(20.5, 17.0),
			_hide(&"crate", Vector2(12.0, 1.0), SOUTH), _hide(&"crate", Vector2(10.0, 19.0), NORTH),
			_hide(&"crate", Vector2(1.0, 9.0), EAST), _hide(&"crate", Vector2(1.0, 15.5), EAST),
		],
		"props": [
			_marker("ShuttleDock", Vector3(15.0, 0.0, 9.0)),
			_piece("barrel", "DockClamp1", Vector3(11.0, 0.0, 5.0), SOUTH),
			_piece("barrel", "DockClamp2", Vector3(19.0, 0.0, 14.0), SOUTH),
			_piece("computer", "HangarConsole", Vector3(3.5, 0.0, 13.3), SOUTH, amber),
			_piece("shelves", "HangarShelves", Vector3(3.5, 0.0, 1.25), SOUTH),
		],
	})
	# --- Hydroponik A: Pflanzhalle mit vier Beeten, Pumpen und Tanks im Süden ---
	out.append({
		"file": "hydroponics_a.tscn", "node": "HydroponicsA", "id": &"hydroponics_a", "section": &"hydroponics",
		"rows": [
			"##################",
			"#L.......E......L#",
			"#................#",
			"#................#",
			"#................#",
			"D................#",
			"D................#",
			"#................#",
			"#................#",
			"#L..............L#",
			"#####DD###########",
			"#.......D........#",
			"#.......D........#",
			"#L......#.......L#",
			"##################",
		],
		"rooms": {"ROOM_HYDROPONICS": Rect2i(1, 1, 16, 9), "ROOM_HYDRO_PUMPS": Rect2i(1, 11, 7, 3),
			"ROOM_HYDRO_TANKS": Rect2i(9, 11, 8, 3)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 6.0)},
		"spawns": [
			_item(2.5, 5.5), _item(15.5, 5.5), _item(6.5, 12.0), _item(11.0, 11.6),
			_doc(8.0, 2.0), _doc(14.5, 9.0), _doc(6.5, 11.6),
		],
		"props": [
			_veg("Plants1", Vector3(5.0, 0.0, 3.5), veg_size, 11),
			_veg("Plants2", Vector3(12.5, 0.0, 3.5), veg_size, 12),
			_veg("Plants3", Vector3(5.0, 0.0, 7.0), veg_size, 13),
			_veg("Plants4", Vector3(12.5, 0.0, 7.0), veg_size, 14),
			_fog(Vector3(9.0, 0.0, 5.5), Vector2(16.0, 9.0)),
			_piece("barrel", "Pump", Vector3(3.5, 0.0, 13.4), SOUTH),
			_piece("barrel", "WaterTank1", Vector3(11.0, 0.0, 13.4), SOUTH),
			_piece("barrel", "WaterTank2", Vector3(15.0, 0.0, 13.4), SOUTH),
		],
	})
	# --- Hydroponik B: lange Halle, Büro und Saatgutlager im Osten ---
	out.append({
		"file": "hydroponics_b.tscn", "node": "HydroponicsB", "id": &"hydroponics_b", "section": &"hydroponics",
		"rows": [
			"####################",
			"#L............#...L#",
			"#.............#....#",
			"#.............D....#",
			"#.............D....#",
			"D.............#....#",
			"D.............#L...#",
			"#.............######",
			"#.............#....#",
			"#.............D....#",
			"#L............D...L#",
			"####################",
		],
		"rooms": {"ROOM_HYDROPONICS": Rect2i(1, 1, 13, 10), "ROOM_HYDRO_OFFICE": Rect2i(15, 1, 4, 6),
			"ROOM_HYDRO_SEEDS": Rect2i(15, 8, 4, 3)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 6.0)},
		"spawns": [
			_item(2.5, 5.5), _item(12.5, 6.0), _item(17.0, 3.0), _item(16.0, 9.5),
			_doc(7.5, 1.5), _doc(17.0, 2.0), _doc(12.5, 9.5),
		],
		"props": [
			_veg("Plants1", Vector3(4.0, 0.0, 3.0), Vector3(4.0, 2.0, 1.4), 21),
			_veg("Plants2", Vector3(10.0, 0.0, 3.0), Vector3(4.0, 2.0, 1.4), 22),
			_veg("Plants3", Vector3(4.0, 0.0, 8.5), Vector3(4.0, 2.0, 1.4), 23),
			_veg("Plants4", Vector3(10.0, 0.0, 8.5), Vector3(4.0, 2.0, 1.4), 24),
			_fog(Vector3(7.5, 0.0, 5.5), Vector2(13.0, 10.0)),
			_piece("desk", "HydroDesk", Vector3(17.5, 0.0, 5.5), SOUTH),
			_piece("shelves", "SeedShelves", Vector3(16.5, 0.0, 8.25), SOUTH),
		],
	})
	# --- Hydroponik C: quadratische Halle mit vier Beeten, Pumpenraum im Süden ---
	out.append({
		"file": "hydroponics_c.tscn", "node": "HydroponicsC", "id": &"hydroponics_c", "section": &"hydroponics",
		"rows": [
			"################",
			"#L............L#",
			"#..............#",
			"#..............#",
			"#..............#",
			"#..............#",
			"#..............D",
			"#..............D",
			"#..............#",
			"#..............#",
			"#..............#",
			"#L............L#",
			"######DD########",
			"#..............#",
			"#..............#",
			"#L....E.......L#",
			"################",
		],
		"rooms": {"ROOM_HYDROPONICS": Rect2i(1, 1, 14, 11), "ROOM_HYDRO_PUMPS": Rect2i(1, 13, 14, 3)},
		"anchors": {"door_east": Vector3(15.5, 0.0, 7.0)},
		"spawns": [
			_item(7.5, 2.0), _item(2.5, 6.5), _item(13.0, 6.0), _item(3.5, 13.5),
			_doc(7.5, 11.0), _doc(9.5, 13.5), _doc(12.5, 1.5),
		],
		"props": [
			_veg("Plants1", Vector3(4.0, 0.0, 3.5), Vector3(4.0, 2.0, 2.0), 31),
			_veg("Plants2", Vector3(11.5, 0.0, 3.5), Vector3(4.0, 2.0, 2.0), 32),
			_veg("Plants3", Vector3(4.0, 0.0, 9.0), Vector3(4.0, 2.0, 2.0), 33),
			_veg("Plants4", Vector3(11.5, 0.0, 9.0), Vector3(4.0, 2.0, 2.0), 34),
			_fog(Vector3(8.0, 0.0, 6.5), Vector2(14.0, 11.0)),
			_piece("barrel", "Pump", Vector3(10.5, 0.0, 15.3), SOUTH),
			_piece("barrel", "WaterTank1", Vector3(12.0, 0.0, 15.3), SOUTH),
		],
	})
	# --- Life Support A: Filterbänke in zwei Reihen ---
	out.append({
		"file": "life_support_a.tscn", "node": "LifeSupportA", "id": &"life_support_a", "section": &"life_support",
		"rows": [
			"##############",
			"#L..........L#",
			"#.MM....MM...#",
			"#.MM....MM...#",
			"D............#",
			"D............#",
			"#.MM....MM...#",
			"#.MM....MM...#",
			"#L..........L#",
			"##############",
		],
		"rooms": {"ROOM_LIFE_SUPPORT": Rect2i(1, 1, 12, 8)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0)},
		"spawns": [_item(6.0, 2.5), _item(11.0, 7.5), _item(11.0, 4.5), _item(4.5, 5.0), _doc(5.5, 7.5), _doc(11.5, 2.0), _doc(6.5, 4.5)],
		"props": [
			_piece("access_point", "Valve1", Vector3(12.75, 0.0, 3.0), WEST, amber),
			_piece("access_point", "Valve2", Vector3(12.75, 0.0, 6.5), WEST, amber),
		],
	})
	# --- Life Support B: Leitstand und Filterhalle ---
	out.append({
		"file": "life_support_b.tscn", "node": "LifeSupportB", "id": &"life_support_b", "section": &"life_support",
		"rows": [
			"################",
			"#L.....#......L#",
			"#......#.MM.MM.#",
			"#......D.MM.MM.#",
			"D......D.......#",
			"D......#.......#",
			"#......#.MM.MM.#",
			"#......#.MM.MM.#",
			"#L.....#......L#",
			"################",
		],
		"rooms": {"ROOM_LIFE_SUPPORT_CONTROL": Rect2i(1, 1, 6, 8), "ROOM_LIFE_SUPPORT": Rect2i(8, 1, 7, 8)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0)},
		"spawns": [_item(4.5, 4.5), _item(11.5, 1.5), _item(9.0, 8.5), _item(2.5, 2.5), _doc(3.0, 7.5), _doc(12.0, 4.5), _doc(13.0, 8.5)],
		"props": [
			_piece("access_point", "VentControl", Vector3(1.3, 0.0, 6.5), EAST, amber),
			_piece("desk", "LifeSupportDesk", Vector3(4.0, 0.0, 1.5), SOUTH),
		],
	})
	# --- Life Support C: quadratische Filterhalle ---
	out.append({
		"file": "life_support_c.tscn", "node": "LifeSupportC", "id": &"life_support_c", "section": &"life_support",
		"rows": [
			"############",
			"#L........L#",
			"#..........#",
			"#.MM....MM.#",
			"#.MM....MM.#",
			"#..........D",
			"#..........D",
			"#.MM....MM.#",
			"#.MM....MM.#",
			"#..........#",
			"#L........L#",
			"############",
		],
		"rooms": {"ROOM_LIFE_SUPPORT": Rect2i(1, 1, 10, 10)},
		"anchors": {"door_east": Vector3(11.5, 0.0, 6.0)},
		"spawns": [_item(6.0, 3.5), _item(2.5, 9.5), _item(9.5, 9.5), _item(6.0, 6.0), _doc(6.0, 8.5), _doc(9.5, 2.5), _doc(2.5, 2.0)],
		"props": [
			_piece("access_point", "Valve1", Vector3(5.5, 0.0, 1.25), SOUTH, amber),
			_piece("access_point", "Valve2", Vector3(5.5, 0.0, 10.75), NORTH, amber),
		],
	})
	# --- Luftschleuse A: Vorraum, Schleusenkammer, EVA-Außenbereich nebeneinander ---
	out.append({
		"file": "airlock_a.tscn", "node": "AirlockA", "id": &"airlock_a", "section": &"airlock",
		"rows": [
			"################",
			"#L.....#...#...#",
			"#......#...#...#",
			"#......#...#...#",
			"D......D...D...#",
			"D......D...D...#",
			"#......#...#...#",
			"#......#...#...#",
			"#......#...#...#",
			"#......#...#...#",
			"#L....L#...#...#",
			"################",
		],
		"rooms": {"ROOM_AIRLOCK_PREP": Rect2i(1, 1, 6, 10), "ROOM_AIRLOCK": Rect2i(8, 1, 3, 10), "ROOM_EVA": Rect2i(12, 1, 3, 10)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 5.0)},
		"spawns": [
			_item(3.5, 6.0), _item(9.5, 2.5), _item(5.5, 3.0), _item(2.5, 8.5), _item(9.5, 5.5), _doc(4.5, 9.0), _doc(9.5, 8.0), _doc(2.5, 2.5),
			_hide(&"crate", Vector2(7.0, 8.0), WEST),
		],
		"props": [
			_piece("shelves_thin", "SuitLocker", Vector3(3.5, 0.0, 1.25), SOUTH),
			_piece("access_point", "InnerLockPanel", Vector3(10.75, 0.0, 8.5), WEST, amber),
			_piece("access_point", "OuterLockSwitch", Vector3(14.75, 0.0, 2.0), WEST, red),
			_eva("Eva", Vector3(13.5, 0.0, 6.0), Vector3(3.0, 2.6, 10.0)),
		],
	})
	# --- Luftschleuse B: Vorraum oben, Kammer in der Mitte, EVA unten ---
	out.append({
		"file": "airlock_b.tscn", "node": "AirlockB", "id": &"airlock_b", "section": &"airlock",
		"rows": [
			"##############",
			"#L..........L#",
			"#............#",
			"D............#",
			"D............#",
			"#L..........L#",
			"#####DD#######",
			"####.....#####",
			"####.....#####",
			"#####DD#######",
			"#............#",
			"#............#",
			"#............#",
			"##############",
		],
		"rooms": {"ROOM_AIRLOCK_PREP": Rect2i(1, 1, 12, 5), "ROOM_AIRLOCK": Rect2i(4, 7, 5, 2), "ROOM_EVA": Rect2i(1, 10, 12, 3)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 4.0)},
		"spawns": [_item(3.5, 3.0), _item(10.0, 3.5), _item(8.5, 2.0), _item(3.0, 4.5), _item(6.5, 7.5), _doc(6.0, 2.5), _doc(4.5, 8.0), _doc(11.0, 2.0)],
		"props": [
			_piece("shelves_thin", "SuitLocker", Vector3(6.5, 0.0, 1.25), SOUTH),
			_piece("access_point", "InnerLockPanel", Vector3(8.75, 0.0, 7.5), WEST, amber),
			_piece("access_point", "OuterLockSwitch", Vector3(12.75, 0.0, 11.0), WEST, red),
			_eva("Eva", Vector3(7.0, 0.0, 11.5), Vector3(12.0, 2.6, 3.0)),
		],
	})
	# --- Luftschleuse C: Lager, Vorraum, schmale Kammer und EVA-Steg ---
	out.append({
		"file": "airlock_c.tscn", "node": "AirlockC", "id": &"airlock_c", "section": &"airlock",
		"rows": [
			"############",
			"#L...#..#..#",
			"#....#..#..#",
			"#....D..D..#",
			"#....D..D..#",
			"#....#..#..#",
			"#L..L#..#..#",
			"##DD##..#..#",
			"#....#..#..#",
			"D....#..#..#",
			"D...L#..#..#",
			"############",
		],
		"rooms": {"ROOM_AIRLOCK_PREP": Rect2i(1, 1, 4, 6), "ROOM_AIRLOCK_STORE": Rect2i(1, 8, 4, 3),
			"ROOM_AIRLOCK": Rect2i(6, 1, 2, 10), "ROOM_EVA": Rect2i(9, 1, 2, 10)},
		"anchors": {"door_west": Vector3(0.5, 0.0, 10.0)},
		"spawns": [_item(2.5, 3.5), _item(2.5, 9.0), _item(4.0, 2.0), _item(3.5, 9.5), _item(7.0, 3.0), _doc(3.5, 4.5), _doc(7.0, 9.5), _doc(2.0, 5.5)],
		"props": [
			_piece("shelves_thin", "SuitLocker", Vector3(3.0, 0.0, 1.25), SOUTH),
			_piece("access_point", "InnerLockPanel", Vector3(6.25, 0.0, 8.0), EAST, amber),
			_piece("access_point", "OuterLockSwitch", Vector3(10.75, 0.0, 9.0), WEST, red),
			_eva("Eva", Vector3(10.0, 0.0, 6.0), Vector3(2.0, 2.6, 10.0)),
		],
	})
	return out


## Feste Einrichtung aus resources/props/set_pieces/<def>.tres (SetPiece).
func _piece(def: String, name: String, pos: Vector3, yaw: float, screen: Color = Color(0, 0, 0, 0)) -> Dictionary:
	var props: Dictionary = {"prop": load(SET_PIECE_DIR + def + ".tres")}
	if screen.a > 0.0:
		props["screen_color"] = screen
	return _prop(SET_PIECE, name, pos, yaw, props)


func _marker(name: String, pos: Vector3) -> Dictionary:
	return {"marker": true, "name": name, "pos": pos, "yaw": 0.0, "props": {}}


## Strahlungszone als Teil des Moduls (HazardZone, Boden bei y = 0).
func _zone(name: String, pos: Vector3, size: Vector3) -> Dictionary:
	return {"zone": true, "name": name, "pos": pos, "yaw": 0.0, "props": {"size": size}}


func _save(v: Dictionary) -> void:
	var root := Node3D.new()
	root.name = String(v["node"])
	root.set_script(load(MODULE_SCRIPT))
	root.set(&"module_id", v["id"])
	root.set(&"section", v["section"])
	root.set(&"rows", PackedStringArray(v["rows"] as Array))
	root.set(&"rooms", v["rooms"])
	if v.has("noise"):
		root.set(&"noise_factors", v["noise"])
	var widths: Dictionary = {}
	for row: String in v["rows"]:
		widths[row.length()] = true
	if widths.size() != 1:
		push_error("%s: Zeilen ungleich lang %s" % [v["file"], widths.keys()])
	for anchor_name: String in v["anchors"]:
		var m := Marker3D.new()
		m.name = anchor_name
		root.add_child(m)
		m.position = v["anchors"][anchor_name] as Vector3
	_add_spawns(root, v["spawns"] as Array)
	for p: Dictionary in v["props"]:
		var node: Node3D
		if p.has("zone"):
			node = Area3D.new()
			node.set_script(load(HAZARD_ZONE_SCRIPT))
			node.set(&"data", load(RADIATION))
		elif p.has("eva"):
			node = Area3D.new()
			node.set_script(load(EVA_ZONE_SCRIPT))
			node.set(&"data", load(VACUUM))
		elif p.has("veg"):
			node = Node3D.new()
			node.set_script(load(VEGETATION_SCRIPT))
		elif p.has("fog"):
			var fog := FogVolume.new()
			var mat := FogMaterial.new()
			mat.density = FOG_DENSITY
			mat.albedo = FOG_ALBEDO
			fog.material = mat
			node = fog
		elif p.has("marker"):
			node = Marker3D.new()
		else:
			node = (load(p["path"]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		node.name = String(p["name"])
		root.add_child(node)
		node.position = p["pos"] as Vector3
		node.rotation.y = float(p["yaw"])
		for key: String in (p["props"] as Dictionary):
			node.set(key, p["props"][key])
	_own(root, root)
	var scene := PackedScene.new()
	scene.pack(root)
	var err: Error = ResourceSaver.save(scene, OUT_DIR + String(v["file"]))
	print("%s: %s" % [v["file"], "OK" if err == OK else "Fehler %d" % err])
	root.free()


func _add_spawns(root: Node, spawns: Array, prefix_extra: String = "") -> void:
	var counter: Dictionary = {}
	for s: Dictionary in spawns:
		var kind: int = int(s["kind"])
		var prefix: String = ["ItemSpawn", "DocSpawn", "HideSpawn"][kind]
		var n: int = int(counter.get(kind, 0))
		counter[kind] = n + 1
		var m := Marker3D.new()
		m.set_script(load(SPAWN_SCRIPT))
		m.name = "%s%s%d" % [prefix_extra, prefix, n]
		m.set(&"kind", kind)
		m.set(&"tag", s["tag"])
		root.add_child(m)
		m.position = s["pos"] as Vector3
		m.rotation.y = float(s["yaw"])


## Ergänzt ein bestehendes Modul um Versteck-Punkte (vorhandene HideSpawn-Knoten werden ersetzt).
func _add_hides(file: String, hides: Array) -> void:
	var root: Node = (load(OUT_DIR + file) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	for child: Node in root.get_children():
		if String(child.name).begins_with("HideSpawn") or String(child.name).begins_with("Extra"):
			root.remove_child(child)
			child.free()
	_add_spawns(root, hides.filter(func(s: Dictionary) -> bool: return int(s["kind"]) == 2))
	_add_spawns(root, hides.filter(func(s: Dictionary) -> bool: return int(s["kind"]) != 2), "Extra")
	_own(root, root)
	var scene := PackedScene.new()
	scene.pack(root)
	var err: Error = ResourceSaver.save(scene, OUT_DIR + file)
	print("%s (Verstecke): %s" % [file, "OK" if err == OK else "Fehler %d" % err])
	root.free()


func _own(node: Node, owner_node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_node
		if child.scene_file_path == "":
			_own(child, owner_node)
