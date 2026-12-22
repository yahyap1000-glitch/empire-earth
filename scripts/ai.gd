extends RefCounted
## Offline kingdom AI: each step every kingdom earns points and takes one action.

const World = preload("res://scripts/world.gd")
const STEP := 120.0
const WARNING := 90.0
const COST := {"raid": 30.0, "expand": 40.0, "fort": 50.0}
const PLANS := {"north": ["raid", "expand", "fort"], "east": ["fort", "raid", "expand"], "west": ["expand", "raid", "fort"]}
const DIFFICULTY := [{"name": "سهل", "mult": 0.6}, {"name": "عادي", "mult": 1.0}, {"name": "صعب", "mult": 1.5}]

static func step(s, now: float) -> String:
	var news := ""
	for name in PLANS:
		var realm: Dictionary = s.realms[name]
		var lands := range(25).filter(func(i): return s.owners[i] == name)
		if lands.is_empty():
			continue
		realm.points += 2.0 * lands.size() * DIFFICULTY[s.difficulty].mult
		for action in PLANS[name]:
			if realm.points < COST[action]:
				continue
			var targets := _near(s, lands, "me" if action == "raid" else "free")
			if action == "raid" and not targets.is_empty() and s.raid.is_empty():
				s.raid = {"by": name, "target": targets.min(), "at": now + WARNING}
				news = "تحذير: %s ستهاجمك خلال %d ثانية!" % [World.OWNERS[name].name, WARNING]
			elif action == "expand" and not targets.is_empty():
				s.owners[targets.max()] = name
				news = "%s توسعت" % World.OWNERS[name].name
			elif action == "fort" and realm.fort < 2:
				realm.fort = int(realm.fort) + 1
				news = "%s عززت دفاعاتها" % World.OWNERS[name].name
			else:
				continue
			realm.points -= COST[action]
			break
	return news

static func _near(s, lands: Array, wanted: String) -> Array:
	return range(25).filter(func(i): return s.owners[i] == wanted and lands.any(func(j): return World.adjacent(i, j)))
