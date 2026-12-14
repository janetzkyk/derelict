class_name ShipGenerator
extends RefCounted
## Erzeugt aus `run_seed` die Deck-Pläne des Schiffs (P3-03). Aufbau jedes Decks (Zellen,
## x = Hauptachse, Bug bei x = 0, Heck bei x = Länge):
##
##   Wartungsschacht (Nord)  ── Stichschächte in jede Sektion ──┐
##   Sektionen Nordreihe (Tür nach Süden)                       │ Schacht um den Bug
##   ═══════ Längsgang Nord ═══════════════════════════════     │ (verbindet Nord und Süd,
##   ║Quer║ Treppe ║ ... ║Quer║ Aufzug ... Treppe ║Quer║      │  Lüftung in den Quergang)
##   ═══════ Längsgang Süd ════════════════════════════════     │
##   Sektionen Südreihe (Tür nach Norden)                       │
##   Wartungsschacht (Süd)  ────────────────────────────────────┘
##
## Die drei Quergänge machen aus den Längsgängen zwei Rundwege je Deck. Treppenhäuser, Aufzug und
## Quergänge liegen auf allen Decks an denselben Stellen (gleiche Weltkoordinaten), die Sektionen
## je Deck aus dem Seed: Variante, Tür, Reihe, Reihenfolge (vorn/hinten laut Blueprint fest).
## Das Gangnetz wird aus Gang-Modulen zusammengesetzt (P3-09, Variante B): Ecken an den Enden,
## T-Stücke am mittleren Quergang, gerade Stücke (5 oder 10 Zellen) dazwischen und als Quergänge.
## Türen von Sektionen und Kernen liegen nur auf den Tür-Slots der geraden Stücke (Raster von
## 5 Zellen). Gangnetz, Kerne und Schächte werden fest platziert, die Sektionen über dock_module() an die
## Türen des Gangnetzes angedockt. Danach prüft der Generator jedes Deck (Überlappung, Schließ-
## Prüfung, Erreichbarkeit, Rundwege, Schacht-Sektionen); scheitert ein Versuch, folgt ein neuer
## mit abgeleitetem Seed.

const CORRIDOR_ID: StringName = &"corridors"
const SHAFT_ID: StringName = &"shafts"
const LIFT_ID: StringName = &"lift"
## Stromsektion der Aufzüge (P3-05).
const ELEVATOR_SECTION: StringName = &"elevator"
const DOOR_PREFIX: String = "door_"
const VENT_PREFIX: String = "vent_"
## Längsgang Nord beginnt in Zeile 0; Gänge sind 5 Zellen breit (3 begehbar).
const NORTH_Z: int = 0
const CORRIDOR_SIZE: int = 5
## Mittelstreifen: Treppenhäuser (4 tief) hängen am Nord- bzw. Südgang, teilen sich die Rückwand.
const SOUTH_Z: int = 10
const CORE_LENGTH: int = 14
const CORE_DEPTH: int = 4
const FRONT_CORE_X: int = 5
## Mittlerer Quergang frühestens hier (hinter dem vorderen Treppenhaus).
const MIN_MIDDLE_X: int = 20
## Platz hinter dem mittleren Quergang bis zum hinteren Treppenhaus (Aufzug + Abstand).
const MIDDLE_TO_REAR_CORE: int = 29
const REAR_CORE_FROM_END: int = 19
const LIFT_OFFSET: int = 5
## Schacht um den Bug: Spalte und Zeile der Lüftung in den vorderen Quergang.
const BOW_SHAFT_X: int = -2
const BOW_VENT_Z: int = 7
const DEFAULT_PLACEHOLDER := Vector2i(12, 10)
## Gang-Raster: ein Gang-Modul ist UNIT Zellen lang; Tür-Slot bei x = Anfang + SLOT_OFFSET.
const UNIT: int = CORRIDOR_SIZE
const SLOT_OFFSET: int = 3
## Durchläufe, bis Sektionstüren nicht mehr auf Ecken/T-Stücken liegen.
const MAX_PLACE_PASSES: int = 6
## Zeichen, auf denen man laufen kann (Erreichbarkeit); 'v' nur für den Spieler, zählt nicht.
const BLOCKING: String = "# SovM"
const SEED_SALT: int = 7919
## Eigene RNG für Strom und Türen (P3-05), damit der Grundriss eines Seeds gleich bleibt.
const POWER_SALT: int = 4517

