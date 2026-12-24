class_name GfxBuildings
extends RefCounted
## Cartoon (Clash-of-Clans style) 3D buildings built from primitives. All sizes in metres.

const STONE := Color(0.72, 0.70, 0.66)
const STONE_D := Color(0.5, 0.48, 0.46)
const WOOD := Color(0.55, 0.36, 0.18)
const WOOD_D := Color(0.38, 0.24, 0.12)
const ROOF := Color(0.78, 0.25, 0.2)
const HAY := Color(0.9, 0.76, 0.3)


static func _m(c: Color, r: float = 0.85) -> StandardMaterial3D:
	return Gfx.mat(c, r)


static func _roof(p: Node3D, pos: Vector3, w: float, h: float, col: Color) -> void:
	Gfx.add(p, Gfx.cyl(0.0, w * 0.72, h, 4), _m(col), pos, Vector3(0, 45, 0))


static func _flag(p: Node3D, pos: Vector3, col: Color, h: float = 2.2) -> void:
	Gfx.add(p, Gfx.cyl(0.05, 0.05, h, 5), _m(WOOD_D), pos + Vector3(0, h * 0.5, 0))
	Gfx.add(p, Gfx.box(Vector3(0.9, 0.55, 0.05)), _m(col), pos + Vector3(0.47, h - 0.3, 0))


static func _tower(p: Node3D, pos: Vector3, r: float, h: float, cap: Color) -> void:
	Gfx.add(p, Gfx.cyl(r, r * 1.08, h, 10), _m(STONE), pos + Vector3(0, h * 0.5, 0))
	Gfx.add(p, Gfx.cyl(r * 1.2, r * 1.2, 0.25, 10), _m(STONE_D), pos + Vector3(0, h, 0))
	Gfx.add(p, Gfx.cyl(0.0, r * 1.35, r * 1.8, 10), _m(cap), pos + Vector3(0, h + r * 0.9 + 0.12, 0))


static func make(id: String, level: int, civ_col: Color) -> Node3D:
	var n := Node3D.new()
	var tier := clampi((level - 1) / 3, 0, 3)   # 0..3
	match id:
		"town_hall": _town_hall(n, level, tier, civ_col)
		"farm": _farm(n, level, tier)
		"lumber": _lumber(n, level, tier)
		"mine": _mine(n, level, tier)
		"barracks": _barracks(n, level, tier, civ_col)
		"forge": _forge(n, level, tier)
		"fortress": _fortress(n, level, tier, civ_col)
	return n


static func _town_hall(n: Node3D, lvl: int, tier: int, civ: Color) -> void:
	var s := 1.0 + 0.03 * lvl
	Gfx.add(n, Gfx.box(Vector3(6.0 * s, 2.0, 6.0 * s)), _m(STONE), Vector3(0, 1.0, 0))
	Gfx.add(n, Gfx.box(Vector3(6.3 * s, 0.3, 6.3 * s)), _m(STONE_D), Vector3(0, 2.1, 0))
	Gfx.add(n, Gfx.box(Vector3(3.4, 3.2 + tier * 0.7, 3.4)), _m(Color(0.78, 0.75, 0.7)), Vector3(0, 3.7 + tier * 0.35, 0))
	_roof(n, Vector3(0, 5.3 + tier * 0.7 + 1.1, 0), 3.8, 2.2, civ)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_tower(n, Vector3(sx * 3.0 * s, 2.2, sz * 3.0 * s), 0.8, 2.0 + tier * 0.4, civ)
	Gfx.add(n, Gfx.box(Vector3(1.3, 1.6, 0.2)), _m(WOOD_D), Vector3(0, 0.8, 3.02 * s))
	Gfx.add(n, Gfx.cyl(0.65, 0.65, 0.2, 10), _m(WOOD_D), Vector3(0, 1.6, 3.02 * s), Vector3(90, 0, 0))
	_flag(n, Vector3(0, 6.4 + tier * 0.7 + 1.0, 0), Color(0.95, 0.8, 0.2), 2.4)


static func _farm(n: Node3D, lvl: int, tier: int) -> void:
	Gfx.add(n, Gfx.box(Vector3(3.4, 2.0, 2.8)), _m(Color(0.75, 0.3, 0.22)), Vector3(-1.2, 1.0, -1.4))
	_roof(n, Vector3(-1.2, 2.0 + 0.9, -1.4), 3.6, 1.8, WOOD)
	Gfx.add(n, Gfx.box(Vector3(1.0, 1.4, 0.15)), _m(WOOD_D), Vector3(-1.2, 0.7, 0.03))
	var fields := 1 + tier
	for i in range(fields):
		var ox := 2.2 + (i % 2) * 3.0
		var oz := -2.0 + (i / 2) * 3.4
		Gfx.add(n, Gfx.box(Vector3(2.7, 0.12, 3.0)), _m(Color(0.5, 0.33, 0.18)), Vector3(ox, 0.06, oz))
		for r in range(4):
			Gfx.add(n, Gfx.box(Vector3(0.4, 0.5, 2.6)), _m(HAY), Vector3(ox - 0.95 + r * 0.63, 0.35, oz))
	Gfx.add(n, Gfx.cyl(0.9, 0.9, 0.9, 10), _m(HAY), Vector3(-3.2, 0.45, 1.2))
	Gfx.add(n, Gfx.cyl(0.9, 0.9, 0.9, 10), _m(HAY), Vector3(-2.0, 0.45, 1.9))


