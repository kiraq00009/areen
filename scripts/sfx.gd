extends Node
# أصوات قصيرة (Kenney CC0) + اهتزاز الجهاز
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var muted := false

func _ready() -> void:
	for n in ["bell", "boom", "click", "coin", "coins", "hit", "hit2", "lose", "merge", "open", "place", "slash", "slide", "win"]:
		var p := "res://assets/sfx/%s.mp3" % n
		if ResourceLoader.exists(p): streams[n] = load(p)
	for i in 10:
		var a := AudioStreamPlayer.new(); add_child(a); pool.append(a)

func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	if muted or not streams.has(n): return
	for a in pool:
		if not a.playing:
			a.stream = streams[n]; a.volume_db = linear_to_db(clampf(vol, 0.01, 1.5)); a.pitch_scale = pitch; a.play(); return

func buzz(ms := 25) -> void:
	if OS.has_feature("mobile"): Input.vibrate_handheld(ms)
