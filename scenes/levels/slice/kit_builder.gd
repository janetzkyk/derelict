class_name KitBuilder
extends RefCounted
## Setzt aus der Textkarte eines Levels (RoomModule-Karten, zusammengesetzt) Kit-Teile
## (P3-01, Art Direction 2.3): Wandverkleidung in Varianten je Sektion, Innen-/Außenecken,
## Bodenplatten auf 2-m-Raster, Bodenränder, Rohrleitungen mit Bögen und Ventilen, Kabelkanäle
## und Boden-Decals aus dem Atlas.
## Rein visuell: keine Kollision, nichts unter der NavigationRegion (das Navmesh backt nur
## statische Kollision) -> Kollision und Navmesh sind identisch zur prozeduralen Fassung.
## Gleiche Teile werden je Material als MultiMesh gebündelt (wenige Draw Calls).

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Zellen, vor deren Wand verkleidet wird.
const CLAD_CHARS: String = ".PAcbTEfLKM"
## Bodenzellen für Bodenplatten (Schacht 'v' bleibt eigener Boden).
const FLOOR_CHARS: String = ".PAcbTEfLKMD"
## Zellen für Boden-Decals.
const DECAL_CHARS: String = "."
const CORRIDOR_PREFIX: String = "ROOM_CORRIDOR"
const CORRIDOR_KEY: StringName = &"corridor"
const ROOT_NAME: String = "Kit"
const KIT_SALT: int = 5113
const EDGE_HEIGHT: float = 0.004
const FLOOR_HEIGHT: float = 0.001
const DECAL_HEIGHT: float = 0.008
## Außenecken-Säule (Column_Astra): so weit ragt sie lokal in +Z über ihren Ursprung (Mesh-AABB).
const OUTER_CORNER_SETBACK: float = 0.37
## Kabelkanal sitzt so weit unter der Wandkrone (Meter).
const DUCT_BELOW_TOP: float = 0.22
## Fenster-Wände nur auf Läufen ab dieser Länge (Meter).
const WINDOW_MIN_LENGTH: float = 2.0

## Für Tests: Anzahl gesetzter Teile je Teil-Id und Summen.
static var last_stats: Dictionary = {}

static var _pieces_cache: Dictionary = {}
static var _bounds_cache: Dictionary = {}


## Wände, Ecken, Ränder, Rohre, Kabelkanäle, Decals (nach den Böden, vor dem Navmesh-Bake).
static func build(level: SliceLevel, kit: KitLibrary) -> void:
	if kit == null:
		return
	var rng: RandomNumberGenerator = RunState.make_rng(KIT_SALT)
	var batch := _Batch.new()
	var root := Node3D.new()
	root.name = ROOT_NAME
	level.add_child(root)
	var runs: Array[Dictionary] = _collect_runs(level, kit)
	var corners: Dictionary = {}
	for run: Dictionary in runs:
		_clad_run(level, kit, batch, run, rng, corners)
	for key: Variant in corners:
		_place_corner(level, kit, batch, corners[key] as Dictionary)
	_place_decals(level, kit, root, rng)
	batch.flush(root, level.layout.cell_size)
	for k: Variant in batch.counts:
		last_stats[k] = int(last_stats.get(k, 0)) + int(batch.counts[k])


## Bodenplatten je Sektion; gibt die abgedeckten Zellen zurück (dort entfällt der Theme-Boden).
static func build_floors(level: SliceLevel, kit: KitLibrary) -> Dictionary:
	last_stats = {}
	var covered: Dictionary = {}
	if kit == null:
		return covered
	var layout: LevelLayout = level.layout
	var cs: float = layout.cell_size
	var batch := _Batch.new()
	var styles: Dictionary = {}
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var c := Vector2i(x, y)
			if not FLOOR_CHARS.contains(layout.get_cell(c)):
				continue
			var key: StringName = _style_key(level, c)
			var style: KitStyle = kit.style_for(key)
			if style == null or style.floor_part == &"" or kit.get_part(style.floor_part) == null:
				continue
			styles[c] = key
	var n: int = maxi(1, kit.floor_plate_cells)
	for c: Vector2i in styles:
		if covered.has(c):
			continue
		var key: StringName = styles[c] as StringName
		var style: KitStyle = kit.style_for(key)
		var part: KitPart = kit.get_part(style.floor_part)
		# Großplatte n x n, wenn alle Zellen frei und gleicher Stil, sonst Einzelzelle.
		var size: int = n
		for dy: int in n:
			for dx: int in n:
				var cc: Vector2i = c + Vector2i(dx, dy)
				if styles.get(cc, &"#") != key or covered.has(cc):
					size = 1
		for dy: int in size:
			for dx: int in size:
				covered[c + Vector2i(dx, dy)] = true
		var center := Vector3((c.x + size * 0.5) * cs, FLOOR_HEIGHT, (c.y + size * 0.5) * cs)
		var k: float = size * cs / part.native_length
		batch.add(part, style.tint, false, Transform3D(Basis.from_scale(Vector3(k, 1.0, k)), center))
	var root := Node3D.new()
	root.name = ROOT_NAME + "Floors"
	level.add_child(root)
	batch.flush(root, cs)
	last_stats = batch.counts.duplicate()
	return covered


