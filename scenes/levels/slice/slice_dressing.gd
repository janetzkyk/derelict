class_name SliceDressing
extends RefCounted
## Baut die "fertige" Optik der Slice-Karte aus einem LevelDressing (Demo-Ausbau):
## - Wandverkleidung: Kit-Wandmodule vor jeder Wandfläche, die an einen Raum oder Korridor
##   grenzt, auf die Wandlänge gestreckt und auf die Wandhöhe skaliert. Vom Cutaway geschnitten
##   (palette_surface_cut), ohne Schatten (die Schattenkopie der Wand übernimmt das).
## - Möbel an freien Wandstücken mit Kollision auf der Welt-Ebene; sie entstehen vor dem
##   Navmesh-Bake, der Lauscher läuft also um sie herum.
## - Bodenkram ohne Kollision.
## Türen, Spinde, Maschinen, Lampenmarken, Spawnpunkte und Terminals bleiben frei.

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Zellen, vor deren Wand verkleidet wird (Boden ohne Sonderobjekt).
const CLAD_CHARS: String = ".PAcbTEf"
## Zellen, die Möbel und Bodenkram frei halten müssen.
const BLOCK_CHARS: String = "DKLMvPAbTEfc"
const CORRIDOR_PREFIX: String = "ROOM_CORRIDOR"
const CORRIDOR_KEY: String = "corridor"
const DRESSING_SALT: int = 4241
const PROP_GAP: float = 0.03
## Möbel-Kollision: nur Welt-Ebene (blockiert Bewegung und Navmesh, nicht den Schall).
const PROP_LAYER: int = 1
const CLUTTER_HEIGHT: float = 0.005
const MAX_TRIES: int = 60

## Für Tests: Anzahl gebauter Wandmodule, Möbel und Bodenteile.
static var last_stats: Dictionary = {}


static func build(level: SliceLevel, dressing: LevelDressing) -> void:
	last_stats = {"modules": 0, "props": 0, "clutter": 0}
	if dressing == null:
		return
	var rng: RandomNumberGenerator = RunState.make_rng(DRESSING_SALT)
	var root := Node3D.new()
	root.name = "Dressing"
	level.add_child(root)
	var blocked: Dictionary = _blocked_cells(level, dressing.keep_clear)
	if level.kit == null:
		_build_cladding(level, dressing, root)   # sonst verkleidet der KitBuilder
	_build_edge_props(level, dressing, root, blocked, rng)
	_build_clutter(level, dressing, root, blocked, rng)


# --- Wandverkleidung --------------------------------------------------------------------------

static func _build_cladding(level: SliceLevel, dressing: LevelDressing, root: Node3D) -> void:
	var layout: LevelLayout = level.layout
	# Schlüssel "dir|linie|stil" -> Liste der Zellen-Positionen entlang der Wand.
	var lines: Dictionary = {}
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var c := Vector2i(x, y)
			if not CLAD_CHARS.contains(layout.get_cell(c)):
				continue
			var style: String = _style_key(level, dressing, c)
			if style == "":
				continue
			for d: Vector2i in DIRS:
				if layout.get_cell(c + d) != "#":
					continue
				var along: int = c.x if d.y != 0 else c.y
				var line: int = c.y if d.y != 0 else c.x
				var key: String = "%d,%d|%d|%s" % [d.x, d.y, line, style]
				if not lines.has(key):
					lines[key] = []
				(lines[key] as Array).append(along)
	for key: String in lines:
		var parts: PackedStringArray = key.split("|")
		var dv: PackedStringArray = parts[0].split(",")
		var d := Vector2i(int(dv[0]), int(dv[1]))
		var line: int = int(parts[1])
		var style: String = parts[2]
		var cells: Array = lines[key] as Array
		cells.sort()
		var start: int = cells[0] as int
		var prev: int = start
		for i: int in range(1, cells.size() + 1):
			var cur: int = cells[i] as int if i < cells.size() else prev + 2
			if cur != prev + 1:
				_clad_run(level, dressing, root, d, line, start, prev, style)
				start = cur
			prev = cur


