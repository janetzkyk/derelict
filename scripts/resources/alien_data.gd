class_name AlienData
extends Resource
## Daten eines Alien-Archetyps. Ein neues Alien ist vor allem eine neue .tres-Datei.

## z. B. &"listener"
@export var id: StringName
## Übersetzungsschlüssel, wird über tr() angezeigt.
@export var display_name: String
@export var patrol_speed: float = 2.0
@export var hunt_speed: float = 5.5
## 0 = blind
@export var sight_range: float = 12.0
@export var sight_angle_deg: float = 90.0
@export var needs_light_to_see: bool = true
## 0 = taub
@export var hearing_radius: float = 15.0
@export var hearing_sensitivity: float = 1.0
@export var can_use_vents: bool = false
@export var breaks_doors: bool = false
@export var attracted_by: Array[Stimulus.Type] = []
@export var repelled_by: Array[Stimulus.Type] = []
@export var search_duration: float = 20.0
@export var presence_sounds: Array[AudioStream] = []

# Ergänzte Felder:
## Kleinste wahrgenommene Stärke, auf die das Alien reagiert.
@export var hearing_threshold: float = 0.021
## So lange sucht das Alien im Zustand Investigate an der Reizquelle.
@export var investigate_duration: float = 10.0
## Tempo im Zustand Investigate.
@export var investigate_speed: float = 3.0
## Abstand, ab dem ein jagendes Alien den Spieler erwischt.
@export var catch_distance: float = 1.1
## Abstand, ab dem das Alien den Spieler auch außerhalb der Jagd erwischt (Berührung).
@export var touch_catch_distance: float = 0.9
## Beschleunigung in m/s²: Das Alien steht nicht sofort auf Höchsttempo, ein Sprint-Start
## verschafft dem Spieler einen kurzen Vorsprung.
@export var acceleration: float = 2.5
## So lange bleibt das Alien stehen, wenn es eine geschlossene Tür öffnet (Türen schließen hilft).
@export var door_open_pause: float = 0.5
## Nahsinn: In der Jagd spürt das Alien den Spieler bis zu diesem Abstand direkt (Atmen,
## Bewegung) und läuft auf ihn statt auf das letzte Geräusch zu. Ohne das blieb es stehen,
## sobald es die letzte Schrittposition erreicht hatte, knapp hinter dem Spieler.
@export var close_sense_distance: float = 3.0
## Sekunden zwischen den Pfad-Aktualisierungen des Nahsinns.
@export var close_sense_interval: float = 0.1
## Sekunden zwischen den Präsenz-Geräuschen (min/max).
@export var presence_interval_min: float = 2.0
@export var presence_interval_max: float = 4.0
## Wahrgenommene Stärke eines fremden Geräuschs, die das Alien aus der Jagd holt.
@export var distraction_threshold: float = 0.12
## Mindest-Lichtpegel am Spieler, um ihn zu sehen (falls needs_light_to_see).
@export var min_light_to_see: float = 0.3
## Farbe des Platzhalter-Modells.
@export var model_color: Color = Color(0.12, 0.1, 0.1)

@export_group("Jumpscare (P2-18)")
## Schreie beim Jumpscare; zufällig einer davon. Leer = prozeduraler Platzhalter.
## # ASSET: alien-eigener Schrei (liefert der Spieleautor).
@export var jumpscare_sounds: Array[AudioStream] = []
## Name des Attack-Clips im AnimationPlayer des Modells. Leer = Vorstoß per Code.
@export var jumpscare_animation: StringName = &""
@export var jumpscare_fov: float = 75.0
@export_group("Türen (P3-05)")
## Lärm beim Aufbrechen verkeilter/verschweißter Türen (breaks_doors).
@export var break_noise: float = 0.9
@export_group("Sinne (P3-08)")
## Riecht der Spieler (Geruchsspur kommt mit P3-20). Gehör und Sicht ergeben sich aus hearing_radius/sight_range.
@export var smells: bool = false


## Sinne des Aliens für Verstecke (HidingSpotData.effective_against).
func get_senses() -> Array[StringName]:
	var out: Array[StringName] = []
	if hearing_radius > 0.0:
		out.append(HidingSpotData.SENSE_HEARING)
	if sight_range > 0.0:
		out.append(HidingSpotData.SENSE_SIGHT)
	if smells:
		out.append(HidingSpotData.SENSE_SMELL)
	return out
