class_name Sfx
extends RefCounted
## Klangbank des Spiels. Echte Aufnahmen (CC0, aufbereitet mit tools/audio_render.gd) liegen
## unter res://assets/audio/sfx/ und werden je Klang zu einem AudioStreamRandomizer mit
## mehreren Varianten und leichter Tonhöhen-/Lautstärke-Streuung gebündelt, damit sich
## wiederholte Schritte oder Klicks nicht maschinell anhören. Fehlt eine Datei, springt der
## alte synthetische Platzhalter ein (siehe _build(); Rauschen dort mit festem Seed, kein
## spielrelevanter Zufall). Alarm, Maschinenbrummen und Triebwerk bleiben synthetisch.

const SFX_DIR: String = "res://assets/audio/sfx/"
const SFX_EXT: String = ".wav"
const MIX_RATE: int = 22050
const SFX_BUS: StringName = &"SFX"
const SAMPLE_MAX: float = 32767.0
const BYTES_PER_SAMPLE: int = 2
## Klang -> Dateien (ohne Endung), Tonhöhen-Streuung (Faktor) und Lautstärke-Streuung (dB).
const BANK: Dictionary = {
	&"step": {"files": ["player_step_metal_01", "player_step_metal_02", "player_step_metal_03",
		"player_step_metal_04", "player_step_metal_05", "player_step_metal_06", "player_step_metal_07",
		"player_step_metal_08", "player_step_metal_09", "player_step_metal_10", "player_step_metal_11",
		"player_step_metal_12"], "pitch": 1.06, "db": 1.5},
	&"step_soft": {"files": ["player_step_soft_01", "player_step_soft_02", "player_step_soft_03",
		"player_step_soft_04"], "pitch": 1.05, "db": 1.0},
	# Untergründe (abgeleitet aus den Metall-/Soft-Aufnahmen, tools/footstep_render.py).
	&"step_tile": {"files": ["player_step_tile_01", "player_step_tile_02", "player_step_tile_03",
		"player_step_tile_04", "player_step_tile_05", "player_step_tile_06"], "pitch": 1.06, "db": 1.5},
	&"step_tile_soft": {"files": ["player_step_tile_soft_01", "player_step_tile_soft_02",
		"player_step_tile_soft_03", "player_step_tile_soft_04"], "pitch": 1.05, "db": 1.0},
	&"step_plate": {"files": ["player_step_plate_01", "player_step_plate_02", "player_step_plate_03",
		"player_step_plate_04", "player_step_plate_05", "player_step_plate_06"], "pitch": 1.05, "db": 1.5},
	&"step_plate_soft": {"files": ["player_step_plate_soft_01", "player_step_plate_soft_02",
		"player_step_plate_soft_03", "player_step_plate_soft_04"], "pitch": 1.05, "db": 1.0},
	&"step_grate": {"files": ["player_step_grate_01", "player_step_grate_02", "player_step_grate_03",
		"player_step_grate_04", "player_step_grate_05", "player_step_grate_06"], "pitch": 1.07, "db": 1.5},
	&"step_grate_soft": {"files": ["player_step_grate_soft_01", "player_step_grate_soft_02",
		"player_step_grate_soft_03", "player_step_grate_soft_04"], "pitch": 1.06, "db": 1.0},
	&"flashlight": {"files": ["player_flashlight_click"], "pitch": 1.04, "db": 0.5},
	&"throw": {"files": ["player_throw_whoosh"], "pitch": 1.08, "db": 1.0},
	&"locker": {"files": ["locker_open"], "pitch": 1.03, "db": 0.5},
	&"locker_close": {"files": ["locker_close"], "pitch": 1.03, "db": 0.5},
	&"shatter": {"files": ["bottle_shatter_01", "bottle_shatter_02", "bottle_shatter_03"], "pitch": 1.05, "db": 1.0},
	&"static": {"files": ["radio_static_loop"], "pitch": 1.0, "db": 0.0},
	&"door": {"files": ["door_slide"], "pitch": 1.04, "db": 0.5},
	&"power_up": {"files": ["power_up"], "pitch": 1.0, "db": 0.0},
	&"click": {"files": ["listener_click_01", "listener_click_02", "listener_click_03"], "pitch": 1.06, "db": 1.0},
	&"thump": {"files": ["listener_step_01", "listener_step_02", "listener_step_03", "listener_step_04"],
		"pitch": 1.08, "db": 1.5},
	&"growl": {"files": ["listener_growl_01", "listener_growl_02", "listener_growl_03"], "pitch": 1.05, "db": 1.0},
	&"hunt_scream": {"files": ["listener_hunt_scream"], "pitch": 1.04, "db": 0.5},
	&"scream": {"files": ["listener_jumpscare_01", "listener_jumpscare_02"], "pitch": 1.03, "db": 0.0},
}
## Ersatz aus den synthetischen Rezepten, falls die Dateien eines Klangs fehlen.
const FALLBACK: Dictionary = {
	&"step_soft": &"step", &"flashlight": &"click", &"throw": &"door", &"locker_close": &"locker",
	&"growl": &"thump", &"hunt_scream": &"scream",
	&"step_tile_soft": &"step_tile", &"step_plate_soft": &"step_plate", &"step_grate_soft": &"step_grate",
}
## Dauer der synthetischen Klänge in Sekunden.
const CLICK_LENGTH: float = 0.012
const CLICK_GAP: float = 0.05
const CLICK_COUNT: int = 3
const THUMP_LENGTH: float = 0.18
const STEP_LENGTH: float = 0.07
## Synthetische Untergrund-Schritte (Rückfall): Länge, Resonanzen (Hz) und Abklingraten.
const STEP_TILE_LENGTH: float = 0.06
const STEP_TILE_RING_HZ: float = 2650.0
const STEP_PLATE_LENGTH: float = 0.25
const STEP_PLATE_MODES_HZ: Array[float] = [212.0, 468.0, 731.0, 1186.0]
const STEP_GRATE_LENGTH: float = 0.28
const STEP_GRATE_RATTLES: int = 4
const STEP_GRATE_RATTLE_GAP: float = 0.025
const STEP_GRATE_BODY_HZ: float = 112.0
const STATIC_LENGTH: float = 1.0
const SHATTER_LENGTH: float = 0.5
const DOOR_LENGTH: float = 0.45
const LOCKER_LENGTH: float = 0.25
const POWER_UP_LENGTH: float = 2.5
const ALARM_LENGTH: float = 1.0
const HUM_LENGTH: float = 2.0
const SCREAM_LENGTH: float = 1.1
const LAUNCH_LENGTH: float = 3.5
## Diese synthetischen Klänge laufen in Schleife.
const LOOPED: Array[StringName] = [&"static", &"alarm", &"hum"]
## Einstellungen für one-shot-Sounds in der Welt.
const ONE_SHOT_UNIT_SIZE: float = 6.0
const ONE_SHOT_MAX_DISTANCE: float = 40.0

