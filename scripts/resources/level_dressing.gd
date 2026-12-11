class_name LevelDressing
extends Resource
## "Fertige" Optik der Slice-Karte (Demo): Wandverkleidung aus Kit-Modulen, Möblierung entlang
## der Wände und Bodenkram je Raum. Rein visuell bis auf die Möbel-Kollision, die vor dem
## Navmesh-Bake entsteht (der Lauscher läuft also um Möbel herum).
## Gebaut von SliceDressing (scenes/levels/slice/slice_dressing.gd).

@export_group("Wall modules")
## Sektion (PowerGrid-Sektion) oder Raumschlüssel -> Kit-Wandmodul. Raumschlüssel haben Vorrang.
## Korridore: Schlüssel "corridor".
@export var wall_modules: Dictionary = {}
## Grundfarbe je Sektion/Raum für den Paletten-Umbau (Alpha 0 = nach Materialname).
@export var wall_tints: Dictionary = {}
## Maße des Moduls im Kit: Länge entlang der Wand (lokal Z) und Höhe. Das Modul blickt nach
## lokal +X; seine Vorderkante (größtes X) steht so weit vor der Wandfläche (Meter, je Stil,
## sonst `default_protrusion`). Der Rest steckt in der 1 m dicken Wand.
@export var module_length: float = 4.0
@export var module_height: float = 3.03
@export var module_protrusion: Dictionary = {}
@export var default_protrusion: float = 0.25
## Kürzer als das wird ein Wandstück nicht verkleidet (Meter).
@export var min_run: float = 1.0
## Abstand der Verkleidung vor der Wandfläche (gegen Z-Fighting).
@export var face_gap: float = 0.01
## Säule an Innenecken (deckt die Stoßfugen der Module ab).
@export var corner_column: PropDefinition

@export_group("Props")
## Raumschlüssel -> PropDefinitions, die an freie Wandstücke gestellt werden (Rückseite an der
## Wand, Kollision für Spieler/Lauscher und Navmesh). Reihenfolge = Priorität.
@export var edge_props: Dictionary = {}
## Raumschlüssel -> flacher Bodenkram ohne Kollision (Kabel, Gitter, Markierungen).
@export var floor_clutter: Dictionary = {}
## Raumschlüssel -> Bodenmarkierungen vor Türen (Kit-Decals), ohne Kollision.
@export var door_decal: PropDefinition
## Mindestabstand (Zellen) von Türen, Spinden, Maschinen, Spawnpunkten und Lampenmarken.
@export var keep_clear: int = 1
@export var clutter_per_room: int = 4
