extends Node
## Offline-Audio-Werkstatt (nur Werkzeug, nicht im Export).
## Spielt "Rezepte" (Schichten aus Quelldateien mit Tonhöhe, Lautstärke, Versatz, Blenden)
## nacheinander ab. Läuft im Movie-Maker-Modus: Godot mischt dann offline und schreibt das
## komplette Audio in <movie>.wav (nichts kommt aus den Lautsprechern). Danach zerlegt
## `--split` die Aufnahme in einzelne, normalisierte WAV-Dateien und gibt Messwerte aus.
##
## Aufnahme:  godot --path . --write-movie C:/tmp/render.png --fixed-fps 60 --resolution 64x64 \
##              res://tools/audio_render.tscn -- --recipes=C:/tmp/recipes.json
## Zerlegen:  godot --headless --path . res://tools/audio_render.tscn -- --recipes=C:/tmp/recipes.json \
##              --split=C:/tmp/render.wav
##
## Rezept (JSON-Array): {"out": "res://assets/audio/x.wav", "length": 1.2, "peak_db": -1.0,
##   "loop_xfade": 0.0, "fade_out": 0.05, "trim": true,
##   "layers": [{"src": "C:/…/a.ogg", "from": 0.0, "pitch": 1.0, "db": 0.0, "delay": 0.0,
##               "dur": 0.0 (0 = bis Ende), "fade_in": 0.0, "fade_out": 0.0}]}

const RENDER_BUS: StringName = &"Master"
## Pause zwischen zwei Rezepten in der Aufnahme (Sekunden).
const GAP: float = 0.6
## Vorlauf vor dem ersten Rezept (Mischer einschwingen lassen).
const LEAD_IN: float = 0.5
const SILENCE_DB: float = -55.0
const SAMPLE_MAX: float = 32767.0

var _recipes: Array = []
var _starts: Array[float] = []
var _time: float = 0.0
var _index: int = -1
var _next_start: float = LEAD_IN
var _active: Array[Dictionary] = []


func _ready() -> void:
	var args: Dictionary = _parse_args()
	_recipes = JSON.parse_string(FileAccess.get_file_as_string(args.get("recipes", ""))) as Array
	if _recipes == null or _recipes.is_empty():
		push_error("audio_render: keine Rezepte")
		set_process(false)
		get_tree().quit(1)
		return
	_compute_starts()
	if args.has("split"):
		set_process(false)
		_split(args["split"])
		get_tree().quit()
		return
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	if _index + 1 < _recipes.size() and _time >= _starts[_index + 1]:
		_index += 1
		_start_recipe(_recipes[_index] as Dictionary)
	_update_layers()
	var last: Dictionary = _recipes[_recipes.size() - 1] as Dictionary
	if _time > _starts[_starts.size() - 1] + float(last.get("length", 1.0)) + GAP:
		get_tree().quit()


func _compute_starts() -> void:
	var t: float = LEAD_IN
	for r: Variant in _recipes:
		# Länge 0 = Länge der längsten Schicht (für Analyse-Läufe).
		if float((r as Dictionary).get("length", 1.0)) <= 0.0:
			var longest: float = 0.1
			for l: Variant in (r as Dictionary).get("layers", []):
				var s: AudioStream = _load_stream(String((l as Dictionary)["src"]))
				if s != null:
					longest = maxf(longest, s.get_length() / float((l as Dictionary).get("pitch", 1.0)))
			(r as Dictionary)["length"] = longest
		_starts.append(t)
		t += float((r as Dictionary).get("length", 1.0)) + GAP


func _start_recipe(recipe: Dictionary) -> void:
	for layer: Variant in recipe.get("layers", []):
		var l: Dictionary = layer as Dictionary
		var stream: AudioStream = _load_stream(String(l["src"]))
		if stream == null:
			push_error("audio_render: kann %s nicht laden" % l["src"])
			continue
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = RENDER_BUS
		player.pitch_scale = float(l.get("pitch", 1.0))
		add_child(player)
		_active.append({
			"player": player, "layer": l, "start": _time + float(l.get("delay", 0.0)), "started": false,
		})


func _update_layers() -> void:
	for entry: Dictionary in _active.duplicate():
		var player: AudioStreamPlayer = entry["player"]
		var l: Dictionary = entry["layer"]
		var local: float = _time - float(entry["start"])
		if not entry["started"]:
			if local >= 0.0:
				entry["started"] = true
				player.play(float(l.get("from", 0.0)))
			else:
				continue
		var dur: float = float(l.get("dur", 0.0))
		var gain: float = 1.0
		var fi: float = float(l.get("fade_in", 0.0))
		var fo: float = float(l.get("fade_out", 0.0))
		if fi > 0.0:
			gain *= clampf(local / fi, 0.0, 1.0)
		if dur > 0.0 and fo > 0.0:
			gain *= clampf((dur - local) / fo, 0.0, 1.0)
		player.volume_db = float(l.get("db", 0.0)) + linear_to_db(maxf(gain, 0.00001))
		if (dur > 0.0 and local >= dur) or (entry["started"] and not player.playing and local > 0.1):
			player.stop()
			player.queue_free()
			_active.erase(entry)


func _load_stream(path: String) -> AudioStream:
	var ext: String = path.get_extension().to_lower()
	if path.begins_with("res://"):
		return load(path) as AudioStream
	match ext:
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return null


# --- Zerlegen ---------------------------------------------------------------------------------

