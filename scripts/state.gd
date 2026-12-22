extends RefCounted
## Economy, construction and saving. No scene dependencies, so it is testable.

const Battle = preload("res://scripts/battle.gd")
const AI = preload("res://scripts/ai.gd")
const Campaign = preload("res://scripts/campaign.gd")
const VERSION := 1
const World = preload("res://scripts/world.gd")
const PATH := "user://save.json"
const RES := ["wood", "stone", "iron", "food", "gold"]
const NAMES := {"wood": "خشب", "stone": "حجر", "iron": "حديد", "food": "غذاء", "gold": "ذهب"}
const MAX_LEVEL := 5
const BUILDERS := 2
const OFFLINE_CAP := 8 * 3600
# produces = units per second per level
const TAXES := [{"name": "منخفضة", "gold": 0.5, "work": 1.15}, {"name": "عادية", "gold": 1.0, "work": 1.0}, {"name": "مرتفعة", "gold": 1.8, "work": 0.8}]
const EAT := 0.15
const UNITS := {
	"spear": {"name": "رمّاح", "at": "barracks", "hp": 60, "atk": 8, "def": 12, "speed": 1.0, "cost": {"wood": 30, "food": 30}, "time": 8, "beats": "الفرسان"},
	"sword": {"name": "سيّاف", "at": "barracks", "hp": 80, "atk": 14, "def": 10, "speed": 0.9, "cost": {"iron": 30, "food": 30, "gold": 5}, "time": 12, "beats": "الرماحين"},
	"archer": {"name": "رامي سهام", "at": "range", "hp": 45, "atk": 12, "def": 5, "speed": 1.0, "cost": {"wood": 40, "food": 20}, "time": 10, "beats": "الرماحين"},
	"crossbow": {"name": "رامي قوس", "at": "range", "hp": 50, "atk": 18, "def": 6, "speed": 0.8, "cost": {"wood": 40, "iron": 30, "gold": 5}, "time": 15, "beats": "السيافين"},
	"scout": {"name": "كشّاف", "at": "stable", "hp": 40, "atk": 5, "def": 4, "speed": 2.0, "cost": {"food": 40, "gold": 5}, "time": 10, "beats": "لا أحد"},
	"light": {"name": "فارس خفيف", "at": "stable", "hp": 90, "atk": 15, "def": 8, "speed": 1.7, "cost": {"food": 60, "iron": 20, "gold": 10}, "time": 18, "beats": "الرماة"},
	"heavy": {"name": "فارس ثقيل", "at": "stable", "hp": 150, "atk": 24, "def": 18, "speed": 1.3, "cost": {"food": 90, "iron": 60, "gold": 25}, "time": 30, "beats": "السيافين"},
	"catapult": {"name": "منجنيق", "at": "siege", "hp": 120, "atk": 40, "def": 4, "speed": 0.5, "cost": {"wood": 150, "iron": 60, "gold": 30}, "time": 40, "beats": "الأسوار"},
}
const DEFS := {
	"academy": {"name": "أكاديمية", "produces": "", "rate": 0.0, "cost": {"wood": 200, "stone": 200}, "time": 25, "color": "888888"},
	"wall": {"name": "سور", "produces": "", "rate": 0.0, "cost": {"stone": 200, "wood": 60}, "time": 20, "color": "888888"},
	"tower": {"name": "برج مراقبة", "produces": "", "rate": 0.0, "cost": {"stone": 120, "wood": 100, "iron": 40}, "time": 20, "color": "888888"},
	"barracks": {"name": "ثكنة", "produces": "", "rate": 0.0, "cost": {"wood": 120, "stone": 80}, "time": 15, "color": "777777"},
	"range": {"name": "ميدان رماية", "produces": "", "rate": 0.0, "cost": {"wood": 140, "stone": 60}, "time": 18, "color": "777777"},
	"stable": {"name": "إسطبل", "produces": "", "rate": 0.0, "cost": {"wood": 180, "stone": 100}, "time": 22, "color": "777777"},
	"siege": {"name": "ورشة حصار", "produces": "", "rate": 0.0, "cost": {"wood": 250, "stone": 150}, "time": 30, "color": "777777"},
	"house": {"name": "بيت سكني", "produces": "", "rate": 0.0, "cost": {"wood": 50, "stone": 30}, "time": 8, "color": "d8cbb0"},
	"market": {"name": "سوق", "produces": "", "rate": 0.0, "cost": {"wood": 120, "stone": 100}, "time": 20, "color": "a33f6b"},
	"hall": {"name": "دار البلدية", "produces": "gold", "rate": 0.2, "cost": {"wood": 200, "stone": 200}, "time": 30, "color": "b5523b"},
	"farm": {"name": "مزرعة", "produces": "food", "rate": 1.0, "cost": {"wood": 60, "stone": 20}, "time": 10, "color": "d9b44a"},
	"lumber": {"name": "منشرة", "produces": "wood", "rate": 1.0, "cost": {"wood": 40, "stone": 40}, "time": 10, "color": "6b4a2b"},
	"quarry": {"name": "محجر", "produces": "stone", "rate": 0.8, "cost": {"wood": 70, "stone": 20}, "time": 12, "color": "8d8d8d"},
	"iron": {"name": "منجم حديد", "produces": "iron", "rate": 0.6, "cost": {"wood": 80, "stone": 60}, "time": 15, "color": "4a5a70"},
	"store": {"name": "مخزن", "produces": "", "rate": 0.0, "cost": {"wood": 100, "stone": 80}, "time": 15, "color": "8a6d4b"},
}

