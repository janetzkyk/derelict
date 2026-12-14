class_name EscapeStep
extends Resource
## Ein Schritt eines Fluchtwegs (P2-10). Schritte werden nur in Reihenfolge erfüllt.

enum Condition { HAS_ITEM, POWER_ON, INTERACT_WITH, HOLD_FOR_SECONDS, READ_DOCUMENT }

## Übersetzungsschlüssel.
@export var description: String
@export var condition: Condition
## Item-ID, Sektion (POWER_ON), Interactable-ID oder Dokument-ID.
@export var target_id: StringName
@export var noise_on_complete: float = 0.0

# Ergänzte Felder:
## Diese Items müssen bei INTERACT_WITH dabei sein (z. B. Sicherung und Werkzeug).
@export var required_items: Array[StringName] = []
## Diese Items werden beim Erfüllen verbraucht.
@export var consumed_items: Array[StringName] = []
## Interaktion muss so lange gehalten werden (0 = sofort).
@export var hold_seconds: float = 0.0
## Laute Schritte fragen vorher nach („Das wird laut. Fortfahren?").
@export var confirm_loud: bool = false
## HOLD_FOR_SECONDS: so lange überleben (Countdown).
@export var duration: float = 0.0
## P3-12: Bezeichnung auf Bildschirmen in der Welt (Statuszeile statt Schrittliste, F5).
## Leer = description.
@export var status_key: StringName = &""
