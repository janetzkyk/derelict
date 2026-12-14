class_name SliceLayout
extends Node3D
## Setzt die Raum-Module der Vertical-Slice-Karte über ihre Andockpunkte zusammen (P2-03)
## und liefert daraus ein LevelLayout, das GrayboxLevel zu Geometrie, Licht und Navmesh baut.
## dock_module() ist dieselbe Andock-Funktion, die der Schiffsgenerator in Phase 3 nutzt:
## Sie dreht ein Modul in 90°-Schritten so, dass die Andockpunkte gegeneinander zeigen.
##
## Die Module sind Kinder dieses Knotens; das erste ist die Wurzel. Andockplan als Text:
## "modul:andockpunkt > zielmodul:zielandockpunkt" (Zielmodul muss schon gesetzt sein).

const DOCK_SEPARATOR: String = ">"
const CLOSURE_SEPARATOR: String = "="
const NAME_SEPARATOR: String = ":"
const QUARTER_TURN: float = PI * 0.5
const TURNS: int = 4
## Wie weit zwei Andockpunkte auseinanderliegen dürfen und noch als deckungsgleich gelten.
const ANCHOR_EPSILON: float = 0.01

@export var display_name: String = "Vertical Slice"
@export var docks: PackedStringArray = PackedStringArray()
## Zusätzliche Andockpunkte, die nach dem Zusammensetzen aufeinanderliegen müssen
## (Rundwege, z. B. der Schacht zwischen zwei Korridoren). Format "a:x = b:y".
@export var closures: PackedStringArray = PackedStringArray()
## Sektionen, die beim Start keinen Strom haben.
@export var unpowered_at_start: Array[StringName] = []
## Feste Lage einzelner Module (Schiffskarte, P3-02): "modul:drehungen:x:z" in Zellen. Solche
## Module werden vor dem Andockplan gesetzt; das erste Modul ist dann nicht automatisch die Wurzel.
@export var places: PackedStringArray = PackedStringArray()
@export var wall_height: float = 2.6

## Zelle, die nach dem Zusammensetzen zur Ecke (0, 0) des Layouts wurde (Rohkoordinaten der
## Platzierung). Die Schiffskarte verschiebt ihre Decks um diesen Wert, damit alle Decks
## dieselben Weltkoordinaten haben (Treppen übereinander).
var origin_cell: Vector2i = Vector2i.ZERO
## module_id -> Placement
var _placements: Dictionary = {}


class Placement:
	var module: RoomModule
	var turns: int = 0
	var offset: Vector2i = Vector2i.ZERO


## Setzt alle Module laut Plan und gibt das zusammengesetzte Layout zurück (null bei Fehler).
func compose() -> LevelLayout:
	_placements.clear()
	var modules: Array[RoomModule] = get_modules()
	if modules.is_empty():
		push_error("SliceLayout ohne Module")
		return null
	for line: String in places:
		var f: PackedStringArray = line.strip_edges().split(NAME_SEPARATOR)
		if f.size() != 4:
			push_error("Platzierung ungültig: %s" % line)
			return null
		place_module(find_module(StringName(f[0])), int(f[1]), Vector2i(int(f[2]), int(f[3])))
	if places.is_empty():
		place_root(modules[0])
	for line: String in docks:
		var parts: PackedStringArray = line.split(DOCK_SEPARATOR)
		var a: PackedStringArray = parts[0].strip_edges().split(NAME_SEPARATOR)
		var b: PackedStringArray = parts[1].strip_edges().split(NAME_SEPARATOR)
		if not dock_module(find_module(StringName(a[0])), a[1], find_module(StringName(b[0])), b[1]):
			return null
	for line: String in closures:
		if not check_closure(line):
			push_error("Andockpunkte passen nicht zusammen: %s" % line)
			return null
	return _build_layout()


func get_modules() -> Array[RoomModule]:
	var out: Array[RoomModule] = []
	for child: Node in get_children():
		if child is RoomModule:
			out.append(child as RoomModule)
	return out


func find_module(id: StringName) -> RoomModule:
	for m: RoomModule in get_modules():
		if m.module_id == id:
			return m
	push_error("Modul %s fehlt" % id)
	return null


func place_root(module: RoomModule) -> void:
	place_module(module, 0, Vector2i.ZERO)


