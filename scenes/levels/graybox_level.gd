class_name GrayboxLevel
extends Node3D
## Level der Phase 1: 6 Räume, 2 Korridore als Rundweg, ein Wartungsschacht nur für
## den Spieler, Türen und Spinde. Die Optik kommt aus einem LevelTheme (Sci-Fi Starter Kit,
## Free Blood VFX); ohne Theme bleibt es eine Graubox. Gameplay hängt nur am Layout.
## ANNAHME: Das Layout ist eine handgebaute Textkarte (LevelLayout-Resource in
## resources/levels/) und wird beim Laden zu Geometrie; das Navmesh wird danach gebacken.

signal navigation_ready
## Alle Bauschritte erledigt (bei build_in_steps erst nach mehreren Frames).
signal build_finished

const DOOR_SCENE: PackedScene = preload("res://scenes/interactables/door.tscn")
const LOCKER_SCENE: PackedScene = preload("res://scenes/interactables/hiding_spot.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/interactables/item_pickup.tscn")
## Welt (1) + SoundOcclusion (5).
const WORLD_LAYERS: int = 1 | (1 << 4)
const WORLD_LAYER: int = 1
## Tür = 2 Zellen breit.
const DOOR_CELLS: float = 2.0
const FLOOR_THICKNESS: float = 0.2
const CRATE_SIZE: Vector3 = Vector3(0.9, 1.0, 0.9)
## Der Spind sitzt so weit Richtung Wand verschoben, dass seine Rückseite die Wand berührt.
const LOCKER_WALL_OFFSET: float = 0.1
const LAMP_SIZE: Vector3 = Vector3(0.35, 0.08, 0.2)
const LAMP_OFFSET: Vector3 = Vector3(0.0, 0.15, 0.0)
const LAMP_GLOW: float = 3.0
const LIGHT_BELOW_CEILING: float = 0.3
const TEST_OBJECT_RADIUS: float = 0.3
const TEST_OBJECT_HEIGHT: float = 0.6
const TEST_OBJECT_COLOR: Color = Color(0.2, 0.9, 1.0)
const TEST_OBJECT_GLOW: float = 1.5
const NAV_FILTER_MARGIN: float = 10.0
const NAV_FILTER_BOTTOM: float = -1.0
## Gebacken wird bis knapp unter die Wandkrone (keine Navmesh-Inseln auf Wänden). Hindernisse
## müssen mit ihrer Oberseite darunter liegen: Geschnittene Kisten (früher 3 m Filter = 2 m Höhe,
## Maschinen 2,2 m) sind für den Bake hohl, das Navmesh lief mitten durch den Generator.
const NAV_FILTER_BELOW_WALL_TOP: float = 0.15
## Bodenmarkierungen und Blut liegen knapp über dem Boden (gegen Z-Fighting).
const SIGN_HEIGHT: float = 0.01
const BLOOD_HEIGHT: float = 0.015
## Salz für den Deko-Zufall: Deko folgt dem Seed, verbraucht aber nicht RunState.rng.
const DECOR_SEED_SALT: int = 7919
## Anteil gerichteter Blutspuren (Schleifspuren) an allen Blutflecken.
const BLOOD_DIRECTIONAL_SHARE: float = 0.4
const WORLD_ONLY_LAYER: int = 1
## Deko-Kollision: blockiert Spieler und Alien, aber nicht die Fußstrahlen der Spinnenbeine.
const DECOR_LAYER: int = 1 << 5
## Raumlicht: Leuchtstoffröhre unter der Decke.
const TUBE_SIZE: Vector3 = Vector3(1.4, 0.05, 0.22)
const TUBE_GLOW: float = 4.0
## Lichtschein unter einer Tür (Spalt) auf der Korridorseite.
const DOOR_GAP_HEIGHT: float = 0.035
const DOOR_GAP_WIDTH_FACTOR: float = 0.9
const DOOR_GAP_GLOW: float = 3.0
## So weit vor der Türebene sitzt das Streulicht auf der Korridorseite.
const DOOR_LEAK_OFFSET: float = 0.45
const DOOR_LEAK_HEIGHT: float = 0.35
## Startraum ist immer beleuchtet (Orientierung zu Beginn).
const START_ROOM: String = "ROOM_CRYO"
## Zustände des Raumlichts.
const LIGHT_DEAD: int = 0
const LIGHT_ON: int = 1
const LIGHT_FLICKER: int = 2
## Der Leuchtspalt ragt minimal aus dem Türblatt heraus (gegen Z-Fighting).
const DOOR_GAP_DEPTH_EXTRA: float = 0.02
## Maschinenblöcke ('M'): Höhe und Ebene (blockiert Weg und Sicht, nicht den Schall).
## Höher als der Navmesh-Filter (2 m), damit oben keine Insel gebacken wird.
const MACHINE_HEIGHT: float = 2.2
const MACHINE_COLOR: Color = Color(0.2, 0.22, 0.24)
const MACHINE_GLOW_COLOR: Color = Color(1.0, 0.55, 0.15)
const MACHINE_GLOW: float = 1.5
const MACHINE_STRIP_SIZE: float = 0.06
const MACHINE_STRIP_FRACTION: float = 0.7
const KEYCARD_ITEM: StringName = &"keycard"

