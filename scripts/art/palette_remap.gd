class_name PaletteRemap
extends RefCounted
## Stellt Materialien von Kitbash-Modellen auf die Palette um (Art Direction 3.4, AP-01/AP-08):
## Texturen bleiben (Trim-Sheet-Look), werden aber entsättigt und in den Farbton eines
## Grundmaterials gefärbt; Leuchtflächen leuchten nur noch bernsteinfarben (Bedienung) oder
## neutral-warm (Lampe). Gleiches Quellmaterial -> gleiches Ergebnis (Cache), damit pro Raum
## wenige Materialien entstehen.

const SHADER: Shader = preload("res://assets/shaders/palette_surface.gdshader")
## Variante mit Wand-Cutaway (Wandverkleidung aus dem Kit).
const SHADER_CUT: Shader = preload("res://assets/shaders/palette_surface_cut.gdshader")
const EMISSION_NONE: int = 0
const EMISSION_AMBER: int = 1
const EMISSION_WARM: int = 2
## Ab dieser Helligkeit gilt eine Emissionsfarbe als Leuchtfläche.
const EMISSIVE_THRESHOLD: float = 0.05
const SCREEN_ENERGY: float = 1.6
const LAMP_ENERGY: float = 0.8
const KIT_EMISSION_ENERGY: float = 1.2
## Materialnamen-Teile -> Palettenfeld des Grundmaterials (Reihenfolge = Priorität).
const NAME_TINTS: Array[Array] = [
	["Trim_03_Dark", &"rubber"], ["Black", &"rubber"], ["Cables", &"rubber"],
	["Trim_01", &"anthracite_paint"], ["Trim_02", &"bluegray_panel"], ["Trim_03", &"brushed_steel"],
	["PaddedWall", &"medbay_plastic"], ["Floor", &"checker_plate"], ["HD_Wall", &"bluegray_panel"],
	["HD_Floor", &"checker_plate"], ["HD_Stuff", &"anthracite_paint"],
]
const SCREEN_NAMES: Array[String] = ["Screen", "LightFade", "HUD"]
const LAMP_NAMES: Array[String] = ["M_Light"]

static var _cache: Dictionary = {}
## Gleiche Parameter -> dasselbe Material (z. B. dasselbe Trim-Sheet aus mehreren glTF-Dateien),
## damit pro Raum weniger Materialien entstehen (Budget Art Direction 6).
static var _by_signature: Dictionary = {}


## Ersetzt alle Materialien unter `node`. `tint_override` (Alpha > 0) erzwingt eine Grundfarbe,
## `cut` = Flächen werden wie Wände vom Cutaway geschnitten.
static func apply(node: Node, tint_override: Color = Color(0, 0, 0, 0), cut: bool = false) -> void:
	for mi: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = mi as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for i: int in mesh_instance.mesh.get_surface_count():
			var source: Material = mesh_instance.get_active_material(i)
			mesh_instance.set_surface_override_material(i, remap_material(source, tint_override, cut))
		mesh_instance.material_override = null