## Ergebnis eines Laufs.
class Result:
	var plans: Array[ShipDeckPlan] = []
	var seed_used: int = 0
	var attempts: int = 0
	var layout_hash: int = 0
	var errors: Array[String] = []
	var unpowered: Array[StringName] = []
	## Gangnetz-Länge (Zellen).
	var length: int = 0
	## Deck -> Anzahl Sektionen mit Schachtzugang.
	var shaft_sections: Dictionary = {}
	## Deck -> Rundwege des Gangnetzes.
	var loops: Dictionary = {}
	## Je Sektion: {deck, id, variant, north, x0, x1} (Rohkoordinaten, für Tests der festen Achse).
	var sections: Array[Dictionary] = []
	## Erster Fehler jedes verworfenen Versuchs (Diagnose).
	var rejected: Array[String] = []
	## P3-05: Sektion -> Sperre der Eingangstür ({kind, item}), über alle Decks.
	var door_locks: Dictionary = {}
	## P3-04: Sektionen mit Lüftung in den Wartungsschacht (Schleichweg nur für den Spieler).
	var vent_sections: Array[StringName] = []

	func is_valid() -> bool:
		return errors.is_empty() and not plans.is_empty()


## Eine Sektion beim Planen: Modul, genutzte Tür, Drehung, Lage (Rohkoordinaten).
class Placed:
	var def: SectionDefinition
	var module: RoomModule
	var anchor: Marker3D
	var variant: int = 0
	var north: bool = true
	var turns: int = 0
	var size: Vector2i = Vector2i.ZERO
	var offset: Vector2i = Vector2i.ZERO
	## Andockpunkt in Rohkoordinaten (auf der Gangwand).
	var door: Vector2 = Vector2.ZERO


var blueprint: ShipBlueprint
## Gang-Module, einmal gelesen: Name -> {"rows", "size", "slots"}.
var _tiles: Dictionary = {}
## Zähler der gesetzten Gang-Module (für Tests, je Deck).
var _tile_counts: Dictionary = {}


func _init(p_blueprint: ShipBlueprint) -> void:
	blueprint = p_blueprint
	var scenes: Dictionary = {&"straight_5": blueprint.corridor_straight_short_scene, &"straight_10": blueprint.corridor_straight_long_scene,
		&"corner": blueprint.corridor_corner_scene, &"t": blueprint.corridor_t_scene, &"cross": blueprint.corridor_cross_scene}
	for key: StringName in scenes:
		var scene: PackedScene = scenes[key] as PackedScene
		if scene == null:
			push_error("ShipBlueprint: Gang-Modul %s fehlt" % key)
			continue
		var m: RoomModule = scene.instantiate() as RoomModule
		var slots: Array[Vector2] = []
		for child: Node in m.get_children():
			if child is Marker3D and String(child.name).begins_with("slot_"):
				var pos: Vector3 = (child as Marker3D).position
				slots.append(Vector2(pos.x, pos.z))
		_tiles[key] = {"rows": m.rows, "size": m.get_size(), "slots": slots}
		m.free()

## Pläne aller Decks aus `run_seed`. Bei Fehlern neue Versuche mit abgeleitetem Seed; das
## Ergebnis nennt Versuche und (bei endgültigem Scheitern) die Fehler.
func generate(run_seed: int) -> Result:
	var last: Result = null
	var rejected: Array[String] = []
	for attempt: int in blueprint.max_attempts:
		var s: int = run_seed if attempt == 0 else absi(hash([run_seed, attempt, SEED_SALT]))
		var r: Result = _try(s)
		r.attempts = attempt + 1
		if last != null:
			free_result(last)
		if r.is_valid():
			r.rejected = rejected
			return r
		rejected.append(r.errors[0] if not r.errors.is_empty() else "leer")
		last = r
	last.rejected = rejected
	return last


## Gibt die Module eines nicht gebauten Ergebnisses frei (Tests, verworfene Versuche).
static func free_result(r: Result) -> void:
	for plan: ShipDeckPlan in r.plans:
		for m: RoomModule in plan.built_modules:
			if is_instance_valid(m) and m.get_parent() == null:
				m.free()
		plan.built_modules.clear()


