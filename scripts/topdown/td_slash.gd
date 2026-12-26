class_name TdSlash
extends Node2D
## 揮打的光弧，播完自己消失。
## 整片光弧跟著前後排，另外描一條亮芯蓋在最前面，站在前面的敵人才不會把刀光整個擋住。

var arc: ShaderMaterial
var reach := 60.0
var lift := 14.0
var full := 0.26

var _age := 0.0
var _core: ShaderMaterial


func _ready() -> void:
	_core = arc.duplicate() as ShaderMaterial
	_core.set_shader_parameter("is_core", 1.0)
	for look: ShaderMaterial in [arc, _core]:
		var canvas := Node2D.new()
		canvas.material = look
		# 父節點的位置用來排前後，光弧本身抬到揮打的高度。
		canvas.position = Vector2(0, -lift)
		canvas.z_index = 1 if look == _core else 0
		canvas.draw.connect(_draw_arc.bind(canvas))
		add_child(canvas)
	# 命中停頓時光弧要已經看得到。
	_age = full * 0.24
	_show(_age / full)


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	_show(minf(_age / full, 1.0))
	if _age >= full:
		queue_free()


func _show(progress: float) -> void:
	arc.set_shader_parameter("progress", progress)
	_core.set_shader_parameter("progress", progress)


func _draw_arc(canvas: Node2D) -> void:
	var area := Rect2(-reach * 1.5, -reach * 0.8, reach * 3.0, reach * 1.6)
	canvas.draw_rect(area, Color.WHITE)