static var _cache: Dictionary = {}


## Echoortungs-Klicken des Lauschers.
static func click() -> AudioStream:
	return _sound(&"click")


## Schwerer, nasser Schritt des Lauschers.
static func thump() -> AudioStream:
	return _sound(&"thump")


## Spielerschritt auf Metall-Bodenplatten (Gehen/Sprinten). Untergründe: get_sound().
static func step() -> AudioStream:
	return _sound(&"step")


## Leiser Spielerschritt (Schleichen).
static func step_soft() -> AudioStream:
	return _sound(&"step_soft")


## Beliebiger Klang der Bank per Name (z. B. aus FootstepSurface.step_sound).
static func get_sound(sound_name: StringName) -> AudioStream:
	return _sound(sound_name)


static func flashlight_click() -> AudioStream:
	return _sound(&"flashlight")


static func throw_whoosh() -> AudioStream:
	return _sound(&"throw")


static func radio_static() -> AudioStream:
	return _sound(&"static")


static func shatter() -> AudioStream:
	return _sound(&"shatter")


static func door() -> AudioStream:
	return _sound(&"door")


## Spindtür auf.
static func locker() -> AudioStream:
	return _sound(&"locker")


## Spindtür zu.
static func locker_close() -> AudioStream:
	return _sound(&"locker_close")


