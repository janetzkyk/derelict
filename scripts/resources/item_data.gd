class_name ItemData
extends Resource
## Daten eines Items. Die Logik steckt in `use_script` (ein ItemLogic mit use(user: Player) -> void).

@export var id: StringName
## Übersetzungsschlüssel.
@export var display_name: String
@export var icon: Texture2D
@export var world_scene: PackedScene
## Weltmodell beim Aufheben-Objekt (Asset + Ausrichtung + Größe). Leer = Platzhalter-Zylinder.
@export var world_model: PropDefinition
@export var two_handed: bool = false
## Lautstärke beim Benutzen, 0.0 bis 1.0.
@export var use_noise: float = 0.0
## -1 = unbegrenzt
@export var max_charges: int = -1
## Logik in use(user: Player) -> void
@export var use_script: Script

# Ergänzte Felder:
@export var max_stack: int = 1
## Dauer der Wirkung in Sekunden (z. B. Radio-Lärm).
@export var effect_duration: float = 0.0
## Platzhalterfarbe für Weltmodell und HUD.
@export var color: Color = Color(0.6, 0.6, 0.6)
## Quest-Items (Sicherung, Werkzeug, Keycard) liegen in der Quest-Tasche, nicht in den Schnellslots.
@export var quest: bool = false
## Anwendung dauert so lange (Sekunden, z. B. Medkit). Bewegung bricht ab.
@export var use_time: float = 0.0
## Kurzbeschreibung (Übersetzungsschlüssel) für Hinweise im HUD.
@export var description: String = ""
@export_group("Gesundheit und Ausrüstung (P3-06)")
## Heilung beim Benutzen (Medkit). 0 = heilt nicht.
@export var heal_amount: float = 0.0
## Ausrüstungsplatz: &"body" = Anzug am Körper statt im Schnellslot. Leer = normales Item.
@export var equip_slot: StringName = &""
## Anzug: Tempo-Faktor (F4: 0,8 = 20 % langsamer), Atemreiz-Faktor (Vorschlag ×2), kein Sprint.
@export var speed_factor: float = 1.0
@export var breath_factor: float = 1.0
@export var blocks_sprint: bool = false
## Gefahren, gegen die der Anzug schützt (HazardData.kind, z. B. &"radiation", &"vacuum").
@export var protects_from: Array[StringName] = []