@export var layout: LevelLayout
## Optik (Materialien, Deko). Leer = Graubox-Platzhalter.
@export var theme: LevelTheme
@export var bottle_data: ItemData
## Item, das 'K'-Türen öffnet.
@export var keycard_item: StringName = KEYCARD_ITEM
## Maschinenblöcke ('M'): Material und Farbe der Anzeigeleiste (leer = Graubox).
@export var machine_material: Material
@export var machine_glow_color: Color = MACHINE_GLOW_COLOR
@export_group("Emergency lights")
@export var emergency_light_color: Color = Color(1.0, 0.16, 0.1)
@export var emergency_light_energy: float = 2.6
@export var emergency_light_range: float = 8.0
@export var emergency_light_attenuation: float = 1.3
@export_group("Room lights")
## Kaltes Neonlicht in den Räumen; Korridore bleiben nur rot beleuchtet.
@export var room_light_color: Color = Color(0.72, 0.84, 1.0)
@export var room_light_energy: float = 3.2
@export var room_light_attenuation: float = 1.1
## Reichweite = größte Raumseite * Faktor.
@export var room_light_range_factor: float = 0.95
## Anteil defekter (dunkler) und flackernder Räume.
@export var room_dead_chance: float = 0.25
@export var room_flicker_chance: float = 0.6
## Räume, deren Licht nie ganz ausfällt (Startraum; Kapseldeck, damit man das Umleiten sieht).
@export var always_lit_rooms: PackedStringArray = PackedStringArray([START_ROOM])
## Licht, das unter einer Tür in den Korridor fällt.
@export var door_leak_energy: float = 1.4
@export var door_leak_range: float = 2.4
@export_group("Art pass (AP-03)")
## Schaltbare Lampen ohne Schatten (Art Direction 5.1). Graubox: alte Werte (mit Schatten).
@export var room_light_shadows: bool = true
@export var emergency_light_shadows: bool = true
## Strom schaltet zwischen Grundbeleuchtung und Notlicht: Rote Notlichter in Räumen mit
## funktionierender Raumlampe gehen aus, solange die Sektion Strom hat.
@export var emergency_only_without_power: bool = false
@export_group("Audio")
## Hall pro Raum (Area3D, Bus RoomReverb): Anteil wächst mit der Raumgröße.
@export var reverb_bus: StringName = &"RoomReverb"
@export var reverb_amount_min: float = 0.15
@export var reverb_amount_max: float = 0.55
## Raumfläche (m²), ab der der Hall maximal ist.
@export var reverb_full_area: float = 250.0
@export var reverb_height: float = 3.0
## Untergrund je Raum/Sektion/Schacht für Schrittgeräusche (leer = überall Metallboden).
@export var footstep_surfaces: FootstepSurfaceMap
@export_group("Maintenance shaft")
## Seitenplatten verengen den Schacht auf ~0,76 m: breit genug für den Spieler (r = 0,3),
## zu eng für das Alien (Kapsel r = 0,42, Navmesh-Radius 0,5).
@export var shaft_panel_thickness: float = 0.12
@export_group("Navigation")
@export var agent_radius: float = 0.5
@export var agent_height: float = 2.0
@export var agent_max_climb: float = 0.25
@export var nav_cell_size: float = 0.25
## Wie weit die vereinfachte Navmesh-Kante von der Voxelgrenze abweichen darf (in Zellen).
## Standard 1,3 schneidet an Möbelnischen bis 0,33 m zu nah an Hindernisse.
@export var nav_edge_max_error: float = 0.6

## Vor add_child setzen: Aufbau auf mehrere Frames verteilen (Ladebildschirm, SceneLoader).
## Aus = alles in _ready() wie bisher (Tests, Screenshots).
var build_in_steps: bool = false
## Fertig gebaut (danach kommt build_finished) und Anteil der erledigten Bauschritte.
var is_built: bool = false
var build_progress: float = 0.0
var player_spawn: Vector3 = Vector3.ZERO
var alien_spawn: Vector3 = Vector3.ZERO
var vision_test_object: Node3D = null
var shaft_cells: Array[Vector2i] = []
## Zellen, die Theme-Deko belegt (Wand-/Eckmöbel). Der Demo-Ausbau stellt dort
## nichts hin, sonst überlappen Möbel und lassen schmale Taschen, in die das Navmesh ragt.
var decor_cells: Dictionary = {}

var _decor_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Raumschlüssel -> Lichtzustand (LIGHT_DEAD / LIGHT_ON / LIGHT_FLICKER).
var _room_light_state: Dictionary = {}
## Raumschlüssel -> Zufallsindex der Lampe (gleiches Flackern für Tür-Streulicht).
var _room_light_seed: Dictionary = {}
## Raumschlüssel -> Lichter und Leuchtmaterialien, die vom Strom abhängen.
var _room_power_lights: Dictionary = {}
var _room_power_glows: Dictionary = {}
## Räume hinter verschlossenen Türen (Patrouille meidet sie, bis sie offen sind).
var _locked_rooms: Array[String] = []
## Lärmzonen (Rechteck in Weltkoordinaten -> Faktor), beim StimulusBus angemeldet.
var _noise_zone_ids: Array[int] = []
## Notlichter mit ihrem Raumschlüssel: [OmniLight3D, String].
var _emergency_lights: Array[Array] = []
var _rebake_pending: bool = false

@onready var nav_region: NavigationRegion3D = $NavigationRegion3D


func _ready() -> void:
	_decor_rng.seed = hash(RunState.run_seed + DECOR_SEED_SALT)
	# Reihenfolge wie bisher; jeder Schritt ist eine Zeile [Name für die Zeitmessung, Aufruf].
	var steps: Array[Array] = [
		["Level: Layout", _prepare_layout],
		["Level: Böden", _build_floors],
		["Level: Wände", _build_walls],
		["Level: Maschinen", _build_machines],
		["Level: Lichter", func() -> void:
			_build_shaft_panels()
			_build_room_lights()],
		["Level: Türen/Spinde/Items", _build_features],
		["Level: Deko + Ausbau", _build_decor],
		["Level: Navmesh-Bake", func() -> void:
			_register_noise_zones()
			_build_reverb_zones()
			_bake_navigation()],
		["Level: Probes/Art/Items", func() -> void:
			_apply_power_state()
			PowerGrid.power_changed.connect(_on_power_changed)
			_after_build()],
	]
	for i: int in steps.size():
		(steps[i][1] as Callable).call()
		LoadTimer.mark(steps[i][0] as String)
		build_progress = float(i + 1) / steps.size()
		# Hinter dem Ladebildschirm: ein Frame Pause je Schritt, damit er animiert bleibt.
		if build_in_steps and i < steps.size() - 1:
			await get_tree().process_frame
			if not is_inside_tree():
				return
	is_built = true
	build_finished.emit()


func _exit_tree() -> void:
	for id: int in _noise_zone_ids:
		StimulusBus.unregister_noise_zone(id)
	_noise_zone_ids.clear()


## Hook für abgeleitete Karten: Layout setzen und Strom-Startzustand melden (vor dem Bauen).
func _prepare_layout() -> void:
	PowerGrid.reset({})


## Hook für abgeleitete Karten: Items, Dokumente, Ziele verteilen (nach dem Bauen).
func _after_build() -> void:
	pass


## Schiffssektion des Raums (leer = keine).
func section_of(room_key: String) -> StringName:
	return layout.room_sections.get(room_key, &"") as StringName


func section_at(pos: Vector3) -> StringName:
	return section_of(room_at(pos))


