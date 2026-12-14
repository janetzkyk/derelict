class_name FootstepSurface
extends Resource
## Untergrund für Schrittgeräusche (Fliesen, Bodenplatten, Riffelblech, Gitterrost …).
## Legt fest, welcher Klang aus der Klangbank (Sfx.BANK) beim Gehen/Sprinten bzw. beim
## Schleichen spielt und wie laut der Schritt für den Lauscher ist. Daten statt Code:
## liegt als .tres in resources/audio/footsteps/ und ist im Inspector tunebar.

## Kennung (für Tests, Debug und Playtest-Protokoll).
@export var id: StringName = &"panel"
## Klang beim Gehen und Sprinten (Schlüssel in Sfx.BANK).
@export var step_sound: StringName = &"step"
## Klang beim Schleichen (Schlüssel in Sfx.BANK).
@export var sneak_sound: StringName = &"step_soft"
## Zusätzliche Lautstärke des hörbaren Schritts (dB, zur Gangart-Lautstärke addiert).
@export_range(-12.0, 12.0, 0.5) var volume_offset_db: float = 0.0
## Grundtonhöhe des Untergrunds (die Varianten streuen zusätzlich um diesen Wert).
@export_range(0.5, 2.0, 0.01) var pitch_scale: float = 1.0
## Faktor auf die Reizstärke für den Lauscher (1,0 = wie die Gangart; Gitter klappert lauter).
@export_range(0.0, 3.0, 0.05) var noise_factor: float = 1.0
