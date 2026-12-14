class_name ShipLevel
extends GrayboxLevel
## Schiffskarte mit mehreren Decks (P3-02). Jedes Deck ist ein eigenes DeckLevel (Geometrie,
## Licht, Navmesh wie die Slice-Karte) auf seiner Bodenhöhe; die Schiffskarte verbindet die
## Decks über Treppenhäuser (Rampe, NavigationLink3D für alle), Aufzüge (nur Spieler) und
## Leitern (Spieler und kletternde Aliens). Nach außen verhält sie sich wie ein GrayboxLevel:
## room_at(), section_at(), get_patrol_points() usw. nehmen bzw. liefern Weltkoordinaten.
##
## Sichtbarkeit: Nur das Deck des Spielers (viewer) ist voll zu sehen. Höhere Decks werden
## ausgeblendet, tiefere bleiben sichtbar, aber ohne Licht (abgedunkelt). Beim Wechsel blendet
## kurz ein Schleier über.
##
## Die Pläne der Decks kommen aus `deck_plans` (Test-Schiff) oder vom ShipGenerator (P3-03),
## der `_make_plans()` überschreibt.

signal deck_changed(index: int)

## Navigationsebenen der Verbinder: Treppen für alle Aliens, Aufzug nur Spieler, Leitern nur
## für Kletterer (AlienData.climbs_ladders, P3-13).
const NAV_LAYER_WALK: int = 1
const NAV_LAYER_ELEVATOR: int = 1 << 1
const NAV_LAYER_LADDER: int = 1 << 2
const SLICE_LAYOUT_PATH: NodePath = ^"NavigationRegion3D/SliceLayout"
const SPAWN_PLAYER: String = "P"
const SPAWN_ALIEN: String = "A"
## Seitenwände der Rampe (nur Kollision): Stärke und Abstand zur Rampenkante.
const GUARD_THICKNESS: float = 0.2
const FADE_ALPHA: float = 0.55
## P3-12: so oft (s) wird der Raum des Spielers als besucht gemerkt.
const VISIT_INTERVAL: float = 0.25

@export var deck_template: PackedScene
@export var deck_plans: Array[ShipDeckPlan] = []
## Abstand der Deckböden (Vorschlag: 4 m).
@export var deck_spacing: float = 4.0
## Deck, dessen Boden auf Höhe 0 liegt (Startdeck Mitte = Index 1).
@export var reference_deck: int = 1
## Sektionen, die beim Start keinen Strom haben.
@export var unpowered_sections: Array[StringName] = []
@export_group("Stairs")
@export var ramp_thickness: float = 0.3
## Abstand der Navigations-Endpunkte vom Rampenfuß bzw. -ende (auf den Podesten).
@export var landing_offset: float = 1.0
@export var ramp_material: Material
@export_group("Deck view")
## Dauer des Schleiers beim Deck-Wechsel (s).
@export var deck_fade_time: float = 0.35
## Tiefere Decks ohne Licht zeigen (abgedunkelt).
@export var dim_lower_decks: bool = true

var decks: Array[DeckLevel] = []
var elevators: Array[Elevator] = []
var ladders: Array[Ladder] = []
## Je Treppenhaus: {link, lower_deck, upper_deck, ramp (StaticBody3D), foot, top}.
var stairs: Array[Dictionary] = []
## Wessen Deck gezeigt wird (Main setzt den Spieler).
var viewer: Node3D = null
var current_deck: int = -1

var _shaft_zone_ids: Array[int] = []
var _fade: ColorRect = null
var _visit_timer: float = 0.0