## Untergrund an `pos` für Schrittgeräusche (null = Standard des Spielers).
func get_floor_surface(pos: Vector3) -> FootstepSurface:
	if footstep_surfaces == null or layout == null:
		return null
	var key: String = room_at(pos)
	var in_shaft: bool = layout.get_cell(world_to_cell(pos)) == "v"
	return footstep_surfaces.resolve(key, section_of(key), in_shaft)


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * layout.cell_size, 0.0, (cell.y + 0.5) * layout.cell_size)


func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / layout.cell_size), floori(pos.z / layout.cell_size))


## Übersetzungsschlüssel des Raums an `pos`, oder "" wenn keiner.
func room_at(pos: Vector3) -> String:
	var c: Vector2i = world_to_cell(pos)
	for key: String in layout.rooms:
		if (layout.rooms[key] as Rect2i).has_point(c):
			return key
	if layout.shaft_rect.has_point(c) and layout.get_cell(c) == "v":
		return "ROOM_SHAFT"
	return ""


func room_center(key: String) -> Vector3:
	var r: Rect2i = layout.rooms[key] as Rect2i
	return Vector3((r.position.x + r.size.x * 0.5) * layout.cell_size, 0.0, (r.position.y + r.size.y * 0.5) * layout.cell_size)


func get_room_keys() -> Array[String]:
	var keys: Array[String] = []
	for key: String in layout.rooms:
		keys.append(key)
	return keys


func get_patrol_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for key: String in layout.rooms:
		if not _locked_rooms.has(key):
			points.append(room_walk_point(key))
	return points


## Begehbarer Punkt nahe der Raummitte (die Mitte kann in einer Maschine liegen).
func room_walk_point(key: String) -> Vector3:
	var r: Rect2i = layout.rooms[key] as Rect2i
	var center := Vector2i(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)
	var best: Vector2i = center
	var best_d: int = 1 << 20
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if layout.get_cell(Vector2i(x, y)) != ".":
				continue
			var d: int = (x - center.x) * (x - center.x) + (y - center.y) * (y - center.y)
			if d < best_d:
				best_d = d
				best = Vector2i(x, y)
	return cell_to_world(best)


func get_shaft_center() -> Vector3:
	return cell_to_world(layout.shaft_center_cell)


## Maschinenblöcke als grobe Platzhalter mit glimmender Anzeige.
func _build_machines() -> void:
	# ASSET: Maschinenmodelle (Generatoren, Pumpen) ersetzen die Blöcke; Kollision bleibt.
	var body_material: Material = machine_material if machine_material != null else GrayboxMaterials.emissive(MACHINE_COLOR, 0.0)
	var models: Array[PropDefinition] = theme.machine_models if theme != null else ([] as Array[PropDefinition])
	for r: Rect2i in _merge_cells(func(ch: String, _c: Vector2i) -> bool: return ch == "M"):
		if not models.is_empty():
			# Eigenes Modell statt Kiste; die Kollision (Weg, Sicht) bleibt dieselbe Kiste.
			_add_box(r, 0.0, MACHINE_HEIGHT, WORLD_LAYER, null, "Machine", false)
			_place_machine_model(r, models)
			continue
		_add_box(r, 0.0, MACHINE_HEIGHT, WORLD_LAYER, body_material, "Machine")
		# Schmale Anzeigeleiste an der Vorderkante statt einer leuchtenden Fläche.
		var strip := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(r.size.x * layout.cell_size * MACHINE_STRIP_FRACTION, MACHINE_STRIP_SIZE, MACHINE_STRIP_SIZE)
		strip.mesh = mesh
		strip.material_override = GrayboxMaterials.emissive(machine_glow_color, MACHINE_GLOW)
		strip.add_to_group(&"machine_strips")
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)
		strip.position = Vector3((r.position.x + r.size.x * 0.5) * layout.cell_size, MACHINE_HEIGHT * 0.75,
			r.end.y * layout.cell_size + MACHINE_STRIP_SIZE * 0.5)


## Wählt das Maschinenmodell, dessen Grundfläche (ggf. um 90° gedreht) am besten zum Block
## passt, und streckt es auf Blockgröße. Das Modell wirft keinen eigenen Schatten (geschnittene
## Flächen hätten Löcher); eine unsichtbare Kiste in Blockgröße übernimmt das.
func _place_machine_model(r: Rect2i, models: Array[PropDefinition]) -> void:
	var cs: float = layout.cell_size
	var w: float = r.size.x * cs
	var d: float = r.size.y * cs
	var best: PropDefinition = null
	var best_error: float = INF
	var rotated: bool = false
	for def: PropDefinition in models:
		for rot: bool in [false, true]:
			var fx: float = def.size.z if rot else def.size.x
			var fz: float = def.size.x if rot else def.size.z
			var error: float = absf(log(fx / w)) + absf(log(fz / d))
			if error < best_error:
				best_error = error
				best = def
				rotated = rot
	var fitted: PropDefinition = best.duplicate() as PropDefinition
	fitted.keep_aspect = false
	fitted.size = Vector3(d if rotated else w, MACHINE_HEIGHT, w if rotated else d)
	var prop: Node3D = PropFitter.build(fitted)
	prop.name = "MachineModel"
	prop.add_to_group(&"machine_models")
	add_child(prop)
	var center := Vector3((r.position.x + r.size.x * 0.5) * cs, 0.0, (r.position.y + r.size.y * 0.5) * cs)
	prop.position = center
	if rotated:
		prop.rotation.y = PI * 0.5
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proxy := MeshInstance3D.new()
	proxy.name = "MachineShadow"
	var box := BoxMesh.new()
	box.size = Vector3(w, MACHINE_HEIGHT, d)
	proxy.mesh = box
	var proxy_material := StandardMaterial3D.new()
	proxy_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	proxy.material_override = proxy_material
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(proxy)
	proxy.position = center + Vector3(0.0, MACHINE_HEIGHT * 0.5, 0.0)


## Je Raum eine Hall-Zone: Geräusche darin bekommen Raumhall, große Hallen mehr.
func _build_reverb_zones() -> void:
	for key: String in get_room_keys():
		var r: Rect2i = layout.rooms[key] as Rect2i
		var area := Area3D.new()
		area.name = "Reverb_%s" % key
		area.monitoring = false
		area.collision_mask = 0
		area.reverb_bus_enabled = true
		area.reverb_bus_name = reverb_bus
		var size_m: float = r.size.x * r.size.y * layout.cell_size * layout.cell_size
		area.reverb_bus_amount = lerpf(reverb_amount_min, reverb_amount_max, clampf(size_m / reverb_full_area, 0.0, 1.0))
		area.reverb_bus_uniformity = 0.5
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(r.size.x * layout.cell_size, reverb_height, r.size.y * layout.cell_size)
		shape.shape = box
		area.add_child(shape)
		add_child(area)
		area.position = Vector3((r.position.x + r.size.x * 0.5) * layout.cell_size, reverb_height * 0.5, (r.position.y + r.size.y * 0.5) * layout.cell_size)


