class_name LoreDocument
extends Resource
## Kurzes Dokument (höchstens 3-5 Sätze): Notiz, E-Mail, Tagebuch oder Audio-Log (P2-09).
## Gelesene Dokumente landen im Archiv (user://archive.cfg) und bleiben über Runs erhalten.

enum Type { STORY, ALIEN, ESCAPE, CREW }

@export var id: StringName
## Übersetzungsschlüssel.
@export var title: String
## Übersetzungsschlüssel.
@export_multiline var text: String
@export var type: Type = Type.STORY
## Nur für Alien-Dokumente: zu welchem Archetyp der Text gehört.
@export var alien_id: StringName = &""
## Optional: Audio-Log, läuft beim Lesen ab.
@export var audio: AudioStream

# Ergänzte Felder:
## Nur auf Spawnpunkte mit gleichem Tag verteilen (leer = beliebiger Dokument-Spawnpunkt).
@export var spawn_tag: StringName = &""
