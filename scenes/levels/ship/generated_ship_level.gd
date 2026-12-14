class_name GeneratedShipLevel
extends ShipLevel
## Schiffskarte aus dem ShipGenerator (P3-03, --map=ship): Pläne aller Decks aus RunState.run_seed.

const POWER_CONSOLE_SCENE: PackedScene = preload("res://scenes/interactables/power_console.tscn")
const ENGINEERING: StringName = &"engineering"
const LIFE_SUPPORT: StringName = &"life_support"
const REACTOR: StringName = &"reactor_core"
const HIDING_SPOT_SCENE: PackedScene = preload("res://scenes/interactables/hiding_spot.tscn")
const HIDING_DATA_DIR: String = "res://resources/hiding/"
const SHIP_MAP_TERMINAL_SCENE: PackedScene = preload("res://scenes/interactables/ship_map_terminal.tscn")
## P3-12: Gänge, in denen das Schiffsplan-Terminal eines Decks steht (in dieser Reihenfolge versucht).
const MAP_TERMINAL_ROOMS: PackedStringArray = ["ROOM_CORRIDOR_D%d_CROSS1", "ROOM_CORRIDOR_D%d_NORTH", "ROOM_CORRIDOR_D%d_SOUTH"]

@export var blueprint: ShipBlueprint
## P3-04: Regeln für Items, Dokumente, Fluchtweg-Teile und Schlüssel.
@export var distribution: DistributionRules
@export_group("Power devices (P3-05)")
## Abstand der Geräte von der Wand (halbe Tiefe), damit sie nicht in der Wand stecken.
@export var fuse_box_wall_offset: float = 0.1
@export var console_wall_offset: float = 0.32
@export var life_support_wall_offset: float = 0.3
@export_group("Ship map (P3-12)")
## Abstand des Schiffsplan-Terminals von der Wand (halbe Tiefe des Pults).
@export var map_terminal_wall_offset: float = 0.3
@export_group("Hiding spots (P3-08)")
## Abstand der Rückseite von der Wand (wie Spinde in der Graubox).
@export var hiding_wall_offset: float = 0.1
@export_group("Hazards (P3-06)")
@export var radiation: HazardData
@export var heat: HazardData
## Hitzefeld in Engineering vor einer Wand (Vorschlag 2,5 × 2,5 m).
@export var heat_zone_size: Vector2 = Vector2(2.5, 2.5)

## Ergebnis des Generators (Seed, Versuche, Hash; für Tests und Debug).
var generation: ShipGenerator.Result = null
## P3-04: Verteilung (Sektion je Inhalt) und die gesetzten Pickups.
var content: ContentDistributor.Plan = null
var content_nodes: Array[Node3D] = []
## P3-08: zusätzliche Verstecke (Bett, Kiste, Kryo-Röhre).
var hiding_nodes: Array[HidingSpot] = []


func _make_plans() -> Array[ShipDeckPlan]:
	var generator := ShipGenerator.new(blueprint)
	generation = generator.generate(RunState.run_seed)
	if not generation.is_valid():
		push_error("Schiffsgenerator: kein gültiges Schiff für Seed %d: %s" % [RunState.run_seed, "; ".join(generation.errors)])
	reference_deck = blueprint.start_deck
	for s: StringName in generation.unpowered:
		if not unpowered_sections.has(s):
			unpowered_sections.append(s)
	return generation.plans


