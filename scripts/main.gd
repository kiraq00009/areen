extends Node
# عرين الوحوش — الشاشات: الرئيسيّة، الصناديق، وحوشي، تفاصيل الوحش، المعركة
const Arena := preload("res://scripts/arena.gd")
const Monster := preload("res://scripts/monster.gd")
const BattleS := preload("res://scripts/battle.gd")

var arena: Node3D
var ui: CanvasLayer
var screen: Control
var bars: Control
var battle: Node
var shown: Array = []
var view := "home"
var t := 0.0
var act_t := 3.0
var test := ""
var _tap := false
var detail_uid := -1
var coin_lbl: Label

func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="): test = a.substr(7)
	if test != "": State.fresh()
	arena = Node3D.new(); arena.set_script(Arena); add_child(arena)
	Fx.world = arena; Fx.cam = arena.cam
	ui = CanvasLayer.new(); add_child(ui)
	bars = Control.new(); _full(bars); bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(bars)
	var fl := CanvasLayer.new(); fl.layer = 10; add_child(fl)
	var fr := ColorRect.new(); fr.color = Color(1, 1, 1, 0); _full(fr); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(fr)
	Fx.flash_rect = fr
	battle = Node.new(); battle.set_script(BattleS); add_child(battle)
	battle.setup(arena, arena.cam, bars)
	State.changed.connect(func(): if is_instance_valid(coin_lbl): coin_lbl.text = str(State.coins))
	show_home()
	if test != "": _run_test()

# ---------------- أدوات ----------------
func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func vp() -> Vector2:
	return get_viewport().get_visible_rect().size

func _safe() -> Vector2:
	if not OS.has_feature("mobile"): return Vector2.ZERO
	var ws := DisplayServer.window_get_size()
	var sa := DisplayServer.get_display_safe_area()
	if ws.y <= 0: return Vector2.ZERO
	var k := vp().y / float(ws.y)
	return Vector2(maxf(0, sa.position.y) * k, maxf(0, ws.y - sa.end.y) * k)

func sleep(s: float) -> void:
	await get_tree().create_timer(s).timeout

func wait_tap(max_s: float) -> void:
	_tap = false
	var e := 0.0
	while e < max_s and not _tap:
		await get_tree().process_frame
		e += get_process_delta_time()

func _new_screen(dim := 0.0) -> Control:
	if is_instance_valid(screen): screen.queue_free()
	screen = Control.new(); _full(screen); screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen)
	if dim > 0:
		var d := ColorRect.new(); d.color = Color(0.04, 0.02, 0.08, dim); _full(d); d.mouse_filter = Control.MOUSE_FILTER_STOP
		screen.add_child(d)
	return screen

func _pill(parent: Control, text: String, icon: Texture2D, right: bool) -> Label:
	var p := PanelContainer.new()
	var st := UI.box(Color(0.08, 0.04, 0.14, 0.85), Color(1, 0.8, 0.35, 0.8), 26, 2)
	st.content_margin_left = 14; st.content_margin_right = 18; st.content_margin_top = 4; st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); p.add_child(h)
	if icon:
		var ic := TextureRect.new(); ic.texture = icon; ic.custom_minimum_size = Vector2(44, 44)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(ic)
	var l := UI.label(text, 30, UI.INK, true); h.add_child(l)
	parent.add_child(p)
	var sf := _safe()
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT)
	p.position = Vector2(vp().x - 20 - 220 if right else 20, sf.x + 18)
	p.custom_minimum_size = Vector2(0, 58)
	if right:
		p.resized.connect(func(): p.position.x = vp().x - 20 - p.size.x)
	return l

func _topbar(s: Control, back := false) -> void:
	coin_lbl = _pill(s, str(State.coins), UI.tex("res://assets/ui/gcoin.png"), true)
	if back:
		var b := UI.button("رجوع", false, 28)
		b.position = Vector2(20, _safe().x + 16)
		b.pressed.connect(show_home)
		s.add_child(b)
	else:
		_pill(s, "المرحلة %d" % State.stage, null, false)

