extends Node3D
# وحش ثري دي بعظام: يحمّل GLB، يضبط الحجم، ويشغّل الحركات
const FALLBACK := "res://assets/monsters/fire_1.glb"
const LOOPS := ["Idle", "Walk"]
var anim: AnimationPlayer
var model: Node3D

func setup(glb: String, height: float) -> void:
	if not ResourceLoader.exists(glb): glb = FALLBACK
	model = (load(glb) as PackedScene).instantiate()
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	var aabb := _aabb()
	var s: float = height / maxf(0.001, aabb.size.y)
	model.scale = Vector3.ONE * s
	model.position.y = -aabb.position.y * s
	for c in model.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if anim:
		for n in LOOPS:
			if anim.has_animation(n): anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		anim.animation_finished.connect(func(n):
			if n != "Death" and not LOOPS.has(n): anim.play("Idle", 0.25))
		anim.play("Idle")
		anim.seek(randf() * 1.5, true)

func play(n: String, blend := 0.12) -> float:
	if anim == null or not anim.has_animation(n): return 0.6
	anim.play(n, blend)
	return anim.get_animation(n).length

func idle() -> void:
	if anim and anim.current_animation != "Idle": anim.play("Idle", 0.2)

func _aabb() -> AABB:
	# الحدود بالنسبة لهذا الوحش نفسه (مو للعالم)
	var inv := global_transform.affine_inverse()
	var out := AABB(); var first := true
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
		if first: out = b; first = false
		else: out = out.merge(b)
	return out