func _try(run_seed: int) -> Result:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	var r := Result.new()
	r.seed_used = run_seed
	# 1. Sektionen je Deck: Variante, Tür, Reihe, Lage in der Reihe.
	var decks: Array[Array] = []
	for d: int in blueprint.deck_count:
		decks.append(_place_sections(d, rng))
	# 2. Lage in der Reihe (Türen auf Gang-Slots), Länge des Schiffs (gleich auf allen Decks,
	# Vielfaches von UNIT), Lage von Quergängen und Kernen. Liegt eine Tür auf einer Ecke oder
	# einem T-Stück, wird diese Einheit gesperrt und neu verteilt.
	var excluded: Dictionary = {0: true}
	var length: int = 0
	var middle_x: int = 0
	var converged: bool = false
	for pass_index: int in MAX_PLACE_PASSES:
		var max_cursor: int = 0
		for placed: Array in decks:
			_position_sections(placed, excluded)
			for p: Placed in placed:
				max_cursor = maxi(max_cursor, p.offset.x + p.size.x)
		length = _round_up(maxi(blueprint.min_length, max_cursor + 2))
		middle_x = _round_up(maxi(MIN_MIDDLE_X, length / 2 - 2))
		length = _round_up(maxi(length, middle_x + MIDDLE_TO_REAR_CORE))
		var blocked: Dictionary = {0: true, middle_x / UNIT: true, length / UNIT - 1: true}
		var clash: bool = false
		for placed: Array in decks:
			for p: Placed in placed:
				clash = clash or blocked.has(floori(p.door.x) / UNIT)
		if not clash:
			converged = true
			break
		excluded.merge(blocked)
	if not converged:
		r.errors.append("Sektionstüren liegen nach %d Durchläufen auf Ecken/T-Stücken" % MAX_PLACE_PASSES)
	r.length = length
	var cross_x: Array[int] = [0, middle_x, length - CORRIDOR_SIZE]
	var core_x: Array[int] = [FRONT_CORE_X]
	if blueprint.stairs_per_deck_pair >= 2:
		core_x.append(length - REAR_CORE_FROM_END)
	var alien_deck: int = _alien_deck(rng)
	var hash_parts: Array[String] = []
	for d: int in blueprint.deck_count:
		var plan := ShipDeckPlan.new()
		plan.index = d
		var placed: Array[Placed] = []
		placed.assign(decks[d])
		var cores: Array[Dictionary] = _make_cores(d, core_x, middle_x)
		var corridors: RoomModule = _make_corridors(d, length, cross_x, placed, cores, d == alien_deck)
		for e: String in corridors.get_meta(&"slot_errors", []) as Array:
			r.errors.append("Deck %d: %s" % [d + 1, e])
		var shafts: Dictionary = _make_shafts(placed, rng)
		var shaft_module: RoomModule = shafts["module"] as RoomModule
		r.shaft_sections[d] = int(shafts["count"])
		for id: StringName in shafts["sections"] as Array[StringName]:
			if not r.vent_sections.has(id):
				r.vent_sections.append(id)
		plan.built_modules.append(corridors)
		plan.places.append(_place_line(corridors, 0, corridors.get_meta(ModuleFactory.META_ORIGIN) as Vector2i))
		if shaft_module != null:
			plan.built_modules.append(shaft_module)
			plan.places.append(_place_line(shaft_module, 0, shaft_module.get_meta(ModuleFactory.META_ORIGIN) as Vector2i))
		for c: Dictionary in cores:
			var m: RoomModule = c["module"] as RoomModule
			plan.built_modules.append(m)
			plan.places.append(_place_line(m, int(c["turns"]), c["offset"] as Vector2i))
			plan.closures.append("%s:%s = %s:%s" % [m.module_id, c["anchor"], CORRIDOR_ID, _door_name(m.module_id)])
		for p: Placed in placed:
			plan.built_modules.append(p.module)
			plan.docks.append("%s:%s > %s:%s" % [p.module.module_id, p.anchor.name, CORRIDOR_ID, _door_name(p.module.module_id)])
			if not p.def.powered_at_start and not r.unpowered.has(p.def.id):
				r.unpowered.append(p.def.id)
			r.sections.append({"deck": d, "id": p.def.id, "variant": p.variant, "north": p.north, "x0": p.offset.x, "x1": p.offset.x + p.size.x - 1})
			hash_parts.append("%d:%s:%d:%d:%s" % [d, p.module.module_id, p.variant, p.turns, p.offset])
		r.plans.append(plan)
		var errors: Array[String] = _validate_deck(plan, placed, corridors, r)
		for e: String in errors:
			r.errors.append("Deck %d: %s" % [d + 1, e])
		if int(r.shaft_sections[d]) < blueprint.min_shaft_sections:
			r.errors.append("Deck %d: Schacht verbindet nur %d Sektionen" % [d + 1, int(r.shaft_sections[d])])
	_assign_power_and_locks(r, run_seed, hash_parts)
	hash_parts.append("len:%d" % length)
	r.layout_hash = hash(";".join(hash_parts))
	return r