func _register_noise_zones() -> void:
	for key: Variant in layout.room_noise_factors:
		if not layout.rooms.has(key):
			continue
		var r: Rect2i = layout.rooms[key] as Rect2i
		var rect := Rect2(Vector2(r.position) * layout.cell_size + Vector2(global_position.x, global_position.z),
			Vector2(r.size) * layout.cell_size)
		_noise_zone_ids.append(StimulusBus.register_noise_zone(rect, float(layout.room_noise_factors[key])))


# --- Strom ---------------------------------------------------------------------

func _on_power_changed(_section: StringName, _powered: bool) -> void:
	_apply_power_state()


## Raumlicht, Leuchtröhren und Türspalt-Licht folgen dem Strom der Sektion.
func _apply_power_state() -> void:
	for key: Variant in _room_power_lights:
		var powered: bool = PowerGrid.is_powered(section_of(key as String))
		for light: OmniLight3D in _room_power_lights[key]:
			light.visible = powered
			light.process_mode = Node.PROCESS_MODE_INHERIT if powered else Node.PROCESS_MODE_DISABLED
			if powered:
				light.add_to_group(&"light_sources")
			else:
				light.remove_from_group(&"light_sources")
		for entry: Array in _room_power_glows.get(key, []):
			(entry[0] as StandardMaterial3D).emission_energy_multiplier = float(entry[1]) if powered else 0.0
	if emergency_only_without_power:
		for entry: Array in _emergency_lights:
			var light: OmniLight3D = entry[0] as OmniLight3D
			var room_key: String = entry[1] as String
			light.visible = not (has_working_room_light(room_key) and PowerGrid.is_powered(section_of(room_key)))
			if light.visible:
				light.add_to_group(&"light_sources")
			else:
				light.remove_from_group(&"light_sources")


## Hat der Raum eine Raumlampe, die nicht defekt ist?
func has_working_room_light(room_key: String) -> bool:
	return _room_light_state.has(room_key) and int(_room_light_state[room_key]) != LIGHT_DEAD


## Sichtbare (bestromte) Raumlichter eines Raums (P3-05, Tests).
func powered_room_lights(room_key: String) -> int:
	var n: int = 0
	for light: OmniLight3D in _room_power_lights.get(room_key, []):
		if light.visible:
			n += 1
	return n

## Notlichter mit Raumschlüssel (für Tests und die Palette).
func get_emergency_lights() -> Array[Array]:
	return _emergency_lights


func _track_power(key: String, light: OmniLight3D, glow: StandardMaterial3D) -> void:
	if not _room_power_lights.has(key):
		var lights: Array[OmniLight3D] = []
		_room_power_lights[key] = lights
		_room_power_glows[key] = []
	if light != null and light.visible:
		(_room_power_lights[key] as Array[OmniLight3D]).append(light)
	if glow != null:
		(_room_power_glows[key] as Array).append([glow, glow.emission_energy_multiplier])


## Rampenzellen ('S', Treppenhaus unten) und Deckenöffnungen ('o', Treppenhaus oben) haben keinen
## Boden: Die Rampe baut die Schiffskarte, über der Öffnung liegt nichts (P3-02).
func _is_floor_char(ch: String) -> bool:
	return ch != "#" and ch != " " and ch != "S" and ch != "o"


func _build_floors() -> void:
	var rooms: Array[Rect2i] = _merge_cells(func(ch: String, c: Vector2i) -> bool: return _is_floor_char(ch) and ch != "v" and not _is_corridor(c))
	var corridors: Array[Rect2i] = _merge_cells(func(ch: String, c: Vector2i) -> bool: return _is_floor_char(ch) and ch != "v" and _is_corridor(c))
	var shaft: Array[Rect2i] = _merge_cells(func(ch: String, _c: Vector2i) -> bool: return ch == "v")
	for r: Rect2i in rooms:
		_add_box(r, -FLOOR_THICKNESS, 0.0, WORLD_LAYER, _material(&"floor_material", GrayboxMaterials.floor_plate()), "Floor")
	for r: Rect2i in corridors:
		_add_box(r, -FLOOR_THICKNESS, 0.0, WORLD_LAYER, _material(&"corridor_floor_material", GrayboxMaterials.floor_plate()), "CorridorFloor")
	for r: Rect2i in shaft:
		_add_box(r, -FLOOR_THICKNESS, 0.0, WORLD_LAYER, _material(&"shaft_floor_material", GrayboxMaterials.shaft_floor()), "ShaftFloor")


func _build_walls() -> void:
	for r: Rect2i in _merge_cells(func(ch: String, _c: Vector2i) -> bool: return ch == "#"):
		_add_box(r, 0.0, layout.wall_height, WORLD_LAYERS, _wall_material(), "Wall")


## Material aus dem Theme oder der Graubox-Platzhalter.
func _material(property: StringName, fallback: Material) -> Material:
	if theme == null:
		return fallback
	var m: Material = theme.get(property) as Material
	return m if m != null else fallback


func _wall_material() -> Material:
	return _material(&"wall_material", GrayboxMaterials.wall())


## Gehört die Zelle zu einem Korridor (eigener Bodenbelag)? Türzellen zählen als Korridor.
func _is_corridor(c: Vector2i) -> bool:
	var key: String = ""
	for k: String in layout.rooms:
		if (layout.rooms[k] as Rect2i).has_point(c):
			key = k
	return key == "" or key.begins_with("ROOM_CORRIDOR")


