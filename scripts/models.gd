class_name Models
## Blocky 3D models made of boxes. Every model faces -Z and stands on y = 0.
## Nodes named Leg*/Arm* are pivots that main.gd swings while walking.

static var _materials := {}
static var _meshes := {}


static func material(color: Color, glow := false) -> StandardMaterial3D:
	var key := color.to_html() + str(glow)
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = m
	return _materials[key]


static func box(parent: Node3D, size: Vector3, at: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(color, glow)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


static func _limb(parent: Node3D, id: String, at: Vector3, size: Vector3, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = id
	pivot.position = at
	parent.add_child(pivot)
	box(pivot, size, Vector3(0, -size.y / 2.0, 0), color)
	return pivot


static func _shadow(parent: Node3D, width: float) -> void:
	box(parent, Vector3(width, 0.01, width), Vector3(0, 0.015, 0), Color(0, 0, 0, 0.4), true)


static func player() -> Node3D:
	var root := Node3D.new()
	var body := Color("3a3c44")
	var limb := Color("2c2e35")
	_shadow(root, 0.5)
	box(root, Vector3(0.36, 0.42, 0.22), Vector3(0, 0.55, 0), body)
	box(root, Vector3(0.36, 0.36, 0.36), Vector3(0, 0.95, 0), Color.WHITE)
	_limb(root, "LegL", Vector3(-0.1, 0.35, 0), Vector3(0.14, 0.35, 0.16), limb)
	_limb(root, "LegR", Vector3(0.1, 0.35, 0), Vector3(0.14, 0.35, 0.16), limb)
	_limb(root, "ArmL", Vector3(-0.24, 0.74, 0), Vector3(0.11, 0.36, 0.13), limb)
	_limb(root, "ArmR", Vector3(0.24, 0.74, 0), Vector3(0.11, 0.36, 0.13), limb)
	return root


static func monster(kind: String) -> Node3D:
	var root := Node3D.new()
	var red := Color("ff3b3b")
	match kind:
		"brute":
			var fur := Color("6a3299")
			var dark := Color("43206a")
			_shadow(root, 1.0)
			box(root, Vector3(0.9, 0.75, 0.6), Vector3(0, 0.85, 0), fur)
			box(root, Vector3(0.6, 0.5, 0.5), Vector3(0, 1.4, -0.12), fur)
			box(root, Vector3(0.44, 0.14, 0.06), Vector3(0, 1.25, -0.38), Color("35081a"))
			for i in 4:
				box(root, Vector3(0.06, 0.08, 0.04), Vector3(-0.15 + i * 0.1, 1.29, -0.42), Color("f6f0dc"))
			for side: float in [-1.0, 1.0]:
				box(root, Vector3(0.13, 0.1, 0.04), Vector3(side * 0.15, 1.5, -0.38), red, true)
				box(root, Vector3(0.1, 0.32, 0.1), Vector3(side * 0.28, 1.72, -0.1), Color("d3c49c"))
			_limb(root, "LegL", Vector3(-0.25, 0.5, 0), Vector3(0.28, 0.5, 0.32), dark)
			_limb(root, "LegR", Vector3(0.25, 0.5, 0), Vector3(0.28, 0.5, 0.32), dark)
			_limb(root, "ArmL", Vector3(-0.56, 1.15, 0), Vector3(0.24, 0.8, 0.28), dark)
			_limb(root, "ArmR", Vector3(0.56, 1.15, 0), Vector3(0.24, 0.8, 0.28), dark)
		"ghost":
			var sheet := Color(0.74, 0.93, 1.0, 0.6)
			box(root, Vector3(0.6, 0.8, 0.5), Vector3(0, 0.95, 0), sheet, true)
			for i in 3:
				box(root, Vector3(0.16, 0.25, 0.4), Vector3(-0.22 + i * 0.22, 0.43, 0), sheet, true)
			for side: float in [-1.0, 1.0]:
				box(root, Vector3(0.12, 0.18, 0.04), Vector3(side * 0.14, 1.1, -0.27), Color("120a1e"), true)
			box(root, Vector3(0.14, 0.2, 0.04), Vector3(0, 0.82, -0.27), Color("120a1e"), true)
		"slime":
			_shadow(root, 0.9)
			box(root, Vector3(0.9, 0.55, 0.9), Vector3(0, 0.3, 0), Color(0.35, 0.85, 0.3, 0.75))
			box(root, Vector3(0.45, 0.28, 0.45), Vector3(0, 0.26, 0.05), Color("1f7a2c"))
			for side: float in [-1.0, 1.0]:
				box(root, Vector3(0.16, 0.16, 0.06), Vector3(side * 0.2, 0.4, -0.46), Color("f6f0dc"), true)
				box(root, Vector3(0.07, 0.09, 0.04), Vector3(side * 0.2, 0.4, -0.5), Color("120a1e"), true)
		"spider":
			var shell := Color("2a2230")
			_shadow(root, 0.9)
			box(root, Vector3(0.5, 0.38, 0.55), Vector3(0, 0.45, 0.28), shell)
			box(root, Vector3(0.16, 0.04, 0.2), Vector3(0, 0.65, 0.28), red, true)
			box(root, Vector3(0.34, 0.28, 0.3), Vector3(0, 0.4, -0.14), shell.lightened(0.1))
			for i in 4:
				box(root, Vector3(0.05, 0.05, 0.03), Vector3(-0.11 + i * 0.073, 0.46, -0.3), red, true)
			for i in 4:
				for side: float in [-1.0, 1.0]:
					var leg := Node3D.new()
					leg.name = "Leg%s%d" % ["L" if side < 0.0 else "R", i]
					leg.position = Vector3(side * 0.15, 0.4, -0.2 + i * 0.14)
					leg.rotation.y = side * (0.45 - i * 0.3)
					root.add_child(leg)
					box(leg, Vector3(0.45, 0.06, 0.06), Vector3(side * 0.25, 0.12, 0), shell)
					box(leg, Vector3(0.06, 0.5, 0.06), Vector3(side * 0.47, -0.12, 0), shell)
		"watcher":
			var stone := Color("8a8d94")
			_shadow(root, 0.8)
			box(root, Vector3(0.7, 0.16, 0.7), Vector3(0, 0.08, 0), stone.darkened(0.3))
			box(root, Vector3(0.5, 1.0, 0.36), Vector3(0, 0.66, 0), stone)
			box(root, Vector3(0.36, 0.36, 0.36), Vector3(0, 1.35, 0), stone.lightened(0.1))
			for side: float in [-1.0, 1.0]:
				box(root, Vector3(0.1, 0.07, 0.03), Vector3(side * 0.09, 1.39, -0.19), Color("ffe98a"), true)
				box(root, Vector3(0.12, 0.12, 0.5), Vector3(side * 0.28, 1.0, -0.3), stone.darkened(0.15))
				var wing := box(root, Vector3(0.45, 0.8, 0.07), Vector3(side * 0.42, 1.1, 0.24), stone.darkened(0.1))
				wing.rotation.y = side * -0.5
		"imp":
			var skin := Color("c8342a")
			_shadow(root, 0.5)
			box(root, Vector3(0.36, 0.4, 0.26), Vector3(0, 0.8, 0), skin)
			box(root, Vector3(0.4, 0.34, 0.34), Vector3(0, 1.18, -0.03), skin.lightened(0.08))
			for side: float in [-1.0, 1.0]:
				box(root, Vector3(0.1, 0.07, 0.03), Vector3(side * 0.1, 1.2, -0.21), Color("ffe23c"), true)
				box(root, Vector3(0.07, 0.2, 0.07), Vector3(side * 0.15, 1.43, 0), Color("2a1212"))
				var wing := box(root, Vector3(0.5, 0.32, 0.04), Vector3(side * 0.4, 0.98, 0.16), Color("5a1414"))
				wing.rotation.z = side * 0.35
			_limb(root, "LegL", Vector3(-0.1, 0.62, 0), Vector3(0.11, 0.3, 0.11), skin.darkened(0.3))
			_limb(root, "LegR", Vector3(0.1, 0.62, 0), Vector3(0.11, 0.3, 0.11), skin.darkened(0.3))
	return root


static func prop(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"urn":
			box(root, Vector3(0.26, 0.3, 0.26), Vector3(0, 0.15, 0), Color("9a6a4a"))
			box(root, Vector3(0.16, 0.1, 0.16), Vector3(0, 0.35, 0), Color("7a4a2a"))
		"barrel":
			box(root, Vector3(0.36, 0.5, 0.36), Vector3(0, 0.25, 0), Color("4a6a3a"))
			box(root, Vector3(0.38, 0.06, 0.38), Vector3(0, 0.36, 0), Color("c8c03a"))
		"mushroom":
			box(root, Vector3(0.1, 0.2, 0.1), Vector3(0, 0.1, 0), Color("f0e4d0"))
			box(root, Vector3(0.3, 0.12, 0.3), Vector3(0, 0.25, 0), Color("ff5a7a"), true)
		"crystal":
			for i in 3:
				var c := box(root, Vector3(0.12, 0.5 - i * 0.12, 0.12), Vector3(-0.12 + i * 0.12, 0.2, i * 0.05), Color("9aeeff"), true)
				c.rotation.z = -0.35 + i * 0.35
		"ember":
			box(root, Vector3(0.34, 0.2, 0.3), Vector3(0, 0.1, 0), Color("2a1c1c"))
			box(root, Vector3(0.18, 0.08, 0.16), Vector3(0, 0.22, 0), Color("ff8a2c"), true)
		"books":
			var covers: Array[String] = ["a83a3a", "3a6aa8", "3a8a5a", "c09a3a"]
			for i in 4:
				var b := box(root, Vector3(0.3, 0.08, 0.22), Vector3(0, 0.04 + i * 0.08, 0), Color(covers[i]))
				b.rotation.y = i * 0.5
		"tank":
			box(root, Vector3(0.34, 0.12, 0.34), Vector3(0, 0.06, 0), Color("4a5864"))
			box(root, Vector3(0.28, 0.7, 0.28), Vector3(0, 0.47, 0), Color(0.3, 1.0, 0.7, 0.55), true)
			box(root, Vector3(0.34, 0.1, 0.34), Vector3(0, 0.87, 0), Color("4a5864"))
		"shard":
			for i in 3:
				var c := box(root, Vector3(0.14, 0.14, 0.14), Vector3(-0.15 + i * 0.15, 0.3 + i * 0.3, 0), Color("e05aff"), true)
				c.rotation = Vector3(i, i * 0.7, 0.5)
	return root


## Turns a 2D sprite into a chunky 3D object: every pixel becomes a little cube.
static func voxels(id: String, pixel := 0.05) -> Mesh:
	if _meshes.has(id):
		return _meshes[id]
	var img := Art.image(id)
	var size := Vector2(img.get_size())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var center := Vector3(x + 0.5 - size.x / 2.0, size.y / 2.0 - y - 0.5, 0) * pixel
			for n: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
				var u := Vector3(n.y, n.z, n.x) * pixel / 2.0
				var v := Vector3(n.z, n.x, n.y) * pixel / 2.0
				var o := center + n * pixel * (1.0 if n.z != 0.0 else 0.5)
				if n.x != 0.0 or n.y != 0.0:
					# Side faces are as deep as the front is thick.
					if absf(u.z) > 0.0:
						u *= 2.0
					if absf(v.z) > 0.0:
						v *= 2.0
				st.set_color(c.darkened(0.0 if n.z != 0.0 else 0.25))
				quad(st, [o - u - v, o + u - v, o + u + v, o - u + v], n)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	st.set_material(m)
	_meshes[id] = st.commit()
	return _meshes[id]


## Adds a quad that always faces along its normal, whatever order the corners come in.
static func quad(st: SurfaceTool, p: Array[Vector3], n: Vector3, uv_size := Vector2.ONE) -> void:
	var uv: Array[Vector2] = [Vector2(0, uv_size.y), uv_size, Vector2(uv_size.x, 0), Vector2.ZERO]
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])
