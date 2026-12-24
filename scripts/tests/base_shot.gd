extends Node
## Screenshot of the village screen: --civ=0 --shot=path --select=barracks --popup=2
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Save.d["civ"] = int(a.get("civ", "0"))
	for id in ["town_hall", "farm", "lumber", "barracks", "fortress"]:
		Save.d["buildings"][id] = 3
	Save.d["buildings"]["forge"] = 6
	Nav.go("base", {"tab": int(a.get("popup", "-1"))})
	for i in range(6):
		await get_tree().process_frame
	var scr: Control = Nav.current
	if a.has("select"):
		scr.view.select(a["select"])
		scr._show_info(a["select"])
	if a.has("dist"):
		scr.view.set_camera(scr.view.target, float(a["dist"]))
	for i in range(30):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.get("shot", "/tmp/base.png"))
	print("shot saved")
	get_tree().quit()
