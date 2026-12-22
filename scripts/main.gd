extends Node3D

const State = preload("res://scripts/state.gd")
const SIZE := 2.0
const HALF := 3

var state := State.new()
var playing := false
var selected := ""
var cam := Camera3D.new()
var focus := Vector3.ZERO
var houses := Node3D.new()
var marker: MeshInstance3D
var ui := Control.new()
var top: Label
var panel: VBoxContainer
var touches := {}
var moved := 0.0
var clock := 0.0
var autosave := 0.0

func _ready() -> void:
	_world()
	add_child(houses)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font_size = 26
	theme.set_constant("outline_size", "Label", 6)
	theme.set_color("font_outline_color", "Label", Color.BLACK)
	ui.theme = theme
	_menu()

func _mesh(mesh: Mesh, color: String, pos: Vector3, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.9
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fb4c9")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("9aa4b5")
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_mesh(_box(Vector3(60, 0.2, 60)), "5d8a45", Vector3(0, -0.1, 0))
	for x in range(-HALF, HALF + 1):
		for z in range(-HALF, HALF + 1):
			_mesh(_box(Vector3(SIZE - 0.15, 0.04, SIZE - 0.15)), "79995a", Vector3(x * SIZE, 0.01, z * SIZE))
	var leaves := CylinderMesh.new()
	leaves.top_radius = 0.0
	leaves.bottom_radius = 0.8
	leaves.height = 2.2
	for i in 40:
		var p := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 40) * (11.0 + i % 4)
		_mesh(leaves, "2f5d34", p + Vector3(0, 1.1, 0))
	marker = _mesh(_box(Vector3(SIZE, 0.06, SIZE)), "f2e6a0", Vector3.ZERO)
	marker.visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 18
	add_child(cam)
	cam.rotation_degrees = Vector3(-35.264, 45, 0)
	_move(Vector3.ZERO)

func _move(delta: Vector3) -> void:
	focus = (focus + delta).clamp(Vector3(-8, 0, -8), Vector3(8, 0, 8))
	cam.position = focus + cam.basis.z * 40.0

func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

func _button(parent: Node, text: String, action: Callable, enabled := true) -> void:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(440, 64)
	b.pressed.connect(action)
	parent.add_child(b)

