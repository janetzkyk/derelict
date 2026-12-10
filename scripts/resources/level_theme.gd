class_name LevelTheme
extends Resource
## Optik eines Levels: Materialien und Deko-Objekte (z. B. aus dem Sci-Fi Starter Kit).
## Das Gameplay (Kollision, Navmesh, Schalldämmung) hängt nur am LevelLayout, nicht am Theme.

@export_group("Materials")
@export var floor_material: Material
@export var corridor_floor_material: Material
@export var shaft_floor_material: Material
@export var wall_material: Material
@export var door_material: Material
@export var locker_material: Material
@export_group("Props")
## Ersetzt die Optik der Kisten ('c'); die Kollisionsbox bleibt.
@export var crate: PropDefinition
## Lampenkörper unter jedem Notlicht.
@export var lamp: PropDefinition
## Raumschlüssel -> Deko an der Nordwand (Kameraseite gegenüber, wird nie weggeschnitten).
@export var wall_props: Dictionary = {}
## Raumschlüssel -> Deko in den Raumecken (Säulen, Kokons); mit Kollision.
@export var corner_props: Dictionary = {}
## Raumschlüssel -> Wandschmuck ohne Kollision hoch an der Nordwand (Leuchtbänder, Lüftung).
@export var wall_accents: Dictionary = {}
## Raumschlüssel -> Bodenmarkierung (Schriftzug/Schild) in der Raummitte.
@export var floor_signs: Dictionary = {}
## Abstand zwischen Wand-Deko-Objekten (Zellen).
@export var wall_prop_spacing: int = 1
@export_group("Blood")
## Material für Blutflecken als flache Meshes (Vefects Free Blood VFX, Mesh-Shader).
@export var blood_material: Material
@export var blood_directional_material: Material
@export var blood_spots: int = 10
@export var blood_size_min: float = 0.8
@export var blood_size_max: float = 1.8
