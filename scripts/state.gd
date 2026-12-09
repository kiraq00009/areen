extends Node
# حالة اللاعب + الحفظ (user://save.json)
signal changed

const PATH := "user://save.json"
const VER := 1
var coins := 250
var cards: Array = []      # [{uid, id, lv, new}]
var team: Array = []       # uids
var stage := 1
var next_uid := 1
var pity := 0
var free_at := 0
var seen: Array = []       # "id_form"
var wins := 0

func _ready() -> void:
	load_game()

func fresh() -> void:
	coins = 250; cards = []; team = []; stage = 1; next_uid = 1; pity = 0; free_at = 0; seen = []; wins = 0
	for id in ["fire", "water", "nature"]:
		var c := add_card(id)
		c["new"] = false
		team.append(c["uid"])
	save_game()

func load_game() -> void:
	if not FileAccess.file_exists(PATH):
		fresh(); return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(d) != TYPE_DICTIONARY or int(d.get("v", 0)) != VER:
		fresh(); return
	coins = int(d["coins"]); cards = d["cards"]; team = d["team"]; stage = int(d["stage"])
	next_uid = int(d["next_uid"]); pity = int(d["pity"]); free_at = int(d["free_at"]); seen = d["seen"]; wins = int(d["wins"])
	for c in cards:
		c["uid"] = int(c["uid"]); c["lv"] = int(c["lv"])
	for i in team.size(): team[i] = int(team[i])

func save_game() -> void:
	var d := {"v": VER, "coins": coins, "cards": cards, "team": team, "stage": stage, "next_uid": next_uid, "pity": pity, "free_at": free_at, "seen": seen, "wins": wins}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	changed.emit()

func now() -> int:
	return int(Time.get_unix_time_from_system())

func add_card(id: String, lv := 1) -> Dictionary:
	var key := "%s_%d" % [id, Data.form(lv)]
	var c := {"uid": next_uid, "id": id, "lv": lv, "new": not seen.has(key)}
	next_uid += 1
	if not seen.has(key): seen.append(key)
	cards.append(c)
	return c

func card(uid: int) -> Dictionary:
	for c in cards:
		if c["uid"] == uid: return c
	return {}

func team_cards() -> Array:
	var out := []
	for u in team:
		var c := card(u)
		if not c.is_empty(): out.append(c)
	return out

func add_coins(n: int) -> void:
	coins += n; save_game()

# ---------- الدمج ----------
func merge_partner(c: Dictionary) -> Dictionary:
	if c["lv"] >= Data.MAX_LV: return {}
	for o in cards:
		if o["uid"] != c["uid"] and o["id"] == c["id"] and o["lv"] == c["lv"]: return o
	return {}

func mergeable() -> Array:
	var out := []
	for c in cards:
		if not merge_partner(c).is_empty(): out.append(c["uid"])
	return out

func merge(c: Dictionary) -> Dictionary:
	var p := merge_partner(c)
	if p.is_empty(): return {}
	# نخلّي النسخة اللي بالفريق
	var keep := c; var drop := p
	if team.has(p["uid"]) and not team.has(c["uid"]): keep = p; drop = c
	cards.erase(drop)
	team.erase(drop["uid"])
	keep["lv"] = int(keep["lv"]) + 1
	var key := "%s_%d" % [keep["id"], Data.form(keep["lv"])]
	if not seen.has(key): seen.append(key)
	save_game()
	return keep

# ---------- الصناديق ----------
func free_ready() -> bool:
	return now() >= free_at

func roll_rar(odds: Dictionary) -> String:
	pity += 1
	if pity >= Data.PITY:
		pity = 0; return "l"
	var r := randf() * 100.0
	var acc := 0.0
	for k in ["l", "e", "r", "c"]:
		acc += float(odds[k])
		if r < acc:
			if k == "l": pity = 0
			return k
	return "c"

# mode: buy | free | gift
func open_chest(chest_id: String, mode := "buy") -> Array:
	var ch: Dictionary = {}
	for x in Data.CHESTS:
		if x["id"] == chest_id: ch = x
	if mode == "buy":
		if coins < ch["cost"]: return []
		coins -= ch["cost"]
	elif mode == "free":
		if not free_ready(): return []
		free_at = now() + Data.FREE_CHEST_SEC
	var got := []
	var rars := []
	for i in ch["cards"]: rars.append(roll_rar(ch["odds"]))
	if ch["min"] != "" and not rars.has("r") and not rars.has("e") and not rars.has("l"):
		rars[0] = ch["min"]
	for r in rars:
		var pool := Data.ids_of(r)
		if pool.is_empty(): pool = Data.ids_of("c")
		got.append(add_card(pool[randi() % pool.size()]))
	got.sort_custom(func(a, b): return Data.RAR_ORDER.find(Data.MONS[a["id"]]["rar"]) < Data.RAR_ORDER.find(Data.MONS[b["id"]]["rar"]))
	while team.size() < 3:
		var added := false
		for c in got:
			if not team.has(c["uid"]) and team.size() < 3:
				team.append(c["uid"]); added = true
		if not added: break
	save_game()
	return got
