extends AudioStreamPlayer3D
## Brummen der Maschinenhalle (Platzhalter aus Sfx, läuft in Schleife).
# ASSET: echter Maschinen-Loop.


func _ready() -> void:
	stream = Sfx.machine_hum()
	play()
