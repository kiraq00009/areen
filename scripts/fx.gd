extends Node
# مؤثّرات ثري دي: شرر، حلقات، نص طاير، اهتزاز الكاميرا، وميض الشاشة
var world: Node3D
var cam: Camera3D
var flash_rect: ColorRect
var shake_amt := 0.0
var font: Font
const GLOW := preload("res://assets/ui/glow.png")

func _ready() -> void:
	font = load("res://assets/fonts/Lalezar.ttf")

func burst(pos: Vector3, color: Color, amount := 40, speed := 5.0, size := 0.12, life := 0.8) -> void:
	if world == null: return
	var p := CPUParticles3D.new()
	p.one_shot = true; p.emitting = false; p.amount = amount; p.lifetime = life; p.explosiveness = 1.0
	p.direction = Vector3.UP; p.spread = 180.0
	p.initial_velocity_min = speed * 0.4; p.initial_velocity_max = speed
	p.gravity = Vector3(0, -7, 0)
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.3
	var curve := Curve.new(); curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var m := QuadMesh.new(); m.size = Vector2.ONE * size * 3.0
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = GLOW; mat.albedo_color = Color(color * 2.2, 1.0)
	mat.vertex_color_use_as_albedo = false
	m.material = mat
	p.mesh = m
	world.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

func ring(pos: Vector3, color: Color, grow := 4.0, life := 0.6) -> void:
	if world == null: return
	var r := MeshInstance3D.new()
	var t := TorusMesh.new(); t.inner_radius = 0.55; t.outer_radius = 0.75; t.rings = 48
	r.mesh = t
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color = color
	mat.emission_enabled = true; mat.emission = color; mat.emission_energy_multiplier = 3.0
	r.material_override = mat
	world.add_child(r)
	r.global_position = pos + Vector3(0, 0.08, 0)
	r.scale = Vector3(1, 0.15, 1)
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "scale", Vector3(1 + grow, 0.15, 1 + grow), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(r.queue_free)

func pillar(pos: Vector3, color: Color, life := 0.7) -> void:
	# عمود ضوء (للصاعقة والضربات الخاصّة)
	if world == null: return
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new(); c.top_radius = 0.25; c.bottom_radius = 0.5; c.height = 9.0
	m.mesh = c
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color = Color(color, 0.85)
	mat.emission_enabled = true; mat.emission = color; mat.emission_energy_multiplier = 6.0
	m.material_override = mat
	world.add_child(m)
	m.global_position = pos + Vector3(0, 4.5, 0)
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(0.1, 1, 0.1), life).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(m.queue_free)

func text(pos: Vector3, s: String, color := Color.WHITE, size := 96, rise := 1.2) -> void:
	if world == null: return
	var l := Label3D.new()
	l.text = s; l.font = font; l.font_size = size; l.modulate = color
	l.outline_size = 18; l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.fixed_size = false; l.pixel_size = 0.006
	l.render_priority = 10
	world.add_child(l)
	l.global_position = pos
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.1)
	tw.parallel().tween_property(l, "global_position", pos + Vector3(0, rise, 0), 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)

func shake(amt: float) -> void:
	shake_amt = maxf(shake_amt, amt)

func flash(color: Color, dur := 0.3) -> void:
	if flash_rect == null: return
	flash_rect.color = Color(color, 0.7)
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, dur)

func _process(delta: float) -> void:
	if cam and shake_amt > 0.001:
		cam.h_offset = randf_range(-1, 1) * shake_amt
		cam.v_offset = randf_range(-1, 1) * shake_amt
		shake_amt *= pow(0.002, delta)
	elif cam:
		cam.h_offset = 0; cam.v_offset = 0