var slot := 1
var res := {}
var buildings := {}  # "x,z" -> {type, level, done}
var last := 0.0
var tax := 1
var owned := [World.HOME]
var owners := []
var realms := {}
var raid := {}
var difficulty := 1
var next_ai := 0.0
var tech := {}
var research := {}
var mission := 0
var side := []
var repelled := 0
var army := {}
var queue := []  # {unit, done}, sorted per training building

func new_game(now: float) -> void:
	res = {"wood": 300.0, "stone": 300.0, "iron": 150.0, "food": 200.0, "gold": 50.0}
	buildings = {"0,0": {"type": "hall", "level": 1, "done": 0.0}}
	last = now
	tax = 1
	owned = [World.HOME]
	_reset_world(now)
	tech = {}
	research = {}
	mission = 0
	side = []
	repelled = 0
	army = {}
	queue = []

func capacity() -> float:
	var total := 1000.0
	for b in buildings.values():
		if b.type == "store":
			total += 500.0 * b.level
	return total * (1.0 + 0.2 * tier("logistics"))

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
	b.done = now + build_time(b.type, b.level)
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
	for q in queue:
		if q.done <= now:
			ends.append(q.done)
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
		for q in queue.duplicate():
			if q.done <= e:
				army[q.unit] = army.get(q.unit, 0) + 1
				queue.erase(q)
				changed = true
	last = maxf(last, now)
	if not research.is_empty() and research.done <= now:
		tech[research.id] = tier(research.id) + 1
		research = {}
		changed = true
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
		var mult: float = TAXES[tax].gold * (1.0 + 0.15 * tier("economy")) if k == "gold" else TAXES[tax].work * staff()
		res[k] = minf(cap, res[k] + DEFS[b.type].rate * b.level * mult * bonus(k) * fed * seconds)

func population() -> int:
	var total := 5
	for b in buildings.values():
		if b.type == "house":
			total += 5 * b.level
	return total

func jobs() -> int:
	var total := 0
	for b in buildings.values():
		if not b.type in ["hall", "house", "wall"]:
			total += 2 * b.level
	return total

## Share of jobs that are filled; scales all workplace output.
func staff() -> float:
	return 1.0 if jobs() == 0 else minf(1.0, float(population()) / jobs())

func food_rate() -> float:
	var total := 0.0
	for b in buildings.values():
		if b.type == "farm":
			total += DEFS.farm.rate * b.level * TAXES[tax].work * staff() * bonus("food") * (1.0 + 0.15 * tier("agri"))
		elif not b.type in ["hall", "wall"]:
			total -= EAT * b.level
	for k in army:
		total -= 0.02 * army[k]
	return total

func level_of(type: String) -> int:
	var best := 0
	for b in buildings.values():
		if b.type == type:
			best = maxi(best, b.level)
	return best

## Queues one soldier. Higher building levels train faster.
func train(unit: String, now: float) -> bool:
	tick(now)
	var u: Dictionary = UNITS[unit]
	var level := level_of(u.at)
	if level == 0 or queued(u.at) >= 10:
		return false
	for k in u.cost:
		if res[k] < u.cost[k]:
			return false
	var start_at := now
	for q in queue:
		if UNITS[q.unit].at == u.at:
			start_at = maxf(start_at, q.done)
	for k in u.cost:
		res[k] -= u.cost[k]
	queue.append({"unit": unit, "done": start_at + u.time / (1.0 + 0.2 * (level - 1)) * (1.0 - 0.1 * tier("logistics"))})
	return true

func queued(at: String) -> int:
	return queue.filter(func(q): return UNITS[q.unit].at == at).size()

## Each owned territory adds 10% to its resource.
func bonus(kind: String) -> float:
	return 1.0 + 0.1 * owned.filter(func(i): return i != World.HOME and World.LAYOUT[i] == kind).size()

func reachable(target: int) -> bool:
	return not target in owned and owned.any(func(i): return World.adjacent(i, target))

## Sends the whole army against a neighbouring territory.
func attack(target: int, formation: int, now: float) -> Dictionary:
	tick(now)
	var level := level_at(target)
	var result := Battle.fight(boosted(), UNITS, army, Battle.camp_army(level), 1.4 if level >= 3 else 1.0, formation)
	result["sent"] = army.duplicate()
	result["level"] = level
	army = result.left.duplicate()
	if result.won:
		var loot := {"wood": 150, "stone": 150, "iron": 80, "food": 100, "gold": 50}
		for k in loot:
			loot[k] *= level
			res[k] = minf(capacity(), res[k] + loot[k])
		result["loot"] = loot
		owned.append(target)
		owners[target] = "me"
	return result