func _toast(msg: String) -> void:
	var l := UI.label(msg, 30, UI.INK, true)
	var p := PanelContainer.new()
	var st := UI.box(Color(0.1, 0.05, 0.18, 0.95), UI.GOLD, 20, 2)
	st.content_margin_left = 24; st.content_margin_right = 24; st.content_margin_top = 10; st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st); p.add_child(l)
	ui.add_child(p)
	await get_tree().process_frame
	p.position = Vector2((vp().x - p.size.x) / 2, vp().y * 0.42)
	UI.pop(p)
	var tw := p.create_tween(); tw.tween_interval(1.4); tw.tween_property(p, "modulate:a", 0.0, 0.3); tw.tween_callback(p.queue_free)

func _overlay(alpha := 0.88) -> Control:
	var ov := ColorRect.new(); ov.color = Color(0.03, 0.01, 0.06, alpha); _full(ov)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	ov.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): _tap = true)
	ui.add_child(ov)
	return ov

func _center(c: Control, y_frac := 0.45) -> void:
	c.position = Vector2(vp().x / 2, vp().y * y_frac) - c.size / 2
	c.pivot_offset = c.size / 2

func _rays(parent: Control, color: Color, sz := 760.0, y_frac := 0.45) -> TextureRect:
	var r := TextureRect.new(); r.texture = UI.tex("res://assets/ui/rays.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.size = Vector2(sz, sz); r.modulate = Color(color, 0.9)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r); _center(r, y_frac)
	var tw := r.create_tween().set_loops(); tw.tween_property(r, "rotation", TAU, 14.0).from(0.0)
	var g := TextureRect.new(); g.texture = UI.tex("res://assets/ui/glow.png")
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.size = Vector2(sz, sz) * 0.8; g.modulate = Color(color, 0.85)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g); _center(g, y_frac)
	return r

# ---------------- الوحوش المعروضة بالساحة ----------------
func _clear_shown() -> void:
	for m in shown:
		if is_instance_valid(m): m.queue_free()
	shown.clear()

func _show_mons(cards: Array, layout: String) -> void:
	_clear_shown()
	var spots := [Vector3(0, 0, 0.9), Vector3(-1.55, 0, -0.5), Vector3(1.55, 0, -0.5)]
	for i in cards.size():
		var c: Dictionary = cards[i]
		var m := Node3D.new(); m.set_script(Monster)
		arena.add_child(m)
		var lv: int = c["lv"]
		if layout == "detail":
			m.position = Vector3.ZERO
			m.setup(Data.model_path(c["id"], lv), 2.9 if lv >= Data.EVOLVE_LV else 2.6)
		else:
			m.position = spots[i]
			m.rotation.y = -spots[i].x * 0.18
			m.setup(Data.model_path(c["id"], lv), 2.3 if lv >= Data.EVOLVE_LV else 2.05)
		shown.append(m)

func _process(delta: float) -> void:
	t += delta
	if battle.running: return
	var cam: Camera3D = arena.cam
	var pos: Vector3; var look: Vector3
	if view == "detail":
		pos = Vector3(sin(t * 0.3) * 0.6, 2.0, 6.4); look = Vector3(0, 0.75, 0)
		for m in shown: m.rotation.y = sin(t * 0.45) * 0.6
	else:
		pos = Vector3(sin(t * 0.18) * 1.6, 3.1, 8.6); look = Vector3(0, 0.55, 0)
	cam.position = cam.position.lerp(pos, minf(1.0, delta * 2.5))
	cam.look_at(look)
	# حركة عشوائيّة حتى الوحوش تبيّن حيّة
	act_t -= delta
	if act_t <= 0 and shown.size() > 0 and view in ["home", "detail"]:
		act_t = randf_range(2.8, 5.0)
		var m: Node3D = shown[randi() % shown.size()]
		m.play("Attack" if randf() < 0.6 else "Ultimate", 0.15)

