class_name SliceLevel
extends GrayboxLevel
## Vertical-Slice-Karte (Phase 2): Medbay -> Korridor -> Engineering -> Korridor ->
## Kapseldeck, dazu ein Wartungsschacht. Das Layout kommt aus den Raum-Modulen
## (SliceLayout), Items und Dokumente werden mit dem Seed auf deren Spawnpunkte verteilt.

const ITEM_SPAWN_SALT: int = 211
const DOCUMENT_SPAWN_SALT: int = 307
const ITEM_HEIGHT: float = 0.0
const LOCKED_TAG: StringName = &"locked"
const DECAL_SALT: int = 509
## Höhe der Decal-Projektionsbox (Boden).
const DECAL_DEPTH: float = 0.6
const FLOOR_CELL: String = "."

@export var slice: SliceLayout
## Items, die verteilt werden (ein Eintrag = ein Exemplar). Quest-Items zuerst nennen.
@export var spawn_items: Array[ItemData] = []
@export var spawn_documents: Array[LoreDocument] = []
@export var document_scene: PackedScene
## Demo-Ausbau: Kit-Wandverkleidung, Möbel und Bodenkram (leer = Art-Pass-Optik).
@export var dressing: LevelDressing
## Raum-Baukasten (P3-01): Wände, Ecken, Bodenplatten, Rohre, Decals aus Kit-Teilen statt
## Kästen und Wandmodulen. Leer = bisherige Optik. Rein visuell (Kollision/Navmesh gleich).
@export var kit: KitLibrary

@export_group("Look (P2-02)")
## Eine ReflectionProbe pro Raum (wird nur einmal gerendert; auf „Niedrig" aus).
@export var reflection_probes: bool = true
@export var probe_height: float = 3.2
## Boden-Decals (Schmutz, Flecken). # ASSET: Platzhalter-Texturen in assets/decals/.
@export var decal_textures: Array[Texture2D] = []
@export var decals_per_room: int = 4
@export var decal_size_min: float = 0.8
@export var decal_size_max: float = 2.2

@export_group("Art pass")
## Palette der Art Direction auf Licht und Leuchtmaterialien anwenden (AP-01/AP-03).
@export var use_art_palette: bool = true
## Schotten bekommen dicke Rahmen, Sturz, Gefahrenstreifen und eine Status-Lampe (AP-08).
@export var bulkhead_frames: bool = true
@export var frame_post_width: float = 0.26
## So weit stehen Rahmen über die Wandflächen hinaus (Meter, je Seite).
@export var frame_protrusion: float = 0.06
@export var threshold_depth: float = 0.9
## Sektionscodes auf dem Boden (Label3D, flach, schabloniert).
@export var section_code_font_size: int = 150
@export var section_code_pixel_size: float = 0.009
@export var section_code_color: Color = Color(0.72, 0.71, 0.67, 0.55)
## Laufweg-Streifen in Korridoren.
@export var walkway_inset: float = 0.3
@export var walkway_width: float = 0.06
@export var walkway_color: Color = Color(0.56, 0.56, 0.53)

## Für Tests und Debug: Item-ID -> Liste der Positionen; Dokument-ID -> Position.
var item_positions: Dictionary = {}
var document_positions: Dictionary = {}


func _prepare_layout() -> void:
	layout = slice.compose()
	if use_art_palette:
		_apply_palette_settings()
	PowerGrid.reset(slice.get_start_power())


## Deko des Themes, dann der Demo-Ausbau (vor dem Navmesh-Bake, Möbel blockieren Wege).
func _build_decor() -> void:
	super._build_decor()
	if kit != null and theme != null:
		KitBuilder.build(self, kit)
	if dressing != null and theme != null:
		SliceDressing.build(self, dressing)


func _after_build() -> void:
	_build_reflection_probes()
	_build_decals()
	if _has_section_style():
		SliceArt.build(self)
	if use_art_palette:
		ArtPalette.current().changed.connect(_on_palette_changed)
	if not Net.is_authority():
		return   # Koop später: Clients bekommen die Verteilung vom Host.
	_distribute_items()
	_distribute_documents()