func _reset_world(now: float) -> void:
	owners = range(25).map(func(i): return "me" if i in owned else World.owner_of(i))
	realms = {}
	for name in AI.PLANS:
		realms[name] = {"points": 0.0, "fort": 0}
	raid = {}
	next_ai = now + 300.0

func level_at(i: int) -> int:
	var fort: int = realms[owners[i]].fort if realms.has(owners[i]) else 0
	return mini(10, World.level_of(i) + fort)

## Returns news to show, or "". Kingdoms pause while the game is closed.
func ai_update(now: float) -> String:
	if not raid.is_empty() and now >= raid.at:
		return _defend(now)
	if now < next_ai:
		return ""
	next_ai = now + AI.STEP
	return AI.step(self, now)

func _defend(now: float) -> String:
	tick(now)
	var target := int(raid.target)
	var by: String = raid.by
	raid = {}
	var attackers := Battle.camp_army(clampi(owned.size() / 3 + difficulty, 1, 8))
	var defenders := army.duplicate()
	defenders["archer"] = defenders.get("archer", 0) + 3 * level_of("tower")
	var result := Battle.fight(UNITS, boosted(), attackers, defenders, 1.0 + (0.3 + 0.1 * tier("defense")) * level_of("wall"), 0)
	for k in army:
		army[k] = mini(army[k], result.enemy.get(k, 0))
	var who: String = World.OWNERS[by].name
	if not result.won:
		repelled += 1
		res.gold = minf(capacity(), res.gold + 50)
		return "صددت هجوم %s! +50 ذهب" % who
	if target != World.HOME:
		owned.erase(target)
		owners[target] = by
		return "%s انتزعت منك أرضاً" % who
	for k in res:
		res[k] *= 0.7
	return "%s نهبت قريتك" % who

func tier(id: String) -> int:
	return tech.get(id, 0)

func build_time(type: String, level: int) -> float:
	return DEFS[type].time * (level + 1) * (1.0 - 0.15 * tier("construction"))

## Player units with research bonuses applied.
func boosted() -> Dictionary:
	var out := UNITS.duplicate(true)
	for k in out:
		var mult := 1.0 + 0.1 * tier(Campaign.BRANCH[k])
		out[k].atk *= mult
		out[k].def *= mult
	return out

func tech_cost(id: String) -> Dictionary:
	return {"gold": 100 * (tier(id) + 1), "iron": 60 * (tier(id) + 1)}

## One research at a time; needs an academy, three tiers each.
func study(id: String, now: float) -> bool:
	tick(now)
	if level_of("academy") == 0 or not research.is_empty() or tier(id) >= 3:
		return false
	var c := tech_cost(id)
	if res.gold < c.gold or res.iron < c.iron:
		return false
	res.gold -= c.gold
	res.iron -= c.iron
	research = {"id": id, "done": now + 45.0 * (tier(id) + 1) / level_of("academy")}
	return true

## index -1 is the current story mission, otherwise a side quest.
func claim(index: int) -> bool:
	if index < 0 and mission >= Campaign.MAIN.size() or index in side:
		return false
	var q: Array = Campaign.MAIN[mission] if index < 0 else Campaign.SIDE[index]
	if Campaign.progress(self, q) < q[4]:
		return false
	res.gold = minf(capacity(), res.gold + q[5])
	if index < 0:
		mission += 1
	else:
		side.append(index)
	return true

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

func slot_path() -> String:
	return PATH if slot == 1 else "user://save%d.json" % slot

func save_game(path := "") -> bool:
	if path == "":
		path = slot_path()
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": VERSION, "res": res, "buildings": buildings, "last": last, "tax": tax, "owned": owned, "owners": owners, "realms": realms, "raid": raid, "difficulty": difficulty, "tech": tech, "research": research, "mission": mission, "side": side, "repelled": repelled, "army": army, "queue": queue}))
	f.close()
	if _read(path) != null:
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

func load_game(path := "") -> bool:
	if path == "":
		path = slot_path()
	for p in [path, path + ".bak"]:
		var d = _read(p)
		if d != null:
			res = d.res
			buildings = d.buildings
			last = d.last
			tax = clampi(int(d.get("tax", 1)), 0, 2)
			for b in buildings.values():
				b.level = int(b.level)
			owned = d.get("owned", [World.HOME]).map(func(i): return int(i))
			_reset_world(Time.get_unix_time_from_system())
			if d.get("owners", []).size() == 25:
				owners = d.owners
				realms = d.realms
				raid = d.raid
				difficulty = clampi(int(d.difficulty), 0, 2)
			tech = {}
			for k in d.get("tech", {}):
				tech[k] = int(d.tech[k])
			research = d.get("research", {})
			mission = int(d.get("mission", 0))
			side = d.get("side", []).map(func(i): return int(i))
			repelled = int(d.get("repelled", 0))
			army = {}
			for k in d.get("army", {}):
				if UNITS.has(k):
					army[k] = int(d.army[k])
			queue = d.get("queue", []).filter(func(q): return UNITS.has(q.get("unit")))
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
