class_name VolumeRows
extends RefCounted
## 音樂和音效的音量，各十盞小燈。上下換行、左右調，也可以直接點那一盞。暫停和鋪子共用。

const TITLES: Dictionary[StringName, String] = {&"Music": "音樂", &"Sfx": "音效"}
const STEP := 18.0

var index := 0
var _is_stick_ready := false
## 上次畫在哪裡，點滑鼠要用。
var _box := Rect2()


## 回傳真表示這個輸入已經用掉。
func handle(event: InputEvent) -> bool:
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT and _click(mouse.position)
	return _go(ShopView.way_of(event))


## 左搖桿推一下算一下，要回到中間才算下一次。
func push(stick: Vector2) -> bool:
	if stick.length() < 0.3:
		_is_stick_ready = true
	elif stick.length() > 0.8 and _is_stick_ready:
		_is_stick_ready = false
		var is_flat := absf(stick.x) > absf(stick.y)
		return _go(Vector2(signf(stick.x), 0) if is_flat else Vector2(0, signf(stick.y)))
	return false


func _go(way: Vector2) -> bool:
	if way.y != 0.0:
		index = wrapi(index + int(way.y), 0, Sounds.BUSES.size())
		Sounds.play(&"ui_move")
	elif way.x != 0.0:
		Sounds.turn(Sounds.BUSES[index], int(way.x))
	return way != Vector2.ZERO


func _click(at: Vector2) -> bool:
	for row: int in Sounds.BUSES.size():
		var line := _line(row)
		if not line.grow_individual(STEP, 0, 4, 0).has_point(at):
			continue
		index = row
		var wanted := clampi(ceili((at.x - line.position.x) / STEP), 0, Sounds.NOTCHES)
		Sounds.turn(Sounds.BUSES[row], wanted - Sounds.levels[Sounds.BUSES[row]])
		return true
	return false


func _line(row: int) -> Rect2:
	return Rect2(_box.position + Vector2(82, 6 + row * 19.0), Vector2(STEP * Sounds.NOTCHES, 19))


func draw(on: CanvasItem, box: Rect2) -> void:
	_box = box
	HudArt.panel(on, &"plate", box)
	HudArt.frame(on, box.grow(-2.0))
	for row: int in Sounds.BUSES.size():
		var bus := Sounds.BUSES[row]
		var line := _line(row)
		var is_on := row == index
		var tint := HudArt.GOLD if is_on else HudArt.DIM
		if is_on:
			HudArt.put(on, &"goal", Vector2(box.position.x + 14, line.position.y + 4))
		HudArt.say(on, Vector2(box.position.x + 32, line.position.y + 14), TITLES[bus], tint)
		for notch: int in Sounds.NOTCHES:
			var at := line.position + Vector2(notch * STEP + 8, 9)
			_draw_lamp(on, at, notch < Sounds.levels[bus], is_on)


## 一盞小燈：亮的有光暈，滅的只剩銅座。
func _draw_lamp(on: CanvasItem, at: Vector2, is_lit: bool, is_near: bool) -> void:
	on.draw_rect(Rect2(at + Vector2(-3, 4), Vector2(6, 2)), HudArt.BRASS)
	on.draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 8)), Color(HudArt.BRASS, 0.45))
	on.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(4, 6)), Color(0.09, 0.05, 0.12))
	if not is_lit:
		return
	var glow := 1.0 if is_near else 0.62
	on.draw_circle(at, 7.0, Color(1.0, 0.6, 0.22, 0.13 * glow))
	on.draw_circle(at, 5.0, Color(1.0, 0.66, 0.28, 0.16 * glow))
	on.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(4, 6)), Color(0.96, 0.6, 0.24, glow))
	on.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 4)), Color(1.0, 0.93, 0.7, glow))
