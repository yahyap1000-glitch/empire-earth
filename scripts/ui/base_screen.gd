extends Control
## Player base: resources, buildings, army upgrades and the campaign map.

var args := {}
var tab := 0
var _content: VBoxContainer
var _res: Label
var _inc: Label
var _collect: Button
var _acc := 0.0


var view: BaseView3D
var _popup: Control
var _info: PanelContainer
var _hud_res: Label
var touches := {}
var tap_info := {}
var pinch_last := 0.0
var mouse_down := false
var mouse_moved := false
var mouse_start := Vector2.ZERO


func _ready() -> void:
	Sfx.play_music("music_menu")
	view = BaseView3D.new()
	add_child(view)
	view.setup()
	_build_hud()
	if args.get("tab", -1) >= 0:
		_open_popup(int(args["tab"]))
	_refresh_header()


func _icon(text: String, cb: Callable) -> Button:
	var b := Ui.button(text, cb, 96, 22)
	b.custom_minimum_size = Vector2(190, 96)
	return b


func _build_hud() -> void:
	# top bar: resources + collect
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 150
	top.offset_right = -20
	top.offset_top = 12
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_res = Ui.label("", 30, Ui.C_GOLD)
	_inc = Ui.label("", 20, Color(1, 1, 1, 0.9))
	info.add_child(_res)
	info.add_child(_inc)
	var pc := Ui.panel(Ui.margin(info, 8))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(pc)
	_collect = Ui.button(Loc.t("collect"), _on_collect, 84, 22)
	_collect.custom_minimum_size.x = 260
	top.add_child(_collect)
	add_child(top)
	# left edge: back
	var back := _icon("‹ " + Loc.t("back"), func(): Nav.go("menu"))
	back.custom_minimum_size = Vector2(130, 84)
	back.position = Vector2(12, 12)
	add_child(back)
	# right edge column: attack / army / custom
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	col.offset_left = -210
	col.offset_right = -12
	col.offset_top = -170
	col.offset_bottom = 170
	col.add_child(_icon(Loc.t("tab_campaign"), func(): _open_popup(2)))
	col.add_child(_icon(Loc.t("tab_army"), func(): _open_popup(1)))
	col.add_child(_icon(Loc.t("custom"), func(): Nav.go("custom")))
	add_child(col)
	# bottom-left: settings
	var st := _icon(Loc.t("settings"), func(): Nav.go("settings"))
	st.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	st.offset_left = 14
	st.offset_right = 204
	st.offset_top = -118
	st.offset_bottom = -14
	add_child(st)


func _process(delta: float) -> void:
	_acc += delta
	if _acc > 1.0:
		_acc = 0.0
		_refresh_header()


func _refresh_header() -> void:
	var r: Dictionary = Save.d["res"]
	_res.text = "%s %d   %s %d   %s %d" % [Loc.t("food"), r["food"], Loc.t("wood"), r["wood"], Loc.t("gold"), r["gold"]]
	var inc := Save.income_per_min()
	_inc.text = "%s: %s %.0f  %s %.0f  %s %.0f" % [Loc.t("income_min"), Loc.t("food"), inc["food"], Loc.t("wood"), inc["wood"], Loc.t("gold"), inc["gold"]]
	var pend := Save.pending_income()
	var total := int(pend["food"]) + int(pend["wood"]) + int(pend["gold"])
	_collect.disabled = total <= 0
	_collect.text = "%s (%d)" % [Loc.t("collect"), total]


# ---------------- camera / picking ----------------
func _pinch_dist() -> float:
	var pts := touches.values()
	if pts.size() < 2:
		return 0.0
	return (pts[0] as Vector2).distance_to(pts[1])


