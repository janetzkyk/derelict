class_name SliceArt
extends RefCounted
## Baukasten-Optik der Slice-Karte (Art Direction 2.2/2.3, AP-05/AP-08). Rein visuell:
## Kollision, Navmesh, Schall und Spawnpunkte bleiben unverändert (SliceLevel baut sie wie bisher).
## - Wand- und Bodenmaterial je Sektion/Raum (Medbay, Engineering, Kapseldeck, Korridore)
## - Schotten mit dickem Rahmen, Sturz, Gelb-Schwarz an der Schwelle, Status-Lampe
## - Sektionscodes groß auf dem Boden, Laufweg-Streifen in Korridoren
## - Schattenkopien: geschnittene Flächen werfen keinen Schatten, eine ungeschnittene Kopie
##   (nur Schatten) übernimmt das, damit die Taschenlampe nicht durch Schnitte leuchtet.

const SHIP_SHADER: Shader = preload("res://assets/shaders/ship_surface.gdshader")
const SHADOW_PROXY_NAME: String = "ShadowProxy"
const CORRIDOR_PREFIX: String = "ROOM_CORRIDOR"
const NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const STATUS_LAMP_HEIGHT: float = 0.14
const THRESHOLD_HEIGHT: float = 0.012
const CODE_HEIGHT: float = 0.02
const WALKWAY_HEIGHT: float = 0.004
## Sektionscode liegt so weit (Zellen) vor dem Raumrand Richtung Kamera (Süden).
const CODE_EDGE_OFFSET: float = 2.2
## Breite des Kit-Schottpfostens in Ursprungsgröße (tools/kit_build.gd).
const KIT_POST_WIDTH: float = 0.26

static var _proxy_material: StandardMaterial3D = null
static var _walkway_material: StandardMaterial3D = null


static func build(level: SliceLevel) -> void:
	_set_wall_top(level)
	if level.bulkhead_frames:
		for node: Node in level.get_tree().get_nodes_in_group(&"doors"):
			if level.is_ancestor_of(node):
				_build_bulkhead(level, node as Door)
	_style_lockers(level)
	_build_section_codes(level)
	_build_walkways(level)
	add_shadow_proxies(level)


## Bodenmaterial einer Zelle: Raum-Ausnahme, sonst Sektion, sonst Theme-Standard.
static func floor_material_at(level: SliceLevel, c: Vector2i) -> Material:
	var theme: LevelTheme = level.theme
	if level.layout.get_cell(c) == "v":
		return theme.shaft_floor_material
	var key: String = level.room_at(level.cell_to_world(c))
	if key == "":
		return theme.corridor_floor_material
	if theme.room_floor_materials.has(key):
		return theme.room_floor_materials[key] as Material
	var section: StringName = level.section_of(key)
	if theme.section_floor_materials.has(section):
		return theme.section_floor_materials[section] as Material
	return theme.corridor_floor_material if key.begins_with(CORRIDOR_PREFIX) else theme.floor_material


## Wandmaterial einer Wandzelle nach den angrenzenden Räumen (Räume vor Korridoren).
static func wall_material_at(level: SliceLevel, c: Vector2i) -> Material:
	var theme: LevelTheme = level.theme
	var corridor_key: String = ""
	var shaft: bool = false
	for d: Vector2i in NEIGHBORS:
		var n: Vector2i = c + d
		var ch: String = level.layout.get_cell(n)
		if ch == "v":
			shaft = true
		if ch == "#" or ch == " ":
			continue
		var key: String = level.room_at(level.cell_to_world(n))
		if key == "":
			continue
		if key.begins_with(CORRIDOR_PREFIX):
			corridor_key = key
			continue
		return _wall_for_room(level, key)
	if corridor_key != "":
		return _wall_for_room(level, corridor_key)
	if shaft and theme.section_wall_materials.has(&"shaft"):
		return theme.section_wall_materials[&"shaft"] as Material
	return theme.wall_material


static func _wall_for_room(level: SliceLevel, key: String) -> Material:
	var theme: LevelTheme = level.theme
	if theme.room_wall_materials.has(key):
		return theme.room_wall_materials[key] as Material
	var section: StringName = level.section_of(key)
	if theme.section_wall_materials.has(section):
		return theme.section_wall_materials[section] as Material
	return theme.wall_material