static func power_up() -> AudioStream:
	return _sound(&"power_up")


## Knurren des Lauschers (Untersuchen/Suchen).
static func growl() -> AudioStream:
	return _sound(&"growl")


## Schrei des Lauschers beim Wechsel in die Jagd.
static func hunt_scream() -> AudioStream:
	return _sound(&"hunt_scream")


static func alarm() -> AudioStream:
	return _sound(&"alarm")


static func machine_hum() -> AudioStream:
	return _sound(&"hum")


## Jumpscare-Schrei.
static func scream() -> AudioStream:
	return _sound(&"scream")


static func launch() -> AudioStream:
	return _sound(&"launch")


## True, wenn der Klang aus echten Aufnahmen stammt (nicht synthetisch).
static func is_recorded(sound_name: StringName) -> bool:
	return BANK.has(sound_name) and not _load_variants(sound_name).is_empty()


## Spielt einen einmaligen 3D-Sound an einer Position; der Player gibt sich danach selbst frei.
static func play_at(parent: Node, stream: AudioStream, position: Vector3, volume_db: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.unit_size = ONE_SHOT_UNIT_SIZE
	player.max_distance = ONE_SHOT_MAX_DISTANCE
	player.bus = SFX_BUS
	parent.add_child(player)
	player.global_position = position
	player.finished.connect(player.queue_free)
	player.play()


static func _sound(sound_name: StringName) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name] as AudioStream
	var stream: AudioStream = _from_bank(sound_name)
	if stream == null:
		stream = _build(FALLBACK.get(sound_name, sound_name) as StringName)
	_cache[sound_name] = stream
	return stream


## Eine Datei -> direkt (Schleifen bleiben Schleifen), mehrere -> Randomizer mit Streuung.
static func _from_bank(sound_name: StringName) -> AudioStream:
	if not BANK.has(sound_name):
		return null
	var entry: Dictionary = BANK[sound_name] as Dictionary
	var variants: Array[AudioStream] = _load_variants(sound_name)
	if variants.is_empty():
		return null
	var pitch: float = float(entry.get("pitch", 1.0))
	var db: float = float(entry.get("db", 0.0))
	if variants.size() == 1 and pitch <= 1.0 and db <= 0.0:
		return variants[0]
	var randomizer := AudioStreamRandomizer.new()
	randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS if variants.size() > 2 \
		else AudioStreamRandomizer.PLAYBACK_RANDOM
	randomizer.random_pitch = maxf(1.0, pitch)
	randomizer.random_volume_offset_db = maxf(0.0, db)
	for v: AudioStream in variants:
		randomizer.add_stream(-1, v)
	return randomizer


static func _load_variants(sound_name: StringName) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for file: String in (BANK[sound_name] as Dictionary)["files"] as Array:
		var path: String = SFX_DIR + file + SFX_EXT
		if ResourceLoader.exists(path):
			var s: AudioStream = load(path) as AudioStream
			if s != null:
				out.append(s)
	return out


static func _samples(seconds: float) -> int:
	return int(MIX_RATE * seconds)


