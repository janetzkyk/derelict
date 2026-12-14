class_name KitLibrary
extends Resource
## Raum-Baukasten (P3-01): alle Kit-Teile und die Sektions-Varianten. Der KitBuilder setzt
## daraus aus der Textkarte Wände, Ecken, Wandenden, Bodenplatten, Bodenränder, Rohre und
## Kabelkanäle. Rein visuell: Kollision und Navmesh bleiben wie bei der prozeduralen Fassung.

@export var parts: Array[KitPart] = []
## Sektion (bzw. "corridor") -> KitStyle.
@export var styles: Dictionary = {}
@export var default_style: KitStyle
@export var decal_atlas: DecalAtlas
@export_group("Teile")
@export var corner_inner: StringName = &"corner_inner"
@export var corner_outer: StringName = &"corner_outer"
@export var wall_end: StringName = &"wall_end"
@export var bulkhead_frame: StringName = &"bulkhead_frame"
@export var pipe_straight: StringName = &"pipe_straight"
@export var pipe_bend: StringName = &"pipe_bend"
@export var pipe_valve: StringName = &"pipe_valve"
@export var cable_duct: StringName = &"cable_duct"
@export_group("Maße")
## Kürzester Wandlauf mit Verkleidung (Meter).
@export var min_run: float = 1.0
## Abstand der Verkleidung zur Wandfläche (gegen Flimmern).
@export var face_gap: float = 0.01
## Bodenplatten decken so viele Zellen je Kante ab (2 = 2-m-Raster der Art Direction).
@export var floor_plate_cells: int = 2
## Höhe der Rohrleitung über dem Boden (Meter).
@export var pipe_height: float = 2.15
## Abstand der Rohrleitung zur Wandfläche (Meter, Rohrmitte).
@export var pipe_offset: float = 0.12
## Jedes n-te Rohrstück bekommt ein Ventil.
@export var pipe_valve_every: int = 5
## Decals je Raum (höchstens).
@export var decals_per_room: int = 2
## Decal-Größe (Meter, längste Kante).
@export var decal_size: Vector2 = Vector2(0.8, 1.6)

var _by_id: Dictionary = {}


func get_part(part_id: StringName) -> KitPart:
	if _by_id.is_empty():
		for p: KitPart in parts:
			if p != null:
				_by_id[p.id] = p
	return _by_id.get(part_id) as KitPart


## Stil einer Sektion; Korridore unter "corridor".
func style_for(section: StringName) -> KitStyle:
	if styles.has(section):
		return styles[section] as KitStyle
	if styles.has(String(section)):
		return styles[String(section)] as KitStyle
	return default_style