func _build_shaft_panels() -> void:
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var cell_size: float = layout.cell_size
	var half_inset: float = cell_size * 0.5 - shaft_panel_thickness * 0.5
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var cell := Vector2i(x, y)
			if layout.get_cell(cell) != "v":
				continue
			shaft_cells.append(cell)
			for d: Vector2i in dirs:
				if layout.get_cell(cell + d) != "#":
					continue
				var size: Vector3
				var offset: Vector3
				if d.x != 0:
					size = Vector3(shaft_panel_thickness, layout.wall_height, cell_size)
					offset = Vector3(d.x * half_inset, 0.0, 0.0)
				else:
					size = Vector3(cell_size, layout.wall_height, shaft_panel_thickness)
					offset = Vector3(0.0, 0.0, d.y * half_inset)
				var center: Vector3 = cell_to_world(cell) + offset + Vector3(0.0, layout.wall_height * 0.5, 0.0)
				_add_static(center, size, WORLD_LAYERS, _wall_material(), "ShaftPanel")


func _build_features() -> void:
	var done_doors: Dictionary = {}
	var light_index: int = 0
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var cell := Vector2i(x, y)
			var ch: String = layout.get_cell(cell)
			var pos: Vector3 = cell_to_world(cell)
			match ch:
				"D", "K":
					if not done_doors.has(cell):
						_place_door(cell, done_doors)
				"L":
					_place_locker(cell)
				"c":
					_place_crate(pos)
				"E", "f":
					_place_light(pos, ch == "f", light_index)
					light_index += 1
				"P":
					player_spawn = pos
				"A":
					alien_spawn = pos
				"b":
					_place_pickup(pos)
				"T":
					_place_test_object(pos)


# --- Raumlicht ------------------------------------------------------------------

## Jeder Raum (nicht Korridor) bekommt eine Neonröhre: an, flackernd oder defekt.
func _build_room_lights() -> void:
	var index: int = 0
	for key: String in get_room_keys():
		if key.begins_with("ROOM_CORRIDOR"):
			continue
		var state: int = LIGHT_ON
		if not always_lit_rooms.has(key) and _decor_rng.randf() < room_dead_chance:
			state = LIGHT_DEAD
		elif _decor_rng.randf() < room_flicker_chance:
			state = LIGHT_FLICKER
		_room_light_state[key] = state
		_room_light_seed[key] = index
		index += 1
		var room: Rect2i = layout.rooms[key] as Rect2i
		var center := Vector3((room.position.x + room.size.x * 0.5) * layout.cell_size, layout.wall_height - LIGHT_BELOW_CEILING,
			(room.position.y + room.size.y * 0.5) * layout.cell_size)
		var range_m: float = maxf(room.size.x, room.size.y) * layout.cell_size * room_light_range_factor
		var light: OmniLight3D = _make_room_light(state, room_light_energy, range_m, int(_room_light_seed[key]), true)
		light.name = "RoomLight_%s" % key
		add_child(light)
		light.position = center
		var tube := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = TUBE_SIZE
		tube.mesh = mesh
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow: float = 0.0 if state == LIGHT_DEAD else TUBE_GLOW
		var tube_material: StandardMaterial3D = GrayboxMaterials.emissive(room_light_color, glow).duplicate() as StandardMaterial3D
		tube.material_override = tube_material
		light.add_child(tube)
		if light is FlickerLight:
			(light as FlickerLight).glow_material = tube_material
		if state != LIGHT_DEAD:
			_track_power(key, light, tube_material)


## Erzeugt ein Raumlicht (oder Streulicht); defekte Räume liefern ein ausgeschaltetes Licht.
func _make_room_light(state: int, energy: float, range_m: float, seed_index: int, shadows: bool) -> OmniLight3D:
	var light: OmniLight3D
	if state == LIGHT_FLICKER:
		var flicker := FlickerLight.new()
		flicker.configure_fluorescent()
		flicker.seed_offset = seed_index + FlickerLight.ROOM_SEED_BASE
		light = flicker
	else:
		light = OmniLight3D.new()
	light.light_color = room_light_color
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = room_light_attenuation
	light.shadow_enabled = shadows and room_light_shadows
	light.visible = state != LIGHT_DEAD
	if state != LIGHT_DEAD:
		light.add_to_group(&"light_sources")
	return light


## Licht aus einem beleuchteten Raum fällt unter der Tür in den Korridor: ein leuchtender
## Spalt und ein schwaches Streulicht, damit man vom Korridor aus sieht, wo Licht brennt.
func _add_door_leak(door: Door, horizontal: bool, cell: Vector2i) -> void:
	var normal: Vector2i = Vector2i.DOWN if horizontal else Vector2i.RIGHT
	for side: int in [-1, 1]:
		var room_key: String = room_at(cell_to_world(cell + normal * side))
		var corridor_key: String = room_at(cell_to_world(cell - normal * side))
		if not _room_light_state.has(room_key) or int(_room_light_state[room_key]) == LIGHT_DEAD:
			continue
		if not corridor_key.begins_with("ROOM_CORRIDOR"):
			continue
		var state: int = int(_room_light_state[room_key])
		var dir := Vector3(normal.x, 0.0, normal.y) * float(-side)   # zeigt in den Korridor
		var leak: OmniLight3D = _make_room_light(state, door_leak_energy, door_leak_range, int(_room_light_seed[room_key]), false)
		leak.name = "DoorLeak"
		add_child(leak)
		leak.global_position = door.global_position + dir * DOOR_LEAK_OFFSET + Vector3.UP * DOOR_LEAK_HEIGHT
		var gap := MeshInstance3D.new()
		gap.name = "DoorGap"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(door.width * DOOR_GAP_WIDTH_FACTOR, DOOR_GAP_HEIGHT, door.thickness + DOOR_GAP_DEPTH_EXTRA)
		gap.mesh = mesh
		gap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var gap_material: StandardMaterial3D = GrayboxMaterials.emissive(room_light_color, DOOR_GAP_GLOW).duplicate() as StandardMaterial3D
		gap.material_override = gap_material
		door.add_child(gap)
		gap.position = Vector3(0.0, DOOR_GAP_HEIGHT * 0.5, 0.0)
		if leak is FlickerLight:
			(leak as FlickerLight).glow_material = gap_material
		_track_power(room_key, leak, gap_material)