## P3-05: Strom beim Start und Sperren der Eingangstüren aus dem Seed (eigene RNG).
## Stromlos: Pflicht-stromlose Sektionen plus zufällige, bis unpowered_min..unpowered_max
## erreicht ist (nur Sektionen mit can_lose_power). Keycard-Türen je Sektion mit keycard_chance,
## dann wedged_min..wedged_max verkeilte Eingänge unter den übrigen Sektionen (can_be_wedged).
func _assign_power_and_locks(r: Result, run_seed: int, hash_parts: Array[String]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, POWER_SALT])
	var defs: Array[SectionDefinition] = []
	for s: Dictionary in r.sections:
		var def: SectionDefinition = _def(s["id"] as StringName)
		if def != null and not defs.has(def):
			defs.append(def)
	var target: int = rng.randi_range(blueprint.unpowered_min, maxi(blueprint.unpowered_min, blueprint.unpowered_max))
	var candidates: Array[SectionDefinition] = []
	for def: SectionDefinition in defs:
		if def.can_lose_power and not def.is_start and not r.unpowered.has(def.id):
			candidates.append(def)
	_shuffle(candidates, rng)
	while r.unpowered.size() < target and not candidates.is_empty():
		r.unpowered.append(candidates.pop_back().id)
	if rng.randf() < blueprint.elevator_unpowered_chance:
		r.unpowered.append(ELEVATOR_SECTION)
	var wedge_options: Array[SectionDefinition] = []
	for def: SectionDefinition in defs:
		if def.keycard_item != &"" and rng.randf() < def.keycard_chance:
			r.door_locks[def.id] = {"kind": "keycard", "item": def.keycard_item}
		elif def.can_be_wedged and not def.is_start:
			wedge_options.append(def)
	_shuffle(wedge_options, rng)
	var wedged: int = rng.randi_range(blueprint.wedged_min, maxi(blueprint.wedged_min, blueprint.wedged_max))
	for i: int in mini(wedged, wedge_options.size()):
		r.door_locks[wedge_options[i].id] = {"kind": "wedged", "item": &"crowbar"}
	for s: Dictionary in r.sections:
		var id: StringName = s["id"] as StringName
		if r.door_locks.has(id):
			r.plans[int(s["deck"])].door_locks[id] = r.door_locks[id]
	var power_ids: Array[String] = []
	for id: StringName in r.unpowered:
		power_ids.append(String(id))
	power_ids.sort()
	var lock_ids: Array[String] = []
	for id: Variant in r.door_locks:
		lock_ids.append("%s=%s" % [id, (r.door_locks[id] as Dictionary)["kind"]])
	lock_ids.sort()
	hash_parts.append("pw:%s" % ",".join(power_ids))
	hash_parts.append("lk:%s" % ",".join(lock_ids))


func _def(id: StringName) -> SectionDefinition:
	for def: SectionDefinition in blueprint.sections:
		if def.id == id:
			return def
	return null


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


func _alien_deck(rng: RandomNumberGenerator) -> int:
	var options: Array[int] = []
	for d: int in blueprint.deck_count:
		if d != blueprint.start_deck:
			options.append(d)
	return options[rng.randi_range(0, options.size() - 1)] if not options.is_empty() else 0


static func _place_line(m: RoomModule, turns: int, offset: Vector2i) -> String:
	return "%s:%d:%d:%d" % [m.module_id, turns, offset.x, offset.y]


static func _door_name(module_id: StringName) -> String:
	return DOOR_PREFIX + String(module_id)


# --- Sektionen ----------------------------------------------------------------------