## Verteilt die Items mit einer Seed-RNG zufällig auf die Item-Spawnpunkte. Quest-Items
## landen nie hinter verschlossenen Türen (Spawnpunkt-Tag "locked"), sonst wäre der Run
## unlösbar (die Keycard im verschlossenen Büro).
func _distribute_items() -> void:
	var rng: RandomNumberGenerator = RunState.make_rng(ITEM_SPAWN_SALT)
	var points: Array[SpawnPoint] = slice.get_spawn_points(SpawnPoint.Kind.ITEM)
	_shuffle(points, rng)
	var ordered: Array[ItemData] = []
	for item: ItemData in spawn_items:
		if item.quest:
			ordered.append(item)
	for item: ItemData in spawn_items:
		if not item.quest:
			ordered.append(item)
	for i: int in ordered.size():
		var item: ItemData = ordered[i]
		var point: SpawnPoint = null
		for p: SpawnPoint in points:
			if not item.quest or p.tag != LOCKED_TAG:
				point = p
				break
		if point == null:
			push_warning("Kein Spawnpunkt mehr für %s" % item.id)
			continue
		points.erase(point)
		var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
		pickup.item = item
		pickup.interactable_id = StringName("item_%s_%d" % [item.id, i])
		add_child(pickup)
		pickup.global_position = Vector3(point.global_position.x, ITEM_HEIGHT, point.global_position.z)
		if not item_positions.has(item.id):
			var list: Array[Vector3] = []
			item_positions[item.id] = list
		(item_positions[item.id] as Array[Vector3]).append(pickup.global_position)


## Dokumente mit Tag landen auf passend markierten Punkten (Startcode im Büro), der Rest zufällig.
func _distribute_documents() -> void:
	var rng: RandomNumberGenerator = RunState.make_rng(DOCUMENT_SPAWN_SALT)
	var free: Array[SpawnPoint] = []
	var tagged: Array[SpawnPoint] = []
	for p: SpawnPoint in slice.get_spawn_points(SpawnPoint.Kind.DOCUMENT):
		if p.tag == &"":
			free.append(p)
		else:
			tagged.append(p)
	_shuffle(free, rng)
	for doc: LoreDocument in spawn_documents:
		var point: SpawnPoint = null
		if doc.spawn_tag != &"":
			for p: SpawnPoint in tagged:
				if p.tag == doc.spawn_tag:
					point = p
					tagged.erase(p)
					break
		elif not free.is_empty():
			point = free.pop_back()
		if point == null:
			push_warning("Kein Spawnpunkt für Dokument %s" % doc.id)
			continue
		var pickup: DocumentPickup = document_scene.instantiate() as DocumentPickup
		pickup.document = doc
		pickup.interactable_id = StringName("doc_%s" % doc.id)
		add_child(pickup)
		pickup.global_position = Vector3(point.global_position.x, 0.0, point.global_position.z)
		document_positions[doc.id] = pickup.global_position


func _shuffle(points: Array[SpawnPoint], rng: RandomNumberGenerator) -> void:
	for i: int in range(points.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: SpawnPoint = points[i]
		points[i] = points[j]
		points[j] = tmp


## Eine Reflection Probe pro Raum, Gruppe "reflection_probes" (EnvironmentController
## schaltet sie je nach Grafikstufe).
func _build_reflection_probes() -> void:
	if not reflection_probes:
		return
	for key: String in get_room_keys():
		var r: Rect2i = layout.rooms[key] as Rect2i
		var probe := ReflectionProbe.new()
		probe.name = "Probe_%s" % key
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.size = Vector3(r.size.x * layout.cell_size, probe_height, r.size.y * layout.cell_size)
		probe.box_projection = true
		probe.interior = true
		probe.add_to_group(&"reflection_probes")
		add_child(probe)
		probe.position = room_center(key) + Vector3.UP * probe_height * 0.5
		probe.visible = GameSettings.get_quality_preset().reflection_probes


## Boden-Decals mit Seed verteilt (gleicher Seed = gleiche Flecken).
func _build_decals() -> void:
	if decal_textures.is_empty():
		return
	var rng: RandomNumberGenerator = RunState.make_rng(DECAL_SALT)
	for key: String in get_room_keys():
		var r: Rect2i = layout.rooms[key] as Rect2i
		for i: int in decals_per_room:
			var cell := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
			if layout.get_cell(cell) != FLOOR_CELL:
				continue
			var decal := Decal.new()
			decal.texture_albedo = decal_textures[rng.randi() % decal_textures.size()]
			var s: float = rng.randf_range(decal_size_min, decal_size_max)
			decal.size = Vector3(s, DECAL_DEPTH, s)
			decal.cull_mask = 1
			add_child(decal)
			decal.position = cell_to_world(cell) + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5)) * layout.cell_size
			decal.rotation.y = rng.randf() * TAU


# --- Art pass (AP-01, AP-03, AP-05, AP-08) --------------------------------------

func _exit_tree() -> void:
	super._exit_tree()
	if ArtPalette.current().changed.is_connected(_on_palette_changed):
		ArtPalette.current().changed.disconnect(_on_palette_changed)


## Lichtfarben und -stärken aus der Palette, bevor das Level gebaut wird.
func _apply_palette_settings() -> void:
	var p: ArtPalette = ArtPalette.current()
	emergency_light_color = p.emergency
	emergency_light_energy = p.emergency_energy
	room_light_color = p.neutral_warm
	room_light_energy = p.neutral_warm_energy
	machine_glow_color = p.amber
	if theme != null and theme.machine_material != null:
		machine_material = theme.machine_material


