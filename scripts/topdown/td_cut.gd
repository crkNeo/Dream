class_name TdCut
extends Node2D
## 貼背追擊：一道從原地拉到敵人背後的影子，加上砍下去的紫白色刀痕。

const LIFE := 0.34

## 影子的起點和終點，都是相對自己的畫面座標。
var from := Vector2.ZERO
var to := Vector2.ZERO
var heading := Vector2.RIGHT
var tilt := randf_range(0.7, 1.1) * (1.0 if randf() < 0.5 else -1.0)

## 刀痕半長和最粗的地方。
var length := 72.0
var tint := Color(0.55, 0.24, 1.0)
var thick := 13.0

var _age := 0.0


func _init() -> void:
	z_index = 1


func _process(delta: float) -> void:
	# 命中停頓時刀痕要先完整亮出來，再停住。
	if Feel.is_frozen() and _age > 0.07:
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var part := _age / LIFE
	_draw_trail(part)
	var way := Vector2.from_angle(heading.angle() + tilt)
	var open := 1.0 - pow(1.0 - minf(part * 4.0, 1.0), 2.0)
	var thin := 1.0 - smoothstep(0.35, 1.0, part)
	for is_core: bool in [false, true]:
		for index: int in range(-int(length * open), int(length * open) + 1):
			var along := index / length
			# 刀痕是微彎的月牙，中間粗、兩頭尖。
			var width := (1.0 - along * along) * thick * (0.42 if is_core else 1.0) * thin
			if width < 0.7:
				continue
			var bend := way.orthogonal() * (along * along - 0.4) * 15.0
			var at := (Vector2(0, -18) + way * index + bend).round()
			var color := Color(1.0, 0.94, 1.0) if is_core else Color(tint, 0.75)
			draw_rect(Rect2((at - Vector2.ONE * width * 0.5).round(), Vector2.ONE * roundf(width)), color)


## 起點那頭先消失，像被扯過去。
func _draw_trail(part: float) -> void:
	if from == to:
		return
	var steps := maxi(int(from.distance_to(to) / 2.0), 1)
	for index: int in steps:
		var along := float(index) / steps
		if along < part * 1.6 - 0.2:
			continue
		var at := from.lerp(to, along)
		for line: int in 7:
			var lift := 3.0 + line * 6.0 + sin(along * 9.0 + line * 2.1) * 2.0
			var glow := (1.0 - part) * (0.25 + 0.75 * along) * (0.9 if line % 2 == 0 else 0.5)
			draw_rect(Rect2((at - Vector2(1, lift)).round(), Vector2(3, 2)), Color(tint, glow))