static func _lumber(n: Node3D, lvl: int, tier: int) -> void:
	Gfx.add(n, Gfx.box(Vector3(3.2, 1.6, 2.6)), _m(WOOD), Vector3(0, 0.8, -0.6))
	Gfx.add(n, Gfx.box(Vector3(3.8, 0.3, 3.2)), _m(Color(0.6, 0.25, 0.2)), Vector3(0, 1.9, -0.6), Vector3(0, 0, 0))
	for p in [-1.6, 1.6]:
		Gfx.add(n, Gfx.cyl(0.12, 0.12, 1.8, 6), _m(WOOD_D), Vector3(p, 0.9, 0.9))
	Gfx.add(n, Gfx.box(Vector3(3.8, 0.25, 1.6)), _m(Color(0.6, 0.25, 0.2)), Vector3(0, 1.8, 0.9))
	var piles := 2 + tier
	for i in range(piles):
		for k in range(3):
			Gfx.add(n, Gfx.cyl(0.32, 0.32, 2.2, 8), _m(Color(0.62, 0.42, 0.22)), Vector3(2.6 + i * 0.0, 0.32 + k * 0.5, -1.2 + i * 0.8), Vector3(0, 90, 90))
	Gfx.add(n, Gfx.cyl(0.6, 0.6, 0.5, 8), _m(Color(0.7, 0.5, 0.3)), Vector3(-2.6, 0.25, 1.6))
	Gfx.add(n, Gfx.box(Vector3(0.12, 0.7, 0.5)), _m(Color(0.7, 0.72, 0.76)), Vector3(-2.6, 0.85, 1.6), Vector3(0, 0, 25))


static func _mine(n: Node3D, lvl: int, tier: int) -> void:
	Gfx.add(n, Gfx.sph(3.2, 0.7, 10), _m(Color(0.55, 0.52, 0.5)), Vector3(0, 0.6, -0.8))
	Gfx.add(n, Gfx.sph(1.8, 0.8, 8), _m(Color(0.6, 0.57, 0.54)), Vector3(2.4, 0.4, -1.4))
	Gfx.add(n, Gfx.box(Vector3(1.8, 1.7, 0.6)), _m(Color(0.08, 0.07, 0.08)), Vector3(0, 0.85, 1.35))
	for sx in [-1, 1]:
		Gfx.add(n, Gfx.box(Vector3(0.3, 2.0, 0.3)), _m(WOOD), Vector3(sx * 1.05, 1.0, 1.6))
	Gfx.add(n, Gfx.box(Vector3(2.6, 0.3, 0.4)), _m(WOOD), Vector3(0, 2.0, 1.6))
	Gfx.add(n, Gfx.box(Vector3(1.0, 0.6, 0.8)), _m(Color(0.4, 0.4, 0.45)), Vector3(2.0, 0.45, 2.2))
	var gold := Gfx.mat(Color(1.0, 0.8, 0.2), 0.35, 0.4)
	for i in range(2 + tier * 2):
		Gfx.add(n, Gfx.sph(0.22, 1.0, 6), gold, Vector3(1.75 + (i % 3) * 0.25, 0.85 + (i / 3) * 0.2, 2.1 + (i % 2) * 0.2))


static func _barracks(n: Node3D, lvl: int, tier: int, civ: Color) -> void:
	var tents := 2 + tier
	for i in range(tents):
		var a := float(i) / float(tents) * TAU
		var pos := Vector3(cos(a) * 2.4, 0, sin(a) * 2.0) if tents > 1 else Vector3.ZERO
		Gfx.add(n, Gfx.cyl(0.0, 1.8, 2.8, 6), _m(civ.lerp(Color.WHITE, 0.15)), pos + Vector3(0, 1.4, 0))
		Gfx.add(n, Gfx.box(Vector3(0.9, 1.2, 0.1)), _m(Color(0.1, 0.08, 0.08)), pos + Vector3(0, 0.6, 1.2).rotated(Vector3.UP, 0.0) * 1.0)
	Gfx.add(n, Gfx.box(Vector3(2.4, 0.2, 0.5)), _m(WOOD), Vector3(0, 1.1, 0.0))
	for sx in [-1, 1]:
		Gfx.add(n, Gfx.cyl(0.07, 0.07, 1.2, 5), _m(WOOD_D), Vector3(sx * 1.1, 0.6, 0.0))
	for k in range(3):
		Gfx.add(n, Gfx.cyl(0.04, 0.04, 1.8, 4), _m(Color(0.75, 0.77, 0.8)), Vector3(-0.7 + k * 0.7, 1.7, 0.0))
	_flag(n, Vector3(0, 0, 0), civ, 3.6 + tier * 0.4)


