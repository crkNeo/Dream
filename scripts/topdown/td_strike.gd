class_name TdStrike
extends Node2D
## 揮打打中的那一下。先是一顆實心的星，再裂成幾根尖刺往外飛，從裡面開始收掉。
## 全部硬邊、不變淡，外面一圈暗色，站在路燈下也看得出形狀。

const LIFE := 0.2
## 每一根尖刺偏多少、多長。大多往打過去的方向，兩根往回彈。
const SPIKES: Array[Vector2] = [
	Vector2(0.0, 1.7), Vector2(-0.42, 1.15), Vector2(0.38, 1.4), Vector2(-0.95, 0.85),
	Vector2(1.05, 0.7), Vector2(2.5, 0.6), Vector2(-2.3, 0.75),
]

## 畫面上的方向。
var way := Vector2.RIGHT
var size := 20.0
## 依序是亮、中、暗。
var colors: Array[Color] = []
## 重擊和爆擊：大一點、久一點，後面多一顆斜的星。
var is_big := false

var _age := 0.0
var _spikes: Array[Vector2] = []
var _tilt := randf_range(0.5, 0.95) * (1.0 if randf() < 0.5 else -1.0)


func _init() -> void:
	z_index = 1
	for spike: Vector2 in SPIKES:
		_spikes.append(spike * Vector2(1.0, randf_range(0.8, 1.2)) + Vector2(randf_range(-0.15, 0.15), 0))


func _ready() -> void:
	modulate.a = 1.0 if Feel.flash_enabled else 0.55


func _process(delta: float) -> void:
	# 命中停頓時停在最大的那顆星。
	if Feel.is_frozen() and _age > 0.02:
		return
	_age += delta
	if _age >= _life():
		queue_free()
		return
	queue_redraw()


func _life() -> float:
	return LIFE * (1.6 if is_big else 1.0)


func _draw() -> void:
	var part := _age / _life()
	var tone := 0 if part < 0.45 else 1
	if part < 0.34:
		var grown := 1.0 if part > 0.08 or _age > 0.02 else 0.72
		if is_big:
			_star(way.rotated(_tilt), size * grown * 0.85, colors[1])
		_star(way, size * grown + 2.0, colors[2].darkened(0.6))
		_star(way, size * grown, colors[1])
		_star(way, size * grown * 0.72, colors[0])
	else:
		_split((part - 0.34) / 0.66, tone)


## 四個尖的星，往打過去的方向特別長。
func _star(toward: Vector2, far: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for index: int in 8:
		var long := [1.3, 0.2, 0.7, 0.17, 0.75, 0.17, 0.6, 0.2][index] as float
		points.append(toward.rotated(TAU * index / 8.0) * far * long)
	draw_colored_polygon(points, tint)


## 尖刺往外飛，裡面那一頭追上外面那一頭就沒了。
func _split(part: float, tone: int) -> void:
	for spike: Vector2 in _spikes:
		var toward := way.rotated(spike.x)
		var reach := size * spike.y
		var tip := reach * (0.8 + 0.5 * sqrt(part))
		var root := reach * (0.12 + 1.18 * part)
		if tip - root < 1.5:
			continue
		var thick := size * 0.1 * (1.0 - part * 0.7)
		_wedge(toward, root - 1.0, tip + 1.5, thick + 1.2, colors[2].darkened(0.55))
		_wedge(toward, root, tip, thick, colors[tone if part < 0.7 else 2])


func _wedge(toward: Vector2, root: float, tip: float, thick: float, tint: Color) -> void:
	var side := toward.orthogonal() * maxf(thick, 0.8)
	var waist := toward * lerpf(root, tip, 0.25)
	draw_colored_polygon(PackedVector2Array([
		toward * root, waist + side, toward * tip, waist - side
	]), tint)
