class_name TdSlash
extends Node2D
## 揮打的光弧，播完自己消失。

var arc: ShaderMaterial
var reach := 60.0
var lift := 14.0
var full := 0.26

var _age := 0.0
var _canvas := Node2D.new()


func _ready() -> void:
	_canvas.material = arc
	# 父節點的位置用來排前後，光弧本身抬到揮打的高度。
	_canvas.position = Vector2(0, -lift)
	_canvas.draw.connect(_draw_arc)
	add_child(_canvas)
	# 命中停頓時光弧要已經看得到。
	_age = full * 0.28
	arc.set_shader_parameter("progress", _age / full)


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	arc.set_shader_parameter("progress", minf(_age / full, 1.0))
	if _age >= full:
		queue_free()


func _draw_arc() -> void:
	var area := Rect2(-reach * 1.5, -reach * 0.8, reach * 3.0, reach * 1.6)
	_canvas.draw_rect(area, Color.WHITE)
