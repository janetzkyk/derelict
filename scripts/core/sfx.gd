class_name Sfx
extends RefCounted
## Platzhalter-Sounds, die zur Laufzeit synthetisiert werden (der Prototyp hat keine Audio-Assets).
## Nutzt eine eigene RNG mit festem Seed: Rauschen im Klang ist kein spielrelevanter Zufall.
## Die Zahlen in _build() sind die "Rezepte" der einzelnen Klänge (Frequenzen, Hüllkurven).

const MIX_RATE: int = 22050
const SFX_BUS: StringName = &"SFX"
const SAMPLE_MAX: float = 32767.0
const BYTES_PER_SAMPLE: int = 2
## Dauer der Klänge in Sekunden.
const CLICK_LENGTH: float = 0.012
const CLICK_GAP: float = 0.05
const CLICK_COUNT: int = 3
const THUMP_LENGTH: float = 0.18
const STEP_LENGTH: float = 0.07
const STATIC_LENGTH: float = 1.0
const SHATTER_LENGTH: float = 0.5
const DOOR_LENGTH: float = 0.45
const LOCKER_LENGTH: float = 0.25
const POWER_UP_LENGTH: float = 2.5
const ALARM_LENGTH: float = 1.0
const HUM_LENGTH: float = 2.0
const SCREAM_LENGTH: float = 1.1
const LAUNCH_LENGTH: float = 3.5
## Diese Klänge laufen in Schleife.
const LOOPED: Array[StringName] = [&"static", &"alarm", &"hum"]
## Einstellungen für one-shot-Sounds in der Welt.
const ONE_SHOT_UNIT_SIZE: float = 6.0
const ONE_SHOT_MAX_DISTANCE: float = 40.0

static var _cache: Dictionary = {}


static func click() -> AudioStreamWAV:
	return _sound(&"click")


static func thump() -> AudioStreamWAV:
	return _sound(&"thump")


static func step() -> AudioStreamWAV:
	return _sound(&"step")


static func radio_static() -> AudioStreamWAV:
	return _sound(&"static")


static func shatter() -> AudioStreamWAV:
	return _sound(&"shatter")


static func door() -> AudioStreamWAV:
	return _sound(&"door")


static func locker() -> AudioStreamWAV:
	return _sound(&"locker")


# ASSET: Die folgenden Platzhalter durch echte Sounds ersetzen (Lizenz in assets/LICENSES.md).
static func power_up() -> AudioStreamWAV:
	return _sound(&"power_up")


static func alarm() -> AudioStreamWAV:
	return _sound(&"alarm")


static func machine_hum() -> AudioStreamWAV:
	return _sound(&"hum")


static func scream() -> AudioStreamWAV:
	return _sound(&"scream")


static func launch() -> AudioStreamWAV:
	return _sound(&"launch")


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


static func _sound(sound_name: StringName) -> AudioStreamWAV:
	if _cache.has(sound_name):
		return _cache[sound_name] as AudioStreamWAV
	var stream: AudioStreamWAV = _build(sound_name)
	_cache[sound_name] = stream
	return stream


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