static func _forge(n: Node3D, lvl: int, tier: int) -> void:
	Gfx.add(n, Gfx.box(Vector3(3.6, 2.0, 3.0)), _m(STONE_D), Vector3(0, 1.0, -0.4))
	Gfx.add(n, Gfx.box(Vector3(4.0, 0.3, 3.4)), _m(Color(0.3, 0.3, 0.34)), Vector3(0, 2.15, -0.4))
	Gfx.add(n, Gfx.box(Vector3(0.9, 2.4 + tier * 0.4, 0.9)), _m(STONE), Vector3(1.2, 3.2, -1.2))
	Gfx.add(n, Gfx.box(Vector3(1.6, 1.2, 0.2)), _m(Color(1.0, 0.45, 0.1), 0.4), Vector3(-0.5, 0.9, 1.12))
	Gfx.add(n, Gfx.box(Vector3(0.9, 0.5, 0.6)), _m(Color(0.25, 0.25, 0.28), 0.4), Vector3(1.3, 0.45, 2.0))
	Gfx.add(n, Gfx.box(Vector3(0.5, 0.3, 0.4)), _m(Color(0.3, 0.3, 0.33), 0.4), Vector3(1.3, 0.85, 2.0))
	for i in range(tier + 1):
		Gfx.add(n, Gfx.box(Vector3(0.15, 1.4, 0.05)), _m(Color(0.75, 0.77, 0.8)), Vector3(-2.3 + i * 0.4, 1.2, 1.0))


static func _fortress(n: Node3D, lvl: int, tier: int, civ: Color) -> void:
	var w := 9.0
	for sz in [-1, 1]:
		Gfx.add(n, Gfx.box(Vector3(w, 2.4, 0.9)), _m(STONE), Vector3(0, 1.2, sz * 3.5))
		for k in range(7):
			Gfx.add(n, Gfx.box(Vector3(0.7, 0.5, 1.0)), _m(STONE), Vector3(-3.9 + k * 1.3, 2.65, sz * 3.5))
	for sx in [-1, 1]:
		Gfx.add(n, Gfx.box(Vector3(0.9, 2.4, 7.0)), _m(STONE), Vector3(sx * 4.0, 1.2, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_tower(n, Vector3(sx * 4.0, 0, sz * 3.5), 1.15, 3.8 + tier * 0.6, civ)
	Gfx.add(n, Gfx.box(Vector3(4.0, 4.0 + tier * 0.6, 3.0)), _m(Color(0.76, 0.73, 0.68)), Vector3(0, 2.0 + tier * 0.3, -0.3))
	_roof(n, Vector3(0, 4.3 + tier * 0.6 + 1.0, -0.3), 4.2, 2.0, civ)
	_flag(n, Vector3(0, 6.2 + tier * 0.6 + 1.2, -0.3), Color(0.95, 0.8, 0.2), 2.4)


## Empty construction plot (level 0).
static func plot() -> Node3D:
	var n := Node3D.new()
	Gfx.add(n, Gfx.box(Vector3(6.0, 0.12, 6.0)), _m(Color(0.62, 0.5, 0.34)), Vector3(0, 0.06, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Gfx.add(n, Gfx.cyl(0.12, 0.12, 0.9, 5), _m(WOOD), Vector3(sx * 2.8, 0.45, sz * 2.8))
	Gfx.add(n, Gfx.box(Vector3(5.8, 0.12, 0.1)), _m(WOOD), Vector3(0, 0.8, 2.8))
	Gfx.add(n, Gfx.box(Vector3(5.8, 0.12, 0.1)), _m(WOOD), Vector3(0, 0.8, -2.8))
	Gfx.add(n, Gfx.box(Vector3(0.1, 0.12, 5.8)), _m(WOOD), Vector3(2.8, 0.8, 0))
	Gfx.add(n, Gfx.box(Vector3(0.1, 0.12, 5.8)), _m(WOOD), Vector3(-2.8, 0.8, 0))
	Gfx.add(n, Gfx.cyl(0.9, 0.9, 0.3, 8), _m(Color(0.95, 0.8, 0.2), 0.5), Vector3(0, 0.3, 0))
	return n