## Setzt ein Modul fest: gedreht um 	urns Vierteldrehungen, Ecke an Zelle offset (Rohkoordinaten).
func place_module(module: RoomModule, turns: int, offset: Vector2i) -> void:
	if module == null:
		return
	var p := Placement.new()
	p.module = module
	p.turns = posmod(turns, TURNS)
	p.offset = offset
	_placements[module.module_id] = p


## Dockt `module` mit seinem Andockpunkt `anchor_name` an `target` (schon gesetzt) an.
func dock_module(module: RoomModule, anchor_name: String, target: RoomModule, target_anchor: String) -> bool:
	if module == null or target == null or not _placements.has(target.module_id):
		push_error("Andocken unmöglich: Zielmodul fehlt oder ist noch nicht gesetzt")
		return false
	var t: Placement = _placements[target.module_id] as Placement
	var ta: Marker3D = target.get_anchor(target_anchor)
	var ma: Marker3D = module.get_anchor(anchor_name)
	if ta == null or ma == null:
		push_error("Andockpunkt fehlt: %s:%s oder %s:%s" % [module.module_id, anchor_name, target.module_id, target_anchor])
		return false
	var target_point: Vector2 = world_anchor_point(t, ta)
	var want: Vector2i = -rotate_dir(target.anchor_facing(ta), t.turns)
	var local_facing: Vector2i = module.anchor_facing(ma)
	for turns: int in TURNS:
		if rotate_dir(local_facing, turns) != want:
			continue
		var p := Placement.new()
		p.module = module
		p.turns = turns
		var rotated: Vector2 = rotate_point(module.anchor_point(ma), turns, module.get_size())
		var off: Vector2 = target_point - rotated
		p.offset = Vector2i(roundi(off.x), roundi(off.y))
		if not off.is_equal_approx(Vector2(p.offset)):
			push_error("Andockpunkte liegen nicht im Zellraster: %s" % module.module_id)
			return false
		_placements[module.module_id] = p
		return true
	return false


## "a:x = b:y" – liegen beide Andockpunkte aufeinander und zeigen gegeneinander?
func check_closure(line: String) -> bool:
	var parts: PackedStringArray = line.split(CLOSURE_SEPARATOR)
	var a: PackedStringArray = parts[0].strip_edges().split(NAME_SEPARATOR)
	var b: PackedStringArray = parts[1].strip_edges().split(NAME_SEPARATOR)
	var pa: Placement = _placements.get(StringName(a[0])) as Placement
	var pb: Placement = _placements.get(StringName(b[0])) as Placement
	if pa == null or pb == null:
		return false
	var ma: Marker3D = pa.module.get_anchor(a[1])
	var mb: Marker3D = pb.module.get_anchor(b[1])
	var same_point: bool = world_anchor_point(pa, ma).distance_to(world_anchor_point(pb, mb)) < ANCHOR_EPSILON
	var opposite: bool = rotate_dir(pa.module.anchor_facing(ma), pa.turns) == -rotate_dir(pb.module.anchor_facing(mb), pb.turns)
	return same_point and opposite


func get_placement(id: StringName) -> Placement:
	return _placements.get(id) as Placement


func world_anchor_point(p: Placement, anchor: Marker3D) -> Vector2:
	return rotate_point(p.module.anchor_point(anchor), p.turns, p.module.get_size()) + Vector2(p.offset)


# --- Drehung in 90°-Schritten (im Uhrzeigersinn von oben, x rechts, z unten) --------

static func rotate_dir(d: Vector2i, turns: int) -> Vector2i:
	var r: Vector2i = d
	for i: int in posmod(turns, TURNS):
		r = Vector2i(-r.y, r.x)
	return r


## Dreht einen Punkt im Modul und verschiebt ihn zurück in den positiven Bereich.
static func rotate_point(p: Vector2, turns: int, size: Vector2i) -> Vector2:
	match posmod(turns, TURNS):
		1:
			return Vector2(size.y - p.y, p.x)
		2:
			return Vector2(size.x - p.x, size.y - p.y)
		3:
			return Vector2(p.y, size.x - p.x)
	return p


static func rotate_cell(c: Vector2i, turns: int, size: Vector2i) -> Vector2i:
	var p: Vector2 = rotate_point(Vector2(c) + Vector2(0.5, 0.5), turns, size)
	return Vector2i(floori(p.x), floori(p.y))


