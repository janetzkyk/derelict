class_name ProcMesh
extends RefCounted
## Baukasten für selbst gebaute Modelle (Kryokammer, Rettungskapsel, Maschinen, Kleinteile).
## Sammelt Dreiecke je Material und erzeugt daraus ein ArrayMesh mit einer Fläche pro Material.
## Formen: gefaste Kiste, Drehkörper (Profil um eine Achse), Zylinder zwischen zwei Punkten.
## Die Werkzeuge in tools/model_build.gd speichern die Meshes als Dateien (kein Aufbau zur Laufzeit).
##
## Wicklung: Godot zeigt Dreiecke, deren Normale -(b-a)x(c-a) ist; `_tri` dreht die Reihenfolge
## passend zur gewünschten Normale, damit die Aufrufer sich nicht darum kümmern müssen.

const DEFAULT_SEGMENTS: int = 24
## UV-Maßstab: 1 UV-Einheit pro Meter (Kachel-Texturen der Palette).
const UV_SCALE: float = 1.0
const EPSILON: float = 0.000001

var _tools: Dictionary = {}
var _order: Array[Material] = []


## Gefaste Kiste (Kantenfase `bevel` in Metern) mit Mittelpunkt `center` im Raum von `xf`.
func box(mat: Material, center: Vector3, size: Vector3, bevel: float = 0.02, xf: Transform3D = Transform3D.IDENTITY) -> void:
	var st: SurfaceTool = _st(mat)
	var h: Vector3 = size * 0.5
	var b: float = clampf(bevel, 0.0, minf(h.x, minf(h.y, h.z)) * 0.95)
	var x2: Transform3D = xf * Transform3D(Basis.IDENTITY, center)
	var inner: Vector3 = h - Vector3(b, b, b)
	# Flächen
	for axis: int in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u: int = (axis + 1) % 3
			var v: int = (axis + 2) % 3
			var pts: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = s * h[axis]
				p[u] = corner.x * inner[u]
				p[v] = corner.y * inner[v]
				pts.append(p)
			_quad(st, x2, pts, n)
	if b <= 0.0:
		return
	# Kanten (zwischen zwei Flächen)
	for i: int in 3:
		for j: int in range(i + 1, 3):
			var k: int = 3 - i - j
			for si: float in [-1.0, 1.0]:
				for sj: float in [-1.0, 1.0]:
					var n := Vector3.ZERO
					n[i] = si
					n[j] = sj
					var a := Vector3.ZERO
					a[i] = si * h[i]
					a[j] = sj * inner[j]
					var c := Vector3.ZERO
					c[i] = si * inner[i]
					c[j] = sj * h[j]
					var a0: Vector3 = a
					var a1: Vector3 = a
					var c0: Vector3 = c
					var c1: Vector3 = c
					a0[k] = -inner[k]
					a1[k] = inner[k]
					c0[k] = -inner[k]
					c1[k] = inner[k]
					_quad(st, x2, [a0, a1, c1, c0], n.normalized())
	# Ecken
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				var p0 := Vector3(sx * h.x, sy * inner.y, sz * inner.z)
				var p1 := Vector3(sx * inner.x, sy * h.y, sz * inner.z)
				var p2 := Vector3(sx * inner.x, sy * inner.y, sz * h.z)
				_tri(st, x2, p0, p1, p2, s.normalized())


## Drehkörper: `profile` = Punkte (Radius, Höhe) entlang der lokalen Y-Achse von `xf`,
## von unten nach oben. Beginnt/endet das Profil bei Radius 0, ist der Körper geschlossen.
## Rundum glatt, entlang des Profils kantig (jedes Profilstück eine Facette).
func lathe(mat: Material, profile: PackedVector2Array, xf: Transform3D = Transform3D.IDENTITY,
		segments: int = DEFAULT_SEGMENTS, a0: float = 0.0, a1: float = TAU) -> void:
	var st: SurfaceTool = _st(mat)
	var nb: Basis = xf.basis.inverse().transposed()
	for i: int in profile.size() - 1:
		var p: Vector2 = profile[i]
		var q: Vector2 = profile[i + 1]
		var t: Vector2 = q - p
		if t.length() < EPSILON:
			continue
		var n2 := Vector2(t.y, -t.x).normalized()
		for s: int in segments:
			var ta: float = lerpf(a0, a1, float(s) / segments)
			var tb: float = lerpf(a0, a1, float(s + 1) / segments)
			var ca := Vector2(cos(ta), sin(ta))
			var cb := Vector2(cos(tb), sin(tb))
			var v00 := Vector3(p.x * ca.x, p.y, p.x * ca.y)
			var v01 := Vector3(p.x * cb.x, p.y, p.x * cb.y)
			var v10 := Vector3(q.x * ca.x, q.y, q.x * ca.y)
			var v11 := Vector3(q.x * cb.x, q.y, q.x * cb.y)
			var na := Vector3(n2.x * ca.x, n2.y, n2.x * ca.y)
			var nbv := Vector3(n2.x * cb.x, n2.y, n2.x * cb.y)
			var uv_a := Vector2(ta * maxf(p.x, q.x), p.y) * UV_SCALE
			var uv_b := Vector2(tb * maxf(p.x, q.x), p.y) * UV_SCALE
			var uv_c := Vector2(tb * maxf(p.x, q.x), q.y) * UV_SCALE
			var uv_d := Vector2(ta * maxf(p.x, q.x), q.y) * UV_SCALE
			var face_n: Vector3 = (na + nbv).normalized()
			if p.x > EPSILON:
				_vtri(st, xf, nb, [v00, v01, v11], [na, nbv, nbv], [uv_a, uv_b, uv_c], face_n)
			if q.x > EPSILON:
				_vtri(st, xf, nb, [v00, v11, v10], [na, nbv, na], [uv_a, uv_c, uv_d], face_n)


