class_name BaseView3D
extends Node3D
## The player's village (Clash-of-Clans style): 3D ground, buildings in fixed slots, pan/zoom camera, tap picking.

signal building_tapped(id: String)

const PITCH := 55.0
const FOV := 46.0
const SLOTS := {
	"town_hall": Vector3(0, 0, 0),
	"fortress": Vector3(0, 0, -15),
	"barracks": Vector3(-13, 0, -5),
	"forge": Vector3(13, 0, -5),
	"farm": Vector3(-12, 0, 9),
	"lumber": Vector3(12, 0, 9),
	"mine": Vector3(0, 0, 14),
}
const PICK_R := 4.6

var camera: Camera3D
var target := Vector3(0, 0, -3)
var dist := 52.0
var selected := ""
var _nodes := {}
var _levels := {}
var _ring: MeshInstance3D
var _civ_col := Color(0.8, 0.2, 0.2)
var _sun: DirectionalLight3D


func setup() -> void:
	var civ := int(Save.d["civ"])
	if civ >= 0:
		_civ_col = Color(String(Cfg.data["civilizations"][civ]["color"]))
	_build_env()
	_build_ground()
	_build_props()
	_ring = Gfx.add(self, Gfx.cyl(5.0, 5.0, 0.08, 28), Gfx.mat(Color(1, 0.9, 0.3, 1.0), 0.5), Vector3(0, 0.12, 0))
	(_ring.material_override as StandardMaterial3D).emission_enabled = true
	(_ring.material_override as StandardMaterial3D).emission = Color(1, 0.85, 0.2)
	_ring.visible = false
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	refresh()
	_apply_camera()


func _build_env() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.far = 400.0
	camera.current = true
	add_child(camera)
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.32, 0.55, 0.85)
	sky.sky_horizon_color = Color(0.78, 0.88, 0.95)
	sky.ground_horizon_color = Color(0.78, 0.88, 0.95)
	sky.ground_bottom_color = Color(0.6, 0.75, 0.6)
	var s := Sky.new()
	s.sky_material = sky
	env.sky = s
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.88, 0.95)
	env.fog_density = 0.0015
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, -35, 0)
	_sun.light_energy = 0.5
	_sun.shadow_enabled = Perf.current != "PERFORMANCE"
	_sun.shadow_bias = 0.05
	_sun.shadow_normal_bias = 1.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 90.0
	add_child(_sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 140, 0)
	fill.light_energy = 0.08
	add_child(fill)


func _build_ground() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	Gfx.add(self, pm, Gfx.mat(Color(0.28, 0.56, 0.16), 1.0))
	# lighter patch under the village + dirt paths
	Gfx.add(self, Gfx.cyl(30, 30, 0.04, 40), Gfx.mat(Color(0.34, 0.62, 0.2), 1.0), Vector3(0, 0.02, 0))
	var path := Gfx.mat(Color(0.78, 0.66, 0.45), 1.0)
	for id in SLOTS.keys():
		if id == "town_hall":
			continue
		var p: Vector3 = SLOTS[id]
		var len := p.length()
		var mi := Gfx.add(self, Gfx.box(Vector3(2.2, 0.06, len)), path, p * 0.5 + Vector3(0, 0.06, 0))
		mi.rotation.y = atan2(p.x, p.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Gfx.add(self, Gfx.cyl(5.2, 5.2, 0.07, 24), path, Vector3(0, 0.07, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.8
	var names := ["pine_0", "pine_1", "oak_0", "oak_1", "oak_2", "bush_0", "bush_1", "rock_0", "rock_1"]
	var by := {}
	for i in range(170):
		var a := rng.randf() * TAU
		var r := rng.randf_range(27.0, 80.0)
		var pos := Vector3(cos(a) * r * 1.25, 0, sin(a) * r)
		var nm: String = names[rng.randi() % names.size()]
		if not by.has(nm):
			by[nm] = []
		by[nm].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.7)), pos))
	for nm in by.keys():
		var res := load("res://assets/models/%s.res" % nm) as Mesh
		if res == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = res
		mm.instance_count = by[nm].size()
		for k in range(by[nm].size()):
			mm.set_instance_transform(k, by[nm][k])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = mat
		add_child(inst)


## Rebuilds buildings whose level changed.
func refresh() -> void:
	for id in SLOTS.keys():
		var lvl := Save.building_level(id)
		if _levels.get(id, -1) == lvl:
			continue
		_levels[id] = lvl
		if _nodes.has(id):
			(_nodes[id] as Node3D).queue_free()
		var b: Node3D = GfxBuildings.make(id, lvl, _civ_col) if lvl > 0 else GfxBuildings.plot()
		b.position = SLOTS[id]
		if id == "farm" or id == "barracks":
			b.rotation_degrees.y = 20
		add_child(b)
		_nodes[id] = b
		if lvl > 0:
			var l := Label3D.new()
			l.text = str(lvl)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.pixel_size = 0.02
			l.font_size = 96
			l.outline_size = 24
			l.modulate = Color(1, 0.9, 0.35)
			l.no_depth_test = true
			l.position = Vector3(0, 8.2 if id in ["town_hall", "fortress"] else 5.6, 0)
			b.add_child(l)
		b.scale = Vector3.ONE * 0.4
		create_tween().tween_property(b, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func select(id: String) -> void:
	selected = id
	_ring.visible = id != ""
	if id != "":
		_ring.position = SLOTS[id] + Vector3(0, 0.12, 0)


func set_camera(t: Vector3, d: float) -> void:
	target = Vector3(clampf(t.x, -34, 34), 0, clampf(t.z, -30, 36))
	dist = clampf(d, 24.0, 70.0)
	_apply_camera()


func _apply_camera() -> void:
	var p := deg_to_rad(PITCH)
	camera.position = target + Vector3(0, sin(p), cos(p)) * dist
	camera.look_at(target, Vector3.UP)


func metres_per_pixel() -> float:
	var vh := float(get_viewport().get_visible_rect().size.y)
	return 2.0 * dist * tan(deg_to_rad(FOV) * 0.5) / vh


func pan(rel: Vector2) -> void:
	var k := metres_per_pixel()
	set_camera(target - Vector3(rel.x * k, 0, rel.y * k / sin(deg_to_rad(PITCH))), dist)


func screen_to_ground(sp: Vector2) -> Vector3:
	var o := camera.project_ray_origin(sp)
	var d := camera.project_ray_normal(sp)
	if absf(d.y) < 0.0001:
		return Vector3.ZERO
	return o + d * (-o.y / d.y)


func pick(sp: Vector2) -> String:
	var g := screen_to_ground(sp)
	var best := ""
	var bd := PICK_R
	for id in SLOTS.keys():
		var p: Vector3 = SLOTS[id]
		var d := Vector2(g.x - p.x, g.z - p.z).length()
		# buildings are tall: also test the ground point shifted towards the camera
		var g2 := screen_to_ground(sp + Vector2(0, 90))
		var d2 := Vector2(g2.x - p.x, g2.z - p.z).length()
		d = minf(d, d2)
		if d < bd:
			bd = d
			best = id
	return best
