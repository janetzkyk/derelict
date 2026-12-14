class_name PodConsole
extends EscapeTarget
## Startkonsole im Kapseldeck: zeigt den Zustand der Anlagen (nur mit Strom) und
## startet die Kapsel. Während des Countdowns zeigt sie die Restzeit groß an.

const REFRESH_INTERVAL: float = 0.25

@onready var _screen: Label3D = $Screen
@onready var _countdown: Label3D = $Countdown
@onready var _alarm: AudioStreamPlayer3D = $Alarm

var _refresh: float = 0.0


func _ready() -> void:
	_alarm.stream = Sfx.alarm()
	_countdown.visible = false


func _process(delta: float) -> void:
	super._process(delta)
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = REFRESH_INTERVAL
	if not PowerGrid.is_powered(power_section) or manager == null:
		_screen.text = tr(&"ESCAPE_NO_POWER")
		return
	# P3-12: Anlagenzustand statt Schrittliste (F5).
	_screen.text = manager.get_status_text()
	var counting: bool = manager.countdown_left >= 0.0 and not manager.completed
	_countdown.visible = counting
	if counting:
		_countdown.text = str(ceili(manager.countdown_left))
		if not _alarm.playing:
			_alarm.play()
	elif _alarm.playing:
		_alarm.stop()