## Palettenversion eines Materials (gecacht).
static func remap_material(source: Material, tint_override: Color = Color(0, 0, 0, 0), cut: bool = false) -> Material:
	var key: String = "%s|%s|%s" % [source.get_instance_id() if source != null else 0, tint_override.to_html(), cut]
	if _cache.has(key):
		return _cache[key] as Material
	var palette: ArtPalette = ArtPalette.current()
	var result := ShaderMaterial.new()
	result.shader = SHADER_CUT if cut else SHADER
	var base: BaseMaterial3D = source as BaseMaterial3D
	var mat_name: String = source.resource_name if source != null else ""
	var tint: Color = tint_override if tint_override.a > 0.0 else _tint_for(mat_name, palette)
	result.set_shader_parameter(&"tint", tint)
	if base != null:
		result.set_shader_parameter(&"albedo_color", base.albedo_color)
		if base.albedo_texture != null:
			result.set_shader_parameter(&"albedo_tex", base.albedo_texture)
		if base.normal_enabled and base.normal_texture != null:
			result.set_shader_parameter(&"use_normal", true)
			result.set_shader_parameter(&"normal_tex", base.normal_texture)
			result.set_shader_parameter(&"normal_scale", base.normal_scale)
		result.set_shader_parameter(&"roughness", base.roughness)
		result.set_shader_parameter(&"metallic", base.metallic)
		if base.roughness_texture != null:
			result.set_shader_parameter(&"rough_tex", base.roughness_texture)
			result.set_shader_parameter(&"rough_mask", _mask(base.roughness_texture_channel))
		if base.metallic_texture != null:
			result.set_shader_parameter(&"metal_tex", base.metallic_texture)
			result.set_shader_parameter(&"metal_mask", _mask(base.metallic_texture_channel))
		if base.ao_enabled and base.ao_texture != null:
			result.set_shader_parameter(&"use_ao", true)
			result.set_shader_parameter(&"ao_tex", base.ao_texture)
			result.set_shader_parameter(&"ao_mask", _mask(base.ao_texture_channel))
		_setup_emission(result, base, mat_name)
	var signature: String = _signature(result)
	if _by_signature.has(signature):
		result = _by_signature[signature] as ShaderMaterial
	else:
		_by_signature[signature] = result
	_cache[key] = result
	return result


static func _setup_emission(result: ShaderMaterial, base: BaseMaterial3D, mat_name: String) -> void:
	for part: String in LAMP_NAMES:
		if mat_name.contains(part):
			result.set_shader_parameter(&"emission_signal", EMISSION_WARM)
			result.set_shader_parameter(&"emission_energy", LAMP_ENERGY)
			return
	for part: String in SCREEN_NAMES:
		if mat_name.contains(part):
			result.set_shader_parameter(&"emission_signal", EMISSION_AMBER)
			result.set_shader_parameter(&"emission_energy", SCREEN_ENERGY)
			result.set_shader_parameter(&"tint_strength", 0.0)
			return
	if base.emission_enabled:
		if base.emission_texture != null:
			result.set_shader_parameter(&"emission_signal", EMISSION_AMBER)
			result.set_shader_parameter(&"use_emission_tex", true)
			result.set_shader_parameter(&"emission_tex", base.emission_texture)
			result.set_shader_parameter(&"emission_energy", KIT_EMISSION_ENERGY)
		elif base.emission.get_luminance() > EMISSIVE_THRESHOLD:
			result.set_shader_parameter(&"emission_signal", EMISSION_AMBER)
			result.set_shader_parameter(&"emission_energy", base.emission_energy_multiplier)


static func _tint_for(mat_name: String, palette: ArtPalette) -> Color:
	for entry: Array in NAME_TINTS:
		if mat_name.contains(String(entry[0])):
			return palette.get(entry[1] as StringName) as Color
	return palette.bluegray_panel


## Textur-Kanal (BaseMaterial3D.TextureChannel) als Maske für dot().
static func _mask(channel: int) -> Vector4:
	match channel:
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
			return Vector4(0.0, 1.0, 0.0, 0.0)
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
			return Vector4(0.0, 0.0, 1.0, 0.0)
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA:
			return Vector4(0.0, 0.0, 0.0, 1.0)
		BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:
			return Vector4(0.333, 0.333, 0.333, 0.0)
	return Vector4(1.0, 0.0, 0.0, 0.0)


## Fingerabdruck aller gesetzten Shader-Parameter (Texturen über Pfad bzw. Instanz).
static func _signature(material: ShaderMaterial) -> String:
	var parts: PackedStringArray = [material.shader.resource_path]
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		var param: StringName = StringName(uniform["name"])
		var value: Variant = material.get_shader_parameter(param)
		if value is Resource:
			var res: Resource = value as Resource
			value = res.resource_path if res.resource_path != "" else str(res.get_instance_id())
		parts.append("%s=%s" % [param, str(value)])
	return "|".join(parts)