func _place_sections(deck: int, rng: RandomNumberGenerator) -> Array[Placed]:
	var front: Array[Placed] = []
	var middle: Array[Placed] = []
	var rear: Array[Placed] = []
	for def: SectionDefinition in blueprint.sections:
		if def.deck != deck:
			continue
		var p: Placed = _make_section(def, rng)
		match def.position:
			SectionDefinition.Position.FRONT:
				front.append(p)
			SectionDefinition.Position.REAR:
				rear.append(p)
			_:
				middle.append(p)
	# Mittlere Sektionen in Seed-Reihenfolge (Fisher-Yates mit der Lauf-RNG).
	for i: int in range(middle.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Placed = middle[i]
		middle[i] = middle[j]
		middle[j] = tmp
	var order: Array[Placed] = []
	order.append_array(front)
	order.append_array(middle)
	order.append_array(rear)
	return order


## Lage der Sektionen in ihren Reihen (ohne Zufall): Reihe mit dem kürzeren Stück, vorne
## beginnt Nord; die Tür landet auf dem nächsten freien Tür-Slot (Einheiten in excluded
## sind Ecken/T-Stücke ohne Slot).
func _position_sections(order: Array, excluded: Dictionary) -> void:
	var cursor := {true: 1, false: 1}
	for p: Placed in order:
		p.north = int(cursor[true]) <= int(cursor[false])
		_orient(p)
		var corridor_z: float = NORTH_Z + 0.5 if p.north else SOUTH_Z + CORRIDOR_SIZE - 1 + 0.5
		var ra: Vector2 = SliceLayout.rotate_point(p.module.anchor_point(p.anchor), p.turns, p.module.get_size())
		var door_x: int = _next_slot(int(cursor[p.north]) + ceili(ra.x), excluded)
		p.offset = Vector2i(door_x - roundi(ra.x), roundi(corridor_z - ra.y))
		p.door = Vector2(p.offset) + ra
		cursor[p.north] = p.offset.x + p.size.x + blueprint.section_gap


## Kleinste Slot-Spalte >= min_x, deren Einheit nicht gesperrt ist.
static func _next_slot(min_x: int, excluded: Dictionary) -> int:
	var x: int = maxi(min_x, SLOT_OFFSET)
	x += posmod(SLOT_OFFSET - x, UNIT)
	while excluded.has(x / UNIT):
		x += UNIT
	return x


static func _round_up(v: int) -> int:
	return ceili(float(v) / UNIT) * UNIT


func _make_section(def: SectionDefinition, rng: RandomNumberGenerator) -> Placed:
	var p := Placed.new()
	p.def = def
	var count: int = maxi(1, def.variant_count)
	p.variant = rng.randi_range(0, count - 1)
	if p.variant < def.variants.size() and def.variants[p.variant] != null:
		p.module = def.variants[p.variant].instantiate() as RoomModule
	else:
		var sizes: Array[Vector2i] = def.placeholder_sizes
		var size: Vector2i = sizes[(p.variant - def.variants.size()) % sizes.size()] if not sizes.is_empty() else DEFAULT_PLACEHOLDER
		p.module = ModuleFactory.placeholder_section(def.id, size, def.room_key, def.id, p.variant, def.is_start, def.start_room_key)
	p.module.name = String(def.id)
	p.module.module_id = def.id
	p.module.section = def.id
	var doors: Array[Marker3D] = []
	for a: Marker3D in p.module.get_anchors():
		if String(a.name).begins_with(DOOR_PREFIX):
			doors.append(a)
	p.anchor = doors[rng.randi_range(0, doors.size() - 1)]
	for a: Marker3D in p.module.get_anchors():
		if a != p.anchor:
			ModuleFactory.seal_anchor(p.module, a)
	return p


## Drehung so, dass die genutzte Tür zum Gang zeigt (Nordreihe: nach Süden, Südreihe: nach Norden).
func _orient(p: Placed) -> void:
	var want := Vector2i(0, 1) if p.north else Vector2i(0, -1)
	var facing: Vector2i = p.module.anchor_facing(p.anchor)
	for t: int in SliceLayout.TURNS:
		if SliceLayout.rotate_dir(facing, t) == want:
			p.turns = t
			break
	var s: Vector2i = p.module.get_size()
	p.size = s if p.turns % 2 == 0 else Vector2i(s.y, s.x)


# --- Treppenhäuser und Aufzug --------------------------------------------------------

## Kerne dieses Decks: Treppenhäuser zum Deck darüber (oberes Ende hier) und darunter (unteres
## Ende hier), Aufzug. Deckpaar mit geradem Index hängt am Nordgang, ungerade am Südgang.
func _make_cores(deck: int, core_x: Array[int], middle_x: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pair: int in blueprint.deck_count - 1:
		var lower: bool = deck == pair + 1
		var upper: bool = deck == pair
		if not lower and not upper:
			continue
		var scene: PackedScene = blueprint.stairs_lower_scene if lower else blueprint.stairs_upper_scene
		for i: int in core_x.size():
			var m: RoomModule = scene.instantiate() as RoomModule
			var id := StringName("stairs_%d_%s" % [pair, "front" if i == 0 else "rear"])
			m.name = String(id)
			m.module_id = id
			_rename_rooms(m, "_%s_D%d" % [String(id).to_upper(), deck + 1])
			out.append(_core(m, pair % 2 == 0, core_x[i]))
	var lift: RoomModule = blueprint.elevator_scene.instantiate() as RoomModule
	lift.name = String(LIFT_ID)
	lift.module_id = LIFT_ID
	lift.section = ELEVATOR_SECTION
	_rename_rooms(lift, "_D%d" % (deck + 1))
	out.append(_core(lift, true, middle_x + LIFT_OFFSET))
	return out


## Kern quer in den Mittelstreifen gehängt: am Nordgang (Tür nach Norden) oder am Südgang.
func _core(m: RoomModule, north: bool, x: int) -> Dictionary:
	var anchor: Marker3D = m.get_anchors()[0]
	var turns: int = 1 if north else 3
	var s: Vector2i = m.get_size()
	var depth: int = s.x
	var ra: Vector2 = SliceLayout.rotate_point(m.anchor_point(anchor), turns, s)
	# Tür auf den nächsten Tür-Slot des Gangs (unteres/oberes Treppenende liegen 10 Zellen
	# auseinander und damit beide auf Slots, das Treppenhaus bleibt über den Decks deckungsgleich).
	x += posmod(SLOT_OFFSET - roundi(x + ra.x), UNIT)
	var offset := Vector2i(x, NORTH_Z + CORRIDOR_SIZE - 1 if north else SOUTH_Z - depth + 1)
	return {"module": m, "turns": turns, "offset": offset, "anchor": String(anchor.name), "door": Vector2(offset) + ra}


static func _rename_rooms(m: RoomModule, suffix: String) -> void:
	var rooms: Dictionary = {}
	for key: Variant in m.rooms:
		rooms[String(key) + suffix] = m.rooms[key]
	m.rooms = rooms
	var factors: Dictionary = {}
	for key: Variant in m.noise_factors:
		factors[String(key) + suffix] = m.noise_factors[key]
	m.noise_factors = factors


# --- Gangnetz ------------------------------------------------------------------------

func _make_corridors(deck: int, length: int, cross_x: Array[int], placed: Array[Placed],
		cores: Array[Dictionary], with_alien: bool) -> RoomModule:
	var cells: Dictionary = {}
	var slots: Dictionary = {}
	_tile_counts = {}
	var units: int = length / UNIT
	var cross_units: Dictionary = {}
	for cx: int in cross_x:
		cross_units[cx / UNIT] = true
	# Längsgänge: Ecke, gerade Stücke (lang, wo zwei Einheiten frei sind), T am mittleren Quergang.
	for north: bool in [true, false]:
		var z0: int = NORTH_Z if north else SOUTH_Z
		var i: int = 0
		while i < units:
			var span: int = 1
			if i == 0:
				_stamp(cells, slots, &"corner", 0 if north else 3, Vector2i(0, z0))
			elif i == units - 1:
				_stamp(cells, slots, &"corner", 1 if north else 2, Vector2i(i * UNIT, z0))
			elif cross_units.has(i):
				_stamp(cells, slots, &"t", 0 if north else 2, Vector2i(i * UNIT, z0))
			elif i + 1 < units - 1 and not cross_units.has(i + 1):
				_stamp(cells, slots, &"straight_10", 0, Vector2i(i * UNIT, z0))
				span = 2
			else:
				_stamp(cells, slots, &"straight_5", 0, Vector2i(i * UNIT, z0))
			i += span
	# Quergänge: gerade Stücke quer (ohne Tür-Slots).
	for cx: int in cross_x:
		_stamp(cells, {}, &"straight_5", 1, Vector2i(cx, NORTH_Z + UNIT))
	if with_alien:
		cells[Vector2i(cross_x[cross_x.size() - 1] + 2, (NORTH_Z + SOUTH_Z) / 2 + 2)] = "A"
	var anchors: Dictionary = {}
	var doors: Array[Array] = []
	for p: Placed in placed:
		doors.append([p.module.module_id, p.door])
	for c: Dictionary in cores:
		doors.append([(c["module"] as RoomModule).module_id, c["door"] as Vector2])
	var slot_errors: Array = []
	for d: Array in doors:
		var point: Vector2 = d[1] as Vector2
		if not slots.has(point):
			slot_errors.append("Tür von %s bei %s liegt auf keinem Gang-Slot" % [d[0], point])
		var row: int = floori(point.y)
		var x: int = roundi(point.x)
		cells[Vector2i(x - 1, row)] = ModuleFactory.DOOR
		cells[Vector2i(x, row)] = ModuleFactory.DOOR
		anchors[_door_name(d[0] as StringName)] = point
	var n: int = deck + 1
	var rooms: Dictionary = {
		"ROOM_CORRIDOR_D%d_NORTH" % n: Rect2i(1, NORTH_Z + 1, length - 2, CORRIDOR_SIZE - 2),
		"ROOM_CORRIDOR_D%d_SOUTH" % n: Rect2i(1, SOUTH_Z + 1, length - 2, CORRIDOR_SIZE - 2),
	}
	for i: int in cross_x.size():
		rooms["ROOM_CORRIDOR_D%d_CROSS%d" % [n, i + 1]] = Rect2i(cross_x[i] + 1, NORTH_Z + CORRIDOR_SIZE - 1, CORRIDOR_SIZE - 2, SOUTH_Z - NORTH_Z - CORRIDOR_SIZE + 2)
	var module: RoomModule = ModuleFactory.grid_module(CORRIDOR_ID, cells, anchors, rooms, StringName("corridors_d%d" % n))
	module.set_meta(&"slot_errors", slot_errors)
	module.set_meta(&"tile_counts", _tile_counts.duplicate())
	return module


## Setzt ein Gang-Modul (gedreht) in das Zellraster; Tür-Slots in Rohkoordinaten nach slots.
func _stamp(cells: Dictionary, slots: Dictionary, tile_key: StringName, turns: int, offset: Vector2i) -> void:
	var tile: Dictionary = _tiles[tile_key] as Dictionary
	_tile_counts[tile_key] = int(_tile_counts.get(tile_key, 0)) + 1
	var size: Vector2i = tile["size"] as Vector2i
	var rows: PackedStringArray = tile["rows"] as PackedStringArray
	for y: int in size.y:
		for x: int in size.x:
			var ch: String = rows[y][x]
			if ch != ModuleFactory.EMPTY:
				cells[SliceLayout.rotate_cell(Vector2i(x, y), turns, size) + offset] = ch
	for s: Vector2 in tile["slots"] as Array[Vector2]:
		slots[Vector2(offset) + SliceLayout.rotate_point(s, turns, size)] = true

# --- Wartungsschächte ----------------------------------------------------------------

## Schacht hinter jeder Sektionsreihe mit Stichschacht in jede Sektion, verbunden über einen
## Schacht um den Bug mit Lüftung in den vorderen Quergang. Nur 1 Zelle breit: Das Alien passt
## nicht hinein (Navmesh wie beim Slice-Schacht).
func _make_shafts(placed: Array[Placed], rng: RandomNumberGenerator) -> Dictionary:
	var cells: Dictionary = {}
	var count: int = 0
	var vented: Array[StringName] = []
	var rows: Dictionary = {}
	for north: bool in [true, false]:
		var band: Array[Placed] = []
		var depth: int = 1
		for p: Placed in placed:
			if p.north == north:
				band.append(p)
				depth = maxi(depth, p.size.y)
		var vz: int = NORTH_Z - depth if north else SOUTH_Z + CORRIDOR_SIZE - 1 + depth
		rows[north] = vz
		var x_end: int = BOW_SHAFT_X
		for p: Placed in band:
			var vx: int = _vent_x(p, rng)
			if vx < 0:
				continue
			count += 1
			vented.append(p.def.id)
			x_end = maxi(x_end, vx)
			var back: int = p.offset.y if north else p.offset.y + p.size.y - 1
			var step: int = 1 if back > vz else -1
			var z: int = vz
			while z != back + step:
				cells[Vector2i(vx, z)] = ModuleFactory.VENT
				if z != vz and z != back:
					_wall(cells, Vector2i(vx - 1, z))
					_wall(cells, Vector2i(vx + 1, z))
				z += step
		for x: int in range(BOW_SHAFT_X, x_end + 1):
			cells[Vector2i(x, vz)] = ModuleFactory.VENT
		for x: int in range(BOW_SHAFT_X - 1, x_end + 2):
			_wall(cells, Vector2i(x, vz - 1))
			_wall(cells, Vector2i(x, vz + 1))
		_wall(cells, Vector2i(x_end + 1, vz))
		_wall(cells, Vector2i(BOW_SHAFT_X - 1, vz))
	# Schacht um den Bug: verbindet Nord und Süd, Lüftung in den vorderen Quergang.
	for z: int in range(int(rows[true]), int(rows[false]) + 1):
		cells[Vector2i(BOW_SHAFT_X, z)] = ModuleFactory.VENT
		_wall(cells, Vector2i(BOW_SHAFT_X - 1, z))
		_wall(cells, Vector2i(BOW_SHAFT_X + 1, z))
	cells[Vector2i(BOW_SHAFT_X + 1, BOW_VENT_Z)] = ModuleFactory.VENT
	cells[Vector2i(BOW_SHAFT_X + 2, BOW_VENT_Z)] = ModuleFactory.VENT
	var m: RoomModule = ModuleFactory.grid_module(SHAFT_ID, cells, {}, {}, &"")
	return {"module": m, "count": count, "sections": vented}


static func _wall(cells: Dictionary, c: Vector2i) -> void:
	if not cells.has(c):
		cells[c] = ModuleFactory.WALL


## Spalte (Rohkoordinaten) für die Lüftung in der Rückwand der Sektion: Wandzelle '#' mit
## begehbarer Zelle davor. -1, wenn es keine gibt.
func _vent_x(p: Placed, rng: RandomNumberGenerator) -> int:
	var grid: Dictionary = _rotated_cells(p.module, p.turns, p.offset)
	var back: int = p.offset.y if p.north else p.offset.y + p.size.y - 1
	var inward: int = back + 1 if p.north else back - 1
	var options: Array[int] = []
	for x: int in range(p.offset.x + 1, p.offset.x + p.size.x - 1):
		if grid.get(Vector2i(x, back), " ") == ModuleFactory.WALL and grid.get(Vector2i(x, inward), " ") == ModuleFactory.FLOOR:
			options.append(x)
	return options[rng.randi_range(0, options.size() - 1)] if not options.is_empty() else -1


## Zellen eines gedrehten Moduls in Rohkoordinaten.
static func _rotated_cells(m: RoomModule, turns: int, offset: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	var size: Vector2i = m.get_size()
	for y: int in size.y:
		for x: int in size.x:
			var ch: String = m.rows[y][x]
			if ch != " ":
				out[SliceLayout.rotate_cell(Vector2i(x, y), turns, size) + offset] = ch
	return out


# --- Prüfung -------------------------------------------------------------------------

## Setzt das Deck testweise zusammen und prüft: Andocken wie geplant, Schließ-Prüfung, keine
## Überlappung, jede Sektion und jeder Kern erreichbar, Rundwege im Gangnetz.
func _validate_deck(plan: ShipDeckPlan, placed: Array[Placed], corridors: RoomModule, r: Result) -> Array[String]:
	var errors: Array[String] = []
	var layout_node := SliceLayout.new()
	layout_node.places = plan.places
	layout_node.docks = plan.docks
	layout_node.closures = plan.closures
	for m: RoomModule in plan.built_modules:
		layout_node.add_child(m)
	var layout: LevelLayout = layout_node.compose()
	if layout == null:
		errors.append("Zusammensetzen fehlgeschlagen (Andocken/Schließ-Prüfung)")
	else:
		for p: Placed in placed:
			var pl: SliceLayout.Placement = layout_node.get_placement(p.module.module_id)
			if pl == null or pl.turns != p.turns or pl.offset != p.offset:
				errors.append("%s nicht wie geplant angedockt" % p.module.module_id)
		errors.append_array(_check_overlap(layout_node))
		errors.append_array(_check_reachability(layout, layout_node.origin_cell))
		var loops: int = _count_loops(corridors)
		r.loops[plan.index] = loops
		if loops < blueprint.min_loops_per_deck:
			errors.append("nur %d Rundwege" % loops)
	for m: RoomModule in plan.built_modules:
		layout_node.remove_child(m)
	layout_node.free()
	return errors


## Zwei Module dürfen sich nur in Wänden, gemeinsamen Türen und Lüftungen treffen.
func _check_overlap(layout_node: SliceLayout) -> Array[String]:
	var owner: Dictionary = {}
	var errors: Array[String] = []
	for m: RoomModule in layout_node.get_modules():
		var pl: SliceLayout.Placement = layout_node.get_placement(m.module_id)
		var grid: Dictionary = _rotated_cells(m, pl.turns, pl.offset)
		for c: Variant in grid:
			var ch: String = grid[c]
			if not owner.has(c):
				owner[c] = [m.module_id, ch]
				continue
			var other: String = (owner[c] as Array)[1]
			if not _may_share(ch, other):
				errors.append("Überlappung %s/%s bei %s ('%s'/'%s')" % [(owner[c] as Array)[0], m.module_id, c, other, ch])
				if errors.size() > 3:
					return errors
	return errors


static func _may_share(a: String, b: String) -> bool:
	if a == ModuleFactory.WALL and b == ModuleFactory.WALL:
		return true
	if a == ModuleFactory.DOOR and b == ModuleFactory.DOOR:
		return true
	if a == ModuleFactory.VENT and (b == ModuleFactory.WALL or b == ModuleFactory.VENT):
		return true
	return b == ModuleFactory.VENT and a == ModuleFactory.WALL


## Jeder Raum (Sektionen, Gänge, Kerne) hat eine begehbare Zelle, die vom Gang aus erreichbar ist.
func _check_reachability(layout: LevelLayout, origin: Vector2i) -> Array[String]:
	var start := Vector2i(2, NORTH_Z + 2) - origin
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in dirs:
			var n: Vector2i = c + d
			if seen.has(n) or BLOCKING.contains(layout.get_cell(n)):
				continue
			seen[n] = true
			queue.append(n)
	var errors: Array[String] = []
	for key: Variant in layout.rooms:
		var rect: Rect2i = layout.rooms[key] as Rect2i
		var ok: bool = false
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				if seen.has(Vector2i(x, y)):
					ok = true
					break
			if ok:
				break
		if not ok:
			errors.append("Raum %s nicht erreichbar" % key)
	return errors


## Rundwege = vom Gangnetz eingeschlossene Flächen (Löcher, die nicht nach außen reichen).
static func _count_loops(corridors: RoomModule) -> int:
	var size: Vector2i = corridors.get_size()
	var open: Dictionary = {}
	for y: int in size.y:
		for x: int in size.x:
			if corridors.rows[y][x] == " ":
				open[Vector2i(x, y)] = true
	var seen: Dictionary = {}
	var holes: int = 0
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for c: Variant in open:
		if seen.has(c):
			continue
		var outside: bool = false
		var queue: Array[Vector2i] = [c as Vector2i]
		seen[c] = true
		while not queue.is_empty():
			var cur: Vector2i = queue.pop_back()
			if cur.x == 0 or cur.y == 0 or cur.x == size.x - 1 or cur.y == size.y - 1:
				outside = true
			for d: Vector2i in dirs:
				var n: Vector2i = cur + d
				if open.has(n) and not seen.has(n):
					seen[n] = true
					queue.append(n)
		if not outside:
			holes += 1
	return holes

