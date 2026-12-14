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
@export_group("Sections (Art Direction 2.3)")
## Baukasten-Varianten: Wand- und Bodenmaterial je Sektion (PowerGrid-Sektion des Raums).
@export var section_wall_materials: Dictionary = {}
@export var section_floor_materials: Dictionary = {}
## Ausnahmen je Raumschlüssel (haben Vorrang vor der Sektion).
@export var room_wall_materials: Dictionary = {}
@export var room_floor_materials: Dictionary = {}
## Raumschlüssel -> Sektionscode, groß auf den Boden schabloniert (z. B. "MED-01").
@export var section_codes: Dictionary = {}
## Material der Schotten-Rahmen, Gefahrenstreifen und Lampenkörper.
@export var frame_material: Material
@export var hazard_material: Material
@export var machine_material: Material
## Eigene Maschinenmodelle für die 'M'-Blöcke; je Block wird das am besten passende auf die
## Blockgröße gestreckt (Kollision bleibt die Kiste). Leer = Kiste mit Anzeigeleiste.
@export var machine_models: Array[PropDefinition] = []