func _ready() -> void:
	var plans: Array[ShipDeckPlan] = _make_plans()
	plans.sort_custom(func(a: ShipDeckPlan, b: ShipDeckPlan) -> bool: return a.index < b.index)
	var heights := PackedFloat32Array()
	for i: int in plans.size():
		heights.append(deck_floor_y(i))
	Decks.configure(heights)
	LoadTimer.mark("Schiff: Pläne")
	var pending: Array[DeckLevel] = []
	for plan: ShipDeckPlan in plans:
		pending.append(_create_deck(plan))
	PowerGrid.reset(_start_power(pending))
	for i: int in pending.size():
		var deck: DeckLevel = pending[i]
		decks.append(deck)
		add_child(deck)
		if not deck.is_built:
			await deck.build_finished
			if not is_inside_tree():
				return
		build_progress = float(i + 1) / float(pending.size() + 1)
		LoadTimer.mark("Schiff: Deck %d" % (deck.deck_index + 1))
	_build_connectors()
	_find_spawns()
	_build_fade()
	_after_ship_built()
	LoadTimer.mark("Schiff: Verbinder")
	build_progress = 1.0
	is_built = true
	navigation_ready.emit()
	build_finished.emit()


func _exit_tree() -> void:
	super._exit_tree()
	for id: int in _shaft_zone_ids:
		StimulusBus.unregister_shaft_zone(id)
	_shaft_zone_ids.clear()
	Decks.reset()


func _process(_delta: float) -> void:
	if viewer == null or not is_instance_valid(viewer) or not is_built:
		return
	var index: int = Decks.index_at(viewer.global_position)
	if index != current_deck:
		show_deck(index)
	# P3-12: besuchte Räume für das Schiffsplan-Terminal.
	_visit_timer -= _delta
	if _visit_timer <= 0.0:
		_visit_timer = VISIT_INTERVAL
		RunState.mark_room_visited(room_at(viewer.global_position))


## Bodenhöhe (Welt-y) des Decks mit Index `index`.
func deck_floor_y(index: int) -> float:
	return float(reference_deck - index) * deck_spacing


## Hook: nach dem Bau aller Decks und Verbinder (Geräte der Sektionen, P3-05).
func _after_ship_built() -> void:
	pass


## Hook für den ShipGenerator: Pläne aller Decks.
func _make_plans() -> Array[ShipDeckPlan]:
	return deck_plans.duplicate()


func get_deck(index: int) -> DeckLevel:
	for d: DeckLevel in decks:
		if d.deck_index == index:
			return d
	return null


## Deck, auf dem der Weltpunkt liegt.
func deck_at(pos: Vector3) -> DeckLevel:
	return get_deck(Decks.index_at(pos))


# --- Sichtbarkeit -----------------------------------------------------------------

## Zeigt das Deck `index`: höhere Decks aus, tiefere ohne Licht, kurzer Schleier.
func show_deck(index: int) -> void:
	var first: bool = current_deck < 0
	current_deck = index
	for d: DeckLevel in decks:
		d.visible = d.deck_index >= index
		_set_deck_lights(d, d.deck_index == index or not dim_lower_decks)
	for s: Dictionary in stairs:
		(s["ramp"] as Node3D).visible = int(s["lower_deck"]) >= index
	for l: Ladder in ladders:
		l.visible = l.lower_deck >= index
	if not first and _fade != null and deck_fade_time > 0.0:
		_fade.color.a = FADE_ALPHA
		var tween: Tween = create_tween()
		tween.tween_property(_fade, ^"color:a", 0.0, deck_fade_time)
	deck_changed.emit(index)


## Licht eines Decks an/aus, ohne Sichtbarkeit oder Strom anzufassen (Cull-Maske 0 = beleuchtet nichts).
func _set_deck_lights(deck: DeckLevel, lit: bool) -> void:
	for node: Node in deck.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		if not light.has_meta(&"deck_cull_mask"):
			light.set_meta(&"deck_cull_mask", light.light_cull_mask)
		light.light_cull_mask = int(light.get_meta(&"deck_cull_mask")) if lit else 0


func is_deck_lit(index: int) -> bool:
	var d: DeckLevel = get_deck(index)
	if d == null:
		return false
	for node: Node in d.find_children("*", "Light3D", true, false):
		if (node as Light3D).light_cull_mask != 0:
			return true
	return false


func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DeckFade"
	layer.layer = 5
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


# --- Aufbau -----------------------------------------------------------------------