# ---------------- الرئيسيّة ----------------
func show_home() -> void:
	view = "home"
	var s := _new_screen()
	_show_mons(State.team_cards(), "home")
	_topbar(s)
	var sf := _safe()
	var title := UI.label("عرين الوحوش", 84, UI.GOLD, true)
	title.position = Vector2(0, sf.x + 96); title.size = Vector2(vp().x, 110)
	s.add_child(title)
	var pw := 0
	for c in State.team_cards(): pw += Data.power(c["id"], c["lv"])
	var sub := UI.label("قوّة فريقك  %d" % pw, 30, UI.SUB)
	sub.position = Vector2(0, sf.x + 196); sub.size = Vector2(vp().x, 44)
	s.add_child(sub)
	# أسفل: زرّ القتال + التنقّل
	var fight := UI.button("قتال  —  المرحلة %d" % State.stage, true, 44)
	fight.custom_minimum_size = Vector2(520, 104)
	fight.position = Vector2((vp().x - 520) / 2, vp().y - sf.y - 300)
	fight.pressed.connect(start_battle)
	s.add_child(fight)
	var pulse := fight.create_tween().set_loops()
	fight.pivot_offset = Vector2(260, 52)
	pulse.tween_property(fight, "scale", Vector2.ONE * 1.04, 0.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(fight, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 24)
	nav.position = Vector2(40, vp().y - sf.y - 170); nav.size = Vector2(vp().x - 80, 140)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	s.add_child(nav)
	nav.add_child(_nav_btn("الصناديق", "res://assets/ui/chest_gold.png", State.free_ready(), show_chests))
	nav.add_child(_nav_btn("وحوشي", "res://assets/ui/cardback.jpg", State.mergeable().size() > 0, show_collection))

func _nav_btn(text: String, icon: String, dot: bool, cb: Callable) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(290, 130)
	var st := UI.box(Color(0.14, 0.08, 0.24, 0.92), Color(1, 0.8, 0.4, 0.55), 24, 2)
	for k in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(k, st)
	b.add_theme_stylebox_override("pressed", UI.box(Color(0.22, 0.12, 0.36, 0.95), UI.GOLD, 24, 3))
	b.pressed.connect(func(): Sfx.play("click", 0.6); cb.call())
	var ic := TextureRect.new(); ic.texture = UI.tex(icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(14, 10); ic.size = Vector2(110, 110); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	var l := UI.label(text, 36, UI.INK, true); l.position = Vector2(120, 0); l.size = Vector2(160, 130); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	if dot:
		var d := Panel.new(); d.add_theme_stylebox_override("panel", UI.box(Color(1, 0.25, 0.25), Color.WHITE, 16, 3))
		d.size = Vector2(32, 32); d.position = Vector2(262, -8); d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(d)
		var tw := d.create_tween().set_loops(); d.pivot_offset = Vector2(16, 16)
		tw.tween_property(d, "scale", Vector2.ONE * 1.25, 0.45); tw.tween_property(d, "scale", Vector2.ONE, 0.45)
	return b

# ---------------- الصناديق ----------------
func show_chests() -> void:
	view = "chests"
	var s := _new_screen(0.62)
	_topbar(s, true)
	var sf := _safe()
	var title := UI.label("الصناديق", 64, UI.GOLD, true)
	title.position = Vector2(0, sf.x + 100); title.size = Vector2(vp().x, 90); s.add_child(title)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 22)
	v.position = Vector2(30, sf.x + 210); v.size = Vector2(vp().x - 60, 900)
	s.add_child(v)
	# صندوق مجاني
	var free_ok := State.free_ready()
	var left := maxi(0, State.free_at - State.now())
	v.add_child(_chest_row("wood", "هديّة مجانيّة", "3 بطاقات كلّ 3 ساعات",
		"افتح!" if free_ok else "%d:%02d" % [left / 3600, (left % 3600) / 60], free_ok, func(): _open_chest("wood", "free")))
	for ch in Data.CHESTS:
		var odds: Dictionary = ch["odds"]
		var sub := "%d بطاقات · أسطوري %s٪" % [ch["cards"], str(odds["l"])]
		if ch["min"] != "": sub += " · نادر مضمون"
		var cid: String = ch["id"]
		v.add_child(_chest_row(cid, ch["name"], sub, str(ch["cost"]), State.coins >= int(ch["cost"]), func(): _open_chest(cid, "buy"), true))
	var pity := UI.label("كلّ %d بطاقة أسطوري مضمون — باقي %d" % [Data.PITY, Data.PITY - State.pity], 26, UI.SUB)
	v.add_child(pity)

func _chest_row(cid: String, name: String, sub: String, btn_text: String, enabled: bool, cb: Callable, coin := false) -> Control:
	var p := PanelContainer.new()
	var st := UI.box(Color(0.12, 0.07, 0.2, 0.95), Color(1, 0.8, 0.4, 0.4), 26, 2)
	st.content_margin_left = 16; st.content_margin_right = 16; st.content_margin_top = 12; st.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); p.add_child(h)
	var ic := TextureRect.new(); ic.texture = UI.tex("res://assets/ui/chest_%s.png" % cid)
	ic.custom_minimum_size = Vector2(170, 150); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(ic)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UI.label(name, 38, UI.INK, true))
	var sl := UI.label(sub, 22, UI.SUB); sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(sl)
	h.add_child(v)
	var b := UI.button(btn_text, true, 34)
	b.custom_minimum_size = Vector2(170, 84); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if coin:
		b.icon = UI.tex("res://assets/ui/gcoin.png"); b.add_theme_constant_override("icon_max_width", 40)
	b.disabled = not enabled
	b.pressed.connect(cb)
	h.add_child(b)
	return p