## Mesh eines eigenen Teils mit geschnittenen Palettenmaterialien (für Schott-Pfosten).
static func cut_mesh(kit: KitLibrary, part_id: StringName) -> Mesh:
	var part: KitPart = kit.get_part(part_id) if kit != null else null
	if part == null or part.mesh == null:
		return null
	var pieces: Array = _pieces(part, Color(0, 0, 0, 0), true)
	return (pieces[0] as Array)[0] as Mesh if not pieces.is_empty() else null


# --- Wandläufe ----------------------------------------------------------------------

## Läufe: zusammenhängende Wandflächen gleicher Richtung, Linie und Sektion.
static func _collect_runs(level: SliceLevel, kit: KitLibrary) -> Array[Dictionary]:
	var layout: LevelLayout = level.layout
	var lines: Dictionary = {}
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var c := Vector2i(x, y)
			if not CLAD_CHARS.contains(layout.get_cell(c)):
				continue
			var key: StringName = _style_key(level, c)
			if key == &"" or kit.style_for(key) == null:
				continue
			for d: Vector2i in DIRS:
				if layout.get_cell(c + d) != "#":
					continue
				var along: int = c.x if d.y != 0 else c.y
				var line: int = c.y if d.y != 0 else c.x
				var lkey: String = "%d,%d|%d|%s" % [d.x, d.y, line, key]
				if not lines.has(lkey):
					lines[lkey] = {"d": d, "line": line, "style": key, "cells": []}
				((lines[lkey] as Dictionary)["cells"] as Array).append(along)
	var runs: Array[Dictionary] = []
	for lkey: String in lines:
		var info: Dictionary = lines[lkey]
		var cells: Array = info["cells"]
		cells.sort()
		var start: int = cells[0] as int
		var prev: int = start
		for i: int in range(1, cells.size() + 1):
			var cur: int = cells[i] as int if i < cells.size() else prev + 2
			if cur != prev + 1:
				runs.append({"d": info["d"], "line": info["line"], "style": info["style"], "first": start, "last": prev})
				start = cur
			prev = cur
	# Feste Reihenfolge (Seed-Determinismus unabhängig von der Dictionary-Reihenfolge).
	runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [a["line"], a["first"], (a["d"] as Vector2i).x, (a["d"] as Vector2i).y, String(a["style"])] < [b["line"], b["first"], (b["d"] as Vector2i).x, (b["d"] as Vector2i).y, String(b["style"])])
	return runs


static func _cell_of(run: Dictionary, along: int) -> Vector2i:
	var d: Vector2i = run["d"]
	return Vector2i(along, run["line"] as int) if d.y != 0 else Vector2i(run["line"] as int, along)