func _create_deck(plan: ShipDeckPlan) -> DeckLevel:
	var deck: DeckLevel = deck_template.instantiate() as DeckLevel
	deck.name = "Deck%d" % (plan.index + 1)
	deck.deck_index = plan.index
	deck.position = Vector3(0.0, deck_floor_y(plan.index), 0.0)
	deck.build_in_steps = build_in_steps
	deck.door_locks = plan.door_locks
	var slice_node: SliceLayout = deck.get_node(SLICE_LAYOUT_PATH) as SliceLayout
	deck.slice = slice_node
	slice_node.places = plan.places
	slice_node.docks = plan.docks
	slice_node.closures = plan.closures
	var modules: Array[RoomModule] = []
	for id: Variant in plan.modules:
		var m: RoomModule = (plan.modules[id] as PackedScene).instantiate() as RoomModule
		m.name = String(id)
		m.module_id = StringName(id)
		modules.append(m)
	modules.append_array(plan.built_modules)
	for m: RoomModule in modules:
		var id: StringName = m.module_id
		m.deck = plan.index
		m.link_id = StringName(plan.link_ids.get(id, plan.link_ids.get(String(id), m.link_id)))
		if plan.sections.has(id) or plan.sections.has(String(id)):
			m.section = StringName(plan.sections.get(id, plan.sections.get(String(id))))
		if plan.room_renames.has(id) or plan.room_renames.has(String(id)):
			_rename_rooms(m, plan.room_renames.get(id, plan.room_renames.get(String(id))) as Dictionary)
		slice_node.add_child(m)
	return deck


func _rename_rooms(m: RoomModule, renames: Dictionary) -> void:
	var rooms: Dictionary = {}
	for key: Variant in m.rooms:
		rooms[renames.get(key, key)] = m.rooms[key]
	m.rooms = rooms
	var factors: Dictionary = {}
	for key: Variant in m.noise_factors:
		factors[renames.get(key, key)] = m.noise_factors[key]
	m.noise_factors = factors


func _start_power(pending: Array[DeckLevel]) -> Dictionary:
	var state: Dictionary = {}
	for d: DeckLevel in pending:
		for m: RoomModule in (d.get_node(SLICE_LAYOUT_PATH) as SliceLayout).get_modules():
			if m.section != &"":
				state[m.section] = not unpowered_sections.has(m.section)
	return state


func _find_spawns() -> void:
	for d: DeckLevel in decks:
		if d.layout == null:
			continue
		var rows: String = "".join(d.layout.rows)
		if rows.contains(SPAWN_PLAYER):
			player_spawn = d.to_global(d.player_spawn)
		if rows.contains(SPAWN_ALIEN):
			alien_spawn = d.to_global(d.alien_spawn)


## Paart die Deck-Anschlüsse aller Module über ihre link_id und baut die Verbinder.
func _build_connectors() -> void:
	var groups: Dictionary = {}
	for d: DeckLevel in decks:
		for m: RoomModule in d.get_modules():
			for c: DeckConnector in m.get_connectors():
				var key: StringName = c.get_link_id()
				if not groups.has(key):
					groups[key] = []
				(groups[key] as Array).append(c)
	for key: Variant in groups:
		var list: Array = groups[key] as Array
		var first: DeckConnector = list[0] as DeckConnector
		match first.kind:
			DeckConnector.Kind.STAIRS:
				_build_stairs(StringName(key), _end_of(list, DeckConnector.End.LOWER), _end_of(list, DeckConnector.End.UPPER))
			DeckConnector.Kind.LADDER:
				_build_ladder(StringName(key), _end_of(list, DeckConnector.End.LOWER), _end_of(list, DeckConnector.End.UPPER))
			DeckConnector.Kind.ELEVATOR:
				_build_elevator(StringName(key), list)


func _end_of(list: Array, end: DeckConnector.End) -> DeckConnector:
	for c: Variant in list:
		if (c as DeckConnector).end == end:
			return c as DeckConnector
	return null


static func _deck_of(c: DeckConnector) -> int:
	return (c.get_parent() as RoomModule).deck


