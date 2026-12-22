extends RefCounted
## The strategic map: a 5x5 grid of territories.

const HOME := 22
const OWNERS := {"north": {"name": "مملكة الشمال", "color": "7a2e2e"}, "east": {"name": "مملكة الشرق", "color": "2e4a7a"}, "west": {"name": "مملكة الغرب", "color": "5b3a6e"}, "free": {"name": "أرض محايدة", "color": "6b6455"}}
const KINDS := {"wood": "غابة", "stone": "جبل", "iron": "منجم", "food": "سهول", "gold": "مدينة"}
const LAYOUT := ["gold", "stone", "gold", "iron", "gold", "wood", "iron", "stone", "food", "stone", "food", "wood", "gold", "iron", "wood", "stone", "food", "wood", "food", "iron", "iron", "wood", "gold", "food", "stone"]

static func owner_of(i: int) -> String:
	if i < 10:
		return "north"
	if i >= 20 or i in [12, 17]:
		return "free"
	return "west" if i % 5 < 2 else "east"

static func level_of(i: int) -> int:
	if i in [0, 4]:
		return 9
	if i == 2:
		return 10
	return clampi(absi(i / 5 - 4) + absi(i % 5 - 2), 1, 8)

static func adjacent(a: int, b: int) -> bool:
	return absi(a / 5 - b / 5) + absi(a % 5 - b % 5) == 1