func _place_door(cell: Vector2i, done: Dictionary) -> void:
	var ch: String = layout.get_cell(cell)
	var horizontal: bool = layout.get_cell(cell + Vector2i.RIGHT) == ch
	var other: Vector2i = cell + (Vector2i.RIGHT if horizontal else Vector2i.DOWN)
	done[cell] = true
	done[other] = true
	var door: Door = DOOR_SCENE.instantiate() as Door
	door.width = layout.cell_size * DOOR_CELLS
	door.panel_material = _material(&"door_material", null)
	door.interactable_id = StringName("door_%d_%d" % [cell.x, cell.y])
	var normal: Vector2i = Vector2i.DOWN if horizontal else Vector2i.RIGHT
	var rooms_beside: Array[String] = []
	for side: int in [-1, 1]:
		var key: String = room_at(cell_to_world(cell + normal * side))
		if key != "":
			rooms_beside.append(key)
	# Türen gehören zur Sektion des Raums (nicht des Korridors), in den sie führen.
	for key: String in rooms_beside:
		if door.power_section == &"" or not key.begins_with("ROOM_CORRIDOR"):
			door.power_section = section_of(key)
	if ch == "K":
		# ANNAHME: Verschlossene Türen kann auch der Lauscher nicht öffnen. Die geschlossene
		# Platte liegt unter der Navigationsregion und wird als Hindernis gebacken.
		door.required_item = keycard_item
		door.unlocked.connect(_on_door_unlocked.bind(rooms_beside))
	door.set_meta(&"rooms_beside", rooms_beside)
	_configure_door(door, rooms_beside)
	if door.is_locked():
		for key: String in _rooms_locked_by(door):
			if not _locked_rooms.has(key):
				_locked_rooms.append(key)
		nav_region.add_child(door)
	else:
		add_child(door)
	door.position = (cell_to_world(cell) + cell_to_world(other)) * 0.5
	door.lock_changed.connect(_on_door_lock_changed.bind(door))
	if not horizontal:
		door.rotation.y = PI * 0.5
	_add_door_leak(door, horizontal, cell)


func _on_door_unlocked(rooms_beside: Array[String]) -> void:
	for key: String in rooms_beside:
		_locked_rooms.erase(key)
	request_nav_rebake()


## Sperre einer Tür geändert (P3-05): Die Tür muss unter der Navigationsregion liegen, damit
## ihre gesperrte Platte als Hindernis gebacken wird; dann neu backen (im Hintergrund).
func _on_door_lock_changed(door: Door) -> void:
	if door.get_parent() != nav_region:
		door.reparent(nav_region, true)
	for key: String in _rooms_locked_by(door):
		if door.is_locked() and not _locked_rooms.has(key):
			_locked_rooms.append(key)
		elif not door.is_locked():
			_locked_rooms.erase(key)
	if is_built:
		request_nav_rebake()


## Hook (P3-05): Sperre einer neu gebauten Tür setzen (Schiffsdecks aus dem Generator).
func _configure_door(_door: Door, _rooms_beside: Array[String]) -> void:
	pass


## Räume, die hinter einer gesperrten Tür liegen (keine Patrouillenziele, Tests überspringen sie).
func _rooms_locked_by(door: Door) -> Array[String]:
	var out: Array[String] = []
	var rooms: Array = door.get_meta(&"rooms_beside", []) as Array
	for key: Variant in rooms:
		if not String(key).begins_with("ROOM_CORRIDOR"):
			out.append(String(key))
	# Tür zwischen zwei Räumen (z. B. Büro hinter dem Behandlungsraum): gesperrt ist nur der
	# kleinere Raum dahinter, der größere bleibt über seine anderen Türen erreichbar.
	if out.size() == 2 and out.size() == rooms.size():
		var a: Rect2i = layout.rooms.get(out[0], Rect2i()) as Rect2i
		var b: Rect2i = layout.rooms.get(out[1], Rect2i()) as Rect2i
		var keep: String = out[0] if a.get_area() <= b.get_area() else out[1]
		out.clear()
		out.append(keep)
	return out


## Räume hinter gesperrten Türen (Keycard, verkeilt, verschweißt, abgeschottet).
func get_locked_rooms() -> Array[String]:
	return _locked_rooms.duplicate()


## Backt das Navmesh neu (gebündelt: mehrere Änderungen in einem Frame = ein Bake).
func request_nav_rebake() -> void:
	if _rebake_pending:
		return
	_rebake_pending = true
	_do_nav_rebake.call_deferred()


## true, solange ein Neu-Bake aussteht oder läuft.
func is_nav_rebaking() -> bool:
	return _rebake_pending or (nav_region != null and nav_region.is_baking())


func _do_nav_rebake() -> void:
	if nav_region.is_baking():
		await nav_region.bake_finished
	_rebake_pending = false
	nav_region.bake_navigation_mesh(true)


func _place_locker(cell: Vector2i) -> void:
	# Vorderseite zeigt von der angrenzenden Wand weg.
	var facing: Vector2i = Vector2i.DOWN
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if layout.get_cell(cell + d) == "#":
			facing = -d
			break
	var locker: HidingSpot = LOCKER_SCENE.instantiate() as HidingSpot
	locker.body_material = _material(&"locker_material", null)
	locker.interactable_id = StringName("locker_%d_%d" % [cell.x, cell.y])
	nav_region.add_child(locker)   # unter der Region, damit er als Hindernis gebacken wird
	locker.position = cell_to_world(cell) - Vector3(facing.x, 0.0, facing.y) * LOCKER_WALL_OFFSET
	locker.rotation.y = atan2(float(facing.x), float(facing.y))


func _place_pickup(pos: Vector3) -> void:
	var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	pickup.item = bottle_data
	add_child(pickup)
	pickup.position = pos


func _place_light(pos: Vector3, flicker: bool, index: int) -> void:
	var light: OmniLight3D = FlickerLight.new() if flicker else OmniLight3D.new()
	light.light_color = emergency_light_color
	light.light_energy = emergency_light_energy
	light.omni_range = emergency_light_range
	light.omni_attenuation = emergency_light_attenuation
	light.shadow_enabled = emergency_light_shadows
	light.add_to_group(&"light_sources")
	light.add_to_group(&"emergency_lights")
	_emergency_lights.append([light, room_at(pos)])
	if flicker:
		(light as FlickerLight).seed_offset = index
	add_child(light)
	light.position = pos + Vector3(0.0, layout.wall_height - LIGHT_BELOW_CEILING, 0.0)
	var lamp: Node3D
	if theme != null and theme.lamp != null:
		lamp = PropFitter.build(theme.lamp)
		_disable_shadows(lamp)
	else:
		var box := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = LAMP_SIZE
		box.mesh = mesh
		box.material_override = GrayboxMaterials.emissive(emergency_light_color, LAMP_GLOW)
		box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp = box
	light.add_child(lamp)
	lamp.position = LAMP_OFFSET


