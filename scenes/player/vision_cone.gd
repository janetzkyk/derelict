class_name VisionCone
extends Node
## 100°-Sichtkegel mit Sichtlinie. Alles außerhalb der sichtbaren Fläche (Zone C, Art
## Direction 5.2) dunkelt ein Bildschirm-Overlay auf ca. 12 % ab und entsättigt es; der
## Kegelrand ist über `soft_edge_deg` weich. Knoten in der Gruppe `hidden_outside_vision` werden
## ausgeblendet, wenn sie außerhalb des Kegels oder hinter einem Hindernis liegen.
##
## Die Raycasts laufen in _physics_process(); _process() projiziert nur noch die Trefferpunkte
## mit der aktuellen Kamera auf den Bildschirm (billig).
##
## Die sichtbare Fläche wird zweimal gezeichnet: einmal auf Bodenhöhe und einmal auf
## `top_height`. Jeder Umriss hat eine einheitliche Höhe und bleibt dadurch sternförmig um
## den Spieler (ein Umriss mit gemischten Höhen konnte sich in Türrahmen selbst schneiden und
## ließ die Maske ausfallen). Zusammen beleuchten sie auch die Wandflächen.

## Welt + Interactable (Türen, Spinde) verdecken die Sicht.
const VISION_MASK: int = 1 | (1 << 3)
## Mindestabstand zweier projizierter Punkte (Pixel²), sonst wird der Punkt verworfen.
const MIN_POINT_DISTANCE_SQ: float = 0.25
const MIN_POLYGON_POINTS: int = 3
## Prüfpunkt-Höhe über dem Ursprung eines ausgeblendeten Objekts.
const OBJECT_CHECK_HEIGHT: float = 1.0

@export var cone_angle_deg: float = 100.0
@export var view_distance: float = 26.0
@export var near_radius: float = 1.4
## Zone C: Resthelligkeit und Restsättigung außerhalb des Sichtkegels.
@export_range(0.0, 1.0, 0.01) var outside_brightness: float = 0.12
@export_range(0.0, 1.0, 0.01) var outside_saturation: float = 0.15
## Weicher Übergang am Kegelrand in Grad (Art Direction: 6-8°).
@export var soft_edge_deg: float = 7.0
@export var cone_step_deg: float = 1.5
@export var outside_step_deg: float = 12.0
@export var ray_height: float = 1.0
## Trefferpunkte werden so weit in die Wand geschoben, damit Wandflächen sichtbar bleiben.
@export var wall_inset: float = 0.25
@export var mask_scale: float = 0.5
## Höhe des zweiten (oberen) Sichtumrisses, beleuchtet die Wandflächen.
@export var top_height: float = 2.0

var player: Player = null
var enabled: bool = true
## Anzahl ungültiger Umrisse (für Tests; der letzte gültige Umriss bleibt dann stehen).
var failed_polygons: int = 0

var _hits: PackedVector3Array = PackedVector3Array()
var _visible_objects: Dictionary = {}

@onready var _viewport: SubViewport = $MaskViewport
@onready var _background: ColorRect = $MaskViewport/Background
@onready var _holder: Node2D = $MaskViewport/Holder
@onready var _floor_polygon: Polygon2D = $MaskViewport/Holder/FloorPolygon
@onready var _polygon: Polygon2D = $MaskViewport/Holder/TopPolygon
@onready var _overlay: ColorRect = $OverlayLayer/Overlay


func _ready() -> void:
	process_priority = 10
	_holder.scale = Vector2.ONE * mask_scale
	var mat: ShaderMaterial = _overlay.material as ShaderMaterial
	mat.set_shader_parameter(&"mask", _viewport.get_texture())
	mat.set_shader_parameter(&"outside_brightness", outside_brightness)
	mat.set_shader_parameter(&"outside_saturation", outside_saturation)
	mat.set_shader_parameter(&"half_angle", deg_to_rad(cone_angle_deg * 0.5))
	mat.set_shader_parameter(&"soft_angle", deg_to_rad(soft_edge_deg))
	mat.set_shader_parameter(&"near_radius", near_radius)