func _open_chest(cid: String, mode: String) -> void:
	var got := State.open_chest(cid, mode)
	if got.is_empty():
		_toast("ما عندك عملات كافية"); return
	await _reveal(cid, got)
	if view == "chests": show_chests()

func _best_rar(cards: Array) -> String:
	var best := "c"
	for c in cards:
		var r: String = Data.MONS[c["id"]]["rar"]
		if Data.RAR_ORDER.find(r) > Data.RAR_ORDER.find(best): best = r
	return best

func _reveal(cid: String, got: Array) -> void:
	var ov := _overlay()
	var best := _best_rar(got)
	var bc: Color = Data.RAR[best]["glow"]
	var rays := _rays(ov, bc if best != "c" else Color(1, 0.8, 0.45))
	var ch := TextureRect.new(); ch.texture = UI.tex("res://assets/ui/chest_%s.png" % cid)
	ch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ch.size = Vector2(420, 380); ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(ch); _center(ch, 0.5)
	UI.pop(ch, 0.3, 0.5)
	var hint := UI.label("المس حتى تفتح", 34, UI.INK, true)
	hint.position = Vector2(0, vp().y * 0.74); hint.size = Vector2(vp().x, 60); ov.add_child(hint)
	Sfx.play("slide", 0.6)
	await wait_tap(1.4 if test != "" else 6.0)
	hint.visible = false
	# يهتزّ ثلاث مرّات، وكلّ مرّة أقوى
	var base := ch.position
	for k in 3:
		var tw := ch.create_tween()
		for j in 6:
			tw.tween_property(ch, "position", base + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (8 + k * 7), 0.035)
		tw.tween_property(ch, "position", base, 0.04)
		tw.parallel().tween_property(ch, "scale", Vector2.ONE * (1.0 + 0.07 * (k + 1)), 0.08)
		Sfx.play("hit", 0.5, 0.8 + k * 0.15); Sfx.buzz(20 + k * 15)
		await sleep(0.38)
	Sfx.play("open", 1.0); Sfx.play("boom", 0.7)
	Fx.flash(bc if best != "c" else Color(1, 0.9, 0.6), 0.5)
	var tw2 := ch.create_tween().set_parallel()
	tw2.tween_property(ch, "scale", Vector2.ONE * 1.8, 0.3); tw2.tween_property(ch, "modulate:a", 0.0, 0.3)
	await sleep(0.3)
	ch.queue_free()
	for c in got:
		var r: String = Data.MONS[c["id"]]["rar"]
		var rc: Color = Data.RAR[r]["glow"]
		rays.modulate = Color(rc, 0.9)
		var back := TextureRect.new(); back.texture = UI.tex("res://assets/ui/cardback.jpg")
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; back.size = Vector2(340, 469); back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(back); _center(back)
		back.scale = Vector2.ONE * 0.2; back.rotation = -0.5
		var tw := back.create_tween().set_parallel()
		tw.tween_property(back, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(back, "rotation", 0.0, 0.28)
		Sfx.play("place", 0.7)
		await sleep(0.3 if r in ["c", "r"] else 0.7)
		if r in ["e", "l"]:
			# ترقّب: يرتجف الكارت قبل ما ينقلب
			var tw3 := back.create_tween()
			for j in 8: tw3.tween_property(back, "rotation", randf_range(-0.06, 0.06), 0.05)
			tw3.tween_property(back, "rotation", 0.0, 0.05)
			await sleep(0.45)
		var tf := back.create_tween(); tf.tween_property(back, "scale:x", 0.0, 0.12)
		await tf.finished
		back.queue_free()
		var face := UI.card(c, 340.0, "جديد!" if c.get("new", false) else "")
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(face); _center(face)
		face.scale = Vector2(0, 1)
		var tf2 := face.create_tween(); tf2.tween_property(face, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var rl := UI.label(Data.RAR[r]["name"] + ("!" if r != "c" else ""), 64 if r in ["e", "l"] else 46, rc, true)
		rl.position = Vector2(0, vp().y * 0.45 - 330); rl.size = Vector2(vp().x, 90); rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(rl); UI.pop(rl)
		if r in ["e", "l"]:
			Fx.flash(rc, 0.6); Sfx.play("boom", 1.0); Sfx.play("win", 0.7); Sfx.buzz(80)
		elif r == "r":
			Sfx.play("coin", 0.8, 1.2)
		else:
			Sfx.play("place", 0.8, 1.2)
		await wait_tap((2.2 if r in ["e", "l"] else 1.1) if test != "" else (4.0 if r in ["e", "l"] else 2.0))
		var to := face.create_tween().set_parallel()
		to.tween_property(face, "position:y", face.position.y - 200, 0.2); to.tween_property(face, "modulate:a", 0.0, 0.2)
		rl.queue_free()
		get_tree().create_timer(0.25).timeout.connect(face.queue_free)
	# الملخّص
	rays.modulate.a = 0.35
	var title := UI.label("حصلت على", 54, UI.GOLD, true)
	title.position = Vector2(0, vp().y * 0.14); title.size = Vector2(vp().x, 80); ov.add_child(title)
	var flow := HFlowContainer.new(); flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 14); flow.add_theme_constant_override("v_separation", 14)
	flow.position = Vector2(20, vp().y * 0.23); flow.size = Vector2(vp().x - 40, 700)
	ov.add_child(flow)
	for c in got:
		var cw := UI.card(c, 196.0, "جديد!" if c.get("new", false) else "", false)
		cw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flow.add_child(cw); UI.pop(cw)
		c["new"] = false
	State.save_game()
	var ok := UI.button("تمام", true, 40); ok.custom_minimum_size = Vector2(300, 90)
	ok.position = Vector2((vp().x - 300) / 2, vp().y * 0.84); ov.add_child(ok)
	var done := [false]
	ok.pressed.connect(func(): done[0] = true)
	var e := 0.0
	while not done[0] and e < (2.5 if test != "" else 1e9):
		await get_tree().process_frame; e += get_process_delta_time()
	ov.queue_free()

# ---------------- وحوشي ----------------
func show_collection() -> void:
	view = "collection"
	var s := _new_screen(0.7)
	_topbar(s, true)
	var sf := _safe()
	var title := UI.label("وحوشي", 64, UI.GOLD, true)
	title.position = Vector2(0, sf.x + 96); title.size = Vector2(vp().x, 90); s.add_child(title)
	var hint := UI.label("بطاقتين متشابهتين = وحش أقوى · بالنجمة الثالثة يتطوّر", 24, UI.SUB)
	hint.position = Vector2(0, sf.x + 180); hint.size = Vector2(vp().x, 40); s.add_child(hint)
	var sc := ScrollContainer.new(); sc.position = Vector2(14, sf.x + 230); sc.size = Vector2(vp().x - 28, vp().y - sf.x - sf.y - 250)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.add_child(sc)
	var g := GridContainer.new(); g.columns = 3
	g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 16)
	sc.add_child(g)
	var cards := State.cards.duplicate()
	var mg := State.mergeable()
	cards.sort_custom(func(a, b):
		var ta := State.team.has(a["uid"]); var tb := State.team.has(b["uid"])
		if ta != tb: return ta
		return Data.power(a["id"], a["lv"]) > Data.power(b["id"], b["lv"]))
	for c in cards:
		var badge := ""
		if mg.has(c["uid"]): badge = "دمج!"
		elif State.team.has(c["uid"]): badge = "بالفريق"
		elif c.get("new", false): badge = "جديد!"
		var cw := UI.card(c, 218.0, badge)
		var uid: int = c["uid"]
		var down := [Vector2.ZERO]
		cw.mouse_filter = Control.MOUSE_FILTER_PASS
		cw.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: down[0] = e.global_position
				elif e.global_position.distance_to(down[0]) < 18:
					Sfx.play("click", 0.6); show_detail(uid))
		g.add_child(cw)

