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

@export_group("Look (P2-02)")
## Eine ReflectionProbe pro Raum (wird nur einmal gerendert; auf „Niedrig" aus).
@export var reflection_probes: bool = true
@export var probe_height: float = 3.2
## Boden-Decals (Schmutz, Flecken). # ASSET: Platzhalter-Texturen in assets/decals/.
@export var decal_textures: Array[Texture2D] = []
@export var decals_per_room: int = 4
@export var decal_size_min: float = 0.8
@export var decal_size_max: float = 2.2

## Für Tests und Debug: Item-ID -> Liste der Positionen; Dokument-ID -> Position.
var item_positions: Dictionary = {}
var document_positions: Dictionary = {}


func _prepare_layout() -> void:
	layout = slice.compose()
	PowerGrid.reset(slice.get_start_power())


func _after_build() -> void:
	_build_reflection_probes()
	_build_decals()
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
