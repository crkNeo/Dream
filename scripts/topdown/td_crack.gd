class_name TdCrack
extends Node2D
## 第三下砸在地上：地面裂開幾道，裡面透光。光從尖端往回收，最後裂縫也收掉。
## 貼地、在攻擊預告下面。

const ARMS := 6

var reach := 44.0
var life := 0.8
## 依序是亮、中、暗。
var colors: Array[Color] = []

var _age := 0.0
## 每一道裂縫的折點，畫面座標。
var _arms: Array[PackedVector2Array] = []


func _init() -> void:
	z_index = -2


func _ready() -> void:
	for index: int in ARMS:
		var turn := TAU * index / ARMS + randf_range(-0.3, 0.3)
		var far := reach * randf_range(0.7, 1.0)
		var line := PackedVector2Array([Vector2.ZERO])
		for step: int in 4:
			turn += randf_range(-0.45, 0.45)
			line.append(line[-1] + TdMap.to_screen(Vector2.from_angle(turn) * far * 0.25))
		_arms.append(line)


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var part := _age / life
	var open := minf(part / 0.1 + 0.4, 1.0)
	var shut := 1.0 - smoothstep(0.55, 1.0, part)
	var glow := 1.0 - smoothstep(0.12, 0.6, part)
	for line: PackedVector2Array in _arms:
		_arm(line, open * shut, 4.6, colors[2].darkened(0.75))
		_arm(line, open * glow, 2.6, colors[1])
		_arm(line, open * glow * 0.6, 1.2, colors[0])


## 一道裂縫：根部粗、越往外越細，只畫到 long 為止。
func _arm(line: PackedVector2Array, long: float, thick: float, tint: Color) -> void:
	var last := line.size() - 1
	for index: int in last:
		var start := float(index) / last
		if start >= long:
			return
		var end := minf(start + 1.0 / last, long)
		var to := line[index].lerp(line[index + 1], (end - start) * last)
		var side := (to - line[index]).orthogonal().normalized() * thick * 0.5
		var near := 1.0 - start / long
		var far := 1.0 - end / long
		if side == Vector2.ZERO:
			return
		draw_primitive(
			[line[index] + side * near, to + side * far, to - side * far, line[index] - side * near],
			[tint, tint, tint, tint], PackedVector2Array()
		)
