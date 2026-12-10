class_name Questionnaire
extends CanvasLayer
## Kurzer Fragebogen am Run-Ende (P2-16): Angst 1–5, Orientierung 1–5, Freitext.
## Liegt über dem Run-Ende-Bildschirm und sperrt dessen Tasten, bis abgeschickt oder
## übersprungen wurde. Per Controller bedienbar (Regler links/rechts, A bestätigt).

const DEFAULT_RATING: int = 3

## Fragebogen zeigen? Aus für öffentliche Builds; der Run wird dann ohne Antworten protokolliert.
@export var enabled: bool = false

## Von Main gesetzt (call down).
var playtest_log: PlaytestLog = null
var death_screen: DeathScreen = null

@onready var _fear: HSlider = %FearSlider
@onready var _fear_value: Label = %FearValue
@onready var _orientation: HSlider = %OrientationSlider
@onready var _orientation_value: Label = %OrientationValue
@onready var _comment: LineEdit = %CommentEdit
@onready var _submit: Button = %SubmitButton
@onready var _skip: Button = %SkipButton


func _ready() -> void:
	visible = false
	RunState.player_died.connect(func(_n: String, _t: float) -> void: _open.call_deferred())
	RunState.player_escaped.connect(func(_t: float) -> void: _open.call_deferred())
	_fear.value_changed.connect(func(v: float) -> void: _fear_value.text = str(int(v)))
	_orientation.value_changed.connect(func(v: float) -> void: _orientation_value.text = str(int(v)))
	_submit.pressed.connect(_finish.bind(true))
	_skip.pressed.connect(_finish.bind(false))


func _open() -> void:
	if playtest_log == null or not playtest_log.is_pending():
		return
	if not enabled:
		playtest_log.submit(PlaytestLog.NO_ANSWER, PlaytestLog.NO_ANSWER, "")
		return
	_fear.value = DEFAULT_RATING
	_orientation.value = DEFAULT_RATING
	_fear_value.text = str(DEFAULT_RATING)
	_orientation_value.text = str(DEFAULT_RATING)
	_comment.text = ""
	visible = true
	if death_screen != null:
		death_screen.blocked = true
	_fear.grab_focus()


## Antworten übernehmen (auch für Tests).
func answer(fear: int, orientation: int, comment: String) -> void:
	_fear.value = fear
	_orientation.value = orientation
	_comment.text = comment
	_finish(true)


func _finish(send: bool) -> void:
	if send:
		playtest_log.submit(int(_fear.value), int(_orientation.value), _comment.text)
	else:
		playtest_log.submit(PlaytestLog.NO_ANSWER, PlaytestLog.NO_ANSWER, "")
	visible = false
	if death_screen != null:
		death_screen.blocked = false