func _physics_process(_delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.is_dead:
		return
	if not player.is_hidden():
		update_hits()
	_update_hidden_objects()


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	_resize_mask()
	_overlay.visible = enabled and not player.is_dead and not player.is_hidden()
	if _overlay.visible:
		update_polygon(cam)
	for node: Variant in _visible_objects:
		if is_instance_valid(node):
			(node as Node3D).visible = bool(_visible_objects[node]) or RunState.debug_view or not enabled


## Liegt ein Weltpunkt im Kegel (oder sehr nah) und in freier Sichtlinie?
func can_see_point(point: Vector3, exclude: Array[RID] = []) -> bool:
	var origin: Vector3 = _eye()
	var to: Vector3 = point - origin
	var flat: Vector3 = Vector3(to.x, 0.0, to.z)
	var d: float = flat.length()
	if d > view_distance:
		return false
	if d > near_radius:
		var angle: float = rad_to_deg(player.look_direction.angle_to(flat.normalized()))
		if angle > cone_angle_deg * 0.5:
			return false
	var ex: Array[RID] = [player.get_rid()]
	ex.append_array(exclude)
	var query := PhysicsRayQueryParameters3D.create(origin, point, VISION_MASK, ex)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Raycasts im Kegel und im Nahbereich (läuft im Physik-Schritt).
func update_hits() -> void:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var origin: Vector3 = _eye()
	var look_angle: float = atan2(player.look_direction.z, player.look_direction.x)
	# Umriss um die halbe weiche Kante breiter; der Shader blendet über die Kante aus.
	var half: float = deg_to_rad(cone_angle_deg * 0.5 + soft_edge_deg * 0.5)
	var hits := PackedVector3Array()
	var steps: int = maxi(2, ceili(rad_to_deg(2.0 * half) / cone_step_deg))
	for i: int in steps + 1:
		hits.append(_cast(space, origin, look_angle + lerpf(-half, half, float(i) / float(steps)), view_distance))
	var outside: float = TAU - 2.0 * half
	var near_steps: int = maxi(2, ceili(rad_to_deg(outside) / outside_step_deg))
	for i: int in range(1, near_steps):
		hits.append(_cast(space, origin, look_angle + half + outside * float(i) / float(near_steps), near_radius))
	_hits = hits


## Projiziert die letzten Trefferpunkte mit der Kamera in die Maske.
func update_polygon(cam: Camera3D) -> void:
	if _hits.is_empty():
		return
	# Höhen relativ zum Boden unter dem Spieler (Decks, P3-02); auf einem Deck wie bisher 0 und top_height.
	var floor_y: float = Decks.floor_y(Decks.index_at(player.global_position))
	_set_polygon(_floor_polygon, _project(cam, _hits, floor_y))
	_set_polygon(_polygon, _project(cam, _hits, floor_y + top_height))
	_update_shader_view(cam)


## Kamera-Ebene und Blickrichtung an den Overlay-Shader (weiche Winkelkante).
func _update_shader_view(cam: Camera3D) -> void:
	var mat: ShaderMaterial = _overlay.material as ShaderMaterial
	var size: Vector2 = get_viewport().get_visible_rect().size
	var p00: Vector3 = cam.project_position(Vector2.ZERO, 1.0)
	mat.set_shader_parameter(&"angular_enabled", true)
	mat.set_shader_parameter(&"cam_origin", cam.global_position)
	mat.set_shader_parameter(&"plane_origin", p00)
	mat.set_shader_parameter(&"plane_dx", cam.project_position(Vector2(size.x, 0.0), 1.0) - p00)
	mat.set_shader_parameter(&"plane_dy", cam.project_position(Vector2(0.0, size.y), 1.0) - p00)
	mat.set_shader_parameter(&"floor_height", player.global_position.y)
	mat.set_shader_parameter(&"player_xz", Vector2(player.global_position.x, player.global_position.z))
	var look := Vector2(player.look_direction.x, player.look_direction.z)
	mat.set_shader_parameter(&"look_dir", look.normalized() if look.length_squared() > 0.0 else Vector2(0.0, -1.0))


func _eye() -> Vector3:
	return player.global_position + Vector3(0.0, ray_height, 0.0)


func _resize_mask() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var mask_size: Vector2i = Vector2i(maxi(1, int(screen.x * mask_scale)), maxi(1, int(screen.y * mask_scale)))
	if _viewport.size != mask_size:
		_viewport.size = mask_size
		_background.size = Vector2(mask_size)
		(_overlay.material as ShaderMaterial).set_shader_parameter(&"texel", Vector2(1.0 / mask_size.x, 1.0 / mask_size.y))


## Strahl in der Horizontalen; liefert den (in die Wand geschobenen) Trefferpunkt oder den Endpunkt.
func _cast(space: PhysicsDirectSpaceState3D, origin: Vector3, angle: float, radius: float) -> Vector3:
	var dir: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var end: Vector3 = origin + dir * radius
	var query := PhysicsRayQueryParameters3D.create(origin, end, VISION_MASK, [player.get_rid()])
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return end
	return (hit["position"] as Vector3) + dir * wall_inset


func _project(cam: Camera3D, points: PackedVector3Array, height: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector3 in points:
		var s: Vector2 = cam.unproject_position(Vector3(p.x, height, p.z))
		if out.is_empty() or out[out.size() - 1].distance_squared_to(s) > MIN_POINT_DISTANCE_SQ:
			out.append(s)
	return out


func _set_polygon(target: Polygon2D, points: PackedVector2Array) -> void:
	if points.size() >= MIN_POLYGON_POINTS and not Geometry2D.triangulate_polygon(points).is_empty():
		target.polygon = points
	else:
		failed_polygons += 1   # alten Umriss behalten, statt schwarz zu werden


## Prüft im Physik-Schritt, welche Objekte gesehen werden; _process() setzt dann `visible`.
func _update_hidden_objects() -> void:
	_visible_objects.clear()
	for node: Node in get_tree().get_nodes_in_group(&"hidden_outside_vision"):
		var n3: Node3D = node as Node3D
		if n3 == null:
			continue
		var point: Vector3 = n3.global_position + Vector3(0.0, OBJECT_CHECK_HEIGHT, 0.0)
		var exclude: Array[RID] = []
		if n3 is CollisionObject3D:
			exclude.append((n3 as CollisionObject3D).get_rid())
		var seen: bool
		if Decks.index_at(n3.global_position) != Decks.index_at(player.global_position):
			# Anderes Deck (Schiff, P3-02): nie sichtbar. Sonst schwebte z. B. der Lauscher vom
			# Deck darüber scheinbar in den Wänden des eigenen Decks.
			seen = false
		elif player.is_hidden():
			seen = _seen_from_locker(point, exclude)
		else:
			seen = can_see_point(point, exclude)
		_visible_objects[n3] = seen


## Aus dem Spind sieht der Spieler, was die Ego-Kamera sieht (mit Sichtlinie durch die Tür).
func _seen_from_locker(point: Vector3, exclude: Array[RID]) -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or not cam.is_position_in_frustum(point):
		return false
	if cam.global_position.distance_to(point) > view_distance:
		return false
	# Die Kamera sitzt jetzt im Spind: dessen eigene Kollisionsbox verdeckt nichts.
	if player.hiding_spot != null:
		exclude.append(player.hiding_spot.get_body_rid())
	var query := PhysicsRayQueryParameters3D.create(cam.global_position, point, VISION_MASK, exclude)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Für Zwischensequenzen wie den Jumpscare (Baum pausiert, andere Kamera): Overlay weg,
## ausgeblendete Objekte (das Alien) sichtbar. `false` gibt die Steuerung an _process zurück.
func suspend(on: bool) -> void:
	enabled = not on
	_overlay.visible = not on and player != null and not player.is_dead and not player.is_hidden()
	if on:
		for node: Node in get_tree().get_nodes_in_group(&"hidden_outside_vision"):
			if node is Node3D:
				(node as Node3D).visible = true