# ---------------- تفاصيل الوحش + الدمج ----------------
func show_detail(uid: int) -> void:
	view = "detail"; detail_uid = uid
	var c := State.card(uid)
	if c.is_empty(): show_collection(); return
	if c.get("new", false): c["new"] = false; State.save_game()
	var s := _new_screen()
	_show_mons([c], "detail")
	_topbar(s, true)
	var sf := _safe()
	var id: String = c["id"]; var lv: int = c["lv"]
	var m: Dictionary = Data.MONS[id]
	var rar: Dictionary = Data.RAR[m["rar"]]
	var nm := UI.label(Data.mon_name(id, lv), 70, UI.INK, true)
	nm.position = Vector2(0, sf.x + 92); nm.size = Vector2(vp().x, 96); s.add_child(nm)
	var rl := UI.label("%s  ·  %s" % [rar["name"], Data.EL[m["el"]]["name"]], 30, rar["glow"], true)
	rl.position = Vector2(0, sf.x + 180); rl.size = Vector2(vp().x, 44); s.add_child(rl)
	var st := UI.stars(lv, 40); st.position = Vector2((vp().x - 200) / 2, sf.x + 226); st.size = Vector2(200, 44); s.add_child(st)
	# لوحة الصفات
	var p := PanelContainer.new()
	var ps := UI.box(Color(0.08, 0.04, 0.14, 0.9), Color(rar["glow"], 0.6), 28, 2)
	ps.content_margin_left = 24; ps.content_margin_right = 24; ps.content_margin_top = 16; ps.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", ps)
	p.position = Vector2(24, vp().y - sf.y - 470); p.size = Vector2(vp().x - 48, 0)
	s.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v)
	var stt := Data.stats(id, lv)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 40)
	for pair in [["حياة", stt["hp"]], ["قوّة", stt["atk"]], ["سرعة", stt["spd"]]]:
		var vb := VBoxContainer.new()
		vb.add_child(UI.label(str(pair[1]), 40, UI.INK, true)); vb.add_child(UI.label(pair[0], 22, UI.SUB))
		row.add_child(vb)
	v.add_child(row)
	v.add_child(UI.label("الضربة الخاصّة: " + Data.ult_name(id, lv), 30, UI.GOLD, true))
	var ud := UI.label(Data.ULT_DESC[m["ult"]], 24, UI.SUB); ud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(ud)
	if lv < Data.EVOLVE_LV:
		v.add_child(UI.label("يتطوّر إلى «%s» بالنجمة %d" % [m["names"][1], Data.EVOLVE_LV], 22, Color(0.6, 0.85, 1.0)))
	# الأزرار
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 18)
	h.position = Vector2(20, vp().y - sf.y - 140); h.size = Vector2(vp().x - 40, 100)
	s.add_child(h)
	var partner := State.merge_partner(c)
	var mb := UI.button(("دمج  ←  نجمة %d" % (lv + 1)) if not partner.is_empty() else ("أقصى مستوى" if lv >= Data.MAX_LV else "تحتاج نسخة ثانية"), true, 32)
	mb.custom_minimum_size = Vector2(380, 92); mb.disabled = partner.is_empty()
	mb.pressed.connect(func(): _do_merge(uid))
	h.add_child(mb)
	var in_team := State.team.has(uid)
	var tb := UI.button("شيله من الفريق" if in_team else "حطّه بالفريق", false, 28)
	tb.custom_minimum_size = Vector2(260, 92)
	tb.pressed.connect(func(): _toggle_team(uid))
	h.add_child(tb)
	if not partner.is_empty():
		var tw := mb.create_tween().set_loops(); mb.pivot_offset = Vector2(190, 46)
		tw.tween_property(mb, "scale", Vector2.ONE * 1.05, 0.5); tw.tween_property(mb, "scale", Vector2.ONE, 0.5)