## Rampe vom Fuß (unteres Deck) bis zum Ende (oberes Deck), Seitenwände bis über die Wandkrone
## des oberen Decks (man kann nicht von der Rampe über die niedrigen Wände steigen) und ein
## NavigationLink3D von Podest zu Podest.
func _build_stairs(link: StringName, lower: DeckConnector, upper: DeckConnector) -> void:
	if lower == null or upper == null:
		push_error("Treppenhaus %s: unteres oder oberes Ende fehlt" % link)
		return
	var a: Vector3 = lower.global_position
	var b: Vector3 = upper.global_position
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var run: float = flat.length()
	var dir: Vector3 = flat / run
	var s: Vector3 = (b - a).normalized()
	var x: Vector3 = Vector3.UP.cross(dir).normalized()
	var y: Vector3 = s.cross(x).normalized()
	var width: float = lower.width
	var ramp := StaticBody3D.new()
	ramp.name = "Stairs_%s" % link
	ramp.collision_layer = WORLD_LAYER
	ramp.collision_mask = 0
	add_child(ramp)
	ramp.global_transform = Transform3D(Basis(x, y, s), (a + b) * 0.5 - y * ramp_thickness * 0.5)
	var size := Vector3(width, ramp_thickness, a.distance_to(b))
	_add_shape(ramp, size, Transform3D.IDENTITY)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = ramp_material if ramp_material != null else _material(&"corridor_floor_material", GrayboxMaterials.floor_plate())
	ramp.add_child(mesh)
	# Seitenwände (nur Kollision) entlang der Rampe.
	var guard_height: float = (b.y - a.y) + layout_wall_height()
	for side: float in [-1.0, 1.0]:
		var center: Vector3 = (a + b) * 0.5 + x * side * (width * 0.5 + GUARD_THICKNESS * 0.5)
		center.y = a.y + guard_height * 0.5
		var guard_xf := Transform3D(Basis(x, Vector3.UP, dir), center)
		_add_shape(ramp, Vector3(GUARD_THICKNESS, guard_height, run), ramp.global_transform.affine_inverse() * guard_xf)
	var nav := NavigationLink3D.new()
	nav.name = "StairsLink_%s" % link
	nav.bidirectional = true
	nav.navigation_layers = NAV_LAYER_WALK
	add_child(nav)
	var foot: Vector3 = a - dir * landing_offset
	var top: Vector3 = b + dir * landing_offset
	nav.start_position = nav.to_local(foot)
	nav.end_position = nav.to_local(top)
	_register_shaft(a, b, width)
	stairs.append({"link": link, "lower_deck": _deck_of(lower), "upper_deck": _deck_of(upper), "ramp": ramp,
		"foot": foot, "top": top, "nav": nav})


func _build_ladder(link: StringName, lower: DeckConnector, upper: DeckConnector) -> void:
	if lower == null or upper == null:
		push_error("Leiter %s: unteres oder oberes Ende fehlt" % link)
		return
	var ladder := Ladder.new()
	ladder.name = "Ladder_%s" % link
	add_child(ladder)
	ladder.setup(lower.global_position, upper.global_position, _deck_of(lower), _deck_of(upper), -lower.global_basis.z)
	ladders.append(ladder)
	var nav := NavigationLink3D.new()
	nav.name = "LadderLink_%s" % link
	nav.bidirectional = true
	nav.navigation_layers = NAV_LAYER_LADDER
	add_child(nav)
	nav.start_position = nav.to_local(lower.global_position)
	nav.end_position = nav.to_local(upper.global_position)


func _build_elevator(link: StringName, list: Array) -> void:
	var elevator := Elevator.new()
	elevator.name = "Elevator_%s" % link
	add_child(elevator)
	for c: Variant in list:
		var stop: DeckConnector = c as DeckConnector
		var module: RoomModule = stop.get_parent() as RoomModule
		elevator.add_stop(stop.global_position, module.deck, module.section, -stop.global_basis.z)
	elevators.append(elevator)
	for i: int in range(elevator.stops.size() - 1):
		var nav := NavigationLink3D.new()
		nav.name = "ElevatorLink_%s_%d" % [link, i]
		nav.bidirectional = true
		nav.navigation_layers = NAV_LAYER_ELEVATOR
		add_child(nav)
		nav.start_position = nav.to_local(elevator.stops[i]["position"] as Vector3)
		nav.end_position = nav.to_local(elevator.stops[i + 1]["position"] as Vector3)
	if elevator.stops.size() >= 2:
		var top_pos: Vector3 = elevator.stops[0]["position"] as Vector3
		var bottom_pos: Vector3 = elevator.stops[elevator.stops.size() - 1]["position"] as Vector3
		_register_shaft(bottom_pos, top_pos, 2.0)


