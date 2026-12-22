extends Node3D

const State = preload("res://scripts/state.gd")
const Art = preload("res://scripts/art.gd")
const SIZE := 2.0
const HALF := 3

var state := State.new()
var playing := false
var selected := ""
var confirm_cell := ""
var goods := 0
var view := ""
var military := false
var quality := 2
var sound := true
var sun := DirectionalLight3D.new()
var player := AudioStreamPlayer.new()
var day := 0.0
var formation := 0
var report := {}
var field := Node3D.new()
var overlay: PanelContainer
var target := -1
var news: Label
var soldiers := Node3D.new()
var people := Node3D.new()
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
	add_child(player)
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		quality = cfg.get_value("s", "quality", 2)
		sound = cfg.get_value("s", "sound", true)
	_apply_settings()
	add_child(houses)
	add_child(people)
	add_child(soldiers)
	add_child(field)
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

func _world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fb4c9")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8a93a8")
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	Art.terrain(self, HALF, SIZE)
	var plate := BoxMesh.new()
	plate.size = Vector3(SIZE, 0.06, SIZE)
	marker = Art.part(self, plate, "f2e6a0", Vector3.ZERO)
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

func _button(parent: Node, text: String, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(440, 60)
	b.pressed.connect(_beep.bind(660.0, 0.05))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _grid(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	panel.add_child(g)
	return g

func _small(b: Button) -> void:
	b.custom_minimum_size = Vector2(290, 66)
	b.add_theme_font_size_override("font_size", 20)

func _open(which: String) -> void:
	view = "" if view == which else which
	_refresh_ui()

func _switch_build() -> void:
	military = not military
	_refresh_ui()

func _bar(parent: Node, text: String, action: Callable) -> void:
	var b := _button(parent, text, action)
	b.custom_minimum_size.x = 84
	b.add_theme_font_size_override("font_size", 20)

func _quest(q: Array, index: int) -> void:
	var done: int = mini(State.Campaign.progress(state, q), q[4])
	var text := "%s\n%d / %d - مكافأة %d ذهب" % [q[1], done, q[4], q[5]]
	_button(panel, text, _claim.bind(index), done >= q[4]).add_theme_font_size_override("font_size", 20)

func _show_missions() -> void:
	if state.mission < State.Campaign.MAIN.size():
		var q: Array = State.Campaign.MAIN[state.mission]
		_label(panel, State.Campaign.CHAPTERS[q[0]])
		_quest(q, -1)
	else:
		_label(panel, "أكملت الحملة. المجد لك!")
	_label(panel, "مهام جانبية")
	for i in State.Campaign.SIDE.size():
		if not i in state.side:
			_quest(State.Campaign.SIDE[i], i)

func _claim(index: int) -> void:
	if state.claim(index):
		state.save_game()
	_refresh_ui()

func _show_research() -> void:
	if state.level_of("academy") == 0:
		_label(panel, "ابنِ الأكاديمية أولاً")
		return
	if not state.research.is_empty():
		_label(panel, "جارٍ بحث %s: %d ث" % [State.Campaign.TECHS[state.research.id], ceili(state.research.done - state.last)])
	var grid := _grid(2)
	for id in State.Campaign.TECHS:
		var tier := state.tier(id)
		var c := state.tech_cost(id)
		var text := "%s %d/3 - %s\n%s" % [State.Campaign.TECHS[id], tier, State.Campaign.EFFECTS[id], "مكتمل" if tier == 3 else _price(c)]
		var ok: bool = state.research.is_empty() and tier < 3 and state.res.gold >= c.gold and state.res.iron >= c.iron
		_small(_button(grid, text, _study.bind(id), ok))

func _study(id: String) -> void:
	if state.study(id, Time.get_unix_time_from_system()):
		state.save_game()
	_refresh_ui()

func _train(unit: String) -> void:
	if state.train(unit, Time.get_unix_time_from_system()):
		state.save_game()
	_refresh_ui()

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
	_button(box, "الخانة: %d من 3" % state.slot, _next_slot)
	_button(box, "لعبة جديدة", _confirm_new)
	_button(box, "تحميل اللعبة", _play.bind(true), FileAccess.file_exists(state.slot_path()))
	_button(box, "الرسوم: " + ["منخفضة", "متوسطة", "عالية"][quality], _set_option.bind(true))
	_button(box, "الصوت: " + ("يعمل" if sound else "مغلق"), _set_option.bind(false))
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func _confirm_new() -> void:
	if not FileAccess.file_exists(state.slot_path()):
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
	var welcome := ""
	var now := Time.get_unix_time_from_system()
	if load_save:
		if not state.load_game():
			_menu()
			_label(ui, "ملف الحفظ تالف")
			return
		var before: Dictionary = state.res.duplicate()
		var away := now - state.last
		state.tick(now)
		if away > 60.0:
			var gains := {}
			for k in before:
				gains[k] = int(state.res[k] - before[k])
			welcome = "أثناء غيابك: " + _price(gains)
	else:
		state.new_game(now)
		state.save_game()
	_clear(ui)
	top = _label(ui, "")
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 12
	top.offset_right = -470
	panel = VBoxContainer.new()
	ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -464
	panel.offset_right = -24
	panel.offset_top = 90
	playing = true
	selected = ""
	overlay = PanelContainer.new()
	ui.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.offset_top = 90
	overlay.visible = false
	var back := StyleBoxFlat.new()
	back.bg_color = Color("1f2620")
	overlay.add_theme_stylebox_override("panel", back)
	news = _label(ui, "")
	news.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	news.offset_top = -48
	news.offset_right = -470
	news.text = welcome
	marker.visible = false
	_clear(people)
	_end_battle()
	_refresh_village()
	_refresh_ui()

func _refresh_village() -> void:
	_clear(houses)
	_clear(soldiers)
	var n := 0
	for k in state.army:
		for i in state.army[k]:
			if n < 36:
				var at := Vector3(-6.5 + (n % 12) * 1.1, 0, 8.0 + (n / 12) * 0.9)
				Art.soldier(soldiers, k, at)
				n += 1
	for cell in state.buildings:
		var b: Dictionary = state.buildings[cell]
		var p := _pos(cell)
		Art.building(houses, b.type, b.level, p)
		if b.done > 0.0:
			for dx in [-0.8, 0.8]:
				for dz in [-0.8, 0.8]:
					Art.box(houses, Vector3(0.08, 1.3, 0.08), "c9a15a", p + Vector3(dx, 0.65, dz))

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
	var net := state.food_rate()
	top.text += "\nالغذاء %+.1f/ث" % net
	top.text += "   السكان %d / الوظائف %d" % [state.population(), state.jobs()]
	if state.staff() < 1.0:
		top.text += " - ابنِ بيوتاً!"
	if net < 0.0 and state.res.food < 1.0:
		top.text += " - مجاعة! الإنتاج إلى النصف"
	if overlay.visible:
		_draw_map()
	_clear(panel)
	if not report.is_empty():
		_show_report()
		return
	var bar := _grid(5)
	_bar(bar, "حفظ", state.save_game)
	_bar(bar, "القائمة", func(): state.save_game(); _menu())
	_bar(bar, "الجيش", _open.bind("army"))
	_bar(bar, "المهام", _open.bind("missions"))
	_bar(bar, "الأبحاث", _open.bind("research"))
	if view == "missions":
		_show_missions()
		return
	if view == "research":
		_show_research()
		return
	if view == "army":
		var total := 0
		for k in state.army:
			total += state.army[k]
		_label(panel, "جيشك (%d):\n%s" % [total, _list(state.army)])
		_label(panel, "قيد التدريب: %d" % state.queue.size())
		_button(panel, "خريطة العالم", _toggle_map)
		_button(panel, "الصعوبة: " + State.AI.DIFFICULTY[state.difficulty].name, _cycle_difficulty)
		return
	if selected == "":
		return
	var free := state.busy() < State.BUILDERS
	if not state.buildings.has(selected):
		_button(panel, "◄ مبانٍ عسكرية" if not military else "◄ مبانٍ اقتصادية", _switch_build)
		var grid := _grid(2)
		for type in State.DEFS:
			if type != "hall" and (type in ["wall", "tower", "barracks", "range", "stable", "siege"]) == military:
				var text := "%s\n%s" % [State.DEFS[type].name, _price(state.cost(type, 0))]
				_small(_button(grid, text, _build.bind(type), free and _afford(type, 0)))
		return
	var b: Dictionary = state.buildings[selected]
	var d: Dictionary = State.DEFS[b.type]
	_label(panel, "%s - المستوى %d" % [d.name, b.level])
	if d.produces != "":
		_label(panel, "الإنتاج: %.1f %s/ث" % [d.rate * b.level, State.NAMES[d.produces]])
	elif b.type == "store":
		_label(panel, "يزيد السعة 500 لكل مستوى")
	elif b.type == "house":
		_label(panel, "يضيف 5 سكان لكل مستوى")
	var units := State.UNITS.keys().filter(func(k): return State.UNITS[k].at == b.type)
	if not units.is_empty() and b.level > 0:
		var grid := _grid(2)
		for k in units:
			var u: Dictionary = State.UNITS[k]
			var text := "%s\n%s" % [u.name, _price(u.cost)]
			var ok: bool = state.queued(b.type) < 10 and u.cost.keys().all(func(r): return state.res[r] >= u.cost[r])
			_small(_button(grid, text, _train.bind(k), ok))
			_label(grid, "صحة %d هجوم %d دفاع %d\nسرعة %.1f ضد %s" % [u.hp, u.atk, u.def, u.speed, u.beats]).add_theme_font_size_override("font_size", 18)
		_label(panel, "في الطابور: %d / 10" % state.queued(b.type))
	if b.type == "hall":
		_button(panel, "الضرائب: " + State.TAXES[state.tax].name, _cycle_tax)
	if b.type == "market" and b.level > 0:
		var kind: String = ["wood", "stone", "iron", "food"][goods]
		_button(panel, "السلعة: " + State.NAMES[kind], _cycle_goods)
		_button(panel, "بيع 100 مقابل %d ذهب" % state.sell_price(), _trade.bind(kind, true), state.res[kind] >= 100)
		_button(panel, "شراء 100 مقابل 40 ذهب", _trade.bind(kind, false), state.res.gold >= 40)
	if b.done > 0.0:
		_label(panel, "جارٍ البناء: %d ث" % ceili(b.done - state.last))
	elif b.level < State.MAX_LEVEL:
		_label(panel, "الترقية: %s - %d ث" % [_price(state.cost(b.type, b.level)), state.build_time(b.type, b.level)])
		_button(panel, "ترقية", _build.bind(b.type), free and _afford(b.type, b.level))
	if b.type != "hall" and b.done == 0.0:
		_button(panel, "تأكيد الهدم" if confirm_cell == selected else "هدم (استرداد النصف)", _demolish)

func _afford(type: String, level: int) -> bool:
	var c := state.cost(type, level)
	return c.keys().all(func(k): return state.res[k] >= c[k])

func _build(type: String) -> void:
	if state.start(selected, type, Time.get_unix_time_from_system()):
		state.save_game()
		_refresh_village()
	_refresh_ui()

func _cycle_tax() -> void:
	state.tick(Time.get_unix_time_from_system())
	state.tax = (state.tax + 1) % 3
	state.save_game()
	_refresh_ui()

func _cycle_goods() -> void:
	goods = (goods + 1) % 4
	_refresh_ui()

func _trade(kind: String, selling: bool) -> void:
	state.tick(Time.get_unix_time_from_system())
	if state.trade(kind, selling):
		state.save_game()
	_refresh_ui()

func _list(army: Dictionary) -> String:
	var lines := []
	var row := []
	for k in army:
		if army[k] > 0:
			row.append("%s %d" % [State.UNITS[k].name, army[k]])
		if row.size() == 3:
			lines.append("، ".join(row))
			row = []
	if not row.is_empty():
		lines.append(row[0])
	return "لا أحد" if lines.is_empty() else "\n".join(lines)

func _cycle_formation() -> void:
	formation = (formation + 1) % 3
	_refresh_ui()

func _cycle_difficulty() -> void:
	state.difficulty = (state.difficulty + 1) % 3
	state.save_game()
	_refresh_ui()

func _toggle_map() -> void:
	overlay.visible = not overlay.visible
	target = -1
	_refresh_ui()

func _pick(i: int) -> void:
	target = i
	_refresh_ui()

func _draw_map() -> void:
	_clear(overlay)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	overlay.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 5
	row.add_child(grid)
	for i in 25:
		var mine: bool = i in state.owned
		var kind: String = State.World.KINDS[State.World.LAYOUT[i]]
		var text := "%s\n%s" % [kind, "أرضك" if mine else "قوة %d" % state.level_at(i)]
		if i == State.World.HOME:
			text = "قريتك"
		var b := Button.new()
		b.text = text
		b.custom_minimum_size = Vector2(150, 112)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("3f7a3a") if mine else Color(State.World.OWNERS[state.owners[i]].color if state.owners[i] != "me" else "3f7a3a")
		if i == target:
			style.border_color = Color("f2e6a0")
			style.set_border_width_all(6)
		for state_name in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state_name, style)
		b.pressed.connect(_pick.bind(i))
		grid.add_child(b)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 460
	row.add_child(info)
	if target >= 0 and not target in state.owned:
		var level := state.level_at(target)
		_label(info, State.World.OWNERS[state.owners[target]].name)
		_label(info, "العدو:\n" + _list(State.Battle.camp_army(level)))
		if level >= 3:
			_label(info, "له أسوار - المنجنيق يبطلها")
		_label(info, "مكافأة: +10%% %s" % State.NAMES[State.World.LAYOUT[target]])
		_label(info, "جيشك:\n" + _list(state.army))
		_button(info, "التشكيل: " + State.Battle.FORMATIONS[formation].name, _cycle_formation)
		if state.reachable(target):
			_button(info, "هجوم!", _attack, state.army.values().any(func(n): return n > 0))
		else:
			_label(info, "بعيدة - احتل أرضاً مجاورة أولاً")
	else:
		_label(info, "اختر أرضاً لغزوها\nأراضيك: %d / 25" % state.owned.size())
	_button(info, "إغلاق الخريطة", _toggle_map)

func _attack() -> void:
	overlay.visible = false
	report = state.attack(target, formation, Time.get_unix_time_from_system())
	state.save_game()
	_refresh_village()
	_show_battle()
	_refresh_ui()

## Two lines march at each other away from the village, then the fallen drop.
func _show_battle() -> void:
	var center := Vector3(22, 0, 22)
	var right := cam.basis.x
	var deep := Vector3(1, 0, 1).normalized()
	marker.visible = false
	cam.position = center + right * 3.0 + cam.basis.z * 40.0
	for side in [-1, 1]:
		var army: Dictionary = report.sent if side < 0 else State.Battle.camp_army(report.level)
		var alive: Dictionary = report.left if side < 0 else report.enemy
		var n := 0
		for k in army:
			for i in mini(army[k], 16):
				var unit := Node3D.new()
				field.add_child(unit)
				Art.soldier(unit, k, Vector3.ZERO)
				var row: Vector3 = deep * ((n % 8) - 3.5) * 0.8
				unit.position = center + row + right * side * (4.0 + n / 8)
				var tween := unit.create_tween()
				tween.tween_property(unit, "position", center + row + right * side * (0.4 + 0.6 * (n / 8)), 2.5)
				if i >= alive.get(k, 0):
					tween.tween_property(unit, "scale", Vector3(1, 0.1, 1), 0.6)
				n += 1
	if report.level >= 3:
		for i in 9:
			Art.box(field, Vector3(0.5, 1.2, 0.8), "8b8984", center + right * 5.5 + deep * (i - 4) * 0.8 + Vector3(0, 0.6, 0))

func _show_report() -> void:
	_label(panel, "انتصار!" if report.won else "هزيمة - انسحب جيشك")
	_label(panel, "جولات القتال: %d" % report.rounds)
	var lost := {}
	for k in report.sent:
		lost[k] = report.sent[k] - report.left.get(k, 0)
	_label(panel, "خسائرك:\n" + _list(lost))
	_label(panel, "بقي للعدو:\n" + _list(report.enemy))
	if report.won:
		_label(panel, "الغنائم:\n" + _price(report.loot))
	_button(panel, "العودة للقرية", _leave_battle)

func _end_battle() -> void:
	report = {}
	_clear(field)
	_move(Vector3.ZERO)

func _leave_battle() -> void:
	_end_battle()
	_refresh_ui()

func _demolish() -> void:
	if confirm_cell != selected:
		confirm_cell = selected
	else:
		state.tick(Time.get_unix_time_from_system())
		var b: Dictionary = state.buildings[selected]
		var back := state.cost(b.type, b.level - 1)
		state.buildings.erase(selected)
		for k in back:
			state.res[k] = minf(state.capacity(), state.res[k] + back[k] / 2)
		state.save_game()
		confirm_cell = ""
		_refresh_village()
	_refresh_ui()

func _next_slot() -> void:
	state.slot = state.slot % 3 + 1
	_menu()

func _set_option(graphics: bool) -> void:
	if graphics:
		quality = (quality + 1) % 3
	else:
		sound = not sound
	var cfg := ConfigFile.new()
	cfg.set_value("s", "quality", quality)
	cfg.set_value("s", "sound", sound)
	cfg.save("user://settings.cfg")
	_apply_settings()
	_menu()

func _apply_settings() -> void:
	sun.shadow_enabled = quality == 2
	get_viewport().scaling_3d_scale = 0.75 if quality == 0 else 1.0
	Engine.max_fps = 30 if quality == 0 else 60

## Short generated tone, so no audio files are needed.
func _beep(pitch: float, seconds: float) -> void:
	if not sound:
		return
	var rate := 22050
	var count := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var fade := 1.0 - float(i) / count
		data.encode_s16(i * 2, int(sin(TAU * pitch * i / rate) * 6000.0 * fade))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	player.stream = wav
	player.play()

func _process(delta: float) -> void:
	# A five minute day; night never gets too dark to play.
	day = fmod(day + delta / 300.0, 1.0)
	var light := 0.65 + 0.35 * cos(day * TAU) if quality > 0 else 1.0
	sun.light_energy = light
	sun.light_color = Color("7f95d0").lerp(Color("fff3dc"), light)
	if not playing:
		return
	_walk(delta)
	if not report.is_empty():
		Art.animate(field, Time.get_ticks_msec() / 1000.0)
	clock += delta
	autosave += delta
	if clock >= 1.0:
		clock = 0.0
		var now := Time.get_unix_time_from_system()
		if state.tick(now):
			_refresh_village()
		if report.is_empty():
			var message := state.ai_update(now)
			if message != "":
				_beep(220.0, 0.5)
				news.text = message
				state.save_game()
				_refresh_village()
		# Don't rebuild buttons while a finger is down.
		if touches.is_empty():
			_refresh_ui()
	if autosave >= 30.0:
		autosave = 0.0
		state.save_game()

## Citizens walk along the grid lines, so they never cross a building.
func _corner() -> Vector3:
	var cell: String = state.buildings.keys().pick_random()
	return _pos(cell) + Vector3([-1, 1].pick_random(), 0, [-1, 1].pick_random()) * (SIZE / 2)

func _walk(delta: float) -> void:
	var wanted := mini(state.population(), 24)
	while people.get_child_count() < wanted:
		var person := Art.person(people, people.get_child_count())
		person.position = _corner()
		person.set_meta("goal", _corner())
	for i in people.get_child_count():
		var person: Node3D = people.get_child(i)
		person.visible = i < wanted
		var goal: Vector3 = person.get_meta("goal")
		var via := Vector3(goal.x, 0, person.position.z)
		if absf(person.position.x - goal.x) < 0.01:
			via = goal
		var heading: Vector3 = via - person.position
		if heading.length() > 0.01:
			person.rotation.y = atan2(heading.x, heading.z)
		person.position = person.position.move_toward(via, delta * 0.8)
		Art.animate(person, Time.get_ticks_msec() / 1000.0)
		if person.position.is_equal_approx(goal):
			person.set_meta("goal", _corner())

func _notification(what: int) -> void:
	if playing and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		state.tick(Time.get_unix_time_from_system())
		state.save_game()

func _unhandled_input(event: InputEvent) -> void:
	if not playing or not report.is_empty():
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
			cam.rotation.y += (event.position - event.relative - other).angle_to(event.position - other)
			_move(Vector3.ZERO)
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
	confirm_cell = ""
	view = ""
	var p = _ground(screen)
	if p == null:
		return
	var x := roundi(p.x / SIZE)
	var z := roundi(p.z / SIZE)
	selected = "%d,%d" % [x, z] if absi(x) <= HALF and absi(z) <= HALF else ""
	marker.visible = selected != ""
	marker.position = Vector3(x * SIZE, 0.05, z * SIZE)
	_refresh_ui()
