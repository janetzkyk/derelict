class_name ModuleFactory
extends RefCounted
## Baut RoomModule-Knoten im Code (P3-02/P3-03): Korridore, Schächte, Platzhalter-Sektionen.
## Das Ergebnis verhält sich wie ein Modul aus einer Szene (Textkarte, Räume, Andockpunkte
## door_*/vent_*). Der ShipGenerator nutzt es für Gangnetze, Wartungsschächte und Platzhalter,
## das Test-Schiff für seinen Mittelgang.

const WALL: String = "#"
const FLOOR: String = "."
const EMPTY: String = " "
const DOOR: String = "D"
const VENT: String = "v"
## Meta am Modul: Ecke (Zelle) des Moduls in den Rohkoordinaten, in denen es gebaut wurde.
const META_ORIGIN: StringName = &"factory_origin"


## Rechteckiger Raum/Gang `size` (Zellen inkl. Wände) mit Türen. `doors`: Liste aus
## {"side": &"east", "at": Zelle entlang der Seite (erste der 2 Türzellen), "name": optional}.
## `extra`: Zelle -> Zeichen (Licht 'E', Start 'P'/'A', Spind 'L', ...).
static func rect_module(id: StringName, size: Vector2i, room_key: String, section: StringName,
		doors: Array[Dictionary], extra: Dictionary = {}) -> RoomModule:
	var cells: Dictionary = {}
	for y: int in size.y:
		for x: int in size.x:
			var border: bool = x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1
			cells[Vector2i(x, y)] = WALL if border else FLOOR
	for cell: Variant in extra:
		cells[cell as Vector2i] = String(extra[cell])
	var anchors: Dictionary = {}
	var counts: Dictionary = {}
	for d: Dictionary in doors:
		var side: StringName = d["side"] as StringName
		var door: Dictionary = side_door(size, side, int(d["at"]))
		for c: Variant in door["cells"]:
			cells[c as Vector2i] = DOOR
		var index: int = int(counts.get(side, 0))
		counts[side] = index + 1
		anchors[String(d.get("name", "door_%s_%d" % [side, index]))] = door["anchor"]
	var rooms: Dictionary = {}
	if room_key != "":
		rooms[room_key] = Rect2i(1, 1, size.x - 2, size.y - 2)
	return grid_module(id, cells, anchors, rooms, section)


## Türzellen und Andockpunkt einer Tür in der Außenwand eines Rechtecks der Größe `size`.
static func side_door(size: Vector2i, side: StringName, at: int) -> Dictionary:
	match side:
		&"north":
			return {"cells": [Vector2i(at, 0), Vector2i(at + 1, 0)], "anchor": Vector2(at + 1.0, 0.5)}
		&"south":
			return {"cells": [Vector2i(at, size.y - 1), Vector2i(at + 1, size.y - 1)], "anchor": Vector2(at + 1.0, size.y - 0.5)}
		&"west":
			return {"cells": [Vector2i(0, at), Vector2i(0, at + 1)], "anchor": Vector2(0.5, at + 1.0)}
	return {"cells": [Vector2i(size.x - 1, at), Vector2i(size.x - 1, at + 1)], "anchor": Vector2(size.x - 0.5, at + 1.0)}


## Modul aus einer Zellkarte in beliebigen Rohkoordinaten (auch negativ). Zellen ohne Eintrag
## bleiben leer. `anchors`: Name -> Punkt (Vector2, Zellkoordinaten wie RoomModule.anchor_point),
## `rooms`: Raumschlüssel -> Rechteck in Rohkoordinaten. Die Ecke des Moduls in Rohkoordinaten
## steht danach als Meta META_ORIGIN am Modul (zum festen Platzieren).
static func grid_module(id: StringName, cells: Dictionary, anchors: Dictionary, rooms: Dictionary,
		section: StringName) -> RoomModule:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	for c: Variant in cells:
		var cell: Vector2i = c as Vector2i
		lo = Vector2i(mini(lo.x, cell.x), mini(lo.y, cell.y))
		hi = Vector2i(maxi(hi.x, cell.x), maxi(hi.y, cell.y))
	var size: Vector2i = hi - lo + Vector2i.ONE
	var rows := PackedStringArray()
	for y: int in size.y:
		var row := PackedStringArray()
		for x: int in size.x:
			row.append(String(cells.get(Vector2i(x, y) + lo, EMPTY)))
		rows.append("".join(row))
	var m := RoomModule.new()
	m.name = String(id)
	m.module_id = id
	m.section = section
	m.rows = rows
	var local_rooms: Dictionary = {}
	for key: Variant in rooms:
		var r: Rect2i = rooms[key] as Rect2i
		local_rooms[key] = Rect2i(r.position - lo, r.size)
	m.rooms = local_rooms
	for anchor_name: Variant in anchors:
		var p: Vector2 = anchors[anchor_name] as Vector2
		var marker := Marker3D.new()
		marker.name = String(anchor_name)
		marker.position = Vector3(p.x - lo.x, 0.0, p.y - lo.y)
		m.add_child(marker)
	m.set_meta(META_ORIGIN, lo)
	return m