## Schacht (leitet Schall zwischen Decks besser): Kasten um die Strecke a-b mit Breite `width`.
func _register_shaft(a: Vector3, b: Vector3, width: float) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3(width, 1.0, width)
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) + Vector3(width, layout_wall_height(), width)
	_shaft_zone_ids.append(StimulusBus.register_shaft_zone(AABB(lo, hi - lo)))


func _add_shape(body: StaticBody3D, size: Vector3, xf: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = xf
	body.add_child(shape)


func layout_wall_height() -> float:
	return decks[0].layout.wall_height if not decks.is_empty() and decks[0].layout != null else 2.6


# --- Abfragen in Weltkoordinaten (wie GrayboxLevel) ------------------------------

func room_at(pos: Vector3) -> String:
	var d: DeckLevel = deck_at(pos)
	return d.room_at(d.to_local(pos)) if d != null and d.layout != null else ""


func section_of(room_key: String) -> StringName:
	var d: DeckLevel = deck_of_room(room_key)
	return d.section_of(room_key) if d != null else &""


func get_floor_surface(pos: Vector3) -> FootstepSurface:
	var d: DeckLevel = deck_at(pos)
	return d.get_floor_surface(d.to_local(pos)) if d != null else null


func deck_of_room(room_key: String) -> DeckLevel:
	for d: DeckLevel in decks:
		if d.has_room(room_key):
			return d
	return null


func room_center(key: String) -> Vector3:
	var d: DeckLevel = deck_of_room(key)
	return d.to_global(d.room_center(key)) if d != null else Vector3.ZERO


func room_walk_point(key: String) -> Vector3:
	var d: DeckLevel = deck_of_room(key)
	return d.to_global(d.room_walk_point(key)) if d != null else Vector3.ZERO


func get_room_keys() -> Array[String]:
	var keys: Array[String] = []
	for d: DeckLevel in decks:
		keys.append_array(d.get_room_keys())
	return keys


func get_patrol_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for d: DeckLevel in decks:
		for p: Vector3 in d.get_patrol_points():
			points.append(d.to_global(p))
	return points


func get_shaft_center() -> Vector3:
	for d: DeckLevel in decks:
		if d.layout != null and d.layout.shaft_rect.has_area():
			return d.to_global(d.get_shaft_center())
	return Vector3.ZERO


func powered_room_lights(room_key: String) -> int:
	var d: DeckLevel = deck_of_room(room_key)
	return d.powered_room_lights(room_key) if d != null else 0


func get_locked_rooms() -> Array[String]:
	var out: Array[String] = []
	for d: DeckLevel in decks:
		out.append_array(d.get_locked_rooms())
	return out


## Alle Türen einer Sektion über alle Decks (P3-05: Abschottung, Debug-Anzeige).
func get_section_doors(section: StringName) -> Array[Door]:
	var out: Array[Door] = []
	for d: DeckLevel in decks:
		out.append_array(d.get_section_doors(section))
	return out


## true, solange ein Deck sein Navmesh neu backt.
func is_nav_rebaking() -> bool:
	for d: DeckLevel in decks:
		if d.is_nav_rebaking():
			return true
	return false


func get_emergency_lights() -> Array[Array]:
	var out: Array[Array] = []
	for d: DeckLevel in decks:
		out.append_array(d.get_emergency_lights())
	return out


func has_working_room_light(room_key: String) -> bool:
	var d: DeckLevel = deck_of_room(room_key)
	return d != null and d.has_working_room_light(room_key)