func _label(parent: Node, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func _menu() -> void:
	playing = false
	_clear(ui)
	var box := VBoxContainer.new()
	ui.add_child(box)
	_label(box, "إمبراطورية الحرب")
	_button(box, "لعبة جديدة", _confirm_new)
	_button(box, "تحميل اللعبة", _play.bind(true), FileAccess.file_exists(State.PATH))
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func _confirm_new() -> void:
	if not FileAccess.file_exists(State.PATH):
		_play(false)
		return
	_clear(ui)
	var box := VBoxContainer.new()
	ui.add_child(box)
	_label(box, "سيتم استبدال الحفظ الحالي")
	_button(box, "تأكيد", _play.bind(false))
	_button(box, "رجوع", _menu)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func _play(load_save: bool) -> void:
	var now := Time.get_unix_time_from_system()
	if load_save:
		if not state.load_game():
			_menu()
			_label(ui, "ملف الحفظ تالف")
			return
		state.tick(now)
	else:
		state.new_game(now)
		state.save_game()
	_clear(ui)
	top = _label(ui, "")
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 12
	panel = VBoxContainer.new()
	ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -464
	panel.offset_right = -24
	panel.offset_top = 70
	playing = true
	selected = ""
	marker.visible = false
	_refresh_village()
	_refresh_ui()

func _refresh_village() -> void:
	_clear(houses)
	for cell in state.buildings:
		var b: Dictionary = state.buildings[cell]
		var p := _pos(cell)
		var h: float = 0.3 if b.level == 0 else 0.6 + 0.3 * b.level
		_mesh(_box(Vector3(1.4, h, 1.4)), State.DEFS[b.type].color, p + Vector3(0, h / 2, 0), houses)
		if b.level > 0:
			var roof := PrismMesh.new()
			roof.size = Vector3(1.6, 0.8, 1.6)
			_mesh(roof, "7a2e22", p + Vector3(0, h + 0.4, 0), houses)
		if b.done > 0.0:
			_mesh(_box(Vector3(0.15, 2.5, 0.15)), "c9a15a", p + Vector3(0.8, 1.25, 0.8), houses)

func _pos(cell: String) -> Vector3:
	var a := cell.split(",")
	return Vector3(int(a[0]), 0, int(a[1])) * SIZE

func _price(c: Dictionary) -> String:
	var out := []
	for k in c:
		out.append("%s %d" % [State.NAMES[k], c[k]])
	return "، ".join(out)

func _refresh_ui() -> void:
	var line := []
	for k in State.RES:
		line.append("%s %d" % [State.NAMES[k], state.res[k]])
	top.text = "   ".join(line) + "   السعة %d" % state.capacity()
	_clear(panel)
	_button(panel, "حفظ", state.save_game)
	_button(panel, "القائمة", func(): state.save_game(); _menu())
	if selected == "":
		return
	var free := state.busy() < State.BUILDERS
	if not state.buildings.has(selected):
		for type in State.DEFS:
			if type != "hall":
				_button(panel, "%s (%s)" % [State.DEFS[type].name, _price(state.cost(type, 0))], _build.bind(type), free and _afford(type, 0))
		return
	var b: Dictionary = state.buildings[selected]
	var d: Dictionary = State.DEFS[b.type]
	_label(panel, "%s - المستوى %d" % [d.name, b.level])
	if d.produces != "":
		_label(panel, "الإنتاج: %.1f %s/ث" % [d.rate * b.level, State.NAMES[d.produces]])
	else:
		_label(panel, "يزيد السعة 500 لكل مستوى")
	if b.done > 0.0:
		_label(panel, "جارٍ البناء: %d ث" % ceili(b.done - state.last))
	elif b.level < State.MAX_LEVEL:
		_label(panel, "الترقية: %s - %d ث" % [_price(state.cost(b.type, b.level)), d.time * (b.level + 1)])
		_button(panel, "ترقية", _build.bind(b.type), free and _afford(b.type, b.level))

func _afford(type: String, level: int) -> bool:
	var c := state.cost(type, level)
	return c.keys().all(func(k): return state.res[k] >= c[k])

func _build(type: String) -> void:
	if state.start(selected, type, Time.get_unix_time_from_system()):
		state.save_game()
		_refresh_village()
	_refresh_ui()

func _process(delta: float) -> void:
	if not playing:
		return
	clock += delta
	autosave += delta
	if clock >= 1.0:
		clock = 0.0
		if state.tick(Time.get_unix_time_from_system()):
			_refresh_village()
		# Don't rebuild buttons while a finger is down.
		if touches.is_empty():
			_refresh_ui()
	if autosave >= 30.0:
		autosave = 0.0
		state.save_game()

func _notification(what: int) -> void:
	if playing and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		state.tick(Time.get_unix_time_from_system())
		state.save_game()

func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if touches.is_empty():
				moved = 0.0
			else:
				moved = 100.0
			touches[event.index] = event.position
		elif touches.erase(event.index) and moved < 20.0:
			_tap(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		moved += event.relative.length()
		if touches.size() == 2:
			var other: Vector2
			for i in touches:
				if i != event.index:
					other = touches[i]
			var ratio: float = touches[event.index].distance_to(other) / maxf(1.0, event.position.distance_to(other))
			cam.size = clampf(cam.size * ratio, 8.0, 30.0)
		else:
			var a = _ground(event.position - event.relative)
			var b = _ground(event.position)
			if a != null and b != null:
				_move(a - b)
		touches[event.index] = event.position

func _ground(screen: Vector2):
	return Plane(Vector3.UP, 0.0).intersects_ray(cam.project_ray_origin(screen), cam.project_ray_normal(screen))

func _tap(screen: Vector2) -> void:
	var p = _ground(screen)
	if p == null:
		return
	var x := roundi(p.x / SIZE)
	var z := roundi(p.z / SIZE)
	selected = "%d,%d" % [x, z] if absi(x) <= HALF and absi(z) <= HALF else ""
	marker.visible = selected != ""
	marker.position = Vector3(x * SIZE, 0.05, z * SIZE)
	_refresh_ui()