## Palette geändert (Editor, Tests): alle Lampen und Leuchtflächen nachziehen.
func _on_palette_changed() -> void:
	var p: ArtPalette = ArtPalette.current()
	_apply_palette_settings()
	for entry: Array in get_emergency_lights():
		var light: OmniLight3D = entry[0] as OmniLight3D
		light.light_color = p.emergency
		if light is FlickerLight:
			(light as FlickerLight).set_base_energy(p.emergency_energy)
		else:
			light.light_energy = p.emergency_energy
		for child: Node in light.get_children():
			if child is GeometryInstance3D:
				(child as GeometryInstance3D).material_override = GrayboxMaterials.emissive(p.emergency, LAMP_GLOW)
	for key: Variant in _room_power_lights:
		for light: OmniLight3D in _room_power_lights[key]:
			light.light_color = p.neutral_warm
		for entry: Array in _room_power_glows.get(key, []):
			var m: StandardMaterial3D = entry[0] as StandardMaterial3D
			m.albedo_color = p.neutral_warm
			m.emission = p.neutral_warm
	for node: Node in get_tree().get_nodes_in_group(&"machine_strips"):
		if is_ancestor_of(node):
			(node as GeometryInstance3D).material_override = GrayboxMaterials.emissive(p.amber, MACHINE_GLOW)
	SliceArt.refresh_palette(self)


func _has_section_style() -> bool:
	return theme != null and not (theme.section_wall_materials.is_empty() and theme.room_wall_materials.is_empty())


## Böden: Kollision wie bisher (gleiche Rechtecke), Optik je Sektion/Raum (Baukasten-Varianten).
func _build_floors() -> void:
	if not _has_section_style():
		super._build_floors()
		return
	var rooms: Array[Rect2i] = _merge_cells(func(ch: String, c: Vector2i) -> bool: return _is_floor_char(ch) and ch != "v" and not _is_corridor(c))
	var corridors: Array[Rect2i] = _merge_cells(func(ch: String, c: Vector2i) -> bool: return _is_floor_char(ch) and ch != "v" and _is_corridor(c))
	var shaft: Array[Rect2i] = _merge_cells(func(ch: String, _c: Vector2i) -> bool: return ch == "v")
	for r: Rect2i in rooms:
		_add_box(r, -FLOOR_THICKNESS, 0.0, WORLD_LAYER, null, "Floor", false)
	for r: Rect2i in corridors:
		_add_box(r, -FLOOR_THICKNESS, 0.0, WORLD_LAYER, null, "CorridorFloor", false)
	for r: Rect2i in shaft:
		_add_box(r, -FLOOR_THICKNESS, 0.0, WORLD_LAYER, null, "ShaftFloor", false)
	var covered: Dictionary = KitBuilder.build_floors(self, kit) if kit != null else {}
	var by_cell: Dictionary = {}
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var c := Vector2i(x, y)
			if _is_floor_char(layout.get_cell(c)) and not covered.has(c):
				by_cell[c] = SliceArt.floor_material_at(self, c)
	for m: Material in _unique_values(by_cell):
		for r: Rect2i in _merge_cells(func(_ch: String, c: Vector2i) -> bool: return by_cell.get(c) == m):
			SliceArt.add_visual_box(self, r, -FLOOR_THICKNESS, 0.0, m, "FloorVisual", false)


## Wände: Kollision wie bisher (gleiche Rechtecke, gleiche Schalldämmung) mit einer
## ungeschnittenen, nur Schatten werfenden Kopie (kein Licht-Leck, AP-05); die sichtbaren
## Wände sind getrennte Meshes je Sektion, die der Cutaway schneidet.
func _build_walls() -> void:
	if not _has_section_style():
		super._build_walls()
		return
	for r: Rect2i in _merge_cells(func(ch: String, _c: Vector2i) -> bool: return ch == "#"):
		var body: StaticBody3D = _add_box(r, 0.0, layout.wall_height, WORLD_LAYERS, null, "Wall", false)
		SliceArt.add_shadow_proxy(body, Vector3(r.size.x * layout.cell_size, layout.wall_height, r.size.y * layout.cell_size))
	var by_cell: Dictionary = {}
	for y: int in layout.get_height():
		for x: int in layout.get_width():
			var c := Vector2i(x, y)
			if layout.get_cell(c) == "#":
				by_cell[c] = SliceArt.wall_material_at(self, c)
	for m: Material in _unique_values(by_cell):
		for r: Rect2i in _merge_cells(func(_ch: String, c: Vector2i) -> bool: return by_cell.get(c) == m):
			SliceArt.add_visual_box(self, r, 0.0, layout.wall_height, m, "WallVisual", true)


func _unique_values(dict: Dictionary) -> Array[Material]:
	var out: Array[Material] = []
	for v: Variant in dict.values():
		var m: Material = v as Material
		if m != null and not out.has(m):
			out.append(m)
	return out