static func _clad_run(level: SliceLevel, kit: KitLibrary, batch: _Batch, run: Dictionary,
		rng: RandomNumberGenerator, corners: Dictionary) -> void:
	var layout: LevelLayout = level.layout
	var cs: float = layout.cell_size
	var wall_h: float = layout.wall_height
	var d: Vector2i = run["d"]
	var first: int = run["first"]
	var last: int = run["last"]
	var style: KitStyle = kit.style_for(run["style"] as StringName)
	var length: float = (last - first + 1) * cs
	var n := Vector3(-d.x, 0.0, -d.y)   # zeigt in den Raum
	var axis: Vector3 = Vector3.RIGHT if d.y != 0 else Vector3.BACK
	var line: int = run["line"]
	var face: Vector3 = Vector3(first * cs, 0.0, (line + (0 if d.y < 0 else 1)) * cs) if d.y != 0 \
		else Vector3((line + (0 if d.x < 0 else 1)) * cs, 0.0, first * cs)
	var yaw: float = atan2(-n.z, n.x)   # lokal +X -> n
	var basis_yaw := Basis(Vector3.UP, yaw)
	var along_step := Vector2i(1, 0) if d.y != 0 else Vector2i(0, 1)
	# Enden: Innenecke (Wand läuft quer weiter) oder Außenecke (Wand knickt vom Raum weg).
	var ends: Array = [[first, -1], [last, 1]]
	var inner_end: Dictionary = {}
	for e: Array in ends:
		var c: Vector2i = _cell_of(run, e[0] as int)
		var s: int = e[1]
		var next: Vector2i = c + along_step * s
		var ch: String = layout.get_cell(next)
		var corner_point: Vector3 = face + axis * ((e[0] as int - first + (1 if s > 0 else 0)) * cs)
		if ch == "#":
			inner_end[s] = true
			var key: String = str(corner_point.snapped(Vector3.ONE * 0.01))
			if not corners.has(key):
				corners[key] = {"point": corner_point, "normals": [], "style": style, "inner": true}
			((corners[key] as Dictionary)["normals"] as Array).append(n)
		elif FLOOR_CHARS.contains(ch) and layout.get_cell(next + d) != "#":
			var key2: String = "o" + str(corner_point.snapped(Vector3.ONE * 0.01))
			corners[key2] = {"point": corner_point, "normals": [n, axis * s], "style": style, "inner": false}
	if length < kit.min_run:
		return
	# Wandverkleidung in Abschnitten (Variante je Abschnitt).
	var native: float = 4.0
	var sample: KitPart = kit.get_part(style.wall_parts[0]) if not style.wall_parts.is_empty() else null
	if sample != null:
		native = sample.native_length
	var count: int = maxi(1, roundi(length / native))
	var seg: float = length / count
	for i: int in count:
		var part_id: StringName = style.pick_wall(rng)
		if String(part_id).contains("window") and seg < WINDOW_MIN_LENGTH:
			part_id = style.wall_parts[0]
		var part: KitPart = kit.get_part(part_id)
		if part == null:
			continue
		var b: AABB = _bounds(part)
		var center: Vector3 = face + axis * (seg * (i + 0.5)) + n * (style.protrusion + kit.face_gap - b.end.x)
		var sy: float = wall_h / part.native_height if part.stretch_height else 1.0
		var xf := Transform3D(basis_yaw * Basis.from_scale(Vector3(1.0, sy, seg / part.native_length)), center)
		batch.add(part, style.tint, true, xf)
		# Bodenrand vor der Verkleidung
		var edge: KitPart = kit.get_part(style.floor_edge_part) if style.floor_edge_part != &"" else null
		if edge != null:
			var eb: AABB = _bounds(edge)
			var ec: Vector3 = face + axis * (seg * (i + 0.5)) + n * (style.protrusion + kit.face_gap - eb.position.x) + Vector3(0.0, EDGE_HEIGHT, 0.0)
			batch.add(edge, style.tint, false, Transform3D(basis_yaw * Basis.from_scale(Vector3(1.0, 1.0, seg / edge.native_length)), ec))
	# Rohre und Kabelkanal je Zelle vor der Verkleidung.
	var front: float = style.protrusion + kit.face_gap
	var pipe_index: int = 0
	for a: int in range(first, last + 1):
		var at: Vector3 = face + axis * ((a - first + 0.5) * cs) + n * front
		if style.cable_duct:
			var duct: KitPart = kit.get_part(kit.cable_duct)
			if duct != null:
				batch.add(duct, Color(0, 0, 0, 0), true, Transform3D(basis_yaw * Basis.from_scale(Vector3(1.0, 1.0, cs / duct.native_length)), at + Vector3(0.0, wall_h - DUCT_BELOW_TOP, 0.0)))
		if not style.pipes:
			continue
		if (a == first and inner_end.has(-1)) or (a == last and inner_end.has(1)):
			continue   # dort sitzt der Bogen
		pipe_index += 1
		var pid: StringName = kit.pipe_valve if kit.pipe_valve_every > 0 and pipe_index % kit.pipe_valve_every == 0 else kit.pipe_straight
		var pipe: KitPart = kit.get_part(pid)
		if pipe != null:
			batch.add(pipe, Color(0, 0, 0, 0), true, Transform3D(basis_yaw * Basis.from_scale(Vector3(1.0, 1.0, cs / pipe.native_length)), at + Vector3(0.0, kit.pipe_height, 0.0)))


