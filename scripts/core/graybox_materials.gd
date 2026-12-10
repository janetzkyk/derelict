class_name GrayboxMaterials
extends RefCounted
## Gemeinsame Platzhalter-Materialien der Graubox (werden einmal erzeugt und wiederverwendet).

const CUTAWAY_SHADER: Shader = preload("res://assets/shaders/wall_cutaway.gdshader")

const WALL_COLOR: Color = Color(0.42, 0.43, 0.46)
const DOOR_COLOR: Color = Color(0.42, 0.40, 0.33)
const LOCKER_COLOR: Color = Color(0.26, 0.30, 0.34)
const FLOOR_COLOR: Color = Color(0.34, 0.34, 0.36)
const SHAFT_FLOOR_COLOR: Color = Color(0.17, 0.15, 0.13)
const CRATE_COLOR: Color = Color(0.33, 0.28, 0.2)
const DARK_COLOR: Color = Color(0.05, 0.05, 0.05)
const METAL_ROUGHNESS: float = 0.7
const METAL_METALLIC: float = 0.3
const MATTE_ROUGHNESS: float = 0.9
const PAINT_ROUGHNESS: float = 0.6
const PAINT_METALLIC: float = 0.1

static var _cache: Dictionary = {}


static func wall() -> ShaderMaterial:
	return _cutaway(&"wall", WALL_COLOR)


static func door() -> ShaderMaterial:
	return _cutaway(&"door", DOOR_COLOR)


static func locker() -> ShaderMaterial:
	return _cutaway(&"locker", LOCKER_COLOR)


static func floor_plate() -> StandardMaterial3D:
	return _standard(&"floor", FLOOR_COLOR, METAL_ROUGHNESS, METAL_METALLIC)


static func shaft_floor() -> StandardMaterial3D:
	return _standard(&"shaft", SHAFT_FLOOR_COLOR, PAINT_ROUGHNESS, METAL_METALLIC)


static func crate() -> StandardMaterial3D:
	return _standard(&"crate", CRATE_COLOR, MATTE_ROUGHNESS, 0.0)


static func dark() -> StandardMaterial3D:
	return _standard(&"dark", DARK_COLOR, MATTE_ROUGHNESS, 0.0)


static func emissive(color: Color, energy: float) -> StandardMaterial3D:
	var key: StringName = StringName("emissive_%s_%s" % [color.to_html(), energy])
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_cache[key] = m
	return m


static func colored(color: Color) -> StandardMaterial3D:
	return _standard(StringName("col_" + color.to_html()), color, PAINT_ROUGHNESS, PAINT_METALLIC)


static func _cutaway(key: StringName, color: Color) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = CUTAWAY_SHADER
	m.set_shader_parameter(&"albedo", color)
	_cache[key] = m
	return m


static func _standard(key: StringName, color: Color, rough: float, metal: float) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m