static func _clad_run(level: SliceLevel, dressing: LevelDressing, root: Node3D, d: Vector2i, line: int,
		first: int, last: int, style: String) -> void:
	var cs: float = level.layout.cell_size
	var length: float = (last - first + 1) * cs
	if length < dressing.min_run:
		return
	var scene: PackedScene = dressing.wall_modules.get(style) as PackedScene
	if scene == null:
		return
	var tint: Color = dressing.wall_tints.get(style, Color(0, 0, 0, 0)) as Color
	var protrusion: float = float(dressing.module_protrusion.get(style, dressing.default_protrusion))
	var n := Vector3(-d.x, 0.0, -d.y)   # Normale der Wandfläche, zeigt in den Raum
	var yaw: float = atan2(-n.z, n.x)
	# Punkt auf der Wandebene am Anfang des Laufs.
	var face: Vector3
	var axis: Vector3
	if d.y != 0:
		face = Vector3(first * cs, 0.0, (line + (0 if d.y < 0 else 1)) * cs)
		axis = Vector3.RIGHT
	else:
		face = Vector3((line + (0 if d.x < 0 else 1)) * cs, 0.0, first * cs)
		axis = Vector3.BACK
	var count: int = maxi(1, roundi(length / dressing.module_length))
	var seg: float = length / count
	var y_scale: float = level.layout.wall_height / dressing.module_height
	for i: int in count:
		var holder := Node3D.new()
		holder.name = "WallModule"
		root.add_child(holder)
		var inst: Node3D = scene.instantiate() as Node3D
		holder.add_child(inst)
		# Vorderkante des Moduls (lokal +X) liegt `protrusion` vor der Wandfläche.
		var front: float = PropFitter._bounds(inst, Transform3D.IDENTITY).end.x
		var center: Vector3 = face + axis * (seg * (i + 0.5)) - n * (front - protrusion - dressing.face_gap)
		holder.position = center
		holder.rotation.y = yaw
		holder.scale = Vector3(1.0, y_scale, seg / dressing.module_length)
		PaletteRemap.apply(inst, tint, true)
		_no_shadows(inst)
		last_stats["modules"] = int(last_stats["modules"]) + 1


static func _style_key(level: SliceLevel, dressing: LevelDressing, c: Vector2i) -> String:
	var key: String = level.room_at(level.cell_to_world(c))
	if key == "" or key == "ROOM_SHAFT":
		return ""
	if dressing.wall_modules.has(key):
		return key
	if key.begins_with(CORRIDOR_PREFIX):
		return CORRIDOR_KEY if dressing.wall_modules.has(CORRIDOR_KEY) else ""
	var section: String = String(level.section_of(key))
	return section if dressing.wall_modules.has(section) else ""


# --- Möbel ------------------------------------------------------------------------------------

static func _build_edge_props(level: SliceLevel, dressing: LevelDressing, root: Node3D,
		blocked: Dictionary, rng: RandomNumberGenerator) -> void:
	for key: Variant in dressing.edge_props:
		if not level.layout.rooms.has(key):
			continue
		var room: Rect2i = level.layout.rooms[key] as Rect2i
		for item: Variant in dressing.edge_props[key] as Array:
			var def: PropDefinition = item as PropDefinition
			if def == null or def.scene == null:
				continue
			_place_edge_prop(level, root, room, def, blocked, rng)