## P3-05: je Sektion ein Sicherungskasten, in Engineering ein Verteilerpult je stromloser
## Sektion (falls die Modul-Szene keins hat), im Life Support das Abschott-Pult.
func _after_ship_built() -> void:
	if generation == null or not generation.is_valid():
		return
	var existing: Array[StringName] = []
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		if node is PowerConsole and is_ancestor_of(node):
			existing.append((node as PowerConsole).target_section)
	var sections: Array[StringName] = []
	for s: Dictionary in generation.sections:
		var id: StringName = s["id"] as StringName
		if not sections.has(id):
			sections.append(id)
	var fuse_sections: Array[StringName] = sections.duplicate()
	fuse_sections.append(ShipGenerator.ELEVATOR_SECTION)
	for id: StringName in fuse_sections:
		var box := SectionFuseBox.new()
		box.name = "FuseBox_%s" % id
		box.section = id
		box.interactable_id = StringName("fuse_%s" % id)
		_place_device(box, id, fuse_box_wall_offset, false)
	var consoles: Array[StringName] = []
	for id: StringName in generation.unpowered:
		if not existing.has(id) and id != ENGINEERING:
			consoles.append(id)
	if not consoles.is_empty():
		var spots: Array[Dictionary] = _section_spots(ENGINEERING, consoles.size(), 3)
		for i: int in mini(consoles.size(), spots.size()):
			var console: PowerConsole = POWER_CONSOLE_SCENE.instantiate() as PowerConsole
			console.name = "PowerConsole_%s" % consoles[i]
			console.target_section = consoles[i]
			console.own_section = ENGINEERING
			console.target_label = StringName("SECTION_" + String(consoles[i]).to_upper())
			console.interactable_id = StringName("power_%s" % consoles[i])
			_attach(console, spots[i], console_wall_offset, true)
	if sections.has(LIFE_SUPPORT):
		var ls := LifeSupportConsole.new()
		ls.name = "LifeSupportConsole"
		ls.interactable_id = &"life_support_console"
		ls.own_section = LIFE_SUPPORT
		for id: StringName in sections:
			if id != LIFE_SUPPORT:
				ls.targets.append(id)
		_place_device(ls, LIFE_SUPPORT, life_support_wall_offset, false)
	_build_map_terminals()
	_build_hiding_spots()
	_build_hazards()
	_distribute_content()


## P3-12: ein Schiffsplan-Terminal je Deck im Gang (zusätzlich zu dem auf der Brücke).
func _build_map_terminals() -> void:
	for d: DeckLevel in decks:
		var n: int = d.deck_index + 1
		for pattern: String in MAP_TERMINAL_ROOMS:
			var spots: Array[Transform3D] = d.find_wall_spots(pattern % n, 1, 2)
			if spots.is_empty():
				continue
			var terminal: ShipMapTerminal = SHIP_MAP_TERMINAL_SCENE.instantiate() as ShipMapTerminal
			terminal.name = "ShipMapTerminal_D%d" % n
			terminal.interactable_id = StringName("ship_map_d%d" % n)
			_attach(terminal, {"deck": d, "xf": spots[0]}, map_terminal_wall_offset, true)
			break


func _place_device(node: Node3D, section: StringName, wall_offset: float, blocks_nav: bool) -> void:
	var spots: Array[Dictionary] = _section_spots(section, 1, 2)
	if spots.is_empty():
		# Zu kleine Räume (Aufzugskabine): in den Gang des Startdecks.
		var d: DeckLevel = get_deck(blueprint.start_deck)
		for xf: Transform3D in d.find_wall_spots("ROOM_CORRIDOR_D%d_NORTH" % (blueprint.start_deck + 1), 1, 2):
			spots.append({"deck": d, "xf": xf})
	if spots.is_empty():
		push_warning("Kein Wandplatz für %s in %s" % [node.name, section])
		node.queue_free()
		return
	_attach(node, spots[0], wall_offset, blocks_nav)


