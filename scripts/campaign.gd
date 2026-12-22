extends RefCounted
## Story missions, side quests and technologies.

const CHAPTERS := ["الفصل 1: قرية من الرماد", "الفصل 2: راية وسيف", "الفصل 3: عرش الإمبراطورية"]
# [chapter, text, kind, argument, needed, gold reward]
const MAIN := [
	[0, "أطعم شعبك: ابنِ 4 مزارع", "count", "farm", 4, 100],
	[0, "بلغ 30 ساكناً", "pop", "", 30, 120],
	[0, "جهّز 10 جنود", "army", "", 10, 150],
	[1, "امتلك 5 أراضٍ", "lands", "", 5, 200],
	[1, "ابنِ الأكاديمية", "count", "academy", 1, 200],
	[1, "صد غارتين", "raids", "", 2, 300],
	[2, "أكمل 6 أبحاث", "tech", "", 6, 400],
	[2, "امتلك 15 أرضاً", "lands", "", 15, 500],
	[2, "وحّد البلاد: 25 أرضاً", "lands", "", 25, 1500]]
const SIDE := [
	[0, "الحارس: ابنِ برجين", "count", "tower", 2, 150],
	[0, "التاجر: اجمع 1500 ذهب", "gold", "", 1500, 100],
	[0, "القائد: جيش من 30", "army", "", 30, 300]]
const TECHS := {"agri": "الزراعة", "economy": "الاقتصاد", "construction": "البناء", "infantry": "المشاة", "archery": "الرماية", "cavalry": "الفروسية", "siege": "الحصار", "defense": "الدفاع", "logistics": "الإمداد"}
const EFFECTS := {"agri": "غذاء +15%", "economy": "ذهب +15%", "construction": "بناء أسرع", "infantry": "مشاة +10%", "archery": "رماة +10%", "cavalry": "فرسان +10%", "siege": "منجنيق +10%", "defense": "أسوار أقوى", "logistics": "سعة وتدريب"}
const BRANCH := {"spear": "infantry", "sword": "infantry", "archer": "archery", "crossbow": "archery", "scout": "cavalry", "light": "cavalry", "heavy": "cavalry", "catapult": "siege"}

static func progress(s, q: Array) -> int:
	match q[2]:
		"count":
			return s.buildings.values().filter(func(b): return b.type == q[3] and b.level > 0).size()
		"pop":
			return s.population()
		"army":
			var total := 0
			for k in s.army:
				total += s.army[k]
			return total
		"lands":
			return s.owned.size()
		"raids":
			return s.repelled
		"tech":
			var sum := 0
			for k in s.tech:
				sum += s.tech[k]
			return sum
	return int(s.res.gold)
