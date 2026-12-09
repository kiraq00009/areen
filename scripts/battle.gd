extends Node
# معركة ٣ ضدّ ٣ بالساحة: الأدوار حسب السرعة، الطاقة تتعبّى، تلمس وحشك حتى يطلق ضربته الخاصّة
const Monster := preload("res://scripts/monster.gd")

class U:
	var side := 0
	var i := 0
	var id := ""
	var lv := 1
	var hp := 0.0
	var max_hp := 0.0
	var atk := 0.0
	var spd := 0
	var gauge := 0.0
	var energy := 25.0
	var shield := 0.0
	var stun := 0
	var dead := false
	var home := Vector3.ZERO
	var face := 0.0
	var node: Node3D
	var bar: Control
	var hp_fill: ColorRect
	var sh_fill: ColorRect
	var en_fill: ColorRect
	var tap: Label

var arena: Node3D
var cam: Camera3D
var layer: Control
var units: Array = []
var queue: Array = []
var auto := false
var running := false
var focus = null
var focus_k := 0.0
const CAM_POS := Vector3(0, 5.6, 11.6)
const CAM_LOOK := Vector3(0, 1.0, -1.2)
const SLOT_X := [0.0, -1.85, 1.85]
const SLOT_Z := [2.3, 3.1, 3.1]

func setup(a: Node3D, c: Camera3D, ui: Control) -> void:
	arena = a; cam = c; layer = ui

func _spawn(side: int, i: int, c: Dictionary) -> U:
	var u := U.new()
	u.side = side; u.i = i; u.id = c["id"]; u.lv = c["lv"]
	var s := Data.stats(u.id, u.lv)
	u.hp = s["hp"]; u.max_hp = s["hp"]; u.atk = s["atk"]; u.spd = s["spd"]
	u.gauge = randf() * 40.0
	var z: float = SLOT_Z[i] * (1 if side == 0 else -1)
	u.home = Vector3(SLOT_X[i], 0, z)
	# فريقي ما يدير ظهره للكاميرا (الظهر مرسوم من الصورة الأماميّة): وقفة ثلاثة أرباع
	u.face = ([0.9, 1.2, -1.2][i] if side == 0 else 0.0)
	var m := Node3D.new(); m.set_script(Monster)
	arena.add_child(m)
	m.position = u.home + Vector3(0, 6, 0)
	m.rotation.y = u.face
	m.setup(Data.model_path(u.id, u.lv), 2.5 if u.lv >= Data.EVOLVE_LV else 2.2)
	u.node = m
	_make_bar(u)
	return u

func _make_bar(u: U) -> void:
	var b := Control.new()
	b.size = Vector2(150, 60); b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := UI.label(Data.mon_name(u.id, u.lv), 20)
	nm.position = Vector2(0, 0); nm.size = Vector2(150, 26)
	b.add_child(nm)
	var bg := ColorRect.new(); bg.color = Color(0, 0, 0, 0.7); bg.position = Vector2(15, 28); bg.size = Vector2(120, 12)
	b.add_child(bg)
	u.hp_fill = ColorRect.new(); u.hp_fill.color = Color(0.35, 0.9, 0.35) if u.side == 0 else Color(0.95, 0.3, 0.25)
	u.hp_fill.position = bg.position + Vector2(1, 1); u.hp_fill.size = Vector2(118, 10)
	b.add_child(u.hp_fill)
	u.sh_fill = ColorRect.new(); u.sh_fill.color = Color(0.65, 0.92, 1.0, 0.9)
	u.sh_fill.position = bg.position + Vector2(1, 1); u.sh_fill.size = Vector2(0, 10)
	b.add_child(u.sh_fill)
	var eb := ColorRect.new(); eb.color = Color(0, 0, 0, 0.7); eb.position = Vector2(25, 43); eb.size = Vector2(100, 6)
	b.add_child(eb)
	u.en_fill = ColorRect.new(); u.en_fill.color = Color(0.3, 0.8, 1.0)
	u.en_fill.position = eb.position + Vector2(1, 1); u.en_fill.size = Vector2(0, 4)
	b.add_child(u.en_fill)
	if u.side == 0:
		u.tap = UI.label("المسني!", 22, UI.GOLD, true)
		u.tap.position = Vector2(0, -30); u.tap.size = Vector2(150, 30); u.tap.visible = false
		b.add_child(u.tap)
	layer.add_child(b)
	u.bar = b

