extends RefCounted
## Economy, construction and saving. No scene dependencies, so it is testable.

const VERSION := 1
const PATH := "user://save.json"
const RES := ["wood", "stone", "iron", "food", "gold"]
const NAMES := {"wood": "خشب", "stone": "حجر", "iron": "حديد", "food": "غذاء", "gold": "ذهب"}
const MAX_LEVEL := 5
const BUILDERS := 2
const OFFLINE_CAP := 8 * 3600
# produces = units per second per level
const TAXES := [{"name": "منخفضة", "gold": 0.5, "work": 1.15}, {"name": "عادية", "gold": 1.0, "work": 1.0}, {"name": "مرتفعة", "gold": 1.8, "work": 0.8}]
const EAT := 0.15
const DEFS := {
	"house": {"name": "بيت سكني", "produces": "", "rate": 0.0, "cost": {"wood": 50, "stone": 30}, "time": 8, "color": "d8cbb0"},
	"market": {"name": "سوق", "produces": "", "rate": 0.0, "cost": {"wood": 120, "stone": 100}, "time": 20, "color": "a33f6b"},
	"hall": {"name": "دار البلدية", "produces": "gold", "rate": 0.2, "cost": {"wood": 200, "stone": 200}, "time": 30, "color": "b5523b"},
	"farm": {"name": "مزرعة", "produces": "food", "rate": 1.0, "cost": {"wood": 60, "stone": 20}, "time": 10, "color": "d9b44a"},
	"lumber": {"name": "منشرة", "produces": "wood", "rate": 1.0, "cost": {"wood": 40, "stone": 40}, "time": 10, "color": "6b4a2b"},
	"quarry": {"name": "محجر", "produces": "stone", "rate": 0.8, "cost": {"wood": 70, "stone": 20}, "time": 12, "color": "8d8d8d"},
	"iron": {"name": "منجم حديد", "produces": "iron", "rate": 0.6, "cost": {"wood": 80, "stone": 60}, "time": 15, "color": "4a5a70"},
	"store": {"name": "مخزن", "produces": "", "rate": 0.0, "cost": {"wood": 100, "stone": 80}, "time": 15, "color": "8a6d4b"},
}

var res := {}
var buildings := {}  # "x,z" -> {type, level, done}
var last := 0.0
var tax := 1

func new_game(now: float) -> void:
	res = {"wood": 300.0, "stone": 300.0, "iron": 150.0, "food": 200.0, "gold": 50.0}
	buildings = {"0,0": {"type": "hall", "level": 1, "done": 0.0}}
	last = now
	tax = 1

func capacity() -> float:
	var total := 1000.0
	for b in buildings.values():
		if b.type == "store":
			total += 500.0 * b.level
	return total

func cost(type: String, level: int) -> Dictionary:
	var out := {}
	for k in DEFS[type].cost:
		out[k] = int(DEFS[type].cost[k] * pow(1.6, level))
	return out

func busy() -> int:
	return buildings.values().filter(func(b): return b.done > 0.0).size()

## Build on an empty cell, or upgrade an existing building.
func start(cell: String, type: String, now: float) -> bool:
	tick(now)
	var b: Dictionary = buildings.get(cell, {"type": type, "level": 0, "done": 0.0})
	if b.done > 0.0 or b.level >= MAX_LEVEL or busy() >= BUILDERS:
		return false
	var c := cost(b.type, b.level)
	for k in c:
		if res[k] < c[k]:
			return false
	for k in c:
		res[k] -= c[k]
	b.done = now + DEFS[b.type].time * (b.level + 1)
	buildings[cell] = b
	return true

## Advances the simulation, splitting time at each construction finish.
func tick(now: float) -> bool:
	var changed := false
	var t := maxf(last, now - OFFLINE_CAP)
	var ends := []
	for b in buildings.values():
		if b.done > 0.0 and b.done <= now:
			ends.append(b.done)
	ends.sort()
	ends.append(now)
	for e in ends:
		_produce(maxf(0.0, e - t))
		t = maxf(t, e)
		for b in buildings.values():
			if b.done > 0.0 and b.done <= e:
				b.level += 1
				b.done = 0.0
				changed = true
	last = maxf(last, now)
	return changed

## Food is consumed by workshops; with none left, other production halves.
func _produce(seconds: float) -> void:
	var net := food_rate()
	var fed := seconds
	if net < 0.0:
		fed = minf(seconds, res.food / -net)
	_apply(fed, 1.0)
	_apply(seconds - fed, 0.5)
	res.food = clampf(res.food + net * seconds, 0.0, capacity())

func _apply(seconds: float, fed: float) -> void:
	var cap := capacity()
	for b in buildings.values():
		var k: String = DEFS[b.type].produces
		if k == "" or k == "food" or b.level == 0:
			continue
		var mult: float = TAXES[tax].gold if k == "gold" else TAXES[tax].work * staff()
		res[k] = minf(cap, res[k] + DEFS[b.type].rate * b.level * mult * fed * seconds)

func population() -> int:
	var total := 5
	for b in buildings.values():
		if b.type == "house":
			total += 5 * b.level
	return total

func jobs() -> int:
	var total := 0
	for b in buildings.values():
		if not b.type in ["hall", "house"]:
			total += 2 * b.level
	return total

## Share of jobs that are filled; scales all workplace output.
func staff() -> float:
	return 1.0 if jobs() == 0 else minf(1.0, float(population()) / jobs())

func food_rate() -> float:
	var total := 0.0
	for b in buildings.values():
		if b.type == "farm":
			total += DEFS.farm.rate * b.level * TAXES[tax].work * staff()
		elif b.type != "hall":
			total -= EAT * b.level
	return total

func market_level() -> int:
	var best := 0
	for b in buildings.values():
		if b.type == "market":
			best = maxi(best, b.level)
	return best

func sell_price() -> int:
	return 18 + 2 * market_level()

## Sell 100 units for gold, or buy 100 units for 40 gold.
func trade(kind: String, selling: bool) -> bool:
	if market_level() == 0 or kind == "gold":
		return false
	if selling:
		if res[kind] < 100 or res.gold + sell_price() > capacity():
			return false
		res[kind] -= 100
		res.gold += sell_price()
	else:
		if res.gold < 40 or res[kind] + 100 > capacity():
			return false
		res.gold -= 40
		res[kind] += 100
	return true

func save_game(path := PATH) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": VERSION, "res": res, "buildings": buildings, "last": last, "tax": tax}))
	f.close()
	if _read(path) != null:
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

func load_game(path := PATH) -> bool:
	for p in [path, path + ".bak"]:
		var d = _read(p)
		if d != null:
			res = d.res
			buildings = d.buildings
			last = d.last
			tax = clampi(int(d.get("tax", 1)), 0, 2)
			for b in buildings.values():
				b.level = int(b.level)
			return true
	return false

func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary and d.get("version") == VERSION and d.get("res") is Dictionary and d.get("buildings") is Dictionary and d.has("last")):
		return null
	if not d.res.has_all(RES):
		return null
	for b in d.buildings.values():
		if not (b is Dictionary and b.has_all(["type", "level", "done"]) and DEFS.has(b.type)):
			return null
	return d