func _place_test_object(pos: Vector3) -> void:
	var obj := MeshInstance3D.new()
	obj.name = "VisionTestObject"
	var mesh := SphereMesh.new()
	mesh.radius = TEST_OBJECT_RADIUS
	mesh.height = TEST_OBJECT_HEIGHT
	obj.mesh = mesh
	obj.material_override = GrayboxMaterials.emissive(TEST_OBJECT_COLOR, TEST_OBJECT_GLOW)
	obj.add_to_group(&"hidden_outside_vision")
	add_child(obj)
	obj.position = pos + Vector3(0.0, TEST_OBJECT_HEIGHT, 0.0)
	vision_test_object = obj


func _add_box(r: Rect2i, y0: float, y1: float, layers: int, material: Material, node_name: String, with_mesh: bool = true) -> StaticBody3D:
	var cs: float = layout.cell_size
	var size := Vector3(r.size.x * cs, y1 - y0, r.size.y * cs)
	var center := Vector3((r.position.x + r.size.x * 0.5) * cs, (y0 + y1) * 0.5, (r.position.y + r.size.y * 0.5) * cs)
	return _add_static(center, size, layers, material, node_name, with_mesh)


func _place_crate(pos: Vector3) -> void:
	var with_mesh: bool = theme == null or theme.crate == null
	_add_static(pos + Vector3(0.0, CRATE_SIZE.y * 0.5, 0.0), CRATE_SIZE, WORLD_LAYER, GrayboxMaterials.crate(), "Crate", with_mesh)
	if not with_mesh:
		var prop: Node3D = PropFitter.build(theme.crate)
		add_child(prop)
		prop.position = pos
		prop.rotation.y = _decor_rng.randi_range(0, 3) * PI * 0.5


# --- Deko (nur Optik, kein Einfluss auf Navmesh oder Schall) ------------------

func _build_decor() -> void:
	if theme == null:
		return
	for key: String in theme.wall_props:
		if layout.rooms.has(key):
			_place_wall_props(layout.rooms[key] as Rect2i, theme.wall_props[key] as Array)
	for key: String in theme.wall_accents:
		if layout.rooms.has(key):
			_place_wall_accents(layout.rooms[key] as Rect2i, theme.wall_accents[key] as Array)
	for key: String in theme.corner_props:
		if layout.rooms.has(key):
			_place_corner_props(layout.rooms[key] as Rect2i, theme.corner_props[key] as Array)
	for key: String in theme.floor_signs:
		if layout.rooms.has(key):
			_place_floor_sign(layout.rooms[key] as Rect2i, theme.floor_signs[key] as PropDefinition)
	_place_blood()


## Stellt Deko an die Nordwand eines Raums (diese Wand zeigt zur Kamera und wird nie
## weggeschnitten). Nur über freien Bodenzellen, nicht vor Türen oder Spinden.
func _place_wall_props(room: Rect2i, defs: Array) -> void:
	var row: int = room.position.y
	var x: int = room.position.x
	var end_x: int = room.position.x + room.size.x
	for item: Variant in defs:
		var def: PropDefinition = item as PropDefinition
		if def == null or def.scene == null:
			continue
		var cells: int = maxi(1, ceili(def.size.x / layout.cell_size))
		var start: int = _find_wall_run(x, end_x, row, cells)
		if start < 0:
			return
		var prop: Node3D = PropFitter.build(def)
		add_child(prop)
		var center_x: float = (start + cells * 0.5) * layout.cell_size
		prop.position = Vector3(center_x, 0.0, row * layout.cell_size + def.size.z * 0.5)
		if def.collision_size != Vector3.ZERO:
			var body: StaticBody3D = _make_body(def.collision_size, DECOR_LAYER, null, "DecorBody")
			nav_region.add_child(body)   # im Navmesh-Bake (Quelle: Kinder der Region)
			body.position = Vector3(center_x, def.collision_size.y * 0.5, row * layout.cell_size + def.collision_size.z * 0.5)
		var depth: int = maxi(1, ceili(maxf(def.size.z, def.collision_size.z) / layout.cell_size))
		for i: int in cells:
			for k: int in depth:
				decor_cells[Vector2i(start + i, row + k)] = true
		x = start + cells + theme.wall_prop_spacing


## Wandschmuck hoch an der Nordwand: ohne Kollision, mit festem Abstand ab dem ersten freien Wandstück.
func _place_wall_accents(room: Rect2i, defs: Array) -> void:
	var row: int = room.position.y
	var x: int = room.position.x
	var end_x: int = room.position.x + room.size.x
	for item: Variant in defs:
		var def: PropDefinition = item as PropDefinition
		if def == null or def.scene == null:
			continue
		var cells: int = maxi(1, ceili(def.size.x / layout.cell_size))
		var start: int = -1
		for cx: int in range(x, end_x - cells + 1):
			var ok: bool = true
			for i: int in cells:
				if layout.get_cell(Vector2i(cx + i, row - 1)) != "#":
					ok = false
			if ok:
				start = cx
				break
		if start < 0:
			return
		var prop: Node3D = PropFitter.build(def)
		_disable_shadows(prop)
		add_child(prop)
		prop.position = Vector3((start + cells * 0.5) * layout.cell_size, def.height, row * layout.cell_size + def.size.z * 0.5)
		x = start + cells + theme.wall_prop_spacing


## Stellt Deko in freie Raumecken (Reihenfolge: NW, NO, SO, SW), nur wo zwei Wände zusammentreffen.
func _place_corner_props(room: Rect2i, defs: Array) -> void:
	var x0: int = room.position.x
	var y0: int = room.position.y
	var x1: int = room.end.x - 1
	var y1: int = room.end.y - 1
	# [Zelle, Richtung zur Wand in X, Richtung zur Wand in Z]
	var corners: Array = [[Vector2i(x0, y0), -1, -1], [Vector2i(x1, y0), 1, -1], [Vector2i(x1, y1), 1, 1], [Vector2i(x0, y1), -1, 1]]
	var index: int = 0
	for item: Variant in defs:
		var def: PropDefinition = item as PropDefinition
		if def == null or def.scene == null:
			continue
		while index < corners.size():
			var corner: Array = corners[index]
			index += 1
			var cell: Vector2i = corner[0] as Vector2i
			var dx: int = corner[1] as int
			var dz: int = corner[2] as int
			var free: bool = layout.get_cell(cell) == "." and layout.get_cell(cell + Vector2i(dx, 0)) == "#" \
				and layout.get_cell(cell + Vector2i(0, dz)) == "#"
			if not free:
				continue
			var half: float = layout.cell_size * 0.5
			var pos: Vector3 = cell_to_world(cell) + Vector3(dx * (half - def.size.x * 0.5), 0.0, dz * (half - def.size.z * 0.5))
			var prop: Node3D = PropFitter.build(def)
			add_child(prop)
			prop.position = pos
			prop.rotation.y = atan2(-dx, -dz) if def.rotation_degrees == Vector3.ZERO else 0.0
			if def.collision_size != Vector3.ZERO:
				var body: StaticBody3D = _make_body(def.collision_size, DECOR_LAYER, null, "DecorBody")
				nav_region.add_child(body)   # im Navmesh-Bake (Quelle: Kinder der Region)
				body.position = pos + Vector3(0.0, def.collision_size.y * 0.5, 0.0)
			decor_cells[cell] = true
			break


