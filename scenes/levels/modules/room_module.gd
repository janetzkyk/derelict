class_name RoomModule
extends Node3D
## Handgebautes Raum-Modul (P2-03): Textkarte der Zellen (Legende wie LevelLayout),
## Räume, Sektion und Andockpunkte. Andockpunkte sind Marker3D namens door_* (bzw. vent_*
## für Schächte) in der Mitte der Öffnung auf der Außenwand. Zwei Module docken an, indem
## ihre Andockpunkte aufeinanderliegen und in entgegengesetzte Richtungen zeigen; die
## gemeinsame Wandreihe gehört dann beiden. 1 Zelle = 1 m, lokaler Ursprung = Ecke von Zelle (0, 0).
## Weitere Kinder (Terminals, Kapsel, Spawnpunkte) liegen in denselben Koordinaten und
## werden beim Andocken mitgedreht und mitverschoben.

const ANCHOR_PREFIXES: Array[String] = ["door_", "vent_"]
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

@export var module_id: StringName = &""
## Schiffssektion aller Räume dieses Moduls (PowerGrid).
@export var section: StringName = &""
@export var rows: PackedStringArray = PackedStringArray()
## Raumschlüssel (Übersetzung) -> Innenrechteck in lokalen Zellen.
@export var rooms: Dictionary = {}
## Raumschlüssel -> Faktor für Spielergeräusche.
@export var noise_factors: Dictionary = {}
## Rechteck des Wartungsschachts (nur im Schacht-Modul).
@export var shaft_rect: Rect2i = Rect2i()
## Deck des Moduls (P3-02, Index 0 = oberstes Deck). Die Slice-Karte hat nur Deck 0.
@export var deck: int = 0
## Kennung des Deck-Verbinders (Treppenhaus, Aufzug, Leiter): Module mit gleicher `link_id`
## auf benachbarten Decks gehören zusammen. Leer = `module_id`.
@export var link_id: StringName = &""


func get_size() -> Vector2i:
	return Vector2i(rows[0].length() if not rows.is_empty() else 0, rows.size())


func get_cell(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[0].length():
		return " "
	return rows[cell.y][cell.x]


func get_anchor(anchor_name: String) -> Marker3D:
	return get_node_or_null(anchor_name) as Marker3D


func get_anchors() -> Array[Marker3D]:
	var out: Array[Marker3D] = []
	for child: Node in get_children():
		var m: Marker3D = child as Marker3D
		if m == null or m is SpawnPoint or m is DeckConnector:
			continue
		for prefix: String in ANCHOR_PREFIXES:
			if String(m.name).begins_with(prefix):
				out.append(m)
	return out


## Lage des Andockpunkts in lokalen Zellkoordinaten (kontinuierlich).
func anchor_point(anchor: Marker3D) -> Vector2:
	return Vector2(anchor.position.x, anchor.position.z)


## Richtung, in die der Andockpunkt aus dem Modul hinauszeigt (dort liegt keine Zelle des Moduls).
func anchor_facing(anchor: Marker3D) -> Vector2i:
	var p: Vector2 = anchor_point(anchor)
	for d: Vector2i in DIRECTIONS:
		var probe: Vector2 = p + Vector2(d) * 0.75
		if get_cell(Vector2i(floori(probe.x), floori(probe.y))) == " ":
			return d
	push_error("Andockpunkt %s in %s zeigt nicht nach außen" % [anchor.name, module_id])
	return Vector2i.ZERO


func get_spawn_points() -> Array[SpawnPoint]:
	var out: Array[SpawnPoint] = []
	for child: Node in get_children():
		if child is SpawnPoint:
			out.append(child as SpawnPoint)
	return out


## Deck-Anschlüsse (Treppe, Aufzug, Leiter) dieses Moduls.
func get_connectors() -> Array[DeckConnector]:
	var out: Array[DeckConnector] = []
	for child: Node in get_children():
		if child is DeckConnector:
			out.append(child as DeckConnector)
	return out