func _split(render_path: String) -> void:
	var wav: AudioStreamWAV = AudioStreamWAV.load_from_file(render_path)
	if wav == null:
		push_error("audio_render: Aufnahme fehlt: %s" % render_path)
		return
	var mono: PackedFloat32Array = _to_mono(wav)
	var rate: int = wav.mix_rate
	for i: int in _recipes.size():
		var r: Dictionary = _recipes[i] as Dictionary
		var a: int = int((_starts[i] - 0.05) * rate)
		var b: int = int((_starts[i] + float(r.get("length", 1.0)) + GAP * 0.5) * rate)
		var part: PackedFloat32Array = mono.slice(clampi(a, 0, mono.size()), clampi(b, 0, mono.size()))
		if bool(r.get("trim", true)):
			part = _trim(part, rate, float(r.get("length", 1.0)))
		var fo: float = float(r.get("fade_out", 0.05))
		_fade(part, rate, float(r.get("fade_in", 0.002)), fo)
		var xf: float = float(r.get("loop_xfade", 0.0))
		if xf > 0.0:
			part = _loop_crossfade(part, int(xf * rate))
		if not String(r["out"]).begins_with("analyze:"):
			_normalize(part, float(r.get("peak_db", -1.0)))
		print(_describe(String(r["out"]), part, rate))
		_save(part, rate, String(r["out"]), xf > 0.0)


func _to_mono(wav: AudioStreamWAV) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var data: PackedByteArray = wav.data
	var ch: int = 2 if wav.stereo else 1
	if wav.format == AudioStreamWAV.FORMAT_16_BITS:
		var frames: int = data.size() / (2 * ch)
		out.resize(frames)
		for f: int in frames:
			var s: float = 0.0
			for c: int in ch:
				s += float(data.decode_s16((f * ch + c) * 2)) / SAMPLE_MAX
			out[f] = s / ch
	elif wav.format == AudioStreamWAV.FORMAT_8_BITS:
		var frames8: int = data.size() / ch
		out.resize(frames8)
		for f: int in frames8:
			var s8: float = 0.0
			for c: int in ch:
				s8 += float(data.decode_s8(f * ch + c)) / 127.0
			out[f] = s8 / ch
	else:
		push_error("audio_render: WAV-Format %d nicht unterstützt" % wav.format)
	return out


## Schneidet Stille am Anfang ab und kürzt auf die Rezeptlänge.
func _trim(part: PackedFloat32Array, rate: int, length: float) -> PackedFloat32Array:
	var thr: float = db_to_linear(SILENCE_DB)
	var first: int = 0
	while first < part.size() and absf(part[first]) < thr:
		first += 1
	first = maxi(0, first - int(0.003 * rate))
	var last: int = mini(part.size(), first + int(length * rate))
	while last > first + 1 and absf(part[last - 1]) < thr:
		last -= 1
	return part.slice(first, last)


func _fade(part: PackedFloat32Array, rate: int, fade_in: float, fade_out: float) -> void:
	var n_in: int = mini(int(fade_in * rate), part.size())
	for i: int in n_in:
		part[i] *= float(i) / maxf(1.0, n_in)
	var n_out: int = mini(int(fade_out * rate), part.size())
	for i: int in n_out:
		var idx: int = part.size() - 1 - i
		part[idx] *= float(i) / maxf(1.0, n_out)


## Macht eine Schleife nahtlos: das Ende wird über den Anfang geblendet.
func _loop_crossfade(part: PackedFloat32Array, n: int) -> PackedFloat32Array:
	n = mini(n, part.size() / 3)
	var body: PackedFloat32Array = part.slice(0, part.size() - n)
	for i: int in n:
		var t: float = float(i) / n
		body[i] = body[i] * sqrt(t) + part[part.size() - n + i] * sqrt(1.0 - t)
	return body


func _normalize(part: PackedFloat32Array, peak_db: float) -> void:
	var peak: float = 0.0
	for s: float in part:
		peak = maxf(peak, absf(s))
	if peak <= 0.0:
		return
	var g: float = db_to_linear(peak_db) / peak
	for i: int in part.size():
		part[i] *= g


func _describe(out: String, part: PackedFloat32Array, rate: int) -> String:
	var sum: float = 0.0
	var zc: int = 0
	var peak_t: int = 0
	var peak: float = 0.0
	for i: int in part.size():
		sum += part[i] * part[i]
		if i > 0 and signf(part[i]) != signf(part[i - 1]):
			zc += 1
		if absf(part[i]) > peak:
			peak = absf(part[i])
			peak_t = i
	var n: float = maxf(1.0, part.size())
	var dur: float = n / rate
	# Hüllkurve in 10 Abschnitten (RMS in dB), damit man den Verlauf "sieht".
	var env: PackedStringArray = []
	var seg: int = maxi(1, part.size() / 10)
	for s: int in 10:
		var acc: float = 0.0
		for i: int in range(s * seg, mini(part.size(), (s + 1) * seg)):
			acc += part[i] * part[i]
		env.append("%d" % int(linear_to_db(sqrt(acc / seg) + 1e-9)))
	return "%s  dur=%.2fs rms=%.1fdB zcr=%dHz peak@%.2fs env=[%s]" % [
		out.get_file(), dur, linear_to_db(sqrt(sum / n) + 1e-9), int(zc / dur / 2.0),
		float(peak_t) / rate, ",".join(env)]


func _save(part: PackedFloat32Array, rate: int, out: String, looped: bool) -> void:
	if out.begins_with("analyze:"):
		return
	var bytes := PackedByteArray()
	bytes.resize(part.size() * 2)
	for i: int in part.size():
		bytes.encode_s16(i * 2, int(clampf(part[i], -1.0, 1.0) * SAMPLE_MAX))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = part.size()
	var path: String = ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = wav.save_to_wav(path)
	if err != OK:
		push_error("audio_render: Speichern fehlgeschlagen %s (%d)" % [path, err])


func _parse_args() -> Dictionary:
	var args: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	return args
