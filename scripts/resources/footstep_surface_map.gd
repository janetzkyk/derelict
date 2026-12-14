class_name FootstepSurfaceMap
extends Resource
## Ordnet Räumen, Schiffssektionen und dem Wartungsschacht einen Untergrund zu.
## Vorrang: Schacht > Raum-Ausnahme > Sektion > Standard. Gehört zur Karte
## (GrayboxLevel.footstep_surfaces), der Spieler fragt die Karte pro Schritt.

## Untergrund überall dort, wo nichts anderes passt (Türen, Korridore ohne Eintrag).
@export var default_surface: FootstepSurface
## Untergrund der Schachtzellen ('v' in der Karte).
@export var shaft_surface: FootstepSurface
## Sektion (StringName, z. B. &"medbay") -> FootstepSurface.
@export var section_surfaces: Dictionary = {}
## Raumschlüssel (String, z. B. "ROOM_OFFICE") -> FootstepSurface, schlägt die Sektion.
@export var room_surfaces: Dictionary = {}


func resolve(room_key: String, section: StringName, in_shaft: bool) -> FootstepSurface:
	if in_shaft and shaft_surface != null:
		return shaft_surface
	if room_surfaces.has(room_key):
		return room_surfaces[room_key] as FootstepSurface
	if section_surfaces.has(section):
		return section_surfaces[section] as FootstepSurface
	return default_surface