func _unhandled_input(e: InputEvent) -> void:
	if _popup != null:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			tap_info[e.index] = {"pos": e.position, "t": Time.get_ticks_msec(), "moved": false}
			if touches.size() == 2:
				pinch_last = _pinch_dist()
				for k in tap_info.keys():
					tap_info[k]["moved"] = true
		else:
			if touches.size() == 1 and tap_info.has(e.index):
				var ti: Dictionary = tap_info[e.index]
				if not ti["moved"] and Time.get_ticks_msec() - int(ti["t"]) < 450:
					_tap(e.position)
			touches.erase(e.index)
			tap_info.erase(e.index)
	elif e is InputEventScreenDrag:
		touches[e.index] = e.position
		if touches.size() == 1:
			if tap_info.has(e.index):
				var ti2: Dictionary = tap_info[e.index]
				if (e.position as Vector2).distance_to(ti2["pos"]) > 18.0:
					ti2["moved"] = true
				if ti2["moved"]:
					view.pan(e.relative)
		elif touches.size() >= 2:
			var d := _pinch_dist()
			if pinch_last > 1.0 and d > 1.0:
				view.set_camera(view.target, view.dist / (d / pinch_last))
			pinch_last = d
	elif e is InputEventMouseButton and e.device != -1:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			view.set_camera(view.target, view.dist / 1.1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			view.set_camera(view.target, view.dist * 1.1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				mouse_down = true
				mouse_moved = false
				mouse_start = e.position
			else:
				if mouse_down and not mouse_moved:
					_tap(e.position)
				mouse_down = false
	elif e is InputEventMouseMotion and e.device != -1 and mouse_down:
		if (e.position as Vector2).distance_to(mouse_start) > 12.0:
			mouse_moved = true
		if mouse_moved:
			view.pan(e.relative)


func _tap(sp: Vector2) -> void:
	var id := view.pick(sp)
	_close_info()
	if id == "":
		view.select("")
		return
	view.select(id)
	Sfx.play("click")
	_show_info(id)


# ---------------- building info card ----------------
func _close_info() -> void:
	if _info and is_instance_valid(_info):
		_info.queue_free()
	_info = null


func _show_info(id: String) -> void:
	var lang := Loc.lang()
	var def: Dictionary = Cfg.data["buildings"][id]
	var lvl := Save.building_level(id)
	var maxed := lvl >= int(def["max"])
	var cost := {} if maxed else Cfg.building_cost(id, lvl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	var title := Ui.label("%s   [%s %d/%d]" % [def["names"][lang], Loc.t("level"), lvl, def["max"]], 30, Ui.C_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Ui.button("✕", func():
		view.select("")
		_close_info(), 56, 26)
	x.custom_minimum_size.x = 70
	head.add_child(x)
	v.add_child(head)
	var sub: String = def["desc"][lang]
	if id == "barracks":
		sub += "  (%s %d/%d)" % [Loc.t("army_size"), Save.army_capacity(), Cfg.max_army_size]
	v.add_child(Ui.label(sub, 21, Ui.C_DIM))
	if not maxed:
		v.add_child(_cost_label(cost))
	var btn := Loc.t("max") if maxed else (Loc.t("build") if lvl == 0 else Loc.t("upgrade"))
	var b := Ui.button(btn, func():
		if Save.try_upgrade_building(id):
			Nav.toast("✔ " + def["names"][lang])
			view.refresh()
			_refresh_header()
			_close_info()
			_show_info(id), 76, 28)
	b.disabled = maxed or not Save.can_afford(cost)
	v.add_child(b)
	_info = Ui.panel(Ui.margin(v, 14))
	_info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_info.offset_left = -430
	_info.offset_right = 430
	_info.offset_top = -250
	_info.offset_bottom = -14
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_info)


# ---------------- popups (campaign / army) ----------------
func _open_popup(which: int) -> void:
	_close_info()
	view.select("")
	_close_popup()
	tab = which
	_popup = Control.new()
	Ui.full(_popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	Ui.full(dim)
	_popup.add_child(dim)
	var v := VBoxContainer.new()
	var head := HBoxContainer.new()
	var t := Ui.label(Loc.t(["tab_base", "tab_army", "tab_campaign"][which]), 34, Ui.C_GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(Ui.button("✕", _close_popup, 64, 28))
	v.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)
	v.add_child(scroll)
	var p := Ui.panel(Ui.margin(v, 14))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 120
	p.offset_right = -120
	p.offset_top = 40
	p.offset_bottom = -40
	_popup.add_child(p)
	add_child(_popup)
	_rebuild()


func _close_popup() -> void:
	if _popup and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null


func _on_collect() -> void:
	var g := Save.collect_income()
	Nav.toast("%s: %s" % [Loc.t("collected"), Ui.cost_text(g)])
	_refresh_header()
	_rebuild()


func _clear() -> void:
	for c in _content.get_children():
		c.queue_free()


func _rebuild() -> void:
	if _content == null or not is_instance_valid(_content):
		return
	_clear()
	match tab:
		0: _build_buildings()
		1: _build_army()
		2: _build_campaign()
	_refresh_header()
	view.refresh()


func _cost_label(cost: Dictionary) -> Label:
	var ok := Save.can_afford(cost)
	return Ui.label(Ui.cost_text(cost), 22, Ui.C_OK if ok else Ui.C_BAD)


func _row(title: String, sub: String, level_text: String, cost: Dictionary, btn_text: String, enabled: bool, cb: Callable) -> void:
	var h := HBoxContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	v.add_child(Ui.label("%s   [%s]" % [title, level_text], 28, Ui.C_GOLD))
	v.add_child(Ui.label(sub, 20, Ui.C_DIM))
	if not cost.is_empty():
		v.add_child(_cost_label(cost))
	h.add_child(v)
	var b := Ui.button(btn_text, cb, 76, 24)
	b.custom_minimum_size.x = 190
	b.disabled = not enabled
	h.add_child(b)
	_content.add_child(Ui.panel(Ui.margin(h, 8)))


func _build_buildings() -> void:
	var lang := Loc.lang()
	for id in Cfg.data["buildings"].keys():
		var def: Dictionary = Cfg.data["buildings"][id]
		var lvl := Save.building_level(id)
		var maxed := lvl >= int(def["max"])
		var cost := {} if maxed else Cfg.building_cost(id, lvl)
		var sub: String = def["desc"][lang]
		if id == "barracks":
			sub += "  (%s %d/%d)" % [Loc.t("army_size"), Save.army_capacity(), Cfg.max_army_size]
		var btn := Loc.t("max") if maxed else (Loc.t("build") if lvl == 0 else Loc.t("upgrade"))
		_row(def["names"][lang], sub, "%s %d/%d" % [Loc.t("level"), lvl, def["max"]], cost, btn, (not maxed) and Save.can_afford(cost), func():
			if Save.try_upgrade_building(id):
				Nav.toast("✔ " + def["names"][lang])
				_rebuild())


func _build_army() -> void:
	var lang := Loc.lang()
	var head := Ui.label("%s: %d / %d     Forge: %d" % [Loc.t("army_size"), Save.army_capacity(), Cfg.max_army_size, Save.building_level("forge")], 28, Ui.C_TEXT)
	_content.add_child(Ui.panel(Ui.margin(head, 10)))
	for id in Cfg.data["upgrades"].keys():
		var def: Dictionary = Cfg.data["upgrades"][id]
		var lvl := Save.upgrade_level(id)
		var maxed := lvl >= int(def["max"])
		var forge_locked := lvl >= Save.upgrade_cap() and not maxed
		var cost := {} if (maxed or forge_locked) else Cfg.upgrade_cost(id, lvl)
		var sub := Loc.t("need_forge") if forge_locked else ""
		var btn := Loc.t("max") if maxed else Loc.t("upgrade")
		_row(def["names"][lang], sub, "%s %d/%d" % [Loc.t("level"), lvl, def["max"]], cost, btn, (not maxed) and (not forge_locked) and Save.can_afford(cost), func():
			if Save.try_upgrade_army(id):
				Nav.toast("✔ " + def["names"][lang])
				_rebuild())


func _build_campaign() -> void:
	var lang := Loc.lang()
	var unlocked := int(Save.d["campaign"]["unlocked"])
	var civ_i := int(Save.d["civ"])
	for m in Cfg.data["missions"]:
		var id := int(m["id"])
		var stars := int(Save.d["campaign"]["stars"].get(str(id), 0))
		var enemies: Array[String] = []
		var tot := 0
		for e in m["enemy"]:
			enemies.append("%s ×%d" % [Cfg.data["civilizations"][int(e["civ"])]["names"][lang], int(e["size"])])
			tot += int(e["size"])
		var star_txt := "★".repeat(stars) + "☆".repeat(3 - stars)
		var reward := Ui.cost_text(m["reward"])
		var sub := "%s: %s   |   %s: %d   |   %s: %s" % [Loc.t("enemies"), ", ".join(enemies), Loc.t("recommended"), int(m["army"]), Loc.t("reward"), reward]
		var is_locked := id > unlocked
		var h := HBoxContainer.new()
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		v.add_child(Ui.label("%s %d — %s   %s" % [Loc.t("mission"), id, m["name"][lang], star_txt], 28, Ui.C_GOLD if not is_locked else Ui.C_DIM))
		v.add_child(Ui.label(sub, 20, Ui.C_DIM))
		if Save.army_capacity() < int(m["army"]) and not is_locked:
			v.add_child(Ui.label("⚠ " + Loc.t("small_army"), 20, Ui.C_BAD))
		h.add_child(v)
		var b := Ui.button(Loc.t("locked") if is_locked else Loc.t("start_battle"), func(): Nav.go("battle", {"mission": id}), 76, 24)
		b.custom_minimum_size.x = 190
		b.disabled = is_locked
		h.add_child(b)
		_content.add_child(Ui.panel(Ui.margin(h, 8)))
	if civ_i < 0:
		Nav.go("civ")


func on_back() -> bool:
	if _popup != null:
		_close_popup()
	elif _info != null:
		view.select("")
		_close_info()
	else:
		Nav.go("menu")
	return true