## Freie Wandplätze in den Räumen einer Sektion (alle Decks): {deck, xf}.
func _section_spots(section: StringName, count: int, gap: int, depth: int = 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: DeckLevel in decks:
		var keys: Array[String] = d.get_room_keys()
		keys.sort()
		for key: String in keys:
			if d.section_of(key) != section:
				continue
			for xf: Transform3D in d.find_wall_spots(key, count - out.size(), gap, depth):
				out.append({"deck": d, "xf": xf})
			if out.size() >= count:
				return out
	return out


## Hängt ein Gerät ins Deck. locks_nav: unter die Navigationsregion und neu backen (Kollision).
func _attach(node: Node3D, spot: Dictionary, wall_offset: float, blocks_nav: bool) -> void:
	var d: DeckLevel = spot["deck"] as DeckLevel
	var xf: Transform3D = spot["xf"] as Transform3D
	d.reserve_wall_spot(xf, 0)
	xf.origin += xf.basis.z * wall_offset
	if blocks_nav:
		d.nav_region.add_child(node)
		d.request_nav_rebake()
	else:
		d.add_child(node)
	node.transform = xf


## P3-04: Inhalte planen (Seed aus RunState) und ins Schiff setzen. Nur der Host verteilt.
func _distribute_content() -> void:
	if distribution == null or not Net.is_authority():
		return
	content = ContentDistributor.plan(generation, distribution, RunState.run_seed)
	for e: String in content.errors:
		push_error("Verteilung: %s" % e)
	for e: String in ContentDistributor.check(generation, distribution, content):
		push_error("Soft-Lock: %s" % e)
	content_nodes = ContentDistributor.place(self, content, distribution, RunState.run_seed)


## P3-06: Strahlung im hinteren Reaktorraum (oder im ganzen Reaktor), Hitzefeld in Engineering.
func _build_hazards() -> void:
	if radiation != null:
		for d: DeckLevel in decks:
			var keys: Array[String] = d.get_room_keys()
			var room: String = ""
			for key: String in keys:
				if d.section_of(key) == REACTOR and (room == "" or key.ends_with("_AFT")):
					room = key
			if room == "" or _module_has_hazards(d, REACTOR):
				continue
			var r: Rect2i = d.layout.rooms[room] as Rect2i
			var zone := HazardZone.new()
			zone.name = "Radiation_%s" % room
			zone.data = radiation
			zone.size = Vector3((r.size.x - 2) * d.layout.cell_size, d.layout.wall_height, (r.size.y - 2) * d.layout.cell_size)
			d.add_child(zone)
			zone.position = d.cell_to_world(r.position) + Vector3((r.size.x - 1) * 0.5, 0.0, (r.size.y - 1) * 0.5) * d.layout.cell_size
			zone.position.y = 0.0
	if heat != null:
		var spots: Array[Dictionary] = _section_spots(&"engineering", 1, 2)
		if not spots.is_empty():
			var zone := HazardZone.new()
			zone.name = "Heat_engineering"
			zone.data = heat
			zone.size = Vector3(heat_zone_size.x, 2.6, heat_zone_size.y)
			var xf: Transform3D = spots[0]["xf"] as Transform3D
			xf.origin += xf.basis.z * (heat_zone_size.y * 0.5)
			(spots[0]["deck"] as DeckLevel).add_child(zone)
			zone.transform = xf


## P3-08: Verstecke der Sektionen (SectionDefinition.hiding_spots) an freie Wände, als Hindernis
## ins Navmesh gebacken. Breite Arten (Bett) belegen Nachbarzellen entlang der Wand.
func _build_hiding_spots() -> void:
	# Versteck-Punkte der Module (P3-09): Art aus dem Tag des Spawnpunkts.
	var module_sections: Dictionary = {}
	for d: DeckLevel in decks:
		for m: RoomModule in d.get_modules():
			for sp: SpawnPoint in m.get_spawn_points():
				if sp.kind != SpawnPoint.Kind.HIDING_SPOT:
					continue
				var hs_data: HidingSpotData = load(HIDING_DATA_DIR + String(sp.tag) + ".tres") as HidingSpotData
				if hs_data == null:
					push_warning("Unbekannte Versteckart %s in %s" % [sp.tag, m.module_id])
					continue
				var spot: HidingSpot = HIDING_SPOT_SCENE.instantiate() as HidingSpot
				spot.data = hs_data
				spot.name = "Hide_%s_m%d" % [m.section, hiding_nodes.size()]
				spot.interactable_id = StringName("hide_%s_m%d" % [m.section, hiding_nodes.size()])
				d.nav_region.add_child(spot)
				spot.global_transform = sp.global_transform
				_reserve_footprint(d, spot)
				hiding_nodes.append(spot)
				module_sections[m.section] = true
	if not module_sections.is_empty():
		for d: DeckLevel in decks:
			d.request_nav_rebake()
	# Zusätzliche Verstecke laut Sektion (nur, wo das Modul selbst keine Versteck-Punkte hat).
	for def: SectionDefinition in blueprint.sections:
		if def.hiding_spots.is_empty() or module_sections.has(def.id):
			continue
		var spots: Array[Dictionary] = []
		var depth: float = 0.0
		for hs: HidingSpotData in def.hiding_spots:
			depth = maxf(depth, hs.body_size.z)
		for cand: Dictionary in _section_spots(def.id, def.hiding_spots.size() * 4, 3, 3):
			if spots.size() < def.hiding_spots.size() and _front_clear(cand, depth):
				spots.append(cand)
		for i: int in mini(spots.size(), def.hiding_spots.size()):
			var hs_data: HidingSpotData = def.hiding_spots[i]
			var spot: HidingSpot = HIDING_SPOT_SCENE.instantiate() as HidingSpot
			spot.data = hs_data
			spot.name = "Hide_%s_%d" % [def.id, i]
			spot.interactable_id = StringName("hide_%s_%d" % [def.id, i])
			var d: DeckLevel = spots[i]["deck"] as DeckLevel
			_attach(spot, spots[i], hiding_wall_offset + hs_data.body_size.z * 0.5, true)
			d.reserve_wall_spot(spots[i]["xf"] as Transform3D, 1)
			hiding_nodes.append(spot)
		if spots.size() < def.hiding_spots.size():
			push_warning("Nur %d von %d Verstecken in %s" % [spots.size(), def.hiding_spots.size(), def.id])


## Steht vor dem Wandplatz etwas (Modul-Requisiten mit Kollision)? Prüft einen Quader vor der
## Vorderkante eines Verstecks der Tiefe depth über dem Boden.
func _front_clear(spot: Dictionary, depth: float) -> bool:
	var d: DeckLevel = spot["deck"] as DeckLevel
	var xf: Transform3D = d.global_transform * (spot["xf"] as Transform3D)
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.2, 1.2)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 1
	query.transform = Transform3D(xf.basis, xf.origin + xf.basis.z * (hiding_wall_offset + depth + 0.7) + Vector3.UP * 0.8)
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return false
	# Dekor ohne Kollision (Requisiten der Module) fehlt nur im Navmesh: Stand vor dem Versteck
	# muss auf dem bisherigen Navmesh liegen.
	var stand: Vector3 = xf.origin + xf.basis.z * (hiding_wall_offset + depth + HidingSpot.FRONT_CLEARANCE * 0.6)
	return _on_navmesh(d, stand)


