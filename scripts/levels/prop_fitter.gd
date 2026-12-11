class_name PropFitter
extends RefCounted
## Setzt ein PropDefinition-Objekt so zusammen, dass seine Unterkante mittig auf dem
## Ursprung steht und es in die Zielgröße passt.
## Aufbau: Holder (Position/Drehung im Level) -> Scaler (Maßstab) -> Pivot (Achsenkorrektur) -> Instanz.

const MIN_EXTENT: float = 0.001


static func build(def: PropDefinition) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Prop"
	var scaler := Node3D.new()
	holder.add_child(scaler)
	var pivot := Node3D.new()
	scaler.add_child(pivot)
	pivot.rotation_degrees = def.rotation_degrees
	var instance: Node3D = def.scene.instantiate() as Node3D
	pivot.add_child(instance)
	if def.palette_remap:
		PaletteRemap.apply(instance, def.palette_tint)
	var box: AABB = _bounds(instance, pivot.transform)
	var factor := Vector3.ONE
	for axis: int in 3:
		if box.size[axis] > MIN_EXTENT and def.size[axis] > MIN_EXTENT:
			factor[axis] = def.size[axis] / box.size[axis]
	if def.keep_aspect:
		var uniform: float = INF
		for axis: int in 3:
			if box.size[axis] > MIN_EXTENT and def.size[axis] > MIN_EXTENT:
				uniform = minf(uniform, factor[axis])
		if uniform == INF:
			uniform = 1.0
		factor = Vector3(uniform, uniform, uniform)
	scaler.scale = factor
	var center: Vector3 = box.get_center()
	pivot.position = Vector3(-center.x, -box.position.y, -center.z)
	return holder


## Umgebende Box aller Meshes unter `node` im Koordinatensystem von `parent_xf`.
static func _bounds(node: Node, parent_xf: Transform3D) -> AABB:
	var result := AABB()
	var first: bool = true
	var stack: Array[Array] = [[node, parent_xf]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var n: Node = entry[0] as Node
		var xf: Transform3D = entry[1] as Transform3D
		if n is Node3D:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var b: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
			result = b if first else result.merge(b)
			first = false
		for child: Node in n.get_children():
			stack.append([child, xf])
	return result