## Zellen (lokal) der Öffnung an einem Andockpunkt: zwei Türzellen bzw. eine Lüftungszelle.
static func opening_cells(module: RoomModule, anchor: Marker3D) -> Array[Vector2i]:
	var p: Vector2 = module.anchor_point(anchor)
	var facing: Vector2i = module.anchor_facing(anchor)
	# Entlang der Wand: liegt der Punkt auf einer Zellgrenze, sind es zwei Zellen (Tür), sonst eine.
	var along: float = p.y if facing.x != 0 else p.x
	var steps: Array[int] = []
	if is_equal_approx(along, roundf(along)):
		steps = [roundi(along) - 1, roundi(along)]
	else:
		steps = [floori(along)]
	var out: Array[Vector2i] = []
	for s: int in steps:
		out.append(Vector2i(floori(p.x), s) if facing.x != 0 else Vector2i(s, floori(p.y)))
	return out


## Verschließt eine nicht genutzte Öffnung (Tür/Lüftung wird Wand) und entfernt den Andockpunkt.
static func seal_anchor(module: RoomModule, anchor: Marker3D) -> void:
	# Eigene Kopie: Die Zeilen eines Szenen-Moduls teilen sich sonst den Speicher mit der Szene
	# (Änderung würde in allen weiteren Instanzen auftauchen).
	var rows: PackedStringArray = module.rows.duplicate()
	for c: Vector2i in opening_cells(module, anchor):
		if c.y >= 0 and c.y < rows.size() and c.x >= 0 and c.x < rows[c.y].length():
			var row: String = rows[c.y]
			rows[c.y] = row.substr(0, c.x) + WALL + row.substr(c.x + 1)
	module.rows = rows
	module.remove_child(anchor)
	anchor.free()


## Platzhalter-Sektion (# ASSET: echte Varianten in P3-09 bis P3-11): Rechteck `size` mit einer
## Tür mittig in der Westwand, Licht, Spinden in den Ecken. Variante 1 teilt den Raum mit einer
## Zwischenwand (Durchgang), Variante 2 hat Maschinenblöcke in der Mitte. `start` legt den
## Startpunkt des Spielers hinein (Raum `start_key`).
static func placeholder_section(id: StringName, size: Vector2i, room_key: String, section: StringName,
		variant: int, start: bool = false, start_key: String = "ROOM_CRYO") -> RoomModule:
	var extra: Dictionary = {}
	var door_at: int = size.y / 2 - 1
	extra[Vector2i(2, 1)] = "E"
	extra[Vector2i(size.x - 2, 1)] = "L"
	extra[Vector2i(size.x - 2, size.y - 2)] = "L"
	var rooms: Dictionary = {}
	var front_key: String = start_key if start else room_key
	if variant == 1 and size.x >= 10:
		# Zwischenwand mit Durchgang: vorderer und hinterer Raum.
		var wall_x: int = size.x / 2
		for y: int in range(1, size.y - 1):
			extra[Vector2i(wall_x, y)] = WALL
		extra[Vector2i(wall_x, size.y / 2)] = FLOOR
		extra[Vector2i(wall_x, size.y / 2 - 1)] = FLOOR
		extra[Vector2i(wall_x + 2, 1)] = "E"
		rooms[front_key] = Rect2i(1, 1, wall_x - 1, size.y - 2)
		rooms[room_key if start else room_key + "_AFT"] = Rect2i(wall_x + 1, 1, size.x - wall_x - 2, size.y - 2)
	elif variant == 2 and size.x >= 10 and size.y >= 9:
		for y: int in range(size.y / 2 - 1, size.y / 2 + 1):
			for x: int in range(size.x / 2 - 1, size.x / 2 + 2):
				extra[Vector2i(x, y)] = "M"
		rooms[front_key] = Rect2i(1, 1, size.x - 2, size.y - 2)
	else:
		rooms[front_key] = Rect2i(1, 1, size.x - 2, size.y - 2)
	if start:
		extra[Vector2i(3, size.y / 2 + 1)] = "P"
	var m: RoomModule = rect_module(id, size, "", section, [{"side": &"west", "at": door_at, "name": "door_west"}], extra)
	m.rooms = rooms
	return m
