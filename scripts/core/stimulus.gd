class_name Stimulus
extends RefCounted
## Ein einzelner wahrnehmbarer Reiz (Geräusch, Licht, Wärme, Vibration),
## der über den StimulusBus verschickt wird.

enum Type { SOUND, LIGHT, HEAT, VIBRATION }

const MIN_STRENGTH: float = 0.0
const MAX_STRENGTH: float = 1.0
const UNEVALUATED: float = -1.0

var type: Type = Type.SOUND
var position: Vector3 = Vector3.ZERO
## 0.0 bis 1.0, vor dem Entfernungsabfall.
var strength: float = 0.0
## Verursacher, darf null sein.
var source: Node = null
# Ergänzte Felder (die Spezifikation erlaubt Ergänzungen):
## true, wenn der Spieler den Reiz ausgelöst hat (Schritte, Atem).
var from_player: bool = false
## Kurzer Debug-Name, z. B. "step_sprint".
var label: String = ""
var time_msec: int = 0
## Vom auswertenden Alien eingetragen (nur für die Debug-Ansicht).
var debug_perceived: float = UNEVALUATED
var debug_walls: int = -1
## Dämpfung durch Deckdecken beim auswertenden Alien (1,0 = selbes Deck; Debug-Ansicht).
var debug_deck_factor: float = 1.0


static func create(p_type: Type, p_position: Vector3, p_strength: float, p_source: Node = null,
		p_from_player: bool = false, p_label: String = "") -> Stimulus:
	var s := Stimulus.new()
	s.type = p_type
	s.position = p_position
	s.strength = clampf(p_strength, MIN_STRENGTH, MAX_STRENGTH)
	s.source = p_source
	s.from_player = p_from_player
	s.label = p_label
	return s


static func type_name(t: Type) -> String:
	return Type.keys()[t]