static func _build(sound_name: StringName) -> AudioStreamWAV:
	var noise := RandomNumberGenerator.new()
	noise.seed = hash(sound_name)
	var samples: PackedFloat32Array = PackedFloat32Array()
	match sound_name:
		&"click":
			# Drei schnelle, chitinartige Klicks.
			for c: int in CLICK_COUNT:
				for i: int in _samples(CLICK_LENGTH):
					var env: float = exp(-float(i) / 40.0)
					samples.append((noise.randf() * 2.0 - 1.0) * env * 0.9)
				for i: int in _samples(CLICK_GAP):
					samples.append(0.0)
		&"thump":
			# Dumpfer, tiefer Schritt.
			for i: int in _samples(THUMP_LENGTH):
				var t: float = float(i) / MIX_RATE
				var env: float = exp(-t * 28.0)
				samples.append(sin(TAU * 55.0 * t) * env * 0.9 + (noise.randf() - 0.5) * env * 0.2)
		&"step":
			for i: int in _samples(STEP_LENGTH):
				var t: float = float(i) / MIX_RATE
				samples.append((noise.randf() * 2.0 - 1.0) * exp(-t * 70.0) * 0.35)
		&"step_tile":
			# Harter, kurzer Klick auf Fliesen.
			for i: int in _samples(STEP_TILE_LENGTH):
				var t: float = float(i) / MIX_RATE
				var env: float = exp(-t * 110.0)
				samples.append(((noise.randf() * 2.0 - 1.0) * 0.4 + sin(TAU * STEP_TILE_RING_HZ * t) * 0.15) * env)
		&"step_plate":
			# Schwerer Schlag auf Riffelblech mit Plattenresonanz.
			for i: int in _samples(STEP_PLATE_LENGTH):
				var t: float = float(i) / MIX_RATE
				var ring: float = 0.0
				for m: int in STEP_PLATE_MODES_HZ.size():
					ring += sin(TAU * STEP_PLATE_MODES_HZ[m] * t) * exp(-t * (14.0 + 8.0 * m)) * 0.12
				samples.append((noise.randf() * 2.0 - 1.0) * exp(-t * 60.0) * 0.35 + ring)
		&"step_grate":
			# Gitterrost: Aufsetzen, klappernde Stäbe, hohler Schacht.
			var n: int = _samples(STEP_GRATE_LENGTH)
			for i: int in n:
				var t: float = float(i) / MIX_RATE
				var hit: float = (noise.randf() * 2.0 - 1.0) * exp(-t * 70.0) * 0.3
				var rattle: float = 0.0
				for r: int in STEP_GRATE_RATTLES:
					var rt: float = t - STEP_GRATE_RATTLE_GAP * (r + 1)
					if rt >= 0.0:
						rattle += (noise.randf() * 2.0 - 1.0) * exp(-rt * 400.0) * 0.25
				samples.append(hit + rattle + sin(TAU * STEP_GRATE_BODY_HZ * t) * exp(-t * 14.0) * 0.2)
		&"static":
			# Gefiltertes, leicht wabberndes Rauschen mit Pfeifton (Funkrauschen).
			var lp: float = 0.0
			for i: int in _samples(STATIC_LENGTH):
				var t: float = float(i) / MIX_RATE
				lp = lerpf(lp, noise.randf() * 2.0 - 1.0, 0.5)
				var warble: float = 0.6 + 0.4 * sin(TAU * 3.0 * t)
				samples.append(lp * 0.55 * warble + sin(TAU * 440.0 * t) * 0.05)
		&"shatter":
			# Rauschen plus hohe Glas-Obertöne.
			for i: int in _samples(SHATTER_LENGTH):
				var t: float = float(i) / MIX_RATE
				var env: float = exp(-t * 9.0)
				var ring: float = sin(TAU * 2900.0 * t) * 0.2 + sin(TAU * 4100.0 * t) * 0.15
				samples.append(((noise.randf() * 2.0 - 1.0) * 0.8 + ring) * env)
		&"door":
			# Pneumatisches Zischen der Schiebetür.
			var lp: float = 0.0
			for i: int in _samples(DOOR_LENGTH):
				var t: float = float(i) / MIX_RATE
				var env: float = sin(PI * t / DOOR_LENGTH)
				lp = lerpf(lp, noise.randf() * 2.0 - 1.0, 0.08)
				samples.append(lp * env * 1.2 + sin(TAU * 90.0 * t) * env * 0.15)
		&"locker":
			for i: int in _samples(LOCKER_LENGTH):
				var t: float = float(i) / MIX_RATE
				var env: float = exp(-t * 18.0)
				samples.append((sin(TAU * 180.0 * t) * 0.5 + (noise.randf() - 0.5) * 0.4) * env)
		&"power_up":
			# Anlaufender Generator: Brummen, das in der Tonhöhe steigt, mit Knacken am Anfang.
			var phase: float = 0.0
			for i: int in _samples(POWER_UP_LENGTH):
				var t: float = float(i) / MIX_RATE
				var f: float = lerpf(40.0, 160.0, minf(1.0, t / (POWER_UP_LENGTH * 0.8)))
				phase += TAU * f / MIX_RATE
				var env: float = minf(1.0, t * 3.0) * (1.0 - smoothstep(POWER_UP_LENGTH * 0.85, POWER_UP_LENGTH, t))
				var crack: float = (noise.randf() * 2.0 - 1.0) * exp(-t * 12.0) * 0.6
				samples.append((sin(phase) * 0.5 + sin(phase * 2.0) * 0.25) * env + crack)
		&"alarm":
			# Zweiton-Alarm (Schleife).
			for i: int in _samples(ALARM_LENGTH):
				var t: float = float(i) / MIX_RATE
				var f: float = 620.0 if t < ALARM_LENGTH * 0.5 else 470.0
				samples.append(signf(sin(TAU * f * t)) * 0.18)
		&"hum":
			# Tiefes Maschinenbrummen (Schleife, Frequenzen passen ganzzahlig in die Länge).
			var lp: float = 0.0
			for i: int in _samples(HUM_LENGTH):
				var t: float = float(i) / MIX_RATE
				lp = lerpf(lp, noise.randf() * 2.0 - 1.0, 0.03)
				samples.append(sin(TAU * 50.0 * t) * 0.3 + sin(TAU * 100.0 * t) * 0.15 + lp * 0.5)
		&"scream":
			# Kreischender Schrei: verzerrte, schwankende Obertöne plus Rauschen.
			var phase: float = 0.0
			for i: int in _samples(SCREAM_LENGTH):
				var t: float = float(i) / MIX_RATE
				var f: float = 380.0 + 260.0 * sin(TAU * 7.0 * t) + 400.0 * t
				phase += TAU * f / MIX_RATE
				var env: float = minf(1.0, t * 40.0) * exp(-t * 1.6)
				var raw: float = sin(phase) + 0.6 * sin(phase * 2.7) + (noise.randf() * 2.0 - 1.0) * 0.7
				samples.append(clampf(raw * 1.8, -1.0, 1.0) * env * 0.9)
		&"launch":
			# Grollen der Triebwerke.
			var lp: float = 0.0
			for i: int in _samples(LAUNCH_LENGTH):
				var t: float = float(i) / MIX_RATE
				lp = lerpf(lp, noise.randf() * 2.0 - 1.0, 0.05)
				var env: float = minf(1.0, t * 1.5) * (1.0 - smoothstep(LAUNCH_LENGTH * 0.7, LAUNCH_LENGTH, t))
				samples.append((lp * 1.6 + sin(TAU * 38.0 * t) * 0.4) * env)
	return _to_wav(samples, LOOPED.has(sound_name))


static func _to_wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * BYTES_PER_SAMPLE)
	for i: int in samples.size():
		bytes.encode_s16(i * BYTES_PER_SAMPLE, int(clampf(samples[i], -1.0, 1.0) * SAMPLE_MAX))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	return wav
