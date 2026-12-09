extends Node
# نقطة البداية؛ تجربة خطّ البناء الأولى
func _ready() -> void:
	var l := Label.new()
	l.text = "عرين الوحوش"
	l.set_anchors_preset(Control.PRESET_CENTER)
	add_child(l)
