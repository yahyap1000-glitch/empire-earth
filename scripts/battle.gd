extends RefCounted
## Deterministic battle resolution: the same armies always give the same result.

const BEATS := {"spear": ["scout", "light", "heavy"], "sword": ["spear"], "archer": ["spear"], "crossbow": ["sword"], "light": ["archer", "crossbow"], "heavy": ["sword"]}
const FORMATIONS := [{"name": "متوازن", "atk": 1.0, "def": 1.0}, {"name": "هجومي", "atk": 1.25, "def": 0.75}, {"name": "دفاعي", "atk": 0.8, "def": 1.3}]

static func camp_army(level: int) -> Dictionary:
	var army := {"spear": 3 * level}
	if level >= 2:
		army["archer"] = 2 * level
	if level >= 3:
		army["sword"] = level
	if level >= 4:
		army["light"] = level - 2
	if level >= 6:
		army["heavy"] = level - 4
	return army

static func fight(au: Dictionary, du: Dictionary, army: Dictionary, defenders: Dictionary, wall: float, formation: int) -> Dictionary:
	var a := _pool(au, army)
	var d := _pool(du, defenders)
	var start := _total(a)
	var f: Dictionary = FORMATIONS[formation]
	var walls: float = 1.0 if army.get("catapult", 0) > 0 else wall
	var rounds := 0
	while rounds < 40 and _total(d) > 0.0 and _total(a) > start * 0.35:
		var to_d := _damage(au, du, a, d, f.atk, walls)
		var to_a := _damage(du, au, d, a, 1.0, f.def)
		_apply(d, to_d)
		_apply(a, to_a)
		rounds += 1
	var left := {}
	for k in a:
		left[k] = ceili(a[k] / au[k].hp)
	var enemy := {}
	for k in d:
		enemy[k] = ceili(d[k] / du[k].hp)
	return {"won": _total(d) <= 0.0, "rounds": rounds, "left": left, "enemy": enemy}

static func _pool(units: Dictionary, army: Dictionary) -> Dictionary:
	var out := {}
	for k in army:
		if army[k] > 0:
			out[k] = float(army[k] * units[k].hp)
	return out

static func _total(pool: Dictionary) -> float:
	var sum := 0.0
	for k in pool:
		sum += pool[k]
	return sum

static func _damage(fu: Dictionary, tu: Dictionary, from: Dictionary, to: Dictionary, atk: float, def: float) -> Dictionary:
	var out := {}
	var total := _total(to)
	for t in to:
		out[t] = 0.0
		for k in from:
			var bonus := 1.5 if t in BEATS.get(k, []) else 1.0
			out[t] += ceilf(from[k] / fu[k].hp) * fu[k].atk * atk * bonus * (to[t] / total) * 10.0 / (10.0 + tu[t].def * def)
	return out

static func _apply(pool: Dictionary, damage: Dictionary) -> void:
	for k in damage:
		pool[k] = maxf(0.0, pool[k] - damage[k])
