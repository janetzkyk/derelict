class_name HidingSpotData
extends Resource
## Versteckart (P3-08): Gestalt, Lärm beim Einsteigen, Atem und Wirksamkeit gegen die Sinne
## des Aliens. Ein Versteck ist gegen ein Alien wirksam, wenn es gegen ALLE Sinne des Aliens
## schützt (AlienData.get_senses()). Unwirksame Verstecke findet Search öfter.

enum Kind { LOCKER, BED, CRATE, CRYO }

const SENSE_HEARING: StringName = &"hearing"
const SENSE_SIGHT: StringName = &"sight"
const SENSE_SMELL: StringName = &"smell"

@export var kind: Kind = Kind.LOCKER
## Sinne, gegen die das Versteck schützt (&"hearing", &"sight", &"smell").
@export var effective_against: Array[StringName] = [SENSE_HEARING, SENSE_SIGHT]
## Lärm beim Ein-/Aussteigen (normal und schleichend) und Atemreiz drinnen.
@export var enter_noise: float = 0.12
@export var enter_noise_sneak: float = 0.04
@export var breath_noise: float = 0.02
## Hinweis-Texte (Übersetzungsschlüssel).
@export var prompt_key: StringName = &"PROMPT_HIDE"
@export var leave_prompt_key: StringName = &"PROMPT_LEAVE_HIDE"

@export_group("Gestalt")
## Außenmaße (Breite, Höhe, Tiefe); +Z ist die Vorderseite.
@export var body_size: Vector3 = Vector3(1.0, 2.1, 0.8)
## Türblatt bzw. Klappe (Breite, Höhe, Stärke). Bett: ohne Tür.
@export var door_size: Vector3 = Vector3(0.96, 2.0, 0.05)
## Glastür (Kryo-Röhre) statt Blech mit Schlitzen.
@export var glass_door: bool = false
@export var slit_count: int = 6
@export var slit_bottom: float = 1.36
## Bett: Höhe der Liegefläche (darunter liegt der Spieler).
@export var bed_height: float = 0.55
## Innenlicht (Farbe), z. B. kaltes Blau in der Kryo-Röhre.
@export var interior_light_color: Color = Color(0.55, 0.65, 0.75)

@export_group("Kamera")
## Augenhöhe der Ego-Ansicht (m über dem Boden) und Blickwinkel.
@export var eye_height: float = 1.62
@export var fov: float = 72.0
## Grund-Neigung des Blicks (Grad, negativ = nach unten).
@export var base_pitch: float = 0.0


## Schützt das Versteck gegen alle Sinne dieses Aliens?
func is_effective_against(senses: Array[StringName]) -> bool:
	for sense: StringName in senses:
		if not effective_against.has(sense):
			return false
	return true