static func rotate_rect(r: Rect2i, turns: int, size: Vector2i) -> Rect2i:
	var a: Vector2 = rotate_point(Vector2(r.position), turns, size)
	var b: Vector2 = rotate_point(Vector2(r.end), turns, size)
	var lo := Vector2i(roundi(minf(a.x, b.x)), roundi(minf(a.y, b.y)))
	var hi := Vector2i(roundi(maxf(a.x, b.x)), roundi(maxf(a.y, b.y)))
	return Rect2i(lo, hi - lo)


## Verschiebung, die das gedrehte Modul (Ursprung Ecke) in den positiven Bereich holt.
static func turn_translation(turns: int, size: Vector2i) -> Vector2:
	return rotate_point(Vector2.ZERO, turns, size)


## Gewinner, wenn zwei Module dieselbe Zelle belegen (gemeinsame Wand, Tür, Schacht).
static func char_priority(ch: String) -> int:
	match ch:
		" ":
			return 0
		"#":
			return 1
		".":
			return 2
		"D", "K", "v":
			return 4
	return 3


func _build_layout() -> LevelLayout:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	for id: Variant in _placements:
		var p: Placement = _placements[id] as Placement
		var size: Vector2i = p.module.get_size()
		var rotated_size: Vector2i = size if p.turns % 2 == 0 else Vector2i(size.y, size.x)
		lo = Vector2i(mini(lo.x, p.offset.x), mini(lo.y, p.offset.y))
		hi = Vector2i(maxi(hi.x, p.offset.x + rotated_size.x), maxi(hi.y, p.offset.y + rotated_size.y))
	var dims: Vector2i = hi - lo
	origin_cell = lo
	var grid: Array[PackedStringArray] = []
	for y: int in dims.y:
		var row := PackedStringArray()
		row.resize(dims.x)
		row.fill(" ")
		grid.append(row)
	var layout := LevelLayout.new()
	layout.display_name = display_name
	layout.wall_height = wall_height
	for id: Variant in _placements:
		var p: Placement = _placements[id] as Placement
		var m: RoomModule = p.module
		var size: Vector2i = m.get_size()
		var shift: Vector2i = p.offset - lo
		for y: int in size.y:
			for x: int in size.x:
				var ch: String = m.rows[y][x]
				if ch == " ":
					continue
				var c: Vector2i = rotate_cell(Vector2i(x, y), p.turns, size) + shift
				if char_priority(ch) > char_priority(grid[c.y][c.x]):
					grid[c.y][c.x] = ch
		for key: Variant in m.rooms:
			if layout.rooms.has(key):
				push_error("Raumschlüssel doppelt: %s" % key)
			var r: Rect2i = rotate_rect(m.rooms[key] as Rect2i, p.turns, size)
			layout.rooms[key] = Rect2i(r.position + shift, r.size)
			layout.room_sections[key] = m.section
			if m.noise_factors.has(key):
				layout.room_noise_factors[key] = m.noise_factors[key]
		if m.shaft_rect.has_area():
			var sr: Rect2i = rotate_rect(m.shaft_rect, p.turns, size)
			layout.shaft_rect = Rect2i(sr.position + shift, sr.size)
			layout.shaft_center_cell = layout.shaft_rect.get_center()
		# Den Modul-Knoten an dieselbe Stelle setzen, damit Terminals, Kapsel und
		# Spawnpunkte mit der Geometrie übereinstimmen.
		var t: Vector2 = turn_translation(p.turns, size) + Vector2(shift)
		m.transform = Transform3D(Basis(Vector3.UP, -QUARTER_TURN * p.turns), Vector3(t.x, 0.0, t.y))
	var rows := PackedStringArray()
	for row: PackedStringArray in grid:
		rows.append("".join(row))
	layout.rows = rows
	return layout


## Startzustand für das PowerGrid: alle Sektionen der Module, ohne Strom laut Liste.
func get_start_power() -> Dictionary:
	var state: Dictionary = {}
	for m: RoomModule in get_modules():
		if m.section != &"":
			state[m.section] = not unpowered_at_start.has(m.section)
	return state


func get_spawn_points(kind: SpawnPoint.Kind) -> Array[SpawnPoint]:
	var out: Array[SpawnPoint] = []
	for m: RoomModule in get_modules():
		for s: SpawnPoint in m.get_spawn_points():
			if s.kind == kind:
				out.append(s)
	return out