static func _place_corner(level: SliceLevel, kit: KitLibrary, batch: _Batch, info: Dictionary) -> void:
	var style: KitStyle = info["style"] as KitStyle
	var normals: Array = info["normals"]
	var wall_h: float = level.layout.wall_height
	var p: Vector3 = info["point"] as Vector3
	if bool(info["inner"]):
		if normals.size() < 2:
			return
		var na: Vector3 = normals[0] as Vector3
		var nb: Vector3 = normals[1] as Vector3
		if absf(na.dot(nb)) > 0.5:
			return
		var part: KitPart = kit.get_part(kit.corner_inner)
		if part != null:
			var bis: Vector3 = (na + nb).normalized()
			var pos: Vector3 = p + (na + nb) * (style.protrusion * 0.5)
			var sy: float = wall_h / part.native_height if part.stretch_height else 1.0
			batch.add(part, style.tint, true, Transform3D(Basis(Vector3.UP, atan2(-bis.z, bis.x)) * Basis.from_scale(Vector3(1.0, sy, 1.0)), pos))
		if style.pipes:
			var bend: KitPart = kit.get_part(kit.pipe_bend)
			if bend != null:
				# Rechtshändig: X x Y = Z.
				var x_axis: Vector3 = na
				var z_axis: Vector3 = nb
				if not x_axis.cross(Vector3.UP).is_equal_approx(z_axis):
					x_axis = nb
					z_axis = na
				var origin: Vector3 = p + (na + nb) * (style.protrusion + kit.face_gap) + Vector3(0.0, kit.pipe_height, 0.0)
				batch.add(bend, Color(0, 0, 0, 0), true, Transform3D(Basis(x_axis, Vector3.UP, z_axis), origin))
	else:
		var part2: KitPart = kit.get_part(kit.corner_outer)
		if part2 == null:
			return
		var n0: Vector3 = normals[0] as Vector3
		# Richtung vom Wandende in die Öffnung (Tür/Durchgang). Die Säule ist asymmetrisch
		# (lokal Z -0,84 bis +0,37): der lange Teil zeigt zurück an der Wand entlang, und sie
		# wird so weit zurückgesetzt, dass sie nicht in die Öffnung ragt (vorher je nach
		# Wandende bis 0,84 m schräg in die Tür).
		var opening: Vector3 = normals[1] as Vector3 if normals.size() > 1 else Vector3(-n0.z, 0.0, n0.x)
		var sy2: float = wall_h / part2.native_height if part2.stretch_height else 1.0
		var pos2: Vector3 = p + n0 * (style.protrusion * 0.5) - opening * OUTER_CORNER_SETBACK
		batch.add(part2, style.tint, true, Transform3D(Basis(n0, Vector3.UP, opening) * Basis.from_scale(Vector3(1.0, sy2, 1.0)), pos2))


# --- Decals -------------------------------------------------------------------------

static func _place_decals(level: SliceLevel, kit: KitLibrary, root: Node3D, rng: RandomNumberGenerator) -> void:
	var atlas: DecalAtlas = kit.decal_atlas
	if atlas == null or atlas.texture == null or kit.decals_per_room <= 0:
		return
	var layout: LevelLayout = level.layout
	var cs: float = layout.cell_size
	var keys: Array = layout.rooms.keys()
	keys.sort()
	for key: Variant in keys:
		var r: Rect2i = layout.rooms[key] as Rect2i
		var style: KitStyle = kit.style_for(_style_for_room(level, String(key)))
		if style == null or style.decals.is_empty():
			continue
		for i: int in kit.decals_per_room:
			var region: String = style.decals[rng.randi() % style.decals.size()]
			if not atlas.has_region(region):
				continue
			for _t: int in 20:
				var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
				if not DECAL_CHARS.contains(layout.get_cell(c)):
					continue
				var long: float = rng.randf_range(kit.decal_size.x, kit.decal_size.y)
				var aspect: float = atlas.aspect(region)
				var size := Vector2(long, long / aspect) if aspect >= 1.0 else Vector2(long * aspect, long)
				var mi := MeshInstance3D.new()
				mi.name = "KitDecal"
				var quad := QuadMesh.new()
				quad.size = size
				quad.orientation = PlaneMesh.FACE_Y
				mi.mesh = quad
				mi.material_override = atlas.material_for(region)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(mi)
				mi.position = Vector3((c.x + 0.5) * cs, DECAL_HEIGHT + i * 0.001, (c.y + 0.5) * cs)
				mi.rotation.y = rng.randf_range(-0.3, 0.3) + (PI * 0.5 if rng.randf() < 0.5 else 0.0)
				last_stats["decals"] = int(last_stats.get("decals", 0)) + 1
				break


