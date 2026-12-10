class_name SectionAmbience
extends Node
## Raum-Ambience pro Sektion (P2-12): wechselt mit Überblendung, wenn der Spieler die
## Sektion wechselt. Ohne eigenen Eintrag läuft default_stream.
# ASSET: eigene Loops pro Sektion (Medbay, Engineering, Kapseldeck) in section_streams eintragen.

@export var default_stream: AudioStream
## Sektion (StringName) -> AudioStream.
@export var section_streams: Dictionary = {}
## Sektion -> Lautstärke in dB (z. B. Engineering lauter).
@export var section_volume_db: Dictionary = {}
@export var volume_db: float = -21.0
@export var fade_time: float = 2.0
@export var check_interval: float = 0.5

var player: Player = null
var level: GrayboxLevel = null
var current_section: StringName = &"?"

var _timer: float = 0.0
var _active: AudioStreamPlayer = null
var _other: AudioStreamPlayer = null


func _ready() -> void:
	_active = _make_player()
	_other = _make_player()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or player == null or level == null:
		return
	_timer = check_interval
	var section: StringName = level.section_at(player.global_position)
	if section == &"" or section == current_section:
		return
	var stream: AudioStream = section_streams.get(section, default_stream) as AudioStream
	var target_db: float = float(section_volume_db.get(section, volume_db))
	current_section = section
	if _active.stream == stream and _active.playing:
		create_tween().tween_property(_active, "volume_db", target_db, fade_time)
		return
	var old: AudioStreamPlayer = _active
	_active = _other
	_other = old
	_active.stream = stream
	_active.volume_db = linear_to_db(0.001)
	_active.play(old.get_playback_position() if old.stream == stream else 0.0)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_active, "volume_db", target_db, fade_time)
	tween.tween_property(old, "volume_db", linear_to_db(0.001), fade_time)
	tween.chain().tween_callback(old.stop)


func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = GameSettings.BUS_AMBIENCE
	add_child(p)
	return p
