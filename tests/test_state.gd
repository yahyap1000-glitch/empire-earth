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
	var army := {"spear": 10}
	var foe: Dictionary = State.Battle.camp_army(1)
	var one: Dictionary = State.Battle.fight(State.UNITS, State.UNITS, army, foe, 1.0, 0)
	check(one == State.Battle.fight(State.UNITS, State.UNITS, army, foe, 1.0, 0), "battle deterministic")
	check(one.won, "strong army wins")
	s.slot = 2
	check(s.slot_path() == "user://save2.json", "slot path")
	print("failures: %d" % failed)
	quit(failed)