## Sucht ein freies Wandstück im Raum (zufällig, seed-fest) und stellt das Möbel mit der
## Rückseite an die Wand.
static func _place_edge_prop(level: SliceLevel, root: Node3D, room: Rect2i, def: PropDefinition,
		blocked: Dictionary, rng: RandomNumberGenerator) -> bool:
	var layout: LevelLayout = level.layout
	var cs: float = layout.cell_size
	var width: int = maxi(1, ceili(def.size.x / cs - 0.05))
	var depth: int = maxi(1, ceili(def.size.z / cs - 0.05))
	for _t: int in MAX_TRIES:
		var d: Vector2i = DIRS[rng.randi() % DIRS.size()]
		var c := Vector2i(rng.randi_range(room.position.x, room.end.x - 1), rng.randi_range(room.position.y, room.end.y - 1))
		# An die Wand in Richtung d schieben.
		while room.has_point(c + d) and layout.get_cell(c + d) != "#":
			c += d
		if layout.get_cell(c + d) != "#":
			continue
		var along := Vector2i(absi(d.y), absi(d.x))   # entlang der Wand
		var inward: Vector2i = -d
		var cells: Array[Vector2i] = []
		var ok: bool = true
		for w: int in width:
			for k: int in depth:
				var cc: Vector2i = c + along * w + inward * k
				if not room.has_point(cc) or layout.get_cell(cc) != "." or blocked.has(cc):
					ok = false
				if k == 0 and layout.get_cell(cc + d) != "#":
					ok = false
				cells.append(cc)
		if not ok:
			continue
		# Mindestens eine Zelle Laufweg vor dem Möbel frei.
		var front: Vector2i = c + inward * depth
		if not room.has_point(front) or blocked.has(front) or layout.get_cell(front) == "#":
			continue
		var n := Vector3(inward.x, 0.0, inward.y)
		var a := Vector3(along.x, 0.0, along.y)
		var wall_face: Vector3 = Vector3((c.x + 0.5) * cs, 0.0, (c.y + 0.5) * cs) - n * (cs * 0.5)
		var pos: Vector3 = wall_face + a * (cs * (width - 1) * 0.5) + n * (def.size.z * 0.5 + PROP_GAP)
		var prop: Node3D = PropFitter.build(def)
		prop.name = "DressingProp"
		root.add_child(prop)
		prop.position = pos + Vector3(0.0, def.height, 0.0)
		prop.rotation.y = atan2(n.x, n.z)
		if def.collision_size != Vector3.ZERO:
			var body := StaticBody3D.new()
			body.name = "DressingBody"
			body.set_meta(&"dressing_prop", true)
			body.collision_layer = PROP_LAYER
			body.collision_mask = 0
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = def.collision_size
			shape.shape = box
			body.add_child(shape)
			level.nav_region.add_child(body)
			body.position = wall_face + a * (cs * (width - 1) * 0.5) + n * (def.collision_size.z * 0.5 + PROP_GAP) \
				+ Vector3(0.0, def.collision_size.y * 0.5, 0.0)
			body.rotation.y = prop.rotation.y
		for cc: Vector2i in cells:
			blocked[cc] = true
		last_stats["props"] = int(last_stats["props"]) + 1
		return true
	return false


# --- Bodenkram --------------------------------------------------------------------------------

static func _build_clutter(level: SliceLevel, dressing: LevelDressing, root: Node3D,
		blocked: Dictionary, rng: RandomNumberGenerator) -> void:
	for key: Variant in dressing.floor_clutter:
		if not level.layout.rooms.has(key):
			continue
		var room: Rect2i = level.layout.rooms[key] as Rect2i
		var defs: Array = dressing.floor_clutter[key] as Array
		if defs.is_empty():
			continue
		for i: int in dressing.clutter_per_room:
			var def: PropDefinition = defs[i % defs.size()] as PropDefinition
			if def == null or def.scene == null:
				continue
			for _t: int in MAX_TRIES:
				var c := Vector2i(rng.randi_range(room.position.x, room.end.x - 1), rng.randi_range(room.position.y, room.end.y - 1))
				if level.layout.get_cell(c) != "." or blocked.has(c):
					continue
				var prop: Node3D = PropFitter.build(def)
				prop.name = "Clutter"
				_no_shadows(prop)
				root.add_child(prop)
				prop.position = level.cell_to_world(c) + Vector3(0.0, def.height + CLUTTER_HEIGHT, 0.0)
				prop.rotation.y = rng.randf() * TAU
				last_stats["clutter"] = int(last_stats["clutter"]) + 1
				break


# --- Hilfen -----------------------------------------------------------------------------------

## Zellen, die frei bleiben müssen: Sonderzeichen der Karte und alle Objekte der Module
## (Spawnpunkte, Terminals, Kapsel ...), jeweils mit `radius` Zellen Abstand.
static func _blocked_cells(level: SliceLevel, radius: int) -> Dictionary:
	var out: Dictionary = {}
	var centers: Array[Vector2i] = []
	var layout: LevelLayout = level.layout
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			if BLOCK_CHARS.contains(layout.get_cell(Vector2i(x, y))):
				centers.append(Vector2i(x, y))
	if level.slice != null:
		for m: RoomModule in level.slice.get_modules():
			for n: Node in m.find_children("*", "Node3D", true, false):
				if n.name.begins_with("door_") or n.name.begins_with("vent_"):
					continue
				# Lokal zum Level (auf der Schiffskarte liegt jedes Deck verschoben).
				centers.append(level.world_to_cell(level.to_local((n as Node3D).global_position)))
	for c: Vector2i in centers:
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				out[c + Vector2i(dx, dy)] = true
	# Theme-Deko (Wand-/Eckmöbel) steht schon: nicht darauf oder hinein bauen.
	for c: Vector2i in level.decor_cells:
		out[c] = true
	return out


static func _no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_no_shadows(child)
