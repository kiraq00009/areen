class_name UI
# أدوات الواجهة: كارت الوحش، أزرار، نصوص
static var fnt_title: Font = preload("res://assets/fonts/Lalezar.ttf")
static var fnt: Font = preload("res://assets/fonts/Cairo.ttf")
const GOLD := Color(1.0, 0.81, 0.29)
const INK := Color(0.96, 0.93, 1.0)
const SUB := Color(0.73, 0.66, 0.84)

static func tex(p: String) -> Texture2D:
	return load(p) if ResourceLoader.exists(p) else null

static func label(t: String, size := 26, color := INK, title := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", fnt_title if title else fnt)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6 if title else 3)
	return l

static func box(bg: Color, border := Color(0, 0, 0, 0), radius := 18, bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw); s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_size = 8; s.shadow_offset = Vector2(0, 4)
	s.anti_aliasing = true
	return s

static func button(t: String, gold := true, size := 30) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", fnt_title)
	b.add_theme_font_size_override("font_size", size)
	var base := Color(1.0, 0.78, 0.25) if gold else Color(0.22, 0.14, 0.36)
	var fg := Color(0.23, 0.11, 0.0) if gold else INK
	for st in ["normal", "hover", "focus"]:
		var s := box(base, Color(1, 0.95, 0.7, 0.9) if gold else Color(1, 1, 1, 0.25), 20, 3)
		s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 10; s.content_margin_bottom = 12
		b.add_theme_stylebox_override(st, s)
	var pr := box(base.darkened(0.2), Color(1, 0.95, 0.7, 0.9) if gold else Color(1, 1, 1, 0.25), 20, 3)
	pr.content_margin_top = 14; pr.content_margin_bottom = 8
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("disabled", box(Color(0.3, 0.27, 0.35), Color(0, 0, 0, 0), 20))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	b.pivot_offset = Vector2(0, 0)
	b.pressed.connect(func(): Sfx.play("click", 0.6))
	return b

static func stars(lv: int, sz := 22) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 0)
	for i in Data.MAX_LV:
		var t := TextureRect.new()
		t.texture = tex("res://assets/ui/star.png" if i < lv else "res://assets/ui/star_off.png")
		t.custom_minimum_size = Vector2(sz, sz); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(t)
	return h

# كارت الوحش: إطار بلون النُّدرة + اللوحة + الاسم + النجوم + العنصر
static func card(c: Dictionary, w := 200.0, badge := "", show_stats := true) -> Control:
	var id: String = c["id"]; var lv: int = c["lv"]
	var m: Dictionary = Data.MONS[id]
	var rar: Dictionary = Data.RAR[m["rar"]]
	var h := w * 1.38
	var root := Control.new()
	root.custom_minimum_size = Vector2(w, h)
	root.size = Vector2(w, h)
	root.pivot_offset = Vector2(w, h) / 2
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := Panel.new()
	var fs := box(rar["color"].darkened(0.35), rar["glow"], int(w * 0.08), maxi(3, int(w * 0.025)))
	if lv >= Data.EVOLVE_LV:
		fs.border_color = Color(1, 0.9, 0.5); fs.shadow_color = Color(rar["glow"], 0.7); fs.shadow_size = 14
	if m["rar"] == "l":
		fs.shadow_color = Color(1, 0.8, 0.3, 0.8); fs.shadow_size = 18
	frame.add_theme_stylebox_override("panel", fs)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var pad := w * 0.04
	var art := TextureRect.new()
	art.texture = tex(Data.card_path(id, lv))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = Vector2(pad, pad); art.size = Vector2(w - pad * 2, h - pad * 2)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	root.add_child(art)
	# تظليل سفلي حتى الاسم يبيّن
	var g := Gradient.new(); g.set_color(0, Color(0, 0, 0, 0)); g.set_color(1, Color(0.03, 0.01, 0.06, 0.95))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new(); shade.texture = gt; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = Vector2(pad, h * 0.5); shade.size = Vector2(w - pad * 2, h * 0.5 - pad)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var el := TextureRect.new(); el.texture = tex("res://assets/ui/el_%s.png" % m["el"])
	el.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; el.size = Vector2(w * 0.2, w * 0.2); el.position = Vector2(w - pad - w * 0.22, pad + w * 0.02)
	el.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(el)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.position = Vector2(pad, h * (0.66 if show_stats else 0.74)); v.size = Vector2(w - pad * 2, h * 0.3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	var nm := label(Data.mon_name(id, lv), int(w * 0.13), INK, true)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nm)
	var st := stars(lv, int(w * 0.1)); st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(st)
	if show_stats:
		var s := Data.stats(id, lv)
		var sl := label("حياة %d  ·  قوّة %d" % [s["hp"], s["atk"]], int(w * 0.075), SUB)
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sl)
	if badge != "":
		var b := Label.new(); b.text = badge
		b.add_theme_font_override("font", fnt_title); b.add_theme_font_size_override("font_size", int(w * 0.1))
		b.add_theme_color_override("font_color", Color(0.25, 0.1, 0))
		var bs := box(GOLD, Color(1, 1, 1, 0.8), 12, 2); bs.content_margin_left = 10; bs.content_margin_right = 10
		b.add_theme_stylebox_override("normal", bs)
		b.position = Vector2(pad + 4, pad + 4)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(b)
	return root

static func coin_icon(sz := 40) -> TextureRect:
	var t := TextureRect.new(); t.texture = tex("res://assets/ui/gcoin.png")
	t.custom_minimum_size = Vector2(sz, sz); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t

static func pop(n: Control, from := 0.6, dur := 0.35) -> void:
	n.pivot_offset = n.size / 2
	n.scale = Vector2.ONE * from
	n.modulate.a = 0.0
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate:a", 1.0, dur * 0.5)
