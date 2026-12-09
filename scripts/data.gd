extends Node
# بيانات اللعبة: الوحوش، النُّدرة، الصناديق، المراحل

const EL := {
	"fire": {"name": "نار", "icon": "🔥", "color": Color(1.0, 0.48, 0.17)},
	"water": {"name": "ماء", "icon": "💧", "color": Color(0.23, 0.72, 1.0)},
	"nature": {"name": "طبيعة", "icon": "🌿", "color": Color(0.37, 0.83, 0.35)},
	"shadow": {"name": "ظلّ", "icon": "🌑", "color": Color(0.62, 0.36, 1.0)},
	"storm": {"name": "عاصفة", "icon": "⚡", "color": Color(0.55, 0.8, 1.0)},
}
const RAR := {
	"c": {"name": "عادي", "color": Color(0.72, 0.72, 0.76), "glow": Color(0.85, 0.85, 0.9)},
	"r": {"name": "نادر", "color": Color(0.25, 0.6, 1.0), "glow": Color(0.45, 0.75, 1.0)},
	"e": {"name": "ملحمي", "color": Color(0.7, 0.32, 1.0), "glow": Color(0.85, 0.5, 1.0)},
	"l": {"name": "أسطوري", "color": Color(1.0, 0.72, 0.15), "glow": Color(1.0, 0.85, 0.35)},
}
const RAR_ORDER := ["c", "r", "e", "l"]

# كلّ وحش إله شكلين: الثاني يطلع بالتطوّر (المستوى 3)
const MONS := {
	"fire": {"names": ["جمرون", "بركان"], "el": "fire", "rar": "c", "hp": 520, "atk": 52, "spd": 9, "ult": "slam", "ult_names": ["ضربة الحمم", "زلزال البركان"]},
	"nature": {"names": ["غابور", "حارس الغابة"], "el": "nature", "rar": "r", "hp": 600, "atk": 46, "spd": 8, "ult": "heal", "ult_names": ["نسغ الحياة", "ربيع الغابة"]},
	"water": {"names": ["موجان", "ملك الأعماق"], "el": "water", "rar": "r", "hp": 540, "atk": 50, "spd": 10, "ult": "wave", "ult_names": ["موجة", "طوفان الأعماق"]},
	"shadow": {"names": ["ظلّاب", "سيّد الظلال"], "el": "shadow", "rar": "e", "hp": 480, "atk": 64, "spd": 12, "ult": "drain", "ult_names": ["مخلب الظلّ", "التهام الأرواح"]},
	"storm": {"names": ["تنّين العاصفة", "إمبراطور الرعد"], "el": "storm", "rar": "l", "hp": 560, "atk": 66, "spd": 13, "ult": "storm", "ult_names": ["صاعقة", "غضب السماء"]},
}
const ULT_DESC := {
	"slam": "يضرب الأرض: ضرر كبير على كلّ الأعداء",
	"heal": "يشافي كلّ فريقه",
	"wave": "موجة تضرب الكلّ وتشافي فريقه شوي",
	"drain": "ضربة قاتلة على أضعف عدو ويمتصّ حياته",
	"storm": "صواعق على الكلّ وممكن تشلّهم دور",
}
const MAX_LV := 5
const EVOLVE_LV := 3
const PITY := 40
const STAGES := 30
const FREE_CHEST_SEC := 3 * 3600

const CHESTS := [
	{"id": "wood", "name": "صندوق خشبي", "cost": 100, "cards": 3, "odds": {"c": 70, "r": 24, "e": 5.2, "l": 0.8}, "min": ""},
	{"id": "gold", "name": "صندوق ذهبي", "cost": 400, "cards": 5, "odds": {"c": 45, "r": 36, "e": 16, "l": 3}, "min": "r"},
]

func form(lv: int) -> int:
	return 2 if lv >= EVOLVE_LV else 1

func model_path(id: String, lv: int) -> String:
	return "res://assets/monsters/%s_%d.glb" % [id, form(lv)]

func card_path(id: String, lv: int) -> String:
	return "res://assets/cards/%s_%d.jpg" % [id, form(lv)]

func mon_name(id: String, lv: int) -> String:
	return MONS[id]["names"][form(lv) - 1]

func ult_name(id: String, lv: int) -> String:
	return MONS[id]["ult_names"][form(lv) - 1]

func stats(id: String, lv: int) -> Dictionary:
	var m: Dictionary = MONS[id]
	var k := (1.0 + 0.28 * (lv - 1)) * (1.15 if lv >= EVOLVE_LV else 1.0)
	return {"hp": int(m["hp"] * k), "atk": int(m["atk"] * k), "spd": int(m["spd"]) + lv - 1}

func power(id: String, lv: int) -> int:
	var s := stats(id, lv)
	return int(s["hp"] * 0.25 + s["atk"] * 3 + s["spd"] * 6)

func el_mult(a: String, d: String) -> float:
	var beats := {"fire": "nature", "nature": "water", "water": "fire"}
	if beats.get(a, "") == d: return 1.5
	if beats.get(d, "") == a: return 0.7
	return 1.0

func ids_of(rar: String) -> Array:
	var out := []
	for k in MONS:
		if MONS[k]["rar"] == rar: out.append(k)
	return out

# فريق العدوّ لكلّ مرحلة (ثابت بالبذرة)
func stage_team(n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7919
	var pool := ["fire", "nature", "water"]
	if n >= 4: pool.append("shadow")
	if n >= 10: pool.append("storm")
	var size := 1 if n == 1 else (2 if n <= 3 else 3)
	var base_lv := 1 + int((n - 1) / 6.0)
	var team := []
	for i in size:
		var lv := clampi(base_lv + (1 if (n % 5 == 0 and i == 0) else 0) + (rng.randi_range(0, 1) if n > 6 else 0), 1, MAX_LV)
		team.append({"id": pool[rng.randi_range(0, pool.size() - 1)], "lv": lv})
	return team

func stage_reward(n: int) -> int:
	return 45 + 18 * n
