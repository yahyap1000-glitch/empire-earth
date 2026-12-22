extends RefCounted
## Procedural low-poly models for terrain and buildings.

static var mats := {}

static func part(parent: Node, mesh: Mesh, color: String, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	if not mats.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 1.0
		mats[color] = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mats[color]
	m.position = pos
	m.rotation_degrees = rot
	parent.add_child(m)
	return m

static func box(p: Node, size: Vector3, color: String, pos: Vector3) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return part(p, m, color, pos)

static func cone(p: Node, bottom: float, top: float, height: float, color: String, pos: Vector3, rot := Vector3.ZERO) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 8
	m.rings = 1
	part(p, m, color, pos, rot)

static func house(p: Node, at: Vector3, w: float, h: float, d: float, wall: String, roof: String) -> void:
	box(p, Vector3(w, h, d), wall, at + Vector3(0, h / 2, 0))
	var r := PrismMesh.new()
	r.size = Vector3(w + 0.2, 0.55, d + 0.2)
	part(p, r, roof, at + Vector3(0, h + 0.27, 0))
	box(p, Vector3(0.22, 0.36, 0.04), "3b2616", at + Vector3(0, 0.18, d / 2))
	for z in [-d / 4, d / 4]:
		box(p, Vector3(0.04, 0.18, 0.18), "2b3a55", at + Vector3(w / 2, h * 0.6, z))

static func person(p: Node, index: int) -> Node3D:
	var root := Node3D.new()
	p.add_child(root)
	var shirt: String = ["b03a2e", "2e5fb0", "c9a227", "6b4a8a"][index % 4]
	cone(root, 0.13, 0.08, 0.3, shirt, Vector3(0, 0.2, 0))
	var head := SphereMesh.new()
	head.radius = 0.08
	head.height = 0.16
	part(root, head, "e0ac7e", Vector3(0, 0.43, 0))
	return root

static func soldier(p: Node, type: String, at: Vector3) -> void:
	if type == "catapult":
		box(p, Vector3(0.7, 0.2, 0.5), "6b4a2b", at + Vector3(0, 0.2, 0))
		cone(p, 0.05, 0.05, 0.9, "8a6035", at + Vector3(0, 0.55, 0), Vector3(0, 0, 45))
		return
	var colors := {"spear": "2e7d4f", "sword": "b03a2e", "archer": "7a5c1e", "crossbow": "5b3a7a", "scout": "c9a227", "light": "2e5fb0", "heavy": "5a6270"}
	var lift := 0.0
	if type in ["scout", "light", "heavy"]:
		lift = 0.3
		box(p, Vector3(0.22, 0.24, 0.6), "5a3820", at + Vector3(0, 0.27, 0))
		box(p, Vector3(0.14, 0.3, 0.16), "5a3820", at + Vector3(0, 0.47, 0.32))
	var body := person(p, 0)
	body.position = at + Vector3(0, lift, 0)
	cone(body, 0.14, 0.09, 0.31, colors[type], Vector3(0, 0.2, 0))
	cone(body, 0.11, 0.0, 0.13, "9aa0a6", Vector3(0, 0.53, 0))
	if type in ["spear", "heavy", "light"]:
		box(body, Vector3(0.03, 0.8, 0.03), "8a6035", Vector3(0.16, 0.4, 0))

static func building(p: Node, type: String, level: int, at: Vector3) -> void:
	if level == 0:
		box(p, Vector3(1.5, 0.15, 1.5), "8a7a60", at + Vector3(0, 0.1, 0))
		return
	var h := 0.45 + 0.1 * level
	match type:
		"academy":
			house(p, at, 1.3, h + 0.2, 1.1, "e8e2d0", "2f4a7a")
			cone(p, 0.3, 0.3, 0.4, "e8e2d0", at + Vector3(0, h + 0.8, 0))
			cone(p, 0.36, 0.0, 0.4, "f2c84b", at + Vector3(0, h + 1.2, 0))
		"wall":
			for side in [-0.75, 0.75]:
				box(p, Vector3(1.7, h, 0.22), "9b978e", at + Vector3(0, h / 2, side))
				box(p, Vector3(0.22, h, 1.7), "9b978e", at + Vector3(side, h / 2, 0))
				for z in [-0.75, 0.75]:
					box(p, Vector3(0.36, h + 0.3, 0.36), "85817a", at + Vector3(side, (h + 0.3) / 2, z))
		"tower":
			cone(p, 0.55, 0.45, h + 1.2, "9b978e", at + Vector3(0, (h + 1.2) / 2, 0))
			cone(p, 0.65, 0.65, 0.2, "85817a", at + Vector3(0, h + 1.3, 0))
			cone(p, 0.6, 0.0, 0.7, "8c2f23", at + Vector3(0, h + 1.75, 0))
		"barracks":
			house(p, at, 1.4, h, 0.9, "9a9288", "7a2e22")
			box(p, Vector3(0.05, 1.3, 0.05), "6b4a2b", at + Vector3(0.7, 0.65, 0.65))
			box(p, Vector3(0.45, 0.28, 0.03), "c0392b", at + Vector3(0.47, 1.15, 0.65))
		"range":
			house(p, at + Vector3(-0.3, 0, -0.3), 0.8, h, 0.8, "8a6a45", "3f6b45")
			for z in [0.1, 0.55]:
				cone(p, 0.22, 0.22, 0.08, "e8e0d0", at + Vector3(0.5, 0.35, z), Vector3(0, 0, 90))
				cone(p, 0.09, 0.09, 0.1, "c0392b", at + Vector3(0.51, 0.35, z), Vector3(0, 0, 90))
		"stable":
			house(p, at + Vector3(0, 0, -0.3), 1.5, h, 0.7, "7a4a28", "c2a14a")
			for x in [-0.7, -0.23, 0.23, 0.7]:
				box(p, Vector3(0.07, 0.4, 0.07), "8a6035", at + Vector3(x, 0.2, 0.65))
			box(p, Vector3(1.5, 0.06, 0.05), "8a6035", at + Vector3(0, 0.33, 0.65))
		"siege":
			house(p, at + Vector3(-0.3, 0, -0.2), 0.8, h + 0.1, 1.0, "6e665c", "3b3b3b")
			soldier(p, "catapult", at + Vector3(0.4, 0, 0.45))
		"house":
			house(p, at, 0.9, h, 0.9, "e3d5b8", "b5652f")
		"hall":
			house(p, at + Vector3(-0.2, 0, 0.1), 1.1, h + 0.2, 1.3, "d8cbb0", "8c2f23")
			cone(p, 0.32, 0.32, h + 1.0, "a9a39a", at + Vector3(0.55, (h + 1.0) / 2, -0.45))
			cone(p, 0.45, 0.0, 0.6, "2f4a7a", at + Vector3(0.55, h + 1.3, -0.45))
		"farm":
			for i in 5:
				box(p, Vector3(1.6, 0.16, 0.14), "d9b23c", at + Vector3(0, 0.1, 0.05 + i * 0.19))
			house(p, at + Vector3(-0.3, 0, -0.45), 0.8, h, 0.6, "a0522d", "6e5a2e")
		"lumber":
			house(p, at + Vector3(-0.3, 0, -0.2), 0.9, h, 1.0, "7a5230", "4f6b35")
			for i in 3:
				cone(p, 0.11, 0.11, 1.0, "9c6b3f", at + Vector3(0.55, 0.12, -0.3 + i * 0.25), Vector3(0, 0, 90))
		"quarry":
			for i in 5:
				box(p, Vector3(0.4, 0.3, 0.4), "b9b6ae", at + Vector3(-0.5 + (i % 3) * 0.45, 0.15 + (i / 3) * 0.3, -0.3))
			box(p, Vector3(0.1, h + 0.8, 0.1), "6b4a2b", at + Vector3(0.45, (h + 0.8) / 2, 0.4))
			box(p, Vector3(0.8, 0.1, 0.1), "6b4a2b", at + Vector3(0.1, h + 0.8, 0.4))
		"iron":
			cone(p, 0.85, 0.15, h + 0.5, "5d5a57", at + Vector3(-0.1, (h + 0.5) / 2, -0.1))
			box(p, Vector3(0.45, 0.45, 0.3), "17120f", at + Vector3(-0.1, 0.22, 0.6))
			box(p, Vector3(0.35, 0.25, 0.45), "8a4a2a", at + Vector3(0.6, 0.18, 0.5))
		"market":
			for x in [-0.4, 0.4]:
				for z in [-0.4, 0.4]:
					house(p, at + Vector3(x, 0, z), 0.5, h * 0.6, 0.4, "c9a36a", "b0392f" if x == z else "2f6a9a")
		"store":
			house(p, at + Vector3(-0.15, 0, 0), 1.0, h, 1.5, "b08d5f", "5a3b28")
			for z in [-0.4, 0.0, 0.4]:
				cone(p, 0.16, 0.16, 0.35, "70451f", at + Vector3(0.62, 0.18, z))
	for i in level:
		box(p, Vector3(0.12, 0.12, 0.12), "f2c84b", at + Vector3(-0.6 + i * 0.22, 0.1, 0.85))

static func terrain(p: Node, half: int, cell: float) -> void:
	box(p, Vector3(70, 0.2, 70), "55793a", Vector3(0, -0.1, 0))
	for x in range(-half, half + 1):
		for z in range(-half, half + 1):
			box(p, Vector3(cell - 0.1, 0.04, cell - 0.1), "6f9447" if (x + z) % 2 == 0 else "688d42", Vector3(x * cell, 0.01, z * cell))
	box(p, Vector3(3.6, 0.03, 70), "c2ad78", Vector3(-11, 0.01, 0))
	box(p, Vector3(2.6, 0.04, 70), "3f7fa8", Vector3(-11, 0.02, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		var at := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(10.5, 19.0)
		if absf(at.x + 11.0) < 2.3:
			continue
		if i % 9 == 0:
			box(p, Vector3(0.7, 0.45, 0.6), "8b8984", at + Vector3(0, 0.2, 0))
			continue
		var s := rng.randf_range(0.7, 1.2)
		cone(p, 0.12 * s, 0.12 * s, 0.6 * s, "5b3d22", at + Vector3(0, 0.3 * s, 0))
		cone(p, 0.7 * s, 0.0, 1.2 * s, "2e5a2c", at + Vector3(0, 1.1 * s, 0))
		cone(p, 0.52 * s, 0.0, 1.0 * s, "3a6b33", at + Vector3(0, 1.7 * s, 0))
	for m in [Vector3(-19, 0, -6), Vector3(-17, 0, -15), Vector3(-7, 0, -19), Vector3(3, 0, -21)]:
		cone(p, 5.0, 0.0, 6.0, "77736c", m + Vector3(0, 3, 0))
		cone(p, 1.7, 0.0, 2.05, "eef1f4", m + Vector3(0, 5.0, 0))