## Zylinder von `a` nach `b` (Radius `r`), geschlossen.
func cylinder(mat: Material, a: Vector3, b: Vector3, r: float, segments: int = 12, xf: Transform3D = Transform3D.IDENTITY) -> void:
	var length: float = a.distance_to(b)
	if length < EPSILON:
		return
	lathe(mat, PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r, length), Vector2(0, length)]),
		xf * axis_transform(a, b), segments)


## Ring (Hohlzylinder) um die Y-Achse von `xf`, z. B. Bänder um Kapseln.
func ring(mat: Material, r_in: float, r_out: float, y0: float, y1: float, xf: Transform3D = Transform3D.IDENTITY, segments: int = DEFAULT_SEGMENTS) -> void:
	lathe(mat, PackedVector2Array([Vector2(r_in, y0), Vector2(r_out, y0), Vector2(r_out, y1), Vector2(r_in, y1), Vector2(r_in, y0)]), xf, segments)


## Schlauch durch mehrere Punkte (Zylinder je Abschnitt, Kugelgelenke als kurze Zylinder).
func hose(mat: Material, points: PackedVector3Array, r: float, segments: int = 8, xf: Transform3D = Transform3D.IDENTITY) -> void:
	for i: int in points.size() - 1:
		cylinder(mat, points[i], points[i + 1], r, segments, xf)


## Transform, dessen Y-Achse von `a` nach `b` zeigt (Ursprung in `a`).
static func axis_transform(a: Vector3, b: Vector3) -> Transform3D:
	var y: Vector3 = (b - a).normalized()
	var helper: Vector3 = Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var x: Vector3 = helper.cross(y).normalized()
	var z: Vector3 = x.cross(y).normalized()
	return Transform3D(Basis(x, y, z), a)


## Abgerundetes Profil (Halbkugel-Enden) für Kapselformen entlang Y: Länge `length` gesamt.
static func capsule_profile(radius: float, length: float, end_steps: int = 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var straight: float = maxf(0.0, length - 2.0 * radius)
	for i: int in end_steps + 1:
		var t: float = float(i) / end_steps * PI * 0.5
		pts.append(Vector2(sin(t) * radius, radius - cos(t) * radius))
	for i: int in range(end_steps, -1, -1):
		var t: float = float(i) / end_steps * PI * 0.5
		pts.append(Vector2(sin(t) * radius, radius + straight + cos(t) * radius))
	return pts


## Fertiges Mesh (eine Fläche pro Material, mit Tangenten für Normal-Maps).
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for mat: Material in _order:
		var st: SurfaceTool = _tools[mat] as SurfaceTool
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh


func triangle_count() -> int:
	var total: int = 0
	for mat: Material in _order:
		total += (_tools[mat] as SurfaceTool).commit_to_arrays()[Mesh.ARRAY_VERTEX].size() / 3
	return total


func _st(mat: Material) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
		_order.append(mat)
	return _tools[mat] as SurfaceTool


func _quad(st: SurfaceTool, xf: Transform3D, pts: Array, n: Vector3) -> void:
	_tri(st, xf, pts[0], pts[1], pts[2], n)
	_tri(st, xf, pts[0], pts[2], pts[3], n)


## Flaches Dreieck mit Normale `n` (lokal); UV aus der Projektion auf die Fläche.
func _tri(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var nb: Basis = xf.basis.inverse().transposed()
	var u_axis: Vector3 = (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized()
	var v_axis: Vector3 = n.cross(u_axis).normalized()
	var uvs: Array[Vector2] = []
	for p: Vector3 in [a, b, c]:
		uvs.append(Vector2(p.dot(u_axis), p.dot(v_axis)) * UV_SCALE)
	_vtri(st, xf, nb, [a, b, c], [n, n, n], uvs, n)


## Dreieck mit Eckennormalen; Reihenfolge wird an `face_n` angepasst.
func _vtri(st: SurfaceTool, xf: Transform3D, nb: Basis, v: Array, n: Array, uv: Array, face_n: Vector3) -> void:
	var order: Array[int] = [0, 1, 2]
	var cr: Vector3 = ((v[1] as Vector3) - (v[0] as Vector3)).cross((v[2] as Vector3) - (v[0] as Vector3))
	if cr.dot(face_n) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		st.set_normal((nb * (n[i] as Vector3)).normalized())
		st.set_uv(uv[i] as Vector2)
		st.add_vertex(xf * (v[i] as Vector3))