func _refresh(u: U) -> void:
	u.hp_fill.size.x = 118.0 * clampf(u.hp / u.max_hp, 0, 1)
	u.sh_fill.size.x = 118.0 * clampf(u.shield / u.max_hp, 0, 1)
	u.en_fill.size.x = 98.0 * clampf(u.energy / 100.0, 0, 1)
	var full := u.energy >= 100 and not u.dead
	u.en_fill.color = Color(1, 0.85, 0.3) if full else Color(0.3, 0.8, 1.0)
	if u.tap: u.tap.visible = full and not auto
	u.bar.visible = not u.dead

func _process(delta: float) -> void:
	if not running: return
	var t := Time.get_ticks_msec() / 1000.0
	for u in units:
		if u.bar and u.node:
			var head: Vector3 = u.node.global_position + Vector3(0, (2.9 if u.lv >= Data.EVOLVE_LV else 2.6), 0)
			if cam.is_position_behind(head): u.bar.visible = false; continue
			var p := cam.unproject_position(head)
			u.bar.position = p - Vector2(75, 60)
			if u.tap and u.tap.visible: u.tap.scale = Vector2.ONE * (1.0 + 0.08 * sin(t * 8.0)); u.tap.pivot_offset = Vector2(75, 15)
	# الكاميرا: تقريب على الضربة الخاصّة
	var pos := CAM_POS + Vector3(sin(t * 0.25) * 0.3, 0, 0)
	var look := CAM_LOOK
	if focus != null:
		var fp: Vector3 = focus
		pos = pos.lerp(fp + Vector3(2.4, 2.0, 3.2 if fp.z > 0 else -3.4), focus_k)
		look = look.lerp(fp + Vector3(0, 1.3, 0), focus_k)
	cam.position = cam.position.lerp(pos, minf(1.0, delta * 6.0))
	cam.look_at(look)

func _unhandled_input(e: InputEvent) -> void:
	if not running: return
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch and e.pressed: pos = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: pos = e.position
	else: return
	var best = null; var bd := 130.0
	for u in units:
		if u.side != 0 or u.dead: continue
		var p := cam.unproject_position(u.node.global_position + Vector3(0, 1.2, 0))
		var d := p.distance_to(pos)
		if d < bd: bd = d; best = u
	if best != null and best.energy >= 100 and not queue.has(best):
		queue.append(best)
		Sfx.play("click", 0.8, 1.3); Sfx.buzz(20)
		Fx.burst(best.node.global_position + Vector3(0, 1.4, 0), Color.WHITE, 24, 3.0)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func alive(side: int) -> Array:
	return units.filter(func(x): return x.side == side and not x.dead)

# يرجّع true إذا فاز اللاعب
func run(mine: Array, theirs: Array) -> bool:
	units.clear(); queue.clear()
	for i in mine.size(): units.append(_spawn(0, i, mine[i]))
	for i in theirs.size(): units.append(_spawn(1, i, theirs[i]))
	cam.position = CAM_POS + Vector3(0, 3, 4); cam.look_at(CAM_LOOK)
	running = true
	for u in units: _refresh(u)
	# دخول: كلّ وحش ينزل من فوق ويضرب الأرض
	Sfx.play("slide", 0.7)
	for u in units:
		var tw: Tween = u.node.create_tween()
		tw.tween_interval(0.12 * u.i + 0.25 * u.side)
		tw.tween_property(u.node, "position", u.home, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			Fx.ring(u.home, Data.EL[Data.MONS[u.id]["el"]]["color"], 2.5)
			Fx.burst(u.home + Vector3(0, 0.2, 0), Color(0.8, 0.7, 0.6), 18, 3.0, 0.08)
			Fx.shake(0.12); Sfx.play("boom", 0.35, 1.3))
	await wait(1.4)
	var turns := 0
	while alive(0).size() > 0 and alive(1).size() > 0 and turns < 300:
		turns += 1
		while queue.size() > 0:
			var q: U = queue.pop_front()
			if not q.dead and q.energy >= 100 and alive(1).size() > 0: await _ult(q)
		if alive(0).is_empty() or alive(1).is_empty(): break
		var nxt: U = null
		while nxt == null:
			for u in units:
				if u.dead: continue
				u.gauge += u.spd
				if u.gauge >= 100 and (nxt == null or u.gauge > nxt.gauge): nxt = u
		nxt.gauge -= 100
		if nxt.stun > 0:
			nxt.stun -= 1
			Fx.text(nxt.node.global_position + Vector3(0, 2.4, 0), "مشلول", Color(0.7, 0.85, 1), 70)
			await wait(0.4); continue
		if nxt.energy >= 100 and (nxt.side == 1 or auto): await _ult(nxt)
		else: await _attack(nxt, _pick(nxt))
		await wait(0.12)
	var win := alive(0).size() > 0
	for u in alive(0 if win else 1): u.node.play("Ultimate" if randf() < 0.5 else "Idle")
	await wait(1.4)
	running = false
	return win

