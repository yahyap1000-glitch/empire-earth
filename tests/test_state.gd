extends SceneTree

const State = preload("res://scripts/state.gd")
var failed := 0

func check(ok: bool, name: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: " + name)

func _init() -> void:
	var s := State.new()
	s.new_game(1000.0)
	check(s.start("1,0", "farm", 1000.0), "build starts")
	check(s.res.wood == 240.0, "cost paid")
	s.tick(1020.0)
	check(s.buildings["1,0"].level == 1, "build finishes")
	check(is_equal_approx(s.res.food, 210.0), "production after finish only")
	check(s.save_game("user://t.json"), "save")
	var t := State.new()
	check(t.load_game("user://t.json") and t.buildings["1,0"].level == 1, "load")
	print("failures: %d" % failed)
	quit(failed)