# --- Hilfen -------------------------------------------------------------------------

static func _style_key(level: SliceLevel, c: Vector2i) -> StringName:
	return _style_for_room(level, level.room_at(level.cell_to_world(c)))


static func _style_for_room(level: SliceLevel, key: String) -> StringName:
	if key == "" or key == "ROOM_SHAFT":
		return &""
	if key.begins_with(CORRIDOR_PREFIX):
		return CORRIDOR_KEY
	var section: StringName = level.section_of(key)
	return section if section != &"" else CORRIDOR_KEY


## Umriss eines Teils (lokal, Ursprungsgröße).
static func _bounds(part: KitPart) -> AABB:
	if _bounds_cache.has(part):
		return _bounds_cache[part] as AABB
	var box := AABB()
	var first: bool = true
	for piece: Array in _pieces(part, Color(0, 0, 0, 0), false):
		var b: AABB = (piece[1] as Transform3D) * (piece[0] as Mesh).get_aabb()
		box = b if first else box.merge(b)
		first = false
	_bounds_cache[part] = box
	return box


## Meshes eines Teils mit Palettenmaterialien: [[Mesh, lokale Transform], ...] (gecacht).
static func _pieces(part: KitPart, tint: Color, cut: bool) -> Array:
	var key: String = "%d|%s|%s" % [part.get_instance_id(), tint.to_html(), cut]
	if _pieces_cache.has(key):
		return _pieces_cache[key] as Array
	var out: Array = []
	if part.mesh != null:
		out.append([_remap_mesh(part.mesh, null, tint, cut, true), Transform3D.IDENTITY])
	elif part.scene != null:
		var root: Node = part.scene.instantiate()
		var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			meshes.append(root)
		for node: Node in meshes:
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi.mesh == null:
				continue
			var t: Transform3D = Transform3D.IDENTITY
			var p: Node = mi
			while p != null and p != root:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			out.append([_remap_mesh(mi.mesh, mi, tint, cut, false), t])
		root.free()
	_pieces_cache[key] = out
	return out


static func _remap_mesh(mesh: Mesh, mi: MeshInstance3D, tint: Color, cut: bool, own: bool) -> Mesh:
	var copy: Mesh = mesh.duplicate() as Mesh
	for s: int in mesh.get_surface_count():
		var src: Material = mi.get_active_material(s) if mi != null else mesh.surface_get_material(s)
		var dst: Material = src
		var base: BaseMaterial3D = src as BaseMaterial3D
		if own:
			# Eigene Teile: Palettenfarben behalten; Leuchtflächen bleiben unverändert.
			if base != null and not base.emission_enabled:
				dst = PaletteRemap.remap_material(src, base.albedo_color, cut)
		elif src != null:
			dst = PaletteRemap.remap_material(src, tint, cut)
		(copy as ArrayMesh).surface_set_material(s, dst)
	return copy


## Sammelt Transformen je Teil-Variante und baut daraus MultiMeshes.
class _Batch:
	var groups: Dictionary = {}
	var counts: Dictionary = {}

	func add(part: KitPart, tint: Color, cut: bool, xf: Transform3D) -> void:
		var key: String = "%s|%s|%s" % [part.id, tint.to_html(), cut]
		if not groups.has(key):
			groups[key] = {"part": part, "tint": tint, "cut": cut, "xf": []}
		((groups[key] as Dictionary)["xf"] as Array).append(xf)
		counts[String(part.id)] = int(counts.get(String(part.id), 0)) + 1

	func flush(root: Node3D, _cs: float) -> void:
		var keys: Array = groups.keys()
		keys.sort()
		for key: Variant in keys:
			var g: Dictionary = groups[key]
			var part: KitPart = g["part"]
			var xfs: Array = g["xf"]
			var pieces: Array = KitBuilder._pieces(part, g["tint"] as Color, bool(g["cut"]))
			for piece: Array in pieces:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = piece[0] as Mesh
				mm.instance_count = xfs.size()
				var local: Transform3D = piece[1]
				for i: int in xfs.size():
					mm.set_instance_transform(i, (xfs[i] as Transform3D) * local)
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "Kit_%s" % part.id
				mmi.multimesh = mm
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.set_meta(&"kit_part", part.id)
				root.add_child(mmi)
