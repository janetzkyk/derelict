extends SceneTree
## Vorschaubilder der eigenen Modelle (nur Werkzeug). Rendert jedes Mesh aus
## assets/models/derelict/meshes/ schräg von vorn-oben und speichert ein PNG.
## Aufruf (nicht headless): godot --path . --resolution 960x720 -s res://tools/model_preview.gd -- --out=C:/tmp/previews

const MESH_DIR: String = "res://assets/models/derelict/meshes/"
## Name -> zusätzliche Meshes im selben Bild und deren Versatz.
const GROUPS: Dictionary = {
	"cryo_pod_body": [["cryo_pod_lid", Vector3(0.42, 0.68, 0.15)], ["cryo_pod_occupant", Vector3.ZERO]],
}
const SKIP: Array[String] = ["cryo_pod_lid", "cryo_pod_occupant"]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = "user://previews"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.08, 0.08, 0.09)
	env.environment.ambient_light_color = Color(0.35, 0.35, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	root.add_child(floor_mesh)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for file: String in DirAccess.get_files_at(MESH_DIR):
		if not file.ends_with(".res") or SKIP.has(file.get_basename()):
			continue
		var holder := Node3D.new()
		root.add_child(holder)
		var mesh: ArrayMesh = load(MESH_DIR + file) as ArrayMesh
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		holder.add_child(mi)
		for extra: Array in GROUPS.get(file.get_basename(), []):
			var e := MeshInstance3D.new()
			e.mesh = load(MESH_DIR + String(extra[0]) + ".res") as ArrayMesh
			e.position = extra[1] as Vector3
			holder.add_child(e)
		var box: AABB = mesh.get_aabb()
		var size: float = box.size.length()
		var center: Vector3 = box.get_center()
		cam.position = center + Vector3(0.75, 0.8, 1.0).normalized() * size * 1.15
		cam.look_at(center)
		for i: int in 8:
			await process_frame
		var img: Image = root.get_texture().get_image()
		img.save_png(out.path_join(file.get_basename() + ".png"))
		holder.queue_free()
		await process_frame
	quit()