## Liegt der Weltpunkt auf einem Polygon des (vor dem Platzieren gebackenen) Deck-Navmeshs?
## Direkt auf den Navmesh-Daten, weil die Navigationskarte hier noch nicht synchronisiert ist.
static func _on_navmesh(d: DeckLevel, world_pos: Vector3) -> bool:
	var nav: NavigationMesh = d.nav_region.navigation_mesh if d.nav_region != null else null
	if nav == null or nav.get_polygon_count() == 0:
		return true
	var p: Vector3 = d.nav_region.global_transform.affine_inverse() * world_pos
	var verts: PackedVector3Array = nav.get_vertices()
	for i: int in nav.get_polygon_count():
		var poly: PackedInt32Array = nav.get_polygon(i)
		if absf(verts[poly[0]].y - p.y) > 0.5:
			continue
		var pts := PackedVector2Array()
		for idx: int in poly:
			pts.append(Vector2(verts[idx].x, verts[idx].z))
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), pts):
			return true
	return false


## Zellen unter einem Versteck als belegt markieren (keine Items/Geräte darauf).
func _reserve_footprint(d: DeckLevel, spot: HidingSpot) -> void:
	var half: Vector3 = spot.body_size * 0.5 if spot.data == null else spot.data.body_size * 0.5
	for corner: Vector3 in [Vector3(-half.x, 0.0, -half.z), Vector3(half.x, 0.0, -half.z), Vector3(-half.x, 0.0, half.z), Vector3(half.x, 0.0, half.z), Vector3.ZERO]:
		var local: Vector3 = d.to_local(spot.global_transform * Vector3(corner.x * 0.9, 0.0, corner.z * 0.9))
		d.decor_cells[d.world_to_cell(local)] = true


## P3-10: Bringt das Modul der Sektion eigene Gefahrenzonen mit? Dann keine erzeugte Zone.
func _module_has_hazards(d: DeckLevel, section: StringName) -> bool:
	for m: RoomModule in d.get_modules():
		if m.section != section:
			continue
		for child: Node in m.get_children():
			if child is HazardZone:
				return true
	return false
