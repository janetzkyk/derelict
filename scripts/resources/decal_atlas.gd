class_name DecalAtlas
extends Resource
## Decal-Atlas (P3-01, Art Direction 3.3): ein 2048er Blatt mit benannten Bereichen
## (Schilder, Gefahrenstreifen, Pfeile, Öl, Kratzer, Blut, Schleim). Gebaut von tools/kit_build.gd.
## Boden-Decals sind flache Quads mit UV-Ausschnitt (ein Material je Bereich, gecacht).

@export var texture: Texture2D
## Name -> Rect2 in UV (0..1).
@export var regions: Dictionary = {}
## Name -> Farbe (Multiplikator; Weiß = Farbe aus dem Atlas).
@export var tints: Dictionary = {}

var _materials: Dictionary = {}


func has_region(region: String) -> bool:
	return regions.has(region)


func material_for(region: String) -> StandardMaterial3D:
	if _materials.has(region):
		return _materials[region] as StandardMaterial3D
	var r: Rect2 = regions.get(region, Rect2(0, 0, 1, 1)) as Rect2
	var m := StandardMaterial3D.new()
	m.resource_name = "decal_" + region
	m.albedo_texture = texture
	m.albedo_color = tints.get(region, Color.WHITE) as Color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.roughness = 0.8
	m.uv1_scale = Vector3(r.size.x, r.size.y, 1.0)
	m.uv1_offset = Vector3(r.position.x, r.position.y, 0.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[region] = m
	return m


## Seitenverhältnis (Breite/Höhe) eines Bereichs.
func aspect(region: String) -> float:
	var r: Rect2 = regions.get(region, Rect2(0, 0, 1, 1)) as Rect2
	return r.size.x / maxf(r.size.y, 0.0001)