## Erste Spalte ab `from`, ab der `cells` Zellen an der Nordwand frei sind (oder -1).
func _find_wall_run(from: int, to: int, row: int, cells: int) -> int:
	var run: int = 0
	for x: int in range(from, to):
		var free: bool = layout.get_cell(Vector2i(x, row)) == "." and layout.get_cell(Vector2i(x, row - 1)) == "#" \
			and layout.get_cell(Vector2i(x, row + 1)) != "D" and layout.get_cell(Vector2i(x - 1, row)) != "D" \
			and layout.get_cell(Vector2i(x + 1, row)) != "D" \
			and layout.get_cell(Vector2i(x - 1, row)) != "L" and layout.get_cell(Vector2i(x + 1, row)) != "L"
		run = run + 1 if free else 0
		if run == cells:
			return x - cells + 1
	return -1


func _place_floor_sign(room: Rect2i, def: PropDefinition) -> void:
	if def == null or def.scene == null:
		return
	var prop: Node3D = PropFitter.build(def)
	_disable_shadows(prop)
	add_child(prop)
	var center: Vector3 = Vector3((room.position.x + room.size.x * 0.5) * layout.cell_size, SIGN_HEIGHT,
		(room.position.y + room.size.y * 0.5) * layout.cell_size)
	prop.position = center


## Verstreute Blutflecken und Schleifspuren (die Crew ist fort ...).
func _place_blood() -> void:
	if theme.blood_material == null:
		return
	var keys: Array[String] = get_room_keys()
	for i: int in theme.blood_spots:
		var room: Rect2i = layout.rooms[keys[_decor_rng.randi_range(0, keys.size() - 1)]] as Rect2i
		var cell := Vector2i(_decor_rng.randi_range(room.position.x, room.end.x - 1), _decor_rng.randi_range(room.position.y, room.end.y - 1))
		if layout.get_cell(cell) != ".":
			continue
		var directional: bool = theme.blood_directional_material != null and _decor_rng.randf() < BLOOD_DIRECTIONAL_SHARE
		var decal := MeshInstance3D.new()
		decal.name = "Blood"
		var plane := PlaneMesh.new()
		var size: float = _decor_rng.randf_range(theme.blood_size_min, theme.blood_size_max)
		plane.size = Vector2(size, size)
		decal.mesh = plane
		decal.material_override = theme.blood_directional_material if directional else theme.blood_material
		decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(decal)
		decal.position = cell_to_world(cell) + Vector3(0.0, BLOOD_HEIGHT, 0.0)
		decal.rotation.y = _decor_rng.randf_range(0.0, TAU)


func _disable_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_disable_shadows(child)


func _add_static(center: Vector3, size: Vector3, layers: int, material: Material, node_name: String, with_mesh: bool = true) -> StaticBody3D:
	var body: StaticBody3D = _make_body(size, layers, material if with_mesh else null, node_name)
	nav_region.add_child(body)
	body.position = center
	return body


func _make_body(size: Vector3, layers: int, material: Material, node_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = layers
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if material != null:
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh_instance.mesh = mesh
		mesh_instance.material_override = material
		body.add_child(mesh_instance)
	return body


## Fasst gleichartige Zellen (pred(zeichen, zelle)) gierig zu möglichst großen Rechtecken zusammen.
func _merge_cells(pred: Callable) -> Array[Rect2i]:
	var used: Dictionary = {}
	var rects: Array[Rect2i] = []
	var w_max: int = layout.get_width()
	var h_max: int = layout.get_height()
	for y: int in h_max:
		for x: int in w_max:
			if used.has(Vector2i(x, y)) or not bool(pred.call(layout.rows[y][x], Vector2i(x, y))):
				continue
			var w: int = 1
			while x + w < w_max and not used.has(Vector2i(x + w, y)) and bool(pred.call(layout.rows[y][x + w], Vector2i(x + w, y))):
				w += 1
			var h: int = 1
			var can_grow: bool = true
			while can_grow and y + h < h_max:
				for i: int in w:
					if used.has(Vector2i(x + i, y + h)) or not bool(pred.call(layout.rows[y + h][x + i], Vector2i(x + i, y + h))):
						can_grow = false
						break
				if can_grow:
					h += 1
			for yy: int in h:
				for xx: int in w:
					used[Vector2i(x + xx, y + yy)] = true
			rects.append(Rect2i(x, y, w, h))
	return rects


func _bake_navigation() -> void:
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Deko-Kollision blockiert das Alien, also muss sie auch ins Navmesh (sonst Pfade durch Möbel).
	nav.geometry_collision_mask = WORLD_LAYER | DECOR_LAYER
	nav.agent_radius = agent_radius
	nav.agent_height = agent_height
	nav.agent_max_climb = agent_max_climb
	nav.cell_size = nav_cell_size
	nav.cell_height = nav_cell_size
	nav.edge_max_error = nav_edge_max_error
	var w: float = layout.get_width() * layout.cell_size
	var h: float = layout.get_height() * layout.cell_size
	nav.filter_baking_aabb = AABB(Vector3(-NAV_FILTER_MARGIN, NAV_FILTER_BOTTOM, -NAV_FILTER_MARGIN),
		Vector3(w + 2.0 * NAV_FILTER_MARGIN, layout.wall_height - NAV_FILTER_BELOW_WALL_TOP - NAV_FILTER_BOTTOM, h + 2.0 * NAV_FILTER_MARGIN))
	nav_region.navigation_mesh = nav
	nav_region.bake_navigation_mesh(false)
	navigation_ready.emit()