## Sichtbarer Kasten ohne Kollision. `cut` = wird vom Cutaway geschnitten (wirft dann keinen Schatten).
static func add_visual_box(level: Node3D, r: Rect2i, y0: float, y1: float, material: Material, node_name: String, cut: bool) -> MeshInstance3D:
	var cs: float = (level as GrayboxLevel).layout.cell_size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = Vector3(r.size.x * cs, y1 - y0, r.size.y * cs)
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(mi)
	mi.position = Vector3((r.position.x + r.size.x * 0.5) * cs, (y0 + y1) * 0.5, (r.position.y + r.size.y * 0.5) * cs)
	if not cut:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Unsichtbare, nur Schatten werfende Kiste in voller Höhe unter `parent` (lokal zentriert).
static func add_shadow_proxy(parent: Node3D, size: Vector3, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = SHADOW_PROXY_NAME
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _get_proxy_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(mi)
	mi.position = offset
	return mi


## Alle geschnittenen Flächen (Schiffs-Shader) werfen keinen Schatten mehr; eine Kopie
## gleicher Form wirft ihn ungeschnitten (Türblätter, Spinde, Schachtplatten, Rahmen).
static func add_shadow_proxies(level: Node) -> int:
	var count: int = 0
	for node: Node in level.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.name == SHADOW_PROXY_NAME or mi.mesh == null:
			continue
		if not is_cut_material(mi.material_override):
			continue
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and mi.name == "WallVisual":
			continue   # Wände: Kopie hängt an der Kollision
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var proxy := MeshInstance3D.new()
		proxy.name = SHADOW_PROXY_NAME
		proxy.mesh = mi.mesh
		proxy.material_override = _get_proxy_material()
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.add_child(proxy)
		count += 1
	return count


static func is_cut_material(m: Material) -> bool:
	var sm: ShaderMaterial = m as ShaderMaterial
	return sm != null and sm.shader == SHIP_SHADER


static func _get_proxy_material() -> StandardMaterial3D:
	if _proxy_material == null:
		_proxy_material = StandardMaterial3D.new()
		_proxy_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _proxy_material


static func _set_wall_top(level: SliceLevel) -> void:
	var theme: LevelTheme = level.theme
	var mats: Array = [theme.wall_material, theme.door_material, theme.locker_material, theme.frame_material]
	mats.append_array(theme.section_wall_materials.values())
	mats.append_array(theme.room_wall_materials.values())
	for m: Variant in mats:
		if is_cut_material(m as Material):
			(m as ShaderMaterial).set_shader_parameter(&"wall_top", level.layout.wall_height)


## Schott: Rahmenpfosten und Sturz (geschnitten wie Wände), Gefahrenstreifen auf der
## Schwelle, Status-Lampe über der Tür auf beiden Seiten.
static func _build_bulkhead(level: SliceLevel, door: Door) -> void:
	var theme: LevelTheme = level.theme
	var wall_h: float = level.layout.wall_height
	var depth: float = level.layout.cell_size + 2.0 * level.frame_protrusion
	var frame := Node3D.new()
	frame.name = "BulkheadFrame"
	level.add_child(frame)
	frame.global_transform = door.global_transform
	if theme.frame_material != null:
		var kit_post: Mesh = KitBuilder.cut_mesh(level.kit, level.kit.bulkhead_frame) if level.kit != null else null
		for side: float in [-1.0, 1.0]:
			if kit_post != null:
				# Kit-Pfosten (1 x 1 m, Ursprung am Boden) auf Rahmenmaß gestreckt.
				var kp := MeshInstance3D.new()
				kp.name = "KitPost"
				kp.mesh = kit_post
				frame.add_child(kp)
				kp.scale = Vector3(level.frame_post_width / KIT_POST_WIDTH, wall_h + 0.02, depth)
				kp.position = Vector3(side * (door.width + level.frame_post_width) * 0.5, 0.0, 0.0)
				continue
			var post: MeshInstance3D = _box(Vector3(level.frame_post_width, wall_h + 0.02, depth), theme.frame_material)
			frame.add_child(post)
			post.position = Vector3(side * (door.width + level.frame_post_width) * 0.5, (wall_h + 0.02) * 0.5, 0.0)
		var lintel_h: float = wall_h - door.height
		if lintel_h > 0.0:
			var lintel: MeshInstance3D = _box(Vector3(door.width, lintel_h, depth - level.frame_protrusion), theme.frame_material)
			frame.add_child(lintel)
			lintel.position = Vector3(0.0, door.height + lintel_h * 0.5, 0.0)
	if theme.hazard_material != null:
		var sill: MeshInstance3D = _box(Vector3(door.width, THRESHOLD_HEIGHT, level.threshold_depth), theme.hazard_material)
		sill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.add_child(sill)
		sill.position = Vector3(0.0, THRESHOLD_HEIGHT * 0.5, 0.0)
	for side: float in [-1.0, 1.0]:
		var lamp := StatusLamp.new()
		lamp.name = "DoorLamp"
		lamp.power_section = door.power_section
		frame.add_child(lamp)
		lamp.position = Vector3(0.0, door.height + STATUS_LAMP_HEIGHT, side * (depth * 0.5 + 0.01))


static func _box(size: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	return mi


## Bernstein-Leuchtflächen (Spinde) nach einer Palettenänderung neu einfärben.
static func refresh_palette(level: SliceLevel) -> void:
	var p: ArtPalette = ArtPalette.current()
	var glow: StandardMaterial3D = p.make_glow_material(&"amber", p.amber_glow)
	for node: Node in level.get_tree().get_nodes_in_group(&"palette_amber_glow"):
		if level.is_ancestor_of(node):
			(node as GeometryInstance3D).material_override = glow


## Spinde: Status-Lampe und Griff bernsteinfarben (benutzbar), Lack aus der Palette.
static func _style_lockers(level: SliceLevel) -> void:
	var glow: StandardMaterial3D = ArtPalette.current().make_glow_material(&"amber", ArtPalette.current().amber_glow)
	for node: Node in level.find_children("*", "HidingSpot", true, false):
		var spot: Node3D = node as Node3D
		for path: NodePath in [^"DoorPivot/StatusLight", ^"DoorPivot/Handle"]:
			var mi: MeshInstance3D = spot.get_node_or_null(path) as MeshInstance3D
			if mi != null:
				mi.material_override = glow
				mi.add_to_group(&"palette_amber_glow")


## Sektionscodes groß auf den Boden (Orientierung von oben, Art Direction 2.2).
static func _build_section_codes(level: SliceLevel) -> void:
	for key: Variant in level.theme.section_codes:
		if not level.layout.rooms.has(key):
			continue
		var r: Rect2i = level.layout.rooms[key] as Rect2i
		var label := Label3D.new()
		label.name = "SectionCode_%s" % key
		label.text = String(level.theme.section_codes[key])
		label.font_size = level.section_code_font_size
		label.pixel_size = level.section_code_pixel_size
		label.modulate = level.section_code_color
		label.outline_size = 0
		label.shaded = true
		label.double_sided = false
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		level.add_child(label)
		var cs: float = level.layout.cell_size
		var long_x: bool = r.size.x >= r.size.y
		var z: float = (r.end.y - minf(CODE_EDGE_OFFSET, r.size.y * 0.5)) * cs
		label.position = Vector3((r.position.x + r.size.x * 0.5) * cs, CODE_HEIGHT, z)
		label.rotation_degrees = Vector3(-90.0, 0.0 if long_x else 90.0, 0.0)


## Laufweg-Streifen entlang der Korridore (helle, abgenutzte Farbe).
static func _build_walkways(level: SliceLevel) -> void:
	if _walkway_material == null:
		_walkway_material = StandardMaterial3D.new()
		_walkway_material.roughness = 0.75
	_walkway_material.albedo_color = level.walkway_color
	var cs: float = level.layout.cell_size
	for key: String in level.get_room_keys():
		if not key.begins_with(CORRIDOR_PREFIX):
			continue
		var r: Rect2i = level.layout.rooms[key] as Rect2i
		var along_x: bool = r.size.x >= r.size.y
		var length: float = (r.size.x if along_x else r.size.y) * cs
		var across: float = (r.size.y if along_x else r.size.x) * cs
		var center := Vector3((r.position.x + r.size.x * 0.5) * cs, WALKWAY_HEIGHT, (r.position.y + r.size.y * 0.5) * cs)
		for side: float in [-1.0, 1.0]:
			var offset: float = side * (across * 0.5 - level.walkway_inset)
			var strip: MeshInstance3D = _box(Vector3(length, 0.004, level.walkway_width) if along_x else Vector3(level.walkway_width, 0.004, length), _walkway_material)
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			strip.name = "Walkway"
			level.add_child(strip)
			strip.position = center + (Vector3(0.0, 0.0, offset) if along_x else Vector3(offset, 0.0, 0.0))