func _toggle_team(uid: int) -> void:
	if State.team.has(uid):
		if State.team.size() <= 1: _toast("لازم يبقى وحش واحد على الأقل"); return
		State.team.erase(uid)
	else:
		if State.team.size() >= 3:
			# يبدّل أضعف واحد
			var weak: int = State.team[0]
			for u in State.team:
				var a := State.card(u); var b := State.card(weak)
				if Data.power(a["id"], a["lv"]) < Data.power(b["id"], b["lv"]): weak = u
			State.team.erase(weak)
		State.team.append(uid)
	State.save_game()
	_toast("تمّ")
	show_detail(uid)

func _do_merge(uid: int) -> void:
	var c := State.card(uid)
	var p := State.merge_partner(c)
	if p.is_empty(): return
	var before: int = c["lv"]
	var old_c := c.duplicate()
	var ov := _overlay(0.8)
	var a := UI.card(old_c, 250.0, "", false); var b := UI.card(old_c, 250.0, "", false)
	for w in [a, b]:
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE; ov.add_child(w)
	a.position = Vector2(-260, vp().y * 0.4 - 172); b.position = Vector2(vp().x + 10, vp().y * 0.4 - 172)
	Sfx.play("slide", 0.8)
	var tw := create_tween().set_parallel()
	tw.tween_property(a, "position:x", vp().x / 2 - 260, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "position:x", vp().x / 2 + 10, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await sleep(0.55)
	# تتقارب وترتجف وتندمج
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(a, "position:x", vp().x / 2 - 125, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw2.tween_property(b, "position:x", vp().x / 2 - 125, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw2.tween_property(a, "rotation", 0.25, 0.5); tw2.tween_property(b, "rotation", -0.25, 0.5)
	Sfx.play("merge", 0.9)
	await sleep(0.5)
	var nc := State.merge(c)
	var evolved := before < Data.EVOLVE_LV and int(nc["lv"]) >= Data.EVOLVE_LV
	var col: Color = Data.RAR[Data.MONS[nc["id"]]["rar"]]["glow"]
	Fx.flash(Color(1, 0.95, 0.7) if not evolved else col, 0.6); Sfx.play("boom", 0.9); Sfx.buzz(60)
	a.queue_free(); b.queue_free()
	var rays := _rays(ov, Color(1, 0.85, 0.4) if not evolved else col, 760.0, 0.4)
	var face := UI.card(nc, 320.0, "", true); face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(face); _center(face, 0.4)
	UI.pop(face, 0.3, 0.45)
	var msg := UI.label("تطوّر!" if evolved else "نجمة %d!" % nc["lv"], 86, UI.GOLD, true)
	msg.position = Vector2(0, vp().y * 0.7); msg.size = Vector2(vp().x, 110); ov.add_child(msg); UI.pop(msg)
	if evolved:
		var sub := UI.label("صار «%s» — شكل جديد وأقوى بكثير" % Data.mon_name(nc["id"], nc["lv"]), 30, UI.INK, true)
		sub.position = Vector2(0, vp().y * 0.7 + 100); sub.size = Vector2(vp().x, 50); ov.add_child(sub)
		Sfx.play("win", 0.9)
	await wait_tap(2.0 if test != "" else 3.5)
	var to := ov.create_tween(); to.tween_property(ov, "modulate:a", 0.0, 0.25); to.tween_callback(ov.queue_free)
	rays.visible = true
	show_detail(nc["uid"])
	# الوحش يطلع بالساحة ويسوّي ضربته
	if shown.size() > 0:
		var m: Node3D = shown[0]
		Fx.ring(Vector3.ZERO, col, 4.0); Fx.burst(Vector3(0, 1.3, 0), col, 70, 6.0)
		m.scale = Vector3.ONE * 0.3
		var tm := m.create_tween(); tm.tween_property(m, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		m.play("Ultimate", 0.1)

# ---------------- المعركة ----------------
func start_battle() -> void:
	if State.team_cards().is_empty(): _toast("حطّ وحش بالفريق أوّل"); return
	view = "battle"
	_clear_shown()
	var s := _new_screen()
	var sf := _safe()
	var title := UI.label("المرحلة %d" % State.stage, 46, UI.GOLD, true)
	title.position = Vector2(0, sf.x + 22); title.size = Vector2(vp().x, 70); s.add_child(title)
	var ab := UI.button("تلقائي", false, 26); ab.toggle_mode = true
	ab.position = Vector2(vp().x - 170, sf.x + 24); ab.custom_minimum_size = Vector2(150, 64)
	ab.toggled.connect(func(on): battle.auto = on; ab.text = "تلقائي ✓" if on else "تلقائي")
	s.add_child(ab)
	battle.auto = test != ""
	var hint := UI.label("لمّن يصير الشريط ذهبي، المس وحشك حتى يضرب ضربته الخاصّة", 24, UI.INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position = Vector2(30, vp().y - sf.y - 110); hint.size = Vector2(vp().x - 60, 80); s.add_child(hint)
	var win: bool = await battle.run(State.team_cards(), Data.stage_team(State.stage))
	await _result(win)

func _result(win: bool) -> void:
	var stage := State.stage
	var reward := Data.stage_reward(stage) if win else 20
	var gift := win and stage % 3 == 0
	State.coins += reward
	if win:
		State.stage += 1; State.wins += 1
	State.save_game()
	var ov := _overlay(0.7)
	if win: _rays(ov, Color(1, 0.8, 0.35), 800.0, 0.32)
	Sfx.play("win" if win else "lose", 1.0)
	var big := UI.label("فزت!" if win else "خسرت", 120, UI.GOLD if win else Color(0.9, 0.5, 0.5), true)
	big.position = Vector2(0, vp().y * 0.24); big.size = Vector2(vp().x, 160); ov.add_child(big); UI.pop(big, 0.3, 0.5)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 12)
	h.position = Vector2(0, vp().y * 0.42); h.size = Vector2(vp().x, 80); ov.add_child(h)
	h.add_child(UI.coin_icon(64)); h.add_child(UI.label("+%d" % reward, 60, UI.INK, true))
	Sfx.play("coins", 0.8)
	if not win:
		var tip := UI.label("افتح صناديق وادمج وحوشك حتى تصير أقوى", 28, UI.SUB)
		tip.position = Vector2(0, vp().y * 0.52); tip.size = Vector2(vp().x, 50); ov.add_child(tip)
	if gift:
		var gl := UI.label("+ صندوق هديّة!", 40, Color(0.6, 0.9, 1.0), true)
		gl.position = Vector2(0, vp().y * 0.52); gl.size = Vector2(vp().x, 60); ov.add_child(gl)
	var b := UI.button("كمّل", true, 42); b.custom_minimum_size = Vector2(320, 96)
	b.position = Vector2((vp().x - 320) / 2, vp().y * 0.66); ov.add_child(b)
	var done := [false]; b.pressed.connect(func(): done[0] = true)
	var e := 0.0
	while not done[0] and e < (2.5 if test != "" else 1e9):
		await get_tree().process_frame; e += get_process_delta_time()
	ov.queue_free()
	battle.cleanup()
	if gift:
		var got := State.open_chest("wood", "gift")
		await _reveal("wood", got)
	show_home()

# ---------------- جولة اختبار تلقائيّة (للتسجيل) ----------------
func _run_test() -> void:
	State.coins = 3000; State.save_game()
	if test == "gallery":
		for id in ["fire", "nature", "water", "shadow", "storm"]:
			for lv in [1, 3]:
				var c := State.add_card(id, lv)
				show_detail(c["uid"]); act_t = 99.0
				await sleep(1.2); shown[0].play("Attack"); await sleep(1.6); shown[0].play("Death"); await sleep(1.6)
		return
	if test == "battle":
		State.stage = 5
		for c in State.cards: c["lv"] = 2
		await sleep(2.0); start_battle(); return
	await sleep(3.0)
	show_chests(); await sleep(1.2)
	await _open_chest("gold", "buy")
	show_collection(); await sleep(1.5)
	# دمج + تطوّر
	var f := State.add_card("fire"); State.save_game()
	show_detail(f["uid"]); await sleep(1.0)
	await _do_merge(f["uid"]); await sleep(1.5)
	var c := State.card(f["uid"])
	if c.is_empty():
		for x in State.cards: if x["id"] == "fire": c = x
	var g := State.add_card("fire", 2); State.save_game()
	await _do_merge(g["uid"]); await sleep(2.5)
	show_home(); await sleep(1.5)
	start_battle()
