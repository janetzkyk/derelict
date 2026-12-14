class_name DeckLevel
extends SliceLevel
## Ein Deck der Schiffskarte (P3-02). Baut sich wie die Slice-Karte aus Raum-Modulen auf
## (Geometrie, Licht, Navmesh, Art-Pass), aber:
## - Lage: Die Schiffskarte setzt die Höhe (y), das Deck verschiebt sich selbst so, dass alle
##   Decks dieselben Weltkoordinaten in x/z haben (Treppen liegen übereinander).
## - Strom setzt die Schiffskarte für alle Decks gemeinsam zurück.
## - Items und Dokumente verteilt später der ContentDistributor über das ganze Schiff (P3-04).
## Alle Positionen innerhalb des Decks (cell_to_world, room_center, ...) sind lokal zum Deck;
## Weltkoordinaten liefert die Schiffskarte.

## 0 = oberstes Deck.
@export var deck_index: int = 0

## P3-05: Sektion -> Sperre der Eingangstür ({kind, item}); setzt die Schiffskarte aus dem Plan.
var door_locks: Dictionary = {}

func _prepare_layout() -> void:
	layout = slice.compose()
	if layout == null:
		push_error("Deck %d: Layout ließ sich nicht zusammensetzen" % deck_index)
		return
	if use_art_palette:
		_apply_palette_settings()
	position = Vector3(slice.origin_cell.x * layout.cell_size, position.y, slice.origin_cell.y * layout.cell_size)


func _after_build() -> void:
	_build_reflection_probes()
	_build_decals()
	if _has_section_style():
		SliceArt.build(self)
	if use_art_palette:
		ArtPalette.current().changed.connect(_on_palette_changed)


## Wie GrayboxLevel, aber jeder Wartungsschacht des Decks zählt als ROOM_SHAFT (der Generator
## baut mehrere Schächte, LevelLayout kennt nur ein Schacht-Rechteck).
func room_at(pos: Vector3) -> String:
	var key: String = super.room_at(pos)
	if key == "" and layout != null and layout.get_cell(world_to_cell(pos)) == "v":
		return "ROOM_SHAFT"
	return key


## Raum-Schlüssel dieses Decks.
func has_room(key: String) -> bool:
	return layout != null and layout.rooms.has(key)


## Sektionen der Module dieses Decks (für den Strom-Startzustand der Schiffskarte).
func get_sections() -> Array[StringName]:
	var out: Array[StringName] = []
	for m: RoomModule in slice.get_modules():
		if m.section != &"" and not out.has(m.section):
			out.append(m.section)
	return out


## Freie Wandplätze in einem Raum für Geräte (P3-05): Bodenzellen mit Wand dahinter, beide
## Nachbarn entlang der Wand ebenfalls Boden vor Wand, keine Tür in der Nähe, kein Dekor.
## Liefert lokale Transforms: Ursprung an der Wandfläche, +Z zeigt in den Raum.
## gap: Mindestabstand (Zellen) zwischen zwei Plätzen.
## depth: so viele Zellen vor dem Platz müssen frei sein (P3-08: tiefe Verstecke brauchen 2).
func find_wall_spots(room_key: String, count: int, gap: int = 2, depth: int = 1) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if layout == null or not layout.rooms.has(room_key):
		return out
	var r: Rect2i = layout.rooms[room_key] as Rect2i
	var taken: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if out.size() >= count:
				return out
			var c := Vector2i(x, y)
			if not _free_floor(c):
				continue
			for d: Vector2i in dirs:
				var side := Vector2i(d.y, d.x)
				if layout.get_cell(c + d) != ModuleFactory.WALL or not _free_floor(c + side) or not _free_floor(c - side) \
						or layout.get_cell(c + side + d) != ModuleFactory.WALL or layout.get_cell(c - side + d) != ModuleFactory.WALL \
						or not _free_floor(c - d) or _near_door(c, 2):
					continue
				var deep_ok: bool = true
				for k: int in range(2, depth + 1):
					deep_ok = deep_ok and _free_floor(c - d * k) and _free_floor(c - d * k + side) and _free_floor(c - d * k - side)
				if not deep_ok:
					continue
				var close: bool = false
				for t: Vector2i in taken:
					if absi(t.x - c.x) + absi(t.y - c.y) < gap + 1:
						close = true
				if close:
					continue
				taken.append(c)
				var inward := Vector3(-d.x, 0.0, -d.y)
				var origin: Vector3 = cell_to_world(c) + Vector3(d.x, 0.0, d.y) * (layout.cell_size * 0.5)
				out.append(Transform3D(Basis.looking_at(-inward), Vector3(origin.x, 0.0, origin.z)))
				break
	return out


## Belegt einen Wandplatz (Zelle vor der Wand und half_width Nachbarn entlang der Wand), damit
## spätere find_wall_spots-Aufrufe und die Inhaltsverteilung ihn nicht noch einmal vergeben.
func reserve_wall_spot(xf: Transform3D, half_width: int = 1) -> void:
	var inward: Vector3 = xf.basis.z
	var c: Vector2i = world_to_cell(xf.origin + inward * (layout.cell_size * 0.5))
	var along := Vector2i(roundi(inward.z), roundi(inward.x))
	for i: int in range(-half_width, half_width + 1):
		decor_cells[c + along * i] = true


func _free_floor(c: Vector2i) -> bool:
	return layout.get_cell(c) == ModuleFactory.FLOOR and not decor_cells.has(c)


func _near_door(c: Vector2i, radius: int) -> bool:
	for y: int in range(-radius, radius + 1):
		for x: int in range(-radius, radius + 1):
			var ch: String = layout.get_cell(c + Vector2i(x, y))
			if ch == "D" or ch == "K":
				return true
	return false


## Eingangstür (zwischen Gang und Sektion) bekommt die Sperre der Sektion aus dem Plan.
func _configure_door(door: Door, rooms_beside: Array[String]) -> void:
	if not door_locks.has(door.power_section):
		return
	var corridor: bool = false
	for key: String in rooms_beside:
		if key.begins_with("ROOM_CORRIDOR"):
			corridor = true
	if not corridor:
		return
	var lock: Dictionary = door_locks[door.power_section] as Dictionary
	door.set_meta(&"section_lock", door.power_section)
	match String(lock.get("kind", "")):
		"keycard":
			door.set_required_item(lock.get("item", &"keycard") as StringName)
		"wedged":
			door.set_wedged(true)


## Hinter einer Sektionstür liegt die ganze Sektion (auch Räume hinter Innentüren).
func _rooms_locked_by(door: Door) -> Array[String]:
	if not door.has_meta(&"section_lock"):
		return super._rooms_locked_by(door)
	var section: StringName = door.get_meta(&"section_lock") as StringName
	var out: Array[String] = []
	for key: String in layout.rooms:
		if section_of(key) == section:
			out.append(key)
	return out


## Eingangstüren einer Sektion (mit Sperre aus dem Plan oder zum Gang hin).
func get_section_doors(section: StringName) -> Array[Door]:
	var out: Array[Door] = []
	for node: Node in find_children("*", "Door", true, false):
		var door: Door = node as Door
		if door.power_section == section:
			out.append(door)
	return out


func get_modules() -> Array[RoomModule]:
	return slice.get_modules()