func cleanup() -> void:
	running = false
	for u in units:
		if is_instance_valid(u.node): u.node.queue_free()
		if is_instance_valid(u.bar): u.bar.queue_free()
	units.clear()

func _pick(a: U) -> U:
	var foes := alive(1 - a.side)
	foes.sort_custom(func(x, y):
		var mx := Data.el_mult(Data.MONS[a.id]["el"], Data.MONS[x.id]["el"])
		var my := Data.el_mult(Data.MONS[a.id]["el"], Data.MONS[y.id]["el"])
		if mx != my: return mx > my
		return x.hp < y.hp)
	return foes[0] if randf() < 0.7 else foes[randi() % foes.size()]

func _face(u: U, target: Vector3) -> void:
	var d := target - u.node.global_position
	u.node.rotation.y = atan2(d.x, d.z)

func _move(u: U, to: Vector3, dur: float) -> void:
	_face(u, to)
	u.node.play("Walk", 0.1)
	var tw: Tween = u.node.create_tween()
	tw.tween_property(u.node, "position", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func _attack(a: U, t: U) -> void:
	var dir := (t.home - a.home).normalized()
	await _move(a, t.home - dir * 1.7, 0.5)
	_face(a, t.node.global_position)
	var len: float = a.node.play("Attack", 0.08)
	Sfx.play("slash", 0.5, 1.2)
	await wait(len * 0.45)
	var crit := randf() < 0.14
	var em := Data.el_mult(Data.MONS[a.id]["el"], Data.MONS[t.id]["el"])
	await _hurt(t, a.atk * em * randf_range(0.9, 1.1) * (1.7 if crit else 1.0), a, crit, em)
	a.energy += 34; _refresh(a)
	await wait(maxf(0.15, len * 0.4))
	await _move(a, a.home, 0.45)
	a.node.rotation.y = a.face
	a.node.idle()

func _hurt(t: U, dmg: float, from, crit := false, em := 1.0) -> void:
	var d := int(round(dmg))
	var left := float(d)
	if t.shield > 0:
		var s := minf(t.shield, left); t.shield -= s; left -= s
	t.hp -= left
	t.energy += 12
	var col: Color = Data.EL[Data.MONS[from.id]["el"]]["color"] if from != null else Color.WHITE
	var chest := t.node.global_position + Vector3(0, 1.3, 0)
	Fx.burst(chest, col, 48 if crit else 26, 6.5 if crit else 4.5)
	Fx.burst(chest, Color.WHITE, 10, 3.0, 0.06)
	Fx.shake(0.28 if crit else 0.12)
	Fx.text(chest + Vector3(0, 0.9, 0), ("%d!" % d) if crit else str(d), Color(1, 0.88, 0.3) if crit else (Color(1, 0.7, 0.3) if em > 1 else Color.WHITE), 120 if crit else 90)
	if em > 1: Fx.text(chest + Vector3(0, 0.3, 0), "تفوّق!", Color(1, 0.6, 0.3), 60, 0.8)
	Sfx.play("hit" if randf() < 0.5 else "hit2", 0.85)
	if crit: Sfx.buzz(40)
	if t.hp <= 0:
		t.hp = 0; t.dead = true
		t.node.play("Death", 0.08)
		Sfx.play("boom", 0.5, 1.2)
		get_tree().create_timer(1.6).timeout.connect(func():
			if is_instance_valid(t.node):
				var tw := t.node.create_tween(); tw.tween_property(t.node, "position:y", -1.5, 1.2))
	else:
		t.node.play("Hit", 0.06)
		get_tree().create_timer(0.55).timeout.connect(func():
			if not t.dead and is_instance_valid(t.node) and t.node.anim and t.node.anim.current_animation == "Hit": t.node.idle())
	_refresh(t)

func _ult(u: U) -> void:
	u.energy = 0; _refresh(u)
	var m: Dictionary = Data.MONS[u.id]
	var col: Color = Data.EL[m["el"]]["color"]
	var p := 1.4 if u.lv >= Data.EVOLVE_LV else 1.0
	var foes := alive(1 - u.side); var mates := alive(u.side)
	focus = u.node.global_position; focus_k = 0.0
	var tw := create_tween(); tw.tween_property(self, "focus_k", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	Fx.text(u.node.global_position + Vector3(0, 3.2, 0), Data.ult_name(u.id, u.lv), UI.GOLD, 130, 0.6)
	Fx.ring(u.home, col, 5.0); Fx.burst(u.node.global_position + Vector3(0, 1.2, 0), col, 50, 3.5)
	Sfx.play("bell", 0.6, 0.8); Sfx.buzz(30)
	# فريقي يزأر باتّجاه الكاميرا (حتى ما يبيّن الظهر)
	if u.side == 0: _face(u, Vector3(cam.position.x, 0, cam.position.z))
	else: _face(u, Vector3(0, 0, -u.home.z * 2))
	var len: float = u.node.play("Ultimate", 0.1)
	await wait(len * 0.48)
	Engine.time_scale = 0.35
	Fx.flash(col, 0.5); Sfx.play("boom", 1.0); Fx.shake(0.45)
	match m["ult"]:
		"heal":
			for t in mates:
				var n := minf(u.atk * 1.7 * p, t.max_hp - t.hp); t.hp += n
				Fx.burst(t.node.global_position + Vector3(0, 1, 0), Color(0.5, 1, 0.6), 40, 3.0); Fx.ring(t.home, Color(0.5, 1, 0.6), 3.0)
				Fx.text(t.node.global_position + Vector3(0, 2.6, 0), "+%d" % int(n), Color(0.5, 1, 0.6), 100)
				_refresh(t)
		_:
			for t in foes:
				Fx.ring(t.home, col, 4.0)
				if m["ult"] == "storm": Fx.pillar(t.home, col)
				else: Fx.burst(t.node.global_position + Vector3(0, 1.0, 0), col, 70, 8.0, 0.15)
	await wait(0.25)
	Engine.time_scale = 1.0
	focus_k = 1.0
	var tw2 := create_tween(); tw2.tween_property(self, "focus_k", 0.0, 0.4)
	match m["ult"]:
		"slam":
			for t in foes: await _hurt(t, u.atk * 1.5 * p, u, true); await wait(0.08)
		"wave":
			for t in foes: await _hurt(t, u.atk * 1.2 * p, u, false); await wait(0.08)
			for t in mates:
				var n := minf(u.atk * 0.5 * p, t.max_hp - t.hp); t.hp += n; _refresh(t)
		"storm":
			for t in foes:
				await _hurt(t, u.atk * 1.4 * p, u, false)
				if not t.dead and (u.lv >= Data.EVOLVE_LV or randf() < 0.5): t.stun = 1
				await wait(0.08)
		"drain":
			var weak: U = foes[0]
			for t in foes: if t.hp < weak.hp: weak = t
			var before := weak.hp
			await _hurt(weak, u.atk * 2.6 * p, u, true)
			var n := minf((before - maxf(0, weak.hp)) * 0.6, u.max_hp - u.hp); u.hp += n
			Fx.text(u.node.global_position + Vector3(0, 2.6, 0), "+%d" % int(n), Color(0.5, 1, 0.6), 90)
			_refresh(u)
	await wait(maxf(0.3, len * 0.35))
	focus = null
	u.node.rotation.y = u.face
	u.node.idle